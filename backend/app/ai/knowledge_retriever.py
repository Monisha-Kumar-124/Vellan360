"""Database-backed multilingual agricultural knowledge retriever."""

from app.models.advisory import DiseaseGuide, FertilizerGuide
from app.models.crop import Crop
from app.models.market import MarketPrice
from app.models.scheme import GovernmentScheme
from app.services.weather_service import get_weather_for_location
from app.utils.localization import LAB_DISCLAIMER

SUGGESTIONS = {
    "en": [
        "What fertilizer should I use for groundnut?",
        "How can I prevent pests in paddy?",
        "What is today's weather?",
        "What government schemes are available for farmers?",
        "Compare paddy market prices",
    ],
    "ta": [
        "நிலக்கடலைக்கு எந்த உரம் பயன்படுத்த வேண்டும்?",
        "நெல் பூச்சி மற்றும் நோய் தடுப்பு முறைகள் என்ன?",
        "இன்றைய வானிலை என்ன?",
        "விவசாயிகளுக்கு என்ன அரசு திட்டங்கள் உள்ளன?",
        "நெல் சந்தை விலை என்ன?",
    ],
    "hi": [
        "मूंगफली के लिए कौन सी खाद उपयोग करें?",
        "धान में कीटों से बचाव कैसे करें?",
        "आज का मौसम कैसा है?",
        "किसानों के लिए कौन सी सरकारी योजनाएं हैं?",
        "धान का बाजार भाव क्या है?",
    ],
}


