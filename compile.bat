@echo off

REM ==============================
REM  Pure DOS build script
REM ==============================

SET FPC=C:\PP\BIN\GO32V2\fpc
SET BUILD_DIR=built

echo == Building engine binaries ==

IF NOT EXIST %BUILD_DIR% mkdir %BUILD_DIR%

FOR %%F IN (src\engine\bin\*.pas) DO CALL buildone.bat %%F %BUILD_DIR%

IF ERRORLEVEL 1 GOTO BUILD_ERROR

echo == Copying assets ==

IF EXIST %BUILD_DIR%\assets rmdir /S /Q %BUILD_DIR%\assets
xcopy assets %BUILD_DIR%\assets /E /I /Y >NUL

echo == Build complete ==
GOTO END

:BUILD_ERROR
echo.
echo !!! BUILD FAILED !!!
echo.
GOTO END

:END
