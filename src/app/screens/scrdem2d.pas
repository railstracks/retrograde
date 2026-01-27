unit ScrDem2D;

{$MODE OBJFPC}

interface

uses
  Screen,
  InpState,
  Render,
  RendCfg,
  Rend2D,
  EngState,
  Tex2D,
  Sprite2D,
  PCX,
  SysUtils,
  EngLog,
  EngSound,
  EngSndTy,
  Surf2D;

type
  TDemo2DScreen = class(TScreen)
  private
    X, Y     : Integer;
    VX, VY   : Integer;
    Frame    : LongInt;
    SurfW    : Integer;
    SurfH    : Integer;
    BallW    : Integer;
    BallH    : Integer;
    GrassTex : TTexture2D;
    BallTex  : TTexture2D;
    BallTex2 : TTexture2D;
    BallTex3 : TTexture2D;
    BallSprite : TSprite2D;
    BgSurf  : TSurf2D;
    LastTick : LongWord;
    LastAnimSwitch : LongWord;
    UseAltAnim : Boolean;
    HasAltAnim : Boolean;
    BounceSound : TSound;
    FFps : Integer;
    FLastFrameTick : QWord;
    PrevX : Integer;
    PrevY : Integer;
    PrevW : Integer;
    PrevH : Integer;
    PrevDiagOn : Boolean;
    PrevValid : Boolean;
    procedure DrawHud(const R: IBasic2DRender);
  public
    constructor Create; override;

    procedure Enter; override;
    procedure Leave; override;
    procedure Update(const Input: TInpState); override;
    procedure RenderBasic2D(const R: IBasic2DRender); override;
  end;

implementation

const
  DIGIT_W = 6;
  DIGIT_H = 10;
  DIGIT_SPACING = 2;

  DEMO_FPS_HUD = True;
  DEMO_DIRTY_RECT = True;

  SEG_A = 1 shl 0;
  SEG_B = 1 shl 1;
  SEG_C = 1 shl 2;
  SEG_D = 1 shl 3;
  SEG_E = 1 shl 4;
  SEG_F = 1 shl 5;
  SEG_G = 1 shl 6;

const
  DIGIT_MASKS : array[0..9] of Byte = (
    SEG_A or SEG_B or SEG_C or SEG_D or SEG_E or SEG_F,         { 0 }
    SEG_B or SEG_C,                                             { 1 }
    SEG_A or SEG_B or SEG_G or SEG_E or SEG_D,                  { 2 }
    SEG_A or SEG_B or SEG_G or SEG_C or SEG_D,                  { 3 }
    SEG_F or SEG_G or SEG_B or SEG_C,                           { 4 }
    SEG_A or SEG_F or SEG_G or SEG_C or SEG_D,                  { 5 }
    SEG_A or SEG_F or SEG_G or SEG_E or SEG_C or SEG_D,         { 6 }
    SEG_A or SEG_B or SEG_C,                                    { 7 }
    SEG_A or SEG_B or SEG_C or SEG_D or SEG_E or SEG_F or SEG_G, { 8 }
    SEG_A or SEG_B or SEG_C or SEG_D or SEG_F or SEG_G          { 9 }
  );

function AssetPath(const Rel: String): String;
var
  base : String;
  candidate : String;
begin
  base := ExtractFilePath(ParamStr(0));
  if base = '' then
    base := '.' + PathDelim;
  candidate := IncludeTrailingPathDelimiter(base) + Rel;
  if FileExists(candidate) then
    Result := candidate
  else
    Result := Rel;
end;

procedure DrawDigit(
  const R: IBasic2DRender;
  X, Y: Integer;
  Digit: Integer;
  Color: Byte
);
var
  mask : Byte;
  h2   : Integer;
begin
  if (Digit < 0) or (Digit > 9) then
    Exit;

  mask := DIGIT_MASKS[Digit];
  h2 := DIGIT_H div 2;

  if (mask and SEG_A) <> 0 then
    R.FillRect(X + 1, Y, DIGIT_W - 2, 1, Color);
  if (mask and SEG_B) <> 0 then
    R.FillRect(X + DIGIT_W - 1, Y + 1, 1, h2 - 1, Color);
  if (mask and SEG_C) <> 0 then
    R.FillRect(X + DIGIT_W - 1, Y + h2 + 1, 1, h2 - 1, Color);
  if (mask and SEG_D) <> 0 then
    R.FillRect(X + 1, Y + DIGIT_H - 1, DIGIT_W - 2, 1, Color);
  if (mask and SEG_E) <> 0 then
    R.FillRect(X, Y + h2 + 1, 1, h2 - 1, Color);
  if (mask and SEG_F) <> 0 then
    R.FillRect(X, Y + 1, 1, h2 - 1, Color);
  if (mask and SEG_G) <> 0 then
    R.FillRect(X + 1, Y + h2, DIGIT_W - 2, 1, Color);
