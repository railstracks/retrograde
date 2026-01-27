unit ScrPCS;

{$MODE OBJFPC}
{$H+}

interface

uses
  EngMidTy,
  EngSndTy,
  InpState,
  Render,
  Screen;

type
  TPCSScreen = class(TScreen)
  private
    FSound1   : TSound;
    FSound2   : TSound;
    FSound1Ok : Boolean;
    FSound2Ok : Boolean;
    FMidi1    : TMidiSong;
    FMidi2    : TMidiSong;
    FMidi1Ok  : Boolean;
    FMidi2Ok  : Boolean;
    FPrev1    : Boolean;
    FPrev2    : Boolean;
    FPrevM    : Boolean;
    FMusicIdx : Integer;
    FStatus   : String;
  public
    procedure Enter; override;
    procedure Leave; override;
    procedure Update(const Input: TInpState); override;
    procedure RenderText(const R: ITextRender); override;
  end;

implementation

uses
  SysUtils,
  EngLog,
  EngMidi,
  EngSound;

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

function SoundModeName(Mode: TSoundMode): String;
begin
  case Mode of
    smNone: Result := 'none';
    smAuto: Result := 'auto';
    smSB8: Result := 'sb8';
    smSB16: Result := 'sb16';
    smPCSpeaker: Result := 'pcspeaker';
  else
    Result := 'unknown';
  end;
end;

procedure TPCSScreen.Enter;
var
  pcsPath: String;
  midiPath: String;
begin
  FSound1 := nil;
  FSound2 := nil;
  FSound1Ok := False;
  FSound2Ok := False;
  FMidi1 := nil;
  FMidi2 := nil;
  FMidi1Ok := False;
  FMidi2Ok := False;
  FPrev1 := False;
  FPrev2 := False;
  FPrevM := False;
  FMusicIdx := 0;
  FStatus := '';

  pcsPath := AssetPath('assets' + PathDelim + 'pcs' + PathDelim + 'beep1.pcs');
  FSound1Ok := SoundLoadPcs(pcsPath, FSound1);
  if not FSound1Ok then
    LogMsg('PCS: failed to load beep1');

  pcsPath := AssetPath('assets' + PathDelim + 'pcs' + PathDelim + 'beep2.pcs');
  FSound2Ok := SoundLoadPcs(pcsPath, FSound2);
  if not FSound2Ok then
    LogMsg('PCS: failed to load beep2');

  midiPath := AssetPath('assets' + PathDelim + 'mid' + PathDelim + 'heads.mid');
  FMidi1Ok := MidiLoad(midiPath, FMidi1);
  if not FMidi1Ok then
    LogMsg('MIDI: failed to load heads.mid');

  midiPath := AssetPath('assets' + PathDelim + 'mid' + PathDelim + 'levent.mid');
  FMidi2Ok := MidiLoad(midiPath, FMidi2);
  if not FMidi2Ok then
    LogMsg('MIDI: failed to load levent.mid');

  if FMidi1Ok then
  begin
    MidiPlay(FMidi1);
    FMusicIdx := 1;
  end;
end;

procedure TPCSScreen.Leave;
begin
  MidiStop;

  if FSound1 <> nil then
  begin
    FSound1.Free;
    FSound1 := nil;
  end;
  if FSound2 <> nil then
  begin
    FSound2.Free;
    FSound2 := nil;
  end;

  if FMidi1 <> nil then
  begin
    FMidi1.Free;
    FMidi1 := nil;
  end;
  if FMidi2 <> nil then
  begin
    FMidi2.Free;
    FMidi2 := nil;
  end;
end;

procedure TPCSScreen.Update(const Input: TInpState);
var
  pressed1 : Boolean;
  pressed2 : Boolean;
  pressedM : Boolean;
begin
  pressed1 := Input.Buttons[BTN_1].Pressed;
  pressed2 := Input.Buttons[BTN_2].Pressed;
  pressedM := Input.Buttons[BTN_M].Pressed;

  if pressed1 and not FPrev1 then
  begin
    if FSound1Ok then
    begin
      SoundPlay(FSound1);
      FStatus := 'Playing beep1';
    end
    else
      FStatus := 'beep1 not loaded';
  end;

  if pressed2 and not FPrev2 then
  begin
    if FSound2Ok then
    begin
      SoundPlay(FSound2);
      FStatus := 'Playing beep2';
    end
    else
      FStatus := 'beep2 not loaded';
  end;

  FPrev1 := pressed1;
  FPrev2 := pressed2;

  if pressedM and not FPrevM then
  begin
    if (FMusicIdx = 1) and FMidi2Ok then
    begin
      MidiPlay(FMidi2);
      FMusicIdx := 2;
      FStatus := 'Music: levent';
    end
    else if FMidi1Ok then
    begin
      MidiPlay(FMidi1);
      FMusicIdx := 1;
      FStatus := 'Music: heads';
    end
    else
      FStatus := 'Music not loaded';
  end;
  FPrevM := pressedM;
end;

procedure TPCSScreen.RenderText(const R: ITextRender);
begin
  R.Clear(0);
  R.DrawString(1, 1, 'PCS DEMO', 15);
  R.DrawString(1, 3, '1: Play beep1', 15);
  R.DrawString(1, 4, '2: Play beep2', 15);
  R.DrawString(1, 5, 'M: Switch MIDI track', 15);
  R.DrawString(1, 7, 'Sound mode: ' + SoundModeName(SoundGetMode), 15);
  R.DrawString(1, 8, 'MIDI: ' + MidiGetBackendName, 15);
  if FSound1Ok then
    R.DrawString(1, 10, 'beep1: loaded', 15)
  else
    R.DrawString(1, 10, 'beep1: missing', 15);
  if FSound2Ok then
    R.DrawString(1, 11, 'beep2: loaded', 15)
  else
    R.DrawString(1, 11, 'beep2: missing', 15);

  if FMidi1Ok then
    R.DrawString(1, 12, 'heads.mid: loaded', 15)
  else
    R.DrawString(1, 12, 'heads.mid: missing', 15);
  if FMidi2Ok then
    R.DrawString(1, 13, 'levent.mid: loaded', 15)
  else
    R.DrawString(1, 13, 'levent.mid: missing', 15);

  if FStatus <> '' then
    R.DrawString(1, 15, 'Status: ' + FStatus, 15);
  R.DrawString(1, 17, 'Esc: exit', 15);
end;

end.
