# Lab 6 · MCP: dale herramientas al modelo

**Duración:** ~40 minutos · **Requisitos:** clases 1 a 5 y una cuenta propia en OpenAI o en Microsoft Foundry para crear un token.

## Objetivo

1. Entender qué es un servidor MCP y por qué el modelo importa tanto como la conexión.
2. Levantar un servidor MCP de Jira (solo lectura) junto a Open WebUI y conectarlo.
3. Usar un modelo con *function calling* fiable (token propio de OpenAI o Microsoft Foundry) para consultar tickets reales, y comprobar que **no se inventan los datos**.
4. **Entregable:** apuntar el servidor a otro Jira público (Moodle, Apache u otro que encuentres) y traer tickets reales de ahí.

## Qué es un servidor MCP, en una frase

Un servidor MCP expone **herramientas** (funciones) que un modelo puede decidir llamar durante una conversación: buscar tickets, leer un calendario, consultar una documentación. Open WebUI se conecta al servidor; el modelo decide, mensaje a mensaje, si necesita llamar alguna herramienta para responder mejor.

**MCP no reemplaza al modelo:** el modelo sigue siendo quien decide qué llamar y cómo interpretar la respuesta. Un modelo pequeño (como los `llama3.2-1b` o `qwen2.5-0.5b` de las sesiones anteriores) puede ignorar la herramienta o responder con datos inventados. Por eso, para esta sesión, sumamos un modelo con *function calling* fiable.

## Ejemplos de servidores MCP ya existentes

No tienes que construir tu propio servidor MCP para empezar: muchas plataformas ya publican el suyo. Microsoft Foundry, por ejemplo, incluye un catálogo con GitHub, Microsoft Learn, correo, calendario y más, listos para conectar:

![Catálogo de conectores MCP en Microsoft Foundry](tools/mcp/ejemplos-mcp-foundry.png)

