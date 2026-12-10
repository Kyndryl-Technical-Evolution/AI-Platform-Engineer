# Lab 5 · Docker Compose: lo mismo, en un solo archivo

**Duración:** ~26 minutos · **Requisitos:** clases 1 a 4 y las imágenes de CPU ya descargadas. No necesitas GPU.

## Objetivo

1. Levantar `llama` y Open WebUI, lo mismo que con `docker run`, pero desde un `compose.yaml`.
2. Cambiar una configuración y ver cómo Compose recrea solo lo que cambió.
3. Bajar todo con un comando y comprobar que tus modelos siguen ahí.

> Los comandos funcionan igual en Bash, zsh y PowerShell.

## Plan de tiempo

| Parte | Tiempo |
|---|---|
| Paso 0 · Prepara el terreno | 3 min |
| Paso 1 · Del `docker run` al `compose.yaml` | 3 min |
| Paso 2 · Lee el `compose.yaml` | 3 min |
| Paso 3 · Levanta el stack | 6 min |
| Paso 4 · Open WebUI | 4 min |
| Paso 5 · Cambia algo y recrea | 4 min |
| Paso 6 · Ciclo de vida | 3 min |

## Arquitectura

```mermaid
flowchart LR
    N[Tu navegador] -->|localhost:3002| W[ow-aiple<br/>open-web-aiple:1.4]
    W -->|http://llama:8080/v1| L[llama<br/>llama-aiple:1.4-cpu]
    L --- M[("llama/models")]
    W --- D[("open-web/data")]
    subgraph R[Red kyndryl-network, creada por Compose]
        W
        L
    end
```

## Paso 0 · Prepara el terreno

Compruebas Compose y quitas los **contenedores y la red** que dejaron las sesiones anteriores (mismos nombres y puertos): la red la crea Compose en este lab. **Las imágenes se quedan**: no ejecutes `docker rmi`. Si algún nombre no existe, ignora el error.

```bash
docker compose version
docker rm -f llama llama-gpu llama-cpu ow-c3 ow-aiple
docker network rm kyndryl-network
```

Trabaja desde la carpeta de la clase:

```bash
cd 01-Containers/Clase-05-Docker-Compose
```

Copiar en `llama/models` los modelos de la sesión 4 es **opcional** y solo agiliza el proceso; si no los tienes, no te preocupes: `llama` los descarga solos (~1,3 GB) al primer arranque.

Las imágenes son las de la sesión 4. Si no las tienes, Compose las descarga al levantar el stack:

```bash
docker pull ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-cpu
docker pull ghcr.io/kyndryl-technical-evolution/open-web-aiple:1.4
```

## Paso 1 · Del `docker run` al `compose.yaml`

Cada opción de `docker run` tiene su clave en el archivo:

| `docker run` | `compose.yaml` |
|---|---|
| la imagen, al final | `image:` |
| `--name` | `container_name:` |
| `-p 8081:8080` | `ports:` |
| `-v ruta:/models` | `volumes:` |
| `--cpus 4` | `cpus:` |
| `--network` | `networks:` |
| `-e VAR=valor` | `environment:` |
| `HEALTHCHECK` | `healthcheck:` |
| el orden en que lanzas los comandos | `depends_on:` |

## Paso 2 · Lee el `compose.yaml`

Abre [compose.yaml](compose.yaml). Son las mismas dos imágenes de la sesión 4, con las mismas versiones:

```yaml
name: aiple

services:
  llama:
    image: ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-cpu
    container_name: llama
    cpus: 4
    ports:
      - "8081:8080"
    volumes:
      - ./llama/models:/models
    healthcheck:
      test: ["CMD", "curl", "-fs", "http://localhost:8080/health"]
      interval: 15s
      timeout: 5s
      retries: 10
      start_period: 600s
    networks:
      - kyndryl-network

  ow-aiple:
    image: ghcr.io/kyndryl-technical-evolution/open-web-aiple:1.4
    container_name: ow-aiple
    ports:
      - "3002:8080"
    volumes:
      - ./open-web/data:/app/backend/data
    depends_on:
      llama:
        condition: service_healthy
    networks:
      - kyndryl-network

networks:
  kyndryl-network:
    name: kyndryl-network
```

