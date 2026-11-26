@tool
class_name XREBlueprintNumberInput
extends Node3D
## The second way to set a number (D-176), as an alarm clock does, after the
## approved concept (https://claude.ai/artifact/DytZ4PCECwxp1f1Vqxcxi9): over
## the token a plate of drums, one a place — a cylinder in 3D, a column of
## digits flat — or a clock face whose hand sets the place in a frame. A plus
## and a minus at each end add and take off places; ✓ × ⌨ over the plate keep,
## put back or type the number. It stays open until ✓, ×, ⌨ or a click away.
##
## Its places are [XREBlueprintNumberPlaces]; its parts, glyphs included, are
## instances of three MultiMeshes with one shader ([code]number_input.gdshader[/code]):
## the plate and the flat parts, the drums in 3D, and what lies over them —
## three draw calls and the line of help, drawn over everything (D-058). The
## ray is met analytically on the input's plane.

## What the ray is on ([method pick]): nothing, a part of the plate that does
## nothing, the bar's ⌨ × ✓, the clock's dial; a place or a ± is its item's index.
const NONE := -1
const PLATE := 300
const KEYS := 100
const CANCEL := 101
const OK := 102
const DIAL := 200
## The kinds of the row's items: a + or − at an end, the point, a place.
const ITEM_BUTTON := 0
const ITEM_POINT := 1
const ITEM_PLACE := 2
## A ± item's button: the end it is at and what it does, as [code][+][−] digits [−][+][/code].
const LEFT_ADD := 0
const LEFT_REMOVE := 1
const RIGHT_REMOVE := 2
const RIGHT_ADD := 3
## The concept's sizes (D-176, a calculation there): digits 18 mm apart on a
## drum, no closer than the number line's ticks ([constant XREBlueprintTokenEditor.LINE_STEP_GAP]);
## ten to a turn, so a drum in 3D is 18 mm / 36° ≈ 28.6 mm in radius; drums
## 24 mm wide, 4 mm apart; the ± 18 mm, the point 9 mm wide; the clock's cells
## 22 mm wide, 3 mm apart, its dial 62 mm in radius with its digits at 46 mm.
const PITCH := 0.018
const DIGIT_ANGLE := PI / 5.0
const DRUM_RADIUS := PITCH / DIGIT_ANGLE
const DRUM_WIDTH := 0.024
const DRUM_GAP := 0.004
const BUTTON := 0.018
const POINT_WIDTH := 0.009
const CELL := 0.022
const CELL_GAP := 0.003
const DIAL_RADIUS := 0.062
const MARK_RADIUS := 0.046
## The plate's bottom over the token, as the number line's ([constant XREBlueprintTokenEditor.LINE_LIFT]).
const LIFT := XREBlueprintTokenEditor.LINE_LIFT
## How many times the concept's size the input is drawn, grown about its plate's
## foot [constant LIFT] over the origin: the author found it small in the headset (D-176).
## Every size above stays the concept's, in the input's own space.
const SIZE := 1.5
## The bar of ✓ × ⌨: its size, its buttons' places and reach.
const BAR_SIZE := Vector2(0.104, 0.026)
const BAR_STEP := 0.032
const BAR_REACH := 0.015
## A drag shorter than this, in meters along the drum, is a click: a tap on a digit turns the drum to it.
const DRAG_LEAST := 0.003
## A drum let go after resting this long doesn't roll on.
const FLING_REST_USEC := 90000
const FLING_MOST := 40.0
## A dim leading zero, or a place behind the hand, keeps this share of its light.
const DIM := 0.45
## The glyphs of the atlas: 0 to 9, then these.
const GLYPH_PLUS := 10
const GLYPH_MINUS := 11
const GLYPH_POINT := 12
const GLYPH_TIMES := 13
const GLYPH_CHECK := 14
const GLYPH_KEYS := 15
## The bar's glyphs: ⌨ × ✓.
const BAR_GLYPHS: Array[int] = [GLYPH_KEYS, GLYPH_TIMES, GLYPH_CHECK]
const ATLAS_CELL := Vector2i(128, 96)
const ATLAS_COLUMNS := 4
const ATLAS_FONT := 76
const ATLAS_BASELINE := 75
## The parts' kinds in the shader: a glyph, a flat drum, a rounded rectangle, a
## panel with its edge, a frame, a disc, a ring, a drum in 3D.
const PART_GLYPH := 0
const PART_COLUMN := 1
const PART_RECT := 2
const PART_PANEL := 3
const PART_FRAME := 4
const PART_DISC := 5
const PART_RING := 6
const PART_DRUM := 7
## Floats an instance takes in a MultiMesh buffer: a 3 × 4 transform, a color, the custom data.
const STRIDE := 20
## The concept's colors.
const PANEL_FILL := Color8(29, 32, 38, 247)
const BAND := Color("353b48")
const BUTTON_FILL := Color("2b2f38")
const BUTTON_LIT := Color("4a5060")
const BUTTON_OFF := Color("22252c")
const BUTTON_TEXT := Color("dfe4ee")
const BUTTON_TEXT_OFF := Color("555b68")
const POINT_COLOR := Color("f1f3f7")
const BAR_TEXT := Color("e6e9f0")
const HINT_COLOR := Color("a9b0bf")
const TICK := Color("59606f")
const MARK := Color("9aa1b0")
const MARK_LIT := Color("c4cad6")
const HAND := Color("e9edf5")
const CELL_LIT := Color("3a404c")
const CELL_TEXT := Color("c4cad6")
const CELL_ZERO := Color("6b7283")
const DRUMS_HELP := "drag a drum ↑↓  ·  stick ↑↓ a step  ·  tap a digit  ·  + − a place  ·  ✓ keep  ·  × back"
const CLOCK_HELP := "tap a place above  ·  turn the hand or tap a digit  ·  it goes on to the next place  ·  ✓ keep  ·  × back"

