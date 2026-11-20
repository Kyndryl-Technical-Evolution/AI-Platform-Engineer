# Lab 2 · Imágenes de IA: llama.cpp + Open WebUI

**Duración:** 28 minutos en clase (pasos 0 a 3) · el Paso 4 y la exportación son **para casa** · KodeKloud: 15 minutos en clase y el resto en casa · **Requisitos:** clase 1 completada

## Objetivo

Como platform engineer, tu trabajo es entregar **artefactos reproducibles**. Hoy construyes dos imágenes propias. Primero levantas `llama` y chateas con el modelo local; después construyes Open WebUI y la conectas con él:

- **`llama-curso`**: el motor de inferencia **llama.cpp**, sin GPU, empaquetado con un script que **descarga los modelos a un volumen** (una carpeta tuya, `llama/models`) la primera vez que arranca (hoy, **Qwen2.5 0.5B**).
- **`open-webui-curso`**: la interfaz de chat **Open WebUI**, configurada para hablar con `llama-curso`.

Después, **en casa**, versionas la imagen (la 1.1 declara un segundo modelo) y la exportas como archivo.

> La clave del diseño: **el motor va en la imagen y los modelos viven en un volumen**, versionados por separado. Así la imagen pesa poco y los modelos se descargan una sola vez, aunque cambies de versión del motor.

> No usamos Docker Compose todavía: levantamos cada contenedor con `docker run`. Compose llega en la sesión 5.

Los comandos están en una sola línea para que funcionen igual en PowerShell, CMD, Bash y zsh.

## Plan de tiempo

| Parte | Dónde | Tiempo |
|---|---|---|
| Pasos 0 y 1: preparar y construir `llama-curso:1.0` | Clase | 8 min |
| Paso 2: ejecutar `llama` con volumen y límites, y chatear con el modelo | Clase | 8 min |
| Paso 3: construir `open-webui-curso:1.0`, conectarlo con `llama` y chatear | Clase | 12 min |
| Paso 4: versión 1.1 y rollback | **Casa** | 20 min |
| Exportar e importar la imagen | **Casa** | 10 min |
| Lab de KodeKloud *Docker Images* | 15 min en clase, resto en casa | 2 h en total |

> En clase vas contra el reloj: el modelo (~490 MB) se descarga la **primera vez que arranca `llama`**. Arranca el contenedor en cuanto construyas la imagen.

## Arquitectura

```mermaid
flowchart LR
    B[Navegador<br/>localhost:3001] -->|-p 3001:8080| W[open-webui-curso:1.0<br/>nuestra imagen]
    subgraph red [Red ai-net]
        W -->|http://llama:8080/v1| L[llama-curso:1.0<br/>motor llama.cpp<br/>--cpus 4 --memory 2g]
    end
    W --- V1[(carpeta open-webui/data<br/>usuarios y chats)]
    L --- V2[(carpeta llama/models<br/>Qwen 0.5B · ~490 MB)]
```

Cinco ideas para llevarte:

1. **La imagen lleva el motor, la configuración y la lista de modelos a descargar**, pero no los modelos: esos viven en un volumen: tu carpeta `llama/models`.
2. **Imagen y modelos se versionan por separado.** Cambiar la versión del motor no obliga a descargar otra vez los modelos.
3. Los contenedores de una misma red definida por el usuario se encuentran por **nombre** (`llama`).
4. Los volúmenes guardan lo que cambia (usuarios y chats) y lo que pesa (modelos); la imagen no.
5. Los **límites de CPU y memoria** se fijan al ejecutar el contenedor (`--cpus`, `--memory`), no al construir la imagen.

> La API de `llama` es **compatible con OpenAI**: eso es el formato del protocolo (`/v1/chat/completions`), no los modelos de OpenAI. El modelo que responde es Qwen y nada sale de tu equipo.

## Paso 0 · Prepara el terreno

```bash
docker images
docker ps
```

- Si tu equipo va justo de memoria, detén el contenedor de la sesión 1: `docker stop open-webui`. Hoy usaremos otro puerto (3001), otros nombres y otros volúmenes, así que pueden convivir.
- Necesitas unos **4 GB de memoria libres** para Docker (llama usará hasta 2 GB y Open WebUI cerca de 1 GB) y **15 GB de disco**.
- **Antes de la clase** (el tiempo de clase no alcanza para descargarlo): `docker pull ghcr.io/ggml-org/llama.cpp:server-b12921` (~1,2 GB). Comprueba también que tu equipo llega a `huggingface.co`, de donde `llama` descarga el modelo.