- **El nombre del servicio es su nombre en la red:** `ow-aiple` llega a `http://llama:8080/v1` sin configurar nada más, porque es el valor por defecto de la imagen.
- **`depends_on` con `service_healthy`:** `ow-aiple` espera a que `llama` esté `healthy`.
- **`start_period: 600s`:** la primera vez `llama` descarga los modelos antes de arrancar; ese tiempo no cuenta como fallo.
- **Versiones fijas** (`1.4-cpu` y `1.4`): nunca `latest`.

## Paso 3 · Levanta el stack

```bash
docker compose config
docker compose up -d
docker compose ps
docker compose logs -f llama
```

- `config` valida el archivo y muestra el resultado final.
- En la salida de `up -d` ves `llama Healthy` **antes** de `ow-aiple Started`.
- `ps` muestra los dos servicios; `ow-aiple` pasa a `(healthy)` en ~1 minuto.
- `Ctrl+C` sale de los logs sin detener nada.

> **Punto de control:** `docker compose ps` muestra `llama` y `ow-aiple` en `healthy`.

## Paso 4 · Open WebUI

Abre <http://localhost:3002>. El primer usuario que crees es el administrador. En el selector de modelos ves `llama3.2-1b` y `qwen2.5-0.5b`: haz una pregunta con cada uno.

> **Punto de control:** ves **AI Platform Lab** y los dos modelos responden.

## Paso 5 · Cambia algo y recrea

En `compose.yaml`, añade debajo de `ow-aiple` (por ejemplo después de `volumes:`):

```yaml
    environment:
      WEBUI_NAME: "Mi Laboratorio"
```

```bash
docker compose up -d
```

Compose recrea **solo `ow-aiple`**: en la salida ves `ow-aiple Recreated`, mientras `llama` aparece como `Running`, sin tocarlo. Recarga la página: el nombre cambió.

> **Punto de control:** en la salida de `docker compose up -d`, `llama` figura como `Running` y solo `ow-aiple` como `Recreated`.

## Paso 6 · Ciclo de vida

```bash
docker compose stop
docker compose start
docker compose down
docker ps -a
```

- `stop` y `start` detienen y arrancan sin borrar nada.
- `down` borra los contenedores **y la red** `kyndryl-network`.
- Tus modelos y tus datos de Open WebUI siguen en `llama/models` y `open-web/data`: vuelve a levantar con `docker compose up -d` y arranca en pocos segundos.

## Entregables

1. Tu `compose.yaml`, con el cambio del Paso 5.
2. La salida de `docker compose ps` con los dos servicios en `healthy`.
3. La salida de `docker compose up -d` del Paso 5, donde solo se recrea `ow-aiple`.
4. Captura de Open WebUI con el nombre nuevo y los dos modelos.

Revisa que las capturas no muestren tokens ni contraseñas.

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `docker: 'compose' is not a docker command` | No tienes el plugin de Compose (versión 2 o superior). Actualiza Docker Desktop o instala `docker-compose-plugin` |
| `port is already allocated` (8081 o 3002) | Un contenedor anterior sigue corriendo: Paso 0 o `docker ps` y `docker rm -f <nombre>` |
| `container name "/llama" is already in use` | Un contenedor anterior con ese nombre: `docker rm -f llama` |
| `yaml: ... mapping values` o `did not find expected key` | Sangría mal puesta: en YAML se usan **espacios**, nunca tabuladores. Pasa `docker compose config` |
| `dependency failed to start: container llama is unhealthy` | `llama` sigue descargando los modelos o falló: `docker compose logs llama` |
| `a network with name kyndryl-network exists but was not created by compose` | Es solo un aviso: la red la creaste a mano en la sesión 4. Funciona igual; bórrala (Paso 0) para que Compose la gestione |
| `pull access denied` o `unauthorized` | Paquete privado o nombre mal escrito (todo en minúsculas). Repasa la sesión 4 |
| Open WebUI no muestra modelos | `llama` aún no está `healthy`: `docker compose ps` y espera |
| Cambié el `compose.yaml` y no pasó nada | Ejecuta `docker compose up -d` de nuevo: Compose solo aplica los cambios al volver a levantar |
