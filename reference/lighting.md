# Lighting Reference

## Types

**Unit:** `src/engine/core/s3dworld.pas`

```pascal
type
  TS3DLightType = (ltAmbient, ltDirectional, ltPoint, ltSpot);

  TS3DLight = record
    Kind      : TS3DLightType;
    Intensity : TFixed;  // 0..FP_ONE
    Dir       : TVec3;   // for ltDirectional (normalized)
    Pos       : TVec3;   // for ltPoint
    Range     : TFixed;  // 0 = infinite range
    InnerCos  : TFixed;  // for ltSpot
    OuterCos  : TFixed;  // for ltSpot
  end;
```

### Field notes
- **Intensity**: Fixed‑point scalar, clamped to `[0..FP_ONE]`.
- **Dir**: Directional light vector, normalized in `AddLight`.
- **Pos**: World‑space position for point lights.
- **Range**: If `0`, point light falloff is disabled; otherwise linear falloff is applied.

## TS3DWorld lighting API

**Unit:** `src/engine/core/s3dworld.pas`

```pascal
procedure ClearLights;
function AddLight(const Light: TS3DLight): Integer;
function AddAmbientLight(Intensity: TFixed): Integer;
function AddDirectionalLight(Intensity: TFixed; const Dir: TVec3): Integer;
function AddPointLight(Intensity: TFixed; const Pos: TVec3; Range: TFixed): Integer;
function AddSpotLight(
  Intensity: TFixed;
  const Pos, Dir: TVec3;
  Range: TFixed;
  InnerCos, OuterCos: TFixed
): Integer;
function LightCount: Integer;
function GetLight(Index: Integer): TS3DLight;
```

### Descriptions
- **ClearLights**: Remove all lights from the world.
- **AddLight**: Adds a fully‑specified light record. Normalizes directional vectors and clamps intensity/range.
- **AddAmbientLight**: Adds a constant light contribution (no direction).
- **AddDirectionalLight**: Adds a directional light; `Dir` is normalized.
- **AddPointLight**: Adds a positional light. If `Range = 0`, no falloff is applied.
- **AddSpotLight**: Adds a positional cone light. If `Range = 0`, no falloff is applied. Uses `InnerCos`/`OuterCos` to control cone width.
- **LightCount / GetLight**: Enumerate light list.

## Shading behavior (flat shader)

**Unit:** `src/engine/core/s3s_flat.pas`

Flat shading applies Lambert’s cosine law:

```
intensity += light.Intensity * max(0, dot(N, L))
```

For point lights, the contribution is multiplied by linear falloff:

```
atten = (Range - distance) / Range
```

Intensity is clamped to `[0..FP_ONE]`, then multiplied by per‑mesh (or per‑face) radiance and mapped through the VGA palette ramp.

For spot lights, cone attenuation is applied before Lambert:

```
spot = dot(normalize(FaceCenter - Light.Pos), Light.Dir)
```

If `spot < OuterCos`, the light contributes nothing. If `spot > InnerCos`, full strength. Otherwise, a linear ramp between `OuterCos..InnerCos` is used.
