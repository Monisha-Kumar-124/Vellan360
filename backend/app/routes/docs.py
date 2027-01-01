"""Health check and lightweight API documentation routes."""

from flask import Blueprint, current_app, jsonify
from sqlalchemy import text

from app.extensions import db

docs_bp = Blueprint("docs", __name__, url_prefix="/api")

API_CATALOG = [
    {"method": "GET", "path": "/api/health", "auth": False, "description": "Service health & feature flags"},
    {"method": "GET", "path": "/api/docs", "auth": False, "description": "REST API endpoint documentation"},
    {"method": "POST", "path": "/api/auth/register", "auth": False, "description": "Register a farmer account"},
    {"method": "POST", "path": "/api/auth/login", "auth": False, "description": "Authenticate and issue JWT"},
    {"method": "POST", "path": "/api/auth/logout", "auth": True, "description": "Logout current session"},
    {"method": "GET", "path": "/api/auth/me", "auth": True, "description": "Fetch current authenticated user"},
    {"method": "GET", "path": "/api/profile", "auth": True, "description": "Get farmer profile"},
    {"method": "PUT", "path": "/api/profile", "auth": True, "description": "Update farmer profile"},
    {"method": "GET", "path": "/api/dashboard", "auth": True, "description": "Personalized dashboard payload"},
    {"method": "POST", "path": "/api/assistant/query", "auth": False, "description": "Multilingual NLP assistant query"},
    {"method": "POST", "path": "/api/assistant/tts", "auth": False, "description": "Server-side EN/TA/HI MP3 text-to-speech synthesis"},
    {"method": "GET", "path": "/api/assistant/history", "auth": True, "description": "List farmer conversation history"},
    {"method": "DELETE", "path": "/api/assistant/history/<id>", "auth": True, "description": "Delete single conversation"},
    {"method": "DELETE", "path": "/api/assistant/history", "auth": True, "description": "Clear conversation history"},
    {"method": "GET", "path": "/api/crops", "auth": False, "description": "List supported crops (EN/TA/HI)"},
    {"method": "GET", "path": "/api/crops/recommendations", "auth": False, "description": "Crop suitability recommendations"},
    {"method": "GET", "path": "/api/crops/<slug>", "auth": False, "description": "Detailed crop cultivation guide"},
    {"method": "GET", "path": "/api/fertilizer/options", "auth": False, "description": "Allowed soil/stage filter options"},
    {"method": "POST", "path": "/api/fertilizer/recommend", "auth": False, "description": "Educational fertilizer guidance"},
    {"method": "GET", "path": "/api/diseases", "auth": False, "description": "List symptom-based disease guides"},
    {"method": "POST", "path": "/api/diseases/diagnose", "auth": False, "description": "Symptom matching (optional reference image)"},
    {"method": "GET", "path": "/api/weather", "auth": False, "description": "OpenWeatherMap proxy with cache fallback"},
    {"method": "GET", "path": "/api/schemes", "auth": False, "description": "Verified Indian govt agricultural schemes"},
    {"method": "GET", "path": "/api/marketplace/prices", "auth": False, "description": "Filterable sample market prices"},
    {"method": "GET", "path": "/api/marketplace/compare", "auth": False, "description": "Cross-district crop price comparison"},
    {"method": "GET", "path": "/api/notifications", "auth": True, "description": "List farmer notifications"},
    {"method": "PATCH", "path": "/api/notifications/<id>/read", "auth": True, "description": "Mark notification as read"},
    {"method": "POST", "path": "/api/notifications/read-all", "auth": True, "description": "Mark all notifications read"},
]


@docs_bp.get("/health")
def health():
    db_ok = True
    try:
        db.session.execute(text("SELECT 1"))
    except Exception:
        db_ok = False

    provider = current_app.config.get("AI_PROVIDER", "none")
    openweather_configured = bool(current_app.config.get("OPENWEATHER_API_KEY", "").strip())

    return (
        jsonify(
            {
                "success": db_ok,
                "service": current_app.config.get("APP_NAME", "Vellan360"),
                "version": current_app.config.get("APP_VERSION", "2.0.0"),
                "database": "connected" if db_ok else "error",
                "features": {
                    "languages": ["en", "ta", "hi"],
                    "openweather_configured": openweather_configured,
                    "llm_provider": provider if provider in ("openai", "gemini") else "local_nlp_kb",
                    "vision_model_available": False,
                    "market_data_mode": "demonstration_sample_data",
                },
            }
        ),
        200 if db_ok else 503,
    )


@docs_bp.get("/docs")
def api_docs():
    return jsonify(
        {
            "success": True,
            "title": "Vellan360 REST API Documentation",
            "version": current_app.config.get("APP_VERSION", "2.0.0"),
            "endpoints": API_CATALOG,
        }
    )
