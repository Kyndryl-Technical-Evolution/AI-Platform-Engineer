# Clase 2 · Creación de imágenes

**AI Platform Engineering · Módulo 1: Contenedores para IA · Sesión 2 de 6 · Duración: 1 hora**

La sesión dura **1 hora**: 45 minutos de clase (teoría y lab guiado) y 15 minutos de KodeKloud. La versión 1.1, la exportación y el resto del lab de KodeKloud los completas **en casa**.

En la sesión 1 ejecutaste una imagen ajena. Hoy aprendes cómo se construye una imagen y, como platform engineer, creas **dos imágenes propias para un servicio de IA**: un servidor de inferencia (**llama.cpp**, que descarga el modelo **Qwen** a un volumen) y una interfaz de chat (**Open WebUI**) que se conecta a él. Todo corre en CPU, sin GPU. **Primero levantas `llama` y chateas con el modelo local usando su propia web; después construyes tu Open WebUI y lo conectas con él.**

> Aún no usamos Docker Compose: cada contenedor se levanta con `docker run`. Compose llega en la sesión 5.

## Qué lograrás

Al terminar la clase y la tarea podrás:

- Explicar cómo se componen las imágenes: capas, tags y digest.
- Escribir un Dockerfile con las instrucciones principales.
- Construir una imagen de inferencia y mantener sus **modelos en un volumen**, versionados aparte del motor.
- Conectar dos contenedores por una red y limitar su CPU y memoria.
- *(En casa)* Observar cómo la caché de build reutiliza capas al reconstruir.
- *(En casa)* Versionar una imagen (1.0 → 1.1), volver atrás y exportarla con `docker save` y `docker load`.

## Antes de la clase

Como la clase es corta, **llega con esto listo**:

| Requisito | Cómo comprobarlo |
|---|---|
| Docker funcionando | `docker version` |
| Imagen de la sesión 1 | `docker images` lista `ghcr.io/open-webui/open-webui` |
| **Imagen base de llama.cpp descargada** (~1,2 GB; no da tiempo a descargarla en clase) | `docker pull ghcr.io/ggml-org/llama.cpp:server-b12921` |
| **Acceso a Internet al arrancar `llama`** | El primer arranque descarga el modelo (~490 MB) desde huggingface.co |
| Editor de texto (VS Code con la extensión de Docker, recomendado) | Puedes crear y guardar un archivo llamado `Dockerfile` sin extensión |
| Cuenta de KodeKloud | Puedes iniciar sesión |
| Memoria disponible para Docker | Unos 4 GB libres (llama usa hasta 2 GB y Open WebUI cerca de 1 GB) |
| Espacio en disco | Al menos 15 GB libres (imágenes, modelos y el archivo `.tar` de ~300 MB) |

> Si tu contenedor `open-webui` de la sesión 1 sigue corriendo y tu equipo va justo de memoria, detenlo con `docker stop open-webui` durante el lab.

## Tu espacio de trabajo

Todo lo que hagas en esta sesión va en tu espacio formal de trabajo: **`01-Containers/Clase-02-Docker-Images`**. Ahí creas las carpetas (`mkdir llama` al empezar y `mkdir open-webui` más adelante), escribes los Dockerfile y el script de arranque, y ejecutas los comandos `docker build` desde esa carpeta. Es lo que entregas.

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

**Los volúmenes también viven en tu espacio de trabajo:** en vez de volúmenes ocultos de Docker, montas dos carpetas tuyas (`llama/models` para los modelos y `open-webui/data` para usuarios y chats). Si versionas `Sesion02` con git, ignora esas dos carpetas: pesan cientos de MB.

## Agenda

| Min | Bloque |
|---|---|
| 0-3 | Repaso |
| 3-8 | Imágenes, capas y tags |
| 8-15 | Dockerfile |
| 15-43 | Lab guiado: llama.cpp funcionando solo (pasos 1 y 2) y luego Open WebUI conectado (paso 3) |
| 43-45 | Entregables y próxima sesión |
| 45-60 | Lab KodeKloud: Docker Images (arranque; el resto, en casa) |

**Para casa:** Paso 4 del lab (versión 1.1), exportación de la imagen y el resto de KodeKloud.

## Materiales

- Presentación: [Clase-02-Docker-Images.pptx](Clase-02-Docker-Images.pptx)
- Laboratorio paso a paso: [LAB-02-llama-cpp-Open-WebUI.md](LAB-02-llama-cpp-Open-WebUI.md)
- Lab de KodeKloud: <https://kodekloud.com/studio/labs/docker> (abre **Docker Images**)

