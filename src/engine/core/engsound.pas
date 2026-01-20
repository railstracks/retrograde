unit EngSound;

{$MODE OBJFPC}
{$H+}

interface

{$IFDEF USE_SDL}
uses
  sdl2;
{$ENDIF}

type
  TSoundMode = (
    smAuto,
    smSB8,
    smSB16,
    smPCSpeaker
  );

  TSound = class
  private
{$IFDEF USE_SDL}
    FDevice : TSDL_AudioDeviceID;
    FSpec   : TSDL_AudioSpec;
    FBuffer : PUInt8;
    FLength : UInt32;
{$ENDIF}
{$IFDEF GO32V2}
    FData   : PByte;
    FLength : LongInt;
    FDataBytes : LongInt;
    FSampleBits : Byte;
{$ENDIF}
  public
    constructor Create;
    destructor Destroy; override;
  end;

procedure SoundSetMode(Mode: TSoundMode);
function SoundGetMode: TSoundMode;
procedure SoundInit;
procedure SoundShutdown;
procedure SoundUpdate;
function SoundLoadWav(const Path: String; out Sound: TSound): Boolean;
procedure SoundPlay(Sound: TSound);

implementation

uses
  Classes,
  SysUtils,
  EngLog
{$IFDEF USE_SDL}
  , SdlCore
{$ENDIF}
{$IFDEF GO32V2}
  , Go32
  , Dos
  , Crt
{$ENDIF}
  ;

{$IFNDEF GO32V2}
const
  SOUND_DEBUG_PLAY = False;
{$ENDIF}

var
  SoundModeRequested : TSoundMode = smAuto;
  SoundModeActive : TSoundMode = smAuto;

procedure SoundSetMode(Mode: TSoundMode);
begin
  SoundModeRequested := Mode;
end;

function SoundGetMode: TSoundMode;
begin
  Result := SoundModeActive;
end;

function SoundModeName(Mode: TSoundMode): String;
begin
  case Mode of
    smSB8: Result := 'sb8';
    smSB16: Result := 'sb16';
    smPCSpeaker: Result := 'pcspeaker';
  else
    Result := 'auto';
  end;
end;

{$IFDEF USE_SDL}
var
  SoundReady : Boolean = False;
  SoundAcquired : Boolean = False;
  AudioStarted : Boolean = False;
{$ENDIF}

{$IFDEF GO32V2}
type
  TChannel = record
    Active : Boolean;
    Pos    : LongInt;
    Sound  : TSound;
  end;

const
  MIX_RATE = 22050;
  MIX_HALF_SAMPLES = 1024;
  MIX_BUFFER_SAMPLES = MIX_HALF_SAMPLES * 2;
  MAX_CHANNELS = 8;
  DMA_BOUNDARY_8 = $10000;
  DMA_BOUNDARY_16 = $20000;
  SOUND_DEBUG_DMA = False;
  SOUND_FORCE_DMA_PAGE0 = True;
  SOUND_WRITE_MIXER_IRQ_DMA = False;
  SOUND_DEBUG_AUDIO = False;
  SOUND_DEBUG_TEST_TONE = False;
  SOUND_DEBUG_PLAY = False;
  SOUND_DEBUG_MIX_LOGS = False;

var
  SoundReady : Boolean = False;
  SBBase     : Word = $220;
  SBIRQ      : Byte = 7;
  SBDMA      : Byte = 1;
  SBDMA16    : Byte = 5;
  DSPMajor   : Byte = 0;
  DSPMinor   : Byte = 0;
  MixSampleBits : Byte = 8;
  MixBytesPerSample : Byte = 1;
  MixHalfBytes : Word = 0;
  MixBufferBytes : Word = 0;
  OldPicMaskMaster : Byte = $FF;
  OldPicMaskSlave  : Byte = $FF;
  PicMaskSaved     : Boolean = False;
  IRQVector : Byte = 0;
  OldIRQ     : TSegInfo;
  NewIRQ     : TSegInfo;
  DmaMem     : LongInt = 0;
  DmaSeg     : Word = 0;
  DmaSel     : Word = 0;
  DmaOfs     : Word = 0;
  DmaPhys    : LongInt = 0;
  MixBuf     : PByte = nil;
  AccBuf     : PInteger = nil;
  IrqCount   : LongInt = 0;
  LastIrqCount : LongInt = 0;
  ForceMixLogged : Boolean = False;
  SingleKickLogged : Boolean = False;
  DmaCheckPort : Word = 0;
  DmaHalfCount : Word = 0;
  DmaLastCount : Word = 0;
  DmaStallTicks : Word = 0;
  DmaHalfHigh : Boolean = False;
  DmaHalfKnown : Boolean = False;
  DmaPollLogged : Boolean = False;
  DebugToneFrames : Integer = 0;
  DebugToneUsed : Boolean = False;
  DebugMixLogCount : Integer = 0;
  KickRearmPending : Boolean = False;
  KickRearmTicks : Integer = 0;
  IrqLastSeen : LongInt = 0;
  IrqStallTicks : Word = 0;
  AckLogCount : Integer = 0;
  AckPending : Boolean = False;
  AckPendingMix : Byte = 0;
  AckPending8 : Byte = 0;
  AckPending16 : Byte = 0;
  Channels   : array[0..MAX_CHANNELS - 1] of TChannel;

function ParseBlaster: Boolean;
var
  env : String;
  i   : Integer;
  num : String;
  ch  : Char;
begin
  Result := False;
  env := GetEnv('BLASTER');
  if env = '' then
    Exit;

  i := 1;
  while i <= Length(env) do
  begin
    ch := UpCase(env[i]);
    Inc(i);
    num := '';
    while (i <= Length(env)) and (env[i] > ' ') do
    begin
      if env[i] in ['0'..'9', 'A'..'F', 'a'..'f'] then
        num := num + env[i]
      else
        Break;
      Inc(i);
    end;

    if num = '' then
      Continue;

    case ch of
      'A': SBBase := StrToIntDef('$' + num, SBBase);
      'I': SBIRQ := Byte(StrToIntDef(num, SBIRQ));
      'D': SBDMA := Byte(StrToIntDef(num, SBDMA));
      'H': SBDMA16 := Byte(StrToIntDef(num, SBDMA16));
    end;
  end;

  Result := True;
end;

function DSPRead: Byte;
var
  i : LongInt;
begin
  for i := 0 to 65535 do
    if (inportb(SBBase + $0E) and $80) <> 0 then
    begin
      Result := inportb(SBBase + $0A);
      Exit;
    end;
  Result := 0;
end;

procedure DSPWrite(Value: Byte);
var
  i : LongInt;
begin
  for i := 0 to 65535 do
    if (inportb(SBBase + $0C) and $80) = 0 then
    begin
      outportb(SBBase + $0C, Value);
      Exit;
    end;
end;

function DSPReset: Boolean;
begin
  outportb(SBBase + $06, 1);
  Delay(1);
  outportb(SBBase + $06, 0);
  Result := (DSPRead = $AA);
end;

procedure MixerWrite(Reg, Value: Byte);
begin
  outportb(SBBase + $04, Reg);
  outportb(SBBase + $05, Value);
end;

function MixerRead(Reg: Byte): Byte;
begin
  outportb(SBBase + $04, Reg);
  Result := inportb(SBBase + $05);
end;

function SBIRQValue(Irq: Byte): Byte;
begin
  case Irq of
    2: Result := $01;
    5: Result := $02;
    7: Result := $04;
    10: Result := $08;
  else
    Result := $04;
  end;
end;

function SBDMA8Value(Dma: Byte): Byte;
begin
  case Dma of
    0: Result := $01;
    1: Result := $02;
    3: Result := $04;
  else
    Result := $02;
  end;
end;

