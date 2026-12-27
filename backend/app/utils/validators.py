"""Request input validation helpers."""

import re

from app.utils.localization import SUPPORTED_LANGUAGES

EMAIL_REGEX = re.compile(r"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$")
PHONE_REGEX = re.compile(r"^\+?[0-9\-\s]{8,15}$")

VALID_CROPS = (
    "paddy",
    "groundnut",
    "sugarcane",
    "cotton",
    "tomato",
    "banana",
    "maize",
    "coconut",
)


def validate_registration(data: dict) -> tuple[bool, dict]:
    """Validate farmer registration payload. Returns (is_valid, errors_dict)."""
    errors: dict[str, str] = {}
    if not isinstance(data, dict):
        return False, {"payload": "JSON object required."}

    required = [
        "full_name",
        "email",
        "password",
        "phone",
        "village",
        "district",
        "state",
        "preferred_language",
        "primary_crop",
    ]
    for field in required:
        val = str(data.get(field, "")).strip()
        if not val:
            errors[field] = f"{field.replace('_', ' ').title()} is required."

    email = str(data.get("email", "")).strip().lower()
    if email and not EMAIL_REGEX.match(email):
        errors["email"] = "Please provide a valid email address."

    password = str(data.get("password", ""))
    if password and len(password) < 8:
        errors["password"] = "Password must be at least 8 characters long."

    phone = str(data.get("phone", "")).strip()
    if phone and not PHONE_REGEX.match(phone):
        errors["phone"] = "Please provide a valid phone number (8-15 digits)."

    lang = str(data.get("preferred_language", "")).strip().lower()
    if lang and lang not in SUPPORTED_LANGUAGES:
        errors["preferred_language"] = "Preferred language must be en, ta, or hi."

    full_name = str(data.get("full_name", "")).strip()
    if full_name and len(full_name) < 2:
        errors["full_name"] = "Full name must be at least 2 characters."

    return len(errors) == 0, errors


def validate_profile_update(data: dict) -> tuple[bool, dict]:
    """Validate profile update fields."""
    errors: dict[str, str] = {}
    if not isinstance(data, dict):
        return False, {"payload": "JSON object required."}

    if "phone" in data and str(data["phone"]).strip():
        if not PHONE_REGEX.match(str(data["phone"]).strip()):
            errors["phone"] = "Please provide a valid phone number."

    if "preferred_language" in data:
        lang = str(data["preferred_language"]).strip().lower()
        if lang not in SUPPORTED_LANGUAGES:
            errors["preferred_language"] = "Language must be en, ta, or hi."

    if "full_name" in data and len(str(data["full_name"]).strip()) < 2:
        errors["full_name"] = "Full name must be at least 2 characters."

    return len(errors) == 0, errors


def sanitize_text(value: str | None, max_len: int = 500) -> str:
    if not value:
        return ""
    return str(value).strip()[:max_len]
