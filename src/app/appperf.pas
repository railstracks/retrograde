unit AppPerf;

{$MODE OBJFPC}

interface

uses
  InpState,
  Render;

procedure PerfInit;
procedure PerfSetEnabled(Enabled: Boolean);
procedure PerfHandleInput(const Input: TInpState);

procedure PerfFrameStart;
procedure PerfMarkInput;
procedure PerfMarkUpdate;
procedure PerfMarkRender;
procedure PerfMarkBuild;
procedure PerfMarkRasterStart;
procedure PerfMarkRasterEnd;
procedure PerfMarkPresentStart;
procedure PerfMarkPresentEnd;
procedure PerfMarkZClearStart;
procedure PerfMarkZClearEnd;
procedure PerfFrameEnd;

procedure PerfDraw(const R: IBasic2DRender);

implementation

uses
  SysUtils,
  ScrMgr
  {$IFDEF GO32V2}
  , Dos,
  Go32
  {$ENDIF}
  ;

const
  PIT_FREQ = 1193182; { Hz }
  BIOS_TICK_US = 54925; { 65536 / PIT_FREQ * 1e6 }

const
  FONT_W = 3;
  FONT_H = 5;
  SCALE  = 2;

  PERF_HUD = True;
  FPS_SAMPLE_FRAMES = 30;

type
  TGlyph = array[0..FONT_H - 1] of Byte;

const
  GLYPH_0 : TGlyph = (7, 5, 5, 5, 7);
  GLYPH_1 : TGlyph = (2, 6, 2, 2, 7);
  GLYPH_2 : TGlyph = (7, 1, 7, 4, 7);
  GLYPH_3 : TGlyph = (7, 1, 7, 1, 7);
  GLYPH_4 : TGlyph = (5, 5, 7, 1, 1);
  GLYPH_5 : TGlyph = (7, 4, 7, 1, 7);
  GLYPH_6 : TGlyph = (7, 4, 7, 5, 7);
  GLYPH_7 : TGlyph = (7, 1, 2, 2, 2);
  GLYPH_8 : TGlyph = (7, 5, 7, 5, 7);
  GLYPH_9 : TGlyph = (7, 5, 7, 1, 7);
  GLYPH_A : TGlyph = (2, 5, 7, 5, 5);
  GLYPH_B : TGlyph = (6, 5, 6, 5, 6);
  GLYPH_C : TGlyph = (3, 4, 4, 4, 3);
  GLYPH_F : TGlyph = (7, 4, 6, 4, 4);
  GLYPH_P : TGlyph = (7, 5, 7, 4, 4);
  GLYPH_S : TGlyph = (7, 4, 7, 1, 7);
  GLYPH_I : TGlyph = (7, 2, 2, 2, 7);
  GLYPH_N : TGlyph = (5, 7, 7, 7, 5);
  GLYPH_U : TGlyph = (5, 5, 5, 5, 7);
  GLYPH_R : TGlyph = (7, 5, 7, 5, 5);
  GLYPH_D : TGlyph = (6, 5, 5, 5, 6);
  GLYPH_L : TGlyph = (4, 4, 4, 4, 7);
  GLYPH_T : TGlyph = (7, 2, 2, 2, 2);
  GLYPH_O : TGlyph = (7, 5, 5, 5, 7);
  GLYPH_Z : TGlyph = (7, 1, 2, 4, 7);
  GLYPH_SPACE : TGlyph = (0, 0, 0, 0, 0);

var
  PerfEnabled : Boolean = True;
  PerfTogglePrev : Boolean = False;

  FrameStartTick : QWord = 0; { microseconds }
  InputTick      : QWord = 0;
  UpdateTick     : QWord = 0;
  RenderTick     : QWord = 0;
  FrameEndTick   : QWord = 0;
  SoundStartTick : QWord = 0;
  BuildTick      : QWord = 0;
  RasterStartTick: QWord = 0;
  RasterEndTick  : QWord = 0;
  PresentStartTick: QWord = 0;
  PresentEndTick  : QWord = 0;
  ZClearStartTick : QWord = 0;
  ZClearEndTick   : QWord = 0;

  LastInputMs  : Integer = 0;
  LastUpdateMs : Integer = 0;
  LastRenderMs : Integer = 0;
  LastSleepMs  : Integer = 0;
  LastTotalMs  : Integer = 0;
  LastFps      : Integer = 0;
  LastSoundMs  : Integer = 0;
  LastBuildMs  : Integer = 0;
  LastRasterMs : Integer = 0;
  LastPresentMs: Integer = 0;
  LastZClearMs : Integer = 0;

  FpsAccumUs     : QWord = 0;
  FpsAccumFrames : Integer = 0;

