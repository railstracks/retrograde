unit RendW3D;

{$MODE OBJFPC}

interface

uses
  Render,
  S3DBat,
  LineAsm,
  SysUtils;

type
  TWire3DRenderer = class
  public
    procedure Draw(const R: IBasic2DRender; const Batch: TS3DLineZBatch);
  end;

implementation

var
  OrderCache: array of Integer;

procedure TWire3DRenderer.Draw(const R: IBasic2DRender; const Batch: TS3DLineZBatch);
var
  i: Integer;
  surf: TSurfaceDesc;
  rawRender: IRaw2DRender;
  raw: TRawSurface;
  rawPixels: PByte;
  rawStride: Integer;
  base: PByte;
  linePtr: ^TS3DLineZ;
  line: TS3DLineZ;
  counts: array[0..7] of Integer;
  offsets: array[0..8] of Integer;
  cursor: array[0..7] of Integer;
  o, startIdx, endIdx: Integer;
  
  procedure EnsureOrderLen(Needed: Integer);
  begin
    if Length(OrderCache) <> Needed then
      SetLength(OrderCache, Needed);
  end;

begin
  surf := R.Surface;
  if (surf.Width <= 0) or (surf.Height <= 0) then
    Exit;
  if Batch.Count <= 0 then
    Exit;

  if Supports(R, IRaw2DRender, rawRender) then
  begin
    raw := rawRender.RawSurface;
    if (raw.Pixels = nil) or (raw.Width <= 0) or (raw.Height <= 0) then
      Exit;
    rawPixels := raw.Pixels;
    rawStride := raw.Stride;

    if Batch.OctantSorted then
    begin
      base := @Batch.Lines[0];
      for i := 0 to Batch.Count - 1 do
      begin
        linePtr := @PByte(base)[i * SizeOf(TS3DLineZ)];
        FastLine8ClippedOctant(
          rawPixels,
          rawStride,
          raw.Width,
          raw.Height,
          linePtr^.X1,
          linePtr^.Y1,
          linePtr^.X2,
          linePtr^.Y2,
          linePtr^.Color,
          linePtr^.Octant
        );
      end;
    end
    else
    begin
      FillChar(counts, SizeOf(counts), 0);
      for i := 0 to Batch.Count - 1 do
        Inc(counts[Batch.Lines[i].Octant]);

      offsets[0] := 0;
      for o := 0 to 7 do
        offsets[o + 1] := offsets[o] + counts[o];
      for o := 0 to 7 do
        cursor[o] := offsets[o];

      EnsureOrderLen(Batch.Count);
      for i := 0 to Batch.Count - 1 do
      begin
        o := Batch.Lines[i].Octant;
        OrderCache[cursor[o]] := i;
        Inc(cursor[o]);
      end;

      for o := 0 to 7 do
      begin
        startIdx := offsets[o];
        endIdx := offsets[o + 1] - 1;
        for i := startIdx to endIdx do
        begin
          line := Batch.Lines[OrderCache[i]];
          FastLine8ClippedOctant(
            rawPixels,
            rawStride,
            raw.Width,
            raw.Height,
            line.X1,
            line.Y1,
            line.X2,
            line.Y2,
            line.Color,
            line.Octant
          );
        end;
      end;
    end;
    Exit;
  end;

  for i := 0 to Batch.Count - 1 do
  begin
    line := Batch.Lines[i];
    R.Line(line.X1, line.Y1, line.X2, line.Y2, line.Color);
  end;
end;

end.
