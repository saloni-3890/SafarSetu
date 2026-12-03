
import os
import sys
import json
import joblib
import pandas as pd

from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import train_test_split
from sklearn.metrics import (
    accuracy_score,
    precision_score,
    recall_score,
    f1_score,
    confusion_matrix,
    classification_report,
)

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from app.risk_engine import FEATURES

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_PATH = os.path.join(BASE_DIR, "training", "training_data.csv")
MODEL_DIR = os.path.join(BASE_DIR, "models")
MODEL_PATH = os.path.join(MODEL_DIR, "random_forest.joblib")
METRICS_PATH = os.path.join(MODEL_DIR, "evaluation_metrics.json")

if not os.path.exists(DATA_PATH):
    raise FileNotFoundError("Generate training_data.csv first.")

df = pd.read_csv(DATA_PATH)

required = FEATURES + ["risk_label"]
missing = [c for c in required if c not in df.columns]

if missing:
    raise ValueError(f"Missing columns: {missing}")

df = df.dropna(subset=required)

X = df[FEATURES]
y = df["risk_label"].astype(str)

if y.nunique() < 2:
    raise ValueError("At least two classes are required.")

X_train, X_test, y_train, y_test = train_test_split(
    X, y,
    test_size=0.2,
    random_state=42,
    stratify=y,
)

model = RandomForestClassifier(
    n_estimators=300,
    max_depth=12,
    class_weight="balanced",
    random_state=42,
    n_jobs=-1,
)

model.fit(X_train, y_train)
predictions = model.predict(X_test)

labels = sorted(y.unique())

metrics = {
    "evaluation_type": "synthetic_dataset_holdout",
    "dataset_rows": int(len(df)),
    "training_rows": int(len(X_train)),
    "testing_rows": int(len(X_test)),
    "classes": labels,
    "accuracy": float(accuracy_score(y_test, predictions)),
    "precision_macro": float(
        precision_score(y_test, predictions, average="macro", zero_division=0)
    ),
    "recall_macro": float(
        recall_score(y_test, predictions, average="macro", zero_division=0)
    ),
    "f1_macro": float(
        f1_score(y_test, predictions, average="macro", zero_division=0)
    ),
    "confusion_matrix": confusion_matrix(
        y_test, predictions, labels=labels
    ).tolist(),
    "classification_report": classification_report(
        y_test, predictions, labels=labels, output_dict=True,
        zero_division=0
    ),
    "feature_importance": {
        feature: float(importance)
        for feature, importance in zip(FEATURES, model.feature_importances_)
    },
}

os.makedirs(MODEL_DIR, exist_ok=True)

joblib.dump(model, MODEL_PATH)

with open(METRICS_PATH, "w", encoding="utf-8") as file:
    json.dump(metrics, file, indent=4)

print("\nMODEL EVALUATION")
print("----------------")
print(f"Accuracy:  {metrics['accuracy']:.4f}")
print(f"Precision: {metrics['precision_macro']:.4f}")
print(f"Recall:    {metrics['recall_macro']:.4f}")
print(f"F1 Score:  {metrics['f1_macro']:.4f}")

print("\nConfusion Matrix (rows=true, columns=predicted):")
print(pd.DataFrame(
    metrics["confusion_matrix"],
    index=labels,
    columns=labels
))

print("\nClassification Report:")
print(classification_report(y_test, predictions, zero_division=0))

print("\nModel saved:", MODEL_PATH)
print("Metrics saved:", METRICS_PATH)
