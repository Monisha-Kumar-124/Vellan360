"""Conversation ORM model for assistant history."""

from datetime import datetime, timezone

from app.extensions import db


def utcnow() -> datetime:
    return datetime.now(timezone.utc)


class Conversation(db.Model):
    __tablename__ = "conversations"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(
        db.Integer,
        db.ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    query_text = db.Column(db.Text, nullable=False)
    detected_language = db.Column(db.String(5), default="en", nullable=False)
    response_language = db.Column(db.String(5), default="en", nullable=False)
    detected_intent = db.Column(db.String(60), nullable=False, index=True)
    confidence = db.Column(db.Float, default=0.0, nullable=False)
    matched_crop = db.Column(db.String(60), nullable=True)
    response_text = db.Column(db.Text, nullable=False)
    response_source = db.Column(db.String(40), default="local_nlp_kb", nullable=False)
    input_mode = db.Column(db.String(20), default="text", nullable=False)  # voice | text
    created_at = db.Column(db.DateTime(timezone=True), default=utcnow, nullable=False, index=True)

    user = db.relationship("User", back_populates="conversations")

    def to_dict(self) -> dict:
        return {
            "id": self.id,
            "user_id": self.user_id,
            "query_text": self.query_text,
            "detected_language": self.detected_language,
            "response_language": self.response_language,
            "detected_intent": self.detected_intent,
            "confidence": round(self.confidence, 3),
            "matched_crop": self.matched_crop,
            "response_text": self.response_text,
            "response_source": self.response_source,
            "input_mode": self.input_mode,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }
