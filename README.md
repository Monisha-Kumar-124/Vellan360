# Vellan360 – Smart Multilingual Agricultural Assistant

> **Smart Farming. Better Decisions. Stronger Harvests.**

Vellan360 is a full-stack, offline-first, multilingual (**English, Tamil, Hindi**) agricultural assistance platform built with **Flutter (Material 3)**, **Python Flask**, **SQLAlchemy ORM**, **Alembic Migrations**, and a **transparent multilingual NLP engine**.

It helps farmers access crop cultivation guidance, educational fertilizer recommendations, symptom-based pest/disease help, weather forecasts, verified Indian government schemes, and district market price comparisons through both **voice** and **text** interactions.

---

## Live Preview

- **Web App (Live):** [https://vellan360-hjin55ulna-el.a.run.app](https://vellan360-hjin55ulna-el.a.run.app)
- **API Health Check:** [https://vellan360-hjin55ulna-el.a.run.app/api/health](https://vellan360-hjin55ulna-el.a.run.app/api/health)
- **API Documentation:** [https://vellan360-hjin55ulna-el.a.run.app/api/docs](https://vellan360-hjin55ulna-el.a.run.app/api/docs)
- **Demo Farmer Account:** `farmer@vellan360.demo` / `Vellan@123` (or browse offline knowledge base directly as guest)

> Hosted on **Google Cloud Run (Starter Tier, `asia-south1`)** as a single-origin deployment (Flask API + compiled Flutter Web SPA) with ephemeral SQLite storage re-seeded on cold start.

---

## Problem Statement

Farmers frequently face language barriers, fragmented agricultural resources, lack of timely crop-specific advisories, and unstable rural internet connectivity. Most basic prototypes either lack multilingual accessibility, rely on hardcoded fake AI responses, or fail completely offline.

## Objectives

1. Deliver an accessible, farmer-friendly **English / Tamil / Hindi** interface across Android and Web.
2. Provide **real speech-to-text, text-to-speech, and multilingual NLP intent classification** backed by structured SQLite/SQLAlchemy knowledge retrieval.
3. Ensure **scientific and factual honesty**:
   - Fertilizer advice focuses on general educational guidance and organic alternatives — never fabricated chemical dosages.
   - Disease diagnosis explicitly runs as **symptom-based guidance** (never pretending to perform AI vision classification without a validated model).
   - Market prices are clearly marked as **Demonstration Sample Data** rather than live mandi feeds.
   - Weather uses a server-side OpenWeatherMap proxy with honest cached/unconfigured states (zero frontend API keys).
   - Government schemes reference **verified official Indian government portals** with source verification dates.
4. Support **offline-first usage** via a bundled local knowledge base, cached weather/schemes/prices, connectivity detection, and automatic sync when connectivity returns.

---

## Key Features

- **Authentication & Farmer Profiles**: Registration (all 9 required fields), login, logout, Werkzeug password hashing, JWT Bearer auth, profile editing, and personalized primary crop/location context.
- **Home Dashboard**: Personalized welcome, online/offline indicator, weather card, primary crop shortcut, notifications badge, market price summary, 6 quick actions, and recent conversations.
- **Multilingual AI Voice Assistant**: Real `speech_to_text` capture (`en_IN`, `ta_IN`, `hi_IN`), text-input fallback, TF-IDF + keyword-weighted multilingual intent detection, DB knowledge retrieval, `flutter_tts` audio playback, and searchable conversation history.
- **Crop Insights (8 Core Crops)**: Paddy, Groundnut, Sugarcane, Cotton, Tomato, Banana, Maize, and Coconut — with sowing season, suitable soil, irrigation, fertilizer schedules, common diseases, pest prevention, and harvesting guidance in **English, Tamil, and Hindi**.
- **Fertilizer Recommendation Guide**: Inputs for crop, soil type, soil condition, growth stage, and location; outputs general nutrient roles, timing, organic alternatives, precautions, and Soil Health Card laboratory disclaimer.
- **Plant Disease & Pest Guidance**: Crop-specific symptom checklist, optional reference image attachment, ranked symptom matches with causes, prevention, and management (explicitly labeled symptom-based).
- **Weather Forecast**: Server-side OpenWeatherMap current + forecast proxy with SQLite caching, last-updated timestamps, and graceful offline/unconfigured handling.
- **Government Schemes**: Verified central and Tamil Nadu schemes — **PM-KISAN**, **PMFBY**, **Soil Health Card**, **e-NAM**, **PMKSY (Per Drop More Crop)**, **Kisan Credit Card (KCC)**, and **TN AGRISNET / Uzhavan** — with official links and verification dates.
- **Farmer Marketplace**: Search/filter by crop and district, price per kg & quintal, visual cross-district comparison modal, and prominent **Demonstration Sample Data** notices.
- **Offline-First Architecture**: Bundled `assets/data/offline_knowledge.json`, `SharedPreferences` cache, real-time `connectivity_plus` listener, and automatic refresh when the backend is reachable.

---

## Technology Stack

| Layer | Technology |
| --- | --- |
| Frontend | Flutter 3.x, Dart 3.x, Material 3, Provider |
| Voice & Device | `speech_to_text`, `flutter_tts`, `image_picker`, `connectivity_plus`, `url_launcher`, `shared_preferences` |
| Backend | Python 3.12, Flask 3.1, Flask-CORS, PyJWT, Werkzeug |
| Database | SQLite (dev), SQLAlchemy ORM, Flask-Migrate (Alembic) |
| AI / NLP | Unicode script detection, multilingual term normalization, TF-IDF cosine-similarity classifier, DB retriever, optional env-configured OpenAI/Gemini adapter |
| External APIs | OpenWeatherMap API (server-side proxy via env var) |
| Testing | `pytest` (backend), `flutter_test` (frontend unit & widget tests) |

---

## Architecture

See [docs/architecture.md](docs/architecture.md) for full ER diagrams, NLP flowcharts, and offline sync sequence diagrams.

```mermaid
flowchart LR
    Flutter["Flutter App\n(Android & Web)"] -->|REST JSON + JWT| Flask["Flask API Server"]
    Flutter -.->|Offline Mode| Bundle["Offline JSON Bundle\n& Local Cache"]
    Flask --> NLP["Multilingual NLP Engine\n(EN / TA / HI)"]
    Flask --> DB[("SQLite / SQLAlchemy\n11 Normalized Models")]
    Flask --> OWM["OpenWeatherMap API\n(Env Key Only)"]
```

---

## Project Structure

```text
Vellan360/
├── backend/
│   ├── app/
│   │   ├── __init__.py          # Flask app factory, CORS, error handlers
│   │   ├── config.py            # Environment configs
│   │   ├── extensions.py        # SQLAlchemy, Migrate, CORS
│   │   ├── models/              # 11 ORM models (User, FarmerProfile, Crop, etc.)
│   │   ├── routes/              # 12 REST API blueprints + /api/docs
│   │   ├── services/            # Weather caching & advisory logic
│   │   ├── ai/                  # Script detector, TF-IDF classifier, retriever, optional LLM
│   │   └── utils/               # Auth decorators, validators, EN/TA/HI seed data
│   ├── migrations/              # Alembic database migrations
│   ├── scripts/seed.py          # Idempotent DB seeder
│   ├── tests/                   # Comprehensive pytest suite (13 tests)
│   ├── requirements.txt
│   ├── .env.example
│   └── run.py
├── frontend/
│   ├── assets/data/offline_knowledge.json
│   ├── lib/
│   │   ├── core/                # config, l10n, models, providers, services, theme
│   │   ├── widgets/             # custom farm illustrations & reusable UI badges
│   │   └── screens/             # All 18+ responsive Material 3 screens
│   ├── test/widget_test.dart    # Unit & widget tests
│   └── pubspec.yaml
├── docs/architecture.md         # Mermaid diagrams & system documentation
├── .env.example
├── .gitignore
├── CONTRIBUTING.md
├── LICENSE
└── README.md
```

---

## Setup & Installation

### 1. Backend Setup (Flask + SQLite)

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env             # Optionally add OPENWEATHER_API_KEY
export FLASK_APP=run.py
flask db upgrade
python scripts/seed.py
python run.py
```

The API server runs at `http://localhost:5000`.
- Health check: `http://localhost:5000/api/health`
- API docs catalog: `http://localhost:5000/api/docs`

**Demo Farmer Account (seeded in dev mode):**
- Email: `farmer@vellan360.demo`
- Password: `Vellan@123`

### 2. Frontend Setup (Flutter)

```bash
cd frontend
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000
```

For Android emulator or physical device, set `--dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:5000` (or update the URL inside **Settings → Backend API Server URL**).

To build release artifacts:

```bash
flutter build web --release
flutter build apk --debug
```

---

## Environment Variables (`backend/.env`)

| Variable | Required | Description |
| --- | --- | --- |
| `FLASK_ENV` | No | `development` / `production` / `testing` |
| `SECRET_KEY` | Yes (prod) | Flask secret key |
| `JWT_SECRET_KEY` | Yes (prod) | Secret for signing JWT access tokens |
| `DATABASE_URL` | No | SQLAlchemy URL (default: SQLite `instance/vellan360.db`) |
| `OPENWEATHER_API_KEY` | Optional | Enables live weather & forecasts server-side |
| `AI_PROVIDER` | Optional | `none` (default local NLP), `openai`, or `gemini` |
| `OPENAI_API_KEY` | Optional | Used only when `AI_PROVIDER=openai` |
| `GEMINI_API_KEY` | Optional | Used only when `AI_PROVIDER=gemini` |
| `CORS_ORIGINS` | No | Allowed CORS origins (`*` for local dev) |
| `SEED_DEMO_ACCOUNT` | No | `true` in dev, `false` in production |

---

## API Overview

| Method | Endpoint | Auth | Purpose |
| --- | --- | --- | --- |
| `GET` | `/api/health` | No | Health check & feature flags |
| `GET` | `/api/docs` | No | Complete JSON API endpoint catalog |
| `POST` | `/api/auth/register` | No | Register farmer account |
| `POST` | `/api/auth/login` | No | Authenticate & receive JWT |
| `POST` | `/api/auth/logout` | Yes | Logout session |
| `GET` | `/api/auth/me` | Yes | Current farmer user & profile |
| `GET/PUT` | `/api/profile` | Yes | View / update farmer profile |
| `GET` | `/api/dashboard` | Yes | Personalized dashboard aggregation |
| `POST` | `/api/assistant/query` | Optional | Multilingual NLP assistant query |
| `GET/DELETE` | `/api/assistant/history` | Yes | List / search / delete history |
| `GET` | `/api/crops` | No | List 8 crops (`?lang=en\|ta\|hi`) |
| `GET` | `/api/crops/<slug>` | No | Detailed localized crop guide |
| `GET` | `/api/crops/recommendations` | No | Soil/season crop recommendations |
| `POST` | `/api/fertilizer/recommend` | No | Educational fertilizer guidance + disclaimer |
| `GET` | `/api/diseases` | No | List symptom-based disease guides |
| `POST` | `/api/diseases/diagnose` | No | Symptom matching (+ optional reference image) |
| `GET` | `/api/weather` | Optional | OpenWeatherMap proxy with cache fallback |
| `GET` | `/api/schemes` | No | Verified central & state schemes |
| `GET` | `/api/marketplace/prices` | No | Filterable demonstration market prices |
| `GET` | `/api/marketplace/compare` | No | Cross-district price comparison |
| `GET/PATCH/POST` | `/api/notifications` | Yes | List & mark notifications read |

---

## Database Schema

Vellan360 defines **11 relational SQLAlchemy models** managed with Flask-Migrate (Alembic):
`users`, `farmer_profiles`, `crops`, `crop_recommendations`, `fertilizer_guides`, `disease_guides`, `weather_records`, `government_schemes`, `market_prices`, `conversations`, and `notifications`.

---

## Screenshots & UI Showcase

The Flutter Material 3 application implements 18+ responsive screens spanning mobile phones and desktop browsers:

- Splash, Language Selection (EN / தமிழ் / हिन्दी), and 3-slide Onboarding
- Login & Full Farmer Registration
- Personalized Home Dashboard with Hero Card, Weather Banner, Quick Actions, and Demo Market Summary
- Voice AI Assistant with Live Microphone Capture, Transcript Card, Intent Badges, and TTS Audio Playback
- Crop Insights Grid & Localized Crop Detail Pages
- Fertilizer Guide (with Soil Health Card Disclaimer) & Symptom-Based Plant Disease Checker
- Weather Forecast, Verified Government Schemes, Farmer Marketplace & District Comparison Sheet
- Farmer Profile, Settings, Notifications, and Searchable Conversation History

---

## Running Tests

### Backend Tests
```bash
cd backend
.venv/bin/pytest -v
```

### Frontend Analysis & Tests
```bash
cd frontend
flutter analyze
flutter test
```

---

## Future Enhancements

- Integrate a validated, field-tested CNN/Vision Transformer leaf disease model with clear confidence calibration.
- Connect live government mandi APIs (e.g., Agmarknet / data.gov.in Open Government Data) with automated daily sync.
- Expand crop library and regional state government schemes beyond Tamil Nadu.
- Add PostgreSQL deployment configuration and Docker Compose stack.
- Add Whisper/Indic-ASR server-side fallback for low-resource rural dialects.

---

## Contributors

- **Monisha Kumar** ([@Monisha-Kumar-124](https://github.com/Monisha-Kumar-124))

## License

This project is licensed under the [MIT License](LICENSE).
