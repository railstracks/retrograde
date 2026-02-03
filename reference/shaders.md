# Shaders Reference

## Shader signature

**Unit:** `src/engine/core/s3shade.pas`

```pascal
type
  TS3DShadeProc = function(
    const World: TS3DWorld;
    const Obj: TS3DObject;
    FaceIndex: Integer;
    const FaceNormalWorld: TVec3;
    const FaceCenterWorld: TVec3
  ): Byte;

  TS3DVertexShadeProc = function(
    const World: TS3DWorld;
    const Obj: TS3DObject;
    FaceIndex: Integer;
    const VertPosWorld: TVec3;
    const VertNormalWorld: TVec3
  ): Byte;

  TS3DVertexIntensityProc = function(
    const World: TS3DWorld;
    const Obj: TS3DObject;
    FaceIndex: Integer;
    const VertPosWorld: TVec3;
    const VertNormalWorld: TVec3
  ): TFixed;
```

### Notes
- Return value is a palette index for the face.
- `FaceNormalWorld` and `FaceCenterWorld` are provided by the solid batcher.

## Built-in shaders

**Units:**
- `src/engine/core/s3s_unlt.pas`
- `src/engine/core/s3s_flat.pas`

```pascal
function S3DShadeUnlit(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const FaceNormalWorld: TVec3;
  const FaceCenterWorld: TVec3
): Byte;

function S3DShadeFlat(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const FaceNormalWorld: TVec3;
  const FaceCenterWorld: TVec3
): Byte;
```

### Behavior
- **S3DShadeUnlit**: Returns the face base color (no lighting).
- **S3DShadeFlat**: Lambert + ambient/directional/point lights + palette ramp.
- **S3DShadeVertexFlat**: Per-vertex Lambert (returns a palette index).
- **S3DShadeVertexIntensity**: Per-vertex Lambert returning intensity (0..FP_ONE).
- **Phong**: Per-pixel normal interpolation with full lighting (ambient/directional/point/spot).

## Usage

Solid rendering passes a shader to the batch builder.

**Unit:** `src/engine/core/s3dsol.pas`

```pascal
procedure BuildSolidBatch(
  const Cam: TCamera3D;
  const World: TS3DWorld;
  var Batch: TS3DTriBatch;
  Shade: TS3DShadeProc
);

procedure BuildSolidBatchGouraud(
  const Cam: TCamera3D;
  const World: TS3DWorld;
  var Batch: TS3DTriBatch;
  ShadeVertex: TS3DVertexIntensityProc
);

procedure BuildSolidBatchPhong(
  const Cam: TCamera3D;
  const World: TS3DWorld;
  var Batch: TS3DTriBatch
);

function S3DShadeVertexIntensity(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const VertPosWorld: TVec3;
  const VertNormalWorld: TVec3
): TFixed;
```
function S3DShadeVertexFlat(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const VertPosWorld: TVec3;
  const VertNormalWorld: TVec3
): Byte;