**Espacio de trabajo.** Todo el lab se hace en tu espacio formal de trabajo: la carpeta **`01-Containers/Clase-02-Docker-Images`**. Ahí creas una subcarpeta por imagen y guardas tus archivos; es lo que entregas. Empiezas con la de llama; la de Open WebUI la creas en el Paso 3.

```bash
cd 01-Containers/Clase-02-Docker-Images
mkdir llama
```

- Si `Sesion02` todavía no existe, créala primero (`mkdir -p 01-Containers/Clase-02-Docker-Images` en Bash o zsh; `mkdir 01-Containers/Clase-02-Docker-Images` en PowerShell).
- **Ejecuta todos los comandos desde `Sesion02`**: las rutas `./llama` y `./open-webui` de `docker build` son relativas a esa carpeta.

Al terminar el Paso 3, la carpeta se verá así:

```text
01-Containers/Clase-02-Docker-Images/
├── llama/
│   ├── Dockerfile
│   ├── entrypoint.sh
│   ├── .dockerignore
│   └── models/          ← volumen: se crea solo al arrancar llama
└── open-webui/
    ├── Dockerfile
    ├── .dockerignore
    └── data/            ← volumen: se crea solo al arrancar Open WebUI
```

**Los volúmenes viven en tu espacio de trabajo.** En vez de volúmenes ocultos de Docker, montaremos dos carpetas tuyas dentro de los contenedores: `llama/models` (los modelos) y `open-webui/data` (usuarios y chats). Se crean solas al ejecutar los contenedores, y así ves y controlas lo que guardan.

> Si versionas `Sesion02` con git, ignora `llama/models/` y `open-webui/data/`: pesan cientos de MB.

## Paso 1 · La imagen de llama.cpp

**1.1 Escribe `llama/entrypoint.sh`.** Es el script que descarga los modelos que falten y arranca el servidor:

```sh
#!/bin/sh
# Descarga al volumen /models los modelos declarados en LLAMA_MODELS (solo los que faltan)
# y arranca llama-server. Formato: LLAMA_MODELS="nombre=url nombre2=url2"
set -eu

MODELS_DIR="${LLAMA_ARG_MODELS_DIR:-/models}"

for entry in ${LLAMA_MODELS:-}; do
  name="${entry%%=*}"
  url="${entry#*=}"
  dir="$MODELS_DIR/$name"
  file="$dir/$(basename "$url")"
  if [ -s "$file" ]; then
    echo "[modelos] $name ya está en el volumen"
    continue
  fi
  echo "[modelos] descargando $name desde $url"
  mkdir -p "$dir"
  curl -fsSL --retry 3 -o "$file.part" "$url"
  mv "$file.part" "$file"
  echo "[modelos] $name listo"
done

exec /app/llama-server "$@"
```

> Si usas Windows, guarda el archivo con saltos de línea **LF** (en VS Code, abajo a la derecha, cambia `CRLF` por `LF`). El Dockerfile también los corrige por si acaso.

**1.2 Escribe `llama/Dockerfile`** (archivo sin extensión):

```dockerfile
ARG LLAMA_TAG=server-b12921
FROM ghcr.io/ggml-org/llama.cpp:${LLAMA_TAG}

# Solo CPU. Sin modelo fijo: llama-server sirve todos los GGUF que haya en /models
ENV LLAMA_ARG_MODELS_DIR=/models \
    LLAMA_ARG_MODELS_MAX=1 \
    LLAMA_ARG_HOST=0.0.0.0 \
    LLAMA_ARG_PORT=8080 \
    LLAMA_ARG_N_GPU_LAYERS=0 \
    LLAMA_ARG_THREADS=4 \
    LLAMA_ARG_CTX_SIZE=8192 \
    LLAMA_ARG_N_PARALLEL=1

# Modelos que se descargan al volumen en el primer arranque (formato: nombre=url)
ENV LLAMA_MODELS="qwen2.5-0.5b=https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf"

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
# sed quita los saltos de línea de Windows (CRLF), que romperían el script
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh && chmod +x /usr/local/bin/entrypoint.sh

# Los modelos viven en un volumen, no en la imagen
VOLUME /models
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

LABEL org.opencontainers.image.title="llama-curso" \
      org.opencontainers.image.version="1.0"
```

| Instrucción | Qué hace |
|---|---|
| `ARG LLAMA_TAG` | Permite elegir la versión base al construir |
| `FROM ...:server-b12921` | Parte de la imagen oficial con una **versión fija**. El tag `:server` avanza con cada release; uno fijo da el mismo resultado hoy y en seis meses |
| `ENV LLAMA_ARG_*` | Configura `llama-server` sin tocar su comando de arranque: sirve los modelos de `/models`, solo en CPU y con 4 hilos |
| `ENV LLAMA_MODELS` | **La lista de modelos a descargar**, como `nombre=url`. El nombre es la carpeta del modelo y el que verás en Open WebUI |
| `COPY` + `RUN` | Agrega el script de arranque y lo deja ejecutable |
| `VOLUME /models` | Declara que `/models` es un volumen: los modelos no forman parte de la imagen |
| `ENTRYPOINT` | Al arrancar, descarga lo que falte y luego inicia `llama-server` |
| `EXPOSE` / `LABEL` | Documenta el puerto (no lo publica) y deja metadatos de nombre y versión |

> Las `ENV` son valores por defecto: se pueden sobrescribir al ejecutar con `-e`.

**1.3 Escribe `llama/.dockerignore`** con una sola línea:

```text
models
```

Evita que Docker envíe la carpeta `models` (cientos de MB, cuando ya tenga los modelos) al construir la imagen.

**1.4 Construye y revisa las capas:**

```bash
docker build -t llama-curso:1.0 ./llama
docker history llama-curso:1.0
```

**Punto de control:**

- Aparece `llama-curso:1.0` en `docker images llama-curso`.
- En `docker history` **no hay ninguna capa de cientos de MB que corresponda al modelo**: la imagen lleva el motor y el script, y las instrucciones propias pesan unos pocos KB. El modelo todavía no existe en ninguna parte; se descargará al arrancar.

> La columna de tamaño de `docker images` incluye la imagen base. Para comparar capas usa `docker history`.

## Paso 2 · Ejecuta llama y chatea con el modelo local

Primero comprobamos que el motor funciona **solo**: `llama-server` incluye su propia interfaz web de chat.

**2.1 Ejecuta `llama` con su volumen y límites de recursos:**

> En los comandos con `-v`, `${PWD}` es la carpeta actual (`Sesion02`); funciona en Bash, zsh y PowerShell. En CMD usa `%cd%` en su lugar.

```bash
docker run -d --name llama --cpus 4 --memory 2g -p 8081:8080 -v "${PWD}/llama/models:/models" llama-curso:1.0
docker logs -f llama
```

- `-v "${PWD}/llama/models:/models"`: monta tu carpeta `llama/models` como volumen en `/models`, donde se guardan los modelos. Docker la crea la primera vez.
- `--cpus 4 --memory 2g`: el contenedor no podrá usar más de 4 CPUs ni 2 GB de memoria.
- `-p 8081:8080`: publica el puerto para abrir la web desde tu navegador.

Verás `[modelos] descargando qwen2.5-0.5b ...` y, al terminar, el arranque del servidor. Sal del log con `Ctrl + C` (el contenedor sigue en marcha).

**2.2 Chatea con el modelo:**

1. Abre <http://localhost:8081>: es la interfaz web integrada de llama.cpp. Escribe "Hola".
2. Abre <http://localhost:8081/v1/models>: lista `qwen2.5-0.5b`, el nombre de la carpeta del modelo.

La primera respuesta tarda un poco más: el modelo se carga en memoria la primera vez.

> Un modelo de 0,5B es muy pequeño: las respuestas pueden ser básicas, repetitivas o con errores. Lo importante es que corre en CPU y que entiendes la arquitectura.

**2.3 Mide los recursos mientras responde.** En otra terminal, justo después de enviar una pregunta:

```bash
docker stats --no-stream llama
```

**Punto de control:**

- La web de llama.cpp responde a "Hola" con `qwen2.5-0.5b`.
- Existe tu carpeta `llama/models` con el archivo `.gguf` (~490 MB) dentro.
- `docker stats` muestra un límite de `2GiB` en `MEM USAGE / LIMIT`, y la CPU nunca pasa de 400 % (4 CPUs); vuelve a ~0 % en reposo.

> Esta web sirve para probar los modelos de **este** servidor. Para usar varios backends a la vez (modelos locales y de pago por API), con usuarios e historial, necesitas una plataforma como Open WebUI: es lo que construimos ahora.

