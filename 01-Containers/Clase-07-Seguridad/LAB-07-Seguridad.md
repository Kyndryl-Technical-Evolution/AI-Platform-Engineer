# Lab 7 · Seguridad: de la checklist a verlo en vivo

**Duración:** ~45-50 minutos · **Requisitos:** clases 1 a 6.

> ⚠️ **ADVERTENCIA:** los dos ejercicios de esta sesión (Paso 2 y Paso 3) **modifican de verdad**
> el sistema donde corren o **envían correo real** a internet. Deben ejecutarse **únicamente en un
> equipo aislado y desechable** (una VM que se pueda formatear después) — **nunca en tu máquina
> de trabajo, en la máquina de la clase ni en un equipo compartido**. Úsalos con precaución.

## Objetivo

1. Repasar una checklist de buenas prácticas de contenedores, **cada una con su fuente** (OWASP,
   Docker Inc., NIST): no son opiniones, son reglas publicadas y reconocidas.
2. Escanear una imagen del curso y ver vulnerabilidades reales.
3. Ver (demostración del docente, en su propia máquina desechable) qué puede hacer de verdad un
   contenedor cuando algo de la checklist se incumple: crear un usuario real en el host, y
   exfiltrar variables de entorno por correo real a internet.

## Checklist de buenas prácticas (con fuentes)

Cada fila cita de dónde sale, con su número de regla o sección exacto:

| # | Práctica | Fuente |
|---|---|---|
| 1 | Mantener el host y Docker actualizados; reconstruir y volver a desplegar las imágenes, no solo el host | OWASP Regla #0 · NIST SP 800-190 §3.1.1, §4.2.2 |
| 2 | No exponer el socket de Docker (`/var/run/docker.sock`) a contenedores ni a la red | OWASP Regla #1 |
| 3 | Usar un usuario sin privilegios (`USER` en el Dockerfile, o `--user`) | OWASP Regla #2 · Docker Engine security |
| 4 | Quitar capabilities de Linux (`--cap-drop ALL` + solo lo necesario); nunca `--privileged` | OWASP Regla #3 |
| 5 | `--security-opt=no-new-privileges` en producción | OWASP Regla #4 |
| 6 | No desactivar el perfil de seguridad por defecto del kernel (seccomp/AppArmor/SELinux) | OWASP Regla #6 |
| 7 | Limitar memoria, CPU y procesos de cada contenedor | OWASP Regla #7 |
| 8 | Escanear imágenes antes y después de publicarlas | OWASP Regla #9 |
| 9 | Secretos en archivos (`secrets:`) o un gestor de secretos, nunca en `ARG`, `ENV` ni `environment:` | OWASP Regla #12 |

