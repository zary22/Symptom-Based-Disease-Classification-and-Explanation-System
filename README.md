# 🏥 Symptom-Based Disease Classification and Explanation System
### Disease Prediction Using Explainable Artificial Intelligence (XAI)

  An AI-powered healthcare support application that predicts possible diseases based on user-selected symptoms and provides explainable prediction results.

---

## 📌 Project Overview

**Symptom-Based Disease Classification and Explanation System** is a Final Year Project (FYP) that uses Machine Learning, Artificial Intelligence, and Explainable AI (XAI) to identify possible diseases based on symptoms provided by users.

The system allows users to select their symptoms through a simple mobile-friendly application. The selected symptoms are sent to a Python-based backend, where a trained machine learning model analyzes the input and predicts the most likely disease.

Unlike traditional prediction systems that only provide results, this project also focuses on explainability. It uses Explainable AI techniques such as **SHAP (SHapley Additive exPlanations)** and **LIME (Local Interpretable Model-Agnostic Explanations)** to help users understand which symptoms contributed to the prediction.

The main goal is to make AI-based disease prediction more understandable, transparent, and accessible.

## 🎯 Project Objectives

- Develop an AI-based system for symptom-based disease classification.
- Predict possible diseases using machine learning techniques.
- Provide an easy-to-use Flutter application.
- Integrate a Python Flask backend for processing user input.
- Apply Explainable AI techniques to explain model predictions.
- Improve transparency and user understanding of AI-generated results.
- Demonstrate how AI can support preliminary health information and awareness.

## ✨ Key Features

- **Symptom Selection:** Users can select multiple symptoms from the available list.
- **Disease Prediction:** The trained machine learning model analyzes selected symptoms.
- **AI-Based Classification:** Uses machine learning techniques for disease classification.
- **Explainable AI:** Provides explanations using SHAP and LIME.
- **User-Friendly Interface:** Built with Flutter for a clean and interactive experience.
- **Backend Integration:** Flutter communicates with the Python Flask API.
- **REST API:** Enables communication between the frontend and backend.
- **Prediction Results:** Displays the predicted disease and supporting explanations.

## 🧠 Explainable Artificial Intelligence (XAI)

One of the major aspects of this project is Explainable AI.

Traditional machine learning models can produce predictions without clearly explaining how they reached a particular result.

This project aims to make those predictions more understandable through two XAI techniques:

### 1. SHAP (SHapley Additive exPlanations)

SHAP helps explain the contribution of individual input features to a model's prediction.

In this project, SHAP is used to identify how selected symptoms influence the predicted disease.

### 2. LIME (Local Interpretable Model-Agnostic Explanations)

LIME explains individual predictions by analyzing how changes in input features affect the model's output.

It helps provide a more understandable explanation of why the model generated a particular prediction.

## 🛠️ Technologies Used

| Technology | Purpose |
|---|---|
| Python | Backend development and machine learning |
| Flutter | Frontend application development |
| Dart | Flutter application programming |
| Flask | Backend REST API |
| Scikit-learn | Machine learning |
| ClinicalBERT | Clinical text processing, where integrated |
| Random Forest | Disease classification |
| SHAP | Model explainability |
| LIME | Prediction explanations |
| Pandas | Dataset processing |
| NumPy | Numerical operations |
| Pickle | Saving and loading trained model artifacts |
| Git & GitHub | Version control and project management |

## 🏗️ System Architecture

The system follows a frontend-backend-machine-learning architecture.

```mermaid
flowchart TD
    A[User] --> B[Flutter Application]
    B --> C[Symptom Selection]
    C --> D[Flask REST API]
    D --> E[Input Processing]
    E --> F[Machine Learning Model]
    F --> G[Disease Prediction]
    G --> H[SHAP Explanation]
    G --> I[LIME Explanation]
    H --> J[Results Generation]
    I --> J
    J --> K[Flutter Results Screen]
    K --> L[User]
```

### System Workflow

1. The user opens the Flutter application.
2. The user selects symptoms.
3. The application sends the selected symptoms to the Flask backend.
4. The backend processes the input.
5. The trained machine learning model generates a disease prediction.
6. SHAP and LIME are used to generate explanations.
7. The prediction and explanation results are returned to the frontend.
8. The user views the results.

## 🤖 Machine Learning Approach

The project focuses on supervised machine learning for disease classification.

The general workflow includes:

1. Dataset collection.
2. Data preprocessing.
3. Symptom feature preparation.
4. Model training.
5. Model evaluation.
6. Prediction generation.
7. Explainability using SHAP and LIME.

**Machine Learning Models:**
- Random Forest Classifier
- ClinicalBERT-based processing (where integrated into the prediction pipeline)

The project also explores combining different model outputs to improve the prediction process.

## 📂 Dataset

The project uses a symptom-based disease dataset containing symptom features and corresponding disease labels.

The dataset is used for training and evaluating the classification model.

**Dataset information:**
- Dataset file: `Training.csv`
- Number of records: 304
- Number of disease classes: 41
- Training samples: 243
- Testing samples: 61

The dataset is located in the `dataset/` directory.

## 📁 Project Structure