## Paso 3 · Tu propia imagen de Open WebUI, conectada con llama

**3.1 Escribe `open-webui/Dockerfile`** (crea antes la carpeta: `mkdir open-webui`):

```dockerfile
ARG OPENWEBUI_TAG=main
FROM ghcr.io/open-webui/open-webui:${OPENWEBUI_TAG}

LABEL org.opencontainers.image.title="open-webui-curso" \
      org.opencontainers.image.version="1.0"

# Conecta con el contenedor llama de la red ai-net (API compatible con OpenAI).
# Los ajustes de modelo y de tareas en segundo plano son para que un modelo
# pequeño en CPU responda con fluidez.
ENV WEBUI_NAME="AI Platform Lab" \
    ENABLE_OLLAMA_API=false \
    OPENAI_API_BASE_URL="http://llama:8080/v1" \
    OPENAI_API_KEY="sin-clave" \
    DEFAULT_MODEL_PARAMS='{"function_calling":"legacy"}' \
    ENABLE_TAGS_GENERATION=false \
    ENABLE_FOLLOW_UP_GENERATION=false \
    ENABLE_AUTOCOMPLETE_GENERATION=false \
    ENABLE_VERSION_UPDATE_CHECK=false
```

| Instrucción | Qué hace |
|---|---|
| `FROM` | Parte de la imagen oficial de Open WebUI |
| `ENV OPENAI_API_BASE_URL` | Apunta al contenedor `llama` **por su nombre**, dentro de la red `ai-net` |
| `ENV OPENAI_API_KEY` | `llama-server` no exige clave; Open WebUI necesita que haya un valor |
| `ENV ENABLE_OLLAMA_API=false` | No busca un servidor Ollama que no existe |
| `ENV DEFAULT_MODEL_PARAMS` | Desactiva las herramientas nativas de Open WebUI: con un modelo de 0,5B generan un prompt de miles de tokens y respuestas en bucle |
| `ENV ENABLE_*_GENERATION` | Apaga tareas en segundo plano (etiquetas, sugerencias, autocompletado) que gastarían CPU del modelo |

> Estas son variables de configuración de Open WebUI. La imagen no contiene el modelo ni tu código: solo agrega configuración sobre la oficial. Más adelante podrás añadir otras conexiones (por ejemplo, la API de OpenAI) con otra URL y otra clave.

**3.2 Escribe `open-webui/.dockerignore`** con una sola línea (evita enviar tus datos al construir):

```text
data
```

**3.3 Construye la imagen y crea la red:**

```bash
docker build -t open-webui-curso:1.0 ./open-webui
docker images open-webui-curso
docker network create ai-net
```

**3.4 Recrea `llama` dentro de la red.** Los contenedores de una red definida por el usuario se encuentran por **nombre**, así que `llama` debe estar en `ai-net`. Como el modelo vive en tu carpeta, no se descarga otra vez:

```bash
docker rm -f llama
docker run -d --name llama --network ai-net --cpus 4 --memory 2g -p 8081:8080 -v "${PWD}/llama/models:/models" llama-curso:1.0
docker logs llama
```

El contenedor es nuevo, pero el log dice `[modelos] qwen2.5-0.5b ya está en el volumen`: el modelo vive en el volumen, no en la imagen.

**3.5 Ejecuta Open WebUI en la misma red:**

```bash
docker run -d -p 3001:8080 --network ai-net -v "${PWD}/open-webui/data:/app/backend/data" --name open-webui-curso open-webui-curso:1.0
```

Espera a que arranque (`docker logs -f open-webui-curso`, hasta ver `Uvicorn running`; `Ctrl + C` para salir del log) y abre <http://localhost:3001>.

1. Crea el usuario administrador de esta instancia (el primero registrado es el admin).
2. En el selector de modelos elige `qwen2.5-0.5b`.
3. Escribe "Hola".

Verifica la configuración y la red:

```bash
docker exec open-webui-curso printenv OPENAI_API_BASE_URL
docker network inspect ai-net
```

**Punto de control:**

- El log de `llama` dice `ya está en el volumen`.
- `printenv` devuelve `http://llama:8080/v1`.
- `docker network inspect ai-net` lista `llama` y `open-webui-curso`.
- El modelo `qwen2.5-0.5b` responde desde Open WebUI.

