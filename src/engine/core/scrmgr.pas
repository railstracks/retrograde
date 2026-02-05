unit ScrMgr;

{$MODE OBJFPC}

interface

uses
  EngLog,
  EngMidi,
  EngSound,
  Screen,
  InpState,
  Render;

type
  TBasic2DOverlayProc = procedure(const R: IBasic2DRender);
  TSoundUpdateHook = procedure;
  TRenderHook = procedure;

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
procedure SetPresentHooks(OnStart, OnEnd: TRenderHook);

function HasScreen: Boolean;

implementation

var
  CurrentScreen : TScreen = nil;

  TextRenderer     : ITextRender     = nil;
  Basic2DRenderer  : IBasic2DRender  = nil;

  TextBackend      : IRenderBackend  = nil;
  Basic2DBackend   : IRenderBackend  = nil;
  Basic2DOverlay   : TBasic2DOverlayProc = nil;
  SoundUpdateStartHook : TSoundUpdateHook = nil;
  SoundUpdateEndHook   : TSoundUpdateHook = nil;
  PresentStartHook : TRenderHook = nil;
  PresentEndHook   : TRenderHook = nil;

  CurrentRenderMode : TRenderMode = rmText;
  RenderModeLocked  : Boolean = False;
  BackendInitialized : Boolean = False;

procedure SetTextRenderer(const R: ITextRender);
begin
  TextRenderer := R;
end;

procedure SetTextBackend(const B: IRenderBackend);
begin
  TextBackend := B;
end;

procedure SetBasic2DRenderer(const R: IBasic2DRender);
begin
  Basic2DRenderer := R;
end;

procedure SetBasic2DBackend(const B: IRenderBackend);
begin
  Basic2DBackend := B;
end;

procedure SetBasic2DOverlay(Proc: TBasic2DOverlayProc);
begin
  Basic2DOverlay := Proc;
end;

procedure SetSoundUpdateHooks(OnStart, OnEnd: TSoundUpdateHook);
begin
  SoundUpdateStartHook := OnStart;
  SoundUpdateEndHook := OnEnd;
end;

procedure SetPresentHooks(OnStart, OnEnd: TRenderHook);
begin
  PresentStartHook := OnStart;
  PresentEndHook := OnEnd;
end;

procedure SetScreen(NewScreen: TScreen);
begin
  if Assigned(CurrentScreen) then
  begin
    LogMsg('ScrMgr: leaving current screen');
    CurrentScreen.Leave;
    CurrentScreen.Free;
  end;

  CurrentScreen := NewScreen;

  if Assigned(CurrentScreen) then
  begin
    LogMsg('ScrMgr: entering new screen');
    CurrentScreen.Enter;
  end
  else
    LogMsg('ScrMgr: screen cleared (nil)');
end;

procedure UpdateCurrentScreen(const Input: TInpState);
begin
  if Assigned(SoundUpdateStartHook) then
    SoundUpdateStartHook;
  SoundUpdate;
  MidiUpdate;
  if Assigned(SoundUpdateEndHook) then
    SoundUpdateEndHook;
  if Assigned(CurrentScreen) then
    CurrentScreen.Update(Input);
end;

procedure RenderCurrentScreen;
const
  FirstPresentLogged : Boolean = False;
begin
  if not Assigned(CurrentScreen) then Exit;

  if not BackendInitialized then
  begin
    case CurrentRenderMode of
      rmText:
        begin
          LogMsg('ScrMgr: initializing TEXT backend');
          if Assigned(TextBackend) and Assigned(TextRenderer) then
            TextBackend.Init(TextRenderer.Surface);
        end;

      rmBasic2D:
        begin
          LogMsg('ScrMgr: initializing BASIC2D backend');
          if Assigned(Basic2DBackend) and Assigned(Basic2DRenderer) then
            Basic2DBackend.Init(Basic2DRenderer.Surface);
        end;
    end;

    BackendInitialized := True;
    LogMsg('ScrMgr: backend initialization complete');
  end;

  case CurrentRenderMode of
    rmText:
      begin
        CurrentScreen.RenderText(TextRenderer);
        if Assigned(PresentStartHook) then
          PresentStartHook;
        TextBackend.Present;
        if Assigned(PresentEndHook) then
          PresentEndHook;

        if not FirstPresentLogged then
        begin
          LogMsg('ScrMgr: first TEXT Present');
          FirstPresentLogged := True;
        end;
      end;

    rmBasic2D:
      begin
        CurrentScreen.RenderBasic2D(Basic2DRenderer);
        if Assigned(Basic2DOverlay) then
          Basic2DOverlay(Basic2DRenderer);
        if Assigned(PresentStartHook) then
          PresentStartHook;
        Basic2DBackend.Present;
        if Assigned(PresentEndHook) then
          PresentEndHook;

        if not FirstPresentLogged then
        begin
          LogMsg('ScrMgr: first BASIC2D Present');
          FirstPresentLogged := True;
        end;
      end;
  end;
end;

procedure ClearScreen;
begin
  if Assigned(CurrentScreen) then
  begin
    LogMsg('ScrMgr: clearing current screen');
    CurrentScreen.Leave;
    CurrentScreen.Free;
    CurrentScreen := nil;
  end;
end;

function HasScreen: Boolean;
begin
  Result := Assigned(CurrentScreen);
end;

procedure SetRenderMode(Mode: TRenderMode);
begin
  if RenderModeLocked then
  begin
    LogMsg('ScrMgr: SetRenderMode ignored (locked)');
    Exit;
  end;

  CurrentRenderMode := Mode;
  RenderModeLocked := True;

  case Mode of
    rmText:    LogMsg('ScrMgr: render mode set to TEXT');
    rmBasic2D: LogMsg('ScrMgr: render mode set to BASIC2D');
  end;
end;

function GetRenderMode: TRenderMode;
begin
  Result := CurrentRenderMode;
end;

end.
