"""Crop and CropRecommendation ORM models."""

from datetime import datetime, timezone

from app.extensions import db


def utcnow() -> datetime:
    return datetime.now(timezone.utc)


class Crop(db.Model):
    __tablename__ = "crops"

    id = db.Column(db.Integer, primary_key=True)
    slug = db.Column(db.String(60), unique=True, nullable=False, index=True)
    category = db.Column(db.String(40), nullable=False, index=True)
    icon_key = db.Column(db.String(40), nullable=False, default="agriculture")
    duration_days = db.Column(db.String(40), nullable=False)
    water_requirement = db.Column(db.String(40), nullable=False)

    name_en = db.Column(db.String(80), nullable=False)
    name_ta = db.Column(db.String(120), nullable=False)
    name_hi = db.Column(db.String(120), nullable=False)

    season_en = db.Column(db.Text, nullable=False)
    season_ta = db.Column(db.Text, nullable=False)
    season_hi = db.Column(db.Text, nullable=False)

    soil_en = db.Column(db.Text, nullable=False)
    soil_ta = db.Column(db.Text, nullable=False)
    soil_hi = db.Column(db.Text, nullable=False)

    irrigation_en = db.Column(db.Text, nullable=False)
    irrigation_ta = db.Column(db.Text, nullable=False)
    irrigation_hi = db.Column(db.Text, nullable=False)

    fertilizer_schedule_en = db.Column(db.Text, nullable=False)
    fertilizer_schedule_ta = db.Column(db.Text, nullable=False)
    fertilizer_schedule_hi = db.Column(db.Text, nullable=False)

    diseases_en = db.Column(db.Text, nullable=False)
    diseases_ta = db.Column(db.Text, nullable=False)
    diseases_hi = db.Column(db.Text, nullable=False)

    pest_prevention_en = db.Column(db.Text, nullable=False)
    pest_prevention_ta = db.Column(db.Text, nullable=False)
    pest_prevention_hi = db.Column(db.Text, nullable=False)

    harvesting_en = db.Column(db.Text, nullable=False)
    harvesting_ta = db.Column(db.Text, nullable=False)
    harvesting_hi = db.Column(db.Text, nullable=False)

    created_at = db.Column(db.DateTime(timezone=True), default=utcnow, nullable=False)
    updated_at = db.Column(
        db.DateTime(timezone=True), default=utcnow, onupdate=utcnow, nullable=False
    )

    recommendations = db.relationship(
        "CropRecommendation", back_populates="crop", cascade="all, delete-orphan"
    )
    fertilizer_guides = db.relationship(
        "FertilizerGuide", back_populates="crop", cascade="all, delete-orphan"
    )
    disease_guides = db.relationship(
        "DiseaseGuide", back_populates="crop", cascade="all, delete-orphan"
    )
    market_prices = db.relationship(
        "MarketPrice", back_populates="crop", cascade="all, delete-orphan"
    )

    def _loc(self, field: str, lang: str) -> str:
        lang = lang if lang in ("en", "ta", "hi") else "en"
        return getattr(self, f"{field}_{lang}") or getattr(self, f"{field}_en")

    def to_summary(self, lang: str = "en") -> dict:
        return {
            "id": self.id,
            "slug": self.slug,
            "category": self.category,
            "icon_key": self.icon_key,
            "duration_days": self.duration_days,
            "water_requirement": self.water_requirement,
            "name": self._loc("name", lang),
            "name_en": self.name_en,
            "name_ta": self.name_ta,
            "name_hi": self.name_hi,
            "season": self._loc("season", lang),
            "soil": self._loc("soil", lang),
        }

    def to_dict(self, lang: str = "en") -> dict:
        data = self.to_summary(lang)
        data.update(
            {
                "irrigation": self._loc("irrigation", lang),
                "fertilizer_schedule": self._loc("fertilizer_schedule", lang),
                "diseases": self._loc("diseases", lang),
                "pest_prevention": self._loc("pest_prevention", lang),
                "harvesting": self._loc("harvesting", lang),
                "disease_count": len(self.disease_guides),
                "translations": {
                    "en": self._bundle("en"),
                    "ta": self._bundle("ta"),
                    "hi": self._bundle("hi"),
                },
            }
        )
        return data

    def _bundle(self, lang: str) -> dict:
        return {
            "name": getattr(self, f"name_{lang}"),
            "season": getattr(self, f"season_{lang}"),
            "soil": getattr(self, f"soil_{lang}"),
            "irrigation": getattr(self, f"irrigation_{lang}"),
            "fertilizer_schedule": getattr(self, f"fertilizer_schedule_{lang}"),
            "diseases": getattr(self, f"diseases_{lang}"),
            "pest_prevention": getattr(self, f"pest_prevention_{lang}"),
            "harvesting": getattr(self, f"harvesting_{lang}"),
        }


class CropRecommendation(db.Model):
    __tablename__ = "crop_recommendations"

    id = db.Column(db.Integer, primary_key=True)
    crop_id = db.Column(
        db.Integer,
        db.ForeignKey("crops.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    soil_type = db.Column(db.String(60), nullable=False, index=True)
    season = db.Column(db.String(60), nullable=False, index=True)
    region = db.Column(db.String(80), nullable=False, default="South India")
    rainfall_level = db.Column(db.String(40), nullable=False, default="moderate")
    suitability_score = db.Column(db.Integer, nullable=False, default=80)
    rationale_en = db.Column(db.Text, nullable=False)
    rationale_ta = db.Column(db.Text, nullable=False)
    rationale_hi = db.Column(db.Text, nullable=False)
    created_at = db.Column(db.DateTime(timezone=True), default=utcnow, nullable=False)

    crop = db.relationship("Crop", back_populates="recommendations")

    def to_dict(self, lang: str = "en") -> dict:
        lang = lang if lang in ("en", "ta", "hi") else "en"
        return {
            "id": self.id,
            "crop_slug": self.crop.slug if self.crop else None,
            "crop_name": getattr(self.crop, f"name_{lang}") if self.crop else None,
            "soil_type": self.soil_type,
            "season": self.season,
            "region": self.region,
            "rainfall_level": self.rainfall_level,
            "suitability_score": self.suitability_score,
            "rationale": getattr(self, f"rationale_{lang}") or self.rationale_en,
        }
