
from typing import Dict, List, Literal, Optional

from pydantic import BaseModel, Field


class ClassScore(BaseModel):
    label: str
    display_name: str
    confidence: float
    is_healthy: bool = False


class DiseaseResult(BaseModel):
    label: str
    display_name: str
    confidence: float
    is_healthy: bool
    top_k: List[ClassScore] = Field(default_factory=list)
    probabilities: List[ClassScore] = Field(default_factory=list)
    disease_risk: Optional[float] = None
    disease_risk_percentage: Optional[float] = None
    assessment: Optional[str] = None
    assessment_label: Optional[str] = None


class BBox(BaseModel):
    """Koordinat bounding box ternormalisasi 0 sampai 1."""

    x1: float
    y1: float
    x2: float
    y2: float


class DetectionResult(BaseModel):
    label: str
    display_label: str
    confidence: float
    is_leaf: bool
    bbox: BBox
    disease: Optional[DiseaseResult] = None


class GrowthSummary(BaseModel):
    stage: str
    stage_confidence: Optional[float] = None
    total_objects: int
    counts: Dict[str, int] = Field(default_factory=dict)


class HealthSummary(BaseModel):
    status: Literal[
        "healthy",
        "warning",
        "critical",
        "unknown",
    ]

    status_label: str
    score: Optional[int] = None
    analyzed_count: int
    healthy_count: int
    affected_count: int = 0
    uncertain_count: int = 0
    confident_count: int = 0
    healthy_percentage: float = 0.0
    affected_percentage: float = 0.0
    uncertain_percentage: float = 0.0
    disease_risk_percentage: Optional[float] = None
    class_probability_summary: List[ClassScore] = Field(default_factory=list)
    threshold_percentage: int = 60

    analysis_mode: Literal[
        "per_leaf",
        "none",
    ]

    primary_disease: Optional[DiseaseResult] = None


class Recommendation(BaseModel):
    title: str
    severity: str
    summary: str
    treatment: List[str] = Field(default_factory=list)
    prevention: List[str] = Field(default_factory=list)
    growth_tips: List[str] = Field(default_factory=list)


class PredictionResponse(BaseModel):
    success: bool = True
    request_id: str
    timestamp: str
    inference_ms: int
    image_width: int
    image_height: int

    detections: List[DetectionResult] = Field(
        default_factory=list
    )

    growth: GrowthSummary
    health: HealthSummary
    recommendation: Recommendation


class HealthCheckResponse(BaseModel):
    status: str
    app: str
    version: str
    device: str
    models_loaded: bool

    model1_loaded: bool
    model2_loaded: bool
    model3_loaded: bool

    error: Optional[str] = None
