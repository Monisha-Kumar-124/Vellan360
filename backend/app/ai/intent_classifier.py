"""Multilingual TF-IDF + keyword-weighted intent classifier for agricultural queries."""

import math
from collections import Counter

from app.ai.translator import INTENT_TERMS, normalize_for_tfidf

# Curated multilingual training examples across EN, TA, and HI for TF-IDF vectorization.
TRAINING_CORPUS = {
    "fertilizer_advice": [
        "what fertilizer should i use for groundnut",
        "best manure and nutrients for paddy basal stage",
        "organic fertilizer alternatives compost vermicompost for tomato",
        "how to apply urea and potassium in banana crop",
        "soil nutrient guidance for sugarcane and maize",
        "நிலக்கடலைக்கு எந்த உரம் பயன்படுத்த வேண்டும்",
        "நெல் பயிருக்கு இயற்கை உரம் மற்றும் அடியுரம் வழிகாட்டுதல்",
        "मूंगफली के लिए कौन सी खाद और उर्वरक उपयोग करें",
        "धान में जैविक खाद और पोषक तत्व मार्गदर्शन",
    ],
    "pest_disease": [
        "how can i prevent pests in paddy",
        "brown plant hopper and blast disease control in rice",
        "yellow spots and curling leaves on tomato",
        "fall armyworm management in maize whorl",
        "pink bollworm prevention in cotton crop",
        "coconut rhinoceros beetle and bud rot symptoms",
        "நெல் பூச்சி மற்றும் குலை நோய் தடுப்பு முறைகள்",
        "தக்காளி இலை சுருள் வைரஸ் மற்றும் காய்ப்புழு மேலாண்மை",
        "धान में कीट और रोग से बचाव कैसे करें",
        "मक्का में फॉल आर्मीवर्म और पत्ती झुलसा नियंत्रण",
    ],
    "rainfall_query": [
        "how much rainfall is expected today",
        "will it rain this week in my district",
        "monsoon rain forecast for farming",
        "இன்று மழை பெய்யுமா மழைப்பொழிவு எவ்வளவு",
        "आज बारिश कितनी होगी वर्षा पूर्वानुमान",
    ],
    "weather_query": [
        "what is today weather temperature and humidity",
        "weather forecast for thanjavur tomorrow",
        "wind speed and climate conditions for spraying",
        "இன்றைய வானிலை வெப்பநிலை மற்றும் ஈரப்பதம் என்ன",
        "आज का मौसम तापमान और नमी क्या है",
    ],
    "government_schemes": [
        "what government schemes are available for farmers",
        "how to apply for pm-kisan and crop insurance pmfby",
        "soil health card scheme eligibility and benefits",
        "kisan credit card loan and drip irrigation subsidy pmksy",
        "tamil nadu uzhavan app agriculture subsidy schemes",
        "விவசாயிகளுக்கு என்ன அரசு திட்டங்கள் மற்றும் மானியங்கள் உள்ளன",
        "பி.எம் கிசான் மற்றும் பயிர் காப்பீட்டுத் திட்டம் விவரம்",
        "किसानों के लिए कौन सी सरकारी योजनाएं और सब्सिडी उपलब्ध हैं",
        "पीएम किसान और फसल बीमा योजना में आवेदन कैसे करें",
    ],
    "market_prices": [
        "what is the market price of paddy today",
        "compare groundnut mandi rates across districts",
        "current tomato and onion selling price per kg or quintal",
        "where can i sell cotton for better market price",
        "நெல் மற்றும் நிலக்கடலை இன்றைய சந்தை விலை என்ன",
        "தக்காளி மண்டி விலை ஒப்பீடு",
        "आज धान और मूंगफली का बाजार भाव और मंडी रेट क्या है",
        "कपास का भाव और कीमत तुलना",
    ],
    "irrigation_advice": [
        "irrigation schedule and drip watering for banana",
        "how often should i water groundnut and tomato",
        "water management and drainage for sugarcane",
        "வாழைக்கு சொட்டு நீர்ப்பாசனம் மற்றும் நீர் மேலாண்மை",
        "केला और टमाटर में सिंचाई और पानी प्रबंधन",
    ],
    "harvesting_advice": [
        "when should i harvest paddy and store grains",
        "groundnut maturity signs and safe storage moisture",
        "sugarcane and cotton harvesting timing",
        "நெல் அறுவடை மற்றும் சேமிப்பு வழிகாட்டுதல்",
        "धान और मूंगफली की कटाई और भंडारण कब करें",
    ],
    "crop_guidance": [
        "tell me about paddy cultivation soil and sowing season",
        "complete guide to growing tomato and maize",
        "suitable soil and climate for coconut plantation",
        "நெல் சாகுபடி மண் மற்றும் பட்டம் விவரங்கள்",
        "धान की खेती मिट्टी और बुवाई का मौसम",
    ],
    "greeting": [
        "hello hi hey good morning namaste vanakkam",
        "who are you what can you do help",
        "வணக்கம் உதவி",
        "नमस्ते मदद",
    ],
}


