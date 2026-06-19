extends SceneTree

const WordSplitterScript := preload("res://addons/gd_spell_guard/core/word_splitter.gd")
const SpellDictionaryScript := preload("res://addons/gd_spell_guard/core/spell_dictionary.gd")
const GDScriptScannerScript := preload("res://addons/gd_spell_guard/core/gdscript_scanner.gd")
const IssuesPanelScript := preload("res://addons/gd_spell_guard/ui/issues_panel.gd")
const BottomPanelButtonScript := preload("res://addons/gd_spell_guard/ui/bottom_panel_button.gd")
const ManageWordsDialogScript := preload("res://addons/gd_spell_guard/ui/manage_words_dialog.gd")
const QuickFixHoverScript := preload("res://addons/gd_spell_guard/ui/quick_fix_hover.gd")
const FileFilterScript := preload("res://addons/gd_spell_guard/core/file_filter.gd")

var _failures := 0
var _splitter
var _dictionary
var _scanner


func _init() -> void:
	_splitter = WordSplitterScript.new()
	_dictionary = SpellDictionaryScript.new(_splitter)
	_dictionary.load_all()
	_scanner = GDScriptScannerScript.new(_dictionary, _splitter)

	_test_identifier_splitting()
	_test_code_kinds_and_locations()
	_test_multiline_strings()
	_test_false_positive_filters()
	_test_contractions()
	_test_quoted_comment_words()
	_test_filename_checking()
	_test_scene_node_name_checking()
	_test_scope_switches()
	_test_word_management()
	_test_hunspell_british_dictionary()
	_test_hunspell_american_dictionary()
	_test_hunspell_suggestions()
	_test_dictionary_discovery_and_fallback()
	_test_external_dictionary_rules()
	_test_issue_panel_tree()
	_test_bottom_panel_button_state()
	_test_manage_words_dialog()
	_test_generated_file_filtering()
	_test_quick_fix_hover_issue_ranges()
	_test_undoable_replacement()

	if _failures == 0:
		print("GDSpellGuard tests passed.")
		quit(0)
	else:
		push_error("GDSpellGuard tests failed: %d failure(s)." % _failures)
		quit(1)


func _test_identifier_splitting() -> void:
	_expect_words(
		_splitter.split_identifier("HTTPServer_badNmae2D"),
		["HTTP", "Server", "bad", "Nmae", "D"],
		"splits acronyms, snake_case, camelCase, and digit boundaries"
	)


func _test_code_kinds_and_locations() -> void:
	var source := (
		"extends Node\n"
		+ "var playerSpeeed = 10 # update teh tehh movement speed\n"
		+ "var label = \"Welcomme player\"\n"
	)
	var issues: Array[Dictionary] = _scanner.scan_text(source, "res://player_controller.gd")
	_expect_issue(issues, "Speeed", "identifier", 1)
	_expect_no_issue(issues, "teh")
	_expect_issue(issues, "tehh", "comment", 1)
	_expect_issue(issues, "Welcomme", "string", 2)
	_expect_no_issue(issues, "extends")
	_expect_no_issue(issues, "Node")
	_expect_no_issue(_scanner.scan_text("$Objects/Cars.add_child(car)\n", "res://cars.gd"), "Cars")


func _test_multiline_strings() -> void:
	var source := "var text = \"\"\"First line\nseccond line\nlast line\"\"\"\n"
	var issues: Array[Dictionary] = _scanner.scan_text(source, "res://dialog.gd")
	_expect_issue(issues, "seccond", "string", 1)


func _test_false_positive_filters() -> void:
	var source := (
		"# Documentation: https://example.com/wierd/path and res://odd/file.tscn\n"
		+ "var HTTP_OK = 200\n"
		+ "var color = \"#aabbcc\"\n"
	)
	var issues: Array[Dictionary] = _scanner.scan_text(source, "res://filters.gd")
	_expect_no_issue(issues, "wierd")
	_expect_no_issue(issues, "HTTP")
	_expect_no_issue(issues, "aabbcc")


