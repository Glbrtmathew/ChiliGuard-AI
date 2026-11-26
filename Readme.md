# ChiliGuard AI

**AI-powered chili plant growth and leaf health monitoring.**

ChiliGuard AI is a mobile application that analyzes chili plant images
using three computer vision models. The models are developed and trained
separately, then integrated into a Python FastAPI backend and accessed
through a Flutter application.

The project focuses on applying computer vision to two analysis tasks:
identifying plant growth stages and analyzing individual leaves.

## 1. Project Overview

ChiliGuard AI uses three models with different but connected
responsibilities:

 
| Model | Architecture | Main task | Output |
| :--- | :--- | :--- | :--- |
| Model 1 | RF-DETR | Detect chili plant growth stages | Bounding boxes and growth-stage labels |
| Model 2 | EfficientNetV2-B0 (`timm`) | Classify the condition of a leaf image/crop | Predicted class and class scores |
| Model 3 | YOLO11n (Ultralytics) | Detect individual leaves | Leaf bounding boxes and detection confidence |


**How the models work together**

-   **Model 1 --- Growth-stage detection:** analyzes the plant image to
    identify visible growth stages. The configured classes are
    `seedling`, `vegetative`, `flowering`, and `fruiting`.
-   **Model 3 --- Leaf detection:** locates individual leaves in the
    image and returns their bounding boxes.
-   **Model 2 --- Leaf-condition classification:** receives leaf crops
    obtained from Model 3 and predicts the condition category for each
    crop. The classes configured for the classification project are
    `Bacterial_Spot`, `Cercospora_Leaf_Spot`, `Curl_Virus`,
    `Healthy_Leaf`, `Nutrition_Deficiency`, and `Powdery_Mildew`.

Model 1 and Model 3 perform object detection, while Model 2 performs
image classification. Their outputs are combined by the backend to form
the scan result. The class names above describe the intended project
labels; the deployed class order is read from each model's
metadata/checkpoint.

## 2. Repository Structure

``` text
ChiliGuard-AI/
├── README.md
│
├── notebooks/
│   ├── Model_1_RF_DETR_Training.ipynb
│   ├── Model_2_EfficientNetV2B0_Training.ipynb
│   └── Model_3_YOLO11n_Training.ipynb
│
├── backend/
│   ├── app/
│   │   ├── main.py
│   │   ├── config.py
│   │   ├── api/
│   │   │   └── routes/
│   │   │       ├── health.py
│   │   │       └── prediction.py
│   │   ├── models/
│   │   │   ├── base_loader.py
│   │   │   ├── model1_loader.py
│   │   │   ├── model2_loader.py
│   │   │   └── model3_loader.py
│   │   ├── schemas/
│   │   │   └── prediction_schema.py
│   │   └── services/
│   │       ├── image_processing.py
│   │       ├── prediction_service.py
│   │       └── recommendation_service.py
│   └── saved_models/
│       ├── model1/
│       ├── model2/
│       └── model3/
│
├── mobile/
│   └── chilig_guard_app/
│       └── lib/
│           ├── main.dart
│           ├── core/
│           ├── models/
│           ├── screens/
│           └── widgets/
│
└── assets/
    └── screenshots/
```

`notebooks/` contains the three model-training notebooks.
`saved_models/` represents the model directories expected by the backend
configuration; model weights and metadata may be stored separately and
are not necessarily committed to this repository. The
`assets/screenshots/` folder is reserved for application UI images.

## 3. Model Development Notebooks

The `notebooks/` directory documents the development of the three
computer vision models.

### Model 1 --- RF-DETR: Growth-Stage Detection

**Task:** Object detection.

RF-DETR is used to locate and identify visible chili plant growth stages
in an image. The model predicts bounding boxes, class labels, and
detection confidence.

Configured growth-stage labels:

-   `seedling`
-   `vegetative`
-   `flowering`
-   `fruiting`

Notebook: `Model_1_RF_DETR_Training.ipynb`

### Model 2 --- EfficientNetV2-B0: Leaf-Condition Classification

**Task:** Image classification.

EfficientNetV2-B0 classifies an image of a chili leaf into one of the
condition categories. In the integrated pipeline, the input is a leaf
crop produced using the bounding box from Model 3.

Configured classification labels:

