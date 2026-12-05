ARG OPENWEBUI_TAG=main
FROM ghcr.io/open-webui/open-webui:${OPENWEBUI_TAG}

LABEL org.opencontainers.image.title="open-web-aiple" \
      org.opencontainers.image.description="Open WebUI personalizado para el curso AI Platform Engineering"

# Valores por defecto (personalizacion y marca). Todos se pueden sobrescribir al ejecutar con -e.
# Nunca pongas secretos aqui: ENV queda en el historial de la imagen.
ENV WEBUI_NAME="AI Platform Lab" \
    DEFAULT_LOCALE="es" \
    ENABLE_SIGNUP=false \
    ENABLE_OLLAMA_API=false \
    OPENAI_API_BASE_URL="http://llama:8080/v1" \
    DEFAULT_MODEL_PARAMS='{"function_calling":"legacy"}' \
    ENABLE_TAGS_GENERATION=false \
    ENABLE_FOLLOW_UP_GENERATION=false \
    ENABLE_AUTOCOMPLETE_GENERATION=false \
    ENABLE_VERSION_UPDATE_CHECK=false

# Docker marca el contenedor como "healthy" solo cuando la app responde
HEALTHCHECK --interval=30s --timeout=5s --start-period=90s --retries=3 \
  CMD curl -fs http://localhost:8080/health || exit 1
