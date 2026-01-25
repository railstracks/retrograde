unit S3DBat;

{$MODE OBJFPC}

interface

uses
  S3DCore;

type
  TS3DLine = record
    X1, Y1: Integer;
    X2, Y2: Integer;
    Color : Byte;
    Octant: Byte;
  end;

  TS3DLineBatch = record
    View  : TWRect;
    Count : Integer;
    Lines : array of TS3DLine;
  end;

  TS3DLineZ = record
    X1, Y1: Integer;
    X2, Y2: Integer;
    Z1, Z2: TFixed;
    Color : Byte;
    Octant: Byte;
  end;

  TS3DLineZBatch = record
    View  : TWRect;
    Count : Integer;
    Lines : array of TS3DLineZ;
    OctantSorted: Boolean;
  end;

procedure S3DLineBatchInit(var Batch: TS3DLineBatch; const View: TWRect; Capacity: Integer);
procedure S3DLineBatchClear(var Batch: TS3DLineBatch);
procedure S3DLineBatchAddLine(
  var Batch: TS3DLineBatch;
  X1, Y1, X2, Y2: Integer;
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

implementation

procedure S3DLineBatchInit(var Batch: TS3DLineBatch; const View: TWRect; Capacity: Integer);
begin
  Batch.View := View;
  Batch.Count := 0;
  if Capacity < 0 then
    Capacity := 0;
  SetLength(Batch.Lines, Capacity);
end;

procedure S3DLineBatchClear(var Batch: TS3DLineBatch);
begin
  Batch.Count := 0;
end;

procedure S3DLineBatchAddLine(
  var Batch: TS3DLineBatch;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);
var
  idx    : Integer;
  newCap : Integer;
  dx, dy : Integer;
  adx, ady: Integer;
  oct    : Byte;

  function LineOctant: Byte;
  begin
    dx := X2 - X1;
    dy := Y2 - Y1;
    if dx < 0 then adx := -dx else adx := dx;
    if dy < 0 then ady := -dy else ady := dy;
    if adx >= ady then
    begin
      if dx >= 0 then
      begin
        if dy >= 0 then Result := 0 else Result := 7;
      end
      else
      begin
        if dy >= 0 then Result := 3 else Result := 4;
      end;
    end
    else
    begin
      if dy >= 0 then
      begin
        if dx >= 0 then Result := 1 else Result := 2;
      end
      else
      begin
        if dx >= 0 then Result := 6 else Result := 5;
      end;
    end;
  end;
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
  oct := LineOctant;
  Batch.Lines[idx].Octant := oct;
  Batch.Count := idx + 1;
end;

procedure S3DLineZBatchInit(var Batch: TS3DLineZBatch; const View: TWRect; Capacity: Integer);
begin
  Batch.View := View;
  Batch.Count := 0;
  Batch.OctantSorted := False;
  if Capacity < 0 then
    Capacity := 0;
  SetLength(Batch.Lines, Capacity);
end;

procedure S3DLineZBatchClear(var Batch: TS3DLineZBatch);
begin
  Batch.Count := 0;
  Batch.OctantSorted := False;
end;

procedure S3DLineZBatchSortByOctant(var Batch: TS3DLineZBatch);
var
  counts: array[0..7] of Integer;
  offsets: array[0..8] of Integer;
  cursor: array[0..7] of Integer;
  i, o, startIdx, endIdx: Integer;
  tmp: array of TS3DLineZ;
begin
  if Batch.Count <= 1 then
  begin
    Batch.OctantSorted := True;
    Exit;
  end;

  FillChar(counts, SizeOf(counts), 0);
  for i := 0 to Batch.Count - 1 do
    Inc(counts[Batch.Lines[i].Octant]);

  offsets[0] := 0;
  for o := 0 to 7 do
    offsets[o + 1] := offsets[o] + counts[o];
  for o := 0 to 7 do
    cursor[o] := offsets[o];

  SetLength(tmp, Batch.Count);
  for i := 0 to Batch.Count - 1 do
  begin
    o := Batch.Lines[i].Octant;
    tmp[cursor[o]] := Batch.Lines[i];
    Inc(cursor[o]);
  end;

  for o := 0 to 7 do
  begin
    startIdx := offsets[o];
    endIdx := offsets[o + 1] - 1;
    for i := startIdx to endIdx do
      Batch.Lines[i] := tmp[i];
  end;

  Batch.OctantSorted := True;
end;

procedure S3DLineZBatchAddLine(
  var Batch: TS3DLineZBatch;
  X1, Y1, X2, Y2: Integer;
  Z1, Z2: TFixed;
  Color: Byte
);
var
  idx    : Integer;
  newCap : Integer;
  dx, dy : Integer;
  adx, ady: Integer;
  oct    : Byte;

  function LineOctant: Byte;
  begin
    dx := X2 - X1;
    dy := Y2 - Y1;
    if dx < 0 then adx := -dx else adx := dx;
    if dy < 0 then ady := -dy else ady := dy;
    if adx >= ady then
    begin
      if dx >= 0 then
      begin
        if dy >= 0 then Result := 0 else Result := 7;
      end
      else
      begin
        if dy >= 0 then Result := 3 else Result := 4;
      end;
    end
    else
    begin
      if dy >= 0 then
      begin
        if dx >= 0 then Result := 1 else Result := 2;
      end
      else
      begin
        if dx >= 0 then Result := 6 else Result := 5;
      end;
    end;
  end;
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
  Batch.Lines[idx].Z1 := Z1;
  Batch.Lines[idx].Z2 := Z2;
  Batch.Lines[idx].Color := Color;
  oct := LineOctant;
  Batch.Lines[idx].Octant := oct;
  Batch.Count := idx + 1;
end;

end.
