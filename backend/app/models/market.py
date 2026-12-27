"""MarketPrice ORM model."""

from datetime import datetime, timezone

from app.extensions import db


def utcnow() -> datetime:
    return datetime.now(timezone.utc)


class MarketPrice(db.Model):
    __tablename__ = "market_prices"

    id = db.Column(db.Integer, primary_key=True)
    crop_id = db.Column(
        db.Integer,
        db.ForeignKey("crops.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    crop_name_en = db.Column(db.String(80), nullable=False)
    crop_name_ta = db.Column(db.String(120), nullable=False)
    crop_name_hi = db.Column(db.String(120), nullable=False)

    market_name = db.Column(db.String(140), nullable=False)
    district = db.Column(db.String(100), nullable=False, index=True)
    state = db.Column(db.String(100), nullable=False, index=True)

    price_per_kg = db.Column(db.Float, nullable=False)
    price_per_quintal = db.Column(db.Float, nullable=False)
    min_price_quintal = db.Column(db.Float, nullable=True)
    max_price_quintal = db.Column(db.Float, nullable=True)

    is_demo_data = db.Column(db.Boolean, default=True, nullable=False)
    data_source_label = db.Column(
        db.String(160),
        nullable=False,
        default="Demonstration Sample Data (Not Live Mandi Feed)",
    )
    updated_date = db.Column(db.String(20), nullable=False)
    created_at = db.Column(db.DateTime(timezone=True), default=utcnow, nullable=False)

    crop = db.relationship("Crop", back_populates="market_prices")

    def to_dict(self, lang: str = "en") -> dict:
        lang = lang if lang in ("en", "ta", "hi") else "en"
        return {
            "id": self.id,
            "crop_id": self.crop_id,
            "crop_slug": self.crop.slug if self.crop else None,
            "crop_name": getattr(self, f"crop_name_{lang}") or self.crop_name_en,
            "crop_name_en": self.crop_name_en,
            "market_name": self.market_name,
            "district": self.district,
            "state": self.state,
            "price_per_kg": self.price_per_kg,
            "price_per_quintal": self.price_per_quintal,
            "min_price_quintal": self.min_price_quintal,
            "max_price_quintal": self.max_price_quintal,
            "is_demo_data": self.is_demo_data,
            "data_source_label": self.data_source_label,
            "updated_date": self.updated_date,
        }
