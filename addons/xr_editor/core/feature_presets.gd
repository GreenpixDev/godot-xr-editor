@tool
class_name XREFeaturePresets
extends RefCounted
## Named sets of the values of every feature setting (D-193): "3D", "Cards", whatever the author keeps
## to switch between at once. A preset holds a value for every key of [constant XREFeatureSettings.DEFINITIONS]
## but not the controls (layout, bindings), which follow the runtime. Kept in a file of their own next to the
## settings', per project and machine, outside git.
## [br][br]
## Which preset is in use is not kept: it is the first whose values are all the current ones
## ([method current_name]), else none, "Custom". Applying one goes through [method XREDocument.apply_preset].

## Emitted when the list or a preset's values changed.
signal changed

## The most characters of a name.
const MAX_NAME := 24
const _SECTION := "preset_%d"
const _NAME := "name"
## The presets a new file starts with: "3D" is the settings as they are with Graph space Riser and
## [constant SEED_3D_VALUES], "Cards" with Cards.
const SEED_3D := "3D"
const SEED_CARDS := "Cards"
## What "3D" has over the settings as they are: Focus Front, Defocus Off, Hover outline On (D-197); Riser ports
## Connectors, Port value Tags only, Turn grid 45°, Name tip At ray, Number input Drums 3D (D-200).
const SEED_3D_VALUES: Dictionary[StringName, StringName] = {
	XREFeatureSettings.FOCUS: XREFeatureSettings.FRONT,
	XREFeatureSettings.DEFOCUS: XREFeatureSettings.OFF,
	XREFeatureSettings.HOVER_OUTLINE: XREFeatureSettings.ON,
	XREFeatureSettings.RISER_PORTS: XREFeatureSettings.CONNECTORS,
	XREFeatureSettings.PORT_VALUE: XREFeatureSettings.TAGS_ONLY,
	XREFeatureSettings.TURN_GRID: XREFeatureSettings.GRID_45,
	XREFeatureSettings.NAME_TIP: XREFeatureSettings.AT_RAY,
	XREFeatureSettings.NUMBER_INPUT: XREFeatureSettings.DRUMS,
}

## File the presets persist in, or empty to keep them in memory.
var path := ""
## Whether the file was not there when this was made, so that the seed presets are yet to be made.
var fresh := true
var _names: Array[String] = []
var _values: Dictionary[String, Dictionary] = {}


func _init(file: String = "") -> void:
	path = file
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	fresh = false
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	for section: String in config.get_sections():
		var name := str(config.get_value(section, _NAME, "")).strip_edges()
		if name.is_empty() or name in _values:
			continue
		var values: Dictionary = {}
		for key: StringName in XREFeatureSettings.DEFINITIONS:
			var saved: Variant = config.get_value(section, String(key), "")
			if saved is String and StringName(saved) in XREFeatureSettings.get_values(key):
				values[key] = StringName(saved)
		_names.append(name)
		_values[name] = values


## The values of every setting of [param features] as they are now.
static func snapshot(features: XREFeatureSettings) -> Dictionary:
	var values: Dictionary = {}
	for key: StringName in XREFeatureSettings.DEFINITIONS:
		values[key] = features.get_value(key)
	return values


## The names, in the order they were made.
func get_names() -> Array[String]:
	return _names.duplicate()


func has_preset(name: String) -> bool:
	return name in _values


## The values of preset [param name] for every setting: one it doesn't keep, or keeps with a value that
## is none now, is at its default. Empty for an unknown name.
func get_values(name: String) -> Dictionary:
	if not name in _values:
		return {}
	var kept: Dictionary = _values[name]
	var values: Dictionary = {}
	for key: StringName in XREFeatureSettings.DEFINITIONS:
		values[key] = kept.get(key, XREFeatureSettings.get_default(key))
	return values


## The name of the first preset whose values are the ones [param features] has, or empty.
func current_name(features: XREFeatureSettings) -> String:
	var now := snapshot(features)
	for name: String in _names:
		if get_values(name) == now:
			return name
	return ""


## A name no preset has: [param base], else with a number after it.
func unique_name(base: String = "Preset") -> String:
	var name := base
	var number := 2
	while name in _values:
		name = "%s %d" % [base, number]
		number += 1
	return name


## The name as it is kept: trimmed, at most [constant MAX_NAME] long; empty if there is none.
static func clean(name: String) -> String:
	return name.strip_edges().left(MAX_NAME).strip_edges()


## Keeps [param values] as preset [param name], making it or putting them over it. False for an empty name.
func save(name: String, values: Dictionary) -> bool:
	name = clean(name)
	if name.is_empty():
		return false
	var kept: Dictionary = {}
	for key: StringName in XREFeatureSettings.DEFINITIONS:
		if key in values and StringName(values[key]) in XREFeatureSettings.get_values(key):
			kept[key] = StringName(values[key])
	if not name in _values:
		_names.append(name)
	_values[name] = kept
	_save()
	changed.emit()
	return true


## Gives preset [param name] the name [param new_name]. False if it is unknown, the new name is empty or
## another preset's, or nothing changes.
func rename(name: String, new_name: String) -> bool:
	new_name = clean(new_name)
	if not name in _values or new_name.is_empty() or new_name == name or new_name in _values:
		return false
	_names[_names.find(name)] = new_name
	_values[new_name] = _values[name]
	_values.erase(name)
	_save()
	changed.emit()
	return true


## Takes preset [param name] away. False if it is unknown.
func remove(name: String) -> bool:
	if not name in _values:
		return false
	_names.erase(name)
	_values.erase(name)
	_save()
	changed.emit()
	return true


## Makes "3D" and "Cards" from [param features] as they are now when this is a new file: the same values,
## Graph space Riser with [constant SEED_3D_VALUES] and Graph space Cards. Once: a seed the author took
## away does not come back.
func seed(features: XREFeatureSettings) -> void:
	if not fresh:
		return
	fresh = false
	var now := snapshot(features)
	var riser := now.duplicate()
	riser[XREFeatureSettings.GRAPH_SPACE] = XREFeatureSettings.RISER
	riser.merge(SEED_3D_VALUES, true)
	save(SEED_3D, riser)
	now[XREFeatureSettings.GRAPH_SPACE] = XREFeatureSettings.CARDS
	save(SEED_CARDS, now)


func _save() -> void:
	if path.is_empty():
		return
	var config := ConfigFile.new()
	for index: int in _names.size():
		var section := _SECTION % index
		config.set_value(section, _NAME, _names[index])
		var kept: Dictionary = _values[_names[index]]
		for key: StringName in kept:
			config.set_value(section, String(key), String(kept[key]))
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if config.save(path) != OK:
		push_error("XR Editor: can't save feature presets to " + path)
