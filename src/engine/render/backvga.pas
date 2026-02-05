unit BackVGA;

{$MODE OBJFPC}

interface

uses
  Render,
  RendCfg,
  Surf2D,
  EngLog,
  EngState,
  Palette;

type
  TVGABackend = class(TInterfacedObject, IRenderBackend)
  private
    FSurface : TSurf2D;
  public
    constructor Create(ASurface: TSurf2D);

    procedure Init(const Desc: TSurfaceDesc);
    procedure Present;
    procedure Shutdown;
  end;

implementation

{$IFDEF GO32V2}
uses
  Dos,
  Go32;

type
  TVGAMemory = array[0..(320*200)-1] of Byte;

var
  VGAMem : TVGAMemory absolute $A000:0000;

procedure WaitVSync;
begin
  while (Port[$3DA] and $08) <> 0 do ;
  while (Port[$3DA] and $08) = 0 do ;
end;

procedure SetPaletteVGA;
var
  pal : TVgaPalette6;
  i   : Integer;
begin
  BuildVgaPalette6(pal);
  Port[$3C8] := 0;
  for i := 0 to 255 do
  begin
    Port[$3C9] := pal[i][0];
    Port[$3C9] := pal[i][1];
    Port[$3C9] := pal[i][2];
  end;
end;
{$ENDIF}

const
  VGA_SEGMENT = $A000;
  VGA_WIDTH   = 320;
  VGA_HEIGHT  = 200;

{ ---------------- Lifecycle ---------------- }

constructor TVGABackend.Create(ASurface: TSurf2D);
begin
  inherited Create;
  FSurface := ASurface;
end;

{$IFDEF GO32V2}
procedure SetVideoMode(Mode: Byte);
var
  Regs : Registers;
begin
  Regs.AH := $00;
  Regs.AL := Mode;
  Intr($10, Regs);
end;
{$ENDIF}

procedure TVGABackend.Init(const Desc: TSurfaceDesc);
begin
{$IFDEF GO32V2}
  { Switch to Mode 13h }
  LogMsg('VGA.Init: switching to Mode 13h');
  SetVideoMode($13);
  LogMsg('VGA.Init: mode set');
  if (Desc.Width <> VGA_WIDTH) or (Desc.Height <> VGA_HEIGHT) then
    LogMsg('VGA.Init: surface size differs from 320x200 (cropping)');
  SetPaletteVGA;
  StateSetString('SVGA_ACTIVE', '0');
  StateSetString('VIDEOMODE', '320x200x8');
  StateSetString('VIDEOMODE_W', '320');
  StateSetString('VIDEOMODE_H', '200');
  StateSetString('VIDEOMODE_BPP', '8');
{$ELSE}
  { Linux stub: no VGA backend }
{$ENDIF}
end;

procedure TVGABackend.Shutdown;
begin
{$IFDEF GO32V2}
  { Restore text mode (80x25) }
  LogMsg('VGA.Shutdown: restoring text mode');
  SetVideoMode($03);
{$ELSE}
  { Linux stub: no VGA backend }
{$ENDIF}
end;

{ ---------------- Presentation ---------------- }

procedure TVGABackend.Present;
{$IFDEF GO32V2}
var
  bytes: LongInt;
{$ENDIF}
begin
{$IFDEF GO32V2}

  if GetBasic2DVSyncEnabled then
    WaitVSync;
  bytes := VGA_WIDTH * VGA_HEIGHT;
  dosmemput(VGA_SEGMENT, 0, FSurface.Pixels[0], bytes);

{$ELSE}
  { Linux stub: no VGA backend }
{$ENDIF}
end;

end.
