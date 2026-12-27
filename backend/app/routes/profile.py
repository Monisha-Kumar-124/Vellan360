"""Farmer profile viewing and update routes."""

from flask import Blueprint, g, jsonify, request

from app.extensions import db
from app.utils.auth_decorator import jwt_required
from app.utils.localization import normalize_lang
from app.utils.validators import sanitize_text, validate_profile_update

profile_bp = Blueprint("profile", __name__, url_prefix="/api/profile")


@profile_bp.get("")
@jwt_required
def get_profile():
    profile = g.current_user.profile
    if not profile:
        return jsonify({"success": False, "error": "Profile not found."}), 404
    return jsonify({"success": True, "profile": profile.to_dict()})


@profile_bp.put("")
@jwt_required
def update_profile():
    profile = g.current_user.profile
    if not profile:
        return jsonify({"success": False, "error": "Profile not found."}), 404

    data = request.get_json(silent=True) or {}
    is_valid, errors = validate_profile_update(data)
    if not is_valid:
        return jsonify({"success": False, "error": "Validation failed.", "details": errors}), 422

    editable = ("full_name", "phone", "village", "district", "state")
    for field in editable:
        if field in data and sanitize_text(data[field]):
            setattr(profile, field, sanitize_text(data[field], 120))

    if "preferred_language" in data:
        profile.preferred_language = normalize_lang(data["preferred_language"], profile.preferred_language)
    if "primary_crop" in data and sanitize_text(data["primary_crop"]):
        profile.primary_crop = sanitize_text(data["primary_crop"], 60).lower()

    db.session.commit()
    return jsonify(
        {
            "success": True,
            "message": "Profile updated successfully.",
            "profile": profile.to_dict(),
        }
    )
