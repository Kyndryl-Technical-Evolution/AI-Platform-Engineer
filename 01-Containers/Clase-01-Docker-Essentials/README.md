# Clase 1 · Docker Essentials

**AI Platform Engineering · Módulo 1: Contenedores para IA · Sesión 1 de 7**

Esta sesión refresca los fundamentos de Docker y termina con una aplicación de IA real corriendo en tu equipo: **Open WebUI**. Esa misma imagen evolucionará durante todo el módulo.

## Qué lograrás

Al terminar la clase podrás:

- Explicar qué es un contenedor y en qué se diferencia de una máquina virtual.
- Identificar los componentes de Docker: cliente, daemon, imágenes, contenedores y registry.
- Instalar Docker y comprobar que funciona.
- Gestionar contenedores con los comandos esenciales.
- Publicar puertos y persistir datos con volúmenes.
- Levantar Open WebUI en tu equipo.

## Antes de la clase

| Requisito | Cómo comprobarlo |
|---|---|
| Docker Desktop (Windows/macOS) o Docker Engine (Linux) | `docker version` muestra cliente y servidor |
| Virtualización habilitada (Windows: WSL 2) | Docker Desktop indica "Engine running" |
| 8 GB de RAM recomendados y 10 GB de disco libre | Open WebUI es una imagen grande |
| Acceso a Internet (y proxy configurado si aplica) | `docker pull hello-world` termina sin error |
| Cuenta en [KodeKloud](https://kodekloud.com) | Puedes iniciar sesión |

**Recomendado:** descarga la imagen antes de la clase (pesa alrededor de 1,6 GB comprimida):

```bash
docker pull ghcr.io/open-webui/open-webui:main
```

## Agenda

| Bloque | Duración aprox. |
|---|---|
| Contenedores e IA, arquitectura y conceptos | 25 min |
| Instalación y comandos esenciales | 30 min |
| Descanso | 10 min |
| Self-lab: Open WebUI | 40 min |
| Lab KodeKloud: Docker Basic Commands | 60 min |
| Cierre y entregables | 10 min |

## Materiales

- Presentación: [Clase-01-Docker-Essentials.pptx](Clase-01-Docker-Essentials.pptx)
- Laboratorio paso a paso: [LAB-01-Open-WebUI.md](LAB-01-Open-WebUI.md)
- Lab de KodeKloud: <https://kodekloud.com/studio/labs/docker> (abre **Docker Basic Commands**)

## Comandos de referencia

| Comando | Para qué sirve |
|---|---|
| `docker pull <imagen>` | Descargar una imagen |
| `docker images` | Listar imágenes locales |
| `docker run -d -p 3000:8080 --name web <imagen>` | Crear e iniciar un contenedor en segundo plano publicando un puerto |
| `docker ps` / `docker ps -a` | Contenedores en ejecución / todos |
| `docker logs -f <contenedor>` | Ver y seguir los logs |
| `docker exec -it <contenedor> bash` | Abrir una shell dentro del contenedor |
| `docker stop` / `docker start` / `docker restart` | Detener / iniciar / reiniciar |
| `docker rm -f <contenedor>` | Eliminar un contenedor (aunque esté corriendo) |
| `docker rmi <imagen>` | Eliminar una imagen |
| `docker volume ls` / `docker volume inspect <vol>` | Ver volúmenes |
| `docker inspect <objeto>` | Detalle completo en JSON |
| `docker stats` | Uso de CPU y memoria |
| `docker system df` | Espacio usado por Docker |

Dos reglas que se repiten todo el módulo:

- `-p HOST:CONTENEDOR`: el puerto de la izquierda es el de tu equipo; el de la derecha, el del contenedor.
- Los datos que importan van en un **volumen** (`-v nombre:/ruta`); lo que está dentro del contenedor se pierde con `docker rm`.

## Entregables

Entrega, en el formato que indique el docente:

1. Captura de Open WebUI abierto en `http://localhost:3000`.
2. Salida de `docker ps` con el contenedor `open-webui` en ejecución.
3. Evidencia de haber completado el lab de KodeKloud *Docker Basic Commands*.

## Problemas frecuentes

| Síntoma | Qué hacer |
|---|---|
| `Cannot connect to the Docker daemon` | Abre Docker Desktop y espera a que indique que está en ejecución |
| `port is already allocated` | El puerto está ocupado: cambia el de la izquierda (`-p 3001:8080`) |
| `container name "/open-webui" is already in use` | `docker rm -f open-webui` y vuelve a ejecutar |
| La página no carga | `docker logs -f open-webui` y espera a ver `Uvicorn running` |
| La descarga es muy lenta o falla | Revisa tu conexión o el proxy en Docker Desktop; descárgala antes de la clase |

## Antes de la clase 2

La próxima sesión (**Creación de imágenes**) parte de lo que dejes listo hoy:

- Open WebUI funcionando con su volumen `open-webui`.
- `docker images` muestra `ghcr.io/open-webui/open-webui`.
- VS Code con la extensión de Docker (recomendado).
- Acceso a KodeKloud: la clase 2 usa el lab *Docker Images* (2 horas).
