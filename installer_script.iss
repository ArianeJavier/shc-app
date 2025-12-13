; ============================================================================
; SPC Social Hygiene Clinic - Windows Installer Script (WARNINGS FIXED)
; ============================================================================
; INSTRUCTIONS:
; 1. Save this file as "installer.iss" in your Flutter project ROOT directory
; 2. Build your app: flutter build windows --release
; 3. Right-click this file → "Compile" (if Inno Setup is installed)
;    OR open with Inno Setup Compiler and press F9
; ============================================================================

#define MyAppName "SPC Social Hygiene Clinic"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "SPC"
#define MyAppExeName "shc.exe"
#define MyAppURL "https://github.com/ArianeJavier/shc-app"

[Setup]
; Unique identifier - Generate new one at https://guidgenerator.com/
AppId={{A1B2C3D4-E5F6-7890-ABCD-EF1234567890}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}

; Installation directories
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes

; Output settings
OutputDir=installer_output
OutputBaseFilename=SPC_SHC_Setup_v{#MyAppVersion}

; Compression
Compression=lzma2/max
SolidCompression=yes

; Appearance
WizardStyle=modern
; SetupIconFile=windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}

; Permissions - CRITICAL FOR FIREWALL RULES
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=dialog

; Windows version requirements (Windows 10+)
MinVersion=10.0.17763

; Architecture (FIXED: using x64compatible instead of x64)
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked
Name: "firewallrule"; Description: "Add Windows Firewall exception (REQUIRED for maps to work)"; GroupDescription: "Network Configuration:"; Flags: checkedonce

[Files]
; Copy entire Release folder
; This path is relative to where this .iss file is located (project root)
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
; Start Menu shortcuts
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"

; Desktop shortcut (optional)
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
; CRITICAL: Add Windows Firewall rules for network access
; Outbound rule (for downloading map tiles)
Filename: "netsh"; Parameters: "advfirewall firewall add rule name=""SPC SHC - Outbound"" dir=out action=allow program=""{app}\{#MyAppExeName}"" enable=yes profile=any"; Flags: runhidden waituntilterminated; Tasks: firewallrule; StatusMsg: "Configuring Windows Firewall (outbound)..."

; Inbound rule (for completeness)
Filename: "netsh"; Parameters: "advfirewall firewall add rule name=""SPC SHC - Inbound"" dir=in action=allow program=""{app}\{#MyAppExeName}"" enable=yes profile=any"; Flags: runhidden waituntilterminated; Tasks: firewallrule; StatusMsg: "Configuring Windows Firewall (inbound)..."

; Launch application after installation
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
; FIXED: Added RunOnceId to prevent duplicate execution
; Remove firewall rules when uninstalling
Filename: "netsh"; Parameters: "advfirewall firewall delete rule name=""SPC SHC - Outbound"""; Flags: runhidden; RunOnceId: "RemoveFirewallOutbound"
Filename: "netsh"; Parameters: "advfirewall firewall delete rule name=""SPC SHC - Inbound"""; Flags: runhidden; RunOnceId: "RemoveFirewallInbound"

[Messages]
; Custom welcome message
WelcomeLabel2=This will install [name/ver] on your computer.%n%nIMPORTANT REQUIREMENTS:%n• Administrator privileges (for installation)%n• Internet connection (for map tiles)%n• Windows Firewall exception (will be configured automatically)%n%nIt is recommended that you close all other applications before continuing.

[Code]
// Verify admin rights before installation
function InitializeSetup(): Boolean;
begin
  Result := True;
  
  // Check if running with admin privileges
  if not IsAdminInstallMode() then
  begin
    MsgBox('This installer requires Administrator privileges to:' + #13#10 + #13#10 +
           '  • Install to Program Files directory' + #13#10 +
           '  • Configure Windows Firewall rules' + #13#10 +
           '  • Ensure proper network access' + #13#10 + #13#10 +
           'Please right-click the installer and select "Run as Administrator".',
           mbError, MB_OK);
    Result := False;
  end;
end;

// Show post-install information
procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    Log('Installation completed successfully');
    Log('Firewall rules configured: SPC SHC - Outbound, SPC SHC - Inbound');
  end;
end;