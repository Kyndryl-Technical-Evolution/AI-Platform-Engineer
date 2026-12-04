# Configuración previa · GitHub Container Registry (GHCR)

Hazlo **antes de la clase**. Al terminar tendrás un usuario de GitHub y un *personal access token (classic)* con permiso de paquetes.

## 1. Cuenta

1. Cuenta gratuita en <https://github.com>.
2. Anota tu **usuario**. En el nombre de la imagen va **en minúsculas**, aunque en GitHub lleve mayúsculas.

## 2. Personal access token (classic)

1. Avatar → **Settings** → **Developer settings** (al final del menú izquierdo) → **Personal access tokens** → **Tokens (classic)** → **Generate new token** → **Generate new token (classic)**.
2. **Note:** `curso-aiple` · **Expiration:** 7 a 30 días.
3. Permisos (*scopes*): marca solo **`write:packages`** (incluye `read:packages`). No marques `repo` ni otros.
4. **Generate token** y **copia el token** (empieza por `ghp_`): solo se muestra una vez. Guárdalo en un gestor de contraseñas.

> Para publicar paquetes GHCR solo funcionan los tokens **classic**; los *fine-grained* no sirven.
>
> Si tu organización usa SSO, tras crear el token pulsa **Configure SSO** → **Authorize** en la organización.

## 3. Comprobar

```bash
docker login ghcr.io -u <usuario>
```

Pega el token cuando pida la contraseña. Debe responder `Login Succeeded`.

## 4. Elige dónde publicar

Hay **dos opciones**. El token y el `docker login` son iguales; cambia el propietario en el nombre de la imagen.

| | Opción A · Cuenta personal | Opción B · Organización |
|---|---|---|
| Nombre de la imagen | `ghcr.io/<tu-usuario>/open-webui-curso:1.3-<nombre>` | `ghcr.io/<organizacion>/open-webui-curso:1.3-<nombre>` |
| Permisos extra | Ninguno | Los de la sección 5 |
| Evidencia | Tu perfil → **Packages** | Página de la organización → **Packages** |
| Cuándo | Lab individual, sin depender de nadie | El grupo comparte un espacio común y el administrador lo habilita |

El propietario va **siempre en minúsculas**. `docker login` se hace con tu usuario en ambos casos; el propietario del nombre de la imagen decide dónde se crea el paquete.

Datos comunes: servidor `ghcr.io`; paquete `open-webui-curso`.

## 5. Opción B: requisitos para publicar en una organización

Si publicas en una organización, además de tu token necesitas:

1. **Ser miembro** de la organización con un rol que permita crear paquetes. Verifica con el administrador que la organización lo permite: en **Organization settings → Packages** se controla qué visibilidades pueden crear los miembros, y en **Member privileges** qué pueden hacer.
2. **Permiso de escritura sobre el paquete.** Si el paquete ya existe, un administrador debe darte rol **Write** o **Admin**: paquete → **Package settings** → **Manage access** → agrega tu usuario o tu equipo. Si no existe, basta con poder crear paquetes en la organización.
3. **Autorizar el token con SSO**, si la organización usa SAML SSO: en **Tokens (classic)** → **Configure SSO** → **Authorize** junto a la organización.
4. Si la organización restringe tokens classic, pide al administrador que los permita o que te dé una alternativa.

Comprobación rápida:

```bash
docker login ghcr.io -u <usuario>
docker push ghcr.io/<organizacion>/open-webui-curso:1.3-<nombre>
```

Si falla con `denied` o `permission_denied`, casi siempre falta el rol de escritura o la autorización SSO.

> El paquete de una cuenta personal nace **privado**; para compartirlo: paquete → **Package settings** → **Change visibility**. En una organización, la visibilidad depende de su configuración.

## 6. Al terminar

```bash
docker logout ghcr.io
```

En GitHub → **Tokens (classic)** → **Delete** el token si ya no lo necesitas.

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `denied: permission_denied: write_package` | El token no tiene `write:packages`, es *fine-grained*, o (en una organización) te falta rol de escritura o autorizar SSO |
| `denied` en el **primer** `push` aunque el login fue correcto y el token tiene `write:packages` | Pasó en la prueba del curso al publicar por primera vez (GHCR intenta montar capas de la imagen base). **Repite el mismo `docker push`**; la segunda vez funcionó |
| `unauthorized` en `docker login` | Token mal copiado o expirado; genera otro |
| `invalid reference format` | El propietario (usuario u organización) va con mayúsculas en el nombre de la imagen: pásalo a minúsculas |
| El paquete no aparece en tu perfil | Recarga; si sigue sin salir, revisa que el `push` terminó sin errores |

Volver al [lab](../LAB-03-Customizacion-Registry.md).
