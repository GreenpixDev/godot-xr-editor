@tool
class_name XRERiserNames
extends RefCounted
## The names and icons on the faces of a Riser node (D-188; mockup
## https://claude.ai/artifact/7JEyi53arz54uLw2j2dWwc, v3). Each face fits what it shows to its own size as
## Name overflow says; with Name facing After 45° the faces that stand nearest the vertical, the ends among
## them, turn their names by quarters along their edges to the one nearest upright. [method lay] after the
## node's orientation or height changes: a label changes only where the result differs.

## The icon over a whole name, and the height it takes with its gap (the mockup's).
const ICON_OVER := 0.017
const ICON_ROW := 0.022
## A line's height per font size (a font pixel is 0.0007 m, a line 1.25 of the size), and what a name with
## its icon may stand past its face.
const LINE := 0.000875
const SLACK := 0.0006
## A name's line takes this much of its face.
const ROOM := 0.9
## The longest side of a face a name fits.
const LONGEST := 0.19
## A face whose normal is nearer the vertical than this (its cosine) has no name with After 45°; it keeps its
## state this far past it.
const FLAT := 0.75
const FLAT_KEEP := 0.03
## A face's name keeps its way till upright is this far from it: 45° and a margin of 5° (cos 50°).
const KEEP := 0.6427876
## How far over its face a name and an icon stand; over an end, past its slab.
const NAME_OUT := 0.0005
const ICON_OUT := 0.0006
const END_OUT := 0.0009


## A face of the node.
class Face:
	var normal := Vector3.BACK
	## The face's own directions: along the node (an end's: the node's z) and across.
	var along := Vector3.UP
	var across := Vector3.RIGHT
	var end := false
	var name: Label3D
	var icon: MeshInstance3D
	## Where its name's top points: [member along], its opposite, [member across], its opposite (0 to 3);
	## -1 with no name.
	var way := 0


## What the faces show, set before [method build]: the name, its colour, the icon (null for none) and its
## colour; the largest size of the name; whether the icon stands over it, alone (Node names Icon), or the name
## only under the ray (Name on aim); with [member fixed] the text as it is at that size (a die's sign, a
## value), only turned.
var text := ""
var tint := Color.WHITE
var texture: Texture2D
var icon_tint := Color.WHITE
var most := XREBlueprintRiser.NAME_SIZE
var icon_over := false
var icon_alone := false
var on_aim := false
var fixed := 0
## Name overflow Icon only; Name facing After 45°; no face on the top end, whose icon is there already.
var icon_only := true
var turns := true
var top_taken := false
## The prism's width and depth, its band, the width and depth of its ends and half its height.
var prism := Vector2.ZERO
var band := 0.0
var end_size := Vector2.ZERO
var top := 0.0

var faces: Array[Face] = []
var _aimed := false
## The name's width at each size from [constant XREBlueprintRiser.NAME_LEAST] to [member most].
var _widths := PackedFloat32Array()
var _up := Vector3.UP
static var _quad: ArrayMesh


## Makes the faces under [param node], laid as an upright node's.
func build(node: Node3D) -> void:
	if fixed == 0:
		for size: int in range(XREBlueprintRiser.NAME_LEAST, most + 1):
			_widths.append(XREBlueprintCanvas.text_width(text, size))
	for index: int in 4:
		var turn := Basis(Vector3.UP, index * PI * 0.5)
		_add(node, turn * Vector3.BACK, Vector3.UP, turn * Vector3.RIGHT, false)
	# The ends stand upright on a node tipped past 45° only; a die and a value have no names there.
	if turns and fixed == 0:
		if not top_taken: _add(node, Vector3.UP, Vector3.BACK, Vector3.RIGHT, true)
		_add(node, Vector3.DOWN, Vector3.BACK, Vector3.RIGHT, true)
	for face: Face in faces:
		face.way = -1 if face.end else 0
		_apply(face)


