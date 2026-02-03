# 3D Meshes

**Unit:** `src/engine/core/s3dmesh.pas`

## Mesh builders

```pascal
procedure S3DMeshInitCube(var Mesh: TS3DMesh; Size: TFixed; Color: Byte);
procedure S3DMeshInitSphere(var Mesh: TS3DMesh; Size: TFixed; Color: Byte);
```

### Descriptions
- **S3DMeshInitCube**: Builds a cube mesh centered at the origin.
- **S3DMeshInitSphere**: Builds a coarse sphere mesh centered at the origin.
- **Size** is in fixed-point units.
- **Color** is the base palette index for faces (shaders may adjust it).

## Mesh utilities

```pascal
procedure S3DMeshBuildFaceNormals(var Mesh: TS3DMesh);
procedure S3DMeshBuildEdgeFaces(var Mesh: TS3DMesh);
procedure S3DMeshBounds(const Mesh: TS3DMesh; out Bounds: TAABB);
```

### Descriptions
- **S3DMeshBuildFaceNormals**: Generates per-face normals (normalized).
- **S3DMeshBuildEdgeFaces**: Generates edge adjacency info for wireframe culling.
- **S3DMeshBounds**: Computes AABB of mesh vertices.
