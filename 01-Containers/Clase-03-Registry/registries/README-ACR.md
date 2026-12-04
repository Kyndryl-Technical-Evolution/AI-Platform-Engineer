# Configuración previa · Azure Container Registry (ACR)

Hazlo **antes de la clase**. Requiere una suscripción de Azure con permiso para crear un *Container Registry*. **Todo se hace desde el portal, sin Azure CLI.**

## 1. Crear el registry

1. <https://portal.azure.com> → **Container registries** → **Create**.
2. **Resource group:** el de tu laboratorio (o crea uno).
3. **Registry name:** único en todo Azure, solo minúsculas y números, 5 a 50 caracteres (por ejemplo `aiple<nombre>123`).
4. **Location:** la más cercana. **Pricing plan (SKU):** **Basic**.
5. **Review + create** → **Create**.
6. En **Overview** copia el **Login server**: `<registry>.azurecr.io`.

## 2. Credenciales (elige una)

| Opción | Cuándo | Cómo |
|---|---|---|
| **Admin user** | Solo laboratorio | Registry → **Settings → Access keys** → activa **Admin user**. Usa el nombre de usuario (es el nombre del registry) y una de las dos contraseñas. |
| **Token del registry** | Mejor práctica | Registry → **Repository permissions → Tokens → Add**. Permisos mínimos: `content/write` y `content/read` sobre el repositorio. Genera la contraseña y cópiala (solo se muestra al crearla). Depende del SKU: confirma en la documentación vigente de ACR si Basic lo incluye. |
| **Service Principal / identidad** | CI/CD | Se verá en la clase 6. |

> El admin user es **solo para el laboratorio**: da acceso total al registry. Desactívalo al terminar.

## 3. Comprobar

```bash
docker login <registry>.azurecr.io
```

Usuario y contraseña de la opción elegida (la contraseña no se muestra al escribirla). Debe responder `Login Succeeded`.

## 4. Datos para el lab

| Dato | Valor |
|---|---|
| Servidor | `<registry>.azurecr.io` |
| Nombre de la imagen | `<registry>.azurecr.io/aiple/open-webui-curso:1.3-<nombre>` |
| Dónde ver la evidencia | Registry → **Services → Repositories** → `aiple/open-webui-curso` → tag y digest |

## 5. Al terminar

```bash
docker logout <registry>.azurecr.io
```

En el portal: desactiva el **Admin user** y elimina el token, o elimina el registry para no generar costo.

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `unauthorized` en `docker login` | Admin user desactivado, contraseña mal copiada, o usuario distinto del nombre del registry |
| El nombre no se acepta | Ya existe en Azure, o tiene mayúsculas, guiones o menos de 5 caracteres |
| No encuentro **Container registries** | Tu usuario no tiene permiso o suscripción activa: pide acceso o usa Docker Hub / GHCR |
| `denied` en `push` | Token sin `content/write`, o el nombre no lleva el servidor como prefijo |

Volver al [lab](../LAB-03-Customizacion-Registry.md).
