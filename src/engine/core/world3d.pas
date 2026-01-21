unit World3D;

{$MODE OBJFPC}

interface

uses
  Math3D,
  WireMesh;

type
  TWorldObject = record
    Pos  : TVec3;
    Rot  : TVec3;
    Mesh : PWireMesh;
  end;

  TWorld3D = class
  private
    FObjects: array of TWorldObject;
  public
    procedure Clear;
    function AddObject(const Obj: TWorldObject): Integer;
    function Count: Integer;
    function GetObject(Index: Integer): TWorldObject;
    procedure SetObject(Index: Integer; const Obj: TWorldObject);
  end;

implementation

procedure TWorld3D.Clear;
begin
  SetLength(FObjects, 0);
end;

function TWorld3D.AddObject(const Obj: TWorldObject): Integer;
begin
  Result := Length(FObjects);
  SetLength(FObjects, Result + 1);
  FObjects[Result] := Obj;
end;

function TWorld3D.Count: Integer;
begin
  Result := Length(FObjects);
end;

function TWorld3D.GetObject(Index: Integer): TWorldObject;
begin
  if (Index < 0) or (Index >= Length(FObjects)) then
  begin
    FillChar(Result, SizeOf(Result), 0);
    Exit;
  end;
  Result := FObjects[Index];
end;

procedure TWorld3D.SetObject(Index: Integer; const Obj: TWorldObject);
begin
  if (Index < 0) or (Index >= Length(FObjects)) then
    Exit;
  FObjects[Index] := Obj;
end;

end.
