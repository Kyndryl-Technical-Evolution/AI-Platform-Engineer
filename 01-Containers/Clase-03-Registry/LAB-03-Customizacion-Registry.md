# Lab 3 · Customizar la imagen y publicarla en un registry

**Duración:** 45 minutos en clase · **Requisitos:** clases 1 y 2 completadas · **Cuentas:** al menos **una** de Docker Hub, GitHub o Azure (ver Paso 4)

## Objetivo

Una imagen que solo existe en tu equipo no es un artefacto: es un archivo suelto. Hoy:

1. **Customizas** `open-webui-curso`: marca, idioma, registro cerrado, metadatos de trazabilidad y un `HEALTHCHECK`.
2. **Versionas `llama-curso`** con los **dos modelos** (Qwen2.5 0,5B y Llama 3.2 1B; el segundo era la tarea de la sesión 2) y metadatos OCI.
3. **Les pones versión**: `1.3-<nombre>` en las dos imágenes.
4. **Las publicas en un registry**. El docente muestra los cuatro; **tú eliges uno** y entregas la evidencia:

| Registry | Nombre de la imagen | Credencial |
|---|---|---|
| **Docker Hub** (el clásico) | `<usuario>/open-webui-curso:1.3-<nombre>` | Access token de Docker Hub |
| **GitHub Container Registry (GHCR)** | `ghcr.io/<usuario-u-organizacion>/open-webui-curso:1.3-<nombre>` | Personal access token (classic) |
| **Azure Container Registry (ACR)** | `<registry>.azurecr.io/aiple/open-webui-curso:1.3-<nombre>` | Admin user (lab) o token del registry |
| **Amazon ECR (AWS)** | `<account-id>.dkr.ecr.<region>.amazonaws.com/aiple/open-webui-curso:1.3-<nombre>` | Token temporal de 12 h (`aws ecr get-login-password`) |

**Antes de la clase, deja lista la cuenta y las credenciales del registry que vayas a usar** con su guía de configuración previa:

- [Docker Hub](registries/README-DockerHub.md)
- [GitHub Container Registry (GHCR)](registries/README-GHCR.md)
- [Azure Container Registry (ACR)](registries/README-ACR.md)
- [Amazon ECR (AWS)](registries/README-ECR.md)

> `<nombre>` es **tu nombre de pila en minúsculas, sin espacios ni tildes** (por ejemplo `maria`, `luis`). Un tag solo admite letras, números, `_`, `.` y `-`.
>
> Los comandos están en una sola línea para que funcionen igual en PowerShell, CMD, Bash y zsh. No hay secretos en ningún Dockerfile: las credenciales del registry solo se escriben en `docker login`.

## Plan de tiempo

| Parte | Tiempo |
|---|---|
| Paso 0 · Preparar el espacio de trabajo | 3 min |
| Paso 1 · Customizar el Dockerfile | 10 min |
| Paso 2 · Build con metadatos y ejecución | 10 min |
| Paso 3 · Versión `1.3-<nombre>` | 3 min |
| Paso 4 · Publicar en el registry que elijas | 15 min |
| Paso 5 · Descargar y evidencia | 4 min |

## Arquitectura

```mermaid
flowchart LR
    D[Dockerfile<br/>open-webui-curso] -->|docker build| I[(imagen local<br/>open-webui-curso:1.3-nombre)]
    I -->|tag + push| H[(Docker Hub<br/>usuario/...)]
    I -->|tag + push| G[(GHCR<br/>ghcr.io/usuario/...)]
    I -->|tag + push| A[(ACR<br/>registry.azurecr.io/...)]
    I -->|tag + push| E[(ECR<br/>cuenta.dkr.ecr.region.amazonaws.com/...)]
    H -->|docker pull| O[otro equipo]
    G -->|docker pull| O
    A -->|docker pull| O
    E -->|docker pull| O
```

Cuatro ideas para llevarte:

1. **El nombre de la imagen incluye el registry**: `registry/repositorio:tag`. Sin prefijo, Docker asume Docker Hub.
2. **Un tag es una etiqueta móvil; el digest es inmutable.** En producción se despliega por versión o por digest, nunca por `:latest`.
3. **Customizar = valores por defecto con `ENV` y trazabilidad con `LABEL`/`ARG`**, no meter secretos.
4. **Publicar = `login` + `tag` + `push`.** Lo único que cambia entre registries es el prefijo del nombre y la credencial.