> Si el modelo no aparece, revisa que `llama` esté en ejecución (`docker ps`), que haya terminado de descargar el modelo (`docker logs llama`) y que ambos contenedores estén en `ai-net`. Open WebUI guarda la conexión en su volumen la primera vez que arranca: por eso usamos una carpeta nueva (`open-webui/data`) y no el volumen de la sesión 1.

## Paso 4 · Versión 1.1: un segundo modelo (para casa)

Platform engineering también es **actualizar artefactos sin romper lo anterior**. La versión 1.1 de `llama-curso` declarará un segundo modelo: **Llama 3.2 1B** (~770 MB). Como los modelos viven en el volumen, el primero **no se descarga otra vez**.

1. Edita `llama/Dockerfile`:
   - Cambia la lista de modelos para añadir el segundo, separado por un espacio:

     ```dockerfile
     ENV LLAMA_MODELS="qwen2.5-0.5b=https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf \
     llama3.2-1b=https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf"
     ```

   - Cambia `version="1.0"` por `version="1.1"`.

2. Reconstruye con un tag nuevo:

   ```bash
   docker build -t llama-curso:1.1 ./llama
   docker history llama-curso:1.1
   docker images llama-curso
   ```

   Observa en la salida del build qué pasos aparecen como `CACHED` y cuáles se recrean.

3. Reemplaza el contenedor de `llama`, **con la misma carpeta de modelos**. Open WebUI y su carpeta de datos siguen como están:

   ```bash
   docker rm -f llama
   docker run -d --name llama --network ai-net --cpus 4 --memory 2g -p 8081:8080 -v "${PWD}/llama/models:/models" llama-curso:1.1
   docker logs -f llama
   ```

   El log dice que Qwen ya está en el volumen y descarga solo `llama3.2-1b`.

4. Recarga <http://localhost:3001>: el selector de modelos ahora lista `qwen2.5-0.5b` y `llama3.2-1b`. Hazle la misma pregunta a ambos y compara las respuestas.

**Punto de control:** <http://localhost:8081/v1/models> lista los dos modelos, tu usuario de Open WebUI sigue existiendo y ambos modelos responden.

**Rollback del motor:** elimina el contenedor y ejecútalo con `llama-curso:1.0`. Vuelves a la versión anterior del motor y su configuración, pero **los dos modelos siguen en el volumen**: se versionan aparte. Para quitar un modelo hay que borrar su carpeta del volumen: `llama/models/llama3.2-1b`. Puedes hacerlo con tu explorador de archivos o, si tu sistema no te deja (en Linux los archivos los crea el contenedor como root), con:

```bash
docker run --rm -v "${PWD}/llama/models:/models" alpine rm -rf /models/llama3.2-1b
```

**Prueba de caché:** vuelve a ejecutar `docker build -t llama-curso:1.1 ./llama` sin cambiar nada. ¿Qué ves en cada paso?

> **Licencias:** Qwen2.5 usa Apache 2.0. Llama 3.2 usa la licencia comunitaria de Meta. Revisa sus términos antes de redistribuir los modelos.

### ¿Dónde vive el modelo? Una decisión de plataforma

Hoy el modelo vive **en un volumen**, y la imagen sabe cómo descargarlo. No es la única opción:

| Opción | Ventajas | Inconvenientes |
|---|---|---|
| **En la imagen** (`ADD` en el Dockerfile) | Un solo artefacto; viaja con `save`/`load` o un registry; funciona sin Internet al arrancar | Imagen muy grande; cambiar de modelo exige reconstruir y volver a publicar |
| **En un volumen** (lo de hoy) | Imagen pequeña; los modelos se versionan aparte y se descargan una vez; cambiar de modelo no reconstruye | Necesita Internet (o el volumen poblado) al primer arranque; hay que gestionar el volumen |
| **En su propia imagen** (imagen de datos montada como volumen) | Motor y modelo se versionan y publican por separado en un registry | Requiere Docker 28 o superior |

**Para discutir:** ¿qué elegirías para un modelo de 70 GB? ¿Y para un entorno sin Internet?

## Exportar e importar la imagen (para casa)

```bash
docker save -o llama-curso-1.1.tar llama-curso:1.1
```

El archivo pesa unos 300 MB: **solo contiene el motor**. Simula otra máquina: elimina el contenedor y la imagen, y vuelve a cargarla.

```bash
docker rm -f llama
docker rmi llama-curso:1.1
docker load -i llama-curso-1.1.tar
docker images llama-curso
```

