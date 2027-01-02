@echo off
setlocal
cd /d "%~dp0\.."

rem Build the Windows 7 EXE edition.
rem Usage: scripts\build-win7-exe.cmd [amd64^|x64^|386^|x86^|all]
rem   (no argument)  -> windows/amd64 into dist\agent-win7-x64
rem   386 / x86      -> windows/386   into dist\agent-win7-x86
rem   all            -> build both packages
rem Go 1.20 is required: Go 1.21+ no longer supports Windows 7.

set "TARGET=%~1"
if "%TARGET%"=="" set "TARGET=amd64"
if /i "%TARGET%"=="x64" set "TARGET=amd64"
if /i "%TARGET%"=="x86" set "TARGET=386"

if /i "%TARGET%"=="amd64" goto :targets_ok
if /i "%TARGET%"=="386" goto :targets_ok
if /i "%TARGET%"=="all" goto :targets_ok

echo Unknown target architecture: %~1
echo Usage: scripts\build-win7-exe.cmd [amd64^|x64^|386^|x86^|all]
exit /b 1

:targets_ok
where go >nul 2>nul
if errorlevel 1 (
  echo Go 1.20 is required to build the EXE edition.
  exit /b 1
)

go version
go test ./...
if errorlevel 1 exit /b 1

if not exist dist mkdir dist

if /i "%TARGET%"=="all" (
  call :build amd64 agent-win7-x64
  if errorlevel 1 exit /b 1
  call :build 386 agent-win7-x86
  if errorlevel 1 exit /b 1
) else if /i "%TARGET%"=="amd64" (
  call :build amd64 agent-win7-x64
  if errorlevel 1 exit /b 1
) else (
  call :build 386 agent-win7-x86
  if errorlevel 1 exit /b 1
)

endlocal
exit /b 0

:build
rem %1 = GOARCH (amd64 or 386), %2 = output directory name under dist
set "GOOS=windows"
set "GOARCH=%~1"
set "CGO_ENABLED=0"
set "OUTDIR=dist\%~2"

if exist "%OUTDIR%" rmdir /s /q "%OUTDIR%"
mkdir "%OUTDIR%\config"
mkdir "%OUTDIR%\skills"
mkdir "%OUTDIR%\docs"

echo Building %OUTDIR% ^(windows/%GOARCH%^)
go build -trimpath -ldflags "-s -w" -o "%OUTDIR%\agent.exe" .\cmd\agent
if errorlevel 1 exit /b 1

xcopy config "%OUTDIR%\config" /E /I /Y >nul
xcopy skills "%OUTDIR%\skills" /E /I /Y >nul
copy docs\quickstart.md "%OUTDIR%\docs\quickstart.md" >nul
copy docs\build.md "%OUTDIR%\docs\build.md" >nul
copy docs\user-manual-zh.md "%OUTDIR%\docs\user-manual-zh.md" >nul
copy LICENSE "%OUTDIR%\LICENSE" >nul

certutil -hashfile "%OUTDIR%\agent.exe" SHA256 > "%OUTDIR%\checksums.txt"
echo Built %OUTDIR%
exit /b 0