func _test_contractions() -> void:
	var issues: Array[Dictionary] = _scanner.scan_text("# Don't change the player's score.\n", "res://words.gd")
	_expect_no_issue(issues, "Don")
	_expect_no_issue(issues, "Don'")
	_expect_no_issue(issues, "don't")


func _test_quoted_comment_words() -> void:
	var source := (
		"# $AnimationPlayer.current_animation = 'run' if direction_x else 'idle'\n"
		+ "# else: $AnimationPlayer.current_animation = 'jump'\n"
	)
	var issues: Array[Dictionary] = _scanner.scan_text(source, "res://animation_state.gd")
	for word in ["run'", "idle'", "jump'", "run", "idle", "jump"]:
		_expect_no_issue(issues, word)

	issues = _scanner.scan_text("# 'missspelled'\n", "res://comment_typo.gd")
	_expect_issue(issues, "missspelled", "comment", 0)
	for issue in issues:
		if issue.word == "missspelled":
			_expect(issue.column == 3, "quoted comment typo column starts at the word, not the quote")
			_expect(issue.length == 11, "quoted comment typo length excludes quotes")
			return
	_fail("expected quoted comment typo issue; got %s" % _summarize(issues))


func _test_filename_checking() -> void:
	var issues: Array[Dictionary] = _scanner.scan_filename("res://player_controlller.gd")
	_expect_issue(issues, "controlller", "filename", -1)
	issues = _scanner.scan_folder_name("res://graphics/player_asssets")
	_expect_issue(issues, "asssets", "folder", -1)


func _test_scene_node_name_checking() -> void:
	var source := (
		"[gd_scene format=3]\n"
		+ "[node name=\"FrobnicatorNode\" type=\"Node2D\"]\n"
		+ "[node name=\"Camera2D\" type=\"Camera2D\" parent=\".\"]\n"
		+ "[node name=\"qzx_qzxx\" type=\"Node\" parent=\".\"]\n"
	)
	var issues: Array[Dictionary] = _scanner.scan_scene_text(source, "res://scenes/main.tscn")
	_expect_issue(issues, "Frobnicator", "scene_node", 1)
	_expect_no_issue(issues, "Node")
	_expect_no_issue(issues, "Camera")
	_expect_no_issue(issues, "qzx")
	_expect_issue(issues, "qzxx", "scene_node", 3)


func _test_scope_switches() -> void:
	_expect(_scanner.ignore_short_words, "short unknown word filtering defaults to enabled")
	_scanner.check_comments = false
	var issues: Array[Dictionary] = _scanner.scan_text("# missspelled\n", "res://scope.gd")
	_expect_no_issue(issues, "missspelled")
	_scanner.check_comments = true

	_scanner.check_filenames = false
	issues = _scanner.scan_filename("res://controlller.gd")
	_expect_no_issue(issues, "controlller")
	_scanner.check_filenames = true

	_scanner.check_folder_names = false
	issues = _scanner.scan_folder_name("res://controlller")
	_expect_no_issue(issues, "controlller")
	_scanner.check_folder_names = true

	_scanner.check_scene_node_names = false
	issues = _scanner.scan_scene_text("[node name=\"Controlller\" type=\"Node\"]\n", "res://scene.tscn")
	_expect_no_issue(issues, "Controlller")
	_scanner.check_scene_node_names = true

	_scanner.ignore_short_words = true
	issues = _scanner.scan_text("# qzx qzxx\n", "res://short_words.gd")
	_expect_no_issue(issues, "qzx")
	_expect_issue(issues, "qzxx", "comment", 0)
	issues = _scanner.scan_filename("res://qzx_qzxx.png")
	_expect_no_issue(issues, "qzx")
	_expect_issue(issues, "qzxx", "filename", -1)
	issues = _scanner.scan_folder_name("res://qzx_qzxx")
	_expect_no_issue(issues, "qzx")
	_expect_issue(issues, "qzxx", "folder", -1)
	issues = _scanner.scan_text("var qzx = qzxx\n", "res://short_identifiers.gd")
	_expect_no_issue(issues, "qzx")
	_expect_issue(issues, "qzxx", "identifier", 0)
	_scanner.ignore_short_words = false
	issues = _scanner.scan_text("# qzx\n", "res://short_words_disabled.gd")
	_expect_issue(issues, "qzx", "comment", 0)
	_scanner.ignore_short_words = true


