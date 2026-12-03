
import os
import numpy as np
import pandas as pd

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_PATH = os.path.join(BASE_DIR, "training_data.csv")

rng = np.random.default_rng(42)
ROWS_PER_CLASS = 1200

rows = []

# Synthetic scenarios. Labels are generated from explicit
# scenario definitions, not real-world incident records.
scenarios = {
    "NORMAL": {
        "speed": (0, 6), "accuracy": (3, 20),
        "distance": (0, 50), "gap": (20, 40), "zone": (0, 0)
    },
    "CAUTION": {
        "speed": (6, 30), "accuracy": (10, 60),
        "distance": (20, 250), "gap": (20, 40), "zone": (0, 1)
    },
    "HIGH_RISK": {
        "speed": (30, 75), "accuracy": (10, 80),
        "distance": (100, 700), "gap": (10, 40), "zone": (1, 2)
    },
    "CRITICAL": {
        "speed": (75, 150), "accuracy": (20, 120),
        "distance": (300, 1500), "gap": (5, 30), "zone": (1, 2)
    },
    "GPS_ANOMALY": {
        "speed": (0, 15), "accuracy": (100, 300),
        "distance": (0, 100), "gap": (10, 60), "zone": (0, 2)
    },
    "MOVEMENT_ANOMALY": {
        "speed": (45, 110), "accuracy": (3, 30),
        "distance": (500, 2000), "gap": (5, 20), "zone": (0, 1)
    },
}

for label, ranges in scenarios.items():
    for _ in range(ROWS_PER_CLASS):
        rows.append({
            "speed_kmh": rng.uniform(*ranges["speed"]),
            "accuracy_m": rng.uniform(*ranges["accuracy"]),
            "distance_m": rng.uniform(*ranges["distance"]),
            "time_gap_s": rng.uniform(*ranges["gap"]),
            "zone_risk": rng.integers(
                ranges["zone"][0], ranges["zone"][1] + 1
            ),
            "risk_label": label,
        })

df = pd.DataFrame(rows)
df = df.sample(frac=1, random_state=42).reset_index(drop=True)
df.to_csv(DATA_PATH, index=False)

print("Synthetic dataset generated successfully.")
print("Rows:", len(df))
print("\nClass distribution:")
print(df["risk_label"].value_counts())
print("\nSaved:", DATA_PATH)