## Lays the faces for a node whose axes see the vertical along [param up]; true if any changed.
func lay(up: Vector3) -> bool:
	if not turns: return false
	_up = up
	var changed := false
	for face: Face in faces:
		var way := _way(face, up)
		if way == face.way: continue
		face.way = way
		_apply(face)
		changed = true
	return changed


## Which way each face is turned, and the faces turned so again, before a [method lay] of a node made anew.
func get_ways() -> PackedInt32Array:
	var ways := PackedInt32Array()
	for face: Face in faces: ways.append(face.way)
	return ways


func set_ways(ways: PackedInt32Array) -> void:
	if not turns or ways.size() != faces.size(): return
	for index: int in faces.size():
		faces[index].way = ways[index]
		_apply(faces[index])


## The node [param new_band] tall between its collars, its top at [param new_top], [member prism] and [member
## end_size] set for it: its faces fit again; true if any changed.
func resize(new_band: float, new_top: float) -> bool:
	band = new_band
	top = new_top
	var changed := false
	for face: Face in faces:
		if _apply(face): changed = true
	return changed


## Name on aim: the name in place of the icon while the ray is on the node ([param aimed]); true if that
## changed anything.
func aim(aimed: bool) -> bool:
	if not on_aim or aimed == _aimed: return false
	_aimed = aimed
	var changed := false
	for face: Face in faces:
		if _apply(face): changed = true
	return changed


func _add(node: Node3D, normal: Vector3, along: Vector3, across: Vector3, end: bool) -> void:
	var face := Face.new()
	face.normal = normal
	face.along = along
	face.across = across
	face.end = end
	# An end of Name overflow Icon only shows its icon alone.
	if not (end and icon_only and texture != null) and not icon_alone:
		face.name = XREBlueprintCanvas.label(text, most if fixed == 0 else fixed)
		face.name.double_sided = false
		face.name.sorting_offset = XREBlueprintRiser.OVER_BODY
		face.name.modulate = tint
		face.name.name = "Name"
		node.add_child(face.name)
	if texture != null:
		if _quad == null: _quad = XREBlueprintRiser.quads([Transform3D.IDENTITY], 1.0)
		face.icon = XRERig.create_vr_mesh(_quad, XREBlueprintCanvas.shared_material(icon_tint, true, texture))
		face.icon.name = "Icon"
		face.icon.sorting_offset = XREBlueprintRiser.OVER_BODY
		node.add_child(face.icon)
	faces.append(face)


## Where [param face]'s name's top points when the node's axes see the vertical along [param up].
func _way(face: Face, up: Vector3) -> int:
	var flat := absf(face.normal.dot(up))
	if flat > FLAT + (FLAT_KEEP if face.way >= 0 else -FLAT_KEEP): return -1
	var seen := up - face.normal * face.normal.dot(up)
	if seen.length_squared() < 0.0001: return -1
	seen = seen.normalized()
	if face.way >= 0 and seen.dot(_top_of(face, face.way)) >= KEEP: return face.way
	var best := 0
	var most_near := -INF
	for way: int in 4:
		var near := seen.dot(_top_of(face, way))
		if near > most_near + 0.000001:
			most_near = near
			best = way
	return best


static func _top_of(face: Face, way: int) -> Vector3:
	if way == 0: return face.along
	if way == 1: return -face.along
	return face.across if way == 2 else -face.across


## The largest size at which the whole name stands in one line on a face [param w] × [param h], under its
## icon with [param with_icon]; 0 if even the least does not.
func _fitting(w: float, h: float, with_icon: bool) -> int:
	for size: int in range(most, XREBlueprintRiser.NAME_LEAST - 1, -1):
		if _widths[size - XREBlueprintRiser.NAME_LEAST] <= w * ROOM and (ICON_ROW if with_icon else 0.0) + size * LINE <= h + SLACK: return size
	return 0


