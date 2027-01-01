// **************************************************************************************************
//
// Unit DITE.StudioVersions
// Detects the D6 Studio, D7 Studio and RAD Studio 6 IDEs and their settings files
// for the Delphi IDE Theme Editor
//
// The contents of this file are subject to the Mozilla Public License Version 1.1 (the "License");
// you may not use this file except in compliance with the License. You may obtain a copy of the
// License at http://www.mozilla.org/MPL/
//
// **************************************************************************************************

unit DITE.StudioVersions;

interface

uses
  Generics.Defaults,
  Generics.Collections,
  DITE.SupportedIDEs,
  DITE.DelphiVersions,
  Graphics,
  SysUtils,
  Classes;

procedure FillListStudioVersions(AList: TList<TDelphiVersionData>);
function GetStudioSettingsFile(ADelphiVersionData: TDelphiVersionData): string;

implementation

uses
  DITE.Misc,
  Windows,
  ShellAPI,
  DITE.Registry;

function FindInstalledFile(const RegPath, ExeName: string): string;
var
  RootDir, AppPath, FileName: string;
  RootKeys: array [0 .. 1] of HKEY;
  RootKey: HKEY;
begin
  Result := '';
  RootKeys[0] := HKEY_CURRENT_USER;
  RootKeys[1] := HKEY_LOCAL_MACHINE;
  for RootKey in RootKeys do
  begin
    AppPath := '';
    if RegReadStr(RegPath, 'App', AppPath, RootKey) and (AppPath <> '') then
    begin
      FileName := IncludeTrailingPathDelimiter(ExtractFilePath(AppPath)) + ExeName;
      if FileExists(FileName) then
        Exit(FileName);
    end;

    RootDir := '';
    if RegReadStr(RegPath, 'RootDir', RootDir, RootKey) and (RootDir <> '') then
    begin
      FileName := IncludeTrailingPathDelimiter(RootDir) + 'Bin\' + ExeName;
      if FileExists(FileName) then
        Exit(FileName);
    end;
  end;
end;

procedure AddStudioVersion(AList: TList<TDelphiVersionData>; const AName, AFileName: string;
  AIDEType: TSupportedIDEs);
var
  VersionData: TDelphiVersionData;
begin
  if (AFileName = '') or not FileExists(AFileName) then
    Exit;

  VersionData := TDelphiVersionData.Create;
  try
    // Delphi 7 gives the editor a true-colour palette and Delphi 6's 28 elements,
    // which is the closest match to the Studio editor theme model.
    VersionData.Version := TDelphiVersions.Delphi7;
    VersionData.Path := AFileName;
    VersionData.Name := AName;
    VersionData.IDEType := AIDEType;
    VersionData.Icon := TIcon.Create;
    ExtractIconFile(VersionData.Icon, AFileName, SHGFI_SMALLICON);
    AList.Add(VersionData);
  except
    VersionData.Free;
    raise;
  end;
end;

procedure FillListStudioVersions(AList: TList<TDelphiVersionData>);
begin
  AddStudioVersion(AList, 'D6 Studio',
    FindInstalledFile('\Software\Borland\Delphi\6.0', 'D6Studio.exe'),
    TSupportedIDEs.D6StudioIDE);

  AddStudioVersion(AList, 'D7 Studio',
    FindInstalledFile('\Software\Borland\Delphi\7.0', 'D7Studio.exe'),
    TSupportedIDEs.D7StudioIDE);

  AddStudioVersion(AList, 'RAD Studio 6',
    FindInstalledFile('\Software\Borland\C++Builder\6.0', 'RAD6Studio.exe'),
    TSupportedIDEs.RAD6StudioIDE);
end;

function GetStudioSettingsFile(ADelphiVersionData: TDelphiVersionData): string;
var
  Dir, IniName: string;
begin
  if ADelphiVersionData.IDEType = TSupportedIDEs.D7StudioIDE then
  begin
    Dir := GetEnvironmentVariable('D7S_HOME');
    IniName := 'D7Studio.ini';
  end
  else
  begin
    Dir := GetEnvironmentVariable('D6S_HOME');
    IniName := 'D6Studio.ini';
  end;
  if Dir = '' then
    Dir := ExtractFilePath(ADelphiVersionData.Path);
  Result := IncludeTrailingPathDelimiter(Dir) + IniName;
end;

end.
