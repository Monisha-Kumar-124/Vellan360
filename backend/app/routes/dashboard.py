"""Personalized farmer dashboard aggregation route."""

from flask import Blueprint, g, jsonify, request
from sqlalchemy import or_

from app.models.conversation import Conversation
from app.models.crop import Crop
from app.models.market import MarketPrice
from app.models.notification import Notification
from app.services.weather_service import get_weather_for_location
from app.utils.auth_decorator import jwt_required
from app.utils.localization import normalize_lang

dashboard_bp = Blueprint("dashboard", __name__, url_prefix="/api/dashboard")


@dashboard_bp.get("")
@jwt_required
def get_dashboard():
    user = g.current_user
    profile = user.profile
    lang = normalize_lang(
        request.args.get("lang"),
        profile.preferred_language if profile else "en",
    )
    district = profile.district if profile else "Thanjavur"
    state = profile.state if profile else "Tamil Nadu"
    primary_crop_slug = (profile.primary_crop if profile else "paddy").lower()

    weather_result = get_weather_for_location(f"{district}, {state}")

    crop = Crop.query.filter_by(slug=primary_crop_slug).first() or Crop.query.first()
    crop_summary = crop.to_summary(lang) if crop else None

    notifications_q = Notification.query.filter(
        or_(Notification.user_id == user.id, Notification.user_id.is_(None))
    ).order_by(Notification.created_at.desc())
    unread_count = notifications_q.filter(Notification.is_read.is_(False)).count()
    top_notifications = [n.to_dict(lang) for n in notifications_q.limit(4).all()]

    market_q = MarketPrice.query
    if crop:
        market_q = market_q.filter_by(crop_id=crop.id)
    market_prices = [m.to_dict(lang) for m in market_q.limit(3).all()]

    recent_conversations = [
        c.to_dict()
        for c in Conversation.query.filter_by(user_id=user.id)
        .order_by(Conversation.created_at.desc())
        .limit(5)
        .all()
    ]

    return jsonify(
        {
            "success": True,
            "farmer": {
                "full_name": profile.full_name if profile else user.email,
                "district": district,
                "state": state,
                "village": profile.village if profile else "",
                "primary_crop": primary_crop_slug,
                "preferred_language": profile.preferred_language if profile else "en",
            },
            "weather": weather_result,
            "primary_crop": crop_summary,
            "notifications": {
                "unread_count": unread_count,
                "items": top_notifications,
            },
            "market_summary": {
                "is_demo_data": True,
                "data_source_label": "Demonstration Sample Data (Not Live Mandi Feed)",
                "items": market_prices,
            },
            "recent_conversations": recent_conversations,
        }
    )
