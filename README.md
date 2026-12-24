# Delphi IDE Theme Editor #

<p align="center">
  <img src="https://github.com/RRUZ/delphi-ide-theme-editor/blob/master/delphi-ide-theme-editor/Site%20Images/DITE.png?raw=true" alt="DITE"/>
</p>


The Delphi IDE Theme Editor (DITE) is a tool to customize the **syntax color highlighting** in <a href='https://www.embarcadero.com/products/delphi'>Delphi (RAD Studio)</a>, <a href='http://www.lazarus.freepascal.org/'>Lazarus</a> and the modernized Delphi 6 / C++Builder 6 IDEs.


## Supported IDEs

- Delphi 5, Delphi 6
- C++Builder 6
- D6 Studio, RAD Studio 6 (D6Studio / RAD6Studio)
- Delphi 7
- RAD Studio 2005-2010
- RAD Studio XE-XE8
- RAD Studio 10 Seattle, 10.1 Berlin, 10.2 Tokyo, 10.3 Rio, 10.4 Sydney, 11 Alexandria, 12 Athens, 13 Florence
- Lazarus v1.0.6
- Appmethod 1.13-1.16
- Smart Mobile Studio IDE v1.1.2.17

## Delphi 6 and C++Builder 6

DITE supports the original Delphi 6 and C++Builder 6 IDEs directly. These IDEs do **not** use VCL Themes for syntax highlighting; their editor colors are stored in the Windows registry as a 16-color palette index:

- Delphi 6: `HKCU\Software\Borland\Delphi\6.0\Editor\Highlight`
- C++Builder 6: `HKCU\Software\Borland\C++Builder\6.0\Editor\Highlight`

Support details:

- Automatic detection of installed Delphi 6 and C++Builder 6 installations from the Borland registry keys (`HKCU` and `HKLM`).
- Reading the IDE's current theme from the registry and importing it into DITE.
- Applying a DITE theme to the IDE: foreground/background colors are mapped to the nearest entry in the IDE's 16-color palette, and `Bold`, `Italic`, `Underline`, `Default Foreground` and `Default Background` are written as well.
- C++Builder 6 uses the highlight key `Integer`, while Delphi 6 uses `Number`; DITE translates between the two automatically.
- Exporting the selected theme as a legacy `.reg` file.
- Applying the editor font name and size.
- Restoring the IDE's default syntax colors from the bundled default theme resource.
- All 28 legacy editor elements (Plain text, Comment, Reserved word, Identifier, Symbol, String, Number, Float, Hex, Octal, Character, Preprocessor, Assembler, Hot Link, Marked block, Search match, Right margin, Whitespace, debugger lines, XML/HTML tag elements, etc.) are supported.

Limitations of the original Delphi 6 / C++Builder 6 IDEs:

- The editor natively supports only 16 colors. DITE therefore maps true-color theme values to the nearest legacy palette entry; exact RGB values cannot be represented.
- Only the 28 legacy highlight elements are available in the editor. Newer highlighting elements such as Line Number, Line Highlight, Sync Edit or Code Folding do not exist in these IDEs.
- The IDE must be closed before applying a theme or font; DITE checks for a running process first.
- VCL Themes (`Vcl.Themes`) are not required and are not used for Delphi 6 / C++Builder 6 syntax highlighting.

## D6 Studio and RAD Studio 6

[D6 Studio](https://github.com/tony2u/d6studio) and [RAD Studio 6](https://github.com/tony2u/rad6studio) are modernized Delphi 6 / C++Builder 6 IDEs with a true-color Scintilla editor. They keep their editor themes in `D6Studio.ini` next to the IDE executable rather than in the registry, and they do not use VCL Themes for the code editor either.

Support details:

- Automatic detection of `Bin\D6Studio.exe` (Delphi 6) and `Bin\RAD6Studio.exe` (C++Builder 6) from the installed Delphi 6 / C++Builder 6 registry roots.
- Respects the `D6S_HOME` environment variable when it redirects the IDE settings folder.
- Applying a DITE theme writes a user theme section to `D6Studio.ini`:

  ```ini
  [Editor]
  Color SpeedSetting=MyTheme

  [Editor Theme\MyTheme]
  Name=MyTheme
  PlainText=#D4D4D4,#1E1E1E
  Comment=#55996A,#1E1E1E,italic
  ReservedWord=#D69C56,#1E1E1E,bold
  ```

  Colors are stored as `#RRGGBB` and styles as optional `bold`, `italic` and `underline` entries.
- Importing the current Studio theme into DITE, including the built-in **Light**, **Dark** and **Classic** themes as well as user themes.
- Applying the editor font and font size (`Editor Font`, `Font Size` in `[Editor]`).
- True-color themes are preserved; colors are not reduced to the 16-color palette.
- If a DITE theme name conflicts with a built-in Studio theme name (`Light`, `Dark` or `Classic`), DITE saves it as `<name> (DITE)` to avoid shadowing the built-in theme.
- If `D6Studio.ini` is located in a protected folder such as `Program Files`, DITE attempts a UAC-elevated copy when direct writing is denied.

Limitations:

- DITE's editor UI exposes the 28 legacy syntax elements. D6 Studio / RAD Studio 6 have additional editor elements (type, routine, property, field, local variable, parameter, rainbow brackets, code lens, spelling, etc.); those extra elements are not edited individually in DITE and keep their Studio defaults or derived colors.
- The IDE must be closed while applying a theme or font, otherwise Studio may overwrite `D6Studio.ini` on exit.

![](https://github.com/RRUZ/delphi-ide-theme-editor/blob/master/delphi-ide-theme-editor/Site%20Images/DITE_Animated.gif)

---
Looking for the installer? Check the [Release Area](https://github.com/tony2u/delphi-ide-theme-editor/releases/latest)
