"""Farmer marketplace prices and district comparison routes (explicitly demo-labeled)."""

from flask import Blueprint, jsonify, request

from app.models.crop import Crop
from app.models.market import MarketPrice
from app.utils.localization import normalize_lang
from app.utils.seed_schemes_market import DEMO_SOURCE_LABEL
from app.utils.validators import sanitize_text

marketplace_bp = Blueprint("marketplace", __name__, url_prefix="/api/marketplace")


@marketplace_bp.get("/prices")
def list_prices():
    lang = normalize_lang(request.args.get("lang"), "en")
    crop_slug = sanitize_text(request.args.get("crop"), 60).lower()
    district = sanitize_text(request.args.get("district"), 80)
    state = sanitize_text(request.args.get("state"), 80)
    search = sanitize_text(request.args.get("q"), 80)

    q = MarketPrice.query
    if crop_slug and crop_slug != "all":
        crop = Crop.query.filter_by(slug=crop_slug).first()
        if crop:
            q = q.filter(MarketPrice.crop_id == crop.id)
        else:
            return jsonify(
                {
                    "success": True,
                    "is_demo_data": True,
                    "data_source_label": DEMO_SOURCE_LABEL,
                    "count": 0,
                    "items": [],
                }
            )

    if district and district.lower() != "all":
        q = q.filter(MarketPrice.district.ilike(f"%{district}%"))
    if state and state.lower() != "all":
        q = q.filter(MarketPrice.state.ilike(f"%{state}%"))
    if search:
        like = f"%{search}%"
        q = q.filter(
            (MarketPrice.market_name.ilike(like))
            | (MarketPrice.district.ilike(like))
            | (MarketPrice.crop_name_en.ilike(like))
            | (MarketPrice.crop_name_ta.ilike(like))
            | (MarketPrice.crop_name_hi.ilike(like))
        )

    rows = q.order_by(MarketPrice.crop_id.asc(), MarketPrice.price_per_quintal.desc()).all()
    districts = sorted({r.district for r in MarketPrice.query.all()})

    return jsonify(
        {
            "success": True,
            "language": lang,
            "is_demo_data": True,
            "data_source_label": DEMO_SOURCE_LABEL,
            "available_districts": districts,
            "count": len(rows),
            "items": [r.to_dict(lang) for r in rows],
        }
    )


@marketplace_bp.get("/compare")
def compare_prices():
    lang = normalize_lang(request.args.get("lang"), "en")
    crop_slug = sanitize_text(request.args.get("crop"), 60).lower() or "paddy"
    crop = Crop.query.filter_by(slug=crop_slug).first()
    if not crop:
        return jsonify({"success": False, "error": f"Crop '{crop_slug}' not found."}), 404

    rows = (
        MarketPrice.query.filter_by(crop_id=crop.id)
        .order_by(MarketPrice.price_per_quintal.desc())
        .all()
    )
    items = [r.to_dict(lang) for r in rows]
    summary = {}
    if items:
        prices = [i["price_per_quintal"] for i in items]
        summary = {
            "highest_market": items[0]["market_name"],
            "highest_district": items[0]["district"],
            "highest_price_quintal": max(prices),
            "lowest_market": items[-1]["market_name"],
            "lowest_district": items[-1]["district"],
            "lowest_price_quintal": min(prices),
            "average_price_quintal": round(sum(prices) / len(prices), 2),
            "spread_quintal": round(max(prices) - min(prices), 2),
        }

    return jsonify(
        {
            "success": True,
            "crop_slug": crop.slug,
            "crop_name": crop._loc("name", lang),
            "is_demo_data": True,
            "data_source_label": DEMO_SOURCE_LABEL,
            "summary": summary,
            "markets": items,
        }
    )
