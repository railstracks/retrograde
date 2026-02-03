# Screen: `scrtex`

## Purpose

Textured software 3D screen demonstrating triangle fill, texture sampling, lighting, and shader toggling.

## Location

- `src/app/screens/scrtex.pas`

## Used by

- `tex3d`

## Notes

- Uses `BuildTexturedBatch` to generate textured triangle batches.
- Renders via `TTex3DRenderer` on Basic2D.
- Loads `assets/pcx/grass.pcx` for the demo texture.
- Shader toggle cycles unlit/Lambert/Gouraud/Phong on `S`.
