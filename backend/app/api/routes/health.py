
from fastapi import APIRouter, Request

from app.config import get_settings
from app.schemas.prediction_schema import HealthCheckResponse


router = APIRouter(tags=["health"])


@router.get(
    "/health",
    response_model=HealthCheckResponse,
)
def health(request: Request):
    settings = get_settings()

    model1 = getattr(request.app.state, "model1", None)
    model2 = getattr(request.app.state, "model2", None)
    model3 = getattr(request.app.state, "model3", None)

    model1_ok = bool(model1 and model1.loaded)
    model2_ok = bool(model2 and model2.loaded)
    model3_ok = bool(model3 and model3.loaded)

    all_loaded = (
        model1_ok
        and model2_ok
        and model3_ok
    )

    device = (
        str(model1.device)
        if model1
        else "-"
    )

    return HealthCheckResponse(
        status="ok" if all_loaded else "degraded",
        app=settings.APP_NAME,
        version=settings.APP_VERSION,
        device=device,
        models_loaded=all_loaded,
        model1_loaded=model1_ok,
        model2_loaded=model2_ok,
        model3_loaded=model3_ok,
        error=getattr(
            request.app.state,
            "startup_error",
            None,
        ),
    )
