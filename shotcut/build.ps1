# Builds dist\ShotcutSafeZones.exe with the C# compiler that comes with Windows.
$framework = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
New-Item -ItemType Directory -Force "$PSScriptRoot\..\dist" | Out-Null
Push-Location "$PSScriptRoot\.."
& "$framework\csc.exe" /nologo /target:winexe /optimize /out:dist\ShotcutSafeZones.exe /win32manifest:shotcut\app.manifest `
  /lib:"$framework\WPF" /r:WindowsBase.dll /r:PresentationCore.dll /r:PresentationFramework.dll /r:System.Xaml.dll `
  /r:UIAutomationClient.dll /r:UIAutomationTypes.dll `
  /resource:overlays\tiktok.png,tiktok.png /resource:overlays\reels.png,reels.png /resource:overlays\shorts.png,shorts.png `
  shotcut\SafeZones.cs
$failed = $LASTEXITCODE
Pop-Location
if ($failed) { throw "ShotcutSafeZones did not build" }
