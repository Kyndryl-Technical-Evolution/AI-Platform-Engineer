# Configuración previa · Amazon ECR (AWS)

Hazlo **antes de la clase**. Requiere una cuenta de AWS con permiso para crear un repositorio en *Elastic Container Registry (ECR)*. A diferencia de los otros registries, **en ECR el repositorio se crea antes del `push`** (no se crea solo).

> Esta guía **no se ha probado con una cuenta real** de AWS. Verifica los menús y los permisos antes de la clase.

## 1. Datos que necesitas

| Dato | Dónde | Ejemplo |
|---|---|---|
| **Account ID** | Consola → menú de tu usuario (arriba a la derecha) | `123456789012` |
| **Región** | Selector de región de la consola | `us-east-1` |
| **Servidor** | `<account-id>.dkr.ecr.<region>.amazonaws.com` | `123456789012.dkr.ecr.us-east-1.amazonaws.com` |

## 2. Crear el repositorio (consola, sin CLI)

1. <https://console.aws.amazon.com/ecr> → comprueba la **región** → **Private registry → Repositories → Create repository**.
2. **Visibility:** Private. **Repository name:** `aiple/open-webui-curso`.
3. Deja **Tag immutability** desactivada (así puedes reintentar el mismo tag) y **Create**.

## 3. Credenciales

ECR **no usa una contraseña fija**: `docker login` usa un **token temporal de 12 horas**, con el usuario `AWS`. Hay dos formas de obtenerlo.

### Opción 1 · Sin instalar nada: AWS CloudShell (recomendada para la clase)

1. En la consola, abre **CloudShell** (icono `>_` de la barra superior), en la misma región.
2. Ejecuta:

   ```bash
   aws ecr get-login-password --region <region>
   ```

3. Copia el texto largo que imprime: es el token.
4. En tu equipo:

   ```bash
   docker login --username AWS --password-stdin <account-id>.dkr.ecr.<region>.amazonaws.com
   ```

   Pega el token y pulsa Enter (en Linux/macOS, Ctrl+D después). Debe responder `Login Succeeded`.

### Opción 2 · AWS CLI en tu equipo (si ya la usas)

```bash
aws ecr get-login-password --region <region> | docker login --username AWS --password-stdin <account-id>.dkr.ecr.<region>.amazonaws.com
```

Requiere haber configurado antes credenciales de un usuario o rol de IAM con permisos de ECR (el estudiante que no tenga CLI usa la Opción 1).

### Permisos de IAM necesarios

El usuario o rol que obtiene el token necesita, como mínimo, estas acciones de ECR sobre el repositorio (y `ecr:GetAuthorizationToken` sobre `*`):

`GetAuthorizationToken`, `BatchCheckLayerAvailability`, `InitiateLayerUpload`, `UploadLayerPart`, `CompleteLayerUpload`, `PutImage`, `BatchGetImage`, `GetDownloadUrlForLayer`.

La política administrada **AmazonEC2ContainerRegistryPowerUser** las incluye (para el laboratorio). En producción, crea una política limitada al repositorio.

> El token caduca en 12 horas: si el `push` da `denied` o `no basic auth credentials` otro día, repite el login.

## 4. Datos para el lab

| Dato | Valor |
|---|---|
| Servidor | `<account-id>.dkr.ecr.<region>.amazonaws.com` |
| Nombre de la imagen | `<account-id>.dkr.ecr.<region>.amazonaws.com/aiple/open-webui-curso:1.3-<nombre>` |
| Dónde ver la evidencia | Consola → ECR → Repositories → `aiple/open-webui-curso` → imágenes (tag y digest) |

## 5. Al terminar

```bash
docker logout <account-id>.dkr.ecr.<region>.amazonaws.com
```

En la consola de ECR, elimina el repositorio (**Delete**) o sus imágenes: ECR cobra por almacenamiento. Revoca o desactiva las claves de IAM que hayas creado.

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `repository ... does not exist` o `name unknown` en `push` | No creaste el repositorio `aiple/open-webui-curso` en esa región, o la región del servidor no coincide |
| `no basic auth credentials` / `denied` | Token caducado (12 h) o login hecho contra otra región o cuenta: repite el login |
| `AccessDeniedException` al obtener el token | El usuario o rol no tiene `ecr:GetAuthorizationToken` |
| `Login Succeeded` pero `push` falla con `not authorized` | Faltan acciones del repositorio (`PutImage`, `UploadLayerPart`...) |
| `tag invalid: The image tag ... already exists` | El repositorio tiene **Tag immutability** activada: usa otro tag o desactívala |

> **Alternativa:** *Amazon ECR Public* (`public.ecr.aws/<alias>/...`) publica imágenes públicas, pero el token se obtiene solo en `us-east-1` (`aws ecr-public get-login-password --region us-east-1`). Para el curso basta con el ECR privado.

Volver al [lab](../LAB-03-Customizacion-Registry.md).