procedure PerfSoundStart; forward;
procedure PerfSoundEnd; forward;

function GetPerfTimeUs: QWord;
{$IFDEF GO32V2}
var
  ticks1 : LongWord;
  ticks2 : LongWord;
  pit    : Word;
  sub    : LongWord;

  function ReadBiosTicks: LongWord;
  begin
    dosmemget($40, $6C, Result, SizeOf(Result));
  end;

  function ReadPitCounter: Word;
  var
    lo, hi: Byte;
  begin
    Port[$43] := $00; { latch channel 0 }
    lo := Port[$40];
    hi := Port[$40];
    Result := Word(lo) or (Word(hi) shl 8);
  end;
begin
  repeat
    ticks1 := ReadBiosTicks;
    pit := ReadPitCounter;
    ticks2 := ReadBiosTicks;
  until ticks1 = ticks2;

  sub := 65536 - pit;
  Result := QWord(ticks1) * BIOS_TICK_US +
    (QWord(sub) * 1000000) div PIT_FREQ;
end;
{$ELSE}
begin
  Result := QWord(GetTickCount64) * 1000;
end;
{$ENDIF}

procedure PerfInit;
begin
  PerfSetEnabled(True);
end;

procedure PerfSetEnabled(Enabled: Boolean);
begin
  PerfEnabled := Enabled;
  if PERF_HUD then
  begin
    if Enabled then
      SetBasic2DOverlay(@PerfDraw)
    else
      SetBasic2DOverlay(nil);
  end;

  if Enabled then
    SetSoundUpdateHooks(@PerfSoundStart, @PerfSoundEnd)
  else
    SetSoundUpdateHooks(nil, nil);

  if Enabled then
    SetPresentHooks(@PerfMarkPresentStart, @PerfMarkPresentEnd)
  else
    SetPresentHooks(nil, nil);

  if Enabled then
    SetZClearHooks(@PerfMarkZClearStart, @PerfMarkZClearEnd)
  else
    SetZClearHooks(nil, nil);

  if Enabled then
  begin
    FpsAccumUs := 0;
    FpsAccumFrames := 0;
    LastFps := 0;
    LastSoundMs := 0;
    LastBuildMs := 0;
    LastRasterMs := 0;
    LastPresentMs := 0;
    LastZClearMs := 0;
  end;
end;

procedure PerfHandleInput(const Input: TInpState);
var
  pressed: Boolean;
begin
  pressed := Input.Buttons[BTN_F9].Pressed;
  if pressed and not PerfTogglePrev then
    PerfSetEnabled(not PerfEnabled);
  PerfTogglePrev := pressed;
end;

procedure PerfSoundStart;
begin
  if not PerfEnabled then
    Exit;
  SoundStartTick := GetPerfTimeUs;
end;

procedure PerfSoundEnd;
var
  endTick: QWord;
begin
  if not PerfEnabled then
    Exit;
  endTick := GetPerfTimeUs;
  LastSoundMs := Integer((endTick - SoundStartTick + 500) div 1000);
end;

procedure PerfFrameStart;
begin
  if not PerfEnabled then
    Exit;
  FrameStartTick := GetPerfTimeUs;
  InputTick := FrameStartTick;
  UpdateTick := FrameStartTick;
  RenderTick := FrameStartTick;
  BuildTick := FrameStartTick;
  RasterStartTick := FrameStartTick;
  RasterEndTick := FrameStartTick;
  PresentStartTick := FrameStartTick;
  PresentEndTick := FrameStartTick;
  ZClearStartTick := FrameStartTick;
  ZClearEndTick := FrameStartTick;
end;

procedure PerfMarkInput;
begin
  if not PerfEnabled then
    Exit;
  InputTick := GetPerfTimeUs;
end;

