# Crear las imágenes de llama y Open WebUI

Cómo construir, probar y publicar desde cero las tres imágenes del curso. El material base está en [tools/](tools/) (Dockerfiles, `entrypoint.sh` y el panel `index.html`).

| Imagen | Qué es |
|---|---|
| `llama-aiple:1.4-gpu` | `llama.cpp` con CUDA 13. Los dos modelos del curso se descargan al volumen la primera vez |
| `llama-aiple:1.4-cpu` | La misma sobre la base de CPU: ~1,2 GB frente a ~6,4 GB |
| `open-web-aiple:1.4` | Open WebUI con la marca del curso, registro cerrado y `HEALTHCHECK`. Una sola: no cambia entre CPU y GPU |

> Los comandos funcionan igual en Bash, zsh y PowerShell. En PowerShell escribe `curl.exe` donde veas `curl`.

## Cambios respecto a la sesión 3

| Antes (sesión 3) | Ahora |
|---|---|
| `llama-curso` | `llama-aiple`, en **dos imágenes**: `1.4-gpu` y `1.4-cpu`, cada una con su Dockerfile |
| `open-webui-curso` | `open-web-aiple:1.4` |
| Base de `llama` sin CUDA | GPU: `llama.cpp:server-cuda13-b12921`. CPU: `llama.cpp:server-b12921`. Versión fijada |
| Todo en CPU | `LLAMA_ARG_N_GPU_LAYERS`: `all` en la de GPU, `0` en la de CPU (se puede cambiar al ejecutar con `-e`) |
| `OPENAI_API_KEY` con valor en la imagen | Sin clave en la imagen: si hace falta, se pasa al ejecutar con `-e` |
| Red `ai-net` | `kyndryl-network` |
| Un `llama` y un Open WebUI | `llama-gpu` (8081) y `llama-cpu` (8082) en paralelo, y **un solo** Open WebUI con las dos conexiones, que muestra los modelos como `gpu.<modelo>` y `cpu.<modelo>` |
| `1.3-<nombre>` | `1.4-gpu`, `1.4-cpu` y `1.4`, sin sufijo de nombre |

## Requisitos

- Docker. Para probar la GPU: driver NVIDIA (serie 580 o superior para CUDA 13) y NVIDIA Container Toolkit; en Windows, Docker Desktop con WSL2. El `build` en sí no necesita GPU.
- ~15 GB de disco libres.
- Las imágenes son `linux/amd64`.

## Paso 0 · Carpeta de trabajo

Trabaja desde la carpeta que **contiene** `llama/` y `open-web/` (en este curso, `tools/`). Si partes de cero:

```text
├── llama/
│   ├── Dockerfile-gpu
│   ├── Dockerfile-cpu
│   ├── entrypoint.sh      # el de la sesión 3, sin cambios
│   ├── .dockerignore      # contiene: models
│   └── models/            # se crea al ejecutar
└── open-web/
    ├── Dockerfile
    ├── .dockerignore      # contiene: data
    └── data/              # se crea al ejecutar
```

Si versionas con git, ignora `llama/models/` y `open-web/data/`.

## Paso 1 · `llama/Dockerfile-gpu` y `llama/Dockerfile-cpu`

`llama/Dockerfile-gpu`:

