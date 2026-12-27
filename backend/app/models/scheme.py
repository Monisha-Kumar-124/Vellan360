"""GovernmentScheme ORM model."""

from datetime import datetime, timezone

from app.extensions import db


def utcnow() -> datetime:
    return datetime.now(timezone.utc)


class GovernmentScheme(db.Model):
    __tablename__ = "government_schemes"

    id = db.Column(db.Integer, primary_key=True)
    code = db.Column(db.String(60), unique=True, nullable=False, index=True)
    level = db.Column(db.String(20), nullable=False, index=True)  # central | state
    state_name = db.Column(db.String(80), nullable=True, index=True)

    name_en = db.Column(db.String(160), nullable=False)
    name_ta = db.Column(db.String(220), nullable=False)
    name_hi = db.Column(db.String(220), nullable=False)

    description_en = db.Column(db.Text, nullable=False)
    description_ta = db.Column(db.Text, nullable=False)
    description_hi = db.Column(db.Text, nullable=False)

    eligibility_en = db.Column(db.Text, nullable=False)
    eligibility_ta = db.Column(db.Text, nullable=False)
    eligibility_hi = db.Column(db.Text, nullable=False)

    benefits_en = db.Column(db.Text, nullable=False)
    benefits_ta = db.Column(db.Text, nullable=False)
    benefits_hi = db.Column(db.Text, nullable=False)

    documents_en = db.Column(db.Text, nullable=False)
    documents_ta = db.Column(db.Text, nullable=False)
    documents_hi = db.Column(db.Text, nullable=False)

    application_process_en = db.Column(db.Text, nullable=False)
    application_process_ta = db.Column(db.Text, nullable=False)
    application_process_hi = db.Column(db.Text, nullable=False)

    official_url = db.Column(db.String(255), nullable=False)
    source_name = db.Column(db.String(200), nullable=False)
    last_verified_date = db.Column(db.String(20), nullable=False)
    created_at = db.Column(db.DateTime(timezone=True), default=utcnow, nullable=False)

    def _loc(self, field: str, lang: str) -> str:
        lang = lang if lang in ("en", "ta", "hi") else "en"
        return getattr(self, f"{field}_{lang}") or getattr(self, f"{field}_en")

    def to_dict(self, lang: str = "en") -> dict:
        return {
            "id": self.id,
            "code": self.code,
            "level": self.level,
            "state_name": self.state_name,
            "name": self._loc("name", lang),
            "name_en": self.name_en,
            "description": self._loc("description", lang),
            "eligibility": self._loc("eligibility", lang),
            "benefits": self._loc("benefits", lang),
            "documents": self._loc("documents", lang),
            "application_process": self._loc("application_process", lang),
            "official_url": self.official_url,
            "source_name": self.source_name,
            "last_verified_date": self.last_verified_date,
        }
