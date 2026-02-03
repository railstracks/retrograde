# 3D Batches + Rasterization

## Line batches

**Unit:** `src/engine/core/s3dbat.pas`

```pascal
procedure S3DLineBatchInit(var Batch: TS3DLineBatch; const View: TWRect; Capacity: Integer);
procedure S3DLineBatchClear(var Batch: TS3DLineBatch);
procedure S3DLineBatchAddLine(
  var Batch: TS3DLineBatch;
  X1, Y1, X2, Y2: Integer;
  Z1, Z2: TFixed;
  Color: Byte
);

procedure S3DLineZBatchInit(var Batch: TS3DLineZBatch; const View: TWRect; Capacity: Integer);
procedure S3DLineZBatchClear(var Batch: TS3DLineZBatch);
procedure S3DLineZBatchSortByOctant(var Batch: TS3DLineZBatch);
procedure S3DLineZBatchAddLine(
  var Batch: TS3DLineZBatch;
  X1, Y1, X2, Y2: Integer;
  Z1, Z2: TFixed;
  Color: Byte
);
```

### Notes
- `S3DLineZBatchSortByOctant` groups lines to reduce per-line octant work in the ASM rasterizer.

## Triangle batches + Z buffer

**Unit:** `src/engine/core/s3dras.pas`

```pascal
procedure S3DTriBatchInit(var Batch: TS3DTriBatch; Capacity: Integer);
procedure S3DTriBatchClear(var Batch: TS3DTriBatch);
procedure S3DTriBatchAdd(var Batch: TS3DTriBatch; const Tri: TS3DTri);

procedure S3DZInit(var ZB: TS3DZBuffer; W, H: Integer);
procedure S3DZClear(var ZB: TS3DZBuffer; Value: TFixed);
function S3DZGet(const ZB: TS3DZBuffer; X, Y: Integer): TFixed;
procedure S3DZSet(var ZB: TS3DZBuffer; X, Y: Integer; Z: TFixed);
procedure S3DZFillTri(
  var ZB: TS3DZBuffer;
  const Tri: TS3DTri;
  const P0, P1, P2: TS3DPoint
);
```

### Notes
- `S3DZFillTri` fills a triangle into the Z buffer using edge functions.
- Solid rendering uses Z fill for visibility; wireframe uses line Z checks.
- Gouraud/Phong rendering stores per-vertex data in `TS3DTri` (intensities or normals/positions) for per-pixel shading.
- Textured rendering adds per-vertex UVs and raw texture pointers in `TS3DTri` (see `reference/3d-texture.md`).
