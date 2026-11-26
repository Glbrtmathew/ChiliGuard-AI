
import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.routes import health, prediction
from app.config import get_settings
from app.models.model1_loader import Model1Loader
from app.models.model2_loader import Model2Loader
from app.models.model3_loader import Model3Loader
from app.services.prediction_service import PredictionService
from app.services.recommendation_service import RecommendationService


logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
)

logger = logging.getLogger("chiliguard")
settings = get_settings()


@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.startup_error = None
    app.state.prediction_service = None

    app.state.model1 = Model1Loader(settings)
    app.state.model2 = Model2Loader(settings)
    app.state.model3 = Model3Loader(settings)

    try:
        logger.info("Memuat Model 1...")
        app.state.model1.load()

        logger.info("Memuat Model 2...")
        app.state.model2.load()

        logger.info("Memuat Model 3...")
        app.state.model3.load()

        app.state.prediction_service = PredictionService(
            model1=app.state.model1,
            model2=app.state.model2,
            model3=app.state.model3,
            recommender=RecommendationService(),
            settings=settings,
        )

        logger.info(
            "ChiliGuard AI siap digunakan. "
            "Model 1, Model 2, dan Model 3 berhasil dimuat."
        )

    except Exception as exc:
        app.state.startup_error = str(exc)

        logger.exception(
            "Gagal memuat model ChiliGuard AI: %s",
            exc,
        )

    yield


app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    description=(
        "ChiliGuard AI API: "
        "Model 1 untuk fase pertumbuhan, "
        "Model 2 untuk klasifikasi penyakit daun, "
        "Model 3 untuk deteksi individual daun."
    ),
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_list,
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(health.router)
app.include_router(prediction.router)


@app.get("/", include_in_schema=False)
def root():
    return {
        "app": settings.APP_NAME,
        "version": settings.APP_VERSION,
        "docs": "/docs",
    }


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(
        "app.main:app",
        host=settings.HOST,
        port=settings.PORT,
        reload=settings.DEBUG,
    )
