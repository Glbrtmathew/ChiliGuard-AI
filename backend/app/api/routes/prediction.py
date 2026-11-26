
import logging

from fastapi import (
    APIRouter,
    File,
    HTTPException,
    Query,
    Request,
    UploadFile,
)

from app.config import get_settings
from app.schemas.prediction_schema import PredictionResponse
from app.services.image_processing import load_image_from_bytes


logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/api/v1",
    tags=["prediction"],
)


def _service(request: Request):
    service = getattr(
        request.app.state,
        "prediction_service",
        None,
    )

    if service is None:
        error = (
            getattr(request.app.state, "startup_error", None)
            or "Model belum dimuat."
        )

        raise HTTPException(
            status_code=503,
            detail=f"Model belum siap: {error}",
        )

    return service


@router.post(
    "/predict",
    response_model=PredictionResponse,
)
def predict(
    request: Request,
    file: UploadFile = File(...),
    realtime: bool = Query(
        False,
        description=(
            "True = Live Detection (Model 1 + Model 3). "
            "False = Full Scan (Model 1 + Model 3 + Model 2)."
        ),
    ),
):
    settings = get_settings()
    service = _service(request)

    limit = settings.MAX_UPLOAD_MB * 1024 * 1024

    try:
        data = file.file.read(limit + 1)
    finally:
        file.file.close()

    if not data:
        raise HTTPException(
            status_code=400,
            detail="File kosong.",
        )

    if len(data) > limit:
        raise HTTPException(
            status_code=413,
            detail=(
                f"Ukuran file melebihi "
                f"{settings.MAX_UPLOAD_MB} MB."
            ),
        )

    max_side = (
        settings.REALTIME_MAX_SIDE
        if realtime
        else settings.MAX_IMAGE_SIDE
    )

    try:
        image = load_image_from_bytes(
            data,
            max_side=max_side,
        )

    except ValueError as exc:
        raise HTTPException(
            status_code=400,
            detail=str(exc),
        ) from exc

    logger.info(
        "Prediction request | realtime=%s | image_size=%s",
        realtime,
        image.size,
    )

    try:
        result = service.predict(
            image,
            realtime=realtime,
        )

        logger.info(
            "Prediction completed | realtime=%s "
            "| analysis_mode=%s | detections=%s "
            "| analyzed_leaves=%s | inference_ms=%s",
            realtime,
            result["health"]["analysis_mode"],
            len(result["detections"]),
            result["health"]["analyzed_count"],
            result["inference_ms"],
        )

        return result

    except Exception as exc:
        logger.exception(
            "Prediction failed | realtime=%s",
            realtime,
        )

        raise HTTPException(
            status_code=500,
            detail=(
                f"Gagal melakukan prediksi: "
                f"{type(exc).__name__}: {exc}"
            ),
        ) from exc


@router.get("/model-info")
def model_info(request: Request):
    model1 = getattr(
        request.app.state,
        "model1",
        None,
    )

    model2 = getattr(
        request.app.state,
        "model2",
        None,
    )

    model3 = getattr(
        request.app.state,
        "model3",
        None,
    )

    return {
        "model1": (
            model1.describe()
            if model1 else None
        ),
        "model2": (
            model2.describe()
            if model2 else None
        ),
        "model3": (
            model3.describe()
            if model3 else None
        ),
    }