function SBDMA16Value(Dma: Byte): Byte;
begin
  case Dma of
    5: Result := $00;
    6: Result := $10;
    7: Result := $20;
  else
    Result := $00;
  end;
end;

function DSPGetVersion(out Major, Minor: Byte): Boolean;
begin
  Major := 0;
  Minor := 0;
  DSPWrite($E1);
  Major := DSPRead;
  Minor := DSPRead;
  Result := Major <> 0;
end;

procedure AckIRQ;
var
  mix : Byte;
  ack8 : Boolean;
  ack16 : Boolean;
begin
  if DSPMajor >= 4 then
  begin
    mix := MixerRead($82);
    ack8 := (mix and 1) <> 0;
    ack16 := (mix and 2) <> 0;
    if ack8 then
      inportb(SBBase + $0E);
    if ack16 then
      inportb(SBBase + $0F);
    if SOUND_DEBUG_DMA then
    begin
      AckPendingMix := mix;
      AckPending8 := Ord(ack8);
      AckPending16 := Ord(ack16);
      AckPending := True;
    end;
  end
  else
    inportb(SBBase + $0E);
  if SBIRQ >= 8 then
    outportb($A0, $20);
  outportb($20, $20);
end;

procedure UnmaskIRQ;
var
  mask : Byte;
begin
  if not PicMaskSaved then
  begin
    OldPicMaskMaster := inportb($21);
    OldPicMaskSlave := inportb($A1);
    PicMaskSaved := True;
  end;

  if SBIRQ < 8 then
  begin
    mask := OldPicMaskMaster and not (1 shl SBIRQ);
    outportb($21, mask);
  end
  else
  begin
    mask := OldPicMaskSlave and not (1 shl (SBIRQ - 8));
    outportb($A1, mask);
    mask := OldPicMaskMaster and not (1 shl 2);
    outportb($21, mask);
  end;
end;

procedure SetMixFormat(Bits: Byte);
begin
  if Bits <> 16 then
    Bits := 8;
  MixSampleBits := Bits;
  MixBytesPerSample := Bits div 8;
  MixHalfBytes := MIX_HALF_SAMPLES * MixBytesPerSample;
  MixBufferBytes := MixHalfBytes * 2;
end;

function ReadDmaCount: Word;
var
  lo : Byte;
  hi : Byte;
begin
  if DmaCheckPort = 0 then
    Exit(0);

  if SoundModeActive = smSB16 then
    outportb($D8, 0)
  else
    outportb($0C, 0);

  lo := inportb(DmaCheckPort);
  hi := inportb(DmaCheckPort);
  Result := Word(lo) or (Word(hi) shl 8);
end;

function ReadDmaStatus16: Byte;
begin
  Result := inportb($D0);
end;

procedure MixToBufferU8(Dest: PByte; Count: Integer);
var
  i, ch : Integer;
  acc   : Integer;
  sample : Integer;
  pos   : LongInt;
  data  : PByte;
  len   : LongInt;
begin
  if (Dest = nil) or (Count <= 0) then
    Exit;

  FillChar(AccBuf^, Count * SizeOf(Integer), 0);

  for ch := 0 to MAX_CHANNELS - 1 do
  begin
    if not Channels[ch].Active then
      Continue;
    pos := Channels[ch].Pos;
    data := Channels[ch].Sound.FData;
    len := Channels[ch].Sound.FLength;
    if Channels[ch].Sound.FSampleBits <> 8 then
      Continue;
    for i := 0 to Count - 1 do
    begin
      if pos >= len then
      begin
        Channels[ch].Active := False;
        Break;
      end;
      sample := Integer(data[pos]) - 128;
      Inc(pos);
      AccBuf[i] := AccBuf[i] + sample;
    end;
    Channels[ch].Pos := pos;
  end;

  for i := 0 to Count - 1 do
  begin
    acc := AccBuf[i] + 128;
    if acc < 0 then acc := 0;
    if acc > 255 then acc := 255;
    Dest[i] := Byte(acc);
  end;
end;

procedure MixToBufferS16(Dest: PSmallInt; Count: Integer);
var
  i, ch : Integer;
  acc   : Integer;
  sample : Integer;
  pos   : LongInt;
  data  : PSmallInt;
  len   : LongInt;
begin
  if (Dest = nil) or (Count <= 0) then
    Exit;

  FillChar(AccBuf^, Count * SizeOf(Integer), 0);

  for ch := 0 to MAX_CHANNELS - 1 do
  begin
    if not Channels[ch].Active then
      Continue;
    pos := Channels[ch].Pos;
    data := PSmallInt(Channels[ch].Sound.FData);
    len := Channels[ch].Sound.FLength;
    if Channels[ch].Sound.FSampleBits <> 16 then
      Continue;
    for i := 0 to Count - 1 do
    begin
      if pos >= len then
      begin
        Channels[ch].Active := False;
        Break;
      end;
      sample := data[pos];
      Inc(pos);
      AccBuf[i] := AccBuf[i] + sample;
    end;
    Channels[ch].Pos := pos;
  end;

  for i := 0 to Count - 1 do
  begin
    acc := AccBuf[i];
    if acc < -32768 then acc := -32768;
    if acc > 32767 then acc := 32767;
    Dest[i] := SmallInt(acc);
  end;
end;

procedure MixToBuffer(Dest: PByte; Count: Integer);
begin
  if MixSampleBits = 16 then
    MixToBufferS16(PSmallInt(Dest), Count)
  else
    MixToBufferU8(Dest, Count);
end;

procedure DebugFillTestTone;
var
  i : Integer;
  s16 : PSmallInt;
  u8 : PByte;
  hi : Boolean;
begin
  if MixSampleBits = 16 then
  begin
    s16 := PSmallInt(MixBuf);
    for i := 0 to MIX_HALF_SAMPLES - 1 do
    begin
      hi := (i and 15) < 8;
      if hi then
        s16[i] := 12000
      else
        s16[i] := -12000;
    end;
  end
  else
  begin
    u8 := MixBuf;
    for i := 0 to MixHalfBytes - 1 do
    begin
      hi := (i and 15) < 8;
      if hi then
        u8[i] := 200
      else
        u8[i] := 56;
    end;
  end;
end;

procedure DebugLogMixStats(Half: Byte);
var
  i : Integer;
  minS : Integer;
  maxS : Integer;
  s16 : PSmallInt;
  u8 : PByte;
begin
  if not SOUND_DEBUG_MIX_LOGS then
    Exit;

  if MixSampleBits = 16 then
  begin
    s16 := PSmallInt(MixBuf);
    minS := 32767;
    maxS := -32768;
    for i := 0 to MIX_HALF_SAMPLES - 1 do
    begin
      if s16[i] < minS then minS := s16[i];
      if s16[i] > maxS then maxS := s16[i];
    end;
    if (DebugMixLogCount < 10) or ((minS = 0) and (maxS = 0)) then
    begin
      if SOUND_DEBUG_AUDIO then
        LogMsg('Sound.Mix: half=' + IntToStr(Half) +
          ' min=' + IntToStr(minS) + ' max=' + IntToStr(maxS));
      Inc(DebugMixLogCount);
    end;
  end
  else
  begin
    u8 := MixBuf;
    minS := 255;
    maxS := 0;
    for i := 0 to MixHalfBytes - 1 do
    begin
      if u8[i] < minS then minS := u8[i];
      if u8[i] > maxS then maxS := u8[i];
    end;
    if (DebugMixLogCount < 10) or ((minS = 128) and (maxS = 128)) then
    begin
      if SOUND_DEBUG_AUDIO then
        LogMsg('Sound.Mix: half=' + IntToStr(Half) +
          ' min=' + IntToStr(minS) + ' max=' + IntToStr(maxS));
      Inc(DebugMixLogCount);
    end;
  end;
end;