## Shows on [param face] what its size and way take; true if that changed anything.
func _apply(face: Face) -> bool:
	if face.way < 0: return _show(face.name, false) or _show(face.icon, false)
	var up := _top_of(face, face.way)
	var basis := Basis(up.cross(face.normal), up, face.normal)
	# An end runs along z; a side face's across is the prism's width or its depth.
	var long := end_size.y if face.end else band
	var short := end_size.x if face.end else absf(face.across.x) * prism.x + absf(face.across.z) * prism.y
	var h := minf(long if face.way < 2 else short, LONGEST)
	var w := minf(short if face.way < 2 else long, LONGEST)
	# What the face shows: the icon (size, middle over the face's) and the name (text, size, middle).
	var icon_size := 0.0
	var icon_y := 0.0
	var size := 0
	var shown := text
	var name_y := 0.0
	var hidden := on_aim and not _aimed
	if fixed > 0:
		size = fixed
	elif icon_alone or face.name == null:
		icon_size = minf(w * 0.6, h * 0.72)
	elif icon_only and texture != null:
		var over := icon_over
		size = 0 if hidden else _fitting(w, h, over)
		if size == 0: icon_size = minf(w * 0.6, h * (0.72 if hidden else 0.6))
		elif over:
			var from_top := (h - ICON_ROW - size * LINE) * 0.5
			icon_size = ICON_OVER
			icon_y = h * 0.5 - from_top - 0.0105
			name_y = h * 0.5 - from_top - ICON_ROW - size * LINE * 0.5
	elif hidden:
		icon_size = minf(w * 0.6, h * 0.72)
	elif w < h * 0.9 and text.contains(" "):
		# A tall face, cut names: a word a line (the mockup's).
		var words := text.split(" ", false)
		var from := 0.34 if icon_over else 0.08
		var step := minf((0.94 - from) / words.size(), 0.17)
		from += (0.94 - from - step * words.size()) * 0.5
		var lines := PackedStringArray()
		size = most
		for word: String in words:
			var fitted := XREBlueprintRiser.fit(word, size, XREBlueprintRiser.NAME_LEAST, w * 0.92)
			size = mini(size, int(fitted[1]))
			lines.append(str(fitted[0]))
		shown = "\n".join(lines)
		name_y = h * (0.5 - from - step * words.size() * 0.5)
		if icon_over:
			icon_size = minf(w * 0.5, h * 0.22)
			icon_y = h * 0.31
	else:
		var fitted := XREBlueprintRiser.fit(text, most, XREBlueprintRiser.NAME_LEAST, w * ROOM)
		shown = str(fitted[0])
		size = int(fitted[1])
		if icon_over:
			icon_size = h * 0.36
			icon_y = h * 0.2
			name_y = -h * 0.24
	var out := face.normal * (top + END_OUT if face.end else (absf(face.normal.x) * prism.x + absf(face.normal.z) * prism.y) * 0.5)
	var changed := false
	if face.name != null:
		changed = _show(face.name, size > 0)
		if size > 0:
			var place := Transform3D(basis, out + face.normal * (0.0 if face.end else NAME_OUT) + up * name_y)
			if face.name.text != shown or face.name.font_size != size or not face.name.transform.is_equal_approx(place):
				face.name.text = shown
				face.name.font_size = size
				face.name.transform = place
				changed = true
	if face.icon != null:
		if _show(face.icon, icon_size > 0.0): changed = true
		if icon_size > 0.0:
			var place := Transform3D(basis * Basis.from_scale(Vector3(icon_size, icon_size, 1.0)), out + face.normal * (0.0 if face.end else ICON_OUT) + up * icon_y)
			if not face.icon.transform.is_equal_approx(place):
				face.icon.transform = place
				changed = true
	return changed


static func _show(node: Node3D, shown: bool) -> bool:
	if node == null or node.visible == shown: return false
	node.visible = shown
	return true
