# Builds the three Windows programs into dist with the C# compiler that comes with Windows.
param([string]$version = "0.0.0") # 0.0.0 never looks for updates
$framework = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
New-Item -ItemType Directory -Force "$PSScriptRoot\..\dist" | Out-Null
Push-Location "$PSScriptRoot\.."
Set-Content dist\Version.cs "[assembly: System.Reflection.AssemblyVersion(`"$version`")]"
$pictures = "tiktok", "reels", "shorts" | % { "/resource:overlays\$_.png,$_.png" }
foreach ($tool in @("ShotcutSafeZones", "windows\SafeZones.cs", "shotcut\Player.cs"), @("PremiereSafeZones", "windows\SafeZones.cs", "premiere\Monitor.cs"),
    @("DavinciSafeZones-Update", "windows\ResolveUpdate.cs")) {
  $name, $files = $tool
  & "$framework\csc.exe" /nologo /target:winexe /optimize /out:dist\$name.exe /win32manifest:windows\app.manifest `
    /lib:"$framework\WPF" /r:WindowsBase.dll /r:PresentationCore.dll /r:PresentationFramework.dll /r:System.Xaml.dll `
    /r:UIAutomationClient.dll /r:UIAutomationTypes.dll /r:Accessibility.dll /r:System.Web.Extensions.dll `
    $(if ($files.Count -gt 1) { $pictures }) $files windows\Update.cs dist\Version.cs
  if ($LASTEXITCODE) { Pop-Location; throw "$name did not build" }
}
Pop-Location
