@tool
class_name XRERiserTip
extends Node3D
## The plate with the full name of the Riser node under a ray, with Name tip Auto and At ray (D-188; mockup
## https://claude.ai/artifact/7JEyi53arz54uLw2j2dWwc, v3, the plate of the approved v18): dark with a light
## border, drawn over everything and turned to the head; past a metre it keeps its size in view (D-043). The
## canvas places it; its meshes are made when its text changes.

## The name's size (11 mm), the plate's height and side padding, its corner and border.
const FONT_SIZE := 16
const HEIGHT := 0.024
const PAD := 0.0045
const CORNER := 0.0038
const BORDER := 0.0006
const BACK := Color(0.086, 0.102, 0.141, 0.95)
## White at 0.3 over the back.
const RIM := Color(0.36, 0.37, 0.4, 0.96)
## Sorted over the nodes' bodies, transparent at the top priority too, and over the node in Front focus, whose
## parts sort from 100 up by how far to its front they stand ([constant XREBlueprintFocus.DEPTH_SORTING], D-075).
const SORT := 500.0

## The plate's width and height at its own scale.
var size := Vector2.ZERO
var label: Label3D
var _plate: MeshInstance3D
static var _material: StandardMaterial3D


func _init() -> void:
	name = "RiserTip"
	if _material == null:
		_material = XREBlueprintCanvas.material(Color.WHITE, true)
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.no_depth_test = true
	_plate = XRERig.create_vr_mesh(ArrayMesh.new(), _material)
	_plate.sorting_offset = SORT
	add_child(_plate)
	label = XREBlueprintCanvas.label("", FONT_SIZE)
	label.outline_size = 0
	label.no_depth_test = true
	label.sorting_offset = SORT + 0.001
	add_child(label)


## Shows [param text] on the plate, sized to it.
func set_text(text: String) -> void:
	if label.text == text: return
	label.text = text
	size = Vector2(XREBlueprintCanvas.text_width(text, FONT_SIZE) + 2.0 * PAD, HEIGHT)
	_plate.mesh = _make(size)


## One mesh of the back and the border over it, [param of] wide and high about the middle.
static func _make(of: Vector2) -> ArrayMesh:
	var rect := Rect2(-of * 0.5, of)
	var outer := XRERiserConnectors.outline(rect, CORNER)
	var inner := XRERiserConnectors.outline(rect.grow(-BORDER), CORNER - BORDER)
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	for index: int in outer.size():
		var next := (index + 1) % outer.size()
		for point: Vector2 in [Vector2.ZERO, outer[next], outer[index]]:
			vertices.append(Vector3(point.x, point.y, 0.0))
			colors.append(BACK)
	# Drawn after the back, over its edge.
	for index: int in outer.size():
		var next := (index + 1) % outer.size()
		for point: Vector2 in [inner[index], outer[next], outer[index], inner[index], inner[next], outer[next]]:
			vertices.append(Vector3(point.x, point.y, 0.0))
			colors.append(RIM)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
