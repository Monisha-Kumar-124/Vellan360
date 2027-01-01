"""Script detection and multilingual term normalization (EN / TA / HI)."""

import re

TAMIL_SCRIPT_RE = re.compile(r"[\u0B80-\u0BFF]")
DEVANAGARI_SCRIPT_RE = re.compile(r"[\u0900-\u097F]")

# Map English, Tamil, Hindi, and common transliterated tokens to canonical English agricultural terms.
TERM_ALIASES = {
    "paddy": ["paddy", "rice", "nel", "nellu", "arisi", "நெல்", "அரிசி", "धान", "चावल", "dhan", "chawal"],
    "groundnut": ["groundnut", "peanut", "verkadalai", "kadalai", "நிலக்கடலை", "கடலை", "मूंगफली", "moongfali", "mungfali"],
    "sugarcane": ["sugarcane", "cane", "karumbu", "கரும்பு", "गन्ना", "ganna"],
    "cotton": ["cotton", "paruthi", "பருத்தி", "कपास", "kapas", "rui"],
    "tomato": ["tomato", "thakkali", "தக்காளி", "टमाटर", "tamatar"],
    "banana": ["banana", "vazhai", "வாழை", "வாழைப்பழம்", "केला", "kela"],
    "maize": ["maize", "corn", "makkacholam", "cholam", "மக்காச்சோளம்", "மக்கா", "मक्का", "makka"],
    "coconut": ["coconut", "thennai", "thengai", "தென்னை", "தேங்காய்", "नारियल", "nariyal"],
}

INTENT_TERMS = {
    "fertilizer_advice": [
        "fertilizer", "fertiliser", "nutrient", "manure", "urea", "npk", "compost", "gypsum", "biofertilizer", "organic",
        "uram", "உரம்", "உரங்கள்", "உரமிட", "தழைச்சத்து", "மண்புழு", "பயன்படுத்த", "खाद", "उर्वरक", "पोषक", "khad", "urvarak",
    ],
    "pest_disease": [
        "pest", "disease", "insect", "blight", "blast", "rot", "wilt", "worm", "borer", "hopper", "aphid", "fungus", "virus", "spot", "prevent",
        "poochi", "noi", "புழு", "பூச்சி", "பூச்சிமருந்து", "நோய்", "மருந்து", "கட்டுப்படுத்த", "தெளிக்க", "கருகல்", "அழுகல்", "குலை",
        "कीट", "रोग", "बीमारी", "झुलसा", "सड़न", "दवाई", "छिड़काव", "बचाव", "keet", "rog",
    ],
    "rainfall_query": [
        "rain", "rainfall", "monsoon", "drizzle", "shower", "precipitation",
        "mazhai", "மழை", "மழைப்பொழிவு", "பெய்யுமா", "बारिश", "वर्षा", "barish", "varsha",
    ],
    "weather_query": [
        "weather", "temperature", "humidity", "climate", "forecast", "wind", "today", "hot", "cold",
        "vaanilai", "வானிலை", "வெப்பநிலை", "ஈரப்பதம்", "வெயில்", "मौसम", "तापमान", "नमी", "mausam",
    ],
    "government_schemes": [
        "scheme", "schemes", "subsidy", "government", "govt", "pm-kisan", "pmkisan", "pmfby", "insurance", "credit", "kcc", "enam", "pmksy", "soil health", "uzhavan",
        "thittam", "திட்டம்", "திட்டங்கள்", "மானியம்", "அரசு", "காப்பீடு", "योजना", "योजनाएं", "सब्सिडी", "सरकारी", "बीमा", "yojana", "sarkari",
    ],
    "market_prices": [
        "market", "price", "prices", "mandi", "rate", "rates", "sell", "cost", "quintal", "compare",
        "vilai", "sandhai", "விலை", "சந்தை", "மண்டி", "ரேட்", "விற்பனை", "भाव", "बाजार", "मंडी", "दाम", "bhav", "bajar",
    ],
    "irrigation_advice": [
        "water", "irrigation", "drip", "sprinkler", "watering", "moisture", "drainage",
        "neer", "paasanam", "பாசனம்", "நீர்", "சொட்டு", "सिंचाई", "पानी", "ड्रिप", "sinchai", "pani",
    ],
    "harvesting_advice": [
        "harvest", "harvesting", "reap", "storage", "maturity", "dry", "store",
        "aruvadai", "அறுவடை", "சேமிப்பு", "कटाई", "भंडारण", "katai",
    ],
    "crop_guidance": [
        "crop", "grow", "cultivation", "sowing", "season", "soil", "guide", "about", "information", "variety", "spacing",
        "payir", "sagupadi", "பயிர்", "சாகுபடி", "விதைப்பு", "மண்", "फसल", "खेती", "बुवाई", "मिट्टी", "fasal", "kheti",
    ],
}

