unit LineAsm;

{$MODE OBJFPC}
{$ASMMODE intel}

interface

procedure FastLine8(
  Dest: PByte;
  Pitch, Width, Height: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);

procedure FastLine8Clipped(
  Dest: PByte;
  Pitch, Width, Height: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);

procedure FastLine8Raw(
  Dest: PByte;
  Pitch: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);

procedure FastLine8ClippedOctant(
  Dest: PByte;
  Pitch, Width, Height: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte;
  Octant: Byte
);

implementation

procedure FastLine8Pas(
  Dest: PByte;
  Pitch, Width, Height: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);
var
  dx, dy, sx, sy, err, e2: Integer;
  off: PtrUInt;
begin
  if Dest = nil then
    Exit;

  dx := Abs(X2 - X1);
  dy := Abs(Y2 - Y1);

  if X1 < X2 then sx := 1 else sx := -1;
  if Y1 < Y2 then sy := 1 else sy := -1;

  err := dx - dy;

  while True do
  begin
    if (X1 >= 0) and (X1 < Width) and (Y1 >= 0) and (Y1 < Height) then
    begin
      off := PtrUInt(Y1 * Pitch + X1);
      PByte(PtrUInt(Dest) + off)^ := Color;
    end;

    if (X1 = X2) and (Y1 = Y2) then
      Break;

    e2 := err shl 1;

    if e2 > -dy then
    begin
      err := err - dy;
      X1 := X1 + sx;
    end;

    if e2 < dx then
    begin
      err := err + dx;
      Y1 := Y1 + sy;
    end;
  end;
end;

procedure FastLine8RawPas(
  Dest: PByte;
  Pitch: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);
var
  dx, dy, sx, sy, err, e2: Integer;
  off: PtrUInt;
begin
  if Dest = nil then
    Exit;

  dx := Abs(X2 - X1);
  dy := Abs(Y2 - Y1);

  if X1 < X2 then sx := 1 else sx := -1;
  if Y1 < Y2 then sy := 1 else sy := -1;

  err := dx - dy;

  while True do
  begin
    off := PtrUInt(Y1 * Pitch + X1);
    PByte(PtrUInt(Dest) + off)^ := Color;

    if (X1 = X2) and (Y1 = Y2) then
      Break;

    e2 := err shl 1;

    if e2 > -dy then
    begin
      err := err - dy;
      X1 := X1 + sx;
    end;

    if e2 < dx then
    begin
      err := err + dx;
      Y1 := Y1 + sy;
    end;
  end;
end;

const
  CLIP_LEFT   = 1;
  CLIP_RIGHT  = 2;
  CLIP_BOTTOM = 4;
  CLIP_TOP    = 8;

function ClipCode(X, Y, XMin, XMax, YMin, YMax: Integer): Integer;
begin
  Result := 0;
  if X < XMin then Result := Result or CLIP_LEFT;
  if X > XMax then Result := Result or CLIP_RIGHT;
  if Y < YMin then Result := Result or CLIP_BOTTOM;
  if Y > YMax then Result := Result or CLIP_TOP;
end;

function ClipLine(var X1, Y1, X2, Y2: Integer; W, H: Integer): Boolean;
var
  code1, code2, codeOut: Integer;
  x, y: Integer;
  xMin, xMax, yMin, yMax: Integer;
  dx, dy: Integer;
