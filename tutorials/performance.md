# Tutorial: Performance Notes

## Goal

Understand the current fast path for line rendering and where ASM fits.

## Key files

- `src/engine/render/lineasm.pas`
- `src/engine/render/rend2d.pas`

## What the engine does

- `TBasic2DRenderer.Line` calls `FastLine8Clipped`.
- `FastLine8Clipped` clips the line to the surface and then calls `FastLine8Raw`.
- On DOS (`GO32V2`), `FastLine8Raw` is inline ASM.
- On other platforms, it falls back to the Pascal Bresenham loop.

## Tips

- If you already clip lines elsewhere, call the raw path directly.
- The ASM routine assumes a linear 8-bit surface; do not call it on VRAM.

