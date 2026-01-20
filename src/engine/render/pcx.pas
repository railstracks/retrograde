unit PCX;

{$MODE OBJFPC}

interface

uses
  Tex2D;

function LoadPCXTexture(
  const Path: String;
  TransparentRGB: Cardinal;
  out Tex: TTexture2D;
  out TransparentIndex: Integer
): Boolean;

implementation

uses
  Classes,
  SysUtils,
  Palette,
  EngLog;

type
  TPCXHeader = packed record
    Manufacturer : Byte;
    Version      : Byte;
    Encoding     : Byte;
    BitsPerPixel : Byte;
    Xmin         : Word;
    Ymin         : Word;
    Xmax         : Word;
    Ymax         : Word;
    HDpi         : Word;
    VDpi         : Word;
    Colormap     : array[0..47] of Byte;
    Reserved     : Byte;
    NPlanes      : Byte;
    BytesPerLine : Word;
    PaletteInfo  : Word;
    HScreenSize  : Word;
    VScreenSize  : Word;
    Filler       : array[0..53] of Byte;
  end;
  TByteArray = array[0..MaxInt - 1] of Byte;
  PByteArray = ^TByteArray;

function DecodeRleRow(fs: TFileStream; var rowBuf: array of Byte; bytesPerLine: Integer): Boolean;
var
  rowCount : Integer;
  b        : Byte;
  val      : Byte;
  run      : Integer;
begin
  rowCount := 0;
  while rowCount < bytesPerLine do
  begin
    if fs.Read(b, 1) <> 1 then
      Exit(False);
    if (b and $C0) = $C0 then
    begin
      run := b and $3F;
      if fs.Read(val, 1) <> 1 then
        Exit(False);
      while (run > 0) and (rowCount < bytesPerLine) do
      begin
        rowBuf[rowCount] := val;
        Inc(rowCount);
        Dec(run);
      end;
    end
    else
    begin
      rowBuf[rowCount] := b;
      Inc(rowCount);
    end;
  end;
  Result := True;
end;

function ClosestVgaIndex(
  const vgaR, vgaG, vgaB: array of Byte;
  r, g, b: Byte
): Byte;
var
  i : Integer;
  dr, dg, db : Integer;
  bestIdx : Integer;
  bestDist : Integer;
  dist : Integer;
begin
  bestIdx := 0;
  bestDist := High(Integer);
  for i := 0 to 255 do
  begin
    dr := Integer(r) - Integer(vgaR[i]);
    dg := Integer(g) - Integer(vgaG[i]);
    db := Integer(b) - Integer(vgaB[i]);
    dist := dr * dr + dg * dg + db * db;
    if dist < bestDist then
    begin
      bestDist := dist;
      bestIdx := i;
      if dist = 0 then
        Break;
    end;
  end;
  Result := Byte(bestIdx);
end;

function LoadPCXTexture(
  const Path: String;
  TransparentRGB: Cardinal;
  out Tex: TTexture2D;
  out TransparentIndex: Integer
): Boolean;
var
  fs        : TFileStream;
  hdr       : TPCXHeader;
  width     : Integer;
  height    : Integer;
  copyW     : Integer;
  rowBuf    : array of Byte;
  rowR      : array of Byte;
  rowG      : array of Byte;
  rowB      : array of Byte;
  y         : Integer;
  palTag    : Byte;
  pal       : array[0..255, 0..2] of Byte;
  map       : array[0..255] of Byte;
  vga6      : TVgaPalette6;
  vgaR      : array[0..255] of Byte;
  vgaG      : array[0..255] of Byte;
  vgaB      : array[0..255] of Byte;
  i, j      : Integer;
  bestIdx   : Integer;
  bestDist  : Integer;
  dr, dg, db: Integer;
  rgb       : Cardinal;
  totalPix  : Integer;
  planeCount : Integer;
  x         : Integer;
  idx       : Byte;
  tFound    : Boolean;
