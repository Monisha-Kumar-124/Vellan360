"""Agricultural notifications routes."""

from flask import Blueprint, g, jsonify, request
from sqlalchemy import or_

from app.extensions import db
from app.models.notification import Notification
from app.utils.auth_decorator import jwt_required
from app.utils.localization import normalize_lang

notifications_bp = Blueprint("notifications", __name__, url_prefix="/api/notifications")


@notifications_bp.get("")
@jwt_required
def list_notifications():
    profile = g.current_user.profile
    lang = normalize_lang(
        request.args.get("lang"),
        profile.preferred_language if profile else "en",
    )
    items = (
        Notification.query.filter(
            or_(Notification.user_id == g.current_user.id, Notification.user_id.is_(None))
        )
        .order_by(Notification.created_at.desc())
        .limit(50)
        .all()
    )
    unread_count = sum(1 for n in items if not n.is_read)
    return jsonify(
        {
            "success": True,
            "unread_count": unread_count,
            "count": len(items),
            "items": [n.to_dict(lang) for n in items],
        }
    )


@notifications_bp.patch("/<int:notification_id>/read")
@jwt_required
def mark_read(notification_id: int):
    notif = Notification.query.filter(
        Notification.id == notification_id,
        or_(Notification.user_id == g.current_user.id, Notification.user_id.is_(None)),
    ).first()
    if not notif:
        return jsonify({"success": False, "error": "Notification not found."}), 404
    notif.is_read = True
    db.session.commit()
    return jsonify({"success": True, "id": notif.id, "is_read": True})


@notifications_bp.post("/read-all")
@jwt_required
def mark_all_read():
    Notification.query.filter(
        or_(Notification.user_id == g.current_user.id, Notification.user_id.is_(None)),
        Notification.is_read.is_(False),
    ).update({"is_read": True}, synchronize_session=False)
    db.session.commit()
    return jsonify({"success": True, "message": "All notifications marked as read."})
