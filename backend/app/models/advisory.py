"""FertilizerGuide and DiseaseGuide ORM models."""

import json
from datetime import datetime, timezone

from app.extensions import db


def utcnow() -> datetime:
    return datetime.now(timezone.utc)


class FertilizerGuide(db.Model):
    __tablename__ = "fertilizer_guides"

    id = db.Column(db.Integer, primary_key=True)
    crop_id = db.Column(
        db.Integer,
        db.ForeignKey("crops.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    soil_type = db.Column(db.String(60), nullable=False, index=True)
    soil_condition = db.Column(db.String(60), nullable=False, default="normal")
    growth_stage = db.Column(db.String(60), nullable=False, index=True)

    guidance_en = db.Column(db.Text, nullable=False)
    guidance_ta = db.Column(db.Text, nullable=False)
    guidance_hi = db.Column(db.Text, nullable=False)

    nutrients_info_en = db.Column(db.Text, nullable=False)
    nutrients_info_ta = db.Column(db.Text, nullable=False)
    nutrients_info_hi = db.Column(db.Text, nullable=False)

    application_timing_en = db.Column(db.Text, nullable=False)
    application_timing_ta = db.Column(db.Text, nullable=False)
    application_timing_hi = db.Column(db.Text, nullable=False)

    precautions_en = db.Column(db.Text, nullable=False)
    precautions_ta = db.Column(db.Text, nullable=False)
    precautions_hi = db.Column(db.Text, nullable=False)

    organic_alternatives_en = db.Column(db.Text, nullable=False)
    organic_alternatives_ta = db.Column(db.Text, nullable=False)
    organic_alternatives_hi = db.Column(db.Text, nullable=False)

    is_educational_general = db.Column(db.Boolean, default=True, nullable=False)
    lab_disclaimer_en = db.Column(db.Text, nullable=False)
    lab_disclaimer_ta = db.Column(db.Text, nullable=False)
    lab_disclaimer_hi = db.Column(db.Text, nullable=False)
    created_at = db.Column(db.DateTime(timezone=True), default=utcnow, nullable=False)

    crop = db.relationship("Crop", back_populates="fertilizer_guides")

    def _loc(self, field: str, lang: str) -> str:
        lang = lang if lang in ("en", "ta", "hi") else "en"
        return getattr(self, f"{field}_{lang}") or getattr(self, f"{field}_en")

    def to_dict(self, lang: str = "en") -> dict:
        return {
            "id": self.id,
            "crop_slug": self.crop.slug if self.crop else None,
            "crop_name": self.crop._loc("name", lang) if self.crop else None,
            "soil_type": self.soil_type,
            "soil_condition": self.soil_condition,
            "growth_stage": self.growth_stage,
            "guidance": self._loc("guidance", lang),
            "nutrients_info": self._loc("nutrients_info", lang),
            "application_timing": self._loc("application_timing", lang),
            "precautions": self._loc("precautions", lang),
            "organic_alternatives": self._loc("organic_alternatives", lang),
            "is_educational_general": self.is_educational_general,
            "recommendation_type": "general_educational_guidance",
            "lab_disclaimer": self._loc("lab_disclaimer", lang),
        }


class DiseaseGuide(db.Model):
    __tablename__ = "disease_guides"

    id = db.Column(db.Integer, primary_key=True)
    crop_id = db.Column(
        db.Integer,
        db.ForeignKey("crops.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    code = db.Column(db.String(80), unique=True, nullable=False, index=True)
    category = db.Column(db.String(40), nullable=False)  # fungal | bacterial | viral | pest
    severity = db.Column(db.String(20), nullable=False, default="moderate")
    symptoms_json = db.Column(db.Text, nullable=False)

    name_en = db.Column(db.String(120), nullable=False)
    name_ta = db.Column(db.String(160), nullable=False)
    name_hi = db.Column(db.String(160), nullable=False)

    causes_en = db.Column(db.Text, nullable=False)
    causes_ta = db.Column(db.Text, nullable=False)
    causes_hi = db.Column(db.Text, nullable=False)

    prevention_en = db.Column(db.Text, nullable=False)
    prevention_ta = db.Column(db.Text, nullable=False)
    prevention_hi = db.Column(db.Text, nullable=False)

    management_en = db.Column(db.Text, nullable=False)
    management_ta = db.Column(db.Text, nullable=False)
    management_hi = db.Column(db.Text, nullable=False)
    created_at = db.Column(db.DateTime(timezone=True), default=utcnow, nullable=False)

    crop = db.relationship("Crop", back_populates="disease_guides")

    def get_symptoms(self) -> list[dict]:
        try:
            return json.loads(self.symptoms_json)
        except (TypeError, json.JSONDecodeError):
            return []

    def _loc(self, field: str, lang: str) -> str:
        lang = lang if lang in ("en", "ta", "hi") else "en"
        return getattr(self, f"{field}_{lang}") or getattr(self, f"{field}_en")

    def to_dict(self, lang: str = "en") -> dict:
        lang = lang if lang in ("en", "ta", "hi") else "en"
        symptoms = [
            {"key": s["key"], "label": s.get(lang) or s.get("en", s["key"])}
            for s in self.get_symptoms()
        ]
        return {
            "id": self.id,
            "code": self.code,
            "crop_slug": self.crop.slug if self.crop else None,
            "crop_name": self.crop._loc("name", lang) if self.crop else None,
            "name": self._loc("name", lang),
            "category": self.category,
            "severity": self.severity,
            "symptoms": symptoms,
            "causes": self._loc("causes", lang),
            "prevention": self._loc("prevention", lang),
            "management": self._loc("management", lang),
        }
