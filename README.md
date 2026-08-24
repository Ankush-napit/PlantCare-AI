PlantCare-AI 

AI-Powered Plant Disease Detection, Severity Analysis & Treatment Guidance

PlantCare-AI is an end-to-end AI system designed to identify plant diseases from leaf images, estimate disease severity, and provide evidence-based guidance to users.

The system combines Deep Learning, Computer Vision, image-based lesion analysis, document retrieval, and automated report generation into a single pipeline.

**** Key Features ****

🌱 Multi-crop disease classification

🧠 EfficientNet-B0 based image classification

🔍 Automatic lesion/infection localization without pixel-level annotations

📊 Disease severity estimation as a percentage of affected leaf area

📚 Evidence-based treatment guidance using verified reference documents

📝 Automated disease report generation

🎯 Confidence-aware predictions

🛡️ Avoids providing disease guidance when model confidence is below the configured threshold

🌐 Suitable for integration with a web application/API

🌾 Supported Crops & Diseases

PlantCare-AI is trained to classify 27 disease/healthy-leaf classes across 3 crops.

The project can be extended to additional crops and disease classes by adding appropriately labelled training data and updating the model configuration.

Note: The exact class names depend on the dataset used for training. Update this section with your final class list before publishing the repository.

🏗️ System Architecture

The PlantCare-AI pipeline consists of six major stages:

                  ┌─────────────────────┐
                  │    Leaf Image       │
                  └──────────┬──────────┘
                             │
                             ▼
                ┌────────────────────────┐
                │ EfficientNet-B0        │
                │ Disease Classification │
                └──────────┬─────────────┘
                           │
                    Disease + Confidence
                           │
                           ▼
                ┌────────────────────────┐
                │ Leaf / Lesion Analysis │
                │ Computer Vision        │
                └──────────┬─────────────┘
                           │
                           ▼
                ┌────────────────────────┐
                │ Severity Estimation    │
                │ Affected Leaf Area (%) │
                └──────────┬─────────────┘
                           │
                           ▼
                ┌────────────────────────┐
                │ Verified Knowledge Base │
                │ + Document Retrieval   │
                └──────────┬─────────────┘
                           │
                           ▼
                ┌────────────────────────┐
                │ Guidance & Report      │
                │ Generation             │
                └────────────────────────┘

🔬 How It Works

1. Disease Classification

The input leaf image is passed to an EfficientNet-B0 deep learning model.

The model predicts:

Disease/class name

Confidence score

Example:

Prediction: Tomato Late Blight
Confidence: 94.6%

2. Infection / Lesion Localization

PlantCare-AI uses a computer-vision approach to identify potentially infected regions without requiring manually annotated lesion masks.

The basic observation is:

Healthy leaf regions are generally green, while diseased regions may contain non-green areas.

The system therefore analyzes the color characteristics of the leaf and identifies candidate lesion regions.

3. Disease Severity Estimation

After identifying the leaf and potential infected regions, the system estimates disease severity.

A simplified formulation is:

Severity (%) =
(Infected Leaf Area / Total Leaf Area) × 100

This produces an interpretable severity value such as:

Estimated Severity: 18.4%

4. Evidence-Based Guidance

The predicted disease is used to retrieve relevant information from a knowledge base containing verified agricultural reference documents.

The retrieval layer is designed to reduce unsupported recommendations by grounding the guidance in reference material.

Possible information includes:

Disease description

Symptoms

Causes

Prevention

Management practices

Recommended agricultural practices

5. Automated Report Generation

The system combines:

Disease prediction

Confidence score

Severity estimate

Retrieved evidence

Management information

to generate a concise disease assessment report.

6. Confidence-Aware Decision Making

PlantCare-AI uses a confidence threshold before providing disease-specific guidance.

For example:

Confidence >= 70%
        ↓
Provide prediction + guidance

Confidence < 70%
        ↓
Flag prediction as uncertain
and avoid disease-specific advice

This is intended to reduce the risk of presenting uncertain predictions as reliable diagnoses.