## Which input: [constant XREFeatureSettings.DRUMS], [constant XREFeatureSettings.FLAT_DRUMS]
## or [constant XREFeatureSettings.CLOCK]; empty while closed.
var variant := &""
var places := XREBlueprintNumberPlaces.new()
## The least and the most the number goes to, NAN for no bound (D-063).
var minimum := NAN
var maximum := NAN
var _start: Variant = 0
var _value: Variant = 0
## The number the places stood on when the input opened or was put back.
var _opened: Variant = 0
## The clock's place in the frame.
var _active := -1
## The place held by the trigger, or -1; for a drum where and when it was taken and how it moved.
var _held := -1
var _held_moved := false
var _held_from := 0.0
var _held_position := 0.0
var _held_last := 0.0
var _held_usec := 0
var _held_speed := 0.0
var _held_point := Vector3.ZERO
var _hover := NONE
## The row's items: kind, middle, width, and the place or the button.
var _item_kinds := PackedInt32Array()
var _item_x := PackedFloat32Array()
var _item_width := PackedFloat32Array()
var _item_of := PackedInt32Array()
var _inner_x := 0.0
var _inner_width := 0.0
var _row_width := 0.0
## The plate: its middle and height for the drums; the clock's dial and row of places.
var _middle := 0.0
var _plate_height := 0.0
var _plate_width := 0.0
var _dial_y := 0.0
var _row_y := 0.0
var _bar_y := 0.0
## Where the ray is met: the rectangle in the plane [member _hit_z] from the plate.
var _hit := Rect2()
var _hit_z := 0.0
## Where the last [method pick] met the input: on the hit plane, on the plate, and how far.
var _picked_point := Vector3.ZERO
var _picked_on := Vector3.ZERO
var _picked_distance := 0.0
## Whether the parts must be written again.
var _dirty := false
var _base: MultiMeshInstance3D
var _drums: MultiMeshInstance3D
var _top: MultiMeshInstance3D
## Their buffers, written in place; one part's floats before they go in.
var _base_buffer := PackedFloat32Array()
var _drum_buffer := PackedFloat32Array()
var _top_buffer := PackedFloat32Array()
var _part := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
var _counts := PackedInt32Array([0, 0, 0])
var _counting := false
## Every part is written, not only those that change: as the input is laid out.
var _whole := true
var _help: Label3D
static var _atlas: Texture2D
static var _material: ShaderMaterial
static var _drum_mesh: ArrayMesh
static var _quad: QuadMesh


func _init() -> void:
	name = "NumberInput"
	top_level = true
	visible = false


## Whether the input is open.
func is_open() -> bool:
	return visible and not variant.is_empty()


## Opens the input of [param kind] at [param pose] — its plate [constant LIFT]
## over the origin, facing along its Z — on [param value], kept between
## [param least] and [param most] (NAN: no bound): a sign place only with no
## least; [param carry] as the Carry setting; at most [param most_integer] integer places.
func open(pose: Transform3D, value: Variant, kind: StringName, least: float = NAN, carry: bool = false, most: float = NAN, most_integer: int = XREBlueprintNumberPlaces.MOST_INTEGER) -> void:
	variant = kind
	minimum = least
	maximum = most
	places = XREBlueprintNumberPlaces.new()
	places.carry = carry
	places.most_integer = most_integer
	places.setup(value, is_nan(least))
	_start = value
	_value = places.value()
	_opened = _value
	_active = places.first_digit() if variant == XREFeatureSettings.CLOCK else -1
	_held = -1
	_hover = NONE
	# [constant SIZE] times larger, the plate's foot kept LIFT over the origin.
	global_transform = pose * Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3(0.0, LIFT * (1.0 - SIZE), 0.0))
	_build()
	visible = true


## Closes the input.
func close() -> void:
	variant = &""
	_held = -1
	visible = false
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_base = null
	_drums = null
	_top = null
	_help = null


## The number the places stand on, within its bounds, an int for an integer;
## the number it opened on while they stand where they opened: finer than a
## millionth, that one isn't rounded by an input left as it was.
func get_value() -> Variant:
	if typeof(_value) == typeof(_opened) and _value == _opened: return _start
	return bounded(_value)


## [param value] within [member minimum] and [member maximum].
func bounded(value: Variant) -> Variant:
	var result := float(value)
	if not is_nan(minimum): result = maxf(result, minimum)
	if not is_nan(maximum): result = minf(result, maximum)
	if result == float(value): return value
	return roundi(result) if value is int else result


## The value the input opened on.
func get_start() -> Variant:
	return _start


## Puts the places back on the value the input opened on (×).
func reset() -> void:
	places.setup(_start, is_nan(minimum))
	_value = places.value()
	_opened = _value
	_active = places.first_digit() if variant == XREFeatureSettings.CLOCK else -1
	_held = -1
	_build()


## The clock's place in the frame, -1 for the drums.
func get_active() -> int:
	return _active


## The place held by the trigger, or -1.
func get_held() -> int:
	return _held


## Whether the places are still: none held, rolling or easing.
func is_still() -> bool:
	if _held >= 0: return false
	for index: int in places.size():
		if absf(places.positions[index] - roundf(places.positions[index])) > 0.0001 or absf(places.speeds[index]) > 0.0: return false
		if not is_nan(places.targets[index]) and places.targets[index] != places.positions[index]: return false
	return true


