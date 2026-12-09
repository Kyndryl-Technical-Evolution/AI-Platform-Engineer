# Clase 4 · Imágenes con GPU

**AI Platform Engineering · Módulo 1: Contenedores para IA · Sesión 4 de 7 · ~20 minutos (comparte la hora con la sesión 5)**

Hoy no construyes nada: **descargas** las imágenes ya preparadas (`llama-aiple` en versión GPU y CPU, y `open-web-aiple`), las ejecutas y **mides cuánto más rápida es la GPU**. La sesión 5 (Docker Compose) usa las mismas imágenes.

## Qué lograrás

- Explicar qué vive en el equipo (driver), qué inyecta Docker (NVIDIA Container Toolkit) y qué va en la imagen (CUDA).
- Verificar la GPU con `docker run --gpus all ... nvidia-smi`.
- Comparar tokens por segundo en CPU y en GPU con el mismo modelo.

## Antes de la clase (obligatorio)

| Requisito | Cómo comprobarlo |
|---|---|
| Docker funcionando | `docker version` |
| GPU NVIDIA con driver (recomendado) | `nvidia-smi` |
| NVIDIA Container Toolkit (Windows: Docker Desktop con WSL2) | `docker run --rm --gpus all ubuntu:24.04 nvidia-smi -L` |
| Imágenes descargadas | `docker pull ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-gpu`, `docker pull ghcr.io/kyndryl-technical-evolution/open-web-aiple:1.4` y `docker pull ubuntu:24.04`. **Sin GPU:** `llama-aiple:1.4-cpu` en lugar de la de GPU |
| Modelos de la sesión 3 | Opcional: cópialos en `tools/llama/models` para ahorrar la descarga. Si no los tienes, no te preocupes: se descargan solos (~1,3 GB) |
| Disco libre y puertos | 15 GB; 8081, 8082 y 3002 libres |

Si el `pull` responde `denied`, pide acceso al docente y haz `docker login ghcr.io` con un token `read:packages`. Sin GPU NVIDIA, sigues la clase con la imagen de CPU. Una GPU con driver anterior a la serie 580 necesita la variante `cuda12`: avisa al docente.

Tu espacio de trabajo es `01-Containers/Clase-04-Imagenes-GPU/tools`: los comandos se ejecutan desde ahí y usan `tools/llama/models`. Si tienes los modelos de la sesión 3, cópialos ahí solo para agilizar el proceso; si no los tienes, no te preocupes: se descargan solos al primer arranque.

## Agenda

| Min | Bloque |
|---|---|
| 0-4 | La GPU en un contenedor: driver, toolkit, imagen CUDA y `--gpus` |
| 4-8 | Qué cambia entre la imagen de GPU y la de CPU |
| 8-18 | Lab: verificar, ejecutar y medir |
| 18-20 | Entregables y paso a la sesión 5 |

## Materiales

- Laboratorio: [LAB-04-Imagenes-GPU.md](LAB-04-Imagenes-GPU.md)
- Panel para comparar GPU y CPU: [tools/index.html](tools/index.html)
- Opcional, crear tus propias imágenes: [README-Crear-Imagenes.md](README-Crear-Imagenes.md)

## Conceptos clave

| Concepto | Idea principal |
|---|---|
| Driver NVIDIA | Vive en tu equipo, no en la imagen |
| NVIDIA Container Toolkit | Le inyecta la GPU al contenedor al arrancar |
| `--gpus all` | Da acceso a las GPU al contenedor (`--gpus device=0` para una) |
| Imagen CUDA | Trae las librerías CUDA, no el driver |
| `LLAMA_ARG_N_GPU_LAYERS` | Capas del modelo en la GPU: `all` o `0` |
| Tokens por segundo | La medida para comparar CPU y GPU |
| `kyndryl-network` | La red donde se hablan `llama-*` y Open WebUI por nombre |

## Qué entregar

1. `nvidia-smi` de tu equipo y `docker run --rm --gpus all ubuntu:24.04 nvidia-smi -L`.
2. `docker exec llama-gpu nvidia-smi` con `/app/llama-server` y su VRAM.
3. Tokens por segundo en CPU y en GPU, y cuántas veces más rápida es la GPU.

Sin GPU, entrega la medición en CPU. Las capturas no deben mostrar tokens ni contraseñas.

## Próxima sesión

**Clase 5 · Docker Compose**, a continuación. Antes de empezar, elimina los contenedores y la red (`docker rm -f llama-gpu llama-cpu ow-aiple` y `docker network rm kyndryl-network`): la red la crea Compose. **Se quedan las imágenes** y `tools/llama/models`.

## Seguridad

- El driver no se mete en la imagen.
- Una imagen con CUDA pesa varios GB: revisa el tamaño antes de publicarla.
- En equipos compartidos limita con `--gpus device=0`.
- La sesión 7 profundiza: escaneo, usuarios no root y secretos.
