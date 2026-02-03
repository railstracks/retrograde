# Rendering Reference

## Render interfaces

**Unit:** `src/engine/render/render.pas`

```pascal
type
  TRenderMode = (rmText, rmBasic2D);

  TSurfaceDesc = record
    Width  : Integer;
    Height : Integer;
  end;

  TRawSurface = record
    Width  : Integer;
    Height : Integer;
    Stride : Integer;
    Pixels : PByte;
  end;

  ITextRender = interface
    procedure Clear(Color: Byte);
    procedure PutChar(X, Y: Integer; Ch: Char; Color: Byte);
    procedure DrawString(X, Y: Integer; const S: String; Color: Byte);
    function Surface: TSurfaceDesc;
  end;

  IBasic2DRender = interface
    function GetSurface: TSurfaceDesc;
    procedure Clear(Color: Byte);
    procedure Pixel(X, Y: LongInt; Color: Byte);
    procedure Line(X1, Y1, X2, Y2: LongInt; Color: Byte);
    procedure Rect(X, Y, W, H: LongInt; Color: Byte);
    procedure FillRect(X, Y, W, H: LongInt; Color: Byte);
    procedure Blit(const Src: TRawSurface; X, Y: LongInt);
    procedure BlitTransparent(const Src: TRawSurface; X, Y: LongInt; Transparent: Byte);
    procedure Tile(const Src: TRawSurface; X, Y, W, H: LongInt);
  end;

  IRaw2DRender = interface
    function GetRawSurface: TRawSurface;
  end;

  IRenderBackend = interface
    procedure Init(const Desc: TSurfaceDesc);
    procedure Present;
    procedure Shutdown;
  end;
```

### Notes
- `rmText` uses `ITextRender`, `rmBasic2D` uses `IBasic2DRender`.
- Backends implement `IRenderBackend` and are set by `ScrMgr`.

## Render configuration

**Unit:** `src/engine/render/rendcfg.pas`

```pascal
procedure SetBasic2DSize(AWidth, AHeight: Integer);
function GetBasic2DSize: TSurfaceDesc;
procedure SetBasic2DVideoMode(Mode: TBasic2DVideoMode);
function GetBasic2DVideoMode: TBasic2DVideoMode;
procedure SetBasic2DVSyncEnabled(Enabled: Boolean);
function GetBasic2DVSyncEnabled: Boolean;
```

### Descriptions
- **SetBasic2DSize / GetBasic2DSize**: Configure the desired Basic2D surface size.
- **SetBasic2DVideoMode / GetBasic2DVideoMode**: Select the DOS video backend (`vmSVGA`, `vmVGA`, `vmEGA`, `vmCGA`).
- **SetBasic2DVSyncEnabled / GetBasic2DVSyncEnabled**: Toggle backend vsync (DOS backends).

## Screen manager

**Unit:** `src/engine/core/scrmgr.pas`

```pascal
procedure SetScreen(NewScreen: TScreen);
procedure UpdateCurrentScreen(const Input: TInpState);
procedure RenderCurrentScreen;
procedure ClearScreen;

procedure SetRenderMode(Mode: TRenderMode);
function GetRenderMode: TRenderMode;

procedure SetTextRenderer(const R: ITextRender);
procedure SetTextBackend(const B: IRenderBackend);
procedure SetBasic2DRenderer(const R: IBasic2DRender);
procedure SetBasic2DBackend(const B: IRenderBackend);
procedure SetBasic2DOverlay(Proc: TBasic2DOverlayProc);
procedure SetSoundUpdateHooks(OnStart, OnEnd: TSoundUpdateHook);

function HasScreen: Boolean;
```

### Descriptions
- **SetScreen**: Switch active screen (handles Leave/Enter).
- **UpdateCurrentScreen / RenderCurrentScreen**: Frame update + render.
- **ClearScreen**: Clears the currently active screen buffer.
- **SetRenderMode**: Screen-requested render mode.
- **SetTextRenderer / SetBasic2DRenderer**: Inject renderers used by screens.
- **SetTextBackend / SetBasic2DBackend**: Inject backends used by renderers.
- **SetBasic2DOverlay**: Optional overlay callback after Basic2D renders.
- **SetSoundUpdateHooks**: Wrap `SoundUpdate` for profiling.

## Screen base class

**Unit:** `src/engine/core/screen.pas`

```pascal
type
  TScreen = class
    procedure Enter; virtual;
    procedure Leave; virtual;
    procedure Update(const Input: TInpState); virtual;
    procedure RenderText(const R: ITextRender); virtual;
    procedure RenderBasic2D(const R: IBasic2DRender); virtual;
  end;
```

### Notes
- Override `Update` and `RenderBasic2D` for Basic2D screens.
- Override `RenderText` for text-mode screens.