## The local height of the plate's middle over the origin.
func get_plate_middle() -> float:
	if variant == XREFeatureSettings.CLOCK: return (_row_y + 0.022 + LIFT) * 0.5
	return _middle


## How high the input's top — the top of its line of help — stands over the
## origin of the pose it opened at, in that pose's meters ([constant SIZE] counted).
func get_top() -> float:
	return _hit.end.y * SIZE + LIFT * (1.0 - SIZE)


## The input as a sphere, its center and its radius in [code]w[/code], for
## what covers it to become see-through (D-066); radius 0 while closed.
func focus_sphere() -> Vector4:
	if not is_open(): return Vector4.ZERO
	var center := global_transform * Vector3(_hit.get_center().x, _hit.get_center().y, 0.01)
	return Vector4(center.x, center.y, center.z, _hit.size.length() * 0.5 * SIZE)


#region Layout

## Lays the row of places, sizes the plate and writes every part.
func _build() -> void:
	var clock := variant == XREFeatureSettings.CLOCK
	_lay_row(CELL if clock else DRUM_WIDTH, CELL_GAP if clock else DRUM_GAP)
	if clock:
		_dial_y = LIFT + 0.008 + DIAL_RADIUS
		_row_y = _dial_y + DIAL_RADIUS + 0.024
		_plate_width = maxf(_row_width, 2.0 * DIAL_RADIUS) + 0.024
		var top := _row_y + 0.022
		_plate_height = top - LIFT
		_middle = (top + LIFT) * 0.5
		_bar_y = top + 0.018
		_hit_z = 0.003
		_hit = Rect2(-_plate_width * 0.5, LIFT - 0.004, _plate_width, top + 0.032 - (LIFT - 0.004))
	else:
		var flat := variant == XREFeatureSettings.FLAT_DRUMS
		_plate_height = 5.0 * PITCH + 0.014 if flat else 2.0 * DRUM_RADIUS + 0.016
		_middle = LIFT + _plate_height * 0.5
		_plate_width = _row_width + 0.02
		_bar_y = _middle + _plate_height * 0.5 + 0.018
		_hit_z = 0.003 if flat else DRUM_RADIUS
		var width := maxf(_plate_width, 0.11)
		var top := _middle + _plate_height * 0.5 + 0.032
		_hit = Rect2(-width * 0.5, LIFT - 0.004, width, top - (LIFT - 0.004))
	if _base == null: _make_meshes()
	_help.text = CLOCK_HELP if clock else DRUMS_HELP
	_help.position = Vector3(0.0, _bar_y + 0.026, 0.004)
	# Counted first, so that each MultiMesh holds just its parts.
	_counting = true
	_write()
	_counting = false
	for index: int in 3:
		var instance := _instance(index)
		if instance.multimesh.instance_count != _counts[index]:
			instance.multimesh.instance_count = 0
			instance.multimesh.instance_count = _counts[index]
		instance.visible = _counts[index] > 0
	_base_buffer.resize(_counts[0] * STRIDE)
	_drum_buffer.resize(_counts[1] * STRIDE)
	_top_buffer.resize(_counts[2] * STRIDE)
	_whole = true
	_write()
	_whole = false


## MultiMesh [param index]: 0 the plate, 1 the drums, 2 what lies over them.
func _instance(index: int) -> MultiMeshInstance3D:
	match index:
		0: return _base
		1: return _drums
	return _top


## The row of [code][+][−] places [−][+][/code] (the right ones only for a
## fraction), the point before the first fraction place, centered on 0.
func _lay_row(cell: float, gap: float) -> void:
	_item_kinds.clear()
	_item_x.clear()
	_item_width.clear()
	_item_of.clear()
	var at := 0.0
	at = _add_item(ITEM_BUTTON, LEFT_ADD, BUTTON, at, gap)
	at = _add_item(ITEM_BUTTON, LEFT_REMOVE, BUTTON, at, gap)
	for index: int in places.size():
		if places.kinds[index] == XREBlueprintNumberPlaces.FRACTION and (index == 0 or places.kinds[index - 1] != XREBlueprintNumberPlaces.FRACTION):
			at = _add_item(ITEM_POINT, -1, POINT_WIDTH, at, gap)
		at = _add_item(ITEM_PLACE, index, cell, at, gap)
	if not places.integer:
		at = _add_item(ITEM_BUTTON, RIGHT_REMOVE, BUTTON, at, gap)
		at = _add_item(ITEM_BUTTON, RIGHT_ADD, BUTTON, at, gap)
	_row_width = at - gap
	var low := INF
	var high := -INF
	for item: int in _item_x.size():
		_item_x[item] -= _row_width * 0.5
		if _item_kinds[item] == ITEM_BUTTON: continue
		low = minf(low, _item_x[item] - _item_width[item] * 0.5)
		high = maxf(high, _item_x[item] + _item_width[item] * 0.5)
	_inner_x = (low + high) * 0.5
	_inner_width = high - low


func _add_item(kind: int, of: int, width: float, at: float, gap: float) -> float:
	_item_kinds.append(kind)
	_item_of.append(of)
	_item_x.append(at + width * 0.5)
	_item_width.append(width)
	return at + width + gap


## The item of place [param index], or -1.
func _item_of_place(index: int) -> int:
	for item: int in _item_kinds.size():
		if _item_kinds[item] == ITEM_PLACE and _item_of[item] == index: return item
	return -1


## The middle of item [param item] along the row, for the tests and the shots.
func get_item_x(item: int) -> float:
	return _item_x[item]


