import pandas as pd
import numpy as np
import joblib
import os

from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestClassifier
from sklearn.preprocessing import LabelEncoder
from sklearn.metrics import accuracy_score, classification_report

print("Loading dataset...")

# ---------------- LOAD DATASET ----------------

df = pd.read_csv("dataset/Training.csv")

# Remove duplicate rows (prevents fake 100% accuracy)
df = df.drop_duplicates()

print("Dataset loaded")
print("Dataset size:", df.shape)

# ---------------- COLLECT ALL SYMPTOMS ----------------

symptom_columns = df.columns[1:]

symptoms = set()

for col in symptom_columns:
    symptoms.update(df[col].dropna().astype(str).str.strip())

symptoms = [s for s in symptoms if s != ""]

print("Total symptoms found:", len(symptoms))

# ---------------- CREATE BINARY FEATURE MATRIX ----------------

X = pd.DataFrame(0, index=df.index, columns=symptoms)

for i, row in df.iterrows():
    for col in symptom_columns:
        symptom = str(row[col]).strip()

        if symptom and symptom != "nan":
            if symptom in X.columns:
                X.loc[i, symptom] = 1

# ---------------- TARGET COLUMN ----------------

y = df["Disease"]

# Encode diseases
encoder = LabelEncoder()
y_encoded = encoder.fit_transform(y)

# ---------------- TRAIN TEST SPLIT ----------------

X_train, X_test, y_train, y_test = train_test_split(
    X,
    y_encoded,
    test_size=0.2,
    random_state=42,
    stratify=y_encoded
)

print("Training model...")

# ---------------- TRAIN MODEL ----------------

model = RandomForestClassifier(
    n_estimators=300,
    max_depth=20,
    random_state=42
)

model.fit(X_train, y_train)

# ---------------- MODEL EVALUATION ----------------

y_pred = model.predict(X_test)

accuracy = accuracy_score(y_test, y_pred)

print("\nTesting Accuracy:", accuracy)

print("\nClassification Report:\n")
print(classification_report(y_test, y_pred))

# Training accuracy (to check overfitting)
train_accuracy = model.score(X_train, y_train)

print("Training Accuracy:", train_accuracy)

# ---------------- SAVE MODEL ----------------

os.makedirs("model", exist_ok=True)

joblib.dump(model, "model/disease_model.pkl")
joblib.dump(encoder, "model/label_encoder.pkl")
joblib.dump(X.columns.tolist(), "model/symptom_list.pkl")

print("\nModel saved successfully")