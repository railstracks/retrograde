# 3D Texturing

## Textured batch builder

**Unit:** `src/engine/core/s3dtex.pas`

```pascal
type
  TTexShadeMode = (tsUnlit, tsLambert, tsGouraud, tsPhong);

procedure BuildTexturedBatch(
  const Cam: TCamera3D;
  const World: TS3DWorld;
  const TexList: array of TTexture2D;
  Mode: TTexShadeMode;
  var Batch: TS3DTriBatch
);
```

### Notes
- Uses mesh UVs (`TS3DMesh.TexCoords`) to populate per-triangle texture coordinates.
- Supports per-face texture indices via `TS3DMesh.FaceTex` and UV transforms (`FaceUVScale`, `FaceUVOffset`, `FaceUVRot`).
- `Mode` controls lighting: unlit, per-face Lambert, per-vertex Gouraud, or per-pixel Phong.
- Batch triangles include raw texture pointers and per-vertex UVs for the rasterizer.

## Textured rasterizer

**Unit:** `src/engine/render/rendt3d.pas`

```pascal
type
  TTex3DRenderer = class
  public
    procedure SetLighting(const World: TS3DWorld);
    procedure Draw(const R: IBasic2DRender; const Batch: TS3DTriBatch);
  end;
```

### Behavior
- Samples from `TS3DTri.TexPixels` with UV interpolation.
- Applies shading via palette ramp (same 16-step ramp as flat shading).
- Supports per-face intensity, per-vertex intensity (Gouraud), or per-pixel Phong.

## Mesh texture coordinates

**Unit:** `src/engine/core/s3dmesh.pas`

```pascal
var
  TexCoords: array of TVec2; // per-vertex UVs (fixed point)
```

### Notes
- Cube/sphere initializers fill basic UVs.
- UVs are required for textured rendering; meshes without UVs are skipped.
