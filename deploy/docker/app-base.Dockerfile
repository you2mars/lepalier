# Image commune aux huit services (TEC-OPS topologie) : Python 3.12 + dépendances WeasyPrint + uv + supervisord.
# Images de départ épinglées par digest ; uv dans la version qui produit les uv.lock du dépôt.
# Construite en local par `make images` (ghcr.io/you2mars/app-base:latest), publiée par la CI sur main.
FROM python:3.12.16-slim-trixie@sha256:5b5fe805d367f8f5a359ded6ab2652b7f9a206453ee6ee789c0045ba6ec15016
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 UV_LINK_MODE=copy UV_PYTHON_DOWNLOADS=never TZ=UTC
RUN apt-get update && apt-get install -y --no-install-recommends \
      libpango-1.0-0 libpangoft2-1.0-0 libharfbuzz0b libffi8 libcairo2 libgdk-pixbuf-2.0-0 \
      fonts-dejavu-core shared-mime-info supervisor curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*
COPY --from=ghcr.io/astral-sh/uv:0.13.13@sha256:b22461f453ec935bce4a4c3f81f6a0b108868936a28d19ba268187a561bb27af /uv /usr/local/bin/uv
# /srv appartient à l'utilisateur des services (uid 10001, propriétaire des secrets montés, ADR 0007)
RUN useradd --create-home --uid 10001 app && install -d -o app -g app /srv
USER app
WORKDIR /srv