func _test_word_management() -> void:
	var ignored_words_path: String = SpellDictionaryScript.IGNORED_WORDS_PATH
	var had_ignored_words_file := FileAccess.file_exists(ignored_words_path)
	var original_contents := ""
	if had_ignored_words_file:
		var original_file := FileAccess.open(ignored_words_path, FileAccess.READ)
		original_contents = original_file.get_as_text() if original_file != null else ""
	var issues: Array[Dictionary] = _scanner.scan_text("# frobnicator\n", "res://ignore.gd")
	_expect_issue(issues, "frobnicator", "comment", 0)
	_expect(_dictionary.add_ignored_word("frobnicator") == OK, "adds a project ignored word")
	_expect(FileAccess.file_exists(ignored_words_path), "creates the nested ignored words file")
	issues = _scanner.scan_text("# frobnicator\n", "res://ignore.gd")
	_expect_no_issue(issues, "frobnicator")
	_expect("frobnicator" in _dictionary.get_ignored_words(), "lists project ignored words")
	_expect(_dictionary.remove_ignored_word("frobnicator") == OK, "removes a project ignored word")
	issues = _scanner.scan_text("# frobnicator\n", "res://ignore.gd")
	_expect_issue(issues, "frobnicator", "comment", 0)
	if had_ignored_words_file:
		var restored_file := FileAccess.open(ignored_words_path, FileAccess.WRITE)
		if restored_file != null:
			restored_file.store_string(original_contents)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ignored_words_path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ignored_words_path.get_base_dir()))
	_dictionary.load_all("en_GB")


func _test_hunspell_british_dictionary() -> void:
	_expect(_dictionary.load_all("en_GB") == OK, "loads en_GB")
	for word in ["act", "acts", "car", "cars", "Cars", "colour", "organise", "behaviour", "organised", "organising", "colours"]:
		_expect(_dictionary.is_known(word), "en_GB accepts %s" % word)
	for word in ["color", "organize", "behavior"]:
		_expect(not _dictionary.is_known(word), "en_GB rejects %s" % word)


func _test_hunspell_american_dictionary() -> void:
	_expect(_dictionary.load_all("en_US") == OK, "loads en_US")
	for word in ["act", "acts", "car", "cars", "Cars", "color", "organize", "behavior", "organized", "organizing", "colors"]:
		_expect(_dictionary.is_known(word), "en_US accepts %s" % word)
	for word in ["colour", "organise", "behaviour"]:
		_expect(not _dictionary.is_known(word), "en_US rejects %s" % word)
	_dictionary.load_all("en_GB")


func _test_hunspell_suggestions() -> void:
	_dictionary.load_all("en_GB")
	var hello_suggestions: Array[String] = _dictionary.suggest("helllo", 8)
	var world_suggestions: Array[String] = _dictionary.suggest("worldd", 8)
	_expect("hello" in hello_suggestions, "suggests hello for helllo")
	_expect("world" in world_suggestions, "suggests world for worldd")


func _test_dictionary_discovery_and_fallback() -> void:
	var locales: PackedStringArray = _dictionary.discover_locales("res://missing_dictionary_root")
	_expect("en_GB" in locales and "en_US" in locales, "discovers bundled locales")
	_expect(_dictionary.load_all("en_MISSING") == OK, "falls back when locale is missing")
	_expect(_dictionary.active_locale == "en_GB", "fallback activates en_GB")
	_expect(not _dictionary.load_warning.is_empty(), "fallback reports a warning")


