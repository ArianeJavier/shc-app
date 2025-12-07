; SPC Social Hygiene Clinic - Windows Installer Script
; Place this file in your Flutter project root directory

#define MyAppName "SPC Social Hygiene Clinic"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "SPC"
#define MyAppExeName "shc.exe"

[Setup]
; Unique identifier - KEEP THIS AS IS
AppId={{A1B2C3D4-E5F6-7890-ABCD-EF1234567890}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
OutputDir=installer_output
OutputBaseFilename=SPC_SHC_Setup_v{#MyAppVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=admin

; Minimum Windows 10
MinVersion=10.0.17763

; Uncomment if you have an icon file
; SetupIconFile=windows\runner\resources\app_icon.ico

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "firewallrule"; Description: "Add Windows Firewall exception (Required for map to work)"; GroupDescription: "Network Configuration:"; Flags: checkedonce

[Files]
; IMPORTANT: This path assumes you're running Inno Setup from your project root
; The build folder should be: build\windows\x64\runner\Release\
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
; Add Windows Firewall rule for network access
Filename: "netsh"; Parameters: "advfirewall firewall add rule name=""SPC Social Hygiene Clinic"" dir=out action=allow program=""{app}\{#MyAppExeName}"" enable=yes"; Flags: runhidden; Tasks: firewallrule; StatusMsg: "Adding Windows Firewall exception...";

; Launch application after install
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
; Remove firewall rule on uninstall
Filename: "netsh"; Parameters: "advfirewall firewall delete rule name=""SPC Social Hygiene Clinic"""; Flags: runhidden

[Messages]
WelcomeLabel2=This will install [name/ver] on your computer.%n%nIMPORTANT: This application requires internet access to function properly. The installer will add a Windows Firewall exception.