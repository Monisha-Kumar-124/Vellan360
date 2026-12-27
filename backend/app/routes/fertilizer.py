"""Fertilizer educational guidance routes."""

from flask import Blueprint, jsonify, request

from app.services.advisory_service import build_fertilizer_recommendation
from app.utils.localization import normalize_lang

fertilizer_bp = Blueprint("fertilizer", __name__, url_prefix="/api/fertilizer")


@fertilizer_bp.get("/options")
def fertilizer_options():
    return jsonify(
        {
            "success": True,
            "soil_types": ["loamy", "clay", "sandy", "red", "black", "alluvial"],
            "soil_conditions": ["normal", "acidic", "alkaline", "saline", "low_organic", "waterlogged"],
            "growth_stages": ["basal", "vegetative", "flowering", "fruiting_maturity"],
        }
    )


@fertilizer_bp.post("/recommend")
def recommend_fertilizer():
    data = request.get_json(silent=True) or {}
    crop_slug = str(data.get("crop", "")).strip().lower()
    if not crop_slug:
        return jsonify({"success": False, "error": "Crop is required."}), 400

    soil_type = str(data.get("soil_type", "loamy")).strip().lower()
    soil_condition = str(data.get("soil_condition", "normal")).strip().lower()
    growth_stage = str(data.get("growth_stage", "basal")).strip().lower()
    location = str(data.get("location", "")).strip()
    lang = normalize_lang(data.get("language"), "en")

    rec = build_fertilizer_recommendation(
        crop_slug=crop_slug,
        soil_type=soil_type,
        soil_condition=soil_condition,
        growth_stage=growth_stage,
        location=location,
        lang=lang,
    )
    if not rec:
        return jsonify({"success": False, "error": f"Crop '{crop_slug}' not found."}), 404

    return jsonify({"success": True, "recommendation": rec})
