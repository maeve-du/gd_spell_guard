# GDSpellGuard

GDSpellGuard is an offline spell checker for Godot projects. It checks GDScript code text, project file and folder names, and text scene node names without adding runtime dependencies to your game.

## Features

- Checks GDScript comments, strings, and identifiers.
- Checks project filenames and folder names.
- Checks node names in text `.tscn` scene files.
- Shows issues in a GDSpellGuard bottom panel grouped by path.
- Provides Quick Fix suggestions in the script editor.
- Supports British English (`en_GB`) and American English (`en_US`).
- Supports project-level ignored words.
- Skips `res://addons`, generated files, URLs, paths, hashes, numbers, and common code/API words.

## Installation

Copy `addons/gd_spell_guard` into your Godot 4.6 project.

Then enable **GDSpellGuard** from:

`Project > Project Settings > Plugins`

## Usage

Open the GDSpellGuard bottom panel and click **Scan Spelling**.

You can also run a scan from:

`Project > Tools > Scan Spelling with GDSpellGuard`

Issues are grouped by file or path. Double-click an issue to jump to the related script location or locate the file/folder in the FileSystem dock.

## Quick Fix

Place the text cursor inside a reported word, then press:

- macOS: `Command + .`
- Windows/Linux: `Ctrl + .`

The Quick Fix menu can replace the current occurrence or ignore the word in this project.

## Settings

Click **Settings** in the GDSpellGuard bottom panel to:

- Choose `English (UK) - en_GB` or `English (US) - en_US`.
- Enable or disable ignoring unknown words with 3 letters or fewer.
- Add or remove ignored words.

Ignored words are stored at:

`res://gd_spell_guard/ignored_words.txt`

## Notes

GDSpellGuard checks English spelling only. It does not check grammar, writing style, or code semantics.

Filename and folder-name issues are reported, but GDSpellGuard does not automatically rename files or update references.

## License

GDSpellGuard is MIT licensed.

Bundled Hunspell dictionaries keep their own upstream licenses. See `addons/gd_spell_guard/dicts/NOTICE.md`.