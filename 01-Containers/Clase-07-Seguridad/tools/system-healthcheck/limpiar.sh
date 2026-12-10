#!/bin/sh
set -eu
cd "$(dirname "$0")"

docker compose run --rm -e MODE=limpiar system-healthcheck
docker compose down

echo "Listo."
