; Builds DavinciSafeZones-Setup.exe with Inno Setup: ISCC /DVersion=1.0.0 installer.iss
#ifndef Version
  #define Version "0.0.0"
#endif
#define Support "{commonappdata}\Blackmagic Design\DaVinci Resolve\Support"

[Setup]
; Never change AppId: it is how a newer version finds and updates an older one.
AppId={{01BD9434-A5AB-485D-9350-955F291E4A76}
AppName=DavinciSafeZones
AppVersion={#Version}
AppPublisher=aerocreative
AppPublisherURL=https://github.com/aerocreative/SafeZonesOverlay
DefaultDirName={#Support}\DavinciSafeZones
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=dist
OutputBaseFilename=DavinciSafeZones-Setup
WizardStyle=modern

[Files]
Source: "overlays\*.png"; DestDir: "{app}"; Flags: ignoreversion
Source: "dist\DavinciSafeZones-Update.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "DavinciSafeZones.lua"; DestDir: "{#Support}\Workflow Integration Plugins"; Flags: ignoreversion

[UninstallDelete]
Type: files; Name: "{app}\settings.txt"
Type: files; Name: "{app}\skip.txt"

[Messages]
FinishedLabel=DavinciSafeZones is installed.%n%nRestart DaVinci Resolve. You'll find it under Workspace > Workflow Integrations.

[Code]
function InitializeSetup: Boolean;
begin
  Result := DirExists(ExpandConstant('{#Support}'));
  if not Result then
    SuppressibleMsgBox('This PC doesn''t seem to have DaVinci Resolve. Install DaVinci Resolve Studio, open it once, then run this installer again.', mbError, MB_OK, IDOK);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssDone) and (ExpandConstant('{param:update|0}') = '1') then
    SuppressibleMsgBox('DavinciSafeZones {#Version} is installed. Close its panel in Resolve and open it again to use it.', mbInformation, MB_OK, IDOK);
end;
