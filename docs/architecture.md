# Vellan360 Architecture

This document describes the end-to-end architecture, database schema, multilingual NLP pipeline, and offline-first synchronization workflow of **Vellan360 – Smart Multilingual Agricultural Assistant**.

## 1. High-Level System Architecture

```mermaid
flowchart TB
    subgraph Client["Flutter Frontend (Android & Web, Material 3)"]
        UI["18 Responsive Screens\n(EN / TA / HI)"]
        State["AppStateProvider\n(Auth, Language, Sync)"]
        Voice["VoiceService\n(speech_to_text + flutter_tts)"]
        Cache["LocalCacheService\n(SharedPreferences + offline_knowledge.json)"]
        OffNLP["OfflineAssistantService\n(Local Multilingual Lookup)"]
    end

    subgraph Backend["Flask REST API Backend"]
        Routes["REST Blueprints (/api/*)"]
        Auth["JWT Auth & Validators"]
        Services["Weather & Advisory Services"]
        NLP["AgriculturalNLPEngine\n(Script Detection + TF-IDF + Retriever)"]
        LLM["OptionalLLMProvider\n(Env-Configured OpenAI/Gemini)"]
    end

    subgraph Storage["Data & External Services"]
        DB[("SQLite via SQLAlchemy ORM\n& Alembic Migrations")]
        OWM["OpenWeatherMap API\n(Server-side Key Only)"]
        Gov["Verified Official Portals\n(PM-KISAN, PMFBY, SHC, e-NAM, PMKSY, KCC, AGRISNET)"]
    end

    UI --> State
    UI --> Voice
    State --> Cache
    State -->|Offline Fallback| OffNLP
    OffNLP --> Cache
    State -->|HTTPS / JSON + Bearer JWT| Routes
    Routes --> Auth
    Routes --> Services
    Routes --> NLP
    NLP --> LLM
    NLP --> DB
    Services --> DB
    Services -->|Server-side Proxy| OWM
    UI -.->|External Browser Link| Gov
```

## 2. Database Entity-Relationship Diagram

```mermaid
erDiagram
    USERS ||--|| FARMER_PROFILES : "has profile"
    USERS ||--o{ CONVERSATIONS : "asks"
    USERS ||--o{ NOTIFICATIONS : "receives"
    CROPS ||--o{ CROP_RECOMMENDATIONS : "matched by"
    CROPS ||--o{ FERTILIZER_GUIDES : "has guidance"
    CROPS ||--o{ DISEASE_GUIDES : "has diseases"
    CROPS ||--o{ MARKET_PRICES : "priced in"

    USERS {
        int id PK
        string email UK
        string password_hash
        bool is_active
        datetime created_at
    }
    FARMER_PROFILES {
        int id PK
        int user_id FK
        string full_name
        string phone
        string village
        string district
        string state
        string preferred_language
        string primary_crop
    }
    CROPS {
        int id PK
        string slug UK
        string category
        string name_en
        string name_ta
        string name_hi
        string duration_days
        string water_requirement
    }
    FERTILIZER_GUIDES {
        int id PK
        int crop_id FK
        string soil_type
        string growth_stage
        bool is_educational_general
    }
    DISEASE_GUIDES {
        int id PK
        int crop_id FK
        string code UK
        string category
        string severity
        text symptoms_json
    }
    WEATHER_RECORDS {
        int id PK
        string location_key
        float temperature_c
        int humidity
        float rainfall_mm
        string source
        datetime fetched_at
    }
    GOVERNMENT_SCHEMES {
        int id PK
        string code UK
        string level
        string official_url
        string last_verified_date
    }
    MARKET_PRICES {
        int id PK
        int crop_id FK
        string market_name
        string district
        float price_per_kg
        float price_per_quintal
        bool is_demo_data
    }
    CONVERSATIONS {
        int id PK
        int user_id FK
        string detected_language
        string detected_intent
        float confidence
        string response_source
        string input_mode
    }
    NOTIFICATIONS {
        int id PK
        int user_id FK
        string category
        bool is_read
    }
```

## 3. Multilingual NLP Pipeline

```mermaid
flowchart LR
    Q["User Query\n(Voice STT or Text)"] --> D["Script & Language Detection\n(Unicode EN / TA / HI + Hints)"]
    D --> N["Multilingual Normalization\n(Canonical Agri Tags)"]
    N --> T["TF-IDF Cosine Similarity\n+ Keyword Boost"]
    N --> E["Entity Extraction\n(Crop, District, Growth Stage)"]
    T --> R["SQLAlchemy Knowledge Retriever"]
    E --> R
    R --> O{"Optional LLM\nConfigured?"}
    O -->|No / Default| Resp["Grounded Multilingual Response\n(source: local_nlp_kb)"]
    O -->|Yes| Enh["Polished Response\n(source: optional_llm)"]
    Resp --> Save["Persist Conversation\n(if authenticated)"]
    Enh --> Save
    Save --> TTS["Flutter Text-to-Speech Playback"]
```

## 4. Offline-First & Auto-Sync Sequence

```mermaid
sequenceDiagram
    participant Farmer
    participant App as Flutter App
    participant Cache as LocalCacheService
    participant API as Flask Backend

    App->>API: GET /api/health
    alt Backend Reachable (Online)
        API-->>App: 200 OK
        App->>API: Sync crops, schemes, prices, weather, history
        API-->>App: Fresh JSON payloads
        App->>Cache: Persist latest snapshot
    else Unreachable (Offline)
        App->>Cache: Load bundled offline_knowledge.json + cached weather/history
        Farmer->>App: Asks question or opens Crop/Disease/Scheme guide
        App-->>Farmer: Honest "[Offline Knowledge Base]" response
    end
```

## 5. Design Principles & Honesty Guarantees
- **No hidden API keys**: `OPENWEATHER_API_KEY`, `OPENAI_API_KEY`, and `GEMINI_API_KEY` reside strictly in backend environment variables.
- **No fabricated live data**: Missing weather keys yield explicit unavailable/cached status; sample mandi prices are visibly tagged as **Demonstration Sample Data**.
- **No fake AI claims**: Without a validated vision model, plant disease assistance is explicitly labeled **Symptom-Based Guidance**.
- **Scientific responsibility**: Fertilizer recommendations provide qualitative educational guidance and organic alternatives alongside a mandatory **Soil Health Card** laboratory testing disclaimer.
