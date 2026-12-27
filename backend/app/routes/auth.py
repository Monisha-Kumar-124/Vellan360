"""Authentication routes: register, login, logout, current user."""

from flask import Blueprint, g, jsonify, request

from app.extensions import db
from app.models.notification import Notification
from app.models.user import FarmerProfile, User
from app.utils.auth_decorator import create_access_token, jwt_required
from app.utils.localization import normalize_lang
from app.utils.validators import validate_registration

auth_bp = Blueprint("auth", __name__, url_prefix="/api/auth")


@auth_bp.post("/register")
def register():
    data = request.get_json(silent=True) or {}
    is_valid, errors = validate_registration(data)
    if not is_valid:
        return jsonify({"success": False, "error": "Validation failed.", "details": errors}), 422

    email = data["email"].strip().lower()
    if User.query.filter_by(email=email).first():
        return (
            jsonify({"success": False, "error": "An account with this email already exists."}),
            409,
        )

    user = User(email=email, is_active=True)
    user.set_password(data["password"])
    db.session.add(user)
    db.session.flush()

    full_name = data["full_name"].strip()
    primary_crop = data["primary_crop"].strip().lower()
    profile = FarmerProfile(
        user_id=user.id,
        full_name=full_name,
        phone=data["phone"].strip(),
        village=data["village"].strip(),
        district=data["district"].strip(),
        state=data["state"].strip(),
        preferred_language=normalize_lang(data.get("preferred_language"), "en"),
        primary_crop=primary_crop,
    )
    db.session.add(profile)

    welcome = Notification(
        user_id=user.id,
        category="system",
        title_en=f"Welcome to Vellan360, {full_name}!",
        title_ta=f"Vellan360-க்கு வரவேற்கிறோம், {full_name}!",
        title_hi=f"Vellan360 में आपका स्वागत है, {full_name}!",
        body_en=(
            f"Your profile is personalized for {profile.district}, {profile.state} "
            f"with primary crop {primary_crop.title()}."
        ),
        body_ta=f"உங்கள் சுயவிவரம் {profile.district}, {profile.state} ({primary_crop.title()}) பகுதிக்காக அமைக்கப்பட்டுள்ளது.",
        body_hi=f"आपकी प्रोफाइल {profile.district}, {profile.state} और मुख्य फसल {primary_crop.title()} के लिए सेट की गई है।",
    )
    db.session.add(welcome)
    db.session.commit()

    token = create_access_token(user)
    return (
        jsonify(
            {
                "success": True,
                "message": "Farmer registered successfully.",
                "token": token,
                "user": user.to_dict(),
            }
        ),
        201,
    )


@auth_bp.post("/login")
def login():
    data = request.get_json(silent=True) or {}
    email = str(data.get("email", "")).strip().lower()
    password = str(data.get("password", ""))

    if not email or not password:
        return jsonify({"success": False, "error": "Email and password are required."}), 400

    user = User.query.filter_by(email=email).first()
    if not user or not user.check_password(password):
        return jsonify({"success": False, "error": "Invalid email or password."}), 401

    if not user.is_active:
        return jsonify({"success": False, "error": "Account is deactivated."}), 403

    token = create_access_token(user)
    return jsonify(
        {
            "success": True,
            "message": "Login successful.",
            "token": token,
            "user": user.to_dict(),
        }
    )


@auth_bp.post("/logout")
@jwt_required
def logout():
    # Stateless JWT logout: client discards the stored token.
    return jsonify({"success": True, "message": "Logged out successfully."})


@auth_bp.get("/me")
@jwt_required
def me():
    return jsonify({"success": True, "user": g.current_user.to_dict()})
