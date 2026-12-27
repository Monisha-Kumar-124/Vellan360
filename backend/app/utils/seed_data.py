"""Database seeder orchestrating idempotent inserts for Vellan360."""

from app.extensions import db
from app.models.advisory import DiseaseGuide, FertilizerGuide
from app.models.crop import Crop, CropRecommendation
from app.models.market import MarketPrice
from app.models.notification import Notification
from app.models.scheme import GovernmentScheme
from app.models.user import FarmerProfile, User
from app.utils.seed_advisory import DISEASE_GUIDES_DATA, build_fertilizer_guides
from app.utils.seed_crops import CROP_RECOMMENDATIONS_DATA, CROPS_DATA
from app.utils.seed_schemes_market import (
    DEMO_MARKET_PRICES_DATA,
    DEMO_PRICE_DATE,
    DEMO_SOURCE_LABEL,
    GOVERNMENT_SCHEMES_DATA,
    INITIAL_NOTIFICATIONS_DATA,
)
import json


def seed_database(include_demo_user: bool = True) -> dict:
    """Seed all reference tables idempotently. Returns summary counts."""
    crops_by_slug: dict[str, Crop] = {}
    crops_added = 0

    for item in CROPS_DATA:
        crop = Crop.query.filter_by(slug=item["slug"]).first()
        if not crop:
            crop = Crop(**item)
            db.session.add(crop)
            db.session.flush()
            crops_added += 1
        crops_by_slug[crop.slug] = crop

    recs_added = 0
    if CropRecommendation.query.count() == 0:
        for slug, soil, season, region, rainfall, score, r_en, r_ta, r_hi in CROP_RECOMMENDATIONS_DATA:
            crop = crops_by_slug.get(slug)
            if crop:
                db.session.add(
                    CropRecommendation(
                        crop_id=crop.id,
                        soil_type=soil,
                        season=season,
                        region=region,
                        rainfall_level=rainfall,
                        suitability_score=score,
                        rationale_en=r_en,
                        rationale_ta=r_ta,
                        rationale_hi=r_hi,
                    )
                )
                recs_added += 1

    fert_added = 0
    if FertilizerGuide.query.count() == 0:
        for entry in build_fertilizer_guides():
            slug = entry.pop("crop_slug")
            crop = crops_by_slug.get(slug)
            if crop:
                db.session.add(FertilizerGuide(crop_id=crop.id, **entry))
                fert_added += 1

    diseases_added = 0
    for item in DISEASE_GUIDES_DATA:
        if DiseaseGuide.query.filter_by(code=item["code"]).first():
            continue
        crop = crops_by_slug.get(item["crop_slug"])
        if not crop:
            continue
        db.session.add(
            DiseaseGuide(
                crop_id=crop.id,
                code=item["code"],
                category=item["category"],
                severity=item["severity"],
                symptoms_json=json.dumps(item["symptoms"], ensure_ascii=False),
                name_en=item["name_en"],
                name_ta=item["name_ta"],
                name_hi=item["name_hi"],
                causes_en=item["causes_en"],
                causes_ta=item["causes_ta"],
                causes_hi=item["causes_hi"],
                prevention_en=item["prevention_en"],
                prevention_ta=item["prevention_ta"],
                prevention_hi=item["prevention_hi"],
                management_en=item["management_en"],
                management_ta=item["management_ta"],
                management_hi=item["management_hi"],
            )
        )
        diseases_added += 1

    schemes_added = 0
    for item in GOVERNMENT_SCHEMES_DATA:
        existing = GovernmentScheme.query.filter_by(code=item["code"]).first()
        if not existing:
            db.session.add(GovernmentScheme(**item))
            schemes_added += 1

    prices_added = 0
    if MarketPrice.query.count() == 0:
        for row in DEMO_MARKET_PRICES_DATA:
            slug, n_en, n_ta, n_hi, market, dist, state, per_kg, per_q, min_q, max_q = row
            crop = crops_by_slug.get(slug)
            if crop:
                db.session.add(
                    MarketPrice(
                        crop_id=crop.id,
                        crop_name_en=n_en,
                        crop_name_ta=n_ta,
                        crop_name_hi=n_hi,
                        market_name=market,
                        district=dist,
                        state=state,
                        price_per_kg=per_kg,
                        price_per_quintal=per_q,
                        min_price_quintal=min_q,
                        max_price_quintal=max_q,
                        is_demo_data=True,
                        data_source_label=DEMO_SOURCE_LABEL,
                        updated_date=DEMO_PRICE_DATE,
                    )
                )
                prices_added += 1

    notif_added = 0
    if Notification.query.filter_by(user_id=None).count() == 0:
        for item in INITIAL_NOTIFICATIONS_DATA:
            db.session.add(Notification(user_id=None, **item))
            notif_added += 1

    demo_user_created = False
    if include_demo_user and not User.query.filter_by(email="farmer@vellan360.demo").first():
        user = User(email="farmer@vellan360.demo", is_active=True)
        user.set_password("Vellan@123")
        db.session.add(user)
        db.session.flush()
        db.session.add(
            FarmerProfile(
                user_id=user.id,
                full_name="Arun Kumar",
                phone="+919876543210",
                village="Orathanadu",
                district="Thanjavur",
                state="Tamil Nadu",
                preferred_language="en",
                primary_crop="paddy",
            )
        )
        demo_user_created = True

    db.session.commit()
    return {
        "crops_added": crops_added,
        "recommendations_added": recs_added,
        "fertilizer_guides_added": fert_added,
        "diseases_added": diseases_added,
        "schemes_added": schemes_added,
        "market_prices_added": prices_added,
        "notifications_added": notif_added,
        "demo_user_created": demo_user_created,
    }
