extends SceneTree
## Headless tests of the feature presets (docs/decisions.md, D-193): [XREFeaturePresets] (the seed made once,
## what a preset keeps, the one in use, names, the file) and what [XREDocument] does with them (applying one
## is a single undo step, every way of changing them one operation). The Settings window's menu is tested
## in scripts/test_panels.gd. Used by scripts/check.sh, not shipped with the plugin. Prints
## "test_presets: FAILED ..." for every failed check and a summary line at the end.

const FILE := "user://test_presets.cfg"
const SETTINGS := "user://test_presets_features.cfg"

var _checks := 0
var _failures := 0
var _operations: Array[String] = []


## A document with no scene: only its settings, presets and history.
class FakeDocument extends XREDocument:
	func get_scene_root() -> Node:
		return null

	func get_selection() -> Array[Node]:
		return []

	func select(_nodes: Array[Node], _source: Source) -> void:
		pass

	func preview_transform(_node: Node3D, _xform: Transform3D) -> void:
		pass

	func commit_transforms(_nodes: Array[Node3D], _befores: Array[Transform3D], _source: Source) -> void:
		pass

	func set_property(_object: Object, _property: StringName, _value: Variant, _source: Source) -> void:
		pass

	func preview_property(_object: Object, _property: StringName, _value: Variant) -> void:
		pass

	func commit_property(_object: Object, _property: StringName, _before: Variant, _source: Source) -> void:
		pass

	func add_node(_node: Node, _parent: Node, _source: Source) -> void:
		pass

	func remove_nodes(_nodes: Array[Node], _source: Source) -> void:
		pass

	func duplicate_nodes(_nodes: Array[Node], _move: Transform3D, _source: Source) -> Array[Node]:
		return []

	func _add_pasted(_pasted: Array[Node], _root: Node, _source: Source) -> void:
		pass

	func save(_source: Source) -> Error:
		return OK

	func open_scene(_path: String, _source: Source) -> Error:
		return ERR_UNAVAILABLE

	func list_folder(_path: String) -> PackedStringArray:
		return PackedStringArray()

	func get_file_type(_path: String) -> StringName:
		return &""

	func play(_source: Source, _separate_app: bool) -> Error:
		return OK

	func stop_playing(_source: Source) -> void:
		pass

	func is_playing() -> bool:
		return false

	func get_snap() -> XRESnap:
		return XRESnap.new(false, 0.0, 0.0, 0.0)


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, what: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("test_presets: FAILED " + what)


func _run() -> void:
	_clean()
	_test_seed()
	_test_values()
	_test_names()
	await _test_document()
	_clean()
	print("test_presets: %d of %d checks failed" % [_failures, _checks])
	quit(1 if _failures > 0 else 0)


func _clean() -> void:
	for file: String in [FILE, SETTINGS]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