## The item of place [param index] ([method pick]'s code), or -1.
func item_of_place(index: int) -> int:
	return _item_of_place(index)


## The item of the ± [param button] ([constant LEFT_ADD]…), or -1.
func item_of_button(button: int) -> int:
	for item: int in _item_kinds.size():
		if _item_kinds[item] == ITEM_BUTTON and _item_of[item] == button: return item
	return -1


## Where on the input a click on [param element] lands, local: the middle of a place, a ±, a bar button, the dial's [param digit].
func point_of(element: int, digit: int = -1) -> Vector3:
	if element == DIAL:
		var angle := digit * DIGIT_ANGLE
		return Vector3(MARK_RADIUS * sin(angle), _dial_y + MARK_RADIUS * cos(angle), _hit_z)
	if element >= KEYS and element <= OK: return Vector3((element - CANCEL) * BAR_STEP, _bar_y, _hit_z)
	var y := _row_y if variant == XREFeatureSettings.CLOCK else _middle
	return Vector3(_item_x[element], y, _hit_z)


## The local point of the drum over place [param index]'s digit [param off] digits below its middle.
func digit_point(index: int, off: int) -> Vector3:
	var item := _item_of_place(index)
	if variant == XREFeatureSettings.DRUMS: return Vector3(_item_x[item], _middle - DRUM_RADIUS * sin(off * DIGIT_ANGLE), _hit_z)
	return Vector3(_item_x[item], _middle - off * PITCH, _hit_z)

#endregion


#region Picking and input

## What the ray from [param origin] along [param direction] is on: [constant NONE],
## [constant PLATE], a bar button, [constant DIAL] or an item's index.
func pick(origin: Vector3, direction: Vector3) -> int:
	if not is_open(): return NONE
	var inverse := global_transform.affine_inverse()
	var from := inverse * origin
	var along := inverse.basis * direction
	if absf(along.z) < 0.000001: return NONE
	var reach := (_hit_z - from.z) / along.z
	if reach < 0.0: return NONE
	var point := from + along * reach
	if not _hit.has_point(Vector2(point.x, point.y)): return NONE
	_picked_point = point
	_picked_on = from + along * ((0.001 - from.z) / along.z)
	_picked_distance = origin.distance_to(global_transform * point)
	return _element_at(_picked_point, _picked_on)


## How far along the ray the last [method pick] met the input.
func get_picked_distance() -> float:
	return _picked_distance


## The element at [param point] on the hit plane and [param on] on the plate:
## a drum is met where its front is, a button where it lies, or the view's
## slant moves them apart (the concept's [code]elementAt[/code]).
func _element_at(point: Vector3, on: Vector3) -> int:
	if variant == XREFeatureSettings.CLOCK:
		if point.y > _row_y + 0.026: return _bar_at(point)
		if point.y > _row_y - 0.018:
			for item: int in _item_kinds.size():
				if _item_kinds[item] != ITEM_POINT and absf(point.x - _item_x[item]) <= _item_width[item] * 0.5 + CELL_GAP: return item
			return PLATE
		return DIAL if Vector2(point.x, point.y - _dial_y).length() < DIAL_RADIUS + 0.012 else PLATE
	if on.y > _middle + _plate_height * 0.5 + 0.004: return _bar_at(on)
	for item: int in _item_kinds.size():
		if _item_kinds[item] == ITEM_POINT: continue
		var at := point if _item_kinds[item] == ITEM_PLACE else on
		if absf(at.x - _item_x[item]) <= _item_width[item] * 0.5 + DRUM_GAP * 0.5: return item
	return PLATE


func _bar_at(point: Vector3) -> int:
	for button: int in range(KEYS, OK + 1):
		if absf(point.x - (button - CANCEL) * BAR_STEP) < BAR_REACH: return button
	return PLATE


## Lights [param element] under the ray.
func hover(element: int) -> void:
	if element == _hover: return
	_hover = element
	_dirty = true


## The trigger pressed with the ray from [param origin] along [param direction]:
## ⌨ × ✓ give [constant KEYS], [constant CANCEL] or [constant OK] for the
## owner to act on; a ± adds or takes off a place; a drum or the dial is held
## until [method release]. Returns the element it was on.
func press(origin: Vector3, direction: Vector3) -> int:
	var element := pick(origin, direction)
	if element < 0 or element >= PLATE or (element >= KEYS and element <= OK): return element
	if element == DIAL:
		if places.kinds[_active] == XREBlueprintNumberPlaces.SIGN: return element
		_held = _active
		_held_moved = false
		_held_point = _picked_point
		_turn_to(_picked_point)
		_dirty = true
		return element
	match _item_kinds[element]:
		ITEM_BUTTON: _change_places(_item_of[element])
		ITEM_PLACE:
			var index := _item_of[element]
			if variant == XREFeatureSettings.CLOCK:
				# A cell of the clock's row: the sign turns over; another place takes the frame.
				if places.kinds[index] == XREBlueprintNumberPlaces.SIGN: places.step(index, 1)
				else: _active = index
				_dirty = true
			else:
				_held = index
				_held_moved = false
				_held_from = _picked_point.y
				_held_position = places.positions[index]
				_held_last = _picked_point.y
				_held_usec = Time.get_ticks_usec()
				_held_speed = 0.0
				places.targets[index] = NAN
				places.speeds[index] = 0.0
				_dirty = true
	return element


