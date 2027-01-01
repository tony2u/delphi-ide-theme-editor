// **************************************************************************************************
//
// Unit DITE.StudioThemes
// Reads and writes D6 Studio, D7 Studio and RAD Studio 6 editor themes and fonts
// for the Delphi IDE Theme Editor
//
// The Studio IDEs keep their editor colours in
//   [Editor Theme\<name>] of D6Studio.ini or D7Studio.ini
// with one key per editor element in the form
//   Fore,Back[,bold][,italic][,underline]
// where a colour is #RRGGBB, a system colour name or "default".
// They do not use VCL Theming (Vcl.Themes) for their code editor.
//
// The contents of this file are subject to the Mozilla Public License Version 1.1 (the "License");
// you may not use this file except in compliance with the License. You may obtain a copy of the
// License at http://www.mozilla.org/MPL/
//
// **************************************************************************************************

unit DITE.StudioThemes;

interface

uses
  SysUtils,
  Classes,
  Graphics,
  DITE.DelphiVersions,
  DITE.DelphiIDEHighlight;

function GetStudioIDEFontName(ADelphiVersionData: TDelphiVersionData): string;
function GetStudioIDEFontSize(ADelphiVersionData: TDelphiVersionData): Integer;
function GetStudioIDEThemeName(ADelphiVersionData: TDelphiVersionData): string;
function SetStudioIDEFont(ADelphiVersionData: TDelphiVersionData;
  const FontName: string; FontSize: Integer): Boolean;
function ApplyStudioIDETheme(ADelphiVersionData: TDelphiVersionData;
  const ATheme: TIDETheme; const ThemeName: string): Boolean;
function ImportStudioIDEThemeFromIni(var ATheme: TIDETheme;
  ADelphiVersionData: TDelphiVersionData; out ThemeName: string): Boolean;

implementation

uses
  Windows,
  IniFiles,
  IOUtils,
  DITE.Misc,
  DITE.StudioVersions;

const
  SecEditor = 'Editor';
  SecThemePrefix = 'Editor Theme\';
  KeyColorTheme = 'Color SpeedSetting';
  KeyEditorFont = 'Editor Font';
  KeyFontSize = 'Font Size';

type
  TStudioElementMap = record
    DiteElement: TIDEHighlightElements;
    StudioKey: string;
  end;

  TStudioBuiltinScheme = record
    Name: string;
    Ground, Text, Comment, Keyword, Str, Number, Directive, AsmText, Link, Margin: TColor;
    SelFore, SelBack, FindFore, FindBack: TColor;
    ExecFore, ExecBack, BreakFore, BreakBack, DisFore, DisBack, BadFore, BadBack,
      ErrFore, ErrBack: TColor;
    KeywordBold, CommentItalic: Boolean;
  end;