## A new file starts with 3D (Graph space Riser) and Cards from the settings as they are, once.
func _test_seed() -> void:
	var s := XREFeatureSettings
	var features := XREFeatureSettings.new()
	features.set_value(s.NODE_STYLE, s.CLASSIC)
	var presets := XREFeaturePresets.new(FILE)
	_check(presets.fresh and presets.get_names().is_empty(), "a file that isn't there is fresh, with no presets")
	presets.seed(features)
	_check(presets.get_names() == ["3D", "Cards"], "the seed is 3D and Cards: %s" % [presets.get_names()])
	var riser := presets.get_values("3D")
	var cards := presets.get_values("Cards")
	_check(riser[s.GRAPH_SPACE] == s.RISER and cards[s.GRAPH_SPACE] == s.CARDS, "3D is Graph space Riser, Cards is Cards")
	_check(riser[s.NODE_STYLE] == s.CLASSIC and cards[s.NODE_STYLE] == s.CLASSIC, "both are the settings as they were")
	_check(riser.size() == s.DEFINITIONS.size(), "a preset has a value for every setting")
	# D-197: 3D has Focus Front, Defocus Off and Hover outline On; Cards keeps them as they were.
	_check(riser[s.FOCUS] == s.FRONT and riser[s.DEFOCUS] == s.OFF and riser[s.HOVER_OUTLINE] == s.ON,
			"3D is Focus Front, Defocus Off, Hover outline On")
	_check(cards[s.FOCUS] == features.get_value(s.FOCUS) and cards[s.DEFOCUS] == features.get_value(s.DEFOCUS)
			and cards[s.HOVER_OUTLINE] == features.get_value(s.HOVER_OUTLINE), "Cards keeps focus as the settings were")
	# D-200: 3D also has the author's headset choices; Cards keeps them as they were.
	_check(riser[s.RISER_PORTS] == s.CONNECTORS and riser[s.PORT_VALUE] == s.TAGS_ONLY and riser[s.TURN_GRID] == s.GRID_45
			and riser[s.NAME_TIP] == s.AT_RAY and riser[s.NUMBER_INPUT] == s.DRUMS,
			"3D is Riser ports Connectors, Port value Tags only, Turn grid 45°, Name tip At ray, Number input Drums 3D")
	for key: StringName in [s.RISER_PORTS, s.PORT_VALUE, s.TURN_GRID, s.NAME_TIP, s.NUMBER_INPUT]:
		_check(cards[key] == features.get_value(key), "Cards keeps %s as the settings were" % key)
	_check(riser[s.ANTIALIASING] == features.get_value(s.ANTIALIASING), "3D keeps antialiasing as the settings were")
	features.set_value(s.GRAPH_SPACE, s.RISER)
	for key: StringName in XREFeaturePresets.SEED_3D_VALUES: features.set_value(key, XREFeaturePresets.SEED_3D_VALUES[key])
	_check(presets.current_name(features) == "3D", "the settings of a preset are in use as it")
	features.set_value(s.NODE_STYLE, s.ARCHETYPES)
	_check(presets.current_name(features).is_empty(), "one changed, none is in use")
	var again := XREFeaturePresets.new(FILE)
	_check(not again.fresh and again.get_names() == ["3D", "Cards"] and again.get_values("Cards") == cards, "the file keeps them")
	again.remove("3D")
	var reread := XREFeaturePresets.new(FILE)
	reread.seed(features)
	_check(reread.get_names() == ["Cards"], "a seed taken away doesn't come back")
	for name: String in reread.get_names(): reread.remove(name)
	_check(XREFeaturePresets.new(FILE).get_names().is_empty() and not XREFeaturePresets.new(FILE).fresh, "and neither when none is left")


## A setting a preset doesn't keep is at its default, a value that is none now is skipped.
func _test_values() -> void:
	var s := XREFeatureSettings
	var presets := XREFeaturePresets.new()
	presets.save("Part", {s.NODE_STYLE: s.CLASSIC, s.GRAPH_SPACE: &"nonsense", &"no_such_setting": s.ON})
	var values := presets.get_values("Part")
	_check(values[s.NODE_STYLE] == s.CLASSIC and values[s.GRAPH_SPACE] == s.get_default(s.GRAPH_SPACE) and not &"no_such_setting" in values,
			"a preset keeps the values it can, the others are defaults")
	var features := XREFeatureSettings.new()
	features.set_value(s.NODE_STYLE, s.CLASSIC)
	_check(presets.current_name(features) == "Part", "so it is in use with those and the rest at defaults")
	_check(presets.get_values("nothing").is_empty(), "an unknown preset has no values")
	var file := XREFeaturePresets.new(FILE)
	file.save("Saved", {s.NODE_STYLE: s.CLASSIC})
	var config := ConfigFile.new()
	config.load(FILE)
	config.set_value("preset_0", "graph_space", "nonsense")
	config.save(FILE)
	_check(XREFeaturePresets.new(FILE).get_values("Saved")[s.GRAPH_SPACE] == s.get_default(s.GRAPH_SPACE), "a value in the file that is none now is read as the default")