## A + or − at an end ([constant LEFT_ADD]…): a place more or less; the clock's frame stays on its place.
func _change_places(button: int) -> void:
	var left := button in [LEFT_ADD, LEFT_REMOVE]
	var add := button in [LEFT_ADD, RIGHT_ADD]
	var at := places.change(left, add)
	if at < 0: return
	if variant == XREFeatureSettings.CLOCK:
		# On the place taken off the frame goes to the nearest one left.
		if add:
			if at <= _active: _active += 1
		elif at < _active: _active -= 1
		elif at == _active: _active = at if left else places.size() - 1
	_value = places.value()
	_build()


## The ray moved while the trigger holds a drum or the hand: the drum follows it up and down, the hand turns to it.
func drag(origin: Vector3, direction: Vector3) -> void:
	if _held < 0: return
	var point := _on_hit_plane(origin, direction)
	if is_nan(point.x): return
	if variant == XREFeatureSettings.CLOCK:
		if point.distance_to(_held_point) > 0.004: _held_moved = true
		_turn_to(point)
		_dirty = true
		return
	var moved := point.y - _held_from
	if absf(moved) > DRAG_LEAST: _held_moved = true
	var now := Time.get_ticks_usec()
	var seconds := maxf(float(now - _held_usec), 4000.0) / 1000000.0
	_held_speed = _held_speed * 0.55 + (point.y - _held_last) / PITCH / seconds * 0.45
	_held_last = point.y
	_held_usec = now
	places.positions[_held] = _held_position + moved / PITCH
	_dirty = true


## The trigger let go: a drum dragged rolls on as flung, one clicked turns to
## the digit clicked; the hand's digit is set and the frame goes on to the next place to the right.
func release(origin: Vector3, direction: Vector3) -> void:
	if _held < 0: return
	var index := _held
	_held = -1
	_dirty = true
	if variant == XREFeatureSettings.CLOCK:
		places.targets[index] = roundf(places.positions[index])
		for next: int in range(index + 1, places.size()):
			if places.kinds[next] != XREBlueprintNumberPlaces.SIGN:
				_active = next
				break
		return
	var point := _on_hit_plane(origin, direction)
	if not _held_moved and not is_nan(point.x):
		var below := _middle - point.y
		var off := roundi(below / PITCH) if variant == XREFeatureSettings.FLAT_DRUMS else roundi(asin(clampf(below / DRUM_RADIUS, -1.0, 1.0)) / DIGIT_ANGLE)
		places.targets[index] = roundf(places.positions[index]) + off
		return
	if Time.get_ticks_usec() - _held_usec > FLING_REST_USEC: _held_speed = 0.0
	places.speeds[index] = clampf(_held_speed, -FLING_MOST, FLING_MOST)


## The stick ↑↓ on [param element]: a step of its drum, or of the clock's place in the frame.
func step(element: int, steps: int) -> void:
	if steps == 0: return
	if variant == XREFeatureSettings.CLOCK:
		if element == DIAL or (element >= 0 and element < _item_kinds.size() and _item_kinds[element] == ITEM_PLACE): places.step(_active, steps)
		else: return
	elif element >= 0 and element < _item_kinds.size() and _item_kinds[element] == ITEM_PLACE: places.step(_item_of[element], steps)
	else: return
	_dirty = true


## Where the ray meets the hit plane, local; NAN off it.
func _on_hit_plane(origin: Vector3, direction: Vector3) -> Vector3:
	var inverse := global_transform.affine_inverse()
	var from := inverse * origin
	var along := inverse.basis * direction
	if absf(along.z) < 0.000001: return Vector3(NAN, NAN, NAN)
	return from + along * ((_hit_z - from.z) / along.z)


## Turns the hand of the clock to [param point] by the shorter way: its place's digit follows.
func _turn_to(point: Vector3) -> void:
	var index := _held if _held >= 0 else _active
	var angle := fposmod(atan2(point.x, point.y - _dial_y), TAU)
	var turn := angle / DIGIT_ANGLE - fposmod(places.positions[index], 10.0)
	turn = fposmod(turn + 5.0, 10.0) - 5.0
	places.positions[index] += turn
	places.targets[index] = NAN
	places.speeds[index] = 0.0


## Settles the places over [param delta] seconds, carries, and redraws what
## changed; whether the number changed.
func tick(delta: float) -> bool:
	if not is_open(): return false
	var moving := places.settle(delta, _held) or _held >= 0
	var added := places.carries()
	if added > 0:
		if _held >= 0: _held += added
		if _active >= 0: _active += added
		_build()
	if moving: _dirty = true
	if _dirty:
		_dirty = false
		_write()
	var now: Variant = places.value()
	if typeof(now) == typeof(_value) and now == _value: return false
	_value = now
	return true

#endregion


#region Drawing

func _make_meshes() -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://addons/xr_editor/logic_graph/number_input.gdshader") as Shader
		_material.set_shader_parameter(&"glyphs", atlas())
		_material.set_shader_parameter(&"pitch", PITCH)
		_material.set_shader_parameter(&"drum_width", DRUM_WIDTH)
		_material.set_shader_parameter(&"digit_angle", DIGIT_ANGLE)
		_material.render_priority = Material.RENDER_PRIORITY_MAX
		_quad = QuadMesh.new()
		_drum_mesh = _make_drum()
	_base = _make_instance(_quad, 0.0)
	_drums = _make_instance(_drum_mesh, 0.5)
	_top = _make_instance(_quad, 1.0)
	_help = XREBlueprintCanvas.label("", 14)
	_help.modulate = HINT_COLOR
	_help.no_depth_test = true
	_help.sorting_offset = XREBlueprintTokenEditor.ON_TOP_OFFSET + 1.5
	add_child(_help)


