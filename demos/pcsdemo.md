# PC Speaker Demo (`pcsdemo`)

## Purpose

Runs the text-mode PC speaker demo that plays `.pcs` tone sequences and MIDI background tracks.

## App core + binary

- App core: `src/app/pcsapp.pas` (`AppPCS`)
- Binary entry: `src/app/bin/pcsdemo.pas`

The binary sets `SoundSetMode(smPCSpeaker)`, then runs `EngineRun(@AppPCS)`.

## Assets

- `assets/pcs/beep1.pcs`
- `assets/pcs/beep2.pcs`
- `assets/mid/heads.mid`
- `assets/mid/levent.mid`

## Controls

- `1` / `2`: play the two PC speaker tone sequences
- `M`: toggle between MIDI tracks

## Run (Linux)

```sh
./compile.sh
./built/pcsdemo
```

## Run (DOS)

```bat
compile.bat
built\pcsdemo.exe
```