func _test_names() -> void:
	var presets := XREFeaturePresets.new()
	_check(not presets.save("   ", {}) and presets.get_names().is_empty(), "an empty name makes nothing")
	_check(presets.save("  Long name " + "x".repeat(40), {}) and presets.get_names()[0].length() <= XREFeaturePresets.MAX_NAME, "a name is trimmed and cut")
	_check(presets.unique_name("Preset") == "Preset" and presets.save("Preset", {}) and presets.unique_name("Preset") == "Preset 2", "a new name is one no preset has")
	presets.save("B", {})
	_check(presets.rename("B", "C") and presets.has_preset("C") and not presets.has_preset("B") and presets.get_names().back() == "C", "a rename keeps the place")
	_check(not presets.rename("C", "Preset") and not presets.rename("C", " ") and not presets.rename("C", "C") and not presets.rename("none", "D"), "and refuses a name that is taken, empty or the same, or an unknown preset")
	var count := presets.get_names().size()
	_check(presets.save("C", {XREFeatureSettings.NODE_STYLE: XREFeatureSettings.CLASSIC}) and presets.get_names().size() == count, "keeping under a name that is there puts over it")
	_check(presets.remove("C") and not presets.remove("C"), "a preset goes once")


func _record(operation: StringName, source: XREDocument.Source, _nodes: Array[Node], _time: int) -> void:
	_operations.append("%s %s" % [operation, XREDocument.Source.keys()[source]])


## Applying a preset: every setting that differs, one operation, one undo step; the others one operation each.
func _test_document() -> void:
	var s := XREFeatureSettings
	var document := FakeDocument.new()
	document.features = XREFeatureSettings.new(SETTINGS)
	document.operation_recorded.connect(_record)
	document.set_feature(s.NODE_STYLE, s.CLASSIC, XREDocument.Source.TOOL)
	document.set_feature(s.WIRE_BENDS, s.OFF, XREDocument.Source.TOOL)
	await process_frame
	_operations.clear()
	_check(document.save_preset("Mine", XREDocument.Source.PANEL) and _operations == ["save_preset PANEL"], "keeping the settings is one operation")
	document.set_feature(s.NODE_STYLE, s.ARCHETYPES, XREDocument.Source.TOOL)
	document.set_feature(s.WIRE_BENDS, s.ON, XREDocument.Source.TOOL)
	document.set_feature(s.GRAPH_SPACE, s.RISER, XREDocument.Source.TOOL)
	await process_frame
	_operations.clear()
	_check(document.apply_preset("Mine", XREDocument.Source.PANEL), "a preset is applied")
	_check(document.features.get_value(s.NODE_STYLE) == s.CLASSIC and document.features.get_value(s.WIRE_BENDS) == s.OFF and document.features.get_value(s.GRAPH_SPACE) == s.CARDS,
			"every setting that differed has its value")
	_check(_operations == ["apply_preset PANEL"], "one operation: %s" % [_operations])
	_check(not document.apply_preset("Mine", XREDocument.Source.PANEL) and _operations.size() == 1, "applied again, nothing changes and nothing is recorded")
	await process_frame
	_check(document.undo(XREDocument.Source.TOOL), "undo")
	_check(document.features.get_value(s.NODE_STYLE) == s.ARCHETYPES and document.features.get_value(s.WIRE_BENDS) == s.ON and document.features.get_value(s.GRAPH_SPACE) == s.RISER,
			"puts back all of them in one step")
	var saved := XREFeatureSettings.new(SETTINGS)
	_check(saved.get_value(s.NODE_STYLE) == s.ARCHETYPES and saved.get_value(s.GRAPH_SPACE) == s.RISER, "and the settings file has them")
	_check(not document.apply_preset("nothing", XREDocument.Source.PANEL) and not document.delete_preset("nothing", XREDocument.Source.PANEL), "an unknown preset is refused")
	_operations.clear()
	_check(document.rename_preset("Mine", "Yours", XREDocument.Source.PANEL) and document.delete_preset("Yours", XREDocument.Source.PANEL) and not document.save_preset(" ", XREDocument.Source.PANEL),
			"rename and delete work, an empty name is refused")
	_check(_operations == ["rename_preset PANEL", "delete_preset PANEL"], "each is one operation: %s" % [_operations])
