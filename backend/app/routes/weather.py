"""Weather forecast proxy route (keeps OPENWEATHER_API_KEY strictly server-side)."""

from flask import Blueprint, g, jsonify, request

from app.services.weather_service import get_weather_for_location
from app.utils.auth_decorator import jwt_optional
from app.utils.validators import sanitize_text

weather_bp = Blueprint("weather", __name__, url_prefix="/api/weather")


@weather_bp.get("")
@jwt_optional
def get_weather():
    location = sanitize_text(request.args.get("location"), 120)
    if not location and g.current_user and g.current_user.profile:
        location = f"{g.current_user.profile.district}, {g.current_user.profile.state}"
    if not location:
        location = "Thanjavur, Tamil Nadu"

    result = get_weather_for_location(location)
    status_code = 200 if result["status"] in ("live", "cached") else 200
    return jsonify({"success": result["status"] in ("live", "cached"), **result}), status_code