end;

procedure DrawXChar(
  const R: IBasic2DRender;
  X, Y: Integer;
  Color: Byte
);
begin
  R.Line(X, Y, X + DIGIT_W - 1, Y + DIGIT_H - 1, Color);
  R.Line(X + DIGIT_W - 1, Y, X, Y + DIGIT_H - 1, Color);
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

  for i := count - 1 downto 0 do
  begin
    DrawDigit(R, X, Y, digits[i], Color);
    X := X + DIGIT_W + DIGIT_SPACING;
  end;

  NextX := X;
end;

procedure DrawModeOverlay(const R: IBasic2DRender);
var
  x, y : Integer;
  w, h : Integer;
  bpp  : Integer;
  svga : Integer;
  vbe  : Integer;
  m0100 : Integer;
  m0101 : Integer;
  next : Integer;
  s    : String;
  code : Integer;
begin
  s := StateGetString('VIDEOMODE_W', '');
  Val(s, w, code);
  if code <> 0 then
    w := R.Surface.Width;

  s := StateGetString('VIDEOMODE_H', '');
  Val(s, h, code);
  if code <> 0 then
    h := R.Surface.Height;

  s := StateGetString('VIDEOMODE_BPP', '');
  Val(s, bpp, code);
  if code <> 0 then
    bpp := 0;

  s := StateGetString('SVGA_AVAILABLE', '');
  Val(s, svga, code);
  if code <> 0 then
    svga := 0;

  s := StateGetString('VBE_OK', '');
  Val(s, vbe, code);
  if code <> 0 then
    vbe := 0;

  s := StateGetString('VBE_MODE_0100', '');
  Val(s, m0100, code);
  if code <> 0 then
    m0100 := 0;

  s := StateGetString('VBE_MODE_0101', '');
  Val(s, m0101, code);
  if code <> 0 then
    m0101 := 0;

  x := 12;
  y := 12;

  DrawNumber(R, x, y, w, 15, next);
  DrawXChar(R, next, y, 15);
  DrawNumber(R, next + DIGIT_W + DIGIT_SPACING, y, h, 15, next);
  DrawXChar(R, next, y, 15);
  DrawNumber(R, next + DIGIT_W + DIGIT_SPACING, y, bpp, 15, next);

  y := y + DIGIT_H + 6;
  DrawNumber(R, x, y, svga, 10, next);

  y := y + DIGIT_H + 4;
  DrawNumber(R, x, y, vbe, 11, next);
  DrawXChar(R, next, y, 11);
  DrawNumber(R, next + DIGIT_W + DIGIT_SPACING, y, m0100, 11, next);
  DrawXChar(R, next, y, 11);
  DrawNumber(R, next + DIGIT_W + DIGIT_SPACING, y, m0101, 11, next);
end;

procedure TDemo2DScreen.DrawHud(const R: IBasic2DRender);
const
  FONT_W = 3;
  FONT_H = 5;
  SCALE  = 2;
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
  GLYPH_F : TGlyph = (7, 4, 6, 4, 4);
  GLYPH_P : TGlyph = (7, 5, 7, 4, 4);
  GLYPH_S : TGlyph = (7, 4, 7, 1, 7);
  GLYPH_COLON : TGlyph = (0, 2, 0, 2, 0);
  GLYPH_SPACE : TGlyph = (0, 0, 0, 0, 0);
var
  hudX, hudY, row: Integer;
  s: String;
  ch: Char;

  procedure DrawChar(GlyphChar: Char; X0, Y0: Integer; Color: Byte);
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
      Ord('F'): glyph := GLYPH_F;
      Ord('P'): glyph := GLYPH_P;
      Ord('S'): glyph := GLYPH_S;
      Ord(':'): glyph := GLYPH_COLON;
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
begin
  s := 'FPS:' + IntToStr(FFps);
  hudX := 6;
  hudY := 6;
  for row := 1 to Length(s) do
  begin
    ch := s[row];
    DrawChar(UpCase(ch), hudX, hudY, 15);
    Inc(hudX, (FONT_W + 1) * SCALE);
  end;
end;

{ ---------------- Lifecycle ---------------- }

constructor TDemo2DScreen.Create;
begin
  inherited Create;
  FFps := 0;
  FLastFrameTick := 0;
end;

procedure TDemo2DScreen.Enter;
var
  desc : TSurfaceDesc;
  transparent : Integer;
  grassPath : String;
  ballPath : String;
  bgRenderer : TBasic2DRenderer;
