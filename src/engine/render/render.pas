unit Render;

{$MODE OBJFPC}

interface

{ ===============================
  Render modes requested by screens
  =============================== }

type
  TRenderMode = (
    rmText,     { character-based rendering }
    rmBasic2D   { pixel-based 2D rendering }
  );

{ ===============================
  Common surface descriptor
  =============================== }

type
  TSurfaceDesc = record
    Width  : Integer;
    Height : Integer;
  end;

type
  TRawSurface = record
    Width  : Integer;
    Height : Integer;
    Stride : Integer;
    Pixels : PByte;
  end;

{ ===============================
  Text rendering interface
  =============================== }

type
  ITextRender = interface
    ['{A0F6C2B1-8E3C-4B2E-9F13-000000000001}']

    procedure Clear(Color: Byte);

    procedure PutChar(
      X, Y  : Integer;
      Ch    : Char;
      Color : Byte
    );

    procedure DrawString(
      X, Y  : Integer;
      const S : String;
      Color   : Byte
    );

    function Surface: TSurfaceDesc;
  end;

{ ===============================
  Basic 2D rendering interface
  =============================== }

type
  IBasic2DRender = interface
    ['{9C5A3B12-8F4E-4E8A-9B12-5D4C7A91F2B3}']

    { Surface info }
    function GetSurface: TSurfaceDesc;
    property Surface: TSurfaceDesc read GetSurface;

    { Frame }
    procedure Clear(Color: Byte);

    { Primitives }
    procedure Pixel(X, Y: LongInt; Color: Byte);
    procedure Line(X1, Y1, X2, Y2: LongInt; Color: Byte);
    procedure Rect(X, Y, W, H: LongInt; Color: Byte);
    procedure FillRect(X, Y, W, H: LongInt; Color: Byte);

    { Blitting }
    procedure Blit(const Src: TRawSurface; X, Y: LongInt);
    procedure BlitTransparent(const Src: TRawSurface; X, Y: LongInt; Transparent: Byte);
    procedure Tile(const Src: TRawSurface; X, Y, W, H: LongInt);
  end;

type
  IRaw2DRender = interface
    ['{9C5A3B12-8F4E-4E8A-9B12-5D4C7A91F2B4}']

    function GetRawSurface: TRawSurface;
    property RawSurface: TRawSurface read GetRawSurface;
  end;

{ ===============================
  Backend interface (engine-facing)
  =============================== }

type
  IRenderBackend = interface
    ['{A0F6C2B1-8E3C-4B2E-9F13-000000000003}']

    procedure Init(const Desc: TSurfaceDesc);
    procedure Present;
    procedure Shutdown;
  end;

{ ===============================
  Optional perf hooks
  =============================== }

type
  TRenderHook = procedure;

procedure SetZClearHooks(OnStart, OnEnd: TRenderHook);

var
  RenderZClearStartHook: TRenderHook = nil;
  RenderZClearEndHook: TRenderHook = nil;

implementation

procedure SetZClearHooks(OnStart, OnEnd: TRenderHook);
begin
  RenderZClearStartHook := OnStart;
  RenderZClearEndHook := OnEnd;
end;

end.