DISTRICT_NAMES = [
    "thanjavur", "coimbatore", "madurai", "salem", "erode",
    "tiruchirappalli", "trichy", "villupuram", "vellore", "pollachi",
    "nashik", "chennai", "dindigul", "karur", "cuddalore",
]


def detect_script_language(text: str) -> str:
    """Detect input language from Unicode script (Tamil / Devanagari / Latin-English)."""
    if not text:
        return "en"
    ta_count = len(TAMIL_SCRIPT_RE.findall(text))
    hi_count = len(DEVANAGARI_SCRIPT_RE.findall(text))
    if ta_count > 0 and ta_count >= hi_count:
        return "ta"
    if hi_count > 0:
        return "hi"
    # Lightweight check for common transliterated Tamil/Hindi tokens
    lower = text.lower()
    ta_hints = ("epdi", "enna", "mazhai", "uram", "poochi", "thittam", "vilai", "payir", "vanakkam", "sollunga")
    hi_hints = ("kya", "kaise", "khad", "barish", "mausam", "yojana", "bajar", "bhav", "fasal", "namaste")
    if any(re.search(rf"\b{h}\b", lower) for h in ta_hints):
        return "ta"
    if any(re.search(rf"\b{h}\b", lower) for h in hi_hints):
        return "hi"
    return "en"


def extract_crop_slug(text: str) -> str | None:
    """Find a supported crop slug mentioned in EN/TA/HI text."""
    lower = text.lower()
    for slug, aliases in TERM_ALIASES.items():
        for alias in aliases:
            if alias.isascii():
                if re.search(rf"\b{re.escape(alias)}\b", lower):
                    return slug
            elif alias in text:
                return slug
    return None


def extract_district(text: str) -> str | None:
    """Extract a known district name if mentioned in the query."""
    lower = text.lower()
    for district in DISTRICT_NAMES:
        if re.search(rf"\b{re.escape(district)}\b", lower):
            return "Tiruchirappalli" if district == "trichy" else district.title()
    return None


def extract_growth_stage(text: str) -> str | None:
    lower = text.lower()
    if any(k in lower for k in ("basal", "planting", "sowing", "initial", "அடியுரம்", "நடவு", "बुवाई", "बेसल")):
        return "basal"
    if any(k in lower for k in ("vegetative", "tiller", "growth", "வளர்ச்சி", "தூர்", "कल्ले", "बढ़वार")):
        return "vegetative"
    if any(k in lower for k in ("flower", "fruiting", "panicle", "pod", "pegging", "பூ", "காய்", "கதிர்", "फूल", "फल", "बाली")):
        return "flowering"
    return None


def normalize_for_tfidf(text: str) -> list[str]:
    """Tokenize and augment multilingual tokens with canonical English tags for TF-IDF matching."""
    raw = text.lower()
    tokens = [t for t in re.split(r"[^\w\u0B80-\u0BFF\u0900-\u097F]+", raw) if len(t) >= 2]
    augmented = list(tokens)

    for canonical, aliases in TERM_ALIASES.items():
        for alias in aliases:
            if (alias.isascii() and alias in tokens) or (not alias.isascii() and alias in text):
                augmented.append(f"crop_{canonical}")
                break

    for intent, terms in INTENT_TERMS.items():
        for term in terms:
            if (term.isascii() and term in tokens) or (not term.isascii() and term in text):
                augmented.append(intent)
                break

    return augmented
