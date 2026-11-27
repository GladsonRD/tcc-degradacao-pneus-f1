FROM python:3.12-slim

# Binario do uv, na mesma versao que gerou o uv.lock.
COPY --from=ghcr.io/astral-sh/uv:0.9.30 /uv /uvx /bin/

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    MPLBACKEND=Agg \
    UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PROJECT_ENVIRONMENT=/app/.venv \
    PATH=/app/.venv/bin:$PATH \
    CACHE_F1=/cache/fastf1-cache \
    XDG_DATA_HOME=/cache \
    SAIDA=/resultados/saida \
    RELATORIO=/resultados/relatorio.html

WORKDIR /app

# As dependencias vem antes do codigo, para aproveitar o cache de camadas.
COPY pyproject.toml uv.lock ./
RUN uv sync --locked --no-dev

COPY src/ ./src/

RUN useradd --create-home --uid 1000 app \
    && mkdir -p /cache /resultados \
    && chown -R app:app /cache /resultados /app
USER app

VOLUME ["/cache"]

CMD ["python", "src/main.py"]