const
  // The built-in Light, Dark and Classic schemes of the Studio IDEs
  // (SdEditorThemes.pas). They are imported when the IDE uses a built-in theme.
  StudioBuiltinSchemes: array [0 .. 2] of TStudioBuiltinScheme = (
    (Name: 'Light'; Ground: $00FFFFFF; Text: $00000000;
     Comment: $00008000; Keyword: $00FF0000; Str: $001515A3; Number: $00588609;
     Directive: $00DB00AF; AsmText: $00265E79; Link: $00C17000; Margin: $00D0D0D0;
     SelFore: $00000000; SelBack: $00FFD6AD; FindFore: $00000000; FindBack: $0080E6FF;
     ExecFore: $00FFFFFF; ExecBack: $009C630E; BreakFore: $00FFFFFF; BreakBack: $002E2EC7;
     DisFore: $00FFFFFF; DisBack: $00327D2E; BadFore: $00FFFFFF; BadBack: $00249D9E;
     ErrFore: $00FFFFFF; ErrBack: $0000008B;
     KeywordBold: True; CommentItalic: True),
    (Name: 'Dark'; Ground: $001E1E1E; Text: $00D4D4D4;
     Comment: $0055996A; Keyword: $00D69C56; Str: $007891CE; Number: $00A8CEB5;
     Directive: $00C086C5; AsmText: $007DBAD7; Link: $00FFC14F; Margin: $003C3C3C;
     SelFore: $00D4D4D4; SelBack: $00784F26; FindFore: $00D4D4D4; FindBack: $00143261;
     ExecFore: $00FFFFFF; ExecBack: $00994E1F; BreakFore: $00FFFFFF; BreakBack: $001E1E8B;
     DisFore: $00FFFFFF; DisBack: $002E5E2E; BadFore: $00FFFFFF; BadBack: $001E6B6B;
     ErrFore: $00FFFFFF; ErrBack: $001F1F7A;
     KeywordBold: True; CommentItalic: True),
    (Name: 'Classic'; Ground: $00800000; Text: $0000FFFF;
     Comment: $00C0C0C0; Keyword: $00FFFFFF; Str: $0000FFFF; Number: $0000FFFF;
     Directive: $0000FFFF; AsmText: $0000FF00; Link: $00FFFFFF; Margin: $00C0C0C0;
     SelFore: $00800000; SelBack: $00C0C0C0; FindFore: $00FFFF00; FindBack: $00000000;
     ExecFore: $00000000; ExecBack: $00FFFF00; BreakFore: $00FFFFFF; BreakBack: $000000FF;
     DisFore: $000000FF; DisBack: $0000FF00; BadFore: $0000FF00; BadBack: $00008080;
     ErrFore: $00FFFFFF; ErrBack: $00000080;
     KeywordBold: False; CommentItalic: False));

  // DITE element -> Studio element key
  DiteToStudioMap: array [0 .. 26] of TStudioElementMap = (
    (DiteElement: TIDEHighlightElements.Assembler; StudioKey: 'Assembler'),
    (DiteElement: TIDEHighlightElements.AttributeNames; StudioKey: 'Type'),
    (DiteElement: TIDEHighlightElements.AttributeValues; StudioKey: 'Constant'),
    (DiteElement: TIDEHighlightElements.Character; StudioKey: 'Character'),
    (DiteElement: TIDEHighlightElements.Comment; StudioKey: 'Comment'),
    (DiteElement: TIDEHighlightElements.DisabledBreak; StudioKey: 'DisabledBreakpoint'),
    (DiteElement: TIDEHighlightElements.EnabledBreak; StudioKey: 'Breakpoint'),
    (DiteElement: TIDEHighlightElements.ErrorLine; StudioKey: 'ErrorLine'),
    (DiteElement: TIDEHighlightElements.ExecutionPoint; StudioKey: 'ExecutionPoint'),
    (DiteElement: TIDEHighlightElements.Float; StudioKey: 'Number'),
    (DiteElement: TIDEHighlightElements.Hex; StudioKey: 'Hex'),
    (DiteElement: TIDEHighlightElements.HotLink; StudioKey: 'HotLink'),
    (DiteElement: TIDEHighlightElements.Identifier; StudioKey: 'Identifier'),
    (DiteElement: TIDEHighlightElements.IllegalChar; StudioKey: 'Warnings'),
    (DiteElement: TIDEHighlightElements.InvalidBreak; StudioKey: 'InvalidBreakpoint'),
    (DiteElement: TIDEHighlightElements.MarkedBlock; StudioKey: 'Selection'),
    (DiteElement: TIDEHighlightElements.Number; StudioKey: 'Number'),
    (DiteElement: TIDEHighlightElements.Octal; StudioKey: 'Number'),
    (DiteElement: TIDEHighlightElements.PlainText; StudioKey: 'PlainText'),
    (DiteElement: TIDEHighlightElements.Preprocessor; StudioKey: 'Directive'),
    (DiteElement: TIDEHighlightElements.ReservedWord; StudioKey: 'ReservedWord'),
    (DiteElement: TIDEHighlightElements.RightMargin; StudioKey: 'RightMargin'),
    (DiteElement: TIDEHighlightElements.Scripts; StudioKey: 'String'),
    (DiteElement: TIDEHighlightElements.SearchMatch; StudioKey: 'SearchMatch'),
    (DiteElement: TIDEHighlightElements.String; StudioKey: 'String'),
    (DiteElement: TIDEHighlightElements.Symbol; StudioKey: 'Symbol'),
    (DiteElement: TIDEHighlightElements.Whitespace; StudioKey: 'Blanks'));

  // Studio element key -> DITE element
  StudioToDiteMap: array [0 .. 24] of TStudioElementMap = (
    (DiteElement: TIDEHighlightElements.Assembler; StudioKey: 'Assembler'),
    (DiteElement: TIDEHighlightElements.AttributeNames; StudioKey: 'Type'),
    (DiteElement: TIDEHighlightElements.AttributeValues; StudioKey: 'Constant'),
    (DiteElement: TIDEHighlightElements.Character; StudioKey: 'Character'),
    (DiteElement: TIDEHighlightElements.Comment; StudioKey: 'Comment'),
    (DiteElement: TIDEHighlightElements.DisabledBreak; StudioKey: 'DisabledBreakpoint'),
    (DiteElement: TIDEHighlightElements.EnabledBreak; StudioKey: 'Breakpoint'),
    (DiteElement: TIDEHighlightElements.ErrorLine; StudioKey: 'ErrorLine'),
    (DiteElement: TIDEHighlightElements.ExecutionPoint; StudioKey: 'ExecutionPoint'),
    (DiteElement: TIDEHighlightElements.Hex; StudioKey: 'Hex'),
    (DiteElement: TIDEHighlightElements.HotLink; StudioKey: 'HotLink'),
    (DiteElement: TIDEHighlightElements.Identifier; StudioKey: 'Identifier'),
    (DiteElement: TIDEHighlightElements.IllegalChar; StudioKey: 'Warnings'),
    (DiteElement: TIDEHighlightElements.InvalidBreak; StudioKey: 'InvalidBreakpoint'),
    (DiteElement: TIDEHighlightElements.MarkedBlock; StudioKey: 'Selection'),
    (DiteElement: TIDEHighlightElements.Number; StudioKey: 'Number'),
    (DiteElement: TIDEHighlightElements.PlainText; StudioKey: 'PlainText'),
    (DiteElement: TIDEHighlightElements.Preprocessor; StudioKey: 'Directive'),
    (DiteElement: TIDEHighlightElements.ReservedWord; StudioKey: 'ReservedWord'),
    (DiteElement: TIDEHighlightElements.RightMargin; StudioKey: 'RightMargin'),
    (DiteElement: TIDEHighlightElements.SearchMatch; StudioKey: 'SearchMatch'),
    (DiteElement: TIDEHighlightElements.String; StudioKey: 'String'),
    (DiteElement: TIDEHighlightElements.Symbol; StudioKey: 'Symbol'),
    (DiteElement: TIDEHighlightElements.Whitespace; StudioKey: 'Blanks'),
    (DiteElement: TIDEHighlightElements.Scripts; StudioKey: 'String'));

