# Changelog

## 0.7.0

- Renamed the plugin from SpellGuard to GDSpellGuard for AssetLib publishing.
- Changed the addon directory to `addons/gd_spell_guard`.
- Changed the project settings namespace to `gd_spell_guard`.
- Moved generated ignored words to `res://gd_spell_guard/ignored_words.txt`.
- Changed the optional external dictionary root to `res://gd_spell_guard_dicts`.
- No migration is provided for pre-release local test settings.

## 0.6.0

- Added spelling checks for node names in text `.tscn` scene files.
- Added the `spellguard/check_scene_node_names` project setting, enabled by default.
- Added spelling checks for non-excluded project folder names.
- Added explicit folder-name issue labels and FileSystem navigation.
- Added the `spellguard/check_folder_names` project setting, enabled by default.
- Moved generated ignored words to `res://spell-guard/ignored_words.txt` and
  always excludes that directory from scans.
- Always excludes `res://addons` and all plugin contents from scans.
- Added suggestion instructions and shortcut badges above the issue list.
- Added rounded hover cards identifying reported code words as unknown.
- Replaced the user-facing `caret` wording with `text cursor`.

## 0.5.1

- Enabled short unknown word filtering by default and updated its explanatory text.
- Updated the Ignored Words description to explain when its storage file is created.
- Fixed the Settings dialog opening at full-screen height.

## 0.5.0

- Replaced Manage Words with a wider, stable-size SpellGuard Settings dialog.
- Moved dictionary selection into the Settings tab.
- Added an optional setting to ignore unknown words with three letters or fewer.
- Added ignored-word sharing guidance and the configuration file path to the UI.

## 0.4.2

- Moved project ignored words to `res://spellguard/ignored_words.txt`.
- Automatically creates the `res://spellguard` directory when adding the first
  ignored word.

## 0.4.1

- Fixed inflected words such as `cars` being rejected when a dictionary contains
  multiple case variants of the same root.
- Reset special Hunspell flags when switching dictionaries.

## 0.4.0

- Simplified the bottom panel to file and issue rows without inline suggestions.
- Moved all suggestions and project-ignore actions to Quick Fix.
- Replaced session ignores and the project dictionary with persistent ignored words.
- Added built-in British and American English selection to Manage Words.
- Updated issue labels, scan actions, plugin description, and release metadata.

## 0.3.0

- Renamed the plugin from GDSpell to SpellGuard.
- Changed the plugin directory and settings namespace to `spellguard`.
- Added single-click expansion for file and issue rows.
- Fixed lazy-loaded suggestions so issue rows always expose their child items.
- Made suggestion text non-selectable; replacements still require the Apply button.

## 0.2.1

- Added the compact collapsible issue tree and Manage Words dialog.
- Added per-suggestion Apply buttons and removed editor gutter markers.