begin
  Result := False;
  if (W <= 0) or (H <= 0) then
    Exit;

  xMin := 0;
  yMin := 0;
  xMax := W - 1;
  yMax := H - 1;

  code1 := ClipCode(X1, Y1, xMin, xMax, yMin, yMax);
  code2 := ClipCode(X2, Y2, xMin, xMax, yMin, yMax);

  dx := X2 - X1;
  dy := Y2 - Y1;

  while True do
  begin
    if (code1 or code2) = 0 then
    begin
      Result := True;
      Exit;
    end;

    if (code1 and code2) <> 0 then
      Exit;

    if code1 <> 0 then
      codeOut := code1
    else
      codeOut := code2;

    if (codeOut and CLIP_TOP) <> 0 then
    begin
      x := X1 + (Int64(dx) * (yMax - Y1)) div dy;
      y := yMax;
    end
    else if (codeOut and CLIP_BOTTOM) <> 0 then
    begin
      x := X1 + (Int64(dx) * (yMin - Y1)) div dy;
      y := yMin;
    end
    else if (codeOut and CLIP_RIGHT) <> 0 then
    begin
      y := Y1 + (Int64(dy) * (xMax - X1)) div dx;
      x := xMax;
    end
    else
    begin
      y := Y1 + (Int64(dy) * (xMin - X1)) div dx;
      x := xMin;
    end;

    if codeOut = code1 then
    begin
      X1 := x;
      Y1 := y;
      code1 := ClipCode(X1, Y1, xMin, xMax, yMin, yMax);
      dx := X2 - X1;
      dy := Y2 - Y1;
    end
    else
    begin
      X2 := x;
      Y2 := y;
      code2 := ClipCode(X2, Y2, xMin, xMax, yMin, yMax);
      dx := X2 - X1;
      dy := Y2 - Y1;
    end;
  end;
end;

{$IFDEF GO32V2}
procedure FastLine8Raw(
  Dest: PByte;
  Pitch: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);
var
  dXVal, dYVal: Integer;
  sXVal, sYVal: Integer;
  errVal: Integer;
begin
  if Dest = nil then
    Exit;

  dXVal := Abs(X2 - X1);
  dYVal := Abs(Y2 - Y1);
  if X1 < X2 then sXVal := 1 else sXVal := -1;
  if Y1 < Y2 then sYVal := 1 else sYVal := -1;
  errVal := dXVal - dYVal;

  asm
    push ebx
    push esi
    push edi

    mov eax, X1
    mov ebx, Y1
    mov edx, errVal

  @@loop:
    mov esi, ebx
    imul esi, Pitch
    add esi, eax
    mov edi, Dest
    add edi, esi
    mov cl, Color
    mov [edi], cl

    cmp eax, X2
    jne @@cont
    cmp ebx, Y2
    je @@done

  @@cont:
    mov esi, edx
    add esi, esi

    mov edi, dYVal
    neg edi
    cmp esi, edi
    jle @@noX
    sub edx, dYVal
    add eax, sXVal

  @@noX:
    cmp esi, dXVal
    jge @@noY
    add edx, dXVal
    add ebx, sYVal

  @@noY:
    jmp @@loop

  @@done:
    pop edi
    pop esi
    pop ebx
  end;
end;

procedure FastLine8RawOctant(
  Dest: PByte;
  Pitch: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte;
  Octant: Byte
);
var
  dxVal, dyVal: Integer;
  countVal: Integer;
  errVal: Integer;
  majorVal: Integer;
  minorVal: Integer;