function LoadStudioIni(const FileName: string; Ini: TMemIniFile): Boolean;
var
  Lines: TStringList;
begin
  Result := FileExists(FileName);
  if not Result then
    Exit;

  Lines := TStringList.Create;
  try
    Lines.Text := TFile.ReadAllText(FileName, TEncoding.UTF8);
    Ini.SetStrings(Lines);
  finally
    Lines.Free;
  end;
end;

function SaveStudioIni(const FileName: string; Ini: TMemIniFile): Boolean;
var
  Lines: TStringList;
  TempFile: string;
  Contents: TBytes;
begin
  Result := False;
  Lines := TStringList.Create;
  try
    Ini.GetStrings(Lines);
    // Studio reads UTF-8 bytes; a BOM can hide the first section from its INI reader.
    Contents := TEncoding.UTF8.GetBytes(Lines.Text);
    try
      TFile.WriteAllBytes(FileName, Contents);
      Result := True;
    except
      // The settings file usually lives under Program Files; elevate the copy when needed.
      if not IsUACEnabled then
        raise;
      TempFile := TPath.GetTempFileName;
      try
        TFile.WriteAllBytes(TempFile, Contents);
        Result := RunAndWait(0, 'cmd.exe',
          Format('/c copy /Y "%s" "%s"', [TempFile, FileName]), True);
      finally
        if TFile.Exists(TempFile) then
          TFile.Delete(TempFile);
      end;
    end;
  finally
    Lines.Free;
  end;
end;

function StudioColorToDiteColor(const S: string; Default: TColor): TColor;
var
  Text: string;
  Value: Longint;
  R, G, B: Byte;