func _test_external_dictionary_rules() -> void:
	var root := "res://tests/fixtures/dicts"
	_expect(_dictionary.load_all("en_TEST", root) == OK, "loads a project dictionary override")
	_expect(_dictionary.active_locale == "en_TEST", "activates the external locale")
	_expect(_dictionary.is_known("test"), "accepts an external dictionary root")
	_expect(_dictionary.is_known("untests"), "accepts crossed prefix and suffix rules")
	_expect(not _dictionary.is_known("fix"), "respects NEEDAFFIX")
	_expect(_dictionary.is_known("unfix"), "accepts NEEDAFFIX with an affix")
	_expect(not _dictionary.is_known("bad"), "respects FORBIDDENWORD")
	_expect(not _dictionary.is_known("compound"), "respects ONLYINCOMPOUND")
	_expect(_dictionary.is_known("Godot"), "accepts KEEPCASE with original case")
	_expect(not _dictionary.is_known("godot"), "rejects KEEPCASE with changed case")
	_expect(_dictionary.load_all("en_BAD", root) == OK, "falls back from an incomplete external pair")
	_expect(_dictionary.active_locale == "en_GB", "incomplete external pair falls back to en_GB")
	_dictionary.load_all("en_GB")


func _test_issue_panel_tree() -> void:
	var panel = IssuesPanelScript.new()
	panel._ready()
	var issue := {
		"id": "res://test.gd:0:0:string:helllo",
		"path": "res://test.gd",
		"line": 0,
		"column": 0,
		"length": 6,
		"word": "helllo",
		"kind": "string",
		"context": "helllo",
	}
	var filename_issue := issue.duplicate()
	filename_issue.id = "res://asset.png:-1:0:filename:asset"
	filename_issue.path = "res://asset.png"
	filename_issue.line = -1
	filename_issue.word = "asset"
	filename_issue.kind = "filename"
	var folder_issue := issue.duplicate()
	folder_issue.id = "res://asssets:-1:0:folder:asssets"
	folder_issue.path = "res://asssets"
	folder_issue.line = -1
	folder_issue.word = "asssets"
	folder_issue.kind = "folder"
	var scene_node_issue := issue.duplicate()
	scene_node_issue.id = "res://main.tscn:2:12:scene_node:Frobnicator"
	scene_node_issue.path = "res://main.tscn"
	scene_node_issue.line = 2
	scene_node_issue.column = 12
	scene_node_issue.word = "Frobnicator"
	scene_node_issue.kind = "scene_node"
	var second_issue := issue.duplicate()
	second_issue.id = "res://test.gd:1:0:string:worldd"
	second_issue.line = 1
	second_issue.word = "worldd"
	panel.set_issues([issue, second_issue, filename_issue, folder_issue, scene_node_issue])
	var file_item: TreeItem = panel._find_file_item(issue.path)
	var issue_item: TreeItem = panel._find_issue_item(issue.id)
	_expect(
		panel._quick_fix_help.get_child(0).text.begins_with("To view suggestions"),
		"issue panel explains how to view suggestions before listing issues"
	)
	_expect(panel._quick_fix_help.get_child(1).text == "Command + .", "issue panel shows the macOS shortcut badge")
	_expect(panel._quick_fix_help.get_child(3).text == "Ctrl + .", "issue panel shows the Ctrl shortcut badge")
	_expect(file_item.collapsed, "issue panel files start collapsed")
	_expect(file_item.get_text(0) == "res://test.gd  2 issues", "file rows include plural issue counts")
	_expect(issue_item.get_first_child() == null, "problem rows have no expandable children")
	_expect(issue_item.get_text(0) == "\"helllo\": Unknown word. [Ln 1, Col 1]", "code issue labels use bracketed locations")
	_expect(file_item.get_custom_color(0) != Color(), "issue panel files use a custom error colour")
	var code_file_item: TreeItem = panel._find_file_item(issue.path)
	code_file_item.select(0)
	panel._on_item_mouse_selected(Vector2.ZERO, MOUSE_BUTTON_LEFT)
	_expect(not code_file_item.collapsed, "single-click expands a file row")
	issue_item.select(0)
	panel._on_item_mouse_selected(Vector2.ZERO, MOUSE_BUTTON_LEFT)
	_expect(issue_item.get_first_child() == null, "single-click does not add problem-row children")
	var activated_issues: Array[Dictionary] = []
	panel.issue_activated.connect(func(activated_issue: Dictionary): activated_issues.append(activated_issue))
	panel._on_item_activated()
	_expect(activated_issues.size() == 1 and activated_issues[0].id == issue.id, "activating a problem requests navigation")
	var filename_item: TreeItem = panel._find_issue_item(filename_issue.id)
	_expect(filename_item.get_text(0) == "\"asset\": Unknown word. [Filename issue]", "filename issues are labelled explicitly")
	_expect(panel._find_file_item(filename_issue.path).get_text(0) == "res://asset.png  1 issue", "file rows use singular issue counts")
	var folder_item: TreeItem = panel._find_issue_item(folder_issue.id)
	_expect(folder_item.get_text(0) == "\"asssets\": Unknown word. [Folder name issue]", "folder name issues are labelled explicitly")
	_expect(panel._find_file_item(folder_issue.path).get_text(0) == "res://asssets  1 issue", "folder rows use their directory path")
	var scene_node_item: TreeItem = panel._find_issue_item(scene_node_issue.id)
	_expect(
		scene_node_item.get_text(0) == "\"Frobnicator\": Unknown word. [Scene node name issue. Ln 3, Col 13]",
		"scene node name issues are labelled explicitly"
	)
	_expect(panel._find_file_item(scene_node_issue.path).get_text(0) == "res://main.tscn  1 issue", "scene rows use their scene path")
	code_file_item.collapsed = false
	panel._on_item_collapsed(code_file_item)
	panel.set_issues([issue, second_issue, filename_issue, folder_issue, scene_node_issue])
	_expect(not panel._find_file_item(issue.path).collapsed, "expanded file state survives refresh")
	panel.free()


