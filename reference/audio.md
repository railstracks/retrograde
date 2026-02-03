# Audio + MIDI Reference

## Sound API

**Unit:** `src/engine/core/engsound.pas`

```pascal
procedure SoundSetMode(Mode: TSoundMode);
function SoundGetMode: TSoundMode;
procedure SoundInit;
procedure SoundShutdown;
procedure SoundUpdate;
function SoundLoadWav(const Path: String; out Sound: TSound): Boolean;
function SoundLoadPcs(const Path: String; out Sound: TSound): Boolean;
procedure SoundPlay(Sound: TSound);
```

### Descriptions
- **SoundSetMode / SoundGetMode**: Select active audio backend.
- **SoundInit / SoundShutdown**: Lifecycle for the selected audio backend.
- **SoundUpdate**: Per-frame update (required for SB/PC speaker backends).
- **SoundLoadWav**: Load WAV data into a `TSound` instance.
- **SoundLoadPcs**: Load PC speaker `.pcs` data into a `TSound` instance.
- **SoundPlay**: Play a loaded sound (one-shot).

## Sound modes

**Unit:** `src/engine/core/engsndty.pas`

```pascal
type
  TSoundMode = (
    smNone,
    smAuto,
    smSB8,
    smSB16,
    smPCSpeaker
  );
```

### Notes
- **smNone**: Disable audio stack.
- **smAuto**: Choose a best-available backend.
- **smSB8 / smSB16**: Sound Blaster 8-bit or 16-bit.
- **smPCSpeaker**: PC speaker playback.

## MIDI API

**Unit:** `src/engine/core/engmidi.pas`

```pascal
procedure MidiInit;
procedure MidiShutdown;
procedure MidiUpdate;
function MidiLoad(const Path: String; out Song: TMidiSong): Boolean;
procedure MidiPlay(Song: TMidiSong);
procedure MidiStop;
function MidiIsReady: Boolean;
function MidiGetBackendName: String;
```

### Descriptions
- **MidiInit / MidiShutdown**: Lifecycle for MIDI backend.
- **MidiUpdate**: Per-frame update for song playback.
- **MidiLoad**: Load a `.mid` file into `TMidiSong`.
- **MidiPlay / MidiStop**: Control playback.
- **MidiIsReady**: Check backend availability.
- **MidiGetBackendName**: Human-readable backend identifier.