begin
  desc := GetBasic2DSize;
  SurfW := desc.Width;
  SurfH := desc.Height;

  GrassTex := nil;
  BallTex := nil;
  BallTex2 := nil;
  BallTex3 := nil;
  BallSprite := nil;
  BgSurf := nil;
  BallW := 40;
  BallH := 40;
  LastTick := 0;
  LastAnimSwitch := 0;
  UseAltAnim := False;
  HasAltAnim := False;
  BounceSound := nil;
  FFps := 0;
  FLastFrameTick := 0;
  PrevX := 0;
  PrevY := 0;
  PrevW := 0;
  PrevH := 0;
  PrevDiagOn := False;
  PrevValid := False;

  grassPath := AssetPath('assets' + PathDelim + 'pcx' + PathDelim + 'grass.pcx');
  LogMsg('ScrDem2D: grass path=' + grassPath);
  if LoadPCXTexture(grassPath, $FFFFFFFF, GrassTex, transparent) then
  begin
    { No transparency for grass }
  end;

  if GrassTex <> nil then
  begin
    BgSurf := TSurf2D.Create(SurfW, SurfH);
    bgRenderer := TBasic2DRenderer.Create(BgSurf);
    bgRenderer.Tile(GrassTex.Raw, 0, 0, SurfW, SurfH);
    bgRenderer.Free;
  end;

  ballPath := AssetPath('assets' + PathDelim + 'pcx' + PathDelim + 'ball.pcx');
  LogMsg('ScrDem2D: ball path=' + ballPath);
  if LoadPCXTexture(ballPath, $FF00FF, BallTex, transparent) then
  begin
    BallSprite := TSprite2D.Create(BallTex);
    BallSprite.Transparent := transparent;
    BallSprite.AddAnimation('idle', [BallTex], 0);
    BallSprite.SetAnimation('idle');
    BallW := BallTex.Width;
    BallH := BallTex.Height;

    ballPath := AssetPath('assets' + PathDelim + 'pcx' + PathDelim + 'ball2.pcx');
    LogMsg('ScrDem2D: ball2 path=' + ballPath);
    if LoadPCXTexture(ballPath, $FF00FF, BallTex2, transparent) then
    begin
      ballPath := AssetPath('assets' + PathDelim + 'pcx' + PathDelim + 'ball3.pcx');
      LogMsg('ScrDem2D: ball3 path=' + ballPath);
      if LoadPCXTexture(ballPath, $FF00FF, BallTex3, transparent) then
      begin
        BallSprite.AddAnimation('idle2', [BallTex2, BallTex3], 200);
        HasAltAnim := True;
      end;
    end;
  end;

  LastTick := GetTickCount64;
  LastAnimSwitch := LastTick;

  if SoundGetMode = EngSndTy.smSB16 then
    ballPath := AssetPath('assets' + PathDelim + 'wav' + PathDelim + 'bounce2.wav')
  else
    ballPath := AssetPath('assets' + PathDelim + 'wav' + PathDelim + 'bounce.wav');
  LogMsg('ScrDem2D: bounce path=' + ballPath);
  if not SoundLoadWav(ballPath, BounceSound) then
    BounceSound := nil;

  { Initial position and velocity }
  X := 40;
  Y := 40;
  VX := 2;
  VY := 1;
  Frame := 0;
end;

procedure TDemo2DScreen.Leave;
begin
  FreeAndNil(BounceSound);
  FreeAndNil(BallSprite);
  FreeAndNil(BallTex);
  FreeAndNil(BallTex2);
  FreeAndNil(BallTex3);
  FreeAndNil(GrassTex);
  FreeAndNil(BgSurf);
  PrevValid := False;
end;

{ ---------------- Update ---------------- }

procedure TDemo2DScreen.Update(const Input: TInpState);
var
  w, h : Integer;
  maxX : Integer;
  maxY : Integer;
  nowTick : LongWord;
  deltaMs : Integer;
  bounced : Boolean;