## Paso 0 · Prepara el terreno

**Espacio de trabajo.** Todo el lab se hace en tu espacio formal de trabajo: la carpeta **`01-Containers/Clase-03-Registry`**. Ahí creas una subcarpeta por imagen y guardas tus archivos; es lo que entregas.

```bash
cd 01-Containers/Clase-03-Registry
mkdir llama
mkdir open-webui
```

- Si `Clase-03-Registry` todavía no existe, créala primero (`mkdir -p 01-Containers/Clase-03-Registry` en Bash o zsh; `mkdir 01-Containers/Clase-03-Registry` en PowerShell).
- **Ejecuta todos los comandos desde `Clase-03-Registry`**: las rutas `./llama` y `./open-webui` de `docker build` son relativas a esa carpeta.
- Copia en `llama/` tu `entrypoint.sh` y tu `.dockerignore` de la sesión 2 (sin cambios). Si versionas con git, ignora `llama/models/` y `open-webui/data/`.
- `llama-curso` parte de `ghcr.io/ggml-org/llama.cpp:server-b12921` y `open-webui-curso` de `ghcr.io/open-webui/open-webui`.
- Hoy usamos el puerto **3002**, así que no choca con la clase 2.

## Paso 1 · Customiza los Dockerfile

### 1.1 `llama/Dockerfile` (la 1.3 trae los dos modelos)

Es el de la sesión 2 con dos cambios: `ARG`/`LABEL` OCI para la trazabilidad y `LLAMA_MODELS` con los dos modelos. El motor sigue en la imagen y los modelos en el volumen:

```dockerfile
ARG LLAMA_TAG=server-b12921
FROM ghcr.io/ggml-org/llama.cpp:${LLAMA_TAG}

ARG VERSION=1.3
ARG VCS_REF=desconocido
ARG BUILD_DATE=desconocido

LABEL org.opencontainers.image.title="llama-curso" \
      org.opencontainers.image.description="llama.cpp (CPU) para el curso AI Platform Engineering" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${VCS_REF}" \
      org.opencontainers.image.created="${BUILD_DATE}"

ENV LLAMA_ARG_MODELS_DIR=/models \
    LLAMA_ARG_MODELS_MAX=1 \
    LLAMA_ARG_HOST=0.0.0.0 \
    LLAMA_ARG_PORT=8080 \
    LLAMA_ARG_N_GPU_LAYERS=0 \
    LLAMA_ARG_THREADS=4 \
    LLAMA_ARG_CTX_SIZE=8192 \
    LLAMA_ARG_N_PARALLEL=1

ENV LLAMA_MODELS="qwen2.5-0.5b=https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf \
llama3.2-1b=https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf"

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh && chmod +x /usr/local/bin/entrypoint.sh

VOLUME /models
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
```

> Los modelos **no** van en la imagen. Llama 3.2 usa la licencia comunitaria de Meta: revísala antes de redistribuir.

### 1.2 `open-webui/Dockerfile`

Crea `open-webui/Dockerfile`:

```dockerfile
ARG OPENWEBUI_TAG=main
FROM ghcr.io/open-webui/open-webui:${OPENWEBUI_TAG}

# Metadatos que se pasan al construir (--build-arg) y quedan en la imagen como etiquetas OCI
ARG VERSION=1.3
ARG VCS_REF=desconocido
ARG BUILD_DATE=desconocido

LABEL org.opencontainers.image.title="open-webui-curso" \
      org.opencontainers.image.description="Open WebUI personalizado para el curso AI Platform Engineering" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${VCS_REF}" \
      org.opencontainers.image.created="${BUILD_DATE}"

# Valores por defecto (personalizacion y marca). Todos se pueden sobrescribir al ejecutar con -e.
# Nunca pongas secretos aqui: ENV queda en el historial de la imagen.
ENV WEBUI_NAME="AI Platform Lab" \
    DEFAULT_LOCALE="es" \
    ENABLE_SIGNUP=false \
    ENABLE_OLLAMA_API=false \
    OPENAI_API_BASE_URL="http://llama:8080/v1" \
    OPENAI_API_KEY="" \
    DEFAULT_MODEL_PARAMS='{"function_calling":"legacy"}' \
    ENABLE_TAGS_GENERATION=false \
    ENABLE_FOLLOW_UP_GENERATION=false \
    ENABLE_AUTOCOMPLETE_GENERATION=false \
    ENABLE_VERSION_UPDATE_CHECK=false

# Docker marca el contenedor como "healthy" solo cuando la app responde
HEALTHCHECK --interval=30s --timeout=5s --start-period=90s --retries=3 \
  CMD curl -fs http://localhost:8080/health || exit 1
```