func _test_bottom_panel_button_state() -> void:
	var button := Button.new()
	BottomPanelButtonScript.apply_issue_count(button, 0)
	_expect(button.text == "GDSpellGuard", "bottom panel tab has the default title with no issues")
	_expect(button.tooltip_text.is_empty(), "bottom panel tab clears its tooltip with no issues")

	BottomPanelButtonScript.apply_issue_count(button, 1)
	_expect(button.text == "GDSpellGuard (1)", "bottom panel tab shows a singular issue count")
	_expect(button.tooltip_text == "1 spelling issue", "bottom panel tab tooltip uses singular issue text")

	BottomPanelButtonScript.apply_issue_count(button, 3)
	_expect(button.text == "GDSpellGuard (3)", "bottom panel tab shows plural issue counts")
	_expect(button.tooltip_text == "3 spelling issues", "bottom panel tab tooltip uses plural issue text")

	BottomPanelButtonScript.apply_issue_count(button, 0)
	_expect(button.text == "GDSpellGuard", "bottom panel tab restores the default title when issues are resolved")

	var root := Control.new()
	var visible_button := Button.new()
	visible_button.text = "GDSpellGuard"
	root.add_child(visible_button)
	var found_buttons := BottomPanelButtonScript.find_gd_spell_guard_buttons(root)
	_expect(found_buttons.size() == 1 and found_buttons[0] == visible_button, "bottom panel tab lookup finds the visible GDSpellGuard button")
	root.free()
	button.free()


