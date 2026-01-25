# Tutorial: Wireframe 3D

## Goal

Render a rotating wireframe mesh using the s3d stack.

## Key APIs

- `TS3DWorld`, `TS3DObject` in `S3DWorld`
- `S3DMeshInitCube` in `S3DMesh`
- `BuildWireBatch` in `S3DWF`
- `TWire3DRenderer` in `RendW3D`

## Example

```pascal
var
  World: TS3DWorld;
  Cam  : TCamera3D;
  Mesh : TS3DMesh;
  Obj  : TS3DObject;
  Batch: TS3DLineBatch;
  R3D  : TWire3DRenderer;
begin
  World := TS3DWorld.Create;
  Cam := TCamera3D.Create;
  R3D := TWire3DRenderer.Create;

  S3DMeshInitCube(Mesh, FixedFromInt(200), 14);
  Obj.Pos := Vec3(0, 0, FixedFromInt(600));
  Obj.Rot := Vec3(0, 0, 0);
  Obj.Mesh := @Mesh;
  World.AddObject(Obj);

  S3DLineBatchInit(Batch, S3DRect(0, 0, 0, 0), 64);
  Cam.Viewport := S3DRect(0, 0, 640, 480);

  BuildWireBatch(Cam, World, Batch);
  R3D.Draw(R, Batch);
end;
```

## Notes

- The wireframe pipeline uses Basic2D line drawing under the hood.
- The s3d units are fixed-point for predictable behavior on DOS.