🧠 Model

EfficientNet-B0

PlantCare-AI uses EfficientNet-B0 as the primary image classification model.

Why EfficientNet-B0?

Good accuracy-to-computation ratio

Relatively lightweight architecture

Suitable for image classification

Can be fine-tuned using transfer learning

Practical for deployment compared with larger architectures

🛠️ Technology Stack

Category

Technology

Programming Language

Python

Deep Learning

PyTorch / Torchvision

Classification Model

EfficientNet-B0

Computer Vision

OpenCV

Data Processing

NumPy, Pandas

Machine Learning Utilities

Scikit-learn

Image Processing

PIL

Knowledge Retrieval

Document Retrieval / RAG Pipeline

API / Backend

Flask / FastAPI

Deployment

Docker

Version Control

Git / GitHub

Update the technology table if your final implementation uses a different framework.

📂 Suggested Project Structure

PlantCare-AI/
│
├── app/
│   ├── app.py
│   ├── routes/
│   └── services/
│
├── model/
│   ├── model.py
│   └── weights/
│
├── preprocessing/
│   ├── image_preprocessing.py
│   └── lesion_detection.py
│
├── knowledge_base/
│   └── documents/
│
├── utils/
│   ├── severity.py
│   └── report_generator.py
│
├── templates/
│   └── index.html
│
├── static/
│
├── requirements.txt
├── README.md
└── .gitignore

⚙️ Installation

1. Clone the repository

git clone https://github.com/<your-username>/PlantCare-AI.git
cd PlantCare-AI

2. Create a virtual environment

Windows:

python -m venv .venv
.venv\Scripts\activate

Linux/macOS:

python3 -m venv .venv
source .venv/bin/activate

3. Install dependencies

pip install -r requirements.txt

▶️ Running the Application

If your application uses Flask:

python app.py

or:

flask run

If your application uses FastAPI:

uvicorn app:app --reload

Then open the local URL displayed by your application.

Replace these commands with the exact command used by your final project.

📸 Example Workflow

Upload Leaf Image
       ↓
Image Preprocessing
       ↓
EfficientNet-B0 Prediction
       ↓
Disease + Confidence Score
       ↓
Lesion Detection
       ↓
Severity Estimation
       ↓
Knowledge Retrieval
       ↓
Evidence-Based Guidance
       ↓
Final Disease Report

📊 Evaluation

The classification model can be evaluated using standard classification metrics such as:

Accuracy

Precision

Recall

F1-score

Confusion Matrix

Classification Report

For the severity component, suitable evaluation can include comparison between estimated infected area and manually measured reference area.

🔐 Responsible AI Considerations

PlantCare-AI is designed with responsible AI principles in mind.

Confidence Awareness

Low-confidence predictions should not be presented as certain diagnoses.

Evidence Grounding

Disease guidance is retrieved from reference documents rather than relying only on generated text.

Human Verification

AI predictions should support agricultural decision-making, not replace qualified agricultural experts.

Dataset Limitations

Model performance can vary depending on:

Lighting conditions

Camera quality

Leaf orientation

Background complexity

Disease stage

Crop variety

Dataset distribution

🔮 Future Improvements

Potential future enhancements include:

Add more crops and disease classes

Improve lesion segmentation using segmentation models

Add Grad-CAM visual explanations

Improve severity estimation with supervised segmentation

Add multilingual disease guidance

Add mobile application support

Deploy the model using cloud infrastructure

Add model monitoring and performance tracking

Improve RAG evaluation and document ranking

Add expert feedback integration

🎯 Project Objectives

The main objectives of PlantCare-AI are to:

Detect plant diseases from leaf images.

Provide an interpretable confidence score.

Estimate the approximate severity of infection.

Retrieve relevant agricultural information from trusted sources.

Generate a concise and evidence-grounded disease report.

Provide a foundation for scalable AI-assisted crop health monitoring.

👨‍💻 Author

Ankush Napit

AI/ML Engineer | Python | Machine Learning | Deep Learning | Computer Vision | GenAI