begin
  if Dest = nil then
    Exit;

  dxVal := Abs(X2 - X1);
  dyVal := Abs(Y2 - Y1);
  case Octant of
    0: begin
      countVal := dxVal;
      majorVal := dxVal;
      minorVal := dyVal;
      errVal := dxVal shr 1;
      asm
        push ebx
        push esi
        push edi
        mov eax, X1
        mov ebx, Y1
        mov edx, errVal
        mov edi, countVal
        mov cl, Color

      @@loop0:
        mov esi, ebx
        imul esi, Pitch
        add esi, eax
        add esi, Dest
        mov [esi], cl

        cmp edi, 0
        je @@done0

        sub edx, minorVal
        jge @@no_y0
        inc ebx
        add edx, majorVal
      @@no_y0:
        inc eax
        dec edi
        jmp @@loop0

      @@done0:
        pop edi
        pop esi
        pop ebx
      end;
    end;
    7: begin
      countVal := dxVal;
      majorVal := dxVal;
      minorVal := dyVal;
      errVal := dxVal shr 1;
      asm
        push ebx
        push esi
        push edi
        mov eax, X1
        mov ebx, Y1
        mov edx, errVal
        mov edi, countVal
        mov cl, Color

      @@loop7:
        mov esi, ebx
        imul esi, Pitch
        add esi, eax
        add esi, Dest
        mov [esi], cl

        cmp edi, 0
        je @@done7

        sub edx, minorVal
        jge @@no_y7
        dec ebx
        add edx, majorVal
      @@no_y7:
        inc eax
        dec edi
        jmp @@loop7

      @@done7:
        pop edi
        pop esi
        pop ebx
      end;
    end;
    3: begin
      countVal := dxVal;
      majorVal := dxVal;
      minorVal := dyVal;
      errVal := dxVal shr 1;
      asm
        push ebx
        push esi
        push edi
        mov eax, X1
        mov ebx, Y1
        mov edx, errVal
        mov edi, countVal
        mov cl, Color

      @@loop3:
        mov esi, ebx
        imul esi, Pitch
        add esi, eax
        add esi, Dest
        mov [esi], cl

        cmp edi, 0
        je @@done3

        sub edx, minorVal
        jge @@no_y3
        inc ebx
        add edx, majorVal
      @@no_y3:
        dec eax
        dec edi
        jmp @@loop3

      @@done3:
        pop edi
        pop esi
        pop ebx
      end;
    end;
    4: begin
      countVal := dxVal;
      majorVal := dxVal;
      minorVal := dyVal;
      errVal := dxVal shr 1;
      asm
        push ebx
        push esi
        push edi
        mov eax, X1
        mov ebx, Y1
        mov edx, errVal
        mov edi, countVal
        mov cl, Color

      @@loop4:
        mov esi, ebx
        imul esi, Pitch
        add esi, eax
        add esi, Dest
        mov [esi], cl

        cmp edi, 0
        je @@done4

        sub edx, minorVal
        jge @@no_y4
        dec ebx
        add edx, majorVal
      @@no_y4:
        dec eax
        dec edi
        jmp @@loop4

      @@done4:
        pop edi
        pop esi
        pop ebx
      end;
    end;
    1: begin
      countVal := dyVal;
      majorVal := dyVal;
      minorVal := dxVal;
      errVal := dyVal shr 1;
      asm
        push ebx
        push esi
        push edi
        mov eax, X1
        mov ebx, Y1
        mov edx, errVal
        mov edi, countVal
        mov cl, Color

      @@loop1:
        mov esi, ebx
        imul esi, Pitch
        add esi, eax
        add esi, Dest
        mov [esi], cl

        cmp edi, 0
        je @@done1

        sub edx, minorVal
        jge @@no_x1
        inc eax
        add edx, majorVal
      @@no_x1:
        inc ebx
        dec edi
        jmp @@loop1

      @@done1:
        pop edi
        pop esi
        pop ebx
      end;
    end;
    2: begin
      countVal := dyVal;
      majorVal := dyVal;
      minorVal := dxVal;
      errVal := dyVal shr 1;
      asm
        push ebx
        push esi
        push edi
        mov eax, X1
        mov ebx, Y1
        mov edx, errVal
        mov edi, countVal
        mov cl, Color

      @@loop2:
        mov esi, ebx
        imul esi, Pitch
        add esi, eax
        add esi, Dest
        mov [esi], cl

        cmp edi, 0
        je @@done2

        sub edx, minorVal
        jge @@no_x2
        dec eax
        add edx, majorVal
      @@no_x2:
        inc ebx
        dec edi
        jmp @@loop2

      @@done2:
        pop edi
        pop esi
        pop ebx
      end;
    end;
    5: begin
      countVal := dyVal;
      majorVal := dyVal;
      minorVal := dxVal;
      errVal := dyVal shr 1;
      asm
        push ebx
        push esi
        push edi
        mov eax, X1
        mov ebx, Y1
        mov edx, errVal
        mov edi, countVal
        mov cl, Color

      @@loop5:
        mov esi, ebx
        imul esi, Pitch
        add esi, eax
        add esi, Dest
        mov [esi], cl

        cmp edi, 0
        je @@done5

        sub edx, minorVal
        jge @@no_x5
        dec eax
        add edx, majorVal
      @@no_x5:
        dec ebx
        dec edi
        jmp @@loop5

      @@done5:
        pop edi
        pop esi
        pop ebx
      end;
    end;
    6: begin
      countVal := dyVal;
      majorVal := dyVal;
      minorVal := dxVal;
      errVal := dyVal shr 1;
      asm
        push ebx
        push esi
        push edi
        mov eax, X1
        mov ebx, Y1
        mov edx, errVal
        mov edi, countVal
        mov cl, Color

      @@loop6:
        mov esi, ebx
        imul esi, Pitch
        add esi, eax
        add esi, Dest
        mov [esi], cl

        cmp edi, 0
        je @@done6

        sub edx, minorVal
        jge @@no_x6
        inc eax
        add edx, majorVal
      @@no_x6:
        dec ebx
        dec edi
        jmp @@loop6

      @@done6:
        pop edi
        pop esi
        pop ebx
      end;
    end;
  else
    FastLine8Raw(Dest, Pitch, X1, Y1, X2, Y2, Color);
  end;