## One of the input's MultiMeshes, drawn over everything, sorted [param after] the plate.
func _make_instance(mesh: Mesh, after: float) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = _material
	instance.layers = XRERig.VR_LAYER
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	instance.sorting_offset = XREBlueprintTokenEditor.ON_TOP_OFFSET + after
	add_child(instance)
	return instance


## A drum in 3D: a cylinder about X, [constant DRUM_WIDTH] wide, its side's
## UV from 0, its ends' UV -1 (the shader colors them as ends).
static func _make_drum() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 40
	var radius := DRUM_RADIUS * 0.985
	var half := DRUM_WIDTH * 0.5
	for side: int in sides:
		var a := TAU * side / sides
		var b := TAU * (side + 1) / sides
		var ya := -radius * sin(a)
		var za := radius * cos(a)
		var yb := -radius * sin(b)
		var zb := radius * cos(b)
		var na := Vector3(0.0, ya, za).normalized()
		var nb := Vector3(0.0, yb, zb).normalized()
		for corner: Vector4 in [Vector4(-half, ya, za, 0.0), Vector4(half, ya, za, 0.0), Vector4(half, yb, zb, 1.0), Vector4(-half, ya, za, 0.0), Vector4(half, yb, zb, 1.0), Vector4(-half, yb, zb, 1.0)]:
			tool.set_normal(nb if corner.w > 0.5 else na)
			tool.set_uv(Vector2(float(side) / sides, 0.5))
			tool.add_vertex(Vector3(corner.x, corner.y, corner.z))
		for end: float in [-1.0, 1.0]:
			for point: Vector3 in [Vector3(end * half, 0.0, 0.0), Vector3(end * half, ya, za), Vector3(end * half, yb, zb)]:
				tool.set_normal(Vector3(end, 0.0, 0.0))
				tool.set_uv(Vector2(-1.0, -1.0))
				tool.add_vertex(point)
	return tool.commit()


## Writes every part of the input into the MultiMeshes' buffers in the order
## drawn, or only counts them while [member _counting]; no allocation.
func _write() -> void:
	_counts[0] = 0
	_counts[1] = 0
	_counts[2] = 0
	if variant == XREFeatureSettings.CLOCK: _write_clock()
	else: _write_drums()
	_write_bar()
	if _counting: return
	if _counts[0] > 0: RenderingServer.multimesh_set_buffer(_base.multimesh.get_rid(), _base_buffer)
	if _counts[1] > 0: RenderingServer.multimesh_set_buffer(_drums.multimesh.get_rid(), _drum_buffer)
	if _counts[2] > 0: RenderingServer.multimesh_set_buffer(_top.multimesh.get_rid(), _top_buffer)


func _write_drums() -> void:
	var flat := variant == XREFeatureSettings.FLAT_DRUMS
	if not _skip(0): _put(0, PART_PANEL, Vector3(0.0, _middle, 0.0), Vector2(_plate_width, _plate_height), 0.0, PANEL_FILL, 0.016)
	if flat and not _skip(0): _put(0, PART_RECT, Vector3(_inner_x, _middle, 0.0006), Vector2(_inner_width + 0.006, PITCH * 1.04), 0.0, BAND, 0.0)
	for item: int in _item_kinds.size():
		var x := _item_x[item]
		match _item_kinds[item]:
			ITEM_POINT:
				_put_glyph(0 if flat else 2, GLYPH_POINT, Vector3(x, _middle - PITCH * 0.05, 0.002 if flat else DRUM_RADIUS * 0.55), _glyph_height(PITCH, 0.95), POINT_COLOR, true)
			ITEM_BUTTON: _write_button(item, _middle)
			ITEM_PLACE:
				var index := _item_of[item]
				var lit := _hover == item or _held == index
				var light := 0.08 if lit else 0.0
				var dim := DIM if places.leading_zero(index) and not lit else 1.0
				var modulus := 2.0 if places.kinds[index] == XREBlueprintNumberPlaces.SIGN else 10.0
				if flat: _put(0, PART_COLUMN, Vector3(x, _middle, 0.002), Vector2(DRUM_WIDTH, 5.0 * PITCH), 0.0, Color(1.0, 1.0, 1.0, light), places.positions[index], modulus, dim)
				else: _put(1, PART_DRUM, Vector3(x, _middle, 0.001), Vector2.ONE, 0.0, Color(1.0, 1.0, 1.0, light), places.positions[index], modulus, dim)
	if not flat and not _skip(2): _put(2, PART_FRAME, Vector3(_inner_x, _middle, DRUM_RADIUS + 0.003), Vector2(_inner_width + 0.008, PITCH * 1.12), 0.0, Color(1.0, 1.0, 1.0, 0.85), PITCH * 1.12 * 18.0 / 96.0)