## Conceptos clave

| Concepto | Idea principal |
|---|---|
| Imagen | Conjunto de capas de solo lectura |
| Capa | Resultado de una instrucción que modifica el sistema de archivos; se comparte y se cachea |
| Contenedor | Capas de la imagen + una capa de escritura efímera |
| Tag | Etiqueta legible (`:main`, `:1.0`); puede moverse |
| Digest | Identificador `sha256` del contenido; no cambia |
| Dockerfile | Receta para construir una imagen |
| Caché de build | Reutiliza capas si la instrucción y su contexto no cambiaron |
| Red definida por el usuario | Conecta contenedores y permite encontrarlos por nombre (`llama`) |
| Límites de recursos | `--cpus` y `--memory` acotan lo que puede usar un contenedor; se fijan al ejecutarlo |
| Modelos en un volumen | Los modelos no van en la imagen: se descargan al primer arranque, se guardan en tu carpeta `llama/models` (un volumen) y se versionan aparte del motor |
| Volumen | Almacenamiento fuera de la imagen y del contenedor; aquí son dos carpetas tuyas montadas en los contenedores: `llama/models` (modelos) y `open-webui/data` (usuarios y chats) |

### Arquitectura del lab

```mermaid
flowchart LR
    B[Navegador<br/>localhost:3001] -->|-p 3001:8080| W[open-webui-curso:1.0<br/>nuestra imagen]
    subgraph red [Red ai-net]
        W -->|http://llama:8080/v1| L[llama-curso:1.0<br/>motor llama.cpp<br/>--cpus 4 --memory 2g]
    end
    W --- V1[(carpeta open-webui/data<br/>usuarios y chats)]
    L --- V2[(carpeta llama/models<br/>Qwen 0.5B · ~490 MB)]
```

**La imagen lleva el motor, la configuración y la lista de modelos a descargar; los modelos viven en un volumen.** Así imagen y modelos se versionan por separado y los modelos se descargan una sola vez. `open-webui-curso` solo agrega configuración sobre la imagen oficial.

Nombre completo de una imagen: `registry/organización/repositorio:tag`

```text
ghcr.io/open-webui/open-webui:main
ghcr.io/ggml-org/llama.cpp:server-b12921
```

## Instrucciones de Dockerfile que usarás

| Instrucción | Qué hace |
|---|---|
| `FROM` | Imagen base |
| `ARG` | Variable solo durante el build |
| `ENV` | Variable que queda en la imagen y en el contenedor |
| `LABEL` | Metadatos |
| `VOLUME` | Declara un directorio como volumen (hoy, `/models`, donde van los modelos) |
| `.dockerignore` | Lista de archivos que Docker no envía al construir (hoy, `models` y `data`) |
| `RUN` | Ejecuta un comando durante el build |
| `COPY` | Copia archivos del contexto a la imagen (hoy, el script de arranque) |
| `WORKDIR` | Directorio de trabajo |
| `USER` | Usuario del proceso |
| `EXPOSE` | Documenta el puerto (no lo publica) |
| `CMD` / `ENTRYPOINT` | Qué se ejecuta al iniciar |

## Comandos de referencia

| Comando | Para qué sirve |
|---|---|
| `docker build -t nombre:tag ./carpeta` | Construir una imagen (la ruta final es el contexto) |
| `docker images` | Listar imágenes |
| `docker history <imagen>` | Ver las capas y su tamaño |
| `docker image inspect <imagen>` | Metadatos en JSON |
| `docker tag <origen> <destino>` | Agregar otro nombre o tag |
| `docker save -o archivo.tar <imagen>` | Exportar una imagen |
| `docker load -i archivo.tar` | Importar una imagen |
| `docker rmi <imagen>` | Eliminar una imagen |
| `docker image prune` | Eliminar imágenes sin etiqueta y sin uso |
| `docker network create <red>` | Crear una red definida por el usuario |
| `docker run --network <red> ...` | Conectar un contenedor a esa red |
| `docker run --cpus 4 --memory 2g ...` | Limitar CPU y memoria del contenedor |
| `docker stats --no-stream <contenedor>` | Ver CPU y memoria en uso |
| `docker logs <contenedor>` | Ver los registros de un contenedor |

## Entregables