class MultilingualIntentClassifier:
    """Lightweight, transparent TF-IDF cosine-similarity intent classifier."""

    def __init__(self) -> None:
        self._doc_tokens: dict[str, list[str]] = {}
        self._idf: dict[str, float] = {}
        self._intent_vectors: dict[str, dict[str, float]] = {}
        self._build_index()

    def _build_index(self) -> None:
        df: Counter[str] = Counter()
        for intent, sentences in TRAINING_CORPUS.items():
            tokens: list[str] = []
            for sentence in sentences:
                tokens.extend(normalize_for_tfidf(sentence))
            self._doc_tokens[intent] = tokens
            for token in set(tokens):
                df[token] += 1

        total_docs = len(TRAINING_CORPUS)
        for token, count in df.items():
            self._idf[token] = math.log((1 + total_docs) / (1 + count)) + 1.0

        for intent, tokens in self._doc_tokens.items():
            tf = Counter(tokens)
            total = max(len(tokens), 1)
            vec = {t: (c / total) * self._idf.get(t, 1.0) for t, c in tf.items()}
            self._intent_vectors[intent] = self._normalize_vector(vec)

    @staticmethod
    def _normalize_vector(vec: dict[str, float]) -> dict[str, float]:
        norm = math.sqrt(sum(v * v for v in vec.values()))
        if norm == 0:
            return vec
        return {k: v / norm for k, v in vec.items()}

    def classify(self, query: str) -> tuple[str, float, dict[str, float]]:
        """Return (best_intent, confidence_score, all_intent_scores)."""
        tokens = normalize_for_tfidf(query)
        if not tokens:
            return "unknown", 0.0, {}

        tf = Counter(tokens)
        total = len(tokens)
        query_vec = self._normalize_vector(
            {t: (c / total) * self._idf.get(t, 1.0) for t, c in tf.items()}
        )

        scores: dict[str, float] = {}
        for intent, doc_vec in self._intent_vectors.items():
            cosine = sum(query_vec.get(k, 0.0) * w for k, w in doc_vec.items())
            boost = 0.0
            if intent in INTENT_TERMS:
                lower = query.lower()
                hits = sum(
                    1
                    for term in INTENT_TERMS[intent]
                    if (term.isascii() and term in tokens) or (not term.isascii() and term in lower)
                )
                boost = min(hits * 0.22, 0.55)
            scores[intent] = round(min(cosine + boost, 0.99), 4)

        # Prefer specific rainfall_query over generic weather_query when rain words appear
        if scores.get("rainfall_query", 0.0) >= 0.22:
            scores["rainfall_query"] = round(min(scores["rainfall_query"] + 0.12, 0.99), 4)

        best_intent, best_score = max(scores.items(), key=lambda kv: kv[1])
        if best_score < 0.14:
            return "unknown", round(best_score, 3), scores
        return best_intent, round(best_score, 3), scores
