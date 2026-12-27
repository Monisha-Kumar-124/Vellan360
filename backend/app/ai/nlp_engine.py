"""Main NLP orchestration engine combining language detection, TF-IDF intent classification, DB retrieval, and optional LLM."""

from app.ai.intent_classifier import MultilingualIntentClassifier
from app.ai.knowledge_retriever import SUGGESTIONS, KnowledgeRetriever
from app.ai.llm_provider import OptionalLLMProvider
from app.ai.translator import (
    detect_script_language,
    extract_crop_slug,
    extract_district,
    extract_growth_stage,
)
from app.extensions import db
from app.models.conversation import Conversation
from app.models.user import User
from app.utils.localization import normalize_lang


class AgriculturalNLPEngine:
    def __init__(self) -> None:
        self.classifier = MultilingualIntentClassifier()
        self.retriever = KnowledgeRetriever()
        self.llm = OptionalLLMProvider()

    def process_query(
        self,
        query: str,
        requested_language: str | None = None,
        input_mode: str = "text",
        user: User | None = None,
    ) -> dict:
        detected_lang = detect_script_language(query)
        response_lang = (
            normalize_lang(requested_language, default=detected_lang)
            if requested_language
            else (
                user.profile.preferred_language
                if user and user.profile and detected_lang == "en"
                else detected_lang
            )
        )
        # If the user explicitly typed Tamil or Hindi script, always reply in that script unless overridden
        if detected_lang in ("ta", "hi") and not requested_language:
            response_lang = detected_lang

        intent, confidence, scores = self.classifier.classify(query)
        crop_slug = extract_crop_slug(query)
        district = extract_district(query)
        growth_stage = extract_growth_stage(query)

        default_crop = user.profile.primary_crop if (user and user.profile) else "paddy"
        default_location = user.profile.district if (user and user.profile) else "Thanjavur"

        retrieved = self.retriever.retrieve(
            intent=intent,
            language=response_lang,
            crop_slug=crop_slug,
            district=district,
            growth_stage=growth_stage,
            default_crop=default_crop,
            default_location=default_location,
        )

        answer = retrieved["answer"]
        source = "local_nlp_kb" if intent != "unknown" else "fallback"

        if intent != "unknown":
            enhanced = self.llm.enhance_answer(query, answer, response_lang)
            if enhanced:
                answer = enhanced
                source = "optional_llm"

        conversation_id = None
        created_at = None
        if user:
            conv = Conversation(
                user_id=user.id,
                query_text=query,
                detected_language=detected_lang,
                response_language=response_lang,
                detected_intent=intent,
                confidence=confidence,
                matched_crop=retrieved["matched_crop"],
                response_text=answer,
                response_source=source,
                input_mode="voice" if input_mode == "voice" else "text",
            )
            db.session.add(conv)
            db.session.commit()
            conversation_id = conv.id
            created_at = conv.created_at.isoformat() if conv.created_at else None

        return {
            "query": query,
            "answer": answer,
            "detected_language": detected_lang,
            "response_language": response_lang,
            "intent": intent,
            "confidence": confidence,
            "matched_crop": retrieved["matched_crop"],
            "source": source,
            "data_freshness": retrieved["freshness"],
            "input_mode": "voice" if input_mode == "voice" else "text",
            "suggestions": SUGGESTIONS.get(response_lang, SUGGESTIONS["en"]),
            "conversation_id": conversation_id,
            "created_at": created_at,
        }


nlp_engine = AgriculturalNLPEngine()