func _write_clock() -> void:
	var top := _row_y + 0.022
	if not _skip(0): _put(0, PART_PANEL, Vector3(0.0, (top + LIFT) * 0.5, 0.0), Vector2(_plate_width, top - LIFT), 0.0, PANEL_FILL, 0.02)
	if not _skip(0): _put(0, PART_DISC, Vector3(0.0, _dial_y, 0.001), Vector2.ONE * DIAL_RADIUS * 2.0, 0.0, BUTTON_FILL)
	var place := _active if _active >= 0 and _active < places.size() else places.first_digit()
	var sign := places.kinds[place] == XREBlueprintNumberPlaces.SIGN
	var current := places.digit(place)
	var dial_lit := _hover == DIAL
	for digit: int in 10:
		if _skip(0): continue
		var angle := digit * DIGIT_ANGLE
		_put(0, PART_RECT, Vector3((DIAL_RADIUS - 0.005) * sin(angle), _dial_y + (DIAL_RADIUS - 0.005) * cos(angle), 0.0015), Vector2(0.0016, 0.005), -angle, TICK, 0.0)
	for digit: int in 10:
		var angle := digit * DIGIT_ANGLE
		var color := Color.WHITE if not sign and digit == current else MARK_LIT if dial_lit else MARK
		_put_glyph(0, digit, Vector3(MARK_RADIUS * sin(angle), _dial_y + MARK_RADIUS * cos(angle), 0.003), _glyph_height(0.016, 0.85), color)
	var turn := -places.positions[place] * DIGIT_ANGLE
	var along := Vector3(-sin(turn), cos(turn), 0.0)
	var shown := 0.0 if sign else 1.0
	var stem := MARK_RADIUS - 0.012
	_put(0, PART_RECT, Vector3(0.0, _dial_y, 0.002) + along * stem * 0.5, Vector2(0.0026, stem), turn, Color(HAND, shown), 0.0)
	_put(0, PART_RING, Vector3(0.0, _dial_y, 0.002) + along * MARK_RADIUS, Vector2.ONE * 0.0252, 0.0, Color(1.0, 1.0, 1.0, shown), 0.0098 / 0.0126)
	_put(0, PART_DISC, Vector3(0.0, _dial_y, 0.002) + along * MARK_RADIUS, Vector2.ONE * 0.0196, 0.0, Color(1.0, 1.0, 1.0, 0.16 * shown))
	_put(0, PART_DISC, Vector3(0.0, _dial_y, 0.002), Vector2.ONE * 0.008, 0.0, Color(HAND, shown))
	var frame_x := 0.0
	for item: int in _item_kinds.size():
		var x := _item_x[item]
		match _item_kinds[item]:
			ITEM_POINT: _put_glyph(0, GLYPH_POINT, Vector3(x, _row_y - 0.002, 0.002), _glyph_height(0.024, 0.9), POINT_COLOR, true)
			ITEM_BUTTON: _write_button(item, _row_y)
			ITEM_PLACE:
				var index := _item_of[item]
				var on := index == _active
				if on: frame_x = x
				_put(0, PART_RECT, Vector3(x, _row_y, 0.001), Vector2(CELL, 0.03), 0.0, CELL_LIT if _hover == item else BUTTON_FILL, 0.0)
				var digit := places.digit(index)
				var glyph := (GLYPH_MINUS if digit == 1 else GLYPH_PLUS) if places.kinds[index] == XREBlueprintNumberPlaces.SIGN else digit
				_put_glyph(0, glyph, Vector3(x, _row_y, 0.002), _glyph_height(0.026, 0.82), Color.WHITE if on else CELL_ZERO if places.leading_zero(index) else CELL_TEXT)
	_put(0, PART_FRAME, Vector3(frame_x, _row_y, 0.003), Vector2(CELL + 0.006, 0.036), 0.0, Color(1.0, 1.0, 1.0, 0.85), 0.036 * 18.0 / 96.0)


## A + or − at [param y]: lit under the ray, dim when it can't act.
func _write_button(item: int, y: float) -> void:
	var button := _item_of[item]
	var add := button == LEFT_ADD or button == RIGHT_ADD
	var can := places.can_change(button <= LEFT_REMOVE, add)
	var fill := BUTTON_OFF
	if can: fill = BUTTON_LIT if _hover == item else BUTTON_FILL
	_put(0, PART_DISC, Vector3(_item_x[item], y, 0.001), Vector2.ONE * BUTTON, 0.0, fill)
	_put_glyph(0, GLYPH_PLUS if add else GLYPH_MINUS, Vector3(_item_x[item], y, 0.0015), _glyph_height(BUTTON, 0.9), BUTTON_TEXT if can else BUTTON_TEXT_OFF)


## ✓ × ⌨ over the plate, as a control bar: under it the bar would cover the token it edits.
func _write_bar() -> void:
	if not _skip(0): _put(0, PART_PANEL, Vector3(0.0, _bar_y, 0.0), BAR_SIZE, 0.0, PANEL_FILL, BAR_SIZE.y * 0.5)
	for button: int in range(KEYS, OK + 1):
		var x := (button - CANCEL) * BAR_STEP
		_put(0, PART_DISC, Vector3(x, _bar_y, 0.0005), Vector2.ONE * 0.021, 0.0, Color(1.0, 1.0, 1.0, 0.16 if _hover == button else 0.0))
		_put_glyph(0, BAR_GLYPHS[button - KEYS], Vector3(x, _bar_y, 0.001), _glyph_height(0.02, 0.8), BAR_TEXT, true)


## The height of a glyph's cell for text [param fill] of a box [param height]
## high, as the concept sizes its text: a digit is 0.72 of the font, 0.6 of an atlas cell.
static func _glyph_height(height: float, fill: float) -> float:
	return height * fill * 0.72 / 0.6


func _put_glyph(target: int, glyph: int, at: Vector3, height: float, color: Color, still: bool = false) -> void:
	if still and _skip(target): return
	_put(target, PART_GLYPH, at, Vector2(height * float(ATLAS_CELL.x) / ATLAS_CELL.y, height), 0.0, color, float(glyph))


## A part that changes only when the input is laid out again — the plate, the
## ticks, the bar —: between, its place is kept and it is not written (the
## buffer still holds it). Whether it was skipped.
func _skip(target: int) -> bool:
	if _counting or _whole: return false
	_counts[target] += 1
	return true