**Al terminar la clase:**

1. Tu carpeta `01-Containers/Clase-02-Docker-Images` con `llama/Dockerfile`, `llama/entrypoint.sh` y `open-webui/Dockerfile` (versión 1.0).
2. Salida de `docker images` con `llama-curso:1.0` y `open-webui-curso:1.0`.
3. Capturas de la web de llama.cpp (`http://localhost:8081`) y de Open WebUI (`http://localhost:3001`) respondiendo "Hola" con `qwen2.5-0.5b`.
4. Salida de `docker stats --no-stream llama` tomada mientras el modelo responde, y del log que muestra `ya está en el volumen`.

**Como tarea:**

5. `llama/Dockerfile` con la versión 1.1 (en la misma carpeta `Sesion02`) y salida de `docker images llama-curso` con los tags `1.0` y `1.1`.
6. Captura de `http://localhost:3001` respondiendo con `qwen2.5-0.5b` y con `llama3.2-1b`.
7. El archivo `llama-curso-1.1.tar` generado con `docker save`.
8. Evidencia del lab de KodeKloud *Docker Images* (en clase avanzas 15 minutos; el resto, en casa).

## Problemas frecuentes

| Síntoma | Qué hacer |
|---|---|
| `"docker buildx build" requires exactly 1 argument` | Falta la ruta final de `docker build -t ... ./llama` |
| `failed to read dockerfile` | La carpeta no tiene un archivo llamado `Dockerfile` (¿extensión `.txt`?) o no ejecutas el comando desde `01-Containers/Clase-02-Docker-Images` |
| `llama` no termina de descargar el modelo | Mira `docker logs llama`; revisa tu conexión o proxy: necesita llegar a huggingface.co. Avisa al docente |
| `exec format error` o `bad interpreter` al arrancar `llama` | `entrypoint.sh` tiene saltos de línea de Windows (CRLF): guárdalo con LF |
| El `docker build` tarda mucho al enviar el contexto | Falta el archivo `.dockerignore` (`models` en `llama/`, `data` en `open-webui/`) |
| No puedes borrar `llama/models` o `open-webui/data` (Linux) | Los creó el contenedor como root: `docker run --rm -v "${PWD}:/w" alpine rm -rf /w/llama/models /w/open-webui/data` |
| El build no usa la caché | Algo anterior en el Dockerfile cambió; las capas siguientes se reconstruyen |
| `port is already allocated` | Usa otro puerto a la izquierda de `-p` |
| `image is being used by running container` | `docker rm -f <contenedor>` antes de `docker rmi` |
| `network ai-net not found` | Falta `docker network create ai-net` |
| Open WebUI no lista el modelo | Comprueba que `llama` esté en ejecución y que ambos contenedores usen `--network ai-net`; revisa `docker exec open-webui-curso printenv OPENAI_API_BASE_URL` |
| Open WebUI no muestra el segundo modelo | Recarga la página, comprueba que ejecutas `llama-curso:1.1` (`docker ps`) y que `docker logs llama` muestra que `llama3.2-1b` terminó de descargarse |
| `llama` descarga el modelo otra vez | Ejecutaste el contenedor sin `-v "${PWD}/llama/models:/models"` (o desde otra carpeta): sin el volumen, los modelos se pierden con el contenedor |
| La primera respuesta tarda | Es normal: el modelo se carga en memoria la primera vez |
| El modelo responde lento o el equipo se congela | Corre en CPU, sin GPU. Cierra otras aplicaciones, detén `open-webui` de la sesión 1 y revisa la memoria asignada a Docker Desktop |
| Las respuestas son básicas o con errores | Es esperable en un modelo de 0,5B a 1B; el objetivo es entender la arquitectura |
| `llama` se reinicia o se cierra solo | Puede quedarse sin memoria con `--memory 2g`; revisa `docker logs llama` y `docker inspect llama --format "{{.State.OOMKilled}}"` |

## Antes de la clase 3

La sesión 3 personaliza las imágenes y las publica en un registry (Azure Container Registry u otro). Deja lista:

- Las imágenes `llama-curso:1.1` y `open-webui-curso:1.0`.
- Tu carpeta `llama/models` con los modelos (no la elimines).
- El archivo `llama-curso-1.1.tar`, por si necesitas volver a cargar la imagen.
- Azure CLI instalado (`az --version`), si el docente lo indica.
- El acceso al registry que se te asigne.
