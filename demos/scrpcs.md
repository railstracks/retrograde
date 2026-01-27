# Screen: `scrpcs`

## Purpose

Text-mode screen that demonstrates PC speaker playback using `.pcs` tone files and MIDI background playback.

## Location

- `src/app/screens/scrpcs.pas`

## Used by

- `pcsdemo`

## Notes

- Render mode: Text
- Uses `SoundLoadPcs` and `SoundPlay` to trigger tone sequences
- Loads MIDI tracks and toggles between them with `M`
