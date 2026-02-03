# Textured 3D Demo (`tex3d`)

## Purpose

Runs the software textured 3D demo with a PCX texture and shader toggle (unlit/Lambert/Gouraud/Phong).

## App core + binary

- App core: `src/app/texapp.pas` (`AppTex`)
- Binary entry: `src/app/bin/tex3d.pas`

The binary sets the Basic2D surface size and runs `EngineRun(@AppTex)`.

## Run (Linux)

```sh
./compile.sh
./built/tex3d
```

## Run (DOS)

```bat
compile.bat
built\tex3d.exe
```