end;

procedure FastLine8(
  Dest: PByte;
  Pitch, Width, Height: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);
var
  dXVal, dYVal: Integer;
  sXVal, sYVal: Integer;
  errVal: Integer;
begin
  if Dest = nil then
    Exit;

  dXVal := Abs(X2 - X1);
  dYVal := Abs(Y2 - Y1);
  if X1 < X2 then sXVal := 1 else sXVal := -1;
  if Y1 < Y2 then sYVal := 1 else sYVal := -1;
  errVal := dXVal - dYVal;

  asm
    push ebx
    push esi
    push edi

    mov eax, X1
    mov ebx, Y1
    mov edx, errVal

  @@loop:
    cmp eax, 0
    jl @@skip
    cmp eax, Width
    jge @@skip
    cmp ebx, 0
    jl @@skip
    cmp ebx, Height
    jge @@skip

    mov esi, ebx
    imul esi, Pitch
    add esi, eax
    mov edi, Dest
    add edi, esi
    mov cl, Color
    mov [edi], cl

  @@skip:
    cmp eax, X2
    jne @@cont
    cmp ebx, Y2
    je @@done

  @@cont:
    mov esi, edx
    add esi, esi

    mov edi, dYVal
    neg edi
    cmp esi, edi
    jle @@noX
    sub edx, dYVal
    add eax, sXVal

  @@noX:
    cmp esi, dXVal
    jge @@noY
    add edx, dXVal
    add ebx, sYVal

  @@noY:
    jmp @@loop

  @@done:
    pop edi
    pop esi
    pop ebx
  end;
end;
{$ELSE}
procedure FastLine8RawOctant(
  Dest: PByte;
  Pitch: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte;
  Octant: Byte
);
begin
  FastLine8RawPas(Dest, Pitch, X1, Y1, X2, Y2, Color);
end;

procedure FastLine8Raw(
  Dest: PByte;
  Pitch: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);
begin
  FastLine8RawPas(Dest, Pitch, X1, Y1, X2, Y2, Color);
end;

procedure FastLine8(
  Dest: PByte;
  Pitch, Width, Height: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);
begin
  FastLine8Pas(Dest, Pitch, Width, Height, X1, Y1, X2, Y2, Color);
end;
{$ENDIF}

procedure FastLine8Clipped(
  Dest: PByte;
  Pitch, Width, Height: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte
);
var
  cx1, cy1, cx2, cy2: Integer;
begin
  cx1 := X1;
  cy1 := Y1;
  cx2 := X2;
  cy2 := Y2;

  if not ClipLine(cx1, cy1, cx2, cy2, Width, Height) then
    Exit;

  FastLine8Raw(Dest, Pitch, cx1, cy1, cx2, cy2, Color);
end;

procedure FastLine8ClippedOctant(
  Dest: PByte;
  Pitch, Width, Height: Integer;
  X1, Y1, X2, Y2: Integer;
  Color: Byte;
  Octant: Byte
);
var
  cx1, cy1, cx2, cy2: Integer;
  dx, dy: Integer;
  adx, ady: Integer;

  function LineOctant(XA, YA, XB, YB: Integer): Byte;
  begin
    dx := XB - XA;
    dy := YB - YA;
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
  cx1 := X1;
  cy1 := Y1;
  cx2 := X2;
  cy2 := Y2;

  if not ClipLine(cx1, cy1, cx2, cy2, Width, Height) then
    Exit;

  Octant := LineOctant(cx1, cy1, cx2, cy2);
  FastLine8RawOctant(Dest, Pitch, cx1, cy1, cx2, cy2, Color, Octant);
end;

end.
