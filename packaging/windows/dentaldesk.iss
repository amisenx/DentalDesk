; DentalDesk Windows installer.
; Compile on Windows with packaging\windows\build-installer.ps1
; (Inno Setup 6.3 or newer). The Flutter Windows app cannot be built on Linux.

#define AppName "DentalDesk"
#define AppVersion "1.0.0"
#define AppPublisher "DentalDesk"
#define AppExe "dentaldesk.exe"

[Setup]
AppId={{7C4E9A21-5B18-4D63-A0E4-6F2B8C1D90A7}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL=https://github.com/amisenx/DentalDesk
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
OutputDir=..\..\windows
OutputBaseFilename=Application-Setup
SetupIconFile=app_icon.ico
UninstallDisplayIcon={app}\bin\app_icon.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
PrivilegesRequired=admin
VersionInfoVersion=1.0.0.0
VersionInfoCompany={#AppPublisher}
VersionInfoDescription=DentalDesk Setup
VersionInfoProductName={#AppName}
VersionInfoProductVersion=1.0.0.0

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a desktop icon"; GroupDescription: "Additional icons:"

[Files]
Source: "payload\client\*"; DestDir: "{app}\client"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "payload\backend\dentaldesk.jar"; DestDir: "{app}\backend"; Flags: ignoreversion
Source: "payload\jre\*"; DestDir: "{app}\jre"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "dentaldesk.ps1"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "dentaldesk.vbs"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "app_icon.ico"; DestDir: "{app}\bin"; Flags: ignoreversion

[Icons]
Name: "{group}\{#AppName}"; Filename: "{sys}\wscript.exe"; Parameters: """{app}\bin\dentaldesk.vbs"""; IconFilename: "{app}\bin\app_icon.ico"; WorkingDir: "{app}"
Name: "{autodesktop}\{#AppName}"; Filename: "{sys}\wscript.exe"; Parameters: """{app}\bin\dentaldesk.vbs"""; IconFilename: "{app}\bin\app_icon.ico"; WorkingDir: "{app}"; Tasks: desktopicon
Name: "{group}\Uninstall {#AppName}"; Filename: "{uninstallexe}"

[Run]
Filename: "{sys}\wscript.exe"; Parameters: """{app}\bin\dentaldesk.vbs"""; Description: "Launch {#AppName}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{app}"
