
from functools import lru_cache
from pathlib import Path
from typing import List

from pydantic_settings import BaseSettings, SettingsConfigDict

BASE_DIR = Path(__file__).resolve().parent.parent


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=BASE_DIR / ".env",
        extra="ignore",
    )

    APP_NAME: str = "ChiliGuard AI"
    APP_VERSION: str = "1.0.0"
    HOST: str = "0.0.0.0"
    PORT: int = 8000
    DEBUG: bool = False
    CORS_ORIGINS: str = "*"

    DEVICE: str = "auto"

    MODEL1_DIR: str = "saved_models/model1"
    MODEL2_DIR: str = "saved_models/model2"
    MODEL3_DIR: str = "saved_models/model3"

    DETECTION_CONF_THRESHOLD: float = 0.40
    MODEL3_CONF_THRESHOLD: float = 0.25

    MODEL3_IMAGE_SIZE: int = 640
    MAX_DETECTIONS: int = 30
    MAX_LEAF_DETECTIONS: int = 30

    RFDETR_OPTIMIZE: bool = False

    MAX_UPLOAD_MB: int = 10
    MAX_IMAGE_SIDE: int = 1280
    REALTIME_MAX_SIDE: int = 512
    TOP_K: int = 3

    # Live Detection menjalankan Model 1 dan Model 3.
    # Model 2 dijalankan pada Full Scan untuk mengurangi beban CPU.
    MODEL2_REALTIME_ENABLED: bool = False

    @property
    def cors_list(self) -> List[str]:
        return [
            x.strip()
            for x in self.CORS_ORIGINS.split(",")
            if x.strip()
        ]

    def resolve_dir(self, value: str) -> Path:
        path = Path(value)

        if path.is_absolute():
            return path

        return BASE_DIR / path


@lru_cache
def get_settings() -> Settings:
    return Settings()
