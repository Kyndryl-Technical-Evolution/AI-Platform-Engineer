# Clase 6 · MCP

**AI Platform Engineering · Módulo 1: Contenedores para IA · Sesión 6 de 7 · ~40 minutos**

Conecta Open WebUI a una herramienta externa real con **MCP** (Model Context Protocol): un servidor de Jira de solo lectura, sobre el mismo stack de la sesión 5. Verás qué cambia cuando el modelo tiene la herramienta y cuándo, aun teniéndola, se la inventa.

## Qué lograrás

- Explicar qué es un servidor MCP y por qué el modelo necesita *function calling* fiable para usarlo.
- Levantar con Compose un servidor MCP de Jira y conectarlo a Open WebUI.
- Consultar tickets reales de Jira desde un chat y **comprobar** que el modelo no los inventó.
- Comparar un modelo local contra uno con token propio (OpenAI o Microsoft Foundry).
- **Entregable:** apuntar el mismo servidor a **otro Jira público** (Moodle, Apache o uno que encuentres tú) y traer tickets reales de ahí.

## Antes de la clase

| Requisito | Cómo comprobarlo |
|---|---|
| Docker y Compose, de las sesiones 4 y 5 | `docker compose version` |
| Imágenes de la sesión 5 (CPU) | `docker pull ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-cpu` y `.../open-web-aiple:1.4` |
| Cuenta propia en OpenAI **o** Microsoft Foundry | Crearás un token en clase (Paso 1 del lab) |
| Acceso a internet | Compose compila el servidor MCP desde GitHub la primera vez |
| Puertos libres | 3002, 8081 y 9002 |

Tu espacio de trabajo es `01-Containers/Clase-06-MCP`: ahí está el `compose.yaml`.

## Agenda

| Min | Bloque |
|---|---|
| 0-4 | Qué es MCP y por qué el modelo importa |
| 4-28 | Lab: levanta el MCP de Jira, conéctalo a Open WebUI y úsalo |
| 28-37 | Entregable: invoca otro servidor Jira |
| 37-40 | Cierre y paso a la sesión 7 |

## Materiales

- Laboratorio: [LAB-06-MCP.md](LAB-06-MCP.md)
- Archivo base: [compose.yaml](compose.yaml)
- Servidor MCP de Jira (código y documentación): <https://github.com/erikrs92/mcp-jira-cloud-reader>

## Conceptos clave

| Concepto | Idea principal |
|---|---|
| Servidor MCP | Expone herramientas (funciones) que un modelo puede llamar durante una conversación |
| *Function calling* | La capacidad del modelo de decidir qué herramienta llamar y con qué datos; los modelos pequeños del curso no la tienen fiable |
| Streamable HTTP | El transporte que usa Open WebUI para conectarse a un MCP de forma nativa |
| Conector sin cuenta propia | No todo MCP exige credenciales tuyas: un Jira público de solo lectura se conecta sin credenciales |
| Un servidor, muchos Jira | El mismo servidor MCP consulta Red Hat, Moodle o Apache cambiando solo `JIRA_URL`; detecta solo si es Cloud o Server/Data Center |
| Pedido preciso | Nombrar el proyecto, definir «resuelto» y «último», y pedir «no inventes datos» |
| Verificar | Abrir la llamada a la herramienta y los links: un modelo puede responder con tickets falsos que parecen reales |

## Qué entregar

**Invoca otro servidor Jira** (el de Moodle o Apache del lab, o uno público que encuentres tú) y demuestra que el modelo trae tickets reales de ahí. Entrega:

1. El comando con el `JIRA_URL` que usaste, el Jira elegido y cómo comprobaste que es público.
2. Una captura del chat donde se vea la **llamada a `jira_search`** y al menos 3 tickets con links del nuevo sitio.
3. Una línea: ¿era Cloud o Server/Data Center (lo dice el log de `jira-mcp`) y qué cambió respecto al Jira de Red Hat?

Las capturas no deben mostrar tokens ni contraseñas. Usa un Jira público: no necesitas credenciales de Jira.

## Próxima sesión

**Clase 7 · Seguridad:** un adelanto, solo para que te hagas una idea. Desde un contenedor intentaremos **crear un usuario en el servidor host**, y ejecutaremos un contenedor que **envía sus variables de entorno a un correo**, usando el servidor web local. Los contenedores `llama` y `ow-aiple` que levantaste hoy corren como root; verás por qué eso importa y cómo se reduce el riesgo.

## Seguridad

- La clave del modelo con token nunca va en `compose.yaml`: queda dentro de Open WebUI.
- Un servidor MCP corre con el alcance de quien lo conecta: añádelo solo si confías en él. Este es de solo lectura y no usa credenciales.
- El puerto `9002` del MCP no tiene autenticación propia y Open WebUI no lo necesita (usa la red interna de Docker): úsalo solo para pruebas en una red de confianza.
- Un Jira privado exigiría credenciales de Jira: no las uses en esta sesión.
