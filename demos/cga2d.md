# CGA 2D Demo (`cga2d`)

## Purpose

Runs the Basic2D demo screen in CGA Mode 04h (320x200, 4 colors).

## App core + binary

- App core: `src/app/cgaapp.pas` (`AppCGA`)
- Binary entry: `src/app/bin/cga2d.pas`

The binary sets `SetBasic2DSize(320, 200)` and `SetBasic2DVideoMode(vmCGA)`, then runs `EngineRun(@AppCGA)`.

## Run (Linux)

```sh
./compile.sh
./built/cga2d
```

## Run (DOS)

```bat
compile.bat
built\cga2d.exe
```
