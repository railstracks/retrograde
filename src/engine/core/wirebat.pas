unit WireBat;

{$MODE OBJFPC}

interface

type
  TWRect = record
    X, Y, W, H: Integer;
  end;

  TWireLine = record
    X1, Y1: Integer;
    X2, Y2: Integer;
    Color : Byte;
  end;

  TWireBatch = record
    View  : TWRect;
    Count : Integer;
    Lines : array of TWireLine;
  end;

function WireRect(X, Y, W, H: Integer): TWRect;
procedure WireBatchInit(var Batch: TWireBatch; const View: TWRect; Capacity: Integer);
procedure WireBatchClear(var Batch: TWireBatch);
procedure WireBatchAddLine(
  var Batch: TWireBatch;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);

implementation

function WireRect(X, Y, W, H: Integer): TWRect;
begin
  Result.X := X;
  Result.Y := Y;
  Result.W := W;
  Result.H := H;
end;

procedure WireBatchInit(var Batch: TWireBatch; const View: TWRect; Capacity: Integer);
begin
  Batch.View := View;
  Batch.Count := 0;
  if Capacity < 0 then
    Capacity := 0;
  SetLength(Batch.Lines, Capacity);
end;

procedure WireBatchClear(var Batch: TWireBatch);
begin
  Batch.Count := 0;
end;

procedure WireBatchAddLine(
  var Batch: TWireBatch;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);
var
  idx    : Integer;
  newCap : Integer;
begin
  idx := Batch.Count;
  if idx >= Length(Batch.Lines) then
  begin
    newCap := Length(Batch.Lines);
    if newCap < 8 then
      newCap := 8
    else
      newCap := newCap * 2;
    SetLength(Batch.Lines, newCap);
  end;

  Batch.Lines[idx].X1 := X1;
  Batch.Lines[idx].Y1 := Y1;
  Batch.Lines[idx].X2 := X2;
  Batch.Lines[idx].Y2 := Y2;
  Batch.Lines[idx].Color := Color;
  Batch.Count := idx + 1;
end;

end.
