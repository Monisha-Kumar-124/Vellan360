"""Verified Indian government agricultural schemes routes."""

from flask import Blueprint, jsonify, request

from app.models.scheme import GovernmentScheme
from app.utils.localization import normalize_lang
from app.utils.validators import sanitize_text

schemes_bp = Blueprint("schemes", __name__, url_prefix="/api/schemes")


@schemes_bp.get("")
def list_schemes():
    lang = normalize_lang(request.args.get("lang"), "en")
    level = sanitize_text(request.args.get("level"), 20).lower()
    state = sanitize_text(request.args.get("state"), 80)
    search = sanitize_text(request.args.get("q"), 100)

    q = GovernmentScheme.query
    if level in ("central", "state"):
        q = q.filter(GovernmentScheme.level == level)
    if state:
        q = q.filter(
            (GovernmentScheme.state_name.ilike(f"%{state}%"))
            | (GovernmentScheme.state_name == "All India")
        )
    if search:
        like = f"%{search}%"
        q = q.filter(
            (GovernmentScheme.name_en.ilike(like))
            | (GovernmentScheme.name_ta.ilike(like))
            | (GovernmentScheme.name_hi.ilike(like))
            | (GovernmentScheme.description_en.ilike(like))
        )

    items = [s.to_dict(lang) for s in q.order_by(GovernmentScheme.level.asc(), GovernmentScheme.id.asc()).all()]
    return jsonify({"success": True, "language": lang, "count": len(items), "items": items})
