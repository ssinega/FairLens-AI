# FairLens AI

**AI-powered Bias Detection, Fairness Auditing & Real-Time AI Governance**  
Built for Google Solution Challenge 2026

[![Flutter Web](https://img.shields.io/badge/Flutter-Web-02569B?logo=flutter)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Spark_Plan-FFCA28?logo=firebase)](https://firebase.google.com)
[![Cloud Run](https://img.shields.io/badge/Google-Cloud_Run-4285F4?logo=google-cloud)](https://cloud.google.com/run)
[![Gemini AI](https://img.shields.io/badge/Powered_by-Gemini_1.5_Flash-8E75B2)](https://ai.google.dev)

---

## Problem Statement

AI systems used in hiring, banking, and healthcare often inherit bias from historical data, leading to unfair decisions that disproportionately harm marginalized groups. FairLens AI provides a comprehensive platform to **detect**, **explain**, **fix**, and **monitor** bias in AI systems — making ethical AI accessible to every organization.

---

## Tech Stack (100% Google Free Tier)

| Layer | Technology | Plan |
|---|---|---|
| Frontend | Flutter Web | Free |
| Auth | Firebase Authentication | Spark (Free) |
| Database | Cloud Firestore | Spark (Free) |
| File Storage | Firebase Storage | Spark (Free) |
| Hosting | Firebase Hosting | Spark (Free) |
| Backend | Node.js Express on Google Cloud Run | Free Tier (2M req/mo) |
| AI Engine | Google Gemini 1.5 Flash | Free Tier |

---

## Features

### Core Features
- **5 Fairness Metrics**: Demographic Parity, Disparate Impact (4/5 rule), Statistical Parity, Equalized Odds, Individual Fairness (KNN-based)
- **Fairness Credit Score**: 300-900 scale for executive-friendly communication
- **Global Benchmarking**: Compare your dataset against all audits worldwide
- **Bias Remediation**: Inverse frequency reweighting with before/after comparison
- **AI Explainability**: Gemini-powered plain-English explanations
- **Real-Time Monitoring**: Instant bias check for individual predictions
- **AI Assistant**: Multi-turn Gemini chat for fairness guidance
- **Enterprise API**: Authenticated endpoints for ML pipeline integration
- **PDF Export**: Audit-ready compliance reports

### Industry Templates
- 🏢 **Hiring** — EEOC compliance
- 🏦 **Loan** — Fair Lending Act / ECOA compliance
- 🏥 **Healthcare** — Health equity standards
- 📁 **Custom** — Any CSV dataset

---

## Project Structure

```
fairlens/
├── lib/
│   ├── core/            # Theme, constants, router
│   ├── models/          # AuditModel, UserModel, CreditScoreModel
│   ├── services/        # Auth, Firestore, Storage, Backend HTTP
│   └── ui/
│       ├── screens/     # 10 screens
│       └── widgets/     # 9 reusable widgets
├── server/              # Express.js Cloud Run backend
│   ├── services/        # metrics, gemini, creditScore, benchmarking, remediation, globalStats, cleanup
│   ├── middleware/      # apiKeyAuth, rateLimiter
│   └── index.js        # 7 API routes
├── assets/
│   └── sample_data/    # 3 pre-built CSV datasets
├── firebase.json
├── firestore.rules
└── storage.rules
```

---

## Local Development Setup

### Prerequisites
- Flutter SDK (stable channel)
- Node.js 20+
- Firebase CLI (`npm install -g firebase-tools`)
- A Firebase project (see firebase_options.dart)

### 1. Backend
```bash
cd server
npm install
# Create .env with your GEMINI_API_KEY and FIREBASE_PROJECT_ID
node index.js
# Server starts on http://localhost:8080
```

### 2. Frontend
```bash
flutter pub get
flutter run -d chrome
```

---

## Deployment

### Deploy Backend to Google Cloud Run
```bash
cd server
gcloud run deploy fairlens-backend \
  --source . \
  --platform managed \
  --region us-central1 \
  --allow-unauthenticated \
  --set-env-vars GEMINI_API_KEY=your_key,FIREBASE_PROJECT_ID=fairlens-494006
```

After deployment, update `lib/core/constants.dart`:
```dart
static const String backendUrl = 'https://fairlens-backend-xxx-uc.a.run.app';
```

### Deploy Frontend to Firebase Hosting
```bash
flutter build web --release
firebase deploy --only hosting,firestore:rules,storage
```

---

## API Reference

### `POST /api/analyze`
Analyze a dataset for bias. Body: `{auditId, userId, filePath, targetColumn, sensitiveColumns[], datasetName, industryTemplate}`

### `POST /api/apply-fix`
Apply reweighting remediation. Body: `{auditId, userId}`

### `POST /api/realtime-check`
Instant bias check. Body: `{prediction, sensitiveAttributes, userId}`

### `POST /api/enterprise/check`
Enterprise authenticated check. Header: `x-api-key: fl_xxx`

### `POST /api/chat`
AI assistant. Body: `{message, conversationHistory[], auditContext}`

### `GET /api/health`
Health check.

---

## Security

- All Firestore reads/writes scoped to `request.auth.uid`
- Firebase Storage access restricted to owner only
- Enterprise API key validation via Firestore
- Raw CSV auto-deleted after 24 hours
- No raw data sent to Gemini AI (only statistical summaries)

---

## Sample Datasets

| File | Industry | Bias Present |
|---|---|---|
| `hiring_sample.csv` | Hiring | Gender + race bias in `hired` outcome |
| `loan_sample.csv` | Loan | Race + gender bias in `loan_approved` outcome |
| `healthcare_sample.csv` | Healthcare | Insurance + race bias in `treatment_given` outcome |

---

## License

Built for Google Solution Challenge 2026. Educational and competition use only.
