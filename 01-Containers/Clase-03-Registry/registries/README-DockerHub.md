# Configuración previa · Docker Hub

Hazlo **antes de la clase**. Al terminar tendrás un usuario y un *access token* listos para `docker login`.

## 1. Cuenta

1. Crea una cuenta gratuita en <https://hub.docker.com> (Sign up).
2. Anota tu **usuario** (Docker ID). Va **en minúsculas** en el nombre de la imagen.

## 2. Access token

1. Avatar → **Account settings** → **Personal access tokens** → **Generate new token**.
2. **Description:** `curso-aiple` · **Expiration:** 30 días · **Access permissions:** **Read & Write**.
3. **Generate** y **copia el token**: solo se muestra una vez. Guárdalo en un gestor de contraseñas, no en un archivo del proyecto.

> Usa **el token como contraseña** en `docker login`, nunca la contraseña de tu cuenta.

## 3. Comprobar

```bash
docker login -u <usuario>
```

Pega el token cuando pida la contraseña (no se muestra). Debe responder `Login Succeeded`.

## 4. Datos para el lab

| Dato | Valor |
|---|---|
| Servidor | `docker.io` (no se escribe en el nombre) |
| Nombre de la imagen | `<usuario>/open-webui-curso:1.3-<nombre>` |
| Dónde ver la evidencia | `https://hub.docker.com/r/<usuario>/open-webui-curso/tags` |

Los repositorios nuevos de la cuenta gratuita se crean **públicos**: no publiques nada sensible.

## 5. Al terminar

```bash
docker logout
```

En Docker Hub → **Personal access tokens**, elimina el token si ya no lo necesitas.

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `unauthorized: incorrect username or password` | Usaste la contraseña de la cuenta en vez del token, o el usuario lleva mayúsculas |
| `denied: requested access to the resource is denied` en `push` | El nombre no empieza por tu usuario, o el token es de solo lectura |
| `toomanyrequests` | Límite de descargas anónimas: haz `docker login` |

Volver al [lab](../LAB-03-Customizacion-Registry.md).