procedure FillHalf(Half: Byte);
begin
  if SOUND_DEBUG_TEST_TONE and (DebugToneFrames > 0) then
  begin
    DebugFillTestTone;
    Dec(DebugToneFrames);
    if SOUND_DEBUG_AUDIO then
      LogMsg('Sound.Debug: test tone fill half=' + IntToStr(Half) +
        ' remaining=' + IntToStr(DebugToneFrames));
  end
  else
    MixToBuffer(MixBuf, MIX_HALF_SAMPLES);
  DebugLogMixStats(Half);
  dosmemput(DmaSeg, DmaOfs + Word(Half) * MixHalfBytes, MixBuf^, MixHalfBytes);
end;

procedure FillNextHalf;
begin
  if DmaHalfKnown then
  begin
    if DmaHalfHigh then
      FillHalf(1)
    else
      FillHalf(0);
  end
  else
  begin
    FillHalf(0);
    FillHalf(1);
  end;
end;

procedure SBIRQHandler; interrupt;
begin
  Inc(IrqCount);
  AckIRQ;
end;

function AllocateDmaBuffer(Size: Word; Boundary: LongInt): Boolean;
var
  allocSize : LongInt;
  seg       : Word;
  sel       : Word;
  basePhys  : LongInt;
  offset    : LongInt;
  phys      : LongInt;
  tryBoundary : LongInt;
  forcePage0 : Boolean;
  attempt   : Integer;
begin
  Result := False;
  if DmaMem <> 0 then
    global_dos_free(DmaSel);

  if Boundary <= 0 then
    Exit;
  for attempt := 0 to 1 do
  begin
    forcePage0 := SOUND_FORCE_DMA_PAGE0 and (attempt = 0);
    if forcePage0 then
    begin
      tryBoundary := DMA_BOUNDARY_8;
      LogMsg('Sound.DMA: forcing page 0 allocation');
    end
    else
    begin
      tryBoundary := Boundary;
      if SOUND_FORCE_DMA_PAGE0 and (attempt = 1) then
        LogMsg('Sound.DMA: retrying without page 0 constraint');
    end;

    allocSize := Size + tryBoundary;
    DmaMem := global_dos_alloc(allocSize);
    if DmaMem = 0 then
      Continue;

    seg := DmaMem shr 16;
    sel := DmaMem and $FFFF;
    basePhys := LongInt(seg) shl 4;
    offset := 0;
    while offset < tryBoundary do
    begin
      phys := basePhys + offset;
      if (phys and (tryBoundary - 1)) <= (tryBoundary - Size) then
      begin
        if (not forcePage0) or ((phys + Size) <= DMA_BOUNDARY_8) then
          Break;
      end;
      Inc(offset, 16);
    end;

    if offset >= tryBoundary then
    begin
      global_dos_free(sel);
      DmaMem := 0;
      Continue;
    end;

    DmaSeg := seg + Word(offset shr 4);
    DmaSel := sel;
    DmaOfs := Word(offset and $F);
    DmaPhys := (LongInt(DmaSeg) shl 4) + DmaOfs;
    Result := True;
    Exit;
  end;

  if SOUND_FORCE_DMA_PAGE0 then
    LogMsg('Sound.DMA: page 0 allocation failed');
end;

procedure SetupDMA(PhysAddr: LongInt; Size: Word; Channel: Byte);
const
  AddrPorts : array[0..3] of Word = ($00, $02, $04, $06);
  CountPorts: array[0..3] of Word = ($01, $03, $05, $07);
  PagePorts : array[0..3] of Word = ($87, $83, $81, $82);
var
  page  : Byte;
  addr  : Word;
  mode  : Byte;
begin
  outportb($0A, $04 or Channel); { mask channel }
  outportb($0C, 0);             { clear flipflop }
  mode := $54 or Channel; { auto-init, read, single (increment) }
  outportb($0B, mode);
  LogMsg('Sound.DMA8: mode=' + IntToHex(mode, 2) +
    ' chan=' + IntToStr(Channel));

  addr := Word(PhysAddr and $FFFF);
  page := Byte((PhysAddr shr 16) and $FF);

  outportb(AddrPorts[Channel], addr and $FF);
  outportb(AddrPorts[Channel], addr shr 8);
  outportb(PagePorts[Channel], page);

  outportb(CountPorts[Channel], (Size - 1) and $FF);
  outportb(CountPorts[Channel], (Size - 1) shr 8);

  outportb($0A, Channel); { unmask }
end;

procedure SetupDMA16(PhysAddr: LongInt; SizeBytes: Word; Channel: Byte);
const
  AddrPorts : array[1..3] of Word = ($C4, $C8, $CC);
  CountPorts: array[1..3] of Word = ($C6, $CA, $CE);
  PagePorts : array[1..3] of Word = ($8B, $89, $8A);
var
  chan : Byte;
  page : Byte;
  pageByte : Byte;
  addr : Word;
  count : Word;
  wordAddr : LongInt;
  mode : Byte;
begin
  if (Channel < 5) or (Channel > 7) then
    Exit;
  if (SizeBytes and 1) <> 0 then
    Exit;

  chan := Channel - 4;
  wordAddr := PhysAddr shr 1;
  addr := Word(wordAddr and $FFFF);
  page := Byte((wordAddr shr 16) and $FF);
  pageByte := Byte((PhysAddr shr 16) and $FF);
  count := (SizeBytes div 2) - 1;

  LogMsg('Sound.DMA16: phys=' + IntToHex(PhysAddr, 5) +
    ' word=' + IntToHex(wordAddr, 5) +
    ' addr=' + IntToHex(addr, 4) +
    ' page=' + IntToHex(page, 2) +
    ' count=' + IntToHex(count, 4) +
    ' chan=' + IntToStr(Channel));
  if SOUND_DEBUG_DMA then
    LogMsg('Sound.DMA16: pageByte=' + IntToHex(pageByte, 2));

  outportb($D4, $04 or chan); { mask channel }
  outportb($D8, 0);           { clear flipflop }
  mode := $58 or chan; { auto-init, read, single }
  outportb($D6, mode);
  LogMsg('Sound.DMA16: mode=' + IntToHex(mode, 2));

  outportb(AddrPorts[chan], addr and $FF);
  outportb(AddrPorts[chan], addr shr 8);
  outportb(PagePorts[chan], page);

  outportb(CountPorts[chan], count and $FF);
  outportb(CountPorts[chan], count shr 8);

  outportb($D4, chan); { unmask }
  if SOUND_DEBUG_DMA then
    LogMsg('Sound.DMA16: status=' + IntToHex(ReadDmaStatus16, 2));
end;

procedure SetupDMA16Single(PhysAddr: LongInt; SizeBytes: Word; Channel: Byte);
const
  AddrPorts : array[1..3] of Word = ($C4, $C8, $CC);
  CountPorts: array[1..3] of Word = ($C6, $CA, $CE);
  PagePorts : array[1..3] of Word = ($8B, $89, $8A);
var
  chan : Byte;
  page : Byte;
  pageByte : Byte;
  addr : Word;
  count : Word;
  wordAddr : LongInt;
  mode : Byte;
