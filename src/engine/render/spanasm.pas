unit SpanAsm;

{$MODE OBJFPC}
{$ASMMODE INTEL}

interface

uses
  S3DCore;

type
  PTFixed = ^TFixed;
  PCardinal = ^Cardinal;

procedure SpanZFill8(
  dst: PByte;
  zbuf: PTFixed;
  stamp: PCardinal;
  count: Integer;
  zStart, zStep: TFixed;
  color: Byte;
  stampVal: Cardinal;
  clearVal: TFixed
);
procedure SpanZShadeRamp8(
  dst: PByte;
  zbuf: PTFixed;
  stamp: PCardinal;
  count: Integer;
  zStart, zStep: TFixed;
  levelStart, levelStep: TFixed;
  shadeRow: PByte;
  stampVal: Cardinal;
  clearVal: TFixed
);
procedure SpanZBlit8(
  dst: PByte;
  zbuf: PTFixed;
  stamp: PCardinal;
  src: PByte;
  count: Integer;
  zStart, zStep: TFixed;
  stampVal: Cardinal;
  clearVal: TFixed
);

implementation

const
  SHADE_MAX = 15;

{$IFDEF GO32V2}
procedure SpanZFill8(
  dst: PByte;
  zbuf: PTFixed;
  stamp: PCardinal;
  count: Integer;
  zStart, zStep: TFixed;
  color: Byte;
  stampVal: Cardinal;
  clearVal: TFixed
);
assembler;
asm
  mov eax, zStart
  mov edi, zbuf
  mov esi, dst
  mov ebp, stamp
  mov ecx, count
  test ecx, ecx
  jle @done
@loop:
  mov edx, stampVal
  cmp dword ptr [ebp], edx
  je @stamp_ok
  mov dword ptr [ebp], edx
  mov edx, clearVal
  mov dword ptr [edi], edx
@stamp_ok:
  cmp eax, [edi]
  jg @skip
  mov [edi], eax
  mov dl, color
  mov [esi], dl
@skip:
  add edi, 4
  add ebp, 4
  inc esi
  add eax, zStep
  dec ecx
  jnz @loop
@done:
end;
procedure SpanZShadeRamp8(
  dst: PByte;
  zbuf: PTFixed;
  stamp: PCardinal;
  count: Integer;
  zStart, zStep: TFixed;
  levelStart, levelStep: TFixed;
  shadeRow: PByte;
  stampVal: Cardinal;
  clearVal: TFixed
);
assembler;
asm
  mov eax, zStart
  mov ebx, levelStart
  mov edi, dst
  mov esi, zbuf
  mov ebp, stamp
  mov ecx, count
  test ecx, ecx
  jle @done
@loop:
  mov edx, stampVal
  cmp dword ptr [ebp], edx
  je @stamp_ok
  mov dword ptr [ebp], edx
  mov edx, clearVal
  mov dword ptr [esi], edx
@stamp_ok:
  cmp eax, [esi]
  jg @skip
  mov [esi], eax
  mov edx, ebx
  add edx, 32768
  sar edx, 16
  cmp edx, 0
  jge @level_ok_low
  xor edx, edx
@level_ok_low:
  cmp edx, SHADE_MAX
  jle @level_ok_high
  mov edx, SHADE_MAX
@level_ok_high:
  mov dl, [shadeRow + edx]
  mov [edi], dl
@skip:
  add esi, 4
  add ebp, 4
  inc edi
  add eax, zStep
  add ebx, levelStep
  dec ecx
  jnz @loop
@done:
end;
procedure SpanZBlit8(
  dst: PByte;
  zbuf: PTFixed;
  stamp: PCardinal;
  src: PByte;
  count: Integer;
  zStart, zStep: TFixed;
  stampVal: Cardinal;
  clearVal: TFixed
);
assembler;
asm
  mov eax, zStart
  mov edi, zbuf
  mov esi, src
  mov ebp, dst
  mov ebx, stamp
  mov ecx, count
  test ecx, ecx
  jle @done
@loop:
  mov edx, stampVal
  cmp dword ptr [ebx], edx
  je @stamp_ok
  mov dword ptr [ebx], edx
  mov edx, clearVal
  mov dword ptr [edi], edx
@stamp_ok:
  cmp eax, [edi]
  jg @skip
  mov [edi], eax
  mov dl, [esi]
  mov [ebp], dl
@skip:
  add edi, 4
  add ebx, 4
  inc ebp
  inc esi
  add eax, zStep
  dec ecx
  jnz @loop
@done:
end;
{$ELSE}
procedure SpanZFill8(
  dst: PByte;
  zbuf: PTFixed;
  stamp: PCardinal;
  count: Integer;
  zStart, zStep: TFixed;
  color: Byte;
  stampVal: Cardinal;
  clearVal: TFixed
);
var
  i: Integer;
  z: TFixed;
begin
  z := zStart;
  for i := 0 to count - 1 do
  begin
    if stamp^ <> stampVal then
    begin
      stamp^ := stampVal;
      zbuf^ := clearVal;
    end;
    if z <= zbuf^ then
    begin
      zbuf^ := z;
      dst^ := color;
    end;
    Inc(zbuf);
    Inc(dst);
    Inc(stamp);
    z := z + zStep;
  end;
end;
procedure SpanZShadeRamp8(
  dst: PByte;
  zbuf: PTFixed;
  stamp: PCardinal;
  count: Integer;
  zStart, zStep: TFixed;
  levelStart, levelStep: TFixed;
  shadeRow: PByte;
  stampVal: Cardinal;
  clearVal: TFixed
);
var
  i: Integer;
  z: TFixed;
  levelFixed: TFixed;
  level: Integer;
begin
  z := zStart;
  levelFixed := levelStart;
  for i := 0 to count - 1 do
  begin
    if stamp^ <> stampVal then
    begin
      stamp^ := stampVal;
      zbuf^ := clearVal;
    end;
    if z <= zbuf^ then
    begin
      zbuf^ := z;
      level := (Integer(levelFixed) + (1 shl 15)) shr 16;
      if level < 0 then level := 0;
      if level > SHADE_MAX then level := SHADE_MAX;
      dst^ := shadeRow[level];
    end;
    Inc(zbuf);
    Inc(dst);
    Inc(stamp);
    z := z + zStep;
    levelFixed := levelFixed + levelStep;
  end;
end;
procedure SpanZBlit8(
  dst: PByte;
  zbuf: PTFixed;
  stamp: PCardinal;
  src: PByte;
  count: Integer;
  zStart, zStep: TFixed;
  stampVal: Cardinal;
  clearVal: TFixed
);
var
  i: Integer;
  z: TFixed;
begin
  z := zStart;
  for i := 0 to count - 1 do
  begin
    if stamp^ <> stampVal then
    begin
      stamp^ := stampVal;
      zbuf^ := clearVal;
    end;
    if z <= zbuf^ then
    begin
      zbuf^ := z;
      dst^ := src^;
    end;
    Inc(zbuf);
    Inc(dst);
    Inc(stamp);
    Inc(src);
    z := z + zStep;
  end;
end;
{$ENDIF}

end.
