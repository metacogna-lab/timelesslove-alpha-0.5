# syntax=docker/dockerfile:1.6
FROM python:3.11-slim AS runtime

ARG POETRY_VERSION=1.8.3

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    BACKEND_PORT=8000

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential libpq-dev ffmpeg curl \
    && rm -rf /var/lib/apt/lists/*

COPY . /app

RUN python -m pip install --upgrade pip \
    && if [ -f "pyproject.toml" ]; then \
        pip install "poetry==${POETRY_VERSION}" \
        && poetry config virtualenvs.create false \
        && poetry install --no-interaction --no-root --only main; \
    elif [ -f "requirements.txt" ]; then \
        pip install -r requirements.txt; \
    else \
        echo "No pyproject.toml or requirements.txt found in backend/ directory" >&2 \
        && exit 1; \
    fi

EXPOSE 8000

CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${BACKEND_PORT}"]
