; Builds the installer of one tool with Inno Setup: ISCC /DVersion=1.0.0 /DTool=ShotcutSafeZones windows\installer.iss
#ifndef Version
  #define Version "0.0.0"
#endif

; Never change an Id: it is how a newer version finds and updates an older one.
#if Tool == "ShotcutSafeZones"
  #define Id "9BBA1ED7-F2A5-4896-A0CE-DB3AB9954C52"
  #define Editor "Shotcut"
#else
  #define Id "91C8F21D-791B-427A-B783-6E351FE541DA"
  #define Editor "Premiere Pro"
#endif

[Setup]
AppId={{{#Id}}
AppName={#Tool}
AppVersion={#Version}
AppPublisher=aerocreative
AppPublisherURL=https://github.com/aerocreative/SafeZonesOverlay
AppMutex=aerocreative.{#Tool}
DefaultDirName={autopf}\{#Tool}
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
SourceDir=..
OutputDir=dist
OutputBaseFilename={#Tool}-Setup
UninstallDisplayIcon={app}\{#Tool}.exe
WizardStyle=modern

[Files]
Source: "dist\{#Tool}.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#Tool}"; Filename: "{app}\{#Tool}.exe"

[Run]
Filename: "{app}\{#Tool}.exe"; Description: "Open {#Tool}"; Flags: postinstall nowait skipifsilent
; After an update that the tool itself started.
Filename: "{app}\{#Tool}.exe"; Flags: nowait; Check: Updating

[UninstallDelete]
Type: files; Name: "{localappdata}\{#Tool}\settings.txt"
Type: files; Name: "{localappdata}\{#Tool}\skip.txt"
Type: dirifempty; Name: "{localappdata}\{#Tool}"

[Messages]
FinishedLabel={#Tool} is installed. Open it from the Start menu whenever you're editing in {#Editor}.

[Code]
function Updating: Boolean;
begin
  Result := ExpandConstant('{param:update|0}') = '1';
end;