procedure PerfMarkUpdate;
begin
  if not PerfEnabled then
    Exit;
  UpdateTick := GetPerfTimeUs;
end;

procedure PerfMarkRender;
begin
  if not PerfEnabled then
    Exit;
  RenderTick := GetPerfTimeUs;
end;

procedure PerfMarkBuild;
begin
  if not PerfEnabled then
    Exit;
  BuildTick := GetPerfTimeUs;
end;

procedure PerfMarkRasterStart;
begin
  if not PerfEnabled then
    Exit;
  RasterStartTick := GetPerfTimeUs;
end;

procedure PerfMarkRasterEnd;
begin
  if not PerfEnabled then
    Exit;
  RasterEndTick := GetPerfTimeUs;
end;

procedure PerfMarkPresentStart;
begin
  if not PerfEnabled then
    Exit;
  PresentStartTick := GetPerfTimeUs;
end;

procedure PerfMarkPresentEnd;
begin
  if not PerfEnabled then
    Exit;
  PresentEndTick := GetPerfTimeUs;
end;

procedure PerfMarkZClearStart;
begin
  if not PerfEnabled then
    Exit;
  ZClearStartTick := GetPerfTimeUs;
end;

procedure PerfMarkZClearEnd;
begin
  if not PerfEnabled then
    Exit;
  ZClearEndTick := GetPerfTimeUs;
end;

procedure PerfFrameEnd;
var
  totalUs : QWord;
begin
  if not PerfEnabled then
    Exit;
  FrameEndTick := GetPerfTimeUs;

  LastInputMs := Integer((InputTick - FrameStartTick + 500) div 1000);
  LastUpdateMs := Integer((UpdateTick - InputTick + 500) div 1000);
  LastRenderMs := Integer((RenderTick - UpdateTick + 500) div 1000);
  LastSleepMs := Integer((FrameEndTick - RenderTick + 500) div 1000);
  LastTotalMs := Integer((FrameEndTick - FrameStartTick + 500) div 1000);
  if BuildTick > UpdateTick then
    LastBuildMs := Integer((BuildTick - UpdateTick + 500) div 1000)
  else
    LastBuildMs := 0;
  if RasterEndTick > RasterStartTick then
    LastRasterMs := Integer((RasterEndTick - RasterStartTick + 500) div 1000)
  else
    LastRasterMs := 0;
  if PresentEndTick > PresentStartTick then
    LastPresentMs := Integer((PresentEndTick - PresentStartTick + 500) div 1000)
  else
    LastPresentMs := 0;
  if ZClearEndTick > ZClearStartTick then
    LastZClearMs := Integer((ZClearEndTick - ZClearStartTick + 500) div 1000)
  else
    LastZClearMs := 0;

  totalUs := FrameEndTick - FrameStartTick;
  if totalUs > 0 then
  begin
    Inc(FpsAccumFrames);
    FpsAccumUs := FpsAccumUs + totalUs;
    if FpsAccumFrames >= FPS_SAMPLE_FRAMES then
    begin
      if FpsAccumUs > 0 then
        LastFps := Integer((1000000 * QWord(FpsAccumFrames) +
          (FpsAccumUs div 2)) div FpsAccumUs)
      else
        LastFps := 0;
      FpsAccumFrames := 0;
      FpsAccumUs := 0;
    end;
  end;
end;

procedure DrawChar(
  const R: IBasic2DRender;
  GlyphChar: Char;
  X0, Y0: Integer;
  Color: Byte
);
var
  rr, cc: Integer;
  mask: Byte;
  glyph: TGlyph;
