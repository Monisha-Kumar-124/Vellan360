"""Localization helpers for English (en), Tamil (ta), and Hindi (hi)."""

SUPPORTED_LANGUAGES = ("en", "ta", "hi")


def normalize_lang(lang: str | None, default: str = "en") -> str:
    """Normalize a language code to one of en, ta, hi."""
    if not lang:
        return default
    cleaned = str(lang).strip().lower().split("-")[0].split("_")[0]
    if cleaned in SUPPORTED_LANGUAGES:
        return cleaned
    aliases = {
        "english": "en",
        "tamil": "ta",
        "தமிழ்": "ta",
        "hindi": "hi",
        "हिन्दी": "hi",
        "हिंदी": "hi",
    }
    return aliases.get(cleaned, default)


LAB_DISCLAIMER = {
    "en": (
        "General educational guidance only — not a laboratory-based fertilizer prescription. "
        "Before applying exact chemical dosages, test your soil through the Government Soil Health Card "
        "laboratory (soilhealth.dac.gov.in) or consult your local Block Agriculture Officer."
    ),
    "ta": (
        "இது பொதுக் கல்வி வழிகாட்டுதல் மட்டுமே — ஆய்வக மண் பரிசோதனைப் பரிந்துரை அல்ல. "
        "துல்லியமான இரசாயன உர அளவுகளைப் பயன்படுத்துவதற்கு முன், அரசு மண் வள அட்டை (Soil Health Card) "
        "ஆய்வகத்தில் மண் பரிசோதனை செய்யவும் அல்லது வட்டார வேளாண்மை அலுவலரை அணுகவும்."
    ),
    "hi": (
        "यह केवल सामान्य शैक्षणिक मार्गदर्शन है — प्रयोगशाला आधारित उर्वरक पर्ची नहीं है। "
        "सटीक रासायनिक उर्वरक मात्रा डालने से पहले सरकारी मृदा स्वास्थ्य कार्ड (Soil Health Card) "
        "प्रयोगशाला में मिट्टी की जांच कराएं या अपने ब्लॉक कृषि अधिकारी से सलाह लें।"
    ),
}

DISEASE_DISCLAIMER = {
    "en": (
        "Symptom-based guidance only. No validated AI plant-image classification model is active in this build. "
        "Uploaded images are stored locally for reference and are NOT used for automated diagnosis. "
        "Confirm severe infections with a Krishi Vigyan Kendra (KVK) or Agriculture Officer."
    ),
    "ta": (
        "அறிகுறி அடிப்படையிலான வழிகாட்டுதல் மட்டுமே. இந்தப் பதிப்பில் சரிபார்க்கப்பட்ட AI பட வகைப்பாட்டு மாதிரி இணைக்கப்படவில்லை. "
        "பதிவேற்றப்பட்ட படங்கள் குறிப்புக்காக மட்டுமே சேமிக்கப்படுகின்றன; தானியங்கி நோய் கண்டறிதலுக்குப் பயன்படுத்தப்படவில்லை. "
        "தீவிர நோய்களுக்கு வேளாண் அறிவியல் மையம் (KVK) அல்லது வேளாண்மை அலுவலரை அணுகவும்."
    ),
    "hi": (
        "यह केवल लक्षण-आधारित मार्गदर्शन है। इस संस्करण में कोई सत्यापित AI पौधा-छवि पहचान मॉडल सक्रिय नहीं है। "
        "अपलोड की गई तस्वीरें केवल संदर्भ के लिए हैं और स्वचालित रोग निदान में उपयोग नहीं की जाती हैं। "
        "गंभीर रोग की पुष्टि के लिए कृषि विज्ञान केंद्र (KVK) या कृषि अधिकारी से संपर्क करें।"
    ),
}