begin
  Result := Default;
  Text := Trim(S);
  if (Text = '') or SameText(Text, 'default') then
    Exit;

  if Text[1] = '#' then
  begin
    Delete(Text, 1, 1);
    if Length(Text) <> 6 then
      Exit;
    Value := StrToIntDef('$' + Text, -1);
    if Value < 0 then
      Exit;
    R := (Value shr 16) and $FF;
    G := (Value shr 8) and $FF;
    B := Value and $FF;
    Result := RGB(R, G, B);
  end
  else if IdentToColor(Text, Value) then
    Result := TColor(Value)
  else
    Result := TColor(StrToIntDef(Text, Integer(Default)));
end;

function DiteColorToStudioColor(const S: string): string;
var
  Color: TColor;
  RGBValue: Longint;
begin
  Color := TryStrToColor(S, clBlack);
  RGBValue := ColorToRGB(Color);
  Result := Format('#%.2X%.2X%.2X',
    [RGBValue and $FF, (RGBValue shr 8) and $FF, (RGBValue shr 16) and $FF]);
end;

procedure SplitComma(const S: string; Parts: TStrings);
var
  I, Start: Integer;
begin
  Parts.Clear;
  Start := 1;
  for I := 1 to Length(S) do
    if S[I] = ',' then
    begin
      Parts.Add(Trim(Copy(S, Start, I - Start)));
      Start := I + 1;
    end;
  Parts.Add(Trim(Copy(S, Start, MaxInt)));
end;

function StudioThemeTextColor(const S: string; Default: TColor): TColor;
begin
  Result := StudioColorToDiteColor(S, Default);
end;

procedure ReadStudioElement(Ini: TCustomIniFile; const Section, Key: string;
  var Item: TItemIDEHighlightElementsAttributes);
var
  Value: string;
  Parts: TStringList;
  I: Integer;
begin
  Value := Trim(Ini.ReadString(Section, Key, ''));
  if Value = '' then
    Exit;

  Parts := TStringList.Create;
  try
    SplitComma(Value, Parts);
    if Parts.Count > 0 then
      Item.ForegroundColorNew := ColorToString(StudioThemeTextColor(Parts[0], clWindowText));
    if Parts.Count > 1 then
      Item.BackgroundColorNew := ColorToString(StudioThemeTextColor(Parts[1], clWindow));
    for I := 2 to Parts.Count - 1 do
      if SameText(Parts[I], 'bold') then
        Item.Bold := True
      else if SameText(Parts[I], 'italic') then
        Item.Italic := True
      else if SameText(Parts[I], 'underline') then
        Item.Underline := True;
  finally
    Parts.Free;
  end;
end;

procedure WriteStudioElement(Ini: TCustomIniFile; const Section, Key: string;
  const Item: TItemIDEHighlightElementsAttributes);
var
  Value: string;
begin
  Value := DiteColorToStudioColor(Item.ForegroundColorNew) + ',' +
    DiteColorToStudioColor(Item.BackgroundColorNew);
  if Item.Bold then
    Value := Value + ',bold';
  if Item.Italic then
    Value := Value + ',italic';
  if Item.Underline then
    Value := Value + ',underline';
  Ini.WriteString(Section, Key, Value);
end;