class KnowledgeRetriever:
    """Retrieves grounded answers directly from SQLAlchemy models & weather service."""

    def retrieve(
        self,
        intent: str,
        language: str,
        crop_slug: str | None = None,
        district: str | None = None,
        growth_stage: str | None = None,
        default_crop: str = "paddy",
        default_location: str = "Thanjavur",
    ) -> dict:
        lang = language if language in ("en", "ta", "hi") else "en"
        resolved_crop_slug = crop_slug or default_crop or "paddy"
        resolved_location = district or default_location or "Thanjavur"

        if intent == "greeting":
            return {"answer": self._greeting(lang), "matched_crop": None, "freshness": "local_kb"}

        if intent == "fertilizer_advice":
            return self._fertilizer(resolved_crop_slug, growth_stage or "basal", lang)

        if intent == "pest_disease":
            return self._pest_disease(resolved_crop_slug, lang)

        if intent in ("weather_query", "rainfall_query"):
            return self._weather(resolved_location, intent == "rainfall_query", lang)

        if intent == "government_schemes":
            return self._schemes(lang)

        if intent == "market_prices":
            return self._market(resolved_crop_slug, district, lang)

        if intent == "irrigation_advice":
            return self._crop_field(resolved_crop_slug, "irrigation", lang)

        if intent == "harvesting_advice":
            return self._crop_field(resolved_crop_slug, "harvesting", lang)

        if intent == "crop_guidance":
            return self._crop_overview(resolved_crop_slug, lang)

        return {"answer": self._unknown(lang), "matched_crop": crop_slug, "freshness": "local_kb"}

    def _greeting(self, lang: str) -> str:
        msgs = {
            "en": (
                "Hello! I am Vellan360, your multilingual agricultural assistant. "
                "Ask me about crop cultivation, general fertilizer guidance, pest prevention, "
                "weather forecasts, verified government schemes, or sample market prices."
            ),
            "ta": (
                "வணக்கம்! நான் Vellan360, உங்கள் பன்மொழி வேளாண்மை உதவியாளர். "
                "பயிர் சாகுபடி, பொது உர வழிகாட்டுதல், பூச்சி தடுப்பு, வானிலை, "
                "அரசுத் திட்டங்கள் அல்லது மாதிரி சந்தை விலைகள் குறித்துக் கேளுங்கள்."
            ),
            "hi": (
                "नमस्ते! मैं Vellan360 हूँ, आपका बहुभाषी कृषि सहायक। "
                "आप फसल खेती, सामान्य उर्वरक मार्गदर्शन, कीट रोकथाम, मौसम, "
                "सरकारी योजनाओं या नमूना बाजार भाव के बारे में पूछ सकते हैं।"
            ),
        }
        return msgs[lang]

    def _unknown(self, lang: str) -> str:
        msgs = {
            "en": (
                "I could not confidently match your question to a specific farming topic. "
                "Try asking about paddy/groundnut fertilizer, pest prevention, today's weather, "
                "government schemes (PM-KISAN, PMFBY), or market prices."
            ),
            "ta": (
                "உங்கள் கேள்வியை ஒரு குறிப்பிட்ட வேளாண் தலைப்புடன் பொருத்த முடியவில்லை. "
                "நெல்/நிலக்கடலை உரம், பூச்சி தடுப்பு, வானிலை, அரசுத் திட்டங்கள் அல்லது "
                "சந்தை விலைகள் குறித்து மீண்டும் கேளுங்கள்."
            ),
            "hi": (
                "मैं आपके प्रश्न को किसी विशेष कृषि विषय से सटीक रूप से नहीं जोड़ पाया। "
                "कृपया धान/मूंगफली की खाद, कीट रोकथाम, मौसम, सरकारी योजनाओं या "
                "बाजार भाव के बारे में पूछें।"
            ),
        }
        return msgs[lang]

    def _fertilizer(self, crop_slug: str, stage: str, lang: str) -> dict:
        crop = Crop.query.filter_by(slug=crop_slug).first() or Crop.query.first()
        if not crop:
            return {"answer": self._unknown(lang), "matched_crop": None, "freshness": "local_kb"}

        guide = FertilizerGuide.query.filter_by(crop_id=crop.id, growth_stage=stage).first()
        if not guide:
            guide = FertilizerGuide.query.filter_by(crop_id=crop.id).first()

        crop_name = crop._loc("name", lang)
        if not guide:
            return {
                "answer": f"{crop_name}: {crop._loc('fertilizer_schedule', lang)}\n\n{LAB_DISCLAIMER[lang]}",
                "matched_crop": crop.slug,
                "freshness": "local_kb",
            }

        data = guide.to_dict(lang)
        labels = {
            "en": ("Fertilizer Guidance", "Key Nutrients", "Timing", "Organic Alternatives", "Precaution"),
            "ta": ("உர வழிகாட்டுதல்", "முக்கிய சத்துக்கள்", "நேரம்", "இயற்கை மாற்றுகள்", "முன்னெச்சரிக்கை"),
            "hi": ("उर्वरक मार्गदर्शन", "मुख्य पोषक तत्व", "समय", "जैविक विकल्प", "सावधानी"),
        }[lang]
        answer = (
            f"{labels[0]} — {crop_name} ({stage.title()}):\n"
            f"{data['guidance']}\n\n"
            f"• {labels[1]}: {data['nutrients_info']}\n"
            f"• {labels[2]}: {data['application_timing']}\n"
            f"• {labels[3]}: {data['organic_alternatives']}\n"
            f"• {labels[4]}: {data['precautions']}\n\n"
            f"Note: {data['lab_disclaimer']}"
        )
        return {"answer": answer, "matched_crop": crop.slug, "freshness": "local_kb"}

    def _pest_disease(self, crop_slug: str, lang: str) -> dict:
        crop = Crop.query.filter_by(slug=crop_slug).first() or Crop.query.first()
        if not crop:
            return {"answer": self._unknown(lang), "matched_crop": None, "freshness": "local_kb"}

        guides = DiseaseGuide.query.filter_by(crop_id=crop.id).limit(2).all()
        crop_name = crop._loc("name", lang)
        headers = {
            "en": ("Pest & Disease Prevention", "Common Issues", "Prevention"),
            "ta": ("பூச்சி மற்றும் நோய் தடுப்பு", "பொதுவான பிரச்சனைகள்", "தடுப்பு"),
            "hi": ("कीट और रोग रोकथाम", "प्रमुख समस्याएं", "रोकथाम"),
        }[lang]
        lines = [
            f"{headers[0]} — {crop_name}:",
            crop._loc("pest_prevention", lang),
        ]
        if guides:
            lines.append(f"\n{headers[1]}:")
            for g in guides:
                d = g.to_dict(lang)
                lines.append(f"• {d['name']}: {d['prevention']} | {d['management']}")
        return {"answer": "\n".join(lines), "matched_crop": crop.slug, "freshness": "local_kb"}

    def _weather(self, location: str, focus_rain: bool, lang: str) -> dict:
        result = get_weather_for_location(location)
        if result["status"] == "unavailable":
            msgs = {
                "en": (
                    f"Live weather for {location} is currently unavailable because OpenWeatherMap API "
                    "is not configured (or unreachable) and no cached forecast is saved yet. "
                    "Add OPENWEATHER_API_KEY in backend/.env to enable live weather updates."
                ),
                "ta": (
                    f"{location} பகுதிக்கான நேரடி வானிலை தற்போது கிடைக்கவில்லை. "
                    "OpenWeatherMap API விசை (OPENWEATHER_API_KEY) அமைக்கப்படவில்லை மற்றும் சேமிக்கப்பட்ட தரவும் இல்லை."
                ),
                "hi": (
                    f"{location} का लाइव मौसम अभी उपलब्ध नहीं है क्योंकि OPENWEATHER_API_KEY सेट नहीं है "
                    "और कोई कैश्ड डेटा भी उपलब्ध नहीं है।"
                ),
            }
            return {"answer": msgs[lang], "matched_crop": None, "freshness": "unavailable"}

        w = result["weather"]
        cached_tag = {
            "en": " (Cached data)" if w.get("is_cached") else " (Live OpenWeatherMap)",
            "ta": " (சேமிக்கப்பட்ட தரவு)" if w.get("is_cached") else " (நேரடி OpenWeatherMap)",
            "hi": " (कैश्ड डेटा)" if w.get("is_cached") else " (लाइव OpenWeatherMap)",
        }[lang]
        rain = w.get("rainfall_mm", 0.0)
        if focus_rain:
            msgs = {
                "en": (
                    f"Rainfall info for {w['location']}{cached_tag}: {rain} mm recorded in the current window. "
                    f"Current condition: {w.get('description', 'N/A')}, humidity {w.get('humidity', 'N/A')}%. "
                    f"Last updated: {w.get('last_updated', '')}."
                ),
                "ta": (
                    f"{w['location']} மழை தகவல்{cached_tag}: {rain} மி.மீ பதிவாகியுள்ளது. "
                    f"நிலை: {w.get('description', 'N/A')}, ஈரப்பதம்: {w.get('humidity', 'N/A')}%."
                ),
                "hi": (
                    f"{w['location']} वर्षा जानकारी{cached_tag}: वर्तमान में {rain} मिमी। "
                    f"स्थिति: {w.get('description', 'N/A')}, नमी: {w.get('humidity', 'N/A')}%।"
                ),
            }
        else:
            msgs = {
                "en": (
                    f"Weather in {w['location']}{cached_tag}: {w.get('temperature_c')}°C, "
                    f"{w.get('description', 'N/A')}, humidity {w.get('humidity')}%, "
                    f"wind {w.get('wind_speed_ms')} m/s, rainfall {rain} mm. "
                    f"Last updated: {w.get('last_updated', '')}."
                ),
                "ta": (
                    f"{w['location']} வானிலை{cached_tag}: {w.get('temperature_c')}°C, "
                    f"{w.get('description', 'N/A')}, ஈரப்பதம் {w.get('humidity')}%, "
                    f"காற்று {w.get('wind_speed_ms')} m/s, மழை {rain} மி.மீ."
                ),
                "hi": (
                    f"{w['location']} मौसम{cached_tag}: {w.get('temperature_c')}°C, "
                    f"{w.get('description', 'N/A')}, नमी {w.get('humidity')}%, "
                    f"हवा {w.get('wind_speed_ms')} m/s, बारिश {rain} मिमी।"
                ),
            }
        return {
            "answer": msgs[lang],
            "matched_crop": None,
            "freshness": "cached" if w.get("is_cached") else "live",
        }

    def _schemes(self, lang: str) -> dict:
        schemes = GovernmentScheme.query.order_by(GovernmentScheme.level, GovernmentScheme.id).limit(5).all()
        if not schemes:
            return {"answer": self._unknown(lang), "matched_crop": None, "freshness": "local_kb"}

        title = {
            "en": "Verified Government Agricultural Schemes (source links included):",
            "ta": "சரிபார்க்கப்பட்ட அரசு வேளாண் திட்டங்கள்:",
            "hi": "सत्यापित सरकारी कृषि योजनाएं:",
        }[lang]
        lines = [title]
        for s in schemes:
            d = s.to_dict(lang)
            lines.append(f"• {d['name']}: {d['benefits']} ({d['official_url']})")
        return {"answer": "\n".join(lines), "matched_crop": None, "freshness": "verified_static"}

    def _market(self, crop_slug: str, district: str | None, lang: str) -> dict:
        crop = Crop.query.filter_by(slug=crop_slug).first()
        q = MarketPrice.query
        if crop:
            q = q.filter_by(crop_id=crop.id)
        if district:
            filtered = q.filter(MarketPrice.district.ilike(f"%{district}%")).all()
            prices = filtered or q.limit(3).all()
        else:
            prices = q.limit(3).all()

        if not prices:
            return {"answer": self._unknown(lang), "matched_crop": crop_slug, "freshness": "demo_data"}

        header = {
            "en": "Market Prices (Demonstration Sample Data — NOT live mandi prices):",
            "ta": "சந்தை விலைகள் (மாதிரித் தரவு — நேரடி மண்டி விலை அல்ல):",
            "hi": "बाजार भाव (नमूना डेटा — लाइव मंडी भाव नहीं):",
        }[lang]
        lines = [header]
        for p in prices:
            d = p.to_dict(lang)
            lines.append(
                f"• {d['crop_name']} — {d['market_name']} ({d['district']}): "
                f"₹{d['price_per_kg']}/kg (₹{int(d['price_per_quintal'])}/quintal)"
            )
        footer = {
            "en": "Verify live prices at e-NAM (enam.gov.in) or your local APMC.",
            "ta": "நேரடி விலைகளுக்கு e-NAM (enam.gov.in) அல்லது உள்ளூர் மண்டியைப் பார்க்கவும்.",
            "hi": "लाइव भाव के लिए e-NAM (enam.gov.in) या स्थानीय मंडी देखें।",
        }[lang]
        lines.append(footer)
        return {"answer": "\n".join(lines), "matched_crop": crop.slug if crop else crop_slug, "freshness": "demo_data"}

    def _crop_field(self, crop_slug: str, field: str, lang: str) -> dict:
        crop = Crop.query.filter_by(slug=crop_slug).first() or Crop.query.first()
        if not crop:
            return {"answer": self._unknown(lang), "matched_crop": None, "freshness": "local_kb"}
        crop_name = crop._loc("name", lang)
        label_map = {
            "irrigation": {"en": "Irrigation Guidance", "ta": "நீர்ப்பாசன வழிகாட்டுதல்", "hi": "सिंचाई मार्गदर्शन"},
            "harvesting": {"en": "Harvesting Guidance", "ta": "அறுவடை வழிகாட்டுதல்", "hi": "कटाई मार्गदर्शन"},
        }
        return {
            "answer": f"{label_map[field][lang]} — {crop_name}:\n{crop._loc(field, lang)}",
            "matched_crop": crop.slug,
            "freshness": "local_kb",
        }

    def _crop_overview(self, crop_slug: str, lang: str) -> dict:
        crop = Crop.query.filter_by(slug=crop_slug).first() or Crop.query.first()
        if not crop:
            return {"answer": self._unknown(lang), "matched_crop": None, "freshness": "local_kb"}
        d = crop.to_dict(lang)
        labels = {
            "en": ("Season", "Soil", "Irrigation", "Duration"),
            "ta": ("பருவம்", "மண்", "நீர்ப்பாசனம்", "காலம்"),
            "hi": ("मौसम", "मिट्टी", "सिंचाई", "अवधि"),
        }[lang]
        answer = (
            f"{d['name']} ({labels[3]}: {d['duration_days']})\n"
            f"• {labels[0]}: {d['season']}\n"
            f"• {labels[1]}: {d['soil']}\n"
            f"• {labels[2]}: {d['irrigation']}"
        )
        return {"answer": answer, "matched_crop": crop.slug, "freshness": "local_kb"}
