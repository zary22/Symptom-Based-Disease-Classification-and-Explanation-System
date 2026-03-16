import joblib
import pandas as pd
import shap
import matplotlib.pyplot as plt

print("Loading model...")

# Load trained model
model = joblib.load("model/disease_model.pkl")

# Load symptom list
symptom_list = joblib.load("model/symptom_list.pkl")

# Load dataset
df = pd.read_csv("dataset/Training.csv")

print("Preparing dataset...")

symptom_columns = df.columns[1:]

# Build binary matrix again
X = pd.DataFrame(0, index=df.index, columns=symptom_list)

for i, row in df.iterrows():
    for col in symptom_columns:
        symptom = str(row[col]).strip()

        if symptom and symptom != "nan":
            if symptom in X.columns:
                X.loc[i, symptom] = 1

print("Creating SHAP explainer...")

explainer = shap.TreeExplainer(model)

print("Calculating SHAP values...")

shap_values = explainer.shap_values(X)

print("Generating SHAP summary plot...")

# Global feature importance
shap.summary_plot(shap_values, X)

plt.show()