"""Fertilizer recommendation and symptom-based plant disease guidance services."""

from app.models.advisory import DiseaseGuide, FertilizerGuide
from app.models.crop import Crop
from app.utils.localization import DISEASE_DISCLAIMER, LAB_DISCLAIMER

SOIL_CONDITION_NOTES = {
    "acidic": {
        "en": "Acidic soil note: Consider checking soil pH and lime requirement through a Soil Health Card lab before applying fertilizers, as phosphorus locks up at low pH.",
        "ta": "அமில மண் குறிப்பு: குறைந்த pH நிலையில் பாஸ்பரஸ் கிடைப்பது குறையும். மண் பரிசோதனை மூலம் சுண்ணாம்புத் தேவையைச் சரிபார்க்கவும்.",
        "hi": "अम्लीय मिट्टी सूचना: कम pH में फास्फोरस उपलब्धता घटती है। उर्वरक से पहले मिट्टी जांच से चूना आवश्यकता जांचें।",
    },
    "alkaline": {
        "en": "Alkaline/sodic soil note: Micronutrients such as Zinc and Iron may be less available. Prioritize organic matter, green manure, and lab-verified amendments (e.g., gypsum if advised).",
        "ta": "கார மண் குறிப்பு: துத்தநாகம், இரும்பு சத்து குறைபாடு ஏற்படலாம். தொழு உரம், பசுந்தாள் உரம் மற்றும் மண் பரிசோதனைப் பரிந்துரையைப் பின்பற்றவும்.",
        "hi": "क्षारीय मिट्टी सूचना: जिंक और आयरन की कमी हो सकती है। जैविक खाद, हरी खाद और जांच अनुसार सुधारक उपयोग करें।",
    },
    "saline": {
        "en": "Saline soil note: Avoid high salt-index chemical fertilizers in concentrated bands; leach excess salts with good-quality water and add bulky organic compost.",
        "ta": "உவர் மண் குறிப்பு: அதிக உப்புத் தன்மை கொண்ட இரசாயன உரங்களைத் தவிர்க்கவும்; நல்ல நீரால் கழுவி தொழு உரம் இடவும்.",
        "hi": "लवणीय मिट्टी सूचना: अधिक लवण वाले उर्वरकों से बचें; अच्छे पानी से निक्षालन करें और जैविक खाद मिलाएं।",
    },
    "low_organic": {
        "en": "Low organic matter note: Rebuild soil carbon first using well-decomposed FYM, vermicompost, green manure, and crop residue mulching.",
        "ta": "குறைந்த அங்ககச் சத்து குறிப்பு: முதலில் தொழு உரம், மண்புழு உரம், பசுந்தாள் உரம் மூலம் மண் வளத்தை உயர்த்தவும்.",
        "hi": "कम जैविक पदार्थ सूचना: पहले गोबर खाद, वर्मीकम्पोस्ट, हरी खाद और मल्चिंग से मिट्टी में कार्बन बढ़ाएं।",
    },
    "waterlogged": {
        "en": "Waterlogged soil note: Improve surface drainage before applying fertilizers so nutrients do not leach or volatilize.",
        "ta": "நீர் தேங்கும் மண் குறிப்பு: உரம் இடுவதற்கு முன் வடிகால் வசதியைச் சரிசெய்யவும்.",
        "hi": "जलभराव मिट्टी सूचना: उर्वरक डालने से पहले खेत की जल निकासी ठीक करें।",
    },
}


def build_fertilizer_recommendation(
    crop_slug: str,
    soil_type: str,
    soil_condition: str,
    growth_stage: str,
    location: str | None,
    lang: str,
) -> dict | None:
    crop = Crop.query.filter_by(slug=crop_slug.lower().strip()).first()
    if not crop:
        return None

    stage_key = (growth_stage or "basal").lower().strip()
    if stage_key in ("fruiting", "maturity", "panicle", "pod_filling", "fruiting_maturity"):
        stage_key = "flowering"
    elif stage_key in ("planting", "sowing", "initial"):
        stage_key = "basal"

    guide = FertilizerGuide.query.filter_by(crop_id=crop.id, growth_stage=stage_key).first()
    if not guide:
        guide = FertilizerGuide.query.filter_by(crop_id=crop.id).first()

    if not guide:
        return {
            "crop_slug": crop.slug,
            "crop_name": crop._loc("name", lang),
            "soil_type": soil_type,
            "soil_condition": soil_condition,
            "growth_stage": stage_key,
            "location": location or "",
            "guidance": crop._loc("fertilizer_schedule", lang),
            "nutrients_info": "",
            "application_timing": "",
            "precautions": "",
            "organic_alternatives": "",
            "soil_condition_note": SOIL_CONDITION_NOTES.get(soil_condition.lower(), {}).get(lang, ""),
            "is_educational_general": True,
            "recommendation_type": "general_educational_guidance",
            "lab_disclaimer": LAB_DISCLAIMER[lang],
        }

    data = guide.to_dict(lang)
    cond_key = (soil_condition or "normal").lower().strip()
    soil_note = SOIL_CONDITION_NOTES.get(cond_key, {}).get(lang, "")

    data.update(
        {
            "requested_soil_type": soil_type,
            "soil_condition": cond_key,
            "location": location or "",
            "soil_condition_note": soil_note,
            "soil_suitability_context": crop._loc("soil", lang),
        }
    )
    return data


def match_diseases_by_symptoms(
    crop_slug: str,
    selected_symptoms: list[str],
    lang: str,
    image_uploaded: bool = False,
    uploaded_filename: str | None = None,
) -> dict:
    crop = Crop.query.filter_by(slug=crop_slug.lower().strip()).first()
    if not crop:
        return {"error": f"Crop '{crop_slug}' not found."}

    guides = DiseaseGuide.query.filter_by(crop_id=crop.id).all()
    selected_set = {str(s).strip().lower() for s in (selected_symptoms or []) if str(s).strip()}

    matches = []
    for guide in guides:
        raw_symptoms = guide.get_symptoms()
        guide_keys = {s["key"].lower() for s in raw_symptoms}
        overlap = guide_keys.intersection(selected_set)
        match_ratio = len(overlap) / max(len(guide_keys), 1)
        data = guide.to_dict(lang)
        data["matched_symptom_keys"] = sorted(overlap)
        data["symptom_match_count"] = len(overlap)
        data["symptom_total_count"] = len(guide_keys)
        data["match_score"] = round(match_ratio, 2)
        if not selected_set or overlap:
            matches.append(data)

    matches.sort(key=lambda item: (item["symptom_match_count"], item["match_score"]), reverse=True)
    if selected_set and not matches:
        # Return all crop guides as reference so farmers still see helpful prevention guidance
        matches = [
            {
                **g.to_dict(lang),
                "matched_symptom_keys": [],
                "symptom_match_count": 0,
                "symptom_total_count": len(g.get_symptoms()),
                "match_score": 0.0,
            }
            for g in guides
        ]

    return {
        "crop_slug": crop.slug,
        "crop_name": crop._loc("name", lang),
        "analysis_mode": "symptom_based_guidance",
        "vision_model_available": False,
        "image_received": image_uploaded,
        "image_reference_name": uploaded_filename if image_uploaded else None,
        "selected_symptoms": sorted(selected_set),
        "possible_matches": matches,
        "disclaimer": DISEASE_DISCLAIMER[lang],
    }
