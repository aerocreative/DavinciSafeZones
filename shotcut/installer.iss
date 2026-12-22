; Builds ShotcutSafeZones-Setup.exe with Inno Setup: ISCC /DVersion=1.0.0 shotcut\installer.iss
#ifndef Version
  #define Version "0.0.0"
#endif

[Setup]
; Never change AppId: it is how a newer version finds and updates an older one.
AppId={{9BBA1ED7-F2A5-4896-A0CE-DB3AB9954C52}
AppName=ShotcutSafeZones
AppVersion={#Version}
AppPublisher=aerocreative
AppPublisherURL=https://github.com/aerocreative/davincisafezones
AppMutex=aerocreative.ShotcutSafeZones
DefaultDirName={autopf}\ShotcutSafeZones
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
SourceDir=..
OutputDir=dist
OutputBaseFilename=ShotcutSafeZones-Setup
UninstallDisplayIcon={app}\ShotcutSafeZones.exe
WizardStyle=modern

[Files]
Source: "dist\ShotcutSafeZones.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\ShotcutSafeZones"; Filename: "{app}\ShotcutSafeZones.exe"

[Run]
Filename: "{app}\ShotcutSafeZones.exe"; Description: "Open ShotcutSafeZones"; Flags: postinstall nowait skipifsilent

[UninstallDelete]
Type: files; Name: "{localappdata}\ShotcutSafeZones\settings.txt"
Type: dirifempty; Name: "{localappdata}\ShotcutSafeZones"

[Messages]
FinishedLabel=ShotcutSafeZones is installed. Open it from the Start menu whenever you're editing in Shotcut.
