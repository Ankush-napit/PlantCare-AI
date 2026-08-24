# syntax=docker/dockerfile:1

# ---------------------------------------------------------------- builder
FROM python:3.12-slim AS builder

ENV PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    HF_HOME=/opt/hf

WORKDIR /build
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# CPU-only torch FIRST, from PyTorch's own index.
# The default PyPI wheel is the CUDA build and drags in ~2.5 GB of nvidia-* packages.
# This app runs one 224px forward pass per request - there is nothing for a GPU to do.
RUN pip install --index-url https://download.pytorch.org/whl/cpu torch torchvision

# Everything else from PyPI. torch>=2.0 is already satisfied, so it is not re-resolved.
COPY app/requirements.txt .
RUN pip install -r requirements.txt

# Bake the embedding model into the image (~130 MB).
# Without this the first request downloads it, which fails in an air-gapped
# container and makes the first user wait for something the build should own.
RUN python -c "from sentence_transformers import SentenceTransformer; \
SentenceTransformer('BAAI/bge-small-en-v1.5')"

# ---------------------------------------------------------------- runtime
FROM python:3.12-slim AS runtime

LABEL org.opencontainers.image.title="PlantCare-AI" \
      org.opencontainers.image.description="Crop disease diagnosis with cited RAG advisory"

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PATH="/opt/venv/bin:$PATH" \
    HF_HOME=/opt/hf \
    HF_HUB_OFFLINE=1 \
    OMP_NUM_THREADS=2

# opencv-python-headless still needs libgomp for its threading runtime.
RUN apt-get update \
 && apt-get install -y --no-install-recommends libgomp1 curl \
 && rm -rf /var/lib/apt/lists/*

RUN useradd --create-home --uid 10001 plantcare

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder /opt/hf   /opt/hf

WORKDIR /app
COPY app/ /app/

# Milvus Lite writes a lock file inside artifacts/plantcare.db/, and config.py
# creates uploads/ at import. Both must be writable by the non-root user.
RUN mkdir -p /app/uploads \
 && chown -R plantcare:plantcare /app/uploads /app/artifacts

USER plantcare
EXPOSE 5000

HEALTHCHECK --interval=30s --timeout=10s --start-period=90s --retries=3 \
  CMD curl -fsS http://127.0.0.1:5000/health || exit 1

# One worker on purpose. Milvus Lite is a single-writer embedded database - a second
# worker process opening the same .db directory contends on its lock. Threads give
# concurrency without a second copy of the CNN and the embedder in memory.
CMD ["gunicorn", "--bind", "0.0.0.0:5000", \
     "--workers", "1", "--threads", "4", \
     "--timeout", "120", "--graceful-timeout", "30", \
     "--access-logfile", "-", "--error-logfile", "-", \
     "app:app"]