Copia también el `.dockerignore` de la clase 2 (o crea uno con `data`) para que la carpeta de datos no entre al contexto de build.

| Novedad | Para qué sirve |
|---|---|
| `ARG VERSION`, `VCS_REF`, `BUILD_DATE` y las `LABEL` | **Trazabilidad**: desde la imagen publicada sabes qué versión es, de qué commit salió y cuándo se construyó |
| `DEFAULT_LOCALE`, `WEBUI_NAME` | **Marca** y valores por defecto de la interfaz |
| `ENABLE_SIGNUP=false` | Registro cerrado por defecto (el primer usuario sigue siendo el administrador) |
| `HEALTHCHECK` | `docker ps` muestra `healthy` o `unhealthy`; los orquestadores lo usan para reiniciar o enrutar |

> **Punto de control:** antes de construir, relee el `ENV`: ¿hay algún valor que no deberías publicar? (`OPENAI_API_KEY` va **vacía** a propósito: la clave real se pasa al ejecutar con `-e` o se escribe en la web, nunca en la imagen.)

## Paso 2 · Construye con metadatos y ejecuta

Sustituye `<nombre>` por el tuyo en todos los comandos:

```bash
docker build -t llama-curso:1.3-<nombre> --build-arg VERSION=1.3-<nombre> --build-arg VCS_REF=abc1234 --build-arg BUILD_DATE=2026-12-04 ./llama
docker build -t open-webui-curso:1.3-<nombre> --build-arg VERSION=1.3-<nombre> --build-arg VCS_REF=abc1234 --build-arg BUILD_DATE=2026-12-04 ./open-webui
```

- En un proyecto real, `VCS_REF` es el commit de git (`$(git rev-parse --short HEAD)`) y `BUILD_DATE` la fecha del build.

Comprueba las etiquetas:

```bash
docker inspect open-webui-curso:1.3-<nombre> --format "{{json .Config.Labels}}"
```

Debes ver `version`, `revision` y `created`. Las etiquetas `source`, `url` y `licenses` vienen de la imagen base, no son tuyas.

Ejecútala y espera a que esté sana:

```bash
docker network create ai-net
docker run -d --name llama --network ai-net --cpus 4 --memory 2g -p 8081:8080 -v "${PWD}/llama/models:/models" llama-curso:1.3-<nombre>
docker run -d --name ow-c3 --network ai-net -p 3002:8080 -v "${PWD}/open-webui/data:/app/backend/data" open-webui-curso:1.3-<nombre>
docker ps
```

`llama` descarga **los dos modelos** al volumen la primera vez (`docker logs llama`; ~1,3 GB en total). En Open WebUI aparecen los dos modelos para elegir.

`STATUS` pasa de `(health: starting)` a `(healthy)` en 1 a 2 minutos. Abre <http://localhost:3002>: ves **AI Platform Lab**, en español y **sin botón de registro**.

Sobrescribir la marca **sin reconstruir**:

```bash
docker rm -f ow-c3
docker run -d --name ow-c3 --network ai-net -p 3002:8080 -v "${PWD}/open-webui/data:/app/backend/data" -e WEBUI_NAME="Mi Laboratorio" open-webui-curso:1.3-<nombre>
```

> **Punto de control:** el nombre cambia sin tocar la imagen. Eso es un valor "por defecto" y no fijo.

## Paso 3 · Versión `1.3-<nombre>`

La imagen ya se llama `open-webui-curso:1.3-<nombre>`. Regla del curso para los tags:

| Tag | Uso |
|---|---|
| `1.3-<nombre>` | Versión concreta con tu nombre. Es lo que se publica y se despliega. |
| `latest` | Solo comodidad. Se mueve con cada publicación; **no se despliega en producción**. |
| digest `@sha256:...` | Contenido exacto e inmutable. Lo más fiable. |

