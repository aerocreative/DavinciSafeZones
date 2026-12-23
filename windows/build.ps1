# Builds dist\ShotcutSafeZones.exe and dist\PremiereSafeZones.exe with the C# compiler that comes with Windows.
$framework = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
New-Item -ItemType Directory -Force "$PSScriptRoot\..\dist" | Out-Null
foreach ($tool in @("ShotcutSafeZones", "shotcut\Player.cs"), @("PremiereSafeZones", "premiere\Monitor.cs")) {
  Push-Location "$PSScriptRoot\.."
  & "$framework\csc.exe" /nologo /target:winexe /optimize /out:dist\$($tool[0]).exe /win32manifest:windows\app.manifest `
    /lib:"$framework\WPF" /r:WindowsBase.dll /r:PresentationCore.dll /r:PresentationFramework.dll /r:System.Xaml.dll `
    /r:UIAutomationClient.dll /r:UIAutomationTypes.dll /r:Accessibility.dll `
    /resource:overlays\tiktok.png,tiktok.png /resource:overlays\reels.png,reels.png /resource:overlays\shorts.png,shorts.png `
    windows\SafeZones.cs $tool[1]
  $failed = $LASTEXITCODE
  Pop-Location
  if ($failed) { throw "$($tool[0]) did not build" }
}
