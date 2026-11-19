# Lab 1 · Open WebUI en tu equipo (self-lab)

**Duración:** 40 minutos · **Nivel:** principiante · **Requisitos:** Docker funcionando

## Objetivo

Descargar y ejecutar una aplicación de IA real con los comandos de la sesión, y comprobar que tus datos sobreviven al contenedor gracias a un volumen.

Los comandos están en una sola línea para que funcionen igual en PowerShell, CMD, Bash y zsh.

## Paso 0 · Verifica el entorno

```bash
docker version
docker run hello-world
```

**Punto de control:** `docker version` muestra *Client* y *Server*, y `hello-world` imprime "Hello from Docker!".

## Paso 1 · Descarga la imagen

```bash
docker pull ghcr.io/open-webui/open-webui:main
docker images
```

La imagen es grande; si ya la descargaste antes de la clase, el comando termina enseguida.

**Punto de control:** `docker images` lista `ghcr.io/open-webui/open-webui` con el tag `main`.

## Paso 2 · Ejecuta el contenedor

```bash
docker run -d -p 3000:8080 -v open-webui:/app/backend/data --name open-webui --restart unless-stopped ghcr.io/open-webui/open-webui:main
```

| Parte | Significado |
|---|---|
| `-d` | Segundo plano |
| `-p 3000:8080` | El puerto 3000 de tu equipo apunta al 8080 del contenedor |
| `-v open-webui:/app/backend/data` | Volumen `open-webui` para usuarios, chats y ajustes |
| `--name open-webui` | Nombre del contenedor |
| `--restart unless-stopped` | Se reinicia con Docker, salvo que lo detengas |

**Punto de control:**

```bash
docker ps
```

Debe mostrar `open-webui` con estado `Up` y `0.0.0.0:3000->8080/tcp`.

## Paso 3 · Sigue el arranque

```bash
docker logs -f open-webui
```

Espera a ver `Uvicorn running on http://0.0.0.0:8080`. El primer arranque puede tardar uno o dos minutos. Presiona `Ctrl + C` para dejar de seguir el log (el contenedor sigue corriendo).

## Paso 4 · Abre la aplicación

1. Abre <http://localhost:3000>.
2. Pulsa **Get started** y crea la cuenta de administrador. **El primer usuario registrado es el administrador.**
3. Usa un correo y una contraseña de práctica; esta instancia solo existe en tu equipo.

> Open WebUI no incluye modelos de lenguaje. Hoy solo la instalamos; conectar modelos y APIs llegará en la sesión 5.

**Punto de control:** ves la pantalla principal de chat.

## Paso 5 · Explora el contenedor

```bash
docker logs --tail 20 open-webui
docker stats --no-stream open-webui
docker exec -it open-webui bash
```

Dentro del contenedor:

```bash
ls /app/backend/data
exit
```

Luego revisa volumen y configuración:

```bash
docker volume ls
docker volume inspect open-webui
docker inspect open-webui
```

**Preguntas para ti:**

1. ¿Qué archivos hay en `/app/backend/data`?
2. ¿Dónde guarda Docker el volumen en tu equipo (`Mountpoint`)?
3. ¿Qué puertos aparecen en `docker inspect`?

## Paso 6 · Ciclo de vida y persistencia

```bash
docker stop open-webui
docker ps
docker ps -a
docker start open-webui
```

Ahora elimina el contenedor y créalo de nuevo:

```bash
docker rm -f open-webui
docker run -d -p 3000:8080 -v open-webui:/app/backend/data --name open-webui --restart unless-stopped ghcr.io/open-webui/open-webui:main
```

Abre <http://localhost:3000> otra vez.

**Punto de control:** inicias sesión con el mismo usuario. El contenedor es nuevo, pero los datos vivían en el volumen.

## Retos opcionales

1. Levanta una segunda instancia en el puerto 3002, con otro nombre y otro volumen:

   ```bash
   docker run -d -p 3002:8080 -v open-webui-2:/app/backend/data --name open-webui-2 ghcr.io/open-webui/open-webui:main
   ```

   ¿Por qué necesita otro volumen y otro nombre? Cuando termines, elimínala: `docker rm -f open-webui-2` y `docker volume rm open-webui-2`.

2. Ejecuta un contenedor temporal e interactivo:

   ```bash
   docker run --rm -it alpine sh
   ```

   Sal con `exit` y comprueba con `docker ps -a` que no quedó rastro (`--rm`).

3. Copia un archivo del contenedor a tu equipo con `docker cp open-webui:/app/backend/data/<archivo> .`

## Parte 2 · Lab de KodeKloud (60 min)

1. Entra a <https://kodekloud.com/studio/labs/docker>.
2. Abre **Docker Basic Commands** (1 hora, interactivo).
3. Completa las tareas en orden y valida cada una.
4. Anota los comandos o flags que no conocías.

## Entrega

- Captura de Open WebUI en `http://localhost:3000`.
- Salida de `docker ps`.
- Evidencia del lab de KodeKloud completado.

## Limpieza

**No elimines** el contenedor `open-webui` ni el volumen `open-webui`: la clase 2 parte de aquí. Si necesitas liberar espacio:

```bash
docker container prune
docker system df
```

> `docker volume rm open-webui` borra definitivamente tus usuarios y chats.
