"""Crop insights and crop recommendation routes."""

from flask import Blueprint, jsonify, request

from app.models.crop import Crop, CropRecommendation
from app.utils.localization import normalize_lang
from app.utils.validators import sanitize_text

crops_bp = Blueprint("crops", __name__, url_prefix="/api/crops")


@crops_bp.get("")
def list_crops():
    lang = normalize_lang(request.args.get("lang"), "en")
    category = sanitize_text(request.args.get("category"), 40).lower()
    search = sanitize_text(request.args.get("q"), 80).lower()

    q = Crop.query
    if category and category != "all":
        q = q.filter(Crop.category == category)
    if search:
        like = f"%{search}%"
        q = q.filter(
            (Crop.name_en.ilike(like))
            | (Crop.name_ta.ilike(like))
            | (Crop.name_hi.ilike(like))
            | (Crop.slug.ilike(like))
        )

    crops = q.order_by(Crop.id.asc()).all()
    return jsonify(
        {
            "success": True,
            "language": lang,
            "count": len(crops),
            "items": [c.to_dict(lang) for c in crops],
        }
    )


@crops_bp.get("/recommendations")
def crop_recommendations():
    lang = normalize_lang(request.args.get("lang"), "en")
    soil = sanitize_text(request.args.get("soil_type"), 40).lower()
    season = sanitize_text(request.args.get("season"), 40).lower()

    q = CropRecommendation.query
    if soil:
        q = q.filter(CropRecommendation.soil_type == soil)
    if season:
        q = q.filter(CropRecommendation.season == season)

    recs = q.order_by(CropRecommendation.suitability_score.desc()).all()
    return jsonify(
        {
            "success": True,
            "count": len(recs),
            "items": [r.to_dict(lang) for r in recs],
        }
    )


@crops_bp.get("/<string:slug>")
def get_crop_detail(slug: str):
    lang = normalize_lang(request.args.get("lang"), "en")
    crop = Crop.query.filter_by(slug=slug.lower().strip()).first()
    if not crop:
        return jsonify({"success": False, "error": f"Crop '{slug}' not found."}), 404
    return jsonify({"success": True, "crop": crop.to_dict(lang)})
