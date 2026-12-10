# Clase 5 · Docker Compose

**AI Platform Engineering · Módulo 1: Contenedores para IA · Sesión 5 de 7 · ~40 minutos (sigue a la sesión 4 en la misma hora)**

Hoy levantas **lo mismo que en la sesión 4, con las mismas imágenes y versiones**, pero desde un solo archivo: `llama` (imagen de CPU) y Open WebUI con `docker compose`. Sin GPU y sin comandos `docker run` largos.

## Qué lograrás

- Pasar un `docker run` a un `compose.yaml` y explicar cada clave.
- Levantar y bajar un stack completo con `docker compose up -d` y `docker compose down`.
- Hacer que un servicio espere a otro con `healthcheck` y `depends_on`.
- Cambiar una configuración y ver que Compose recrea solo lo que cambió.

## Antes de la clase

| Requisito | Cómo comprobarlo |
|---|---|
| Docker con Compose v2 o superior | `docker compose version` |
| Imágenes de la sesión 4 (CPU) | `docker pull ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-cpu` y `docker pull ghcr.io/kyndryl-technical-evolution/open-web-aiple:1.4` |
| Modelos de la sesión 4 | Opcional: cópialos en `llama/models` para ahorrar la descarga. Si no los tienes, se descargan solos (~1,3 GB) |
| Puertos libres | 8081 y 3002 |
| Disco libre | 5 GB |

Tu espacio de trabajo es `01-Containers/Clase-05-Docker-Compose`: los comandos se ejecutan desde ahí.

## Agenda

| Min | Bloque |
|---|---|
| 0-6 | Por qué Compose: de varios `docker run` a un archivo |
| 6-12 | Anatomía del `compose.yaml` y equivalencias con `docker run` |
| 12-38 | Lab: levantar, cambiar y bajar el stack |
| 38-40 | Entregables y paso a la sesión 6 (MCP) |

## Materiales

- Laboratorio: [LAB-05-Docker-Compose.md](LAB-05-Docker-Compose.md)
- Archivo base: [compose.yaml](compose.yaml)

## Conceptos clave

| Concepto | Idea principal |
|---|---|
| `compose.yaml` | Describe servicios, redes y volúmenes en un solo archivo |
| Servicio | Un contenedor del stack; su nombre es también su nombre en la red |
| `docker compose up -d` | Crea lo que falta y recrea solo lo que cambió |
| `healthcheck` + `depends_on` | Un servicio espera a que otro esté `healthy` |
| `docker compose down` | Borra contenedores y red; tus datos en carpetas montadas se conservan |
| Versiones fijas | `1.4-cpu` y `1.4`: nunca `latest` |

## Qué entregar

1. Tu `compose.yaml` con el cambio del Paso 5.
2. `docker compose ps` con los dos servicios en `healthy`.
3. La salida de `docker compose up -d` donde solo se recrea `ow-aiple`.
4. Captura de Open WebUI con el nombre nuevo y los dos modelos.

Las capturas no deben mostrar tokens ni contraseñas.

## Próxima sesión

**Clase 6 · MCP:** conecta un modelo a una herramienta externa real (un servidor Jira) usando el Model Context Protocol, sobre el mismo stack de Compose de hoy.

## Seguridad

- Un `compose.yaml` se versiona en git: **no pongas claves ni tokens dentro**.
- Fija siempre las versiones de las imágenes.
- Las sesiones 6 (MCP) y 7 (seguridad) siguen a continuación.