## Writes one part into MultiMesh [param target] (0 the plate, 1 the drums, 2
## over them): its kind, where, its size and turn about Z, its color and figures.
## A shape's figures are its corner's radius then its size, a drum's its
## position, its round (2 for the sign) and its light.
func _put(target: int, kind: int, at: Vector3, size: Vector2, angle: float, color: Color, figure: float = 0.0, round_of: float = 0.0, light: float = 1.0) -> void:
	var index := _counts[target]
	_counts[target] = index + 1
	if _counting: return
	var scale := size if kind != PART_DRUM else Vector2.ONE
	var c := cos(angle)
	var s := sin(angle)
	_part[0] = c * scale.x
	_part[1] = -s * scale.y
	_part[3] = at.x
	_part[4] = s * scale.x
	_part[5] = c * scale.y
	_part[7] = at.y
	_part[10] = 1.0
	_part[11] = at.z
	var linear := color.srgb_to_linear()
	_part[12] = linear.r
	_part[13] = linear.g
	_part[14] = linear.b
	_part[15] = color.a
	_part[16] = float(kind)
	_part[17] = figure
	var drum := kind == PART_COLUMN or kind == PART_DRUM
	_part[18] = round_of if drum else size.x
	_part[19] = light if drum else size.y
	# Written into the member buffer itself: a packed array taken out of an Array and
	# written would be copied whole, part by part.
	var o := index * STRIDE
	match target:
		0:
			for each: int in STRIDE: _base_buffer[o + each] = _part[each]
		1:
			for each: int in STRIDE: _drum_buffer[o + each] = _part[each]
		_:
			for each: int in STRIDE: _top_buffer[o + each] = _part[each]


## The glyphs drawn: 0 to 9, +, −, ., × from the editor's font, ✓ and ⌨ drawn
## here (the font has none), white on clear in cells of [constant ATLAS_CELL],
## four a row, made once.
static func atlas() -> Texture2D:
	if _atlas != null: return _atlas
	var image := Image.create_empty(ATLAS_CELL.x * ATLAS_COLUMNS, ATLAS_CELL.y * 4, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 1.0, 1.0, 0.0))
	var base := ThemeDB.fallback_font as FontFile
	if base != null and not base.data.is_empty():
		var font := FontFile.new()
		font.data = base.data
		var size := Vector2i(ATLAS_FONT, 0)
		var text := "0123456789+−.×"
		for index: int in text.length():
			var code := text.unicode_at(index)
			var glyph := font.get_glyph_index(ATLAS_FONT, code, 0)
			if glyph == 0: continue
			font.render_range(0, size, code, code)
			var rect := Rect2i(font.get_glyph_uv_rect(0, size, glyph))
			var cache := font.get_texture_image(0, size, font.get_glyph_texture_idx(0, size, glyph))
			if cache == null or rect.size.x <= 0: continue
			cache.convert(Image.FORMAT_RGBA8)
			var offset := font.get_glyph_offset(0, size, glyph)
			var cell := _cell_origin(index)
			image.blit_rect(cache, rect, cell + Vector2i((ATLAS_CELL.x - rect.size.x) / 2, ATLAS_BASELINE + roundi(offset.y)))
	_draw_check(image, _cell_origin(GLYPH_CHECK))
	_draw_keys(image, _cell_origin(GLYPH_KEYS))
	image.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(image)
	return _atlas


static func _cell_origin(glyph: int) -> Vector2i:
	return Vector2i((glyph % ATLAS_COLUMNS) * ATLAS_CELL.x, (glyph / ATLAS_COLUMNS) * ATLAS_CELL.y)


## A check mark, its strokes as thick as a digit's.
static func _draw_check(image: Image, cell: Vector2i) -> void:
	var points: Array[Vector2] = [Vector2(38.0, 50.0), Vector2(56.0, 68.0), Vector2(90.0, 28.0)]
	for y: int in ATLAS_CELL.y:
		for x: int in ATLAS_CELL.x:
			var at := Vector2(x + 0.5, y + 0.5)
			var near := INF
			for index: int in points.size() - 1:
				near = minf(near, at.distance_to(Geometry2D.get_closest_point_to_segment(at, points[index], points[index + 1])))
			_ink(image, cell + Vector2i(x, y), 4.5 - near + 0.5)


## A keyboard: a rounded outline with two rows of keys and a space bar.
static func _draw_keys(image: Image, cell: Vector2i) -> void:
	var outline := Rect2(26.0, 24.0, 76.0, 48.0)
	for y: int in ATLAS_CELL.y:
		for x: int in ATLAS_CELL.x:
			var at := Vector2(x + 0.5, y + 0.5)
			var q := (at - outline.get_center()).abs() - outline.size * 0.5 + Vector2(6.0, 6.0)
			var edge := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - 6.0
			var cover := 2.5 - absf(edge) + 0.5
			for row: int in 2:
				for key: int in 5:
					var middle := Vector2(38.0 + key * 13.0, 36.0 + row * 11.0)
					var k := (at - middle).abs() - Vector2(3.5, 3.0)
					cover = maxf(cover, 0.5 - maxf(k.x, k.y))
			var bar := (at - Vector2(64.0, 59.0)).abs() - Vector2(18.0, 2.5)
			cover = maxf(cover, 0.5 - maxf(bar.x, bar.y))
			_ink(image, cell + Vector2i(x, y), cover)


static func _ink(image: Image, at: Vector2i, cover: float) -> void:
	var alpha := clampf(cover, 0.0, 1.0)
	if alpha > image.get_pixelv(at).a: image.set_pixelv(at, Color(1.0, 1.0, 1.0, alpha))

#endregion