begin
  if (Channel < 5) or (Channel > 7) then
    Exit;
  if (SizeBytes and 1) <> 0 then
    Exit;

  chan := Channel - 4;
  wordAddr := PhysAddr shr 1;
  addr := Word(wordAddr and $FFFF);
  page := Byte((wordAddr shr 16) and $FF);
  pageByte := Byte((PhysAddr shr 16) and $FF);
  count := (SizeBytes div 2) - 1;

  LogMsg('Sound.DMA16Single: phys=' + IntToHex(PhysAddr, 5) +
    ' word=' + IntToHex(wordAddr, 5) +
    ' addr=' + IntToHex(addr, 4) +
    ' page=' + IntToHex(page, 2) +
    ' count=' + IntToHex(count, 4) +
    ' chan=' + IntToStr(Channel));
  if SOUND_DEBUG_DMA then
    LogMsg('Sound.DMA16Single: pageByte=' + IntToHex(pageByte, 2));

  outportb($D4, $04 or chan); { mask channel }
  outportb($D8, 0);           { clear flipflop }
  mode := $48 or chan; { single, read }
  outportb($D6, mode);
  LogMsg('Sound.DMA16Single: mode=' + IntToHex(mode, 2));

  outportb(AddrPorts[chan], addr and $FF);
  outportb(AddrPorts[chan], addr shr 8);
  outportb(PagePorts[chan], page);

  outportb(CountPorts[chan], count and $FF);
  outportb(CountPorts[chan], count shr 8);

  outportb($D4, chan); { unmask }
  if SOUND_DEBUG_DMA then
    LogMsg('Sound.DMA16Single: status=' + IntToHex(ReadDmaStatus16, 2));
end;

procedure StartPlayback;
var
  tc : Integer;
  rateHi : Byte;
  rateLo : Byte;
  blkLo  : Byte;
  blkHi  : Byte;
  cmd    : Byte;
  mode   : Byte;
begin
  DSPWrite($D1); { speaker on }
  if DSPMajor >= 4 then
  begin
    rateHi := Byte(MIX_RATE shr 8);
    rateLo := Byte(MIX_RATE and $FF);
    LogMsg('Sound.DSP: rate=' + IntToStr(MIX_RATE) +
      ' hi=' + IntToHex(rateHi, 2) + ' lo=' + IntToHex(rateLo, 2));
    DSPWrite($41); { set output sample rate }
    DSPWrite(rateHi);
    DSPWrite(rateLo);
    if SoundModeActive = smSB16 then
    begin
      LogMsg('Sound.Init: SB16 16-bit mode');
      cmd := $B6; { 16-bit auto-init playback }
      mode := $10; { mono, signed }
    end
    else
    begin
      LogMsg('Sound.Init: SB16 8-bit mode');
      cmd := $C6; { 8-bit auto-init playback }
      mode := $00; { mono, unsigned }
    end;

    blkLo := Byte((MIX_BUFFER_SAMPLES - 1) and $FF);
    blkHi := Byte((MIX_BUFFER_SAMPLES - 1) shr 8);
    LogMsg('Sound.DSP: block=' + IntToHex(Word(MIX_BUFFER_SAMPLES - 1), 4) +
      ' lo=' + IntToHex(blkLo, 2) + ' hi=' + IntToHex(blkHi, 2) +
      ' cmd=' + IntToHex(cmd, 2) + ' mode=' + IntToHex(mode, 2));

    DSPWrite(cmd);
    DSPWrite(mode);
    DSPWrite(blkLo);
    DSPWrite(blkHi);
  end
  else
  begin
    LogMsg('Sound.Init: SB legacy mode');
    tc := 256 - (1000000 div MIX_RATE);
    if tc < 0 then tc := 0;
    if tc > 255 then tc := 255;

    DSPWrite($40);
    DSPWrite(Byte(tc));
    DSPWrite($1C); { 8-bit auto-init playback }
    DSPWrite(Byte((MIX_BUFFER_SAMPLES - 1) and $FF));
    DSPWrite(Byte((MIX_BUFFER_SAMPLES - 1) shr 8));
  end;
end;

procedure StartPlaybackSingle;
var
  rateHi : Byte;
  rateLo : Byte;
  blkLo  : Byte;
  blkHi  : Byte;
begin
  DSPWrite($D1); { speaker on }
  rateHi := Byte(MIX_RATE shr 8);
  rateLo := Byte(MIX_RATE and $FF);
  blkLo := Byte((MIX_BUFFER_SAMPLES - 1) and $FF);
  blkHi := Byte((MIX_BUFFER_SAMPLES - 1) shr 8);
  LogMsg('Sound.DSP: single rate=' + IntToStr(MIX_RATE) +
    ' hi=' + IntToHex(rateHi, 2) + ' lo=' + IntToHex(rateLo, 2) +
    ' block=' + IntToHex(Word(MIX_BUFFER_SAMPLES - 1), 4) +
    ' lo=' + IntToHex(blkLo, 2) + ' hi=' + IntToHex(blkHi, 2));
  DSPWrite($41); { set output sample rate }
  DSPWrite(rateHi);
  DSPWrite(rateLo);
  DSPWrite($B0); { 16-bit single-cycle playback }
  DSPWrite($10); { mono, signed }
  DSPWrite(blkLo);
  DSPWrite(blkHi);
end;

procedure KickSinglePlayback;
begin
  if SoundModeActive <> smSB16 then
    Exit;
  if IrqCount <> 0 then
    Exit;

  if not SingleKickLogged then
  begin
    if SOUND_DEBUG_PLAY then
      LogMsg('Sound.Play: no IRQs, single-cycle kick');
    SingleKickLogged := True;
  end;
  KickRearmPending := True;
  KickRearmTicks := 0;
  SetupDMA16Single(DmaPhys, MixBufferBytes, SBDMA16);
  StartPlaybackSingle;
end;

type
  TRiffHeader = packed record
    ID    : array[0..3] of Char;
    Size  : LongWord;
    Wave  : array[0..3] of Char;
  end;

  TChunkHeader = packed record
    ID   : array[0..3] of Char;
    Size : LongWord;
  end;

  TFmtChunk = packed record
    AudioFormat  : Word;
    NumChannels  : Word;
    SampleRate   : LongWord;
    ByteRate     : LongWord;
    BlockAlign   : Word;
    BitsPerSample: Word;
  end;

function MatchID(const ID: array of Char; const S: String): Boolean;
begin
  if Length(S) < 4 then
    Exit(False);
  Result := (ID[0] = S[1]) and (ID[1] = S[2]) and (ID[2] = S[3]) and (ID[3] = S[4]);
end;

function ConvertToMonoU8(
  Raw: PByte;
  RawLen: LongInt;
  const Fmt: TFmtChunk;
  out OutBuf: PByte;
  out OutLen: LongInt
): Boolean;
var
  bytesPerSample : Integer;
  inSamples      : LongInt;
  outSamples     : LongInt;
  i              : LongInt;
  srcIndex       : LongInt;
  srcBase        : LongInt;
  sample         : LongInt;
  s16            : PSmallInt;
begin
  Result := False;
  OutBuf := nil;
  OutLen := 0;

  bytesPerSample := Fmt.BitsPerSample div 8;
  if (bytesPerSample <= 0) or (Fmt.NumChannels = 0) then
    Exit;

  inSamples := RawLen div (bytesPerSample * Fmt.NumChannels);
  if inSamples <= 0 then
    Exit;

  outSamples := (Int64(inSamples) * MIX_RATE) div Fmt.SampleRate;
  if outSamples <= 0 then
    Exit;

  GetMem(OutBuf, outSamples);
  OutLen := outSamples;

  if Fmt.BitsPerSample = 8 then
  begin
    for i := 0 to outSamples - 1 do
    begin
      srcIndex := (Int64(i) * Fmt.SampleRate) div MIX_RATE;
      srcBase := srcIndex * Fmt.NumChannels;
      if Fmt.NumChannels = 1 then
        OutBuf[i] := Raw[srcBase]
      else
        OutBuf[i] := Byte((Integer(Raw[srcBase]) + Integer(Raw[srcBase + 1])) div 2);
    end;
  end
  else if Fmt.BitsPerSample = 16 then
  begin
    s16 := PSmallInt(Raw);
    for i := 0 to outSamples - 1 do
    begin
      srcIndex := (Int64(i) * Fmt.SampleRate) div MIX_RATE;
      srcBase := srcIndex * Fmt.NumChannels;
      if Fmt.NumChannels = 1 then
        sample := s16[srcBase]
      else
        sample := (s16[srcBase] + s16[srcBase + 1]) div 2;
      sample := (sample + 32768) shr 8;
      if sample < 0 then sample := 0;
      if sample > 255 then sample := 255;
      OutBuf[i] := Byte(sample);
    end;
  end
  else
    Exit;

  Result := True;