```text
health_app/
│
├── backend/
│   ├── app.py
│   ├── train_model.py
│   └── model/
│       ├── disease_model.pkl
│       ├── label_encoder.pkl
│       └── symptom_list.pkl
│
├── dataset/
│   └── Training.csv
│
├── edit/
│
├── health_ai_app/
│   ├── lib/
│   │   ├── services/
│   │   │   └── api_service.dart
│   │   │
│   │   ├── screens/
│   │   │   ├── welcome_screen.dart
│   │   │   ├── symptom_screen.dart
│   │   │   ├── loading_screen.dart
│   │   │   └── result_screen.dart
│   │   │
│   │   └── main.dart
│   │
│   └── pubspec.yaml
│
├── model/
│
├── START_FLASK.bat
├── SETUP_GUIDE.md
└── README.md
```

## ⚙️ Installation and Setup

Follow these steps to run the project locally.

### Prerequisites

Make sure you have installed:

- Python 3.10 or later
- Flutter SDK
- Dart SDK
- Git
- Visual Studio Code (recommended)
- Google Chrome (for Flutter Web)

### 1. Clone the Repository

```bash
git clone https://github.com/zary22/health_app.git
```

Navigate to the project directory:

```bash
cd health_app
```

### 2. Set Up the Python Backend

Navigate to the backend directory:

```bash
cd backend
```

Create a virtual environment:

```bash
python -m venv venv
```

Activate the environment on Windows:

```bash
venv\Scripts\activate
```

Install the required packages:

```bash
pip install flask flask-cors pandas numpy scikit-learn
```

If your backend uses additional libraries for SHAP, LIME, or ClinicalBERT, install those dependencies according to your implementation.

### 3. Start the Flask Backend

Run:

```bash
python app.py
```

Alternatively, return to the root project directory and run:

```text
START_FLASK.bat
```

The Flask server should start at:

```text
http://127.0.0.1:5000
```

Keep the backend terminal running.

### 4. Set Up the Flutter Application

Open another terminal and navigate to the Flutter directory:

```bash
cd health_ai_app
```

Download Flutter dependencies:

```bash
flutter pub get
```

Clean the previous build files if needed:

```bash
flutter clean
flutter pub get
```

### 5. Run the Application

To run the application in Google Chrome:

```bash
flutter run -d chrome
```

The Flutter application should now open in your browser.

## 🔌 Backend API

The backend is developed using Flask and provides API endpoints for communication with the Flutter frontend.

| Endpoint | Description |
|---|---|
| `/symptoms` | Returns the available symptom list |

**Base URL (Local Development):**

```text
http://localhost:5000
```

To check whether the symptoms API is working, open:

```text
http://localhost:5000/symptoms
```

The endpoint should return a JSON response containing the available symptoms.

## 📱 Application Screens

The Flutter application includes the following main screens:

| Screen | Description |
|---|---|
| Welcome Screen | Introduces the application |
| Symptom Selection Screen | Allows users to select symptoms |
| Loading Screen | Displays the processing state |
| Result Screen | Displays prediction results and explanations |

### Screenshots

Add your application screenshots below as the project develops.

```markdown
![Welcome Screen](screenshots/welcome.png)

![Symptom Selection](screenshots/symptoms.png)

![Prediction Results](screenshots/results.png)
```

## 🔒 Privacy and Security

- User input should be handled responsibly.
- Avoid storing personally identifiable health information unnecessarily.
- API communication should be secured before public deployment.
- Model predictions should not be treated as confirmed medical diagnoses.

## 🚀 Future Improvements

Potential future enhancements include:

- Improving disease prediction accuracy.
- Expanding the training dataset.
- Integrating additional machine learning models.
- Improving SHAP and LIME visualizations.
- Adding user authentication.
- Adding prediction history.
- Supporting more symptoms and disease categories.
- Deploying the backend to a cloud server.
- Improving mobile application performance.
- Adding multilingual support.

## ⚠️ Medical Disclaimer

This application is developed for educational and research purposes as a Final Year Project.

The predictions generated by this system are based on machine learning models and the available dataset. They are not a substitute for professional medical advice, diagnosis, or treatment.

Users should consult qualified healthcare professionals for medical concerns. Never make medical decisions solely based on the application's predictions.


## 👨‍💻 Project Developers

### 1. Muhammad Reyan Khan
- GitHub: [@reyanbangash](https://github.com/reyanbangash)

### 2. Muhammad Zaryab Khan
- GitHub: [@zary22](https://github.com/zary22)

### 🎓 Academic Project
**Project:** Symptoms Based Disease Classification and Explanation System

**Project Repository:** [View Project on GitHub](https://github.com/zary22/health_app)


## 🎓 Academic Project

**Project Title:** Symptom-Based Disease Classification and Explanation System

**Project Category:** Final Year Project (FYP)

**Department:** Information Technology

**University:** Bahria University, Islamabad Campus

## 📜 License

This project is developed for academic and educational purposes.

A formal open-source license can be added to the repository if the project is intended for public reuse.

---

<p align="center">
  <strong>Built with Python, Flutter, Machine Learning, and Explainable AI ❤️</strong>
</p>

<p align="center">
  ⭐ If you find this project interesting, consider giving the repository a star!
</p>
