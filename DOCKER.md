# PlantCare-AI — Docker deployment

## Target layout

```
PlantCare-AI/
├── Dockerfile
├── .dockerignore
├── docker-compose.yml
├── .env                    <- from .env.example, never committed
├── .env.example
├── app/                    <- renamed from plantcare_web/
│   ├── app.py  config.py  classifier.py  leaf_analysis.py
│   ├── kb_backends.py  knowledge_base.py  report.py
│   ├── requirements.txt
│   ├── templates/  static/  uploads/.gitkeep
│   └── artifacts/          <- 17 MB, baked into the image
│       ├── best_cnn.pt  class_index.json  severity.py
│       └── chunks.csv  embeddings.npy  plantcare.db/
│           kb_manifest.json  knowledge_graph.json
├── notebooks/              <- 01, 02, 03, model comparison
└── data/
    ├── rag_documents/      <- the 25 source PDFs
    └── testing_images/
```

Only `app/` enters the build context. Everything else is excluded by
`.dockerignore` and stays in the repo for reproducibility.

## What moves where

| now | goes to | why |
|---|---|---|
| `plantcare_web/plantcare_web/` (nested twice) | `app/` | the double nesting is an unzip artifact and will break `COPY` |
| `*.ipynb` | `notebooks/` | build inputs, not runtime code |
| `rag_documents.zip` (unzipped) | `data/rag_documents/` | notebook 02 input |
| `Testing_images/` | `data/testing_images/` | not needed at runtime |
| `plantcare_kb.zip` contents | `app/artifacts/` | replaces the five KB files |
| `PlantCare_CNN.zip` (169 MB) | delete or archive | `best_cnn.pt` is already extracted |
| `plantcare_rag.zip`, `plantcare_web.zip` | delete | superseded by the folders |
| `plantcare_web/docker-compose.yml` | delete | replaced by the root one |
| `load_milvus.py` | keep in `app/` | only used by the milvus profile |

**The source PDFs do not go in the image.** They are inputs to notebook 02; the
runtime only needs the derived `chunks.csv`, `embeddings.npy` and `plantcare.db/`.
Copying 25 PDFs into the container adds size and nothing else.

## Build and run

```bash
cd PlantCare-AI
cp .env.example .env
python -c "import secrets; print(secrets.token_hex(32))"   # paste into .env

docker compose up --build
```

First build takes 5-10 minutes: torch and the BGE model dominate.
Open http://localhost:5000 and check http://localhost:5000/health.

Startup log should show:

```
[kb] backend    : milvus | dense + BM25 with RRF
[kb] vocabulary : v2 (seven sections)
```

`LEGACY (four sections)` means `app/artifacts/` still holds the old KB.

Plain Docker without compose:

```bash
docker build -t plantcare-ai:latest .
docker run -d --name plantcare -p 5000:5000 \
  -e PLANTCARE_SECRET_KEY="$(python -c 'import secrets;print(secrets.token_hex(32))')" \
  plantcare-ai:latest
```

## Image size

| decision | effect |
|---|---|
| CPU-only torch from the PyTorch index | **~2.5 GB saved** — the PyPI default is the CUDA build plus nvidia-* wheels |
| multi-stage build | compilers and pip caches stay in the builder |
| `python:3.12-slim` over the full image | ~700 MB saved |
| `opencv-python-headless` over `opencv-python` | no X11/libGL chain |
| `--no-cache-dir` | no wheel cache in a layer |
| BGE model baked in | +130 MB, but no runtime download and it works offline |

Expected final image: **1.2-1.6 GB**, most of it torch. Check with
`docker images plantcare-ai` and `docker history plantcare-ai:latest`.

Do not chase this further by removing torch — it is the model runtime.
ONNX Runtime would cut it substantially, but that is a model-export project,
not a Dockerfile change.

## Environment variables

| variable | required | notes |
|---|---|---|
| `PLANTCARE_SECRET_KEY` | **yes** | the app refuses to start without it outside debug |
| `PLANTCARE_CORS_ORIGIN` | no | empty means no CORS headers at all |
| `PLANTCARE_KB_BACKEND` | no | `auto` / `numpy` / `milvus` |
| `PLANTCARE_MILVUS_URI` | no | set only for the milvus profile |
| `PLANTCARE_DEBUG` | **never in Docker** | debug mode exposes an interactive console on error pages |

Never bake secrets into the image with `ENV`. `env_file` and `-e` keep them out
of the layers, where `docker history` would otherwise expose them.

## Model and KB files

Two options, and the compose file ships with the second enabled:

**Baked in** (`COPY app/ /app/`) — one immutable artifact, the image is the
deployable unit. Rebuild to update the KB.

**Volume-mounted** (`./app/artifacts:/app/artifacts`) — swap in a new KB export
and restart, no rebuild. Better while you are still iterating on notebook 02.
Comment the volume out before shipping.

Do not commit `best_cnn.pt` to git. Use Git LFS, or a release asset fetched at
build time.

## Why one gunicorn worker

Milvus Lite is a single-writer embedded database. Two worker processes opening
the same `plantcare.db/` directory contend on its lock file. Threads give
request concurrency without a second copy of the CNN and the embedder in memory
(each worker would cost ~1.5 GB).

If you need real horizontal scaling, switch to the Milvus server profile — then
the database is external, workers are stateless, and `--workers 4` is safe.

## Production readiness

Already handled: gunicorn instead of the dev server, non-root UID 10001, no
debug mode, secret key required at startup, CORS off unless configured, a real
`/health` check, `restart: unless-stopped`, a memory limit.

Still to do before internet exposure:

- **TLS.** Put nginx or Caddy in front; do not expose gunicorn directly.
- **Rate limiting.** `/analyse` runs a CNN forward pass and an embedding per
  request. `flask-limiter` or nginx `limit_req`.
- **Structured logging.** Ship stdout to a collector; JSON logs beat text.
- **Pin your versions.** `requirements.txt` uses `>=`, so two builds a month
  apart differ. Generate a lock file with `pip freeze` inside a working
  container and commit it.
- **Scan the image.** `docker scout cves plantcare-ai:latest` or `trivy image`.
- **Rebuild schedule.** The base image gets CVEs; rebuild monthly.

## Troubleshooting

| symptom | cause |
|---|---|
| `RuntimeError: PLANTCARE_SECRET_KEY is not set` | `.env` missing or `env_file` not wired |
| container exits immediately, no log | `docker compose logs plantcare` |
| `[kb] vocabulary : LEGACY` | old KB still in `app/artifacts/` |
| health check never passes | raise `start_period`; first load takes ~60 s |
| `Permission denied` on `plantcare.db` | the `chown` line was dropped from the Dockerfile |
| model downloads at runtime | the builder's `/opt/hf` was not copied to runtime |
| build context is hundreds of MB | `.dockerignore` missing or in the wrong directory |