-   `Bacterial_Spot`
-   `Cercospora_Leaf_Spot`
-   `Curl_Virus`
-   `Healthy_Leaf`
-   `Nutrition_Deficiency`
-   `Powdery_Mildew`

Notebook: `Model_2_EfficientNetV2B0_Training.ipynb`

### Model 3 --- YOLO11n: Individual Leaf Detection

**Task:** Object detection.

YOLO11n identifies and localizes individual leaves in the plant image.
Its bounding boxes are used by the backend to extract leaf regions for
the Model 2 classification stage.

Notebook: `Model_3_YOLO11n_Training.ipynb`

> The notebooks are the primary references for each model's actual
> dataset preparation, training configuration, evaluation results, and
> exported checkpoint. Add the final evaluation metrics and training
> details here only when they are available in the notebooks.

## 4. Backend: Model Loading and Prediction Pipeline

The backend is built with **Python and FastAPI**. Its main role is to
load the trained models, receive an image from the mobile application,
run the inference pipeline, and return a structured prediction response.

### 4.1 `app/main.py` --- Application Entry Point

When the backend starts, `main.py`:

1.  Creates the FastAPI application and reads settings from `config.py`.
2.  Runs the startup/lifespan process.
3.  Initializes and loads `Model1Loader`, `Model2Loader`, and
    `Model3Loader`.
4.  Creates `PredictionService` after the model-loading process
    succeeds.
5.  Registers the health-check and prediction routes.

If model loading raises an exception, the startup error is recorded in
`app.state.startup_error` and can be reported by the health endpoint.
Therefore, a running API process does not by itself guarantee that all
models are ready.

### 4.2 Model Loaders

The loader modules connect each trained checkpoint to the inference
pipeline.

 
| File | Responsibility |
| :--- | :--- |
| `base_loader.py` | Shared utilities for reading model metadata/checkpoints, selecting the device, preparing transforms, building a classifier, and running classification. |
| `model1_loader.py` | Loads RF-DETR and runs growth-stage object detection. |
| `model2_loader.py` | Loads the EfficientNetV2-B0 classifier through `timm`, including its class metadata, preprocessing, and trained weights. |
| `model3_loader.py` | Loads YOLO through Ultralytics and runs individual-leaf detection. |


The loaders handle model initialization and inference. The training
workflows are documented separately in the notebooks.

### 4.3 `PredictionService` --- Connecting the Models

`prediction_service.py` coordinates the three models:

1.  The uploaded image is validated and prepared.
2.  Model 1 detects the visible growth stages.
3.  Model 3 detects individual leaves and returns bounding boxes.
4.  The backend validates the leaf boxes and crops the corresponding
    image regions, with padding.
5.  The leaf crops are passed to Model 2 for classification when the
    selected scan mode enables it.
6.  The model outputs are combined into a prediction response and passed
    to the recommendation service.

**Pipeline diagram**

``` mermaid
flowchart TD
    A[Input chili plant image] --> B[Image validation and preprocessing]
    B --> C[Model 1: RF-DETR]
    B --> D[Model 3: YOLO11n]
    C --> E[Growth-stage detection results]
    D --> F[Leaf bounding boxes]
    F --> G[Crop leaf regions]
    G --> H{Is Model 2 enabled for this scan?}
    H -->|Yes| I[Model 2: EfficientNetV2-B0]
    H -->|No| J[Skip leaf classification]
    I --> K[Leaf-condition predictions]
    E --> L[Combine prediction outputs]
    K --> L
    J --> L
    L --> M[RecommendationService]
    M --> N[Structured JSON response]
```

By default, `MODEL2_REALTIME_ENABLED` is `False`. This means Model 2 is
skipped during realtime detection unless the setting is enabled. The
full-scan flow can run the leaf-classification stage.

## 5. Mobile UI and Deployment

The mobile application is built with Flutter. It provides the interface
for capturing or selecting plant images, sending them to the backend,
and displaying the returned analysis.

### 5.1 Application Navigation

The main application uses four navigation sections:

-   **Home:** scan overview and summaries based on locally saved scan
    history.
-   **Scan:** realtime camera detection, image capture, and gallery
    upload.
-   **Knowledge:** locally available chili-plant educational content.
-   **History:** previously saved scan results.

A successful full scan opens the result page. A saved history item can
also be opened again on the result page.

