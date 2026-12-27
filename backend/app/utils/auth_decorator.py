"""JWT creation, decoding, and Flask route authentication decorators."""

from datetime import datetime, timezone
from functools import wraps

import jwt
from flask import current_app, g, jsonify, request

from app.extensions import db
from app.models.user import User


def create_access_token(user: User) -> str:
    """Create a signed JWT token for an authenticated user."""
    now = datetime.now(timezone.utc)
    exp = now + current_app.config["JWT_EXPIRATION_DELTA"]
    payload = {
        "sub": str(user.id),
        "email": user.email,
        "iat": int(now.timestamp()),
        "exp": int(exp.timestamp()),
    }
    return jwt.encode(payload, current_app.config["JWT_SECRET_KEY"], algorithm="HS256")


def decode_access_token(token: str) -> dict | None:
    """Decode and validate a JWT Bearer token."""
    try:
        return jwt.decode(token, current_app.config["JWT_SECRET_KEY"], algorithms=["HS256"])
    except jwt.PyJWTError:
        return None


def _extract_token() -> str | None:
    auth_header = request.headers.get("Authorization", "").strip()
    if auth_header.lower().startswith("bearer "):
        return auth_header[7:].strip()
    return None


def _load_user_from_token() -> User | None:
    token = _extract_token()
    if not token:
        return None
    payload = decode_access_token(token)
    if not payload or "sub" not in payload:
        return None
    try:
        user_id = int(payload["sub"])
    except (TypeError, ValueError):
        return None
    user = db.session.get(User, user_id)
    if not user or not user.is_active:
        return None
    return user


def jwt_required(fn):
    """Require a valid JWT Bearer token and bind g.current_user."""

    @wraps(fn)
    def wrapper(*args, **kwargs):
        user = _load_user_from_token()
        if not user:
            return (
                jsonify(
                    {
                        "success": False,
                        "error": "Authentication required. Please log in with a valid token.",
                    }
                ),
                401,
            )
        g.current_user = user
        return fn(*args, **kwargs)

    return wrapper


def jwt_optional(fn):
    """Attach g.current_user if a valid token is present, otherwise None."""

    @wraps(fn)
    def wrapper(*args, **kwargs):
        g.current_user = _load_user_from_token()
        return fn(*args, **kwargs)

    return wrapper