func _test_manage_words_dialog() -> void:
	var dialog = ManageWordsDialogScript.new()
	dialog._ready()
	dialog.set_state(PackedStringArray(["projectword"]), "en_GB", true)
	_expect(dialog.min_size.x >= 720, "Settings dialog starts wide enough for every tab")
	_expect(dialog.min_size.y <= 580, "Settings dialog uses a compact initial height")
	_expect(dialog._tabs.get_tab_title(0) == "Ignored Words", "Manage Words includes an Ignored Words tab")
	_expect(dialog._tabs.get_tab_title(1) == "Settings", "GDSpellGuard configuration includes a Settings tab")
	_expect(dialog._ignored_list.item_count == 1, "Manage Words lists project ignored words")
	_expect(dialog._ignore_short_words_check.button_pressed, "short unknown word filtering is enabled by default")
	_expect(
		dialog._ignore_short_words_check.text == "Ignore unknown words with 3 letters or fewer",
		"short-word setting clearly states that it applies to unknown words"
	)
	_expect(
		dialog._ignore_short_words_check.tooltip_text == "Unknown words with 3 letters or fewer will not be reported.",
		"short-word setting tooltip explains the filtering behavior"
	)
	var added_words: Array[String] = []
	dialog.add_ignored_word_requested.connect(func(word: String): added_words.append(word))
	dialog._ignored_word_input.text = "filenameword"
	dialog._update_add_state()
	_expect(not dialog._add_button.disabled, "ignored-word Add enables for entered text")
	dialog._on_add_pressed()
	_expect(added_words == ["filenameword"], "Manage Words can request a new ignored word")
	_expect(dialog._dictionary_option.item_count == 2, "Settings lists the two bundled dictionaries")
	_expect(dialog._settings_apply_button.disabled, "Settings Apply starts disabled for the active values")
	dialog._ignore_short_words_check.button_pressed = false
	dialog._update_settings_apply_state()
	_expect(not dialog._settings_apply_button.disabled, "Settings Apply enables after changing short-word filtering")
	dialog.set_state(PackedStringArray(["projectword"]), "en_GB", true)
	dialog._dictionary_option.select(1)
	dialog._update_settings_apply_state()
	_expect(not dialog._settings_apply_button.disabled, "Settings Apply enables after changing locale")
	var applied_settings: Array[Dictionary] = []
	dialog.settings_apply_requested.connect(func(locale: String, ignore_short_words: bool):
		applied_settings.append({"locale": locale, "ignore_short_words": ignore_short_words})
	)
	dialog._on_settings_apply_pressed()
	_expect(
		applied_settings == [{"locale": "en_US", "ignore_short_words": true}],
		"Settings Apply requests the selected values"
	)
	dialog.free()


