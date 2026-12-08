# Clase 3 · Customización y registries

**AI Platform Engineering · Módulo 1: Contenedores para IA · Sesión 3 de 6 · Duración: 1 hora**

En la sesión 2 construiste tus imágenes. Hoy las llevas a un nivel de **artefacto profesional**: customizas `open-webui-curso` (marca, idioma, registro cerrado, trazabilidad y `HEALTHCHECK`), le asignas **versiones** y la **publicas en un registry** (Docker Hub, GitHub, Azure ACR o AWS ECR: tú eliges) con la versión `1.3-<tu-nombre>`.

## Qué lograrás

- Customizar una imagen con `ENV`, `ARG` y `LABEL` sin meter secretos.
- Aplicar buenas prácticas de build: `.dockerignore`, metadatos OCI, `HEALTHCHECK`.
- Entender la diferencia entre **tag** (móvil) y **digest** (inmutable).
- Hacer `login`, `tag`, `push` y `pull` contra un registry.
- Configurar las credenciales de Docker Hub, GHCR, ACR o ECR y publicar tu imagen.

## Antes de la clase

| Requisito | Cómo comprobarlo |
|---|---|
| Docker funcionando | `docker version` |
| Imagen base de Open WebUI | `docker images` lista `ghcr.io/open-webui/open-webui` |
| Puerto 3002 libre | `docker ps` |
| Cuenta y credenciales en **al menos uno**: Docker Hub, GitHub, Azure o AWS (con permiso para crear un *Container Registry* / repositorio ECR) | Sigue su guía y haz `docker login`: [Docker Hub](registries/README-DockerHub.md) · [GHCR](registries/README-GHCR.md) · [ACR](registries/README-ACR.md) · [ECR](registries/README-ECR.md) |
| Memoria y disco | ~2 GB libres para Docker y 5 GB de disco |

## Tu espacio de trabajo

Igual que en la sesión 2: **`01-Containers/Clase-03-Registry`**.

```text
01-Containers/Clase-03-Registry/
├── llama/
│   ├── Dockerfile
│   ├── entrypoint.sh
│   └── .dockerignore
└── open-webui/
    ├── Dockerfile
    └── .dockerignore
```

## Agenda

| Min | Bloque |
|---|---|
| 0-5 | Repaso: imágenes, tags y volúmenes |
| 5-15 | Customización y buenas prácticas de build |
| 15-25 | Registries: qué son, nombres, tag vs. digest, autenticación |
| 25-55 | Lab guiado: build, versión `1.3-<nombre>`, publicar en el registry que elijas |
| 55-60 | Entregables y próxima sesión |

El docente hace la demo de los **cuatro registries**; tú publicas en **uno**.

## Materiales

- Laboratorio paso a paso: [LAB-03-Customizacion-Registry.md](LAB-03-Customizacion-Registry.md)
- Configuración previa (cuenta, credenciales y tokens): [Docker Hub](registries/README-DockerHub.md) · [GHCR](registries/README-GHCR.md) · [ACR](registries/README-ACR.md) · [ECR](registries/README-ECR.md)
- Soluciones: [solucion/open-webui/Dockerfile](solucion/open-webui/Dockerfile)

## Conceptos clave

| Concepto | Idea principal |
|---|---|
| Registry | Servicio que almacena y distribuye imágenes |
| Repositorio | Una imagen con todos sus tags dentro de un registry |
| Tag | Etiqueta **móvil** que apunta a una imagen (`:1.3-<nombre>`, `:latest`) |
| Digest | Identificador **inmutable** del contenido (`sha256:...`) |
| `docker login` | Autenticarse contra un registry |
| `docker tag` | Dar otro nombre a una imagen (con el prefijo del registry) |
| `docker push` / `docker pull` | Subir / descargar. Las capas ya existentes no se suben otra vez |
| Etiquetas OCI | Metadatos estándar (versión, commit, fecha) dentro de la imagen |
| `HEALTHCHECK` | Prueba que Docker ejecuta para saber si la app responde |

## Comandos de la sesión

| Comando | Para qué |
|---|---|
| `docker build --build-arg VERSION=1.3-<nombre> -t nombre:1.3-<nombre> .` | Construir con metadatos |
| `docker inspect imagen --format "{{json .Config.Labels}}"` | Ver las etiquetas |
| `docker tag origen destino` | Poner nombre de registry y versión |
| `docker login servidor` | Autenticarse |
| `docker push` / `docker pull` | Publicar / descargar |
| `docker images --digests` | Ver digests |
| `docker logout servidor` | Cerrar sesión |

## Qué entregar

Del registry que elegiste (Docker Hub, GHCR, ACR o ECR), con la versión **`1.3-<tu-nombre>`**:

1. `open-webui/Dockerfile`.
2. Etiquetas de la imagen con `version`, `revision` y `created`.
3. `docker ps` mostrando `(healthy)`.
4. Captura de la página del registry con el tag `1.3-<tu-nombre>`.
5. Salida de `docker pull` y `docker images --digests` con el digest.

Revisa que las capturas **no muestren tokens ni contraseñas**.

## Próxima sesión

**Clase 4 · Imágenes con GPU:** drivers, NVIDIA Container Toolkit, imágenes base CUDA y `--gpus`.

## Seguridad: lo que adelantamos

- **Nunca** pongas credenciales en un Dockerfile, ni en `ENV` ni en `ARG`: quedan en el historial de la imagen.
- Las credenciales del registry solo se escriben en `docker login`, no con `-p` (quedan en el historial del shell).
- Usa permisos mínimos (solo `push`/`pull` del repositorio necesario) y **no uses el admin user fuera del laboratorio**.
- En la **sesión 6** profundizamos: secretos, escaneo de la imagen antes de publicarla y firma.