end;

function ConvertToMonoS16(
  Raw: PByte;
  RawLen: LongInt;
  const Fmt: TFmtChunk;
  out OutBuf: PSmallInt;
  out OutSamples: LongInt
): Boolean;
var
  bytesPerSample : Integer;
  inSamples      : LongInt;
  resampled      : LongInt;
  i              : LongInt;
  srcIndex       : LongInt;
  srcBase        : LongInt;
  sample         : LongInt;
  s16            : PSmallInt;
begin
  Result := False;
  OutBuf := nil;
  OutSamples := 0;

  bytesPerSample := Fmt.BitsPerSample div 8;
  if (bytesPerSample <= 0) or (Fmt.NumChannels = 0) then
    Exit;

  inSamples := RawLen div (bytesPerSample * Fmt.NumChannels);
  if inSamples <= 0 then
    Exit;

  resampled := (Int64(inSamples) * MIX_RATE) div Fmt.SampleRate;
  if resampled <= 0 then
    Exit;

  GetMem(OutBuf, resampled * SizeOf(SmallInt));
  OutSamples := resampled;

  if Fmt.BitsPerSample = 8 then
  begin
    for i := 0 to resampled - 1 do
    begin
      srcIndex := (Int64(i) * Fmt.SampleRate) div MIX_RATE;
      srcBase := srcIndex * Fmt.NumChannels;
      if Fmt.NumChannels = 1 then
        sample := Integer(Raw[srcBase]) - 128
      else
        sample := ((Integer(Raw[srcBase]) - 128) +
          (Integer(Raw[srcBase + 1]) - 128)) div 2;
      sample := sample shl 8;
      if sample < -32768 then sample := -32768;
      if sample > 32767 then sample := 32767;
      OutBuf[i] := SmallInt(sample);
    end;
  end
  else if Fmt.BitsPerSample = 16 then
  begin
    s16 := PSmallInt(Raw);
    for i := 0 to resampled - 1 do
    begin
      srcIndex := (Int64(i) * Fmt.SampleRate) div MIX_RATE;
      srcBase := srcIndex * Fmt.NumChannels;
      if Fmt.NumChannels = 1 then
        sample := s16[srcBase]
      else
        sample := (s16[srcBase] + s16[srcBase + 1]) div 2;
      if sample < -32768 then sample := -32768;
      if sample > 32767 then sample := 32767;
      OutBuf[i] := SmallInt(sample);
    end;
  end
  else
    Exit;

  Result := True;
end;

procedure DebugLogSoundData(Data: PByte; Samples: LongInt; Bits: Byte);
var
  i : Integer;
  limit : Integer;
  minS : Integer;
  maxS : Integer;
  s16 : PSmallInt;
  u8 : PByte;
  snippet : String;
begin
  if not SOUND_DEBUG_AUDIO then
    Exit;
  if (Data = nil) or (Samples <= 0) then
  begin
    LogMsg('Sound.Debug: empty buffer');
    Exit;
  end;

  limit := Samples;
  if limit > 4096 then
    limit := 4096;
  if Bits = 16 then
  begin
    s16 := PSmallInt(Data);
    minS := 32767;
    maxS := -32768;
    for i := 0 to limit - 1 do
    begin
      if s16[i] < minS then minS := s16[i];
      if s16[i] > maxS then maxS := s16[i];
    end;
    snippet := '';
    for i := 0 to 7 do
    begin
      if i >= Samples then
        Break;
      if snippet <> '' then
        snippet := snippet + ',';
      snippet := snippet + IntToStr(s16[i]);
    end;
    LogMsg('Sound.Debug: load samples=' + IntToStr(Samples) +
      ' min=' + IntToStr(minS) + ' max=' + IntToStr(maxS) +
      ' head=[' + snippet + ']');
  end
  else
  begin
    u8 := Data;
    minS := 255;
    maxS := 0;
    for i := 0 to limit - 1 do
    begin
      if u8[i] < minS then minS := u8[i];
      if u8[i] > maxS then maxS := u8[i];
    end;
    snippet := '';
    for i := 0 to 7 do
    begin
      if i >= Samples then
        Break;
      if snippet <> '' then
        snippet := snippet + ',';
      snippet := snippet + IntToStr(u8[i]);
    end;
    LogMsg('Sound.Debug: load samples=' + IntToStr(Samples) +
      ' min=' + IntToStr(minS) + ' max=' + IntToStr(maxS) +
      ' head=[' + snippet + ']');
  end;
end;

function LoadWavPCM(const Path: String; TargetBits: Byte; out Data: PByte; out Len: LongInt): Boolean;
var
  fs     : TFileStream;
  riff   : TRiffHeader;
  chunk  : TChunkHeader;
  fmt    : TFmtChunk;
  raw    : PByte;
  rawLen : LongInt;
  s16    : PSmallInt;
  outSamples : LongInt;
  foundFmt  : Boolean;
  foundData : Boolean;
  extra : LongWord;
begin
  Result := False;
  Data := nil;
  Len := 0;
  raw := nil;
  rawLen := 0;
  s16 := nil;
  outSamples := 0;
  foundFmt := False;
  foundData := False;

  if not FileExists(Path) then
  begin
    LogMsg('Sound.Load: missing file');
    Exit;
  end;

  fs := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
  try
    if fs.Size < SizeOf(TRiffHeader) then
    begin
      LogMsg('Sound.Load: file too small');
      Exit;
    end;
    fs.ReadBuffer(riff, SizeOf(riff));
    if not (MatchID(riff.ID, 'RIFF') and MatchID(riff.Wave, 'WAVE')) then
    begin
      LogMsg('Sound.Load: invalid RIFF header');
      Exit;
    end;

    while fs.Position + SizeOf(TChunkHeader) <= fs.Size do
    begin
      fs.ReadBuffer(chunk, SizeOf(chunk));
      if MatchID(chunk.ID, 'fmt ') then
      begin
        if chunk.Size < SizeOf(TFmtChunk) then
          Exit;
        fs.ReadBuffer(fmt, SizeOf(TFmtChunk));
        foundFmt := True;
        extra := chunk.Size - SizeOf(TFmtChunk);
        if extra > 0 then
          fs.Seek(extra, soFromCurrent);
      end
      else if MatchID(chunk.ID, 'data') then
      begin
        rawLen := chunk.Size;
        GetMem(raw, rawLen);
        fs.ReadBuffer(raw^, rawLen);
        foundData := True;
      end
      else
      begin
        fs.Seek(chunk.Size, soFromCurrent);
      end;

      if (chunk.Size and 1) <> 0 then
        fs.Seek(1, soFromCurrent);
    end;

    if not (foundFmt and foundData) then
    begin
      LogMsg('Sound.Load: missing fmt or data chunk');
      Exit;
    end;

    if fmt.AudioFormat <> 1 then
    begin
      LogMsg('Sound.Load: unsupported format');
      Exit;
    end;

    if TargetBits = 16 then
    begin
      if not ConvertToMonoS16(raw, rawLen, fmt, s16, outSamples) then
      begin
        LogMsg('Sound.Load: convert failed');
        Exit;
      end;
      Data := PByte(s16);
      Len := outSamples;
    end
    else
    begin
      if not ConvertToMonoU8(raw, rawLen, fmt, Data, Len) then
      begin
        LogMsg('Sound.Load: convert failed');
        Exit;
      end;
    end;

    Result := True;
  finally
    if raw <> nil then
      FreeMem(raw);
    fs.Free;
  end;