**Punto de control:** la imagen `llama-curso:1.1` reaparece.

> En otra máquina, la carpeta `llama/models` estaría vacía y el primer arranque volvería a descargar los modelos. Por eso la imagen declara qué descargar.

Para la sesión 3 la nombrarás con el registry. No lo hagas todavía; solo mira el patrón:

```text
docker tag llama-curso:1.1 <registry>/llama-curso:1.1
```

Vuelve a ejecutar `llama` con la 1.1 si lo dejaste detenido, y borra el `.tar` cuando termines si necesitas espacio.

## Retos opcionales

1. **Recursos.** Ejecuta `llama` con `--cpus 1 --memory 1g` en lugar de `--cpus 4 --memory 2g` y compara con `docker stats` y la velocidad de respuesta. ¿Cabe Llama 3.2 1B en 1 GB?
2. **Sobrescribir configuración al ejecutar.** Cambia el contexto sin reconstruir la imagen: añade `-e LLAMA_ARG_CTX_SIZE=4096` a `docker run`. Comprueba con `docker exec llama printenv LLAMA_ARG_CTX_SIZE`. ¿Qué pasa con la memoria?
3. **Un modelo nuevo sin reconstruir.** La lista de modelos también es una variable: ejecuta `llama` con `-e LLAMA_MODELS="nombre=url"` para pedirle otro GGUF de Hugging Face, sin tocar la imagen.
4. **Variante ligera de Open WebUI.** Construye con otra base y compara tamaños:

   ```bash
   docker build --build-arg OPENWEBUI_TAG=slim -t open-webui-curso:1.0-slim ./open-webui
   docker images open-webui-curso
   ```

   La variante `slim` no incluye modelos locales de embeddings ni voz, pero sirve para chatear con `llama`.
5. **`HEALTHCHECK`.** Comprueba si la imagen de llama.cpp ya define uno con `docker image inspect llama-curso:1.1 --format "{{json .Config.Healthcheck}}"` y observa el estado en `docker ps`. ¿Y la de Open WebUI?

## Parte 2 · Lab de KodeKloud (15 min en clase, el resto en casa)

1. Entra a <https://kodekloud.com/studio/labs/docker>.
2. Abre **Docker Images** (2 horas en total, interactivo).
3. En clase arranca el lab y completa las tareas en orden, validando cada una. Anota hasta qué tarea llegaste.
4. Compara lo que hace el lab con lo que construiste con llama.cpp y Open WebUI.
5. Lo que no termines en clase, complétalo como tarea.

## Entrega

**Al terminar la clase** (Pasos 1 a 3):

- Tu carpeta `01-Containers/Clase-02-Docker-Images` con `llama/Dockerfile`, `llama/entrypoint.sh` y `open-webui/Dockerfile` (versión 1.0).
- Salida de `docker images` con `llama-curso:1.0` y `open-webui-curso:1.0`.
- Captura de la web de llama.cpp (`http://localhost:8081`) respondiendo "Hola" con `qwen2.5-0.5b`.
- Captura de Open WebUI (`http://localhost:3001`) respondiendo "Hola" con `qwen2.5-0.5b`.
- Salida de `docker stats --no-stream llama` tomada mientras el modelo responde, y del log que muestra `ya está en el volumen`.

**Como tarea** (Paso 4, exportación y KodeKloud):

- `llama/Dockerfile` con la versión 1.1, en la misma carpeta `Sesion02`.
- Salida de `docker images llama-curso` con los tags 1.0 y 1.1.
- Captura de `http://localhost:3001` respondiendo "Hola" con `qwen2.5-0.5b` y con `llama3.2-1b`.
- Archivo `llama-curso-1.1.tar`.
- Evidencia del lab de KodeKloud completado.

## Limpieza

**Conserva** las imágenes `llama-curso:1.1` y `open-webui-curso:1.0` y tu carpeta `llama/models` (con los modelos): las próximas sesiones parten de ellos. Si necesitas liberar espacio:

```bash
docker image prune
docker system df
```

> Borrar la carpeta `llama/models` elimina los modelos (se descargan otra vez al arrancar `llama`). Borrar `open-webui/data` elimina usuarios y chats de esta instancia. Si no puedes borrarlas por permisos, usa `docker run --rm -v "${PWD}:/w" alpine rm -rf /w/llama/models /w/open-webui/data`.
