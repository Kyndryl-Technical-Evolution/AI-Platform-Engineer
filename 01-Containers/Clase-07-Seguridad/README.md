# Clase 7 · Seguridad

**AI Platform Engineering · Módulo 1: Contenedores para IA · Sesión 7 de 7 · última sesión · ~45-50 minutos**

> ⚠️ **ADVERTENCIA:** las dos demostraciones de esta sesión deben ejecutarse **únicamente en un
> equipo aislado y desechable**, nunca en tu máquina ni en la de la clase. Modifican de verdad el
> sistema donde corren o envían correo real a internet; por eso las ejecuta tu docente, tú solo
> las observas. Úsalas con precaución.

Última sesión del módulo. Una checklist de buenas prácticas con fuentes reconocidas (OWASP,
Docker Inc., NIST), un escaneo rápido de imagen, y dos demostraciones en vivo de tu docente que
muestran qué puede hacer de verdad un contenedor cuando algo de la checklist se incumple: crear
un usuario real en el host, y enviar variables de entorno por correo real a internet.

## Qué lograrás

- Conocer 9 reglas de seguridad de contenedores, cada una con su fuente exacta.
- Ejecutar un escaneo de vulnerabilidades sobre una imagen del curso.
- Entender, viendo una demostración real (no una simulación), cómo un contenedor con acceso a la
  raíz del host puede modificarlo de verdad, y por qué `--privileged` no es el permiso crítico.
- Entender cómo un contenedor comprometido puede intentar exfiltrar datos por correo a internet,
  y qué controles reales (bloqueo de puerto, SPF/DKIM) pueden detenerlo igual.

## Antes de la clase

| Requisito | Cómo comprobarlo |
|---|---|
| Clases 1 a 6 completadas | — |
| Docker funcionando | `docker version` |
| Acceso a internet (para descargar Trivy la primera vez) | — |

## Agenda

| Min | Bloque |
|---|---|
| 0-10 | Checklist de buenas prácticas, con fuentes |
| 10-16 | Escaneo de una imagen con Trivy |
| 16-31 | Demostración del docente: crear un usuario real en un host desde un contenedor |
| 31-43 | Demostración del docente: un contenedor envía variables de entorno por correo real |
| 43-50 | Entregable y cierre del módulo |

## Materiales

- Guía de práctica: [LAB-07-Seguridad.md](LAB-07-Seguridad.md)

Las dos demostraciones de esta sesión modifican un sistema operativo real o mandan correo real a
internet, así que las ejecuta tu docente en su propia VM o máquina desechable — tú las ves, no
las corres en tu equipo.

## Conceptos clave

| Concepto | Idea principal |
|---|---|
| Capability de Linux | Un permiso específico del kernel (p. ej. `CAP_SYS_CHROOT`); Docker concede varias por defecto |
| El permiso crítico no es `--privileged` | Es poder montar la raíz del host (`-v /:/host`) en absoluto — acceso al daemon de Docker equivale a acceso de root al host (OWASP Regla #1) |
| Defensa en capas | Ninguna práctica sola es suficiente; por eso la checklist tiene 9 puntos, no 1 |
| SPF/DKIM | Controles del lado del destinatario de correo que pueden rechazar un envío aunque la red de origen funcione bien |

## Qué entregar

1. Tu checklist marcada (de las 9 prácticas, cuáles aplicas y cuáles no en un proyecto propio).
2. El resultado de tu escaneo con Trivy sobre una imagen del curso.
3. Tu predicción (antes) y lo que viste (después) en la demostración de crear un usuario en el host.
4. Tu respuesta a por qué un bloqueo de puerto o un rechazo SPF/DKIM son ejemplos de defensa en
   profundidad, no un solo punto de falla.

Nada de esto debe incluir tokens ni contraseñas reales.

## Cierre del módulo

Con esta sesión terminan las 7 clases de **Módulo 1: Contenedores para IA**.

## Seguridad

- ⚠️ Las dos demostraciones de hoy **modifican de verdad** el sistema donde corren (crean una
  cuenta real con privilegios de root) o **envían correo real** a internet. Por eso las hace tu
  docente, en un equipo **aislado y desechable**, nunca en la máquina de la clase ni en un equipo
  compartido. Úsalas con precaución.
- Si alguna vez construyes algo parecido por tu cuenta: nunca en tu equipo principal.