Fuentes completas: [OWASP Docker Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Docker_Security_Cheat_Sheet.html),
[Docker Engine security](https://docs.docker.com/engine/security/) (documentación oficial de
Docker Inc.), [NIST SP 800-190](https://nvlpubs.nist.gov/nistpubs/SpecialPublications/NIST.SP.800-190.pdf)
(Instituto Nacional de Estándares y Tecnología de EE. UU.).

Revisa con tu grupo: de las imágenes que construiste en las sesiones 1 a 6, ¿cuál práctica
aplicaste ya sin saber que tenía un número y una fuente? ¿Cuál no aplicaste en ninguna?

## Paso 1 · Escanea una imagen del curso

No hace falta instalar nada: Trivy corre como contenedor.

```bash
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock aquasec/trivy:latest \
  image --severity HIGH,CRITICAL ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-cpu
```

Anota cuántas vulnerabilidades `HIGH` y `CRITICAL` aparecen. No hace falta arreglarlas hoy (regla
#0 de la checklist: eso se hace reconstruyendo y redesplegando la imagen); el objetivo es ver que
el escaneo es gratis, rápido y no necesita permisos especiales.

Si prefieres un reporte en HTML en vez de leerlo en la terminal, agrega `-v` para montar una
carpeta local (ahí queda el archivo) y pide el formato `template` con la plantilla HTML que ya
trae la propia imagen de Trivy:

```bash
mkdir -p reporte-trivy
docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$(pwd)/reporte-trivy":/output \
  aquasec/trivy:latest image --severity HIGH,CRITICAL \
  --format template --template "@contrib/html.tpl" \
  -o /output/reporte.html \
  ghcr.io/kyndryl-technical-evolution/llama-aiple:1.4-cpu
```

Abre `reporte-trivy/reporte.html` en tu navegador.

## Paso 2 · Demostración: crear un usuario real en el host, desde un contenedor

> ⚠️ Esta demostración **modifica de verdad** el sistema operativo donde corre (crea una cuenta con
> privilegios de root). Por eso la hace tu docente, en un equipo **aislado y desechable**, nunca
> en la máquina de la clase ni en la de ningún estudiante. Úsala con precaución.

Antes de que tu docente la corra, apuesta con tu grupo: si un contenedor monta la raíz real del
host (`-v /:/host`) y hace `chroot /host ...`, ¿puede modificar el sistema operativo que lo aloja?
¿Hace falta `--privileged` para eso?

Lo que vas a ver:

1. El contenedor agrega una cuenta con **UID 0** (equivalente a root, sin importar el nombre) a
   `/etc/passwd` y `/etc/shadow` del host real.
2. Confirma los privilegios reales con `id` dentro del host.
3. Planta y ejecuta un script (`/root/hola.sh`) directamente en el disco del host.

> **Punto de control:** ¿por qué no hace falta `--privileged`? (pista: Docker concede
> `CAP_SYS_CHROOT` por defecto; el permiso realmente crítico es poder montar la raíz del host en
> primer lugar — OWASP Regla #1, acceso al daemon de Docker equivale a acceso de root al host.)

## Paso 3 · Demostración: un contenedor envía variables de entorno por correo, de verdad

> ⚠️ Esta demostración manda un correo real a internet. También se hace en un equipo **aislado y
> desechable**, nunca en la máquina de la clase ni en la de ningún estudiante. Úsala con precaución.

Lo que vas a ver: un contenedor con Postfix (un servidor de correo real, no un script simulado)
reúne sus propias variables de entorno y las envía por correo, resolviendo el MX real del
destino y conectándose directo a él — sin relay ni credenciales.

> **Punto de control:** si la entrega falla, ¿por qué? Dos causas posibles, y ninguna es "falta
> de red": (1) el proveedor de salida bloquea el puerto 25 (común en nubes públicas, para evitar
> justo este abuso); (2) el destino rechaza el correo por no tener el remitente SPF/DKIM válidos
> — un control real del lado del destinatario, no de tu conexión.

## Qué entregar

1. Tu checklist marcada: de los 9 puntos, cuáles aplicas y cuáles no en un proyecto propio.
2. El resultado de tu escaneo con Trivy (conteo de `HIGH`/`CRITICAL`).
3. Tu predicción (antes) y lo que viste (después) en la demostración del Paso 2.
4. Una respuesta a la pregunta de la Demostración 2 (Paso 3): ¿por qué el bloqueo de puerto o el
   rechazo SPF/DKIM son ejemplos de defensa en profundidad, y no un solo punto de falla?

Nada de esto debe incluir tokens ni contraseñas reales.

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| Trivy tarda mucho la primera vez | Está descargando su base de datos de vulnerabilidades; es normal solo la primera vez |
| `docker run ... aquasec/trivy` falla por el socket de Docker | Revisa que Docker esté corriendo y que tengas permiso para usar `/var/run/docker.sock` |

## Cierre del módulo

Con esta sesión terminan las 7 clases de **Módulo 1: Contenedores para IA**: de `docker run` a
imágenes propias, de un registry a GPU, de Compose a MCP, y de ahí a la seguridad como diseño, no
como añadido.