begin
  Inc(Frame);

  nowTick := GetTickCount64;
  deltaMs := Integer(nowTick - LastTick);
  LastTick := nowTick;

  if (BallSprite <> nil) and (deltaMs > 0) then
    BallSprite.Update(deltaMs);

  if HasAltAnim and (nowTick - LastAnimSwitch >= 5000) then
  begin
    if UseAltAnim then
    begin
      if BallSprite.SetAnimation('idle') then
        UseAltAnim := False;
    end
    else
    begin
      if BallSprite.SetAnimation('idle2') then
        UseAltAnim := True;
    end;
    LastAnimSwitch := nowTick;
  end;

  { Move sprite }
  X := X + VX;
  Y := Y + VY;

  { Bounce against screen edges }
  w := SurfW;
  h := SurfH;
  maxX := w - BallW;
  maxY := h - BallH;
  bounced := False;
  if (X < 0) or (X > maxX) then
  begin
    VX := -VX;
    bounced := True;
  end;

  if (Y < 0) or (Y > maxY) then
  begin
    VY := -VY;
    bounced := True;
  end;

  if X < 0 then
    X := 0
  else if X > maxX then
    X := maxX;

  if Y < 0 then
    Y := 0
  else if Y > maxY then
    Y := maxY;

  if bounced and (BounceSound <> nil) then
    SoundPlay(BounceSound);
end;

{ ---------------- Rendering ---------------- }

procedure TDemo2DScreen.RenderBasic2D(const R: IBasic2DRender);
var
  cx, cy : Integer;
  w, h   : Integer;
  tFrame : QWord;
  dtFrame : QWord;
  diagOn : Boolean;
  useDirty : Boolean;
  rawIntf : IRaw2DRender;
  rawDst : TRawSurface;
  curW : Integer;
  curH : Integer;
  curX : Integer;
  curY : Integer;

  procedure RestoreBgRect(
    const Src: TRawSurface;
    const Dst: TRawSurface;
    X, Y, W, H: Integer
  );
  var
    x0, y0 : Integer;
    x1, y1 : Integer;
    row    : Integer;
    copyW  : Integer;
    srcPtr : PByte;
    dstPtr : PByte;
  begin
    if (W <= 0) or (H <= 0) then
      Exit;

    x0 := X;
    y0 := Y;
    x1 := X + W;
    y1 := Y + H;

    if x0 < 0 then x0 := 0;
    if y0 < 0 then y0 := 0;
    if x1 > Src.Width then x1 := Src.Width;
    if y1 > Src.Height then y1 := Src.Height;

    copyW := x1 - x0;
    if (copyW <= 0) or (y1 <= y0) then
      Exit;

    for row := y0 to y1 - 1 do
    begin
      srcPtr := Src.Pixels + row * Src.Stride + x0;
      dstPtr := Dst.Pixels + row * Dst.Stride + x0;
      Move(srcPtr^, dstPtr^, copyW);
    end;
  end;
begin
  tFrame := GetTickCount64;
  if FLastFrameTick <> 0 then
  begin
    dtFrame := tFrame - FLastFrameTick;
    if dtFrame > 0 then
      FFps := Integer((1000 + (dtFrame div 2)) div dtFrame);
  end;
  FLastFrameTick := tFrame;
  diagOn := (Frame and 16) <> 0;

  { Background }
  w := R.Surface.Width;
  h := R.Surface.Height;
  useDirty := DEMO_DIRTY_RECT and (BgSurf <> nil) and Supports(R, IRaw2DRender, rawIntf);
  if useDirty then
  begin
    rawDst := rawIntf.RawSurface;
    if (not PrevValid) or (diagOn <> PrevDiagOn) then
      R.Blit(BgSurf.Raw, 0, 0)
    else
      RestoreBgRect(BgSurf.Raw, rawDst, PrevX, PrevY, PrevW, PrevH);
  end
  else if BgSurf <> nil then
    R.Blit(BgSurf.Raw, 0, 0)
  else
    R.Clear(0);

  { Center crosshair }
  cx := w div 2;
  cy := h div 2;
  R.Line(cx - 20, cy, cx + 20, cy, 8);  { dark gray }
  R.Line(cx, cy - 20, cx, cy + 20, 8);

  { Animated sprite }
  if BallSprite <> nil then
  begin
    BallSprite.X := X;
    BallSprite.Y := Y;
    BallSprite.Draw(R);
  end
  else
  begin
    R.FillRect(X, Y, 40, 40, 4);  { red }
    R.Rect(X, Y, 40, 40, 15);     { white outline }
  end;

  { Decorative frame }
  R.Rect(10, 10, w - 20, h - 20, 7);

  { Simple animation cue }
  if diagOn then
    R.Line(0, 0, w - 1, h - 1, 2);  { green diagonal }

  { Mode overlay }
  DrawModeOverlay(R);

  if DEMO_FPS_HUD then
    DrawHud(R);

  if useDirty then
  begin
    curX := X;
    curY := Y;
    curW := BallW;
    curH := BallH;
    PrevX := curX;
    PrevY := curY;
    PrevW := curW;
    PrevH := curH;
    PrevDiagOn := diagOn;
    PrevValid := True;
  end;
end;

end.
