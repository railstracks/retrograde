#!/bin/sh

set -e

ENGINE_BIN_DIR="./src/app/bin"
BUILD_DIR="./built"
ASSETS_DIR="./assets"

echo "== Building engine binaries =="

mkdir -p "$BUILD_DIR"

SDL_FLAGS="-dUSE_SDL"
# Optional: force external linking with -k-lSDL2 (default on; some fpc builds
# need it for libSDL2). Set FPC_NO_KSDL=1 to skip — needed on containers where
# fpc 3.2.2 external linking emits a foreign interpreter (/lib/ld64.so.1).
if [ -z "$FPC_NO_KSDL" ]; then
  SDL_FLAGS="$SDL_FLAGS -k-lSDL2"
fi
SDL_PAS_DIR="${SDL_PAS_DIR:-$HOME/fp-units/sdl2/units}"
if [ -d "$SDL_PAS_DIR" ]; then
  SDL_FLAGS="$SDL_FLAGS -Fu$SDL_PAS_DIR -Fi$SDL_PAS_DIR"
fi

for file in "$ENGINE_BIN_DIR"/*.pas; do
  if [ -f "$file" ]; then
    echo "Compiling $file"
    fpc "$file" -FE"$BUILD_DIR" \
    -Fu./src/engine/core \
    -Fu./src/engine/platform \
    -Fu./src/engine/input \
    -Fu./src/engine/render \
    -Fu./src/app \
    -Fu./src/app/screens \
    -Fu./src/app/actors \
    $SDL_FLAGS
  fi
done

echo "== Copying assets =="

rm -rf "$BUILD_DIR/assets"
cp -r "$ASSETS_DIR" "$BUILD_DIR/assets"

echo "== Build complete =="