function NormalizeStudioThemeName(const ThemeName: string): string;
begin
  Result := Trim(ThemeName);
  Result := StringReplace(Result, ']', ')', [rfReplaceAll]);
  Result := StringReplace(Result, #13, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #10, ' ', [rfReplaceAll]);
  if Result = '' then
    Result := 'DITE Theme';
  // Light, Dark and Classic are built-in names and cannot be shadowed by user themes
  if SameText(Result, 'Light') or SameText(Result, 'Dark') or SameText(Result, 'Classic') then
    Result := Result + ' (DITE)';
end;

function GetStudioIDEFontName(ADelphiVersionData: TDelphiVersionData): string;
var
  Ini: TMemIniFile;
begin
  Result := 'Consolas';
  Ini := TMemIniFile.Create('');
  try
    if LoadStudioIni(GetStudioSettingsFile(ADelphiVersionData), Ini) then
      Result := Ini.ReadString(SecEditor, KeyEditorFont, Result);
  finally
    Ini.Free;
  end;
end;

function GetStudioIDEFontSize(ADelphiVersionData: TDelphiVersionData): Integer;
var
  Ini: TMemIniFile;
begin
  Result := 9;
  Ini := TMemIniFile.Create('');
  try
    if LoadStudioIni(GetStudioSettingsFile(ADelphiVersionData), Ini) then
      Result := Ini.ReadInteger(SecEditor, KeyFontSize, Result);
  finally
    Ini.Free;
  end;
end;

function GetStudioIDEThemeName(ADelphiVersionData: TDelphiVersionData): string;
var
  Ini: TMemIniFile;
begin
  Result := '';
  Ini := TMemIniFile.Create('');
  try
    if LoadStudioIni(GetStudioSettingsFile(ADelphiVersionData), Ini) then
      Result := Trim(Ini.ReadString(SecEditor, KeyColorTheme, ''));
  finally
    Ini.Free;
  end;
end;

function SetStudioIDEFont(ADelphiVersionData: TDelphiVersionData;
  const FontName: string; FontSize: Integer): Boolean;
var
  FileName: string;
  Ini: TMemIniFile;
begin
  FileName := GetStudioSettingsFile(ADelphiVersionData);
  Ini := TMemIniFile.Create('');
  try
    LoadStudioIni(FileName, Ini);
    Ini.WriteString(SecEditor, KeyEditorFont, FontName);
    Ini.WriteInteger(SecEditor, KeyFontSize, FontSize);
    Result := SaveStudioIni(FileName, Ini);
  finally
    Ini.Free;
  end;
end;

function ApplyStudioIDETheme(ADelphiVersionData: TDelphiVersionData;
  const ATheme: TIDETheme; const ThemeName: string): Boolean;
var
  FileName, Section, StudioThemeName: string;
  Ini: TMemIniFile;
  I: Integer;
begin
  FileName := GetStudioSettingsFile(ADelphiVersionData);
  StudioThemeName := NormalizeStudioThemeName(ThemeName);
  Section := SecThemePrefix + StudioThemeName;

  Ini := TMemIniFile.Create('');
  try
    LoadStudioIni(FileName, Ini);
    Ini.EraseSection(Section);
    Ini.WriteString(Section, 'Name', StudioThemeName);
    for I := Low(DiteToStudioMap) to High(DiteToStudioMap) do
      WriteStudioElement(Ini, Section, DiteToStudioMap[I].StudioKey,
        ATheme[DiteToStudioMap[I].DiteElement]);
    Ini.WriteString(SecEditor, KeyColorTheme, StudioThemeName);
    Result := SaveStudioIni(FileName, Ini);
  finally
    Ini.Free;
  end;
end;

procedure ClearTheme(var ATheme: TIDETheme);
var
  Element: TIDEHighlightElements;
begin
  for Element := Low(TIDEHighlightElements) to High(TIDEHighlightElements) do
  begin
    ATheme[Element].Bold := False;
    ATheme[Element].Italic := False;
    ATheme[Element].Underline := False;
    ATheme[Element].DefaultForeground := False;
    ATheme[Element].DefaultBackground := False;
    ATheme[Element].ForegroundColorNew := '';
    ATheme[Element].BackgroundColorNew := '';
  end;
end;

function FindBuiltinScheme(const Name: string): Integer;
begin
  Result := High(StudioBuiltinSchemes);
  while (Result >= 0) and not SameText(StudioBuiltinSchemes[Result].Name, Trim(Name)) do
    Dec(Result);
end;

procedure ImportBuiltinStudioTheme(const Scheme: TStudioBuiltinScheme; var ATheme: TIDETheme);

  procedure Put(Element: TIDEHighlightElements; Fore, Back: TColor;
    Bold: Boolean = False; Italic: Boolean = False; Underline: Boolean = False);
  begin
    ATheme[Element].ForegroundColorNew := ColorToString(Fore);
    ATheme[Element].BackgroundColorNew := ColorToString(Back);
    ATheme[Element].Bold := Bold;
    ATheme[Element].Italic := Italic;
    ATheme[Element].Underline := Underline;
    ATheme[Element].DefaultForeground := False;
    ATheme[Element].DefaultBackground := False;
  end;

begin
  ClearTheme(ATheme);
  Put(TIDEHighlightElements.PlainText, Scheme.Text, Scheme.Ground);
  Put(TIDEHighlightElements.Identifier, Scheme.Text, Scheme.Ground);
  Put(TIDEHighlightElements.Symbol, Scheme.Text, Scheme.Ground);
  Put(TIDEHighlightElements.ReservedWord, Scheme.Keyword, Scheme.Ground, Scheme.KeywordBold);
  Put(TIDEHighlightElements.Comment, Scheme.Comment, Scheme.Ground, False, Scheme.CommentItalic);
  Put(TIDEHighlightElements.String, Scheme.Str, Scheme.Ground);
  Put(TIDEHighlightElements.Character, Scheme.Str, Scheme.Ground);
  Put(TIDEHighlightElements.Number, Scheme.Number, Scheme.Ground);
  Put(TIDEHighlightElements.Float, Scheme.Number, Scheme.Ground);
  Put(TIDEHighlightElements.Hex, Scheme.Number, Scheme.Ground);
  Put(TIDEHighlightElements.Octal, Scheme.Number, Scheme.Ground);
  Put(TIDEHighlightElements.Preprocessor, Scheme.Directive, Scheme.Ground);
  Put(TIDEHighlightElements.Assembler, Scheme.AsmText, Scheme.Ground);
  Put(TIDEHighlightElements.HotLink, Scheme.Link, Scheme.Ground);
  Put(TIDEHighlightElements.RightMargin, Scheme.Margin, Scheme.Ground);
  Put(TIDEHighlightElements.MarkedBlock, Scheme.SelFore, Scheme.SelBack);
  Put(TIDEHighlightElements.SearchMatch, Scheme.FindFore, Scheme.FindBack);
  Put(TIDEHighlightElements.ExecutionPoint, Scheme.ExecFore, Scheme.ExecBack);
  Put(TIDEHighlightElements.EnabledBreak, Scheme.BreakFore, Scheme.BreakBack);
  Put(TIDEHighlightElements.DisabledBreak, Scheme.DisFore, Scheme.DisBack);
  Put(TIDEHighlightElements.InvalidBreak, Scheme.BadFore, Scheme.BadBack);
  Put(TIDEHighlightElements.ErrorLine, Scheme.ErrFore, Scheme.ErrBack);
  Put(TIDEHighlightElements.AttributeNames, Scheme.Text, Scheme.Ground);
  Put(TIDEHighlightElements.AttributeValues, Scheme.Str, Scheme.Ground);
  Put(TIDEHighlightElements.Scripts, Scheme.Str, Scheme.Ground);
  Put(TIDEHighlightElements.Tags, Scheme.Keyword, Scheme.Ground);
  Put(TIDEHighlightElements.Whitespace, Scheme.Text, Scheme.Ground);
  FillMissingThemeElements(ATheme);
end;

function ImportStudioIDEThemeFromIni(var ATheme: TIDETheme;
  ADelphiVersionData: TDelphiVersionData; out ThemeName: string): Boolean;
var
  FileName, Section: string;
  Ini: TMemIniFile;
  I, BuiltinIndex: Integer;
begin
  Result := False;
  ThemeName := '';
  FileName := GetStudioSettingsFile(ADelphiVersionData);

  Ini := TMemIniFile.Create('');
  try
    if not LoadStudioIni(FileName, Ini) then
      Exit;

    ThemeName := Trim(Ini.ReadString(SecEditor, KeyColorTheme, ''));
    if ThemeName = '' then
      Exit;

    Section := SecThemePrefix + ThemeName;
    if not Ini.SectionExists(Section) then
    begin
      BuiltinIndex := FindBuiltinScheme(ThemeName);
      if BuiltinIndex >= 0 then
      begin
        ImportBuiltinStudioTheme(StudioBuiltinSchemes[BuiltinIndex], ATheme);
        Result := True;
      end;
      Exit;
    end;

    ClearTheme(ATheme);
    for I := Low(StudioToDiteMap) to High(StudioToDiteMap) do
      ReadStudioElement(Ini, Section, StudioToDiteMap[I].StudioKey,
        ATheme[StudioToDiteMap[I].DiteElement]);

    if Trim(ATheme[TIDEHighlightElements.Number].ForegroundColorNew) <> '' then
    begin
      if Trim(ATheme[TIDEHighlightElements.Float].ForegroundColorNew) = '' then
        ATheme[TIDEHighlightElements.Float] := ATheme[TIDEHighlightElements.Number];
      if Trim(ATheme[TIDEHighlightElements.Octal].ForegroundColorNew) = '' then
        ATheme[TIDEHighlightElements.Octal] := ATheme[TIDEHighlightElements.Number];
    end;
    FillMissingThemeElements(ATheme);
    Result := True;
  finally
    Ini.Free;
  end;
end;

end.
