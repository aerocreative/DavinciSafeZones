@echo off
rem Copies DavinciSafeZones into DaVinci Resolve. Run it again to update.
setlocal
set "SUPPORT=%PROGRAMDATA%\Blackmagic Design\DaVinci Resolve\Support"
if not exist "%SUPPORT%\" (
    echo DaVinci Resolve was not found on this PC.
    pause
    exit /b 1
)
if not exist "%SUPPORT%\DavinciSafeZones\" mkdir "%SUPPORT%\DavinciSafeZones" || goto failed
if not exist "%SUPPORT%\Workflow Integration Plugins\" mkdir "%SUPPORT%\Workflow Integration Plugins" || goto failed
copy /y "%~dp0overlays\*.png" "%SUPPORT%\DavinciSafeZones\" >nul || goto failed
copy /y "%~dp0DavinciSafeZones.lua" "%SUPPORT%\Workflow Integration Plugins\" >nul || goto failed
echo Installed. Restart Resolve, then open Workspace, Workflow Integrations, DavinciSafeZones.
pause
exit /b 0
:failed
echo Something could not be copied, so the install is not finished.
pause
exit /b 1
