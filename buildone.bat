@echo off
REM buildone.bat <sourcefile> <builddir>

SET FPC=C:\PP\BIN\GO32V2\fpc

%FPC% %1 -FE%2 -Fu.

IF ERRORLEVEL 1 GOTO FAIL
GOTO OK

:FAIL
EXIT 1

:OK
EXIT 0