> En este lab **no publiques `latest`**: la evidencia se identifica por tu tag `1.3-<nombre>`.

## Paso 4 · Publica en el registry (elige uno)

Publicas **las dos imágenes** (`open-webui-curso` y `llama-curso`). El patrón es el mismo en los cuatro registries; repite `tag` y `push` para cada imagen (en los ejemplos siguientes se muestra `open-webui-curso`; para `llama-curso` cambia solo el nombre del repositorio):

```text
docker login <servidor>          # credencial: solo aquí
docker tag open-webui-curso:1.3-<nombre> <destino>
docker push <destino>
```

> **Nunca** subas credenciales a git ni las pegues en un Dockerfile. No uses `-p` en `docker login`: quedaría en el historial del shell. Escribe la contraseña cuando la pida.

> **¿Hay que compilar una imagen por registry?** No. Se construye **una sola vez** y `docker tag` le añade un nombre por cada destino; todos apuntan al mismo `IMAGE ID` y al mismo digest. Lo que cambia por registry es el nombre (servidor y propietario) y la credencial. Si prefieres, también puedes construir directamente con el nombre final (`docker build -t <destino> ...`). Solo reconstruirías si quisieras contenido distinto por registry.

### Opción A · Docker Hub

**Configuración previa (cuenta y token):** [registries/README-DockerHub.md](registries/README-DockerHub.md)

**Login, tag y push:**

```bash
docker login -u <usuario>
```

La contraseña que pide es **el token**, no la de tu cuenta.

```bash
docker tag open-webui-curso:1.3-<nombre> <usuario>/open-webui-curso:1.3-<nombre>
docker push <usuario>/open-webui-curso:1.3-<nombre>
```

**Evidencia:** `https://hub.docker.com/r/<usuario>/open-webui-curso/tags` debe listar el tag `1.3-<nombre>`. (Los repositorios nuevos se crean públicos en la cuenta gratuita.)

**Cerrar sesión:** `docker logout`

### Opción B · GitHub Container Registry (GHCR)

**Configuración previa (cuenta, token y, si publicas en una organización, sus permisos):** [registries/README-GHCR.md](registries/README-GHCR.md). Hay dos opciones: **A)** tu usuario personal (`ghcr.io/<tu-usuario>/...`) o **B)** una organización (`ghcr.io/<organizacion>/...`), con los permisos que explica la guía. Siempre en minúsculas.

**Login, tag y push:**

```bash
docker login ghcr.io -u <usuario>
```

La contraseña es **el token**.

```bash
docker tag open-webui-curso:1.3-<nombre> ghcr.io/<usuario-u-organizacion>/open-webui-curso:1.3-<nombre>
docker push ghcr.io/<usuario-u-organizacion>/open-webui-curso:1.3-<nombre>
```

**Evidencia:** GitHub → tu perfil → pestaña **Packages** → `open-webui-curso` → el tag `1.3-<nombre>` en **Recent tagged image versions**.

> El paquete nuevo es **privado** por defecto. Para que otros lo descarguen, entra al paquete → **Package settings** → **Change visibility**. Para la evidencia basta con que tú lo veas.

**Cerrar sesión:** `docker logout ghcr.io`. Cuando termines, revoca el token en GitHub.

### Opción C · Azure Container Registry (ACR)

**Configuración previa (crear el registry y credenciales, sin Azure CLI):** [registries/README-ACR.md](registries/README-ACR.md)

**Login, tag y push:**

```bash
docker login <registry>.azurecr.io
```

Usuario y contraseña de la configuración previa (la contraseña no se muestra al escribirla).

```bash
docker tag open-webui-curso:1.3-<nombre> <registry>.azurecr.io/aiple/open-webui-curso:1.3-<nombre>
docker push <registry>.azurecr.io/aiple/open-webui-curso:1.3-<nombre>
```

**Evidencia:** Registry → **Services → Repositories** → `aiple/open-webui-curso` → tag `1.3-<nombre>` con su digest.

**Cerrar sesión:** `docker logout <registry>.azurecr.io`. Al terminar, desactiva el admin user o elimina el registry para no generar costo.

### Opción D · Amazon ECR (AWS)