```dockerfile
FROM ghcr.io/ggml-org/llama.cpp:server-cuda13-b12921

LABEL org.opencontainers.image.title="llama-aiple" \
      org.opencontainers.image.description="llama.cpp con GPU NVIDIA (CUDA 13) para el curso AI Platform Engineering"

# GPU: all manda todas las capas del modelo a la GPU. Se puede sobrescribir al ejecutar con -e LLAMA_ARG_N_GPU_LAYERS=0
ENV LLAMA_ARG_MODELS_DIR=/models \
    LLAMA_ARG_MODELS_MAX=1 \
    LLAMA_ARG_HOST=0.0.0.0 \
    LLAMA_ARG_PORT=8080 \
    LLAMA_ARG_N_GPU_LAYERS=all \
    LLAMA_ARG_THREADS=4 \
    LLAMA_ARG_CTX_SIZE=8192 \
    LLAMA_ARG_N_PARALLEL=1

# Los dos modelos del curso se descargan al volumen en el primer arranque (formato: nombre=url)
ENV LLAMA_MODELS="qwen2.5-0.5b=https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf \
llama3.2-1b=https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf"

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
# sed quita los saltos de línea de Windows (CRLF), que romperían el script
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh && chmod +x /usr/local/bin/entrypoint.sh

# Los modelos viven en un volumen, no en la imagen
VOLUME /models
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
```

`llama/Dockerfile-cpu` es igual salvo dos líneas:

```dockerfile
FROM ghcr.io/ggml-org/llama.cpp:server-b12921

LABEL org.opencontainers.image.title="llama-aiple" \
      org.opencontainers.image.description="llama.cpp solo CPU para el curso AI Platform Engineering"

# CPU: 0 deja todas las capas del modelo en CPU
ENV LLAMA_ARG_MODELS_DIR=/models \
    LLAMA_ARG_MODELS_MAX=1 \
    LLAMA_ARG_HOST=0.0.0.0 \
    LLAMA_ARG_PORT=8080 \
    LLAMA_ARG_N_GPU_LAYERS=0 \
    LLAMA_ARG_THREADS=4 \
    LLAMA_ARG_CTX_SIZE=8192 \
    LLAMA_ARG_N_PARALLEL=1

# Los dos modelos del curso se descargan al volumen en el primer arranque (formato: nombre=url)
ENV LLAMA_MODELS="qwen2.5-0.5b=https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf \
llama3.2-1b=https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf"

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
# sed quita los saltos de línea de Windows (CRLF), que romperían el script
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh && chmod +x /usr/local/bin/entrypoint.sh

# Los modelos viven en un volumen, no en la imagen
VOLUME /models
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
```

| Línea | `Dockerfile-gpu` | `Dockerfile-cpu` |
|---|---|---|
| `FROM` | `...llama.cpp:server-cuda13-b12921` | `...llama.cpp:server-b12921` |
| `LLAMA_ARG_N_GPU_LAYERS` | `all` | `0` |

Los modelos no van en la imagen. Llama 3.2 usa la licencia comunitaria de Meta: revísala antes de redistribuir.

## Paso 2 · `open-web/Dockerfile`

Sin CUDA: Open WebUI solo es la interfaz; el cómputo está en `llama`.

```dockerfile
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
```

`open-web/.dockerignore`: una línea, `data`.

## Paso 3 · Construir

Define primero el registry y úsalo en todos los comandos.

**GitHub (GHCR).** Todo en minúsculas:

```bash
REGISTRY=ghcr.io/kyndryl-technical-evolution
```

```powershell
$REGISTRY = "ghcr.io/kyndryl-technical-evolution"
```

```bash
docker build -f llama/Dockerfile-gpu -t ${REGISTRY}/llama-aiple:1.4-gpu ./llama
docker build -f llama/Dockerfile-cpu -t ${REGISTRY}/llama-aiple:1.4-cpu ./llama
docker build -t ${REGISTRY}/open-web-aiple:1.4 ./open-web
docker images
```

La primera vez tarda por la descarga de las bases (la de CUDA son 2,4 GB); después, segundos.

## Paso 4 · Probar

