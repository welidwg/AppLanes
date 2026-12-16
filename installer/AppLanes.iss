; AppLanes Inno Setup Installer
; Build after running installer\publish.ps1

#define MyAppName "AppLanes"
#define MyAppVersion "0.1.0"
#define MyAppPublisher "AppLanes"
#define MyAppExeName "AppLanes.exe"
#define ServiceName "AppLanesService"

[Setup]
AppId={{8D6E4A21-5B9B-4F6D-9B3B-1A8B7E42B901}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
LicenseFile=..\third_party\WinDivert-2.2.2-A\LICENSE
OutputDir=..\dist
OutputBaseFilename=AppLanes-Setup-{#MyAppVersion}
SetupIconFile=..\assets\branding\applanes.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\publish\Service\*"; DestDir: "{app}\Service"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\publish\App\*"; DestDir: "{app}\App"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\App\{#MyAppExeName}"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\App\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "sc.exe"; Parameters: "stop {#ServiceName}"; Flags: runhidden; StatusMsg: "Stopping existing service..."
Filename: "sc.exe"; Parameters: "delete {#ServiceName}"; Flags: runhidden
Filename: "sc.exe"; Parameters: "create {#ServiceName} binPath= ""{app}\Service\AppLanes.Service.exe"" start= auto DisplayName= ""AppLanes Routing Service"""; Flags: runhidden; StatusMsg: "Registering AppLanes service..."
Filename: "sc.exe"; Parameters: "description {#ServiceName} ""Per-application network routing service for AppLanes."""; Flags: runhidden
Filename: "sc.exe"; Parameters: "start {#ServiceName}"; Flags: runhidden; StatusMsg: "Starting AppLanes service..."
Filename: "{app}\App\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent runasoriginaluser

[UninstallRun]
Filename: "taskkill.exe"; Parameters: "/IM {#MyAppExeName} /F"; Flags: runhidden
Filename: "sc.exe"; Parameters: "stop {#ServiceName}"; Flags: runhidden
Filename: "sc.exe"; Parameters: "delete {#ServiceName}"; Flags: runhidden
Filename: "sc.exe"; Parameters: "stop WinDivert"; Flags: runhidden
Filename: "sc.exe"; Parameters: "delete WinDivert"; Flags: runhidden
Filename: "reg.exe"; Parameters: "delete HKCU\Software\Microsoft\Windows\CurrentVersion\Run /v AppLanes /f"; Flags: runhidden
Filename: "reg.exe"; Parameters: "delete HKCU\Software\Microsoft\Windows\CurrentVersion\Run /v NetLanes /f"; Flags: runhidden

[UninstallDelete]
Type: filesandordirs; Name: "{commonappdata}\AppLanes"

[Code]
procedure CurStepChanged(CurStep: TSetupStep);
var
  ResultCode: Integer;
begin
  if CurStep = ssInstall then
  begin
    Exec('taskkill.exe', '/IM AppLanes.exe /F', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Exec('taskkill.exe', '/IM NetLanes.App.exe /F', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Exec('sc.exe', 'stop {#ServiceName}', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Exec('sc.exe', 'stop NetLanesService', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Exec('sc.exe', 'delete NetLanesService', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Sleep(1000);
    Exec('sc.exe', 'stop WinDivert', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Exec('sc.exe', 'delete WinDivert', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Sleep(500);
  end;
end;
