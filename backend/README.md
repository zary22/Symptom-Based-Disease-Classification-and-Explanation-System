# 🏥 Health AI Backend v2

**Disease Prediction Using Explainable AI (XAI)** — A modern, modular FastAPI backend powered by Bio_ClinicalBERT.

---

## 🏗️ Architecture

```
backend_v2/
├── app/
│   ├── main.py                       # FastAPI app + lifespan
│   ├── api/
│   │   ├── predict.py                # POST /predict
│   │   ├── health.py                 # GET /health
│   │   └── symptoms.py              # GET /symptoms
│   ├── services/
│   │   ├── prediction.py            # ML inference pipeline
│   │   ├── preprocessing.py         # Dual-format input handler
│   │   ├── explainability.py        # XAI engine (3 methods)
│   │   └── explanation_writer.py    # Human-readable text
│   ├── models/
│   │   └── schemas.py               # Pydantic request/response
│   ├── core/
│   │   ├── config.py                # .env configuration
│   │   ├── logging_config.py        # Structured logging
│   │   └── medical_knowledge.py     # 41 diseases advice DB
│   └── ml/
│       └── model_manager.py         # Singleton model loader
├── scripts/
│   └── train_biobert.py             # One-time fine-tuning
├── model/
│   └── biobert_finetuned/           # (generated after training)
├── .env                              # Configuration
├── requirements.txt
├── run.py                            # Server launcher
└── START_SERVER.bat                  # Windows quick-start
```

---

## 🚀 Quick Start

### Step 1: Install Dependencies

```bash
cd backend_v2
pip install -r requirements.txt
```

### Step 2: Fine-Tune the Model (One-Time Only)

```bash
python scripts/train_biobert.py
```

This takes ~15-30 min on GPU or ~2-3 hours on CPU. It:
- Downloads `Bio_ClinicalBERT` from HuggingFace
- Fine-tunes on the `Training.csv` dataset (41 diseases)
- Saves the model to `model/biobert_finetuned/`

**You only need to run this ONCE.**

### Step 3: Start the Server

```bash
python run.py
```

Or on Windows, double-click `START_SERVER.bat`.

The server starts at **http://localhost:8001**.

### Step 4: Open Swagger Docs

Visit **http://localhost:8001/docs** for interactive API documentation.

---

## 🔌 API Endpoints

### `GET /health` — Health Check

```bash
curl http://localhost:8001/health
```

Response:
```json
{
  "status": "healthy",
  "model_loaded": true,
  "version": "2.0.0",
  "uptime_seconds": 42.5
}
```

### `POST /predict` — Disease Prediction

#### Option A: Symptom List
```bash
curl -X POST http://localhost:8000/predict \
  -H "Content-Type: application/json" \
  -d '{"symptoms": ["headache", "fever", "nausea"]}'
```

#### Option B: Free Text
```bash
curl -X POST http://localhost:8000/predict \
  -H "Content-Type: application/json" \
  -d '{"symptoms_text": "I have a severe headache with high fever and nausea"}'
```

#### Option C: Both Combined
```bash
curl -X POST http://localhost:8000/predict \
  -H "Content-Type: application/json" \
  -d '{"symptoms": ["headache"], "symptoms_text": "also having high fever"}'
```

Response:
```json
{
  "predicted_disease": "Migraine",
  "confidence": 0.87,
  "top_predictions": [
    {"disease": "Migraine", "confidence": 0.87},
    {"disease": "Hypertension", "confidence": 0.06}
  ],
  "shap_explanation": {"headache": 0.82, "fever": 0.45},
  "lime_explanation": {"headache": 0.71, "fever": 0.38},
  "attention_explanation": {"headache": 0.82, "fever": 0.45},
  "integrated_gradients_explanation": {"headache": 0.71, "fever": 0.38},
  "medical_advice": {
    "precautions": ["Avoid stress", "Maintain regular sleep", "Avoid trigger foods"],
    "doctor": "Neurologist"
  },
  "written_explanation": "Based on the 3 symptoms you reported...",
  "matched_symptoms": ["headache", "fever", "nausea"],
  "model_info": {"name": "Bio_ClinicalBERT", "version": "2.0.0"}
}
```

### `GET /symptoms` — Known Symptoms List

```bash
curl http://localhost:8001/symptoms
```

Response:
```json
{
  "symptoms": ["itching", "skin_rash", "headache", ...],
  "count": 132
}
```

---

## 🧪 Postman Testing

### Import Collection

1. Open Postman
2. Create a new Collection: **"Health AI v2"**
3. Add these requests:

| Method | URL | Body |
|--------|-----|------|
| GET | `http://localhost:8001/health` | — |
| GET | `http://localhost:8001/symptoms` | — |
| POST | `http://localhost:8001/predict` | `{"symptoms": ["headache", "fever"]}` |

### Sample POST Request

- **Method**: POST
- **URL**: `http://localhost:8000/predict`
- **Headers**: `Content-Type: application/json`
- **Body (raw JSON)**:
```json
{
  "symptoms": ["itching", "skin_rash", "nodal_skin_eruptions"],
  "enable_shap": false
}
```

---

## 🧠 XAI Methods

| Method | Speed | Description |
|--------|-------|-------------|
| **Attention Weights** | ⚡ Instant | Extracts CLS attention from last BERT layer |
| **Integrated Gradients** | ⚡ Fast (~0.5s) | Gradient-based attribution via Captum |
| **SHAP** | 🐌 Slow (~3-5s) | Full SHAP values, opt-in via `enable_shap: true` |

---

## ⚙️ Configuration

All settings are in `.env`:

| Variable | Default | Description |
|----------|---------|-------------|
| `PORT` | 8000 | Server port |
| `MODEL_PATH` | model/biobert_finetuned | Path to fine-tuned model |
| `ENABLE_SHAP` | false | Enable SHAP by default |
| `LOG_LEVEL` | INFO | Logging level |
| `CORS_ORIGINS` | ["*"] | Allowed CORS origins |

---

## 📱 Flutter Integration

Update your Flutter `api_service.dart` to point to port 8001:

```dart
static String get baseUrl {
  if (kIsWeb) return "http://localhost:8001";
  if (Platform.isAndroid) return "http://10.0.2.2:8001";
  return "http://localhost:8001";
}
```

The API response format is **backward compatible** — your existing Flutter app will work without changes (except the port).

---

## 💡 Bonus: Future Improvements

- **Response Caching**: Use `functools.lru_cache` or Redis for repeated queries
- **ONNX Optimization**: Convert model to ONNX for 2-3x faster inference
- **Docker**: Containerize for consistent deployment
- **Batch Predictions**: Accept multiple symptom sets per request
- **Rate Limiting**: Add `slowapi` for API protection

---

## 🛠️ Tech Stack

- **Framework**: FastAPI + Uvicorn
- **ML Model**: Bio_ClinicalBERT (HuggingFace Transformers)
- **XAI**: Captum (Integrated Gradients) + SHAP + Attention Weights
- **Validation**: Pydantic v2
- **Config**: pydantic-settings + .env
- **Logging**: Python logging with rotating file handler