**Configuración previa (crear el repositorio y obtener el token, sin instalar el CLI):** [registries/README-ECR.md](registries/README-ECR.md). En ECR **el repositorio `aiple/open-webui-curso` se crea antes del push**, y la contraseña es un **token temporal de 12 horas** con el usuario `AWS`.

**Login, tag y push:**

```bash
docker login --username AWS --password-stdin <account-id>.dkr.ecr.<region>.amazonaws.com
```

Pega el token y pulsa Enter (la guía explica cómo sacarlo de CloudShell).

```bash
docker tag open-webui-curso:1.3-<nombre> <account-id>.dkr.ecr.<region>.amazonaws.com/aiple/open-webui-curso:1.3-<nombre>
docker push <account-id>.dkr.ecr.<region>.amazonaws.com/aiple/open-webui-curso:1.3-<nombre>
```

**Evidencia:** Consola → ECR → **Repositories** → `aiple/open-webui-curso` → imagen con tag `1.3-<nombre>` y su digest.

**Cerrar sesión:** `docker logout <account-id>.dkr.ecr.<region>.amazonaws.com`. Elimina el repositorio al terminar: ECR cobra por almacenamiento.

## Paso 5 · Descarga como otro equipo y evidencia

Borra tu copia local con el nombre del registry y descárgala del registry (ejemplo con Docker Hub; usa **tu** destino):

```bash
docker rmi <usuario>/open-webui-curso:1.3-<nombre>
docker pull <usuario>/open-webui-curso:1.3-<nombre>
docker images --digests <usuario>/open-webui-curso
```

El `IMAGE ID` coincide con el de `open-webui-curso:1.3-<nombre>`: es **exactamente** la misma imagen. Anota el **digest** (`sha256:...`).

> **Punto de control:** si publicas otra imagen distinta con el mismo tag, el tag se mueve al nuevo contenido, pero el digest antiguo sigue siendo la imagen antigua. Por eso se despliega por digest cuando importa la reproducibilidad.

## Limpieza

```bash
docker rm -f ow-c3 llama
docker network rm ai-net
docker logout
```

(Añade `docker logout ghcr.io`, `docker logout <registry>.azurecr.io` o `docker logout <account-id>.dkr.ecr.<region>.amazonaws.com` según lo que hayas usado.) Revoca los tokens que ya no necesites.

## Entregables

Envía la evidencia del registry que elegiste:

1. `llama/Dockerfile` y `open-webui/Dockerfile`.
2. Salida de `docker inspect open-webui-curso:1.3-<nombre> --format "{{json .Config.Labels}}"` con `version`, `revision` y `created`.
3. Captura de `docker ps` con `(healthy)`.
4. Captura de la página del registry (Docker Hub, GHCR, ACR o ECR) mostrando el tag `1.3-<nombre>`.
5. Open WebUI listando **los dos modelos** (Qwen y Llama 3.2).
6. Salida de `docker pull` y `docker images --digests` con el **digest** de tu imagen.

> **Revisa antes de enviar:** que las capturas **no muestren tokens ni contraseñas**.

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `denied: requested access to the resource is denied` en `push` | No hiciste `docker login`, o el nombre no lleva tu usuario/registry como prefijo |
| `unauthorized` en `docker login` (Docker Hub) | Usaste la contraseña de la cuenta en vez del token, o el token es de solo lectura |
| `denied: permission_denied: write_package` (GHCR) | El token no tiene `write:packages`, o es *fine-grained* |
| `invalid reference format` | El nombre lleva mayúsculas (usuario de GHCR/Docker Hub) o caracteres no permitidos en el tag |
| `unauthorized` en login a ACR | Admin user desactivado o contraseña mal copiada |
| El nombre del ACR no se acepta | Debe ser único en Azure: solo minúsculas y números, 5 a 50 caracteres |
| `repository does not exist` o `no basic auth credentials` en ECR | No creaste el repositorio en esa región, o el token de 12 h caducó: repite el login |
| `name unknown` o `manifest unknown` en `pull` | Tag o ruta mal escritos; revisa la página del registry |
| `port is already allocated` (3002) | Otro contenedor usa el puerto; `docker ps` y detén el que sobre |
| El contenedor queda en `(health: starting)` mucho tiempo | Open WebUI tarda la primera vez; mira `docker logs ow-c3` |
