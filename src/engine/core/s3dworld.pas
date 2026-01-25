unit S3DWorld;

{$MODE OBJFPC}

interface

uses
  S3DCore,
  S3DMesh;

type
  TS3DObject = record
    Pos  : TVec3;
    Rot  : TVec3;
    Mesh : PS3DMesh;
  end;

  TS3DWorld = class
  private
    FObjects: array of TS3DObject;
  public
    procedure Clear;
    function AddObject(const Obj: TS3DObject): Integer;
    function Count: Integer;
    function GetObject(Index: Integer): TS3DObject;
    procedure SetObject(Index: Integer; const Obj: TS3DObject);
  end;

implementation

procedure TS3DWorld.Clear;
begin
  SetLength(FObjects, 0);
end;

function TS3DWorld.AddObject(const Obj: TS3DObject): Integer;
begin
  Result := Length(FObjects);
  SetLength(FObjects, Result + 1);
  FObjects[Result] := Obj;
end;

function TS3DWorld.Count: Integer;
begin
  Result := Length(FObjects);
end;

function TS3DWorld.GetObject(Index: Integer): TS3DObject;
begin
  if (Index < 0) or (Index >= Length(FObjects)) then
  begin
    FillChar(Result, SizeOf(Result), 0);
    Exit;
  end;
  Result := FObjects[Index];
end;

procedure TS3DWorld.SetObject(Index: Integer; const Obj: TS3DObject);
begin
  if (Index < 0) or (Index >= Length(FObjects)) then
    Exit;
  FObjects[Index] := Obj;
end;

end.
