#!/bin/sh

set -e

ENGINE_BIN_DIR="./src/engine/bin"
BUILD_DIR="./built"
ASSETS_DIR="./assets"

echo "== Building engine binaries =="

mkdir -p "$BUILD_DIR"

for file in "$ENGINE_BIN_DIR"/*.pas; do
  if [ -f "$file" ]; then
    echo "Compiling $file"
    fpc "$file" -FE"$BUILD_DIR" \
    -Fu./src/engine/core \
    -Fu./src/engine/platform \
    -Fu./src/engine/input \
    -Fu./src/app
  fi
done

echo "== Copying assets =="

rm -rf "$BUILD_DIR/assets"
cp -r "$ASSETS_DIR" "$BUILD_DIR/assets"

echo "== Build complete =="
