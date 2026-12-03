
import os
import joblib
import numpy as np

from sklearn.ensemble import IsolationForest

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODEL_PATH = os.path.join(BASE_DIR, "models", "random_forest.joblib")

FEATURES = [
    "speed_kmh",
    "accuracy_m",
    "distance_m",
    "time_gap_s",
    "zone_risk",
]

# Prototype normal-movement baseline.
# Replace/retrain this detector with representative real movement data later.
_rng = np.random.default_rng(42)
_normal_data = np.column_stack([
    _rng.uniform(0, 6, 1000),       # speed km/h
    _rng.uniform(3, 25, 1000),      # GPS accuracy
    _rng.uniform(0, 50, 1000),     # distance in metres
    _rng.uniform(20, 40, 1000),    # time gap in seconds
])

anomaly_model = IsolationForest(
    n_estimators=150,
    contamination=0.05,
    random_state=42,
)
anomaly_model.fit(_normal_data)

rf_model = joblib.load(MODEL_PATH) if os.path.exists(MODEL_PATH) else None



def assess_risk(data: dict) -> dict:
    speed = max(0.0, float(data.get("speed_kmh", 0)))
    accuracy = max(0.0, float(data.get("accuracy_m", 10)))
    distance = max(0.0, float(data.get("distance_m", 0)))
    time_gap = max(1.0, float(data.get("time_gap_s", 30)))
    zone_risk = int(data.get("zone_risk", 0))
    safe_zone = bool(data.get("safe_zone", False))
    gps_filtered = bool(data.get("gps_filtered", False))

    history = [
        float(value)
        for value in data.get("movement_history", [])
        if 0 <= float(value) <= 180
    ][-20:]

    score = 0
    reasons = {
        "high_speed": False,
        "poor_gps_accuracy": False,
        "restricted_or_high_risk_zone": False,
        "unusual_movement": False,
        "gps_filtered": gps_filtered,
        "safe_zone": safe_zone
    }

    # Ignore movement-based risk when GPS was filtered
    if not gps_filtered:
        if speed > 100:
            score += 35
            reasons["high_speed"] = True
        elif speed > 60:
            score += 20
            reasons["high_speed"] = True
        elif speed > 30:
            score += 10
            reasons["high_speed"] = True

        if accuracy > 100:
            score += 10
            reasons["poor_gps_accuracy"] = True

        calculated_speed = (distance / time_gap) * 3.6
        if calculated_speed > 120:
            score += 30
        elif calculated_speed > 60:
            score += 15

    if zone_risk == 1:
        score += 30
        reasons["restricted_or_high_risk_zone"] = True
    elif zone_risk >= 2:
        score += 45
        reasons["restricted_or_high_risk_zone"] = True

    # History-based robust anomaly check using median and MAD
    history_anomaly = False
    history_median = 0.0
    history_mad = 0.0

    if len(history) >= 5 and not gps_filtered:
        history_array = np.asarray(history, dtype=float)
        history_median = float(np.median(history_array))
        history_mad = float(np.median(
            np.abs(history_array - history_median)
        ))

        threshold = max(
            15.0,
            history_median + (4.0 * max(history_mad, 1.0))
        )

        if speed > threshold and speed > history_median + 10:
            history_anomaly = True

    # Isolation Forest baseline remains a secondary signal
    anomaly_features = np.array([[
        speed,
        accuracy,
        distance,
        time_gap
    ]])

    anomaly = (
        anomaly_model.predict(anomaly_features)[0] == -1
        if not gps_filtered else False
    )

    anomaly_score = float(
        -anomaly_model.decision_function(anomaly_features)[0]
    )

    # Random Forest additional prediction signal
    rf_prediction = None
    rf_confidence = None

    if rf_model is not None:
        rf_features = np.array([[
            speed,
            accuracy,
            distance,
            time_gap,
            zone_risk,
        ]])

        rf_prediction = str(rf_model.predict(rf_features)[0])

        if hasattr(rf_model, "predict_proba"):
            probabilities = rf_model.predict_proba(rf_features)[0]
            rf_confidence = round(float(np.max(probabilities)), 4)


    # Prefer history-based signal when enough history exists
    if len(history) >= 5:
        unusual_movement = history_anomaly
    else:
        unusual_movement = anomaly

    if unusual_movement:
        score += 15
        reasons["unusual_movement"] = True

    # A SAFE zone is contextual information, not proof of safety.
    # Do not subtract risk caused by speed or other signals.

    score = min(100, max(0, int(round(score))))

    if score >= 75:
        level = "CRITICAL"
    elif score >= 50:
        level = "HIGH_RISK"
    elif score >= 25:
        level = "CAUTION"
    else:
        level = "NORMAL"

    return {
        "risk_score": score,
        "risk_level": level,
        "anomaly_detected": bool(unusual_movement),
        "anomaly_score": round(anomaly_score, 4),
        
        "ml_prediction": rf_prediction,
        "ml_confidence": rf_confidence,
        "model_status": (
            "hybrid_rules_isolation_forest_random_forest"
            if rf_prediction is not None and len(history) >= 5
            else "rules_isolation_forest_random_forest"
            if rf_prediction is not None
            else "rules_and_isolation_forest_only"
        ),

        "history_samples": len(history),
        "history_median_speed": round(history_median, 2),
        "history_mad": round(history_mad, 2),
        "reasons": reasons
        
    }
