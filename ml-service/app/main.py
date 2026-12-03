
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

from app.risk_engine import assess_risk

app = FastAPI(
    title="SafarSetu AI Risk Detection",
    version="1.0.0",
    description="Tourist movement risk assessment service",
)



class RiskRequest(BaseModel):
    speed_kmh: float = Field(default=0, ge=0, le=300)
    accuracy_m: float = Field(default=10, ge=0)
    distance_m: float = Field(default=0, ge=0)
    time_gap_s: float = Field(default=30, gt=0)
    zone_risk: int = Field(default=0, ge=0, le=2)
    safe_zone: bool = False
    gps_filtered: bool = False
    movement_history: list[float] = Field(default_factory=list)



@app.get("/")
def root():
    return {
        "success": True,
        "service": "SafarSetu AI Risk Detection",
        "status": "running",
    }


@app.get("/health")
def health():
    return {"success": True, "status": "healthy"}


@app.post("/predict")
def predict_risk(payload: RiskRequest):
    try:
        result = assess_risk(payload.model_dump())
        return {"success": True, **result}
    except Exception as error:
        raise HTTPException(
            status_code=500,
            detail=f"Risk prediction failed: {str(error)}",
        )
