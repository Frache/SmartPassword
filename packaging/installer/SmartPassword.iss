; Inno Setup script for the SmartPassword installer (SmartPassword-Setup-<version>.exe).
; Built by packaging\build.ps1, which passes the version and the published exe:
;   ISCC.exe /DAppVersion=1.2.3 /DSourceExe=..\..\publish\SmartPassword.exe /DOutputDir=..\..\artifacts SmartPassword.iss
;
; The installer is per-user and needs no administrator rights. It installs into
; %LOCALAPPDATA%\Programs\SmartPassword, which the user can write to, so the built-in
; updater keeps working: it replaces SmartPassword.exe in place, exactly as for the portable exe.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceExe
  #define SourceExe "..\..\publish\SmartPassword.exe"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\artifacts"
#endif

[Setup]
; Never change AppId: Windows uses it to recognise an existing installation on upgrade and uninstall.
AppId={{6B1E3A52-8C4D-4F0E-9A7B-2D5C1F8E4A93}
AppName=SmartPassword
AppVersion={#AppVersion}
AppVerName=SmartPassword {#AppVersion}
AppPublisher=Frederik Boelskifte Jakobsen
AppPublisherURL=https://github.com/Frache/SmartPassword
AppSupportURL=https://github.com/Frache/SmartPassword/issues
AppUpdatesURL=https://github.com/Frache/SmartPassword/releases
AppCopyright=Copyright (c) 2026 Frederik Boelskifte Jakobsen
VersionInfoVersion={#AppVersion}
LicenseFile=..\..\LICENSE

PrivilegesRequired=lowest
DefaultDirName={autopf}\SmartPassword
DisableDirPage=yes
DisableProgramGroupPage=yes
DefaultGroupName=SmartPassword

ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763

OutputDir={#OutputDir}
OutputBaseFilename=SmartPassword-Setup-{#AppVersion}
SetupIconFile=..\..\src\SmartPassword.App\Assets\smartpassword.ico
UninstallDisplayIcon={app}\SmartPassword.exe
UninstallDisplayName=SmartPassword
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "danish"; MessagesFile: "compiler:Languages\Danish.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceExe}"; DestDir: "{app}"; DestName: "SmartPassword.exe"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\SmartPassword"; Filename: "{app}\SmartPassword.exe"
Name: "{autodesktop}\SmartPassword"; Filename: "{app}\SmartPassword.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\SmartPassword.exe"; Description: "{cm:LaunchProgram,SmartPassword}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; Left behind by the built-in updater (see UpdateInstaller). The vault and settings are never touched.
Type: files; Name: "{app}\SmartPassword.exe.old"
Type: files; Name: "{app}\SmartPassword.exe.new"
