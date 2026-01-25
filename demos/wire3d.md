# Wireframe 3D Demo (`wire3d`)

## Purpose

Runs the software wireframe 3D demo with a rotating cube and camera orbit.

## App core + binary

- App core: `src/app/wireapp.pas` (`AppWire`)
- Binary entry: `src/app/bin/wire3d.pas`

The binary sets the Basic2D surface size and runs `EngineRun(@AppWire)`.

## Run (Linux)

```sh
./compile.sh
./built/wire3d
```

## Run (DOS)

```bat
compile.bat
built\wire3d.exe
```
