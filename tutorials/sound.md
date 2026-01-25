# Tutorial: Sound (SDL + Sound Blaster)

## Goal

Load and play WAV files using the engine sound facade.

## Key APIs

- `SoundSetMode` and `SoundLoadWav` in `EngSound`
- `TSoundMode` and `TSound` in `EngSndTy`

## Example

```pascal
var
  Bounce: TSound;
begin
  if SoundLoadWav('assets/wav/bounce.wav', Bounce) then
    SoundPlay(Bounce);
end;
```

## Notes

- Set the mode **before** `EngineRun` (e.g., `SoundSetMode(smSB16)`).
- `SoundUpdate` is called by the screen manager each frame.
- For DOS:
  - SB16 uses 16-bit PCM WAVs (mono).
  - SB8 uses 8-bit PCM WAVs (mono).
- SDL can load standard WAV files and plays via queued audio.