begin
  case Ord(GlyphChar) of
    Ord('0'): glyph := GLYPH_0;
    Ord('1'): glyph := GLYPH_1;
    Ord('2'): glyph := GLYPH_2;
    Ord('3'): glyph := GLYPH_3;
    Ord('4'): glyph := GLYPH_4;
    Ord('5'): glyph := GLYPH_5;
    Ord('6'): glyph := GLYPH_6;
    Ord('7'): glyph := GLYPH_7;
    Ord('8'): glyph := GLYPH_8;
    Ord('9'): glyph := GLYPH_9;
    Ord('A'): glyph := GLYPH_A;
    Ord('B'): glyph := GLYPH_B;
    Ord('C'): glyph := GLYPH_C;
    Ord('F'): glyph := GLYPH_F;
    Ord('P'): glyph := GLYPH_P;
    Ord('S'): glyph := GLYPH_S;
    Ord('I'): glyph := GLYPH_I;
    Ord('N'): glyph := GLYPH_N;
    Ord('U'): glyph := GLYPH_U;
    Ord('R'): glyph := GLYPH_R;
    Ord('D'): glyph := GLYPH_D;
    Ord('L'): glyph := GLYPH_L;
    Ord('T'): glyph := GLYPH_T;
    Ord('O'): glyph := GLYPH_O;
    Ord('Z'): glyph := GLYPH_Z;
    Ord(' '): glyph := GLYPH_SPACE;
  else
    glyph := GLYPH_SPACE;
  end;

  for rr := 0 to FONT_H - 1 do
  begin
    mask := glyph[rr];
    for cc := 0 to FONT_W - 1 do
    begin
      if (mask and (1 shl (FONT_W - 1 - cc))) <> 0 then
        R.FillRect(X0 + cc * SCALE, Y0 + rr * SCALE, SCALE, SCALE, Color);
    end;
  end;
end;

procedure DrawText(
  const R: IBasic2DRender;
  X, Y: Integer;
  const S: String;
  Color: Byte;
  out NextX: Integer
);
var
  i: Integer;
  ch: Char;
  cursor: Integer;
begin
  cursor := X;
  for i := 1 to Length(S) do
  begin
    ch := UpCase(S[i]);
    DrawChar(R, ch, cursor, Y, Color);
    Inc(cursor, (FONT_W + 1) * SCALE);
  end;
  NextX := cursor;
end;

procedure DrawNumber(
  const R: IBasic2DRender;
  X, Y: Integer;
  Value: Integer;
  Color: Byte;
  out NextX: Integer
);
var
  digits : array[0..9] of Integer;
  count  : Integer;
  v      : Integer;
  i      : Integer;
  cursor : Integer;
begin
  v := Value;
  count := 0;
  if v = 0 then
  begin
    digits[0] := 0;
    count := 1;
  end
  else
  begin
    while (v > 0) and (count < Length(digits)) do
    begin
      digits[count] := v mod 10;
      v := v div 10;
      Inc(count);
    end;
  end;

  cursor := X;
  for i := count - 1 downto 0 do
  begin
    DrawChar(R, Chr(Ord('0') + digits[i]), cursor, Y, Color);
    Inc(cursor, (FONT_W + 1) * SCALE);
  end;
  NextX := cursor;
end;

procedure DrawLabelValue(
  const R: IBasic2DRender;
  X, Y: Integer;
  const LabelText: String;
  Value: Integer
);
var
  nextX: Integer;
begin
  DrawText(R, X, Y, LabelText, 15, nextX);
  Inc(nextX, SCALE);
  DrawNumber(R, nextX, Y, Value, 15, nextX);
end;

procedure PerfDraw(const R: IBasic2DRender);
var
  x, y : Integer;
  step : Integer;
begin
  if not (PerfEnabled and PERF_HUD) then
    Exit;

  x := 6;
  y := 6;
  step := (FONT_H + 1) * SCALE;

  DrawLabelValue(R, x, y, 'FPS', LastFps);
  Inc(y, step);
  DrawLabelValue(R, x, y, 'IN', LastInputMs);
  Inc(y, step);
  DrawLabelValue(R, x, y, 'UP', LastUpdateMs);
  Inc(y, step);
  DrawLabelValue(R, x, y, 'BL', LastBuildMs);
  Inc(y, step);
  DrawLabelValue(R, x, y, 'ZC', LastZClearMs);
  Inc(y, step);
  DrawLabelValue(R, x, y, 'RA', LastRasterMs);
  Inc(y, step);
  DrawLabelValue(R, x, y, 'PR', LastPresentMs);
  Inc(y, step);
  DrawLabelValue(R, x, y, 'RD', LastRenderMs);
  Inc(y, step);
  DrawLabelValue(R, x, y, 'SND', LastSoundMs);
  Inc(y, step);
  DrawLabelValue(R, x, y, 'SL', LastSleepMs);
  Inc(y, step);
  DrawLabelValue(R, x, y, 'TOT', LastTotalMs);
end;

end.