begin
  Tex := nil;
  TransparentIndex := -1;
  Result := False;

  LogMsg('PCX: load ' + Path);
  if not FileExists(Path) then
  begin
    LogMsg('PCX: missing file');
    Exit;
  end;

  fs := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
  try
    if fs.Size < SizeOf(TPCXHeader) + 769 then
    begin
      LogMsg('PCX: file too small');
      Exit;
    end;

    fs.ReadBuffer(hdr, SizeOf(hdr));

    if (hdr.Manufacturer <> $0A) or (hdr.Encoding <> 1) or
       (hdr.BitsPerPixel <> 8) then
    begin
      LogMsg('PCX: unsupported header');
      Exit;
    end;

    width := hdr.Xmax - hdr.Xmin + 1;
    height := hdr.Ymax - hdr.Ymin + 1;
    if (width <= 0) or (height <= 0) then
    begin
      LogMsg('PCX: invalid dimensions');
      Exit;
    end;

    copyW := width;
    if hdr.BytesPerLine < copyW then
      copyW := hdr.BytesPerLine;

    planeCount := hdr.NPlanes;
    Tex := TTexture2D.Create(width, height);

    BuildVgaPalette6(vga6);
    for i := 0 to 255 do
    begin
      vgaR[i] := (Integer(vga6[i][0]) * 255) div 63;
      vgaG[i] := (Integer(vga6[i][1]) * 255) div 63;
      vgaB[i] := (Integer(vga6[i][2]) * 255) div 63;
    end;

    if planeCount = 1 then
    begin
      SetLength(rowBuf, hdr.BytesPerLine);

      for y := 0 to height - 1 do
      begin
        if not DecodeRleRow(fs, rowBuf, hdr.BytesPerLine) then
        begin
          LogMsg('PCX: decode failed');
          Exit;
        end;
        Move(rowBuf[0], PByteArray(Tex.Pixels)^[y * width], copyW);
      end;

      fs.Seek(fs.Size - 769, soFromBeginning);
      fs.ReadBuffer(palTag, 1);
      if palTag <> $0C then
      begin
        LogMsg('PCX: missing palette tag');
        Exit;
      end;

      fs.ReadBuffer(pal, SizeOf(pal));

      for j := 0 to 255 do
      begin
        bestIdx := 0;
        bestDist := High(Integer);
        for i := 0 to 255 do
        begin
          dr := Integer(pal[j][0]) - Integer(vgaR[i]);
          dg := Integer(pal[j][1]) - Integer(vgaG[i]);
          db := Integer(pal[j][2]) - Integer(vgaB[i]);
          if (dr * dr + dg * dg + db * db) < bestDist then
          begin
            bestDist := dr * dr + dg * dg + db * db;
            bestIdx := i;
            if bestDist = 0 then
              Break;
          end;
        end;
        map[j] := Byte(bestIdx);

        rgb := (Cardinal(pal[j][0]) shl 16) or
               (Cardinal(pal[j][1]) shl 8) or
               Cardinal(pal[j][2]);
        if (TransparentRGB <> $FFFFFFFF) and (rgb = TransparentRGB) then
          TransparentIndex := bestIdx;
      end;

      totalPix := width * height;
      for i := 0 to totalPix - 1 do
        PByteArray(Tex.Pixels)^[i] := map[PByteArray(Tex.Pixels)^[i]];

      if (TransparentRGB <> $FFFFFFFF) and (TransparentIndex < 0) then
        LogMsg('PCX: transparent color not found');
    end
    else if planeCount = 3 then
    begin
      SetLength(rowR, hdr.BytesPerLine);
      SetLength(rowG, hdr.BytesPerLine);
      SetLength(rowB, hdr.BytesPerLine);
      tFound := False;

      for y := 0 to height - 1 do
      begin
        if not DecodeRleRow(fs, rowR, hdr.BytesPerLine) then
        begin
          LogMsg('PCX: decode failed (R)');
          Exit;
        end;
        if not DecodeRleRow(fs, rowG, hdr.BytesPerLine) then
        begin
          LogMsg('PCX: decode failed (G)');
          Exit;
        end;
        if not DecodeRleRow(fs, rowB, hdr.BytesPerLine) then
        begin
          LogMsg('PCX: decode failed (B)');
          Exit;
        end;

        for x := 0 to width - 1 do
        begin
          idx := ClosestVgaIndex(vgaR, vgaG, vgaB, rowR[x], rowG[x], rowB[x]);
          PByteArray(Tex.Pixels)^[y * width + x] := idx;
          if (TransparentRGB <> $FFFFFFFF) then
          begin
            rgb := (Cardinal(rowR[x]) shl 16) or
                   (Cardinal(rowG[x]) shl 8) or
                   Cardinal(rowB[x]);
            if rgb = TransparentRGB then
            begin
              TransparentIndex := idx;
              tFound := True;
            end;
          end;
        end;
      end;

      if (TransparentRGB <> $FFFFFFFF) and not tFound then
        LogMsg('PCX: transparent color not found');
    end
    else
    begin
      LogMsg('PCX: unsupported planes=' + IntToStr(planeCount));
      Exit;
    end;

    LogMsg(Format('PCX: loaded %dx%d', [width, height]));
    Result := True;
  finally
    fs.Free;
    if not Result then
      FreeAndNil(Tex);
  end;
end;

end.
