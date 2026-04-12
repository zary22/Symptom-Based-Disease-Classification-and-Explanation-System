# 🚀 Disease Prediction Using XAI - Setup & Run Guide

## ✅ Fixed Issues

1. **Platform Connection Error**: Updated API service to work with Chrome/Web
2. **Missing /symptoms endpoint**: Added to Flask backend
3. **CORS Support**: Enabled flask-cors for web platform connections
4. **Flask Server Configuration**: Updated to listen on all interfaces (0.0.0.0:5000)

---

## 🔧 Setup Instructions

### Step 1: Start Flask Backend Server

**Option A - Using Batch File (Easiest)**
```
Double-click: START_FLASK.bat
```

**Option B - Manual**
```powershell
cd "c:\Users\zaRy\Desktop\Disease Prediction Using XAI\backend"
pip install flask-cors
python app.py
```

✅ Wait for this output:
```
Running on http://127.0.0.1:5000
```

**Keep this terminal OPEN!**

---

### Step 2: Start Flutter App in Chrome

**In a NEW terminal:**
```powershell
cd "c:\Users\zaRy\Desktop\Disease Prediction Using XAI\health_ai_app"
flutter clean
flutter pub get
flutter run -d chrome
```

Select "Chrome" when prompted.

---

### Step 3: Test the App

1. Click "Get Started" on welcome screen
2. Select symptoms (e.g., "headache", "fever")
3. Click "Analyze"
4. App should now connect to Flask and show results with explanations

---

## 🐛 Troubleshooting

### If Flask Server Won't Start:
```powershell
pip install -r requirements.txt
python app.py
```

### If Flutter Can't Connect:
- ✅ Make sure Flask is running (port 5000 visible in terminal)
- ✅ Use `http://localhost:5000` (Flask listens on all interfaces now)
- ✅ Clear browser cache: `flutter clean` then run again

### Check API is Working:
Open browser and go to: `http://localhost:5000/symptoms`

Should see JSON list of symptoms.

---

## 📁 Project Structure

```
Disease Prediction Using XAI/
├── backend/
│   ├── app.py              (✅ Fixed with CORS & /symptoms endpoint)
│   ├── train_model.py
│   └── model/
│       ├── disease_model.pkl
│       ├── label_encoder.pkl
│       └── symptom_list.pkl
├── health_ai_app/
│   ├── lib/
│   │   ├── services/
│   │   │   └── api_service.dart (✅ Fixed for web platform)
│   │   ├── screens/
│   │   │   ├── welcome_screen.dart
│   │   │   ├── symptom_screen.dart
│   │   │   ├── loading_screen.dart
│   │   │   └── result_screen.dart
│   │   └── main.dart
│   └── pubspec.yaml
├── dataset/
│   └── Training.csv
└── START_FLASK.bat         (✅ New - Easy starter script)
```

---

## ✅ What Was Fixed

| Issue | Fix |
|-------|-----|
| `Platform.isAndroid` on web | Changed to static baseUrl: `http://localhost:5000` |
| CORS errors on web platform | Added `from flask_cors import CORS; CORS(app)` |
| Missing `/symptoms` endpoint | Added new Flask route returning symptom list |
| Flask only listening locally | Changed to `host="0.0.0.0"` to allow all connections |
| No way to easily start Flask | Created `START_FLASK.bat` batch file |

---

## 🎯 Next Steps

1. Start Flask: **Run START_FLASK.bat or python app.py**
2. Start Flutter: **flutter run -d chrome**
3. Test prediction flow and verify everything works!

All errors should be resolved now! 🎉