Hoy usamos uno de la comunidad: [`mcp-jira-cloud-reader`](https://github.com/erikrs92/mcp-jira-cloud-reader), un servidor MCP de **solo lectura** para Jira, escrito en Go y empaquetado en una imagen de ~23 MB. No es un producto oficial de Atlassian.

## Plan de tiempo

| Parte | Tiempo |
|---|---|
| Paso 0 · Prepara el terreno | 5 min |
| Paso 1 · Crea un token (OpenAI o Microsoft Foundry) | 8 min |
| Paso 2 · Añádelo a Open WebUI | 4 min |
| Paso 3 · Conecta el MCP de Jira | 4 min |
| Paso 4 · Habla con la herramienta | 8 min |
| Paso 5 · Entregable: invoca otro servidor Jira | 8 min |
| Paso 6 · Limpieza | 3 min |

## Arquitectura

```mermaid
flowchart LR
    N[Tu navegador] --> W[ow-aiple]
    W -->|modelo local| L[llama :8081]
    W -->|modelo con token| M[("OpenAI / Microsoft Foundry")]
    W -->|MCP, Streamable HTTP| J[jira-mcp]
    J -->|REST, solo lectura, público| JA[("redhat.atlassian.net")]
```

## Paso 0 · Prepara el terreno

Trabaja desde la carpeta de la clase, donde está el `compose.yaml` (reutiliza `llama/models` de la sesión 5 si lo tienes; si no, los modelos se descargan solos):

```bash
cd 01-Containers/Clase-06-MCP
docker compose up -d
docker compose ps
```

Levanta tres servicios:

| Servicio | Qué es | Puerto |
|---|---|---|
| `llama` | Modelo local en CPU (`llama3.2-1b`, `qwen2.5-0.5b`) | 8081 |
| `ow-aiple` | Open WebUI | 3002 |
| `jira-mcp` | Servidor MCP de Jira, de solo lectura | 9002 (pruebas; sin autenticación propia) |

Notas:

- La **primera vez**, Compose **compila** `jira-mcp` desde GitHub (necesita internet y toma un minuto). No hay nada que instalar.
- `ow-aiple` espera a que `llama` esté sano; con modelos por descargar puede tardar varios minutos. Si `ow-aiple` aparece como `Exited` en el primer arranque, Compose lo reintenta solo; si no, repite `docker compose up -d`.
- `jira-mcp` consulta el Jira Cloud **público** de Red Hat (`https://redhat.atlassian.net`). No usa ninguna cuenta ni credencial: ese Jira permite leer sus proyectos públicos sin login.
- Ofrece tres herramientas: `jira_search` (búsqueda con JQL), `jira_get_issue` (detalle de un ticket) y `jira_list_projects`. No puede crear, editar ni borrar nada.
- **Dónde se guardan los datos:** en las carpetas `./llama/models` (modelos) y `./open-web/data` (usuarios y conexiones de Open WebUI), junto al `compose.yaml`. Docker las crea si no existen y `docker compose down` no las borra.

## Paso 1 · Crea un token con function calling fiable

Elige **una** opción (la cuenta y el costo son tuyos; ninguna clave va en este repositorio):

**Opción A · OpenAI**
1. Crea una cuenta en <https://platform.openai.com> si no tienes una.
2. En **API keys**, crea una nueva clave secreta. Cópiala: no se vuelve a mostrar.
3. Modelo sugerido: `gpt-4.1-mini` (barato y con buen soporte de herramientas).

**Opción B · Microsoft Foundry**
1. Crea un recurso de Foundry y despliega un modelo que soporte *function calling* (por ejemplo `gpt-4.1-mini`).
2. Copia el **endpoint** (`https://<tu-recurso>.openai.azure.com/openai/v1/`) y la **clave** del recurso.

## Paso 2 · Añade el modelo a Open WebUI

Entra a <http://localhost:3002>, crea tu usuario administrador y ve a **Ajustes (administrador) → Conexiones**. Añade una conexión **OpenAI API**:

| Campo | OpenAI | Microsoft Foundry |
|---|---|---|
| URL base | `https://api.openai.com/v1` | `https://<tu-recurso>.openai.azure.com/openai/v1/` |
| Clave | tu API key | la clave del recurso |

Guarda. El modelo nuevo aparece junto a `llama3.2-1b` y `qwen2.5-0.5b` en el selector del chat.

> **Nunca pegues la clave en un archivo del repositorio.** Se guarda dentro de Open WebUI (en su base de datos, en la carpeta `open-web/data`), no en `compose.yaml`.

## Paso 3 · Conecta el MCP de Jira

El `compose.yaml` ya trae el conector preconfigurado (variable `TOOL_SERVER_CONNECTIONS`). Compruébalo en **Ajustes (administrador) → Integraciones → Herramientas → Conectores**: debe aparecer **Jira (Red Hat)**.

Si no aparece (por ejemplo, porque `open-web/data` ya tenía datos de otra sesión), agrégalo tú con **“+” → MCP**:

| Campo | Valor |
|---|---|
| Tipo | `MCP (Streamable HTTP)` |
| Nombre | `Jira (Red Hat)` |
| URL | `http://jira-mcp:8080/mcp` |
| Autorización | `Ninguno` |

Usa `jira-mcp:8080`, no `localhost:9002`: `jira-mcp` es el nombre del servicio en `compose.yaml` y Open WebUI lo resuelve por nombre, igual que ya hace con `llama`; `localhost` dentro de Open WebUI es el propio Open WebUI. Deja la autorización en **Ninguno**: este servidor no pide ninguna credencial.

Pulsa **Verificar conexión** (debe decir «Conexión realizada») y **Guardar**.

> **Punto de control:** en el chat, el icono **+ → Herramientas** lista **Jira (Red Hat)**.

## Paso 4 · Habla con la herramienta

1. Abre un chat nuevo y elige el modelo con token (el de OpenAI o Foundry).
2. En **+ → Herramientas**, activa **Jira (Red Hat)**. *La activación es por chat: hazla en cada chat nuevo.*
3. Primero, pide algo **vago**:

   ```text
   Muéstrame los 5 últimos tickets del tablero Jira de Red Hat, resueltos. Quiero id, nombre y link.
   ```

4. Después, pide lo mismo **con precisión**:

   ```text
   Usa la herramienta de Jira (jira_search) para el proyecto RESTEASY.
   Dame los 5 tickets resueltos más recientemente
   (resolution is not EMPTY, ordenados por resolutiondate descendente).
   Para cada uno muestra: ID, título y link.
   Usa solo lo que devuelva la herramienta: no inventes ni completes datos.
   Si la herramienta falla o no devuelve resultados, dilo.
   ```

5. **Comprueba que no inventó nada:**
   - En la respuesta debe aparecer la **llamada a la herramienta** (`jira_search`). Ábrela y mira qué consulta (JQL) ejecutó y qué devolvió. Si no aparece, el modelo respondió de memoria.
   - Los links deben tener la forma `https://redhat.atlassian.net/browse/RESTEASY-XXXX`. Abre uno o dos: deben llevar al ticket.
   - «El tablero de Red Hat» es ambiguo: Red Hat tiene muchos proyectos y Jira Cloud exige indicar uno. Si no lo nombras, el modelo elige por su cuenta.
6. Repite el pedido preciso con `llama3.2-1b` (modelo local, sin token) y compara. Puede ignorar la herramienta o responder con IDs y links que no existen. Esa es la lección de la sesión: **MCP conecta el modelo con el mundo, pero el modelo tiene que ser capaz de usarlo**.

> **Punto de control:** con el modelo del token, la respuesta muestra la llamada a `jira_search` y tickets de verdad (`RESTEASY-XXXX`) cuyos links abren el ticket.

### Calentamiento · Otros proyectos de Red Hat

El Jira de Red Hat tiene cientos de proyectos públicos. Antes del entregable, pide tickets resueltos de **al menos dos** de estos (pedido preciso del paso 4, cambiando solo el proyecto) y compara las respuestas:

| Proyecto | Nombre en Jira |
|---|---|
| `RESTEASY` | RESTEasy (el de los ejemplos del lab) |
| `AAPRFE` | Ansible Automation Platform RFEs |
| `ENTMQIC` | AMQ Interconnect |
| `CRW` | Red Hat OpenShift Dev Spaces (antes CodeReady Workspaces) |
| `WFNC` | WildFly Naming Client |

Pregúntale también al modelo **qué proyectos existen** («usa `jira_list_projects`»), elige uno que no esté en la tabla y repite el pedido. ¿Alguno devuelve menos de 5 tickets? ¿Cambia la calidad de la respuesta según el proyecto?

> **Ojo con `TEIIDSB`** (Teiid Spring Boot): aparece en la lista de proyectos, pero sin iniciar sesión **no devuelve ningún ticket**. Que un proyecto sea visible no significa que sus tickets lo sean. Pídeselo al modelo y fíjate si lo dice o se inventa algo.

## Paso 5 · Entregable: invoca otro servidor Jira

Hasta ahora el servidor consultó el Jira de Red Hat. **El entregable de la sesión es apuntarlo a otro servidor Jira** (Moodle, Apache u otro que encuentres tú) y mostrar que el modelo trae tickets reales de ahí.

### 5.1 Elige un Jira público

Estos responden sin iniciar sesión (los comprobé con `curl`; con el servidor MCP probé Moodle, Hibernate y Apache):

| Jira | URL | Tipo | Proyectos de ejemplo |
|---|---|---|---|
| Moodle | `https://moodle.atlassian.net` | Cloud | `MDL`, `CONTRIB`, `WPOS`, `MDLSITE` |
| Apache | `https://issues.apache.org/jira` | Server/DC | `KAFKA`, `ACCUMULO` |
| Hibernate | `https://hibernate.atlassian.net` | Cloud | `HHH` |
| Liferay | `https://liferay.atlassian.net` | Cloud | `LPD`, `LPS` |
| Sakai | `https://sakaiproject.atlassian.net` | Cloud | `ADMX`, `BBB`, `BW` |
| Percona | `https://perconadev.atlassian.net` | Cloud | `PKG`, `PCSM`, `PBS` |
| Jenkins | `https://issues.jenkins.io` | Server/DC | `JENKINS` |

**O encuentra uno por tu cuenta.** Busca el Jira de algún proyecto de código abierto que uses («<proyecto> jira», `issues.<proyecto>.org`, sitios `*.atlassian.net`) y comprueba que es público:

```bash
curl -sL https://<sitio>/rest/api/2/serverInfo | head -c 300    # debe devolver JSON con "deploymentType"
curl -sL https://<sitio>/rest/api/2/project | head -c 300       # debe listar proyectos sin pedir login
```

(En Windows PowerShell usa `curl.exe`.) Si te pide login (401 o 403) o devuelve una página HTML, ese Jira no es público: busca otro. Anota cómo lo comprobaste: es parte del entregable.

### 5.2 Apunta el servidor al nuevo Jira

```bash
JIRA_URL=https://moodle.atlassian.net docker compose up -d jira-mcp
```

Cambia la URL por la del Jira que elegiste. El servidor detecta solo si es **Cloud** o **Server/Data Center**; después de la primera consulta lo verás en el log:

```bash
docker compose logs jira-mcp | tail -3     # …detected Jira deployment type "Cloud" (o "Server")
```

El conector de Open WebUI no cambia: sigue apuntando a `http://jira-mcp:8080/mcp`.

### 5.3 Pídele tickets de ahí

En un chat nuevo, con el modelo del token y **Jira (Red Hat)** activado en **+ → Herramientas** (el conector conserva ese nombre aunque ya apunte a otro Jira):

```text
Usa la herramienta de Jira. Primero lista los proyectos con jira_list_projects.
Después, para el proyecto <PROYECTO>, dame los 5 tickets resueltos más recientemente
(resolution is not EMPTY, ordenados por resolutiondate descendente).
Para cada uno muestra: ID, título y link.
Usa solo lo que devuelva la herramienta: no inventes ni completes datos.
```

Comprueba, como en el paso 4, la llamada a `jira_search` y los links: ahora deben ser `https://<tu-sitio>/browse/CLAVE`. Algunos Jira marcan sus tickets como **Closed** en lugar de **Resolved**: si no hay resultados, pide «resueltos o cerrados».

### Qué entregar

1. El comando con el `JIRA_URL` que usaste, el Jira elegido y cómo comprobaste que es público.
2. Una captura del chat donde se vea la llamada a `jira_search` y al menos 3 tickets con links del nuevo sitio.
3. Una línea: ¿era Cloud o Server/Data Center (lo dice el log) y qué cambió respecto al Jira de Red Hat?

Las capturas no deben mostrar tokens ni contraseñas. Usa un Jira **público**: uno privado exigiría credenciales (`JIRA_USERNAME` y `JIRA_API_TOKEN`) y no las necesitas ni debes usarlas aquí.

## Paso 6 · Limpieza

```bash
docker compose down
```

`llama/models` y `open-web/data` (con tus conexiones guardadas) se conservan: `docker compose down` no borra esas carpetas. Al volver a levantar sin `JIRA_URL`, el servidor consulta otra vez el Jira de Red Hat.

## Qué aprendiste

- Un servidor MCP **expone herramientas**; Open WebUI solo necesita su URL (Streamable HTTP) y, si hace falta, una credencial.
- No todos los servidores MCP requieren que **tú** tengas una cuenta: un Jira público de solo lectura se conecta sin credenciales.
- **Un mismo servidor MCP sirve para muchos Jira:** cambiar de Moodle a Apache o a Red Hat fue cambiar una variable (`JIRA_URL`), no el código ni el conector.
- **El modelo importa tanto como la conexión.** Sin *function calling* fiable, tener el MCP conectado no sirve de mucho, y un modelo puede responder con datos inventados que parecen reales.
- **Pedir con precisión** (proyecto, qué es «resuelto» y «último», «no inventes datos») y **verificar** (la llamada a la herramienta y los links) es parte del trabajo.
- Ya viste el patrón «token + Open WebUI» en las sesiones 4 y 5 con `llama`; aquí es el mismo patrón, pero apuntando a un proveedor externo.

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `no configuration file provided: not found` | Estás en otra carpeta. Entra a `01-Containers/Clase-06-MCP`, donde está `compose.yaml` |
| `ow-aiple` aparece como `Exited` justo al arrancar | Puede caer una vez en el primer arranque; Compose lo reintenta. Si no, `docker compose up -d` otra vez |
| `ow-aiple` tarda en aparecer | Espera a que `llama` esté `healthy` (`docker compose ps`); con modelos por descargar puede tardar varios minutos |
| El servicio `jira-mcp` no se construye | Necesita internet para clonar el repositorio. Reintenta con `docker compose build jira-mcp` |
| No aparece el conector «Jira (Red Hat)» | `open-web/data` ya tenía datos: el conector preconfigurado solo se crea en el primer arranque. Agrégalo a mano (Paso 3) |
| El conector no verifica | `jira-mcp` aún no está listo (`docker compose logs jira-mcp`), la URL no es `http://jira-mcp:8080/mcp`, o la autorización no está en `Ninguno` |
| El modelo nunca usa la herramienta | Revisa que elegiste el modelo con token (no `llama3.2-1b`) y que activaste **Jira (Red Hat)** en **+ → Herramientas** en *ese* chat |
| Responde con tickets que no existen | No llamó a la herramienta (no hay bloque de `jira_search`). Usa el modelo con token y el pedido preciso |
| Error o «sin resultados» al buscar | Jira Cloud exige un proyecto o filtro en la consulta. Nombra el proyecto (por ejemplo `RESTEASY`) |
| El modelo del token no aparece en el selector | Revisa la URL base: para Foundry debe terminar en `/openai/v1/` |
| Tras cambiar `JIRA_URL` el chat sigue trayendo tickets de Red Hat | La variable no llegó al contenedor. Ejecuta `JIRA_URL=https://<sitio> docker compose up -d jira-mcp` en la carpeta de la clase, revisa `docker compose logs jira-mcp` y abre un chat nuevo |
| El nuevo Jira devuelve `HTTP 401` o `403` | No es público para lectura anónima: elige otro (Paso 5.1) |
| El nuevo Jira devuelve error o ningún resultado | Confirma el proyecto con `jira_list_projects`; algunos proyectos figuran en el listado pero no muestran tickets sin login; pide «resueltos o cerrados» |
| Al reiniciar `ow-aiple` se piden credenciales de nuevo | Falta `WEBUI_SECRET_KEY` fijo en el compose (ya está en el de esta sesión) |
