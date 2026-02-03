unit S3Shade;

{$MODE OBJFPC}

interface

uses
  S3DCore,
  S3DWorld;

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

implementation

end.
