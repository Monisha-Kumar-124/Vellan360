"""Multilingual AI/NLP assistant and conversation history routes."""

import logging

from flask import Blueprint, Response, g, jsonify, request

from app.ai.nlp_engine import nlp_engine
from app.ai.translator import detect_script_language
from app.extensions import db
from app.models.conversation import Conversation
from app.services.tts_service import synthesize_speech_mp3
from app.utils.auth_decorator import jwt_optional, jwt_required
from app.utils.localization import normalize_lang
from app.utils.validators import sanitize_text

logger = logging.getLogger(__name__)
assistant_bp = Blueprint("assistant", __name__, url_prefix="/api/assistant")


@assistant_bp.post("/query")
@jwt_optional
def query_assistant():
    data = request.get_json(silent=True) or {}
    query_text = sanitize_text(data.get("query"), max_len=600)
    if not query_text:
        return jsonify({"success": False, "error": "Please enter or speak a question."}), 400

    requested_lang = data.get("language")
    input_mode = str(data.get("input_mode", "text")).strip().lower()

    result = nlp_engine.process_query(
        query=query_text,
        requested_language=requested_lang,
        input_mode=input_mode,
        user=g.current_user,
    )
    return jsonify({"success": True, **result})


@assistant_bp.post("/tts")
def synthesize_tts():
    """Synthesize spoken MP3 audio for English, Tamil, or Hindi assistant responses."""
    data = request.get_json(silent=True) or {}
    raw_text = sanitize_text(data.get("text"), max_len=2000)
    if not raw_text:
        return jsonify({"success": False, "error": "Text is required for speech playback."}), 400

    requested_lang = data.get("language")
    detected_lang = detect_script_language(raw_text)
    lang = normalize_lang(requested_lang, default=detected_lang) if requested_lang else detected_lang
    # If text contains Tamil/Hindi script, prefer matching voice even if UI state lagged
    if detected_lang in ("ta", "hi") and lang == "en":
        lang = detected_lang

    try:
        audio_bytes = synthesize_speech_mp3(raw_text, lang=lang)
    except ValueError as exc:
        return jsonify({"success": False, "error": str(exc)}), 400
    except Exception as exc:
        logger.warning("Server-side TTS synthesis failed for lang=%s: %s", lang, exc)
        return (
            jsonify(
                {
                    "success": False,
                    "error": "Audio synthesis service is temporarily unavailable.",
                }
            ),
            502,
        )

    return Response(
        audio_bytes,
        status=200,
        mimetype="audio/mpeg",
        headers={
            "Cache-Control": "no-store",
            "X-TTS-Language": lang,
        },
    )


@assistant_bp.get("/history")
@jwt_required
def list_history():
    limit = min(max(request.args.get("limit", default=50, type=int), 1), 200)
    search = sanitize_text(request.args.get("q"), max_len=100)

    q = Conversation.query.filter_by(user_id=g.current_user.id)
    if search:
        like_term = f"%{search}%"
        q = q.filter(
            (Conversation.query_text.ilike(like_term))
            | (Conversation.response_text.ilike(like_term))
            | (Conversation.detected_intent.ilike(like_term))
        )

    items = [c.to_dict() for c in q.order_by(Conversation.created_at.desc()).limit(limit).all()]
    return jsonify({"success": True, "count": len(items), "items": items})


@assistant_bp.delete("/history/<int:conversation_id>")
@jwt_required
def delete_history_item(conversation_id: int):
    item = Conversation.query.filter_by(id=conversation_id, user_id=g.current_user.id).first()
    if not item:
        return jsonify({"success": False, "error": "Conversation not found."}), 404
    db.session.delete(item)
    db.session.commit()
    return jsonify({"success": True, "message": "Conversation deleted."})


@assistant_bp.delete("/history")
@jwt_required
def clear_history():
    deleted = Conversation.query.filter_by(user_id=g.current_user.id).delete()
    db.session.commit()
    return jsonify({"success": True, "deleted_count": deleted, "message": "History cleared."})