func _test_generated_file_filtering() -> void:
	_expect(FileFilterScript.is_generated_or_hidden("res://font.ttf.import"), "skips generated .import files")
	_expect(FileFilterScript.is_generated_or_hidden("res://script.gd.uid"), "skips generated .uid files")
	_expect(FileFilterScript.is_generated_or_hidden("res://.hidden.png"), "skips hidden files")
	_expect(not FileFilterScript.is_generated_or_hidden("res://font.ttf"), "checks real font filenames")
	_expect(not FileFilterScript.is_generated_or_hidden("res://image.png"), "checks real image filenames")
	var always_excluded_paths := ["res://addons"]
	var excluded_paths := ["res://.godot", "res://addons", "res://gd_spell_guard", "res://gd_spell_guard_dicts"]
	var generated_root := "res://gd_spell_guard"
	_expect(
		FileFilterScript.is_excluded("res://addons", always_excluded_paths, excluded_paths, generated_root),
		"excludes the addons root"
	)
	_expect(
		FileFilterScript.is_excluded("res://addons/plugin_folder", always_excluded_paths, excluded_paths, generated_root),
		"excludes folders directly under addons"
	)
	_expect(
		FileFilterScript.is_excluded("res://addons/plugin/assets", always_excluded_paths, excluded_paths, generated_root),
		"excludes folders nested under addons"
	)
	for addon_file in [
		"res://addons/plugin.cfg",
		"res://addons/icon.png",
		"res://addons/data.json",
		"res://addons/plugin/script.gd",
		"res://addons/plugin/scene.tscn",
	]:
		_expect(
			not FileFilterScript.should_check_file(addon_file, always_excluded_paths, excluded_paths, generated_root),
			"skips every file type under addons: %s" % addon_file
		)
	_expect(
		not FileFilterScript.should_check_file("res://addons/plugin/typoo.gd", always_excluded_paths, excluded_paths, generated_root),
		"skips gd files nested under addons"
	)
	_expect(
		not FileFilterScript.should_check_file("res://gd_spell_guard/ignored_words.txt", always_excluded_paths, excluded_paths, generated_root),
		"skips GDSpellGuard generated configuration files"
	)
	_expect(
		FileFilterScript.should_check_file("res://addons_typoo/file.gd", always_excluded_paths, excluded_paths, generated_root),
		"does not exclude paths that only share the addons prefix"
	)


func _test_quick_fix_hover_issue_ranges() -> void:
	var hover = QuickFixHoverScript.new()
	var issue := {
		"id": "res://test.gd:0:4:identifier:helllo",
		"path": "res://test.gd",
		"line": 0,
		"column": 4,
		"length": 6,
		"word": "helllo",
		"kind": "identifier",
		"context": "var helllo = 1",
	}
	hover.set_issues([issue])
	_expect(hover._find_issue(0, 4).id == issue.id, "hover detects the first character of an issue")
	_expect(hover._find_issue(0, 9).id == issue.id, "hover detects the last character of an issue")
	_expect(hover._find_issue(0, 10).is_empty(), "hover excludes the position after an issue")
	hover._visible_issue = hover._find_issue(0, 4)
	hover.hide_card()
	_expect(hover._find_issue(0, 4).id == issue.id, "closing the hover card does not mutate stored issues")
	hover.free()


func _test_undoable_replacement() -> void:
	var code_edit := CodeEdit.new()
	code_edit.text = "var helllo = 1"
	code_edit.begin_complex_operation()
	code_edit.select(0, 4, 0, 10)
	code_edit.delete_selection()
	code_edit.insert_text_at_caret("hello")
	code_edit.end_complex_operation()
	_expect(code_edit.text == "var hello = 1", "quick fix replacement updates one occurrence")
	code_edit.undo()
	_expect(code_edit.text == "var helllo = 1", "quick fix replacement is one undoable operation")
	_expect(code_edit.get_menu() != null, "CodeEdit exposes its context menu")
	code_edit.free()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _expect_words(pieces: Array[Dictionary], expected: Array, message: String) -> void:
	var actual: Array[String] = []
	for piece in pieces:
		actual.append(piece.word)
	if actual != expected:
		_fail("%s: expected %s, got %s" % [message, expected, actual])


func _expect_issue(issues: Array[Dictionary], word: String, kind: String, line: int) -> void:
	for issue in issues:
		if issue.word == word and issue.kind == kind and issue.line == line:
			return
	_fail("expected issue %s (%s) on line %d; got %s" % [word, kind, line, _summarize(issues)])


func _expect_no_issue(issues: Array[Dictionary], word: String) -> void:
	for issue in issues:
		if issue.word == word:
			_fail("did not expect issue %s; got %s" % [word, _summarize(issues)])
			return


func _summarize(issues: Array[Dictionary]) -> String:
	var values: PackedStringArray = []
	for issue in issues:
		values.append("%s:%s:%d" % [issue.word, issue.kind, issue.line])
	return ", ".join(values)


func _fail(message: String) -> void:
	_failures += 1
	push_error(message)