``` mermaid
flowchart TD
    A[Application Start] --> B[Initialize API and Scan History]
    B --> C[Main Navigation]
    C --> H[Home]
    C --> S[Scan]
    C --> K[Knowledge]
    C --> R[History]
    S -->|Full scan completed| RS[Scan Result]
    R -->|Select saved scan| RS
    RS -->|Back| S
    H -->|Open scan| S
    H -->|Open history| R
    H -->|Open knowledge| K
```

### 5.2 UI Screenshots
<table>
  <tr>
    <td align="center">
      <b>1. Home Screen</b><br><br>
      <img width="210" alt="Home Screen" src="https://github.com/user-attachments/assets/101f6a74-1b36-458c-a59c-db5bdef51221" />
    </td>
    <td align="center">
      <b>2. Analisis & Tren Kesehatan</b><br><br>
      <img width="210" alt="Analisis dan Tren Kesehatan" src="https://github.com/user-attachments/assets/e7ab1bce-c1e7-4c3c-a46b-d18f8bfced1d" />
    </td>
    <td align="center">
      <b>3. Analisis Fase Pertumbuhan</b><br><br>
      <img width="210" alt="Analisis Fase Pertumbuhan" src="https://github.com/user-attachments/assets/c062df57-3f06-4a3b-bb2a-79bfa7333a71" />
    </td>
  </tr>
  <tr>
    <td align="center">
      <b>4. Deteksi Objek & Daun</b><br><br>
      <img width="210" alt="Deteksi Objek dan Daun" src="https://github.com/user-attachments/assets/2a416909-9ce7-4c58-897e-8066fdae6b75" />
    </td>
    <td align="center">
      <b>5. Detail Hasil Deteksi</b><br><br>
      <img width="210" alt="Detail Hasil Deteksi" src="https://github.com/user-attachments/assets/6986c247-2e09-487c-9208-c104c85769a6" />
    </td>
    <td align="center">
      <b>6. Pengetahuan & Riwayat</b><br><br>
      <img width="210" alt="Pengetahuan dan Riwayat" src="https://github.com/user-attachments/assets/89ce8a45-48e4-4509-8b64-2162380a36a6" />
    </td>
  </tr>
</table>


  Screen        Screenshot
  ------------- ------------------------------------
  Home          `assets/screenshots/home.png`
  Scan          `assets/screenshots/scan.png`
  Scan Result   `assets/screenshots/result.png`
  Knowledge     `assets/screenshots/knowledge.png`
  History       `assets/screenshots/history.png`

## 6. Running the Application

### Backend

Open a terminal in the backend directory, activate the Python
environment, and start FastAPI:

``` powershell
cd backend
.\.venv\Scripts\Activate.ps1
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Make sure the required Python dependencies, model checkpoints, and model
metadata are available at the paths configured in `config.py` or the
environment file.

### Flutter Application

Open another terminal:

``` powershell
cd mobile/chilig_guard_app
flutter pub get
flutter run
```

Configure the backend base URL in the Flutter application to match the
environment. For an Android emulator, the backend running on the
development computer is commonly accessed through
`http://10.0.2.2:8000`. For a physical phone, use the computer's
reachable local network IP address.

## 7. End-to-End Workflow

The complete workflow connects image input, model inference, and mobile
result display:

``` mermaid
sequenceDiagram
    actor User as User
    participant App as Flutter App
    participant API as FastAPI
    participant PS as PredictionService
    participant M1 as RF-DETR
    participant M3 as YOLO11n
    participant M2 as EfficientNetV2-B0

    User->>App: Capture or select chili plant image
    App->>API: Send image request
    API->>PS: Pass image for prediction
    PS->>M1: Detect growth stages
    M1-->>PS: Growth-stage boxes and labels
    PS->>M3: Detect individual leaves
    M3-->>PS: Leaf bounding boxes
    PS->>PS: Crop detected leaf regions
    opt Model 2 enabled for this scan
        PS->>M2: Classify leaf crops
        M2-->>PS: Leaf-condition classes and scores
    end
    PS->>PS: Combine model outputs
    PS-->>API: Structured prediction response
    API-->>App: Return JSON result
    App->>App: Parse and save full-scan result locally
    App-->>User: Display scan result
```

**In summary:** RF-DETR identifies chili plant growth stages, YOLO11n
locates individual leaves, and EfficientNetV2-B0 classifies the detected
leaf regions. FastAPI loads and coordinates the models, processes their
outputs, and returns the results to the Flutter application for display.