end;
{$ENDIF}

constructor TSound.Create;
begin
  inherited Create;
{$IFDEF USE_SDL}
  FDevice := 0;
  FillChar(FSpec, SizeOf(FSpec), 0);
  FBuffer := nil;
  FLength := 0;
{$ENDIF}
{$IFDEF GO32V2}
  FData := nil;
  FLength := 0;
  FDataBytes := 0;
  FSampleBits := 0;
{$ENDIF}
end;

destructor TSound.Destroy;
begin
{$IFDEF USE_SDL}
  if FDevice <> 0 then
  begin
    SDL_CloseAudioDevice(FDevice);
    FDevice := 0;
  end;
  if FBuffer <> nil then
  begin
    SDL_FreeWAV(FBuffer);
    FBuffer := nil;
    FLength := 0;
  end;
{$ENDIF}
{$IFDEF GO32V2}
  if FData <> nil then
  begin
    FreeMem(FData);
    FData := nil;
    FLength := 0;
    FDataBytes := 0;
    FSampleBits := 0;
  end;
{$ENDIF}
  inherited Destroy;
end;

procedure SoundInit;
begin
{$IFDEF USE_SDL}
  if SoundReady then
    Exit;

  SoundModeActive := SoundModeRequested;
  if SoundModeActive = smPCSpeaker then
  begin
    SoundReady := True;
    LogMsg('Sound.Init: PC speaker mode (no SDL)');
    Exit;
  end;
  LogMsg('Sound.Init: start');
  if not SdlAcquire then
  begin
    LogMsg('Sound.Init: SDL init failed: ' + StrPas(SDL_GetError));
    Exit;
  end;
  SoundAcquired := True;
  LogMsg('Sound.Init: SDL acquired');

  if SDL_WasInit(SDL_INIT_AUDIO) = 0 then
  begin
    if SDL_InitSubSystem(SDL_INIT_AUDIO) <> 0 then
    begin
      LogMsg('Sound.Init: audio init failed: ' + StrPas(SDL_GetError));
      SdlRelease;
      SoundAcquired := False;
      Exit;
    end;
    AudioStarted := True;
    LogMsg('Sound.Init: audio subsystem ready');
  end;

  SoundReady := True;
  LogMsg('Sound.Init: ready');
{$ENDIF}
{$IFDEF GO32V2}
  if SoundReady then
    Exit;

  if SoundModeRequested = smPCSpeaker then
  begin
    SoundModeActive := smPCSpeaker;
    SoundReady := True;
    LogMsg('Sound.Init: PC speaker mode (stub)');
    Exit;
  end;

  LogMsg('Sound.Init: start (SB)');
  ParseBlaster;
  LogMsg('Sound.Init: BLASTER base=' + IntToHex(SBBase, 4) +
    ' irq=' + IntToStr(SBIRQ) + ' dma=' + IntToStr(SBDMA) +
    ' hdma=' + IntToStr(SBDMA16));

  if SBDMA > 3 then
  begin
    LogMsg('Sound.Init: unsupported DMA channel, defaulting to 1');
    SBDMA := 1;
  end;

  if SBIRQ < 8 then
    IRQVector := go32_info_block.master_interrupt_controller_base + SBIRQ
  else
    IRQVector := go32_info_block.slave_interrupt_controller_base + (SBIRQ - 8);
  LogMsg('Sound.Init: IRQ vector=' + IntToStr(IRQVector));

  LogMsg('Sound.Init: DSP reset');
  if not DSPReset then
  begin
    LogMsg('Sound.Init: DSP reset failed');
    Exit;
  end;
  LogMsg('Sound.Init: DSP reset OK');
  if DSPGetVersion(DSPMajor, DSPMinor) then
    LogMsg('Sound.Init: DSP version ' + IntToStr(DSPMajor) + '.' +
      IntToStr(DSPMinor))
  else
    LogMsg('Sound.Init: DSP version unknown');

  if DSPMajor >= 4 then
  begin
    { Max out SB16 mixer volumes to avoid mute }
    MixerWrite($22, $FF); { master }
    MixerWrite($04, $FF); { voice }
    MixerWrite($32, $FF); { DAC }
    MixerWrite($28, $FF); { FM }

    LogMsg('Sound.Init: mixer irq=' + IntToHex(SBIRQValue(SBIRQ), 2) +
      ' dma=' + IntToHex(SBDMA8Value(SBDMA) or SBDMA16Value(SBDMA16), 2));
    if SOUND_WRITE_MIXER_IRQ_DMA then
    begin
      MixerWrite($80, SBIRQValue(SBIRQ));
      MixerWrite($81, SBDMA8Value(SBDMA) or SBDMA16Value(SBDMA16));
    end
    else
      LogMsg('Sound.Init: mixer IRQ/DMA write skipped');
    LogMsg('Sound.Init: mixer read irq=' + IntToHex(MixerRead($80), 2) +
      ' dma=' + IntToHex(MixerRead($81), 2));
  end;

  SoundModeActive := SoundModeRequested;
  if SoundModeActive = smAuto then
  begin
    if DSPMajor >= 4 then
      SoundModeActive := smSB16
    else
      SoundModeActive := smSB8;
  end;

  if (SoundModeActive = smSB16) and (DSPMajor < 4) then
  begin
    LogMsg('Sound.Init: SB16 requested but not supported, falling back to SB8');
    SoundModeActive := smSB8;
  end;

  if SoundModeActive = smSB16 then
  begin
    if (SBDMA16 < 5) or (SBDMA16 > 7) then
    begin
      LogMsg('Sound.Init: invalid SB16 DMA, defaulting to 5');
      SBDMA16 := 5;
    end;
    SetMixFormat(16);
  end
  else
    SetMixFormat(8);
  LogMsg('Sound.Init: mode=' + SoundModeName(SoundModeActive) +
    ' bits=' + IntToStr(MixSampleBits));

  LogMsg('Sound.Init: DMA buffer alloc');
  if SoundModeActive = smSB16 then
  begin
    if not AllocateDmaBuffer(MixBufferBytes, DMA_BOUNDARY_16) then
    begin
      LogMsg('Sound.Init: DMA buffer alloc failed');
      Exit;
    end;
  end
  else if not AllocateDmaBuffer(MixBufferBytes, DMA_BOUNDARY_8) then
  begin
    LogMsg('Sound.Init: DMA buffer alloc failed');
    Exit;
  end;
  LogMsg('Sound.Init: DMA buffer OK');

  LogMsg('Sound.Init: mix buffers alloc');
  GetMem(MixBuf, MixHalfBytes);
  GetMem(AccBuf, MIX_HALF_SAMPLES * SizeOf(Integer));
  FillChar(MixBuf^, MixHalfBytes, 0);
  FillChar(AccBuf^, MIX_HALF_SAMPLES * SizeOf(Integer), 0);
  FillChar(Channels, SizeOf(Channels), 0);
  LogMsg('Sound.Init: mix buffers OK');

  LogMsg('Sound.Init: DMA ptr seg=' + IntToHex(DmaSeg, 4) +
    ' ofs=' + IntToHex(DmaOfs, 4) +
    ' sel=' + IntToHex(DmaSel, 4) +
    ' phys=' + IntToHex(DmaPhys, 5));

  LogMsg('Sound.Init: DMA clear');
  if MixSampleBits = 8 then
    dosmemfillchar(DmaSeg, DmaOfs, MixBufferBytes, Chr(128))
  else
    dosmemfillchar(DmaSeg, DmaOfs, MixBufferBytes, #0);
  LogMsg('Sound.Init: DMA clear OK');

  IrqCount := 0;
  LastIrqCount := 0;
  IrqLastSeen := 0;
  IrqStallTicks := 0;
  AckLogCount := 0;
  AckPending := False;
  AckPendingMix := 0;
  AckPending8 := 0;
  AckPending16 := 0;
  ForceMixLogged := False;
  SingleKickLogged := False;

  LogMsg('Sound.Init: prefill');
  dosmemput(DmaSeg, DmaOfs, MixBuf^, MixHalfBytes);
  dosmemput(DmaSeg, DmaOfs + MixHalfBytes, MixBuf^, MixHalfBytes);
  LogMsg('Sound.Init: prefill OK');

  LogMsg('Sound.Init: lock data/code');
  lock_data(Channels, SizeOf(Channels));
  lock_data(MixBuf^, MixHalfBytes);
  lock_data(AccBuf^, MIX_HALF_SAMPLES * SizeOf(Integer));
  { DOS memory is accessed via dosmemselector; no lock needed here. }
  lock_code(@SBIRQHandler, 4096);
  lock_code(@MixToBuffer, 4096);
  lock_code(@MixToBufferU8, 4096);
  lock_code(@MixToBufferS16, 4096);
  lock_code(@FillHalf, 4096);
  LogMsg('Sound.Init: lock OK');

  LogMsg('Sound.Init: install IRQ handler');
  disable;
  get_pm_interrupt(IRQVector, OldIRQ);
  NewIRQ.segment := get_cs;
  NewIRQ.offset := @SBIRQHandler;
  set_pm_interrupt(IRQVector, NewIRQ);
  enable;
  LogMsg('Sound.Init: IRQ handler OK');

  LogMsg('Sound.Init: PIC unmask');
  UnmaskIRQ;
  LogMsg('Sound.Init: PIC unmask OK');

  LogMsg('Sound.Init: DMA start');
  if SoundModeActive = smSB16 then
    SetupDMA16((LongInt(DmaSeg) shl 4) + DmaOfs, MixBufferBytes, SBDMA16)
  else
    SetupDMA((LongInt(DmaSeg) shl 4) + DmaOfs, MixBufferBytes, SBDMA);
  StartPlayback;
  LogMsg('Sound.Init: playback started');

  DmaCheckPort := 0;
  if SoundModeActive = smSB16 then
    DmaCheckPort := Word(((SBDMA16 and 3) shl 2) + $C2)
  else
    DmaCheckPort := Word((SBDMA shl 1) + 1);
  DmaHalfCount := (MixBufferBytes div MixBytesPerSample) div 2;
  DmaLastCount := $FFFF;
  DmaStallTicks := 0;
  DmaHalfKnown := False;
  DmaPollLogged := False;
  if SOUND_DEBUG_DMA then
    LogMsg('Sound.DMA: poll port=' + IntToHex(DmaCheckPort, 4) +
      ' half=' + IntToHex(DmaHalfCount, 4));

  SoundReady := True;
  LogMsg('Sound.Init: ready (SB)');
{$ENDIF}
end;

procedure SoundShutdown;
begin
{$IFDEF USE_SDL}
  LogMsg('Sound.Shutdown: start');
  SoundReady := False;
  if SoundModeActive = smPCSpeaker then
  begin
    LogMsg('Sound.Shutdown: PC speaker mode');
    Exit;
  end;
  if AudioStarted then
  begin
    SDL_QuitSubSystem(SDL_INIT_AUDIO);
    AudioStarted := False;
  end;
  if SoundAcquired then
  begin
    SdlRelease;
    SoundAcquired := False;
  end;
  LogMsg('Sound.Shutdown: done');
{$ENDIF}
{$IFDEF GO32V2}
  if not SoundReady then
    Exit;

  LogMsg('Sound.Shutdown: start (SB)');
  SoundReady := False;
  if SoundModeActive = smPCSpeaker then
  begin
    LogMsg('Sound.Shutdown: PC speaker mode');
    Exit;
  end;

  if SoundModeActive = smSB16 then
    DSPWrite($D5) { halt 16-bit DMA }
  else
    DSPWrite($D0); { halt 8-bit DMA }
  DSPWrite($D3); { speaker off }

  disable;
  set_pm_interrupt(IRQVector, OldIRQ);
  enable;
  if PicMaskSaved then
  begin
    outportb($21, OldPicMaskMaster);
    outportb($A1, OldPicMaskSlave);
    PicMaskSaved := False;
  end;

  if MixBuf <> nil then
  begin
    FreeMem(MixBuf);
    MixBuf := nil;
  end;
  if AccBuf <> nil then
  begin
    FreeMem(AccBuf);
    AccBuf := nil;
  end;

  if DmaMem <> 0 then
  begin
    global_dos_free(DmaSel);
    DmaMem := 0;
  end;

  LogMsg('Sound.Shutdown: done (SB)');
{$ENDIF}
end;

procedure SoundUpdate;
{$IFDEF GO32V2}
var
  current : LongInt;
  ch : Integer;
  anyActive : Boolean;
  dmaCount : Word;
  dmaHigh  : Boolean;
  ackPending : Boolean;
  ackMix : Byte;
  ack8 : Byte;
  ack16 : Byte;
begin
  if not SoundReady then
    Exit;
  if SoundModeActive = smPCSpeaker then
    Exit;

  anyActive := False;
  for ch := 0 to MAX_CHANNELS - 1 do
  begin
    if Channels[ch].Active then
    begin
      anyActive := True;
      Break;
    end;
  end;

  disable;
  current := IrqCount;
  ackPending := AckPending;
  ackMix := AckPendingMix;
  ack8 := AckPending8;
  ack16 := AckPending16;
  AckPending := False;
  enable;

  if SOUND_DEBUG_DMA and ackPending and (AckLogCount < 8) then
  begin
    LogMsg('Sound.IRQ: mix=' + IntToHex(ackMix, 2) +
      ' ack8=' + IntToStr(ack8) +
      ' ack16=' + IntToStr(ack16));
    Inc(AckLogCount);
  end;

  if current = 0 then
  begin
    if anyActive then
    begin
      if not DmaPollLogged then
      begin
        LogMsg('Sound.Update: no IRQs, polling DMA');
        DmaPollLogged := True;
      end;
      if DmaCheckPort <> 0 then
      begin
        dmaCount := ReadDmaCount;
        dmaHigh := dmaCount >= DmaHalfCount;
        if not DmaHalfKnown then
        begin
          DmaHalfHigh := dmaHigh;
          DmaHalfKnown := True;
          DmaLastCount := dmaCount;
        end
        else
        begin
          if dmaCount = DmaLastCount then
          begin
            if DmaStallTicks < 65535 then
              Inc(DmaStallTicks);
            if (DmaStallTicks = 60) and SOUND_DEBUG_DMA then
              LogMsg('Sound.DMA: count stuck at ' + IntToHex(dmaCount, 4));
          end
          else
            DmaStallTicks := 0;

          if dmaHigh <> DmaHalfHigh then
          begin
            DmaHalfHigh := dmaHigh;
            if dmaHigh then
              FillHalf(1)
            else
              FillHalf(0);
            if SOUND_DEBUG_DMA then
              LogMsg('Sound.DMA: count=' + IntToHex(dmaCount, 4) +
                ' half=' + IntToStr(Ord(dmaHigh)));
          end;
          DmaLastCount := dmaCount;
        end;
      end
      else
      begin
        if not ForceMixLogged then
        begin
          LogMsg('Sound.Update: no IRQs, forcing mix');
          ForceMixLogged := True;
        end;
        FillHalf(0);
        FillHalf(1);
      end;
      Exit;
    end;
  end;

  if (current > 0) and anyActive then
  begin
    if current <> IrqLastSeen then
    begin
      IrqLastSeen := current;
      IrqStallTicks := 0;
    end
    else
    begin
      if IrqStallTicks < 65535 then
        Inc(IrqStallTicks);
      if (IrqStallTicks = 120) then
      begin
        if SOUND_DEBUG_DMA then
          LogMsg('Sound.IRQ: stall, restarting DMA');
        if SoundModeActive = smSB16 then
          DSPWrite($D5)
        else
          DSPWrite($D0);
        if SoundModeActive = smSB16 then
          SetupDMA16(DmaPhys, MixBufferBytes, SBDMA16)
        else
          SetupDMA((LongInt(DmaSeg) shl 4) + DmaOfs, MixBufferBytes, SBDMA);
        StartPlayback;
        DmaHalfKnown := False;
        DmaLastCount := $FFFF;
        DmaStallTicks := 0;
        DmaPollLogged := False;
        KickRearmPending := False;
        KickRearmTicks := 0;
        IrqLastSeen := current;
        IrqStallTicks := 0;
        LastIrqCount := current;
      end;
    end;
  end
  else
  begin
    IrqLastSeen := current;
    IrqStallTicks := 0;
  end;

  if KickRearmPending then
  begin
    Inc(KickRearmTicks);
    if current > 0 then
    begin
      LogMsg('Sound.Kick: rearming auto-init');
      if SoundModeActive = smSB16 then
        SetupDMA16(DmaPhys, MixBufferBytes, SBDMA16)
      else
        SetupDMA((LongInt(DmaSeg) shl 4) + DmaOfs, MixBufferBytes, SBDMA);
      StartPlayback;
      DmaHalfKnown := False;
      DmaLastCount := $FFFF;
      DmaStallTicks := 0;
      DmaPollLogged := False;
      KickRearmPending := False;
    end
    else if (KickRearmTicks = 60) then
      LogMsg('Sound.Kick: still waiting for IRQs');
  end;

  while LastIrqCount < current do
  begin
    FillHalf(0);
    FillHalf(1);
    Inc(LastIrqCount);
  end;
end;
{$ELSE}
begin
end;
{$ENDIF}

function SoundLoadWav(const Path: String; out Sound: TSound): Boolean;
{$IFDEF USE_SDL}
var
  wavSpec : TSDL_AudioSpec;
  wavBuf  : PUInt8;
  wavLen  : UInt32;
{$ENDIF}
{$IFDEF GO32V2}
var
  data : PByte;
  len  : LongInt;
{$ENDIF}
begin
  Sound := nil;
  Result := False;
{$IFDEF USE_SDL}
  if not SoundReady then
  begin
    LogMsg('Sound.Load: not ready');
    Exit;
  end;

  if SoundModeActive = smPCSpeaker then
  begin
    LogMsg('Sound.Load: PC speaker not supported');
    Exit;
  end;

  wavBuf := nil;
  wavLen := 0;
  FillChar(wavSpec, SizeOf(wavSpec), 0);

  LogMsg('Sound.Load: ' + Path);
  if SDL_LoadWAV(PChar(AnsiString(Path)), @wavSpec, @wavBuf, @wavLen) = nil then
  begin
    LogMsg('Sound.Load: failed: ' + StrPas(SDL_GetError));
    Exit;
  end;

  Sound := TSound.Create;
  Sound.FSpec := wavSpec;
  Sound.FBuffer := wavBuf;
  Sound.FLength := wavLen;

  Sound.FDevice := SDL_OpenAudioDevice(nil, 0, @wavSpec, nil, 0);
  if Sound.FDevice = 0 then
  begin
    LogMsg('Sound.Load: open device failed: ' + StrPas(SDL_GetError));
    Sound.Free;
    Sound := nil;
    Exit;
  end;

  LogMsg('Sound.Load: ok len=' + IntToStr(wavLen) +
    ' freq=' + IntToStr(wavSpec.freq) +
    ' ch=' + IntToStr(wavSpec.channels));

  Result := True;
{$ENDIF}
{$IFDEF GO32V2}
  if not SoundReady then
  begin
    LogMsg('Sound.Load: not ready');
    Exit;
  end;

  if SoundModeActive = smPCSpeaker then
  begin
    LogMsg('Sound.Load: PC speaker not supported');
    Exit;
  end;

  LogMsg('Sound.Load: ' + Path);
  if not LoadWavPCM(Path, MixSampleBits, data, len) then
  begin
    LogMsg('Sound.Load: failed');
    Exit;
  end;

  Sound := TSound.Create;
  Sound.FData := data;
  Sound.FLength := len;
  Sound.FSampleBits := MixSampleBits;
  Sound.FDataBytes := len * MixBytesPerSample;
  lock_data(Sound.FData^, Sound.FDataBytes);
  DebugLogSoundData(Sound.FData, Sound.FLength, Sound.FSampleBits);
  LogMsg('Sound.Load: ok samples=' + IntToStr(len) +
    ' rate=' + IntToStr(MIX_RATE) + ' bits=' + IntToStr(MixSampleBits));

  Result := True;
{$ENDIF}
end;

procedure SoundPlay(Sound: TSound);
{$IFDEF GO32V2}
var
  ch : Integer;
{$ENDIF}
begin
{$IFDEF USE_SDL}
  if (Sound = nil) or (Sound.FDevice = 0) then
  begin
    if SOUND_DEBUG_PLAY then
      LogMsg('Sound.Play: invalid sound');
    Exit;
  end;

  if SoundModeActive = smPCSpeaker then
  begin
    if SOUND_DEBUG_PLAY then
      LogMsg('Sound.Play: PC speaker not supported');
    Exit;
  end;

  if SOUND_DEBUG_PLAY then
    LogMsg('Sound.Play: queue len=' + IntToStr(Sound.FLength));
  SDL_ClearQueuedAudio(Sound.FDevice);
  SDL_QueueAudio(Sound.FDevice, Sound.FBuffer, Sound.FLength);
  SDL_PauseAudioDevice(Sound.FDevice, 0);
{$ENDIF}
{$IFDEF GO32V2}
  if not SoundReady then
  begin
    if SOUND_DEBUG_PLAY then
      LogMsg('Sound.Play: not ready');
    Exit;
  end;

  if SoundModeActive = smPCSpeaker then
  begin
    if SOUND_DEBUG_PLAY then
      LogMsg('Sound.Play: PC speaker not supported');
    Exit;
  end;

  if (Sound = nil) or (Sound.FData = nil) or (Sound.FLength <= 0) then
  begin
    if SOUND_DEBUG_PLAY then
      LogMsg('Sound.Play: invalid sound');
    Exit;
  end;
  if Sound.FSampleBits <> MixSampleBits then
  begin
    if SOUND_DEBUG_PLAY then
      LogMsg('Sound.Play: sample format mismatch');
    Exit;
  end;

  if SOUND_DEBUG_PLAY then
    LogMsg('Sound.Play: start irq=' + IntToStr(IrqCount));
  DebugMixLogCount := 0;
  if SOUND_DEBUG_TEST_TONE and (not DebugToneUsed) then
  begin
    DebugToneFrames := 8;
    DebugToneUsed := True;
    LogMsg('Sound.Debug: scheduling test tone');
  end;
  disable;
  for ch := 0 to MAX_CHANNELS - 1 do
  begin
    if not Channels[ch].Active then
    begin
      Channels[ch].Active := True;
      Channels[ch].Pos := 0;
      Channels[ch].Sound := Sound;
      if IrqCount > 0 then
        FillNextHalf
      else
      begin
        FillHalf(0);
        FillHalf(1);
        KickSinglePlayback;
      end;
      enable;
      Exit;
    end;
  end;

  Channels[0].Active := True;
  Channels[0].Pos := 0;
  Channels[0].Sound := Sound;
  if IrqCount > 0 then
    FillNextHalf
  else
  begin
    FillHalf(0);
    FillHalf(1);
    KickSinglePlayback;
  end;
  enable;
{$ENDIF}
end;

end.
