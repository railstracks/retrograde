@echo off

echo Preparing build source...

IF NOT EXIST buildsrc mkdir buildsrc

REM --- Engine: bin ---
copy src\app\bin\*.pas buildsrc >NUL

REM --- Engine: core ---
copy src\engine\core\*.pas buildsrc >NUL

REM --- Engine: input ---
copy src\engine\input\*.pas buildsrc >NUL

REM --- Engine: platform ---
copy src\engine\platform\*.pas buildsrc >NUL

REM --- Engine: render ---
copy src\engine\render\*.pas buildsrc >NUL

REM --- App ---
copy src\app\*.pas buildsrc >NUL
copy src\app\screens\*.pas buildsrc >NUL
copy src\app\actors\*.pas buildsrc >NUL

IF NOT EXIST buildsrc\svga2d.pas GOTO BUILD_ERROR
IF NOT EXIST buildsrc\wire3d.pas GOTO BUILD_ERROR
IF NOT EXIST buildsrc\solid3d.pas GOTO BUILD_ERROR
IF NOT EXIST buildsrc\tex3d.pas GOTO BUILD_ERROR
IF NOT EXIST buildsrc\cga2d.pas GOTO BUILD_ERROR
IF NOT EXIST buildsrc\ega2d.pas GOTO BUILD_ERROR
IF NOT EXIST buildsrc\vga2d.pas GOTO BUILD_ERROR
IF NOT EXIST buildsrc\pcsdemo.pas GOTO BUILD_ERROR

echo Building...

IF NOT EXIST built mkdir built

CALL buildone.bat buildsrc\svga2d.pas built
CALL buildone.bat buildsrc\wire3d.pas built
CALL buildone.bat buildsrc\solid3d.pas built
CALL buildone.bat buildsrc\tex3d.pas built
CALL buildone.bat buildsrc\cga2d.pas built
CALL buildone.bat buildsrc\ega2d.pas built
CALL buildone.bat buildsrc\vga2d.pas built
CALL buildone.bat buildsrc\pcsdemo.pas built
IF ERRORLEVEL 1 GOTO BUILD_ERROR

echo Build complete.
GOTO END

:BUILD_ERROR
echo.
echo !!! BUILD FAILED !!!
echo.
GOTO END

:END
