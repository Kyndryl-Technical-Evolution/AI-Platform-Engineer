# Lab 4 · Imágenes con GPU: ejecútalas y mídelas

**Duración:** ~14 minutos · **Requisitos:** clases 1 a 3 y las imágenes ya descargadas. La GPU NVIDIA con driver es lo ideal, pero no es obligatoria (ver [Si no tienes GPU](#si-no-tienes-gpu-nvidia)).

## Objetivo

1. Verificar que Docker ve tu GPU.
2. Ejecutar `llama` en GPU y en CPU, más Open WebUI conectado a los dos.
3. Medir cuántas veces más rápida es la GPU.

> Los comandos funcionan igual en Bash, zsh y PowerShell. En PowerShell escribe `curl.exe` donde veas `curl`.

## Plan de tiempo

| Parte | Tiempo |
|---|---|
| Paso 0 · Comprobar | 1 min |
| Paso 1 · Verificar la GPU | 2 min |
| Paso 2 · Ejecutar | 4 min |
| Paso 3 · Medir | 5 min |
| Paso 4 · Open WebUI | 2 min |

## Arquitectura

```mermaid
flowchart LR
    subgraph H[Tu equipo]
        D[Driver NVIDIA] --- G[(GPU)]
        T[NVIDIA Container Toolkit]
    end
    subgraph N[Red kyndryl-network]
        LG[llama-gpu :8081]
        LC[llama-cpu :8082]
        M[("llama/models (volumen)")]
        W[ow-aiple :3002]
    end
    D --> T
    T -->|--gpus all| LG
    LG --> G
    M --- LG
    M --- LC
    W -->|gpu.*| LG
    W -->|cpu.*| LC
```

## Paso 0 · Comprueba que todo está listo

Tomamos las imágenes que ya están preparadas. Si aún no las tienes:

```bash
docker pull ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-gpu
docker pull ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-cpu
docker pull ghcr.io/kyndryl-technical-evolution/open-web-aiple:1.4
docker pull ubuntu:24.04
```

```bash
cd 01-Containers/Clase-04-Imagenes-GPU/tools
docker images ghcr.io/kyndryl-technical-evolution/llama-aiple
```

Debes ver `1.4-gpu` (~6 GB) y `1.4-cpu` (~1 GB). Trabaja siempre desde `tools/`: ahí están `llama/models` y `open-web/data`, que los contenedores montan como volúmenes. Copiar en `tools/llama/models` los modelos de la sesión 3 es **opcional** y solo agiliza el proceso; si no los tienes, no te preocupes: `llama` los descarga solos (~1,3 GB) al primer arranque.

Detén lo que quede de la sesión 3: `docker rm -f llama ow-c3`.

> `denied` o `unauthorized` al hacer `pull`: pide acceso al docente y haz `docker login ghcr.io` con un token `read:packages`.

## Paso 1 · Verifica la GPU en Docker

```bash
nvidia-smi
docker run --rm --gpus all ubuntu:24.04 nvidia-smi -L
docker run --rm ubuntu:24.04 nvidia-smi -L
```

El segundo comando lista tu GPU; el tercero falla (`nvidia-smi: executable file not found`): el contenedor solo ve la GPU si se la pides.

> **Punto de control:** con `--gpus all` ves tu GPU; sin él, no.

## Paso 2 · Ejecuta

```bash
docker network create kyndryl-network
```

```bash
docker run -d --name llama-gpu --network kyndryl-network --gpus all -p 8081:8080 -v "${PWD}/llama/models:/models" ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-gpu
docker logs -f llama-gpu
```

```bash
docker run -d --name llama-cpu --network kyndryl-network --cpus 4 -p 8082:8080 -v "${PWD}/llama/models:/models" ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-cpu
```

```bash
docker run -d --name ow-aiple --network kyndryl-network -p 3002:8080 -v "${PWD}/open-web/data:/app/backend/data" -e 'OPENAI_API_BASE_URLS=http://llama-gpu:8080/v1;http://llama-cpu:8080/v1' -e 'OPENAI_API_KEYS=;' -e 'OPENAI_API_CONFIGS={"0":{"prefix_id":"gpu"},"1":{"prefix_id":"cpu"}}' ghcr.io/kyndryl-technical-evolution/open-web-aiple:1.4
```

| Contenedor | Imagen | Puerto |
|---|---|---|
| `llama-gpu` | `llama-aiple:1.4-gpu` | 8081 |
| `llama-cpu` | `llama-aiple:1.4-cpu` | 8082 |
| `ow-aiple` | `open-web-aiple:1.4` | 3002 |

Si es la primera vez, espera a que `docker logs -f llama-gpu` muestre los dos modelos listos. Confirma con `docker ps`. `ow-aiple` pasa a `(healthy)` en 1 a 2 minutos.

La imagen de GPU no cambia nada más que dos líneas frente a la de CPU:

| Línea | `1.4-gpu` | `1.4-cpu` |
|---|---|---|
| `FROM` | `llama.cpp:server-cuda13-b12921` | `llama.cpp:server-b12921` |
| `LLAMA_ARG_N_GPU_LAYERS` | `all` | `0` |

## Paso 3 · Mide GPU frente a CPU

Abre [tools/index.html](tools/index.html) en el navegador y pulsa **Ejecutar benchmark**. Compara los dos contenedores con el mismo modelo y el mismo prompt. Anota los **tokens por segundo de generación** de cada uno y cuántas veces más rápida es la GPU.

Confirma que el proceso usa la GPU y cuánta VRAM ocupa:

```bash
docker exec llama-gpu nvidia-smi
```

Ves `/app/llama-server` con más de 1 GB de VRAM.

| Contenedor | Referencia (RTX 5070 Ti, Llama 3.2 1B) |
|---|---|
| `llama-gpu` | ~650 tokens/s, ~1,3 GB de VRAM |
| `llama-cpu` | ~30 tokens/s |

> **Punto de control:** cientos de tokens por segundo en GPU; decenas en CPU (unas 20 veces menos). En `docker logs` es normal ver `no usable GPU found` en la de CPU: es informativo.

<details>
<summary>Sin el panel: medir con <code>curl</code></summary>

Crea `peticion.json`:

```json
{"model":"llama3.2-1b","messages":[{"role":"user","content":"Escribe un parrafo de 150 palabras sobre contenedores."}],"max_tokens":200}
```

Envíala dos veces a cada puerto (la primera carga el modelo; mide la segunda) y busca `"predicted_per_second"`:

```bash
curl -s localhost:8081/v1/chat/completions -H "Content-Type: application/json" -d @peticion.json
curl -s localhost:8082/v1/chat/completions -H "Content-Type: application/json" -d @peticion.json
```

</details>

## Paso 4 · Open WebUI con los dos

Abre <http://localhost:3002>. El primer usuario que crees es el administrador. En el selector de modelos verás `gpu.llama3.2-1b`, `gpu.qwen2.5-0.5b`, `cpu.llama3.2-1b` y `cpu.qwen2.5-0.5b`: haz la misma pregunta con `gpu.` y con `cpu.` y compara cómo se escribe la respuesta.

## Si no tienes GPU NVIDIA

Ejecuta solo `llama-cpu` y `ow-aiple` (sin `--gpus` y con `OPENAI_API_BASE_URLS=http://llama-cpu:8080/v1`, `OPENAI_API_KEYS=` y sin `prefix_id`), mide en CPU y entrega esa medición. La comparación con la GPU la ves en la pantalla del docente. La sesión 5 usa el mismo montaje.

## Limpieza

**Al terminar, elimina los contenedores y la red:** en la sesión 5 la red la crea Compose. **Las imágenes y tus modelos se quedan**: no ejecutes `docker rmi`.

```bash
docker rm -f llama-gpu llama-cpu ow-aiple
docker network rm kyndryl-network
```

## Entregables

1. `nvidia-smi` de tu equipo y `docker run --rm --gpus all ubuntu:24.04 nvidia-smi -L`.
2. `docker exec llama-gpu nvidia-smi` con `/app/llama-server` y su VRAM.
3. Los tokens por segundo en GPU y en CPU con el mismo modelo, y cuántas veces más rápida es la GPU.

Sin GPU, entrega la medición en CPU. Revisa que las capturas no muestren tokens ni contraseñas.

## ¿Quieres crear tus propias imágenes?

Es opcional: [README-Crear-Imagenes.md](README-Crear-Imagenes.md).

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `could not select device driver` o no encuentra `nvidia-smi` | Falta el NVIDIA Container Toolkit, o no reiniciaste Docker. En Windows: Docker Desktop con WSL2 y el driver instalado en Windows |
| `nvidia-smi` funciona en tu equipo pero no en el contenedor | Olvidaste `--gpus all` |
| El contenedor no arranca y el error habla de versión de CUDA | Tu driver es anterior a la serie 580: pide al docente la variante `cuda12` |
| `denied` o `unauthorized` al hacer `pull` | Paquete privado o nombre mal escrito (todo en minúsculas) |
| `docker run` empieza a descargar la imagen | No hiciste el `pull` del Paso 0 |
| Tokens por segundo iguales en los dos | `llama-gpu` se ejecutó sin `--gpus all` |
| `port is already allocated` (8081, 8082 o 3002) | Un contenedor anterior sigue corriendo: `docker ps` y `docker rm -f <nombre>` |
| `network kyndryl-network already exists` | Ya la creaste: ignóralo |
| Open WebUI no lista modelos | Los contenedores `llama-*` aún cargan o no están en `kyndryl-network`: `docker logs llama-gpu` |
| `curl` en PowerShell pide parámetros | Usa `curl.exe` |
