#!/bin/sh
set -eu

MODELS_DIR="${LLAMA_ARG_MODELS_DIR:-/models}"

for entry in ${LLAMA_MODELS:-}; do
  name="${entry%%=*}"
  url="${entry#*=}"
  dir="$MODELS_DIR/$name"
  file="$dir/$(basename "$url")"
  if [ -s "$file" ]; then
    echo "[modelos] $name ya está en el volumen"
    continue
  fi
  echo "[modelos] descargando $name desde $url"
  mkdir -p "$dir"
  curl -fsSL --retry 3 -o "$file.part" "$url"
  mv "$file.part" "$file"
  echo "[modelos] $name listo"
done

exec /app/llama-server "$@"
