@echo off

REM buildone.bat <sourcefile> <builddir>

SET FPC=C:\PP\BIN\GO32V2\fpc

%FPC% %1 -FE%2 -Fu.\src\engine\core -Fu.\src\engine\platform -Fu.\src\engine\input -Fu.\src\app

IF ERRORLEVEL 1 EXIT /B 1
EXIT /B 0