```bash
docker network create kyndryl-network

docker run -d --name llama-gpu --network kyndryl-network --gpus all -p 8081:8080 -v "${PWD}/llama/models:/models" ${REGISTRY}/llama-aiple:1.4-gpu
docker logs -f llama-gpu

docker run -d --name llama-cpu --network kyndryl-network --cpus 4 -p 8082:8080 -v "${PWD}/llama/models:/models" ${REGISTRY}/llama-aiple:1.4-cpu

docker run -d --name ow-aiple --network kyndryl-network -p 3002:8080 -v "${PWD}/open-web/data:/app/backend/data" -e 'OPENAI_API_BASE_URLS=http://llama-gpu:8080/v1;http://llama-cpu:8080/v1' -e 'OPENAI_API_KEYS=;' -e 'OPENAI_API_CONFIGS={"0":{"prefix_id":"gpu"},"1":{"prefix_id":"cpu"}}' ${REGISTRY}/open-web-aiple:1.4
```

- Sin GPU: omite `llama-gpu`.
- Abre <http://localhost:3002> (modelos `gpu.*` y `cpu.*`) y [tools/index.html](tools/index.html) para comparar tokens por segundo.

## Paso 5 · Publicar

```bash
docker login ghcr.io -u <usuario>
docker push ${REGISTRY}/llama-aiple:1.4-gpu
docker push ${REGISTRY}/llama-aiple:1.4-cpu
docker push ${REGISTRY}/open-web-aiple:1.4
docker logout ghcr.io
```

- La contraseña de `docker login` es un token (PAT classic con `write:packages`), nunca la de la cuenta y nunca con `-p`.
- Los paquetes nuevos nacen **privados**: para que otros los descarguen sin credenciales, cambia su visibilidad a *Public* en *Package settings*.
- El primer `push` de un paquete nuevo puede responder `denied`: repítelo.
- Autenticación y permisos de la organización: [README-GHCR.md](../Clase-03-Registry/registries/README-GHCR.md) y el material de la [sesión 3](../Clase-03-Registry/LAB-03-Customizacion-Registry.md).

### Ejemplo con Docker Hub

Solo cambia la variable y el `login`; el resto de los comandos es el mismo.

```bash
REGISTRY=docker.io/<usuario>
```

```powershell
$REGISTRY = "docker.io/<usuario>"
```

```bash
docker login -u <usuario>
docker build -f llama/Dockerfile-gpu -t ${REGISTRY}/llama-aiple:1.4-gpu ./llama
docker build -f llama/Dockerfile-cpu -t ${REGISTRY}/llama-aiple:1.4-cpu ./llama
docker build -t ${REGISTRY}/open-web-aiple:1.4 ./open-web
docker push ${REGISTRY}/llama-aiple:1.4-gpu
docker push ${REGISTRY}/llama-aiple:1.4-cpu
docker push ${REGISTRY}/open-web-aiple:1.4
docker logout
```

La contraseña es un access token de Docker Hub, no la de la cuenta. Cómo crearlo: [README-DockerHub.md](../Clase-03-Registry/registries/README-DockerHub.md) y la sesión 3. Para ACR o ECR, solo cambia el prefijo y la credencial (mismos documentos de la sesión 3).

## En adelante

Aunque construyas tus propias imágenes, en las sesiones siguientes tomamos como referencia las que ya están preparadas:

```bash
docker pull ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-gpu
docker pull ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-cpu
docker pull ghcr.io/kyndryl-technical-evolution/open-web-aiple:1.4
```

## Opcional

**Respaldo sin red** (`docker save` / `docker load`, como en la sesión 2):

```bash
docker save ${REGISTRY}/llama-aiple:1.4-gpu | gzip > llama-aiple-1.4-gpu.tar.gz
docker load < llama-aiple-1.4-gpu.tar.gz
```

**Driver anterior a la serie 580:** copia `Dockerfile-gpu` como `Dockerfile-cuda12`, cambia el `FROM` a `ghcr.io/ggml-org/llama.cpp:server-cuda12-b12921` y construye con el tag `1.4-cuda12`. El tag de la base existe en el registry; la variante no se ha probado.

## Limpieza

```bash
docker rm -f llama-gpu llama-cpu ow-aiple
docker network rm kyndryl-network
```
