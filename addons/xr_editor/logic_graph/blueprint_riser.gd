@tool
class_name XREBlueprintRiser
extends RefCounted
## A node of Graph space Riser (docs/graph_3d_riser.md; mockup https://claude.ai/artifact/GCwqKcwdApstk2D5BfiFCk):
## a square prism with no front. Its name and icon on all four faces between two collars; inputs are pins
## on the upper collar, outputs on the lower, each with a two-sided flag of its name and, for a value set
## on the node, a block of the value on its end readable from every side. Execution ports are white
## flanges: on the top or bottom end, or on a collar like a pin when the neighbour is more beside than
## above or below. Every part is a plain or shaded mesh or a flat label, for [XRECardMerge]; the icon is one
## mesh of quads. A pin is a node of its own about the axis: laying the belt only turns it ([method pose]).
## Sizes in meters, the mockup's (proposals of the requirements, item "Числа и источники").

## The prism of a node with execution: width and depth, height with its collars.
const WIDTH := 0.09
const HEIGHT := 0.075
## A pure node's sensor and an operator's die.
const SENSOR := 0.06
const SENSOR_BAND := 0.036
const DIE := 0.05
## The collars the pins stand on: height, and how much wider than the prism each side.
const COLLAR := 0.014
const COLLAR_WIDEN := 0.005
## A pin: its stem's length and radius, the radius of the shape on its end.
const LEG := 0.016
const STEM_RADIUS := 0.0022
const SHAPE_RADIUS := 0.0085
## An execution port: its pipe and flange.
const PIPE_RADIUS := 0.006
const FLANGE_RADIUS := 0.012
const FLANGE_DEPTH := 0.005
const PIPE_STUB := 0.006
## A port's name flag and a value's block.
const FLAG_HEIGHT := 0.016
const FLAG_GAP := 0.003
const VALUE_HEIGHT := 0.018
const VALUE_GAP := 0.016
const VALUE_MIN := 0.016
const VALUE_PER_CHAR := 0.0075
const VALUE_MAX := 0.06
## Font sizes of the labels at [constant LABEL_PIXEL] m a pixel: the name (0.0125 m, down to 0.0095), a flag and a value.
const LABEL_PIXEL := 0.0007
const NAME_SIZE := 18
const NAME_LEAST := 14
const FLAG_SIZE := 15
const VALUE_SIZE := 15
## Colours of the mockup.
const COLLAR_COLOR := Color("2b313d")
const COLLAR_TOP := Color("1b2029")
const PURE_BAND := Color("1d2536")
const EDGE_SEEN := 0.28
const FLAG_COLOR := Color(0.063, 0.075, 0.106, 0.92)
const FLAG_TEXT := Color("e6eaf2")
const VALUE_COLOR := Color("0d1119")
const VALUE_TEXT := Color("eef1f6")
const PIPE_COLOR := Color("eeeeee")
## The prism's upright edges' width.
const EDGE := 0.0014
## The text and the icon are drawn after the node's merged body, which writes depth: on a face turned
## away they are hidden by the faces in front, on a face turned to the head they are over its colour.
const OVER_BODY := 0.05


## A port's pin: its node about the node's axis and what is on it.
class Pin:
	var root: Node3D
	var stem: MeshInstance3D
	var shape: MeshInstance3D
	var flag: Node3D
	var cube: Node3D
	var cube_width := 0.0
	var input := false
	## Its index among the node's inputs or outputs.
	var index := 0
	var type := 0
	var exec := false
	## Its key in [constant XREBlueprintGraph.VR_SPACES]'s pins: "in:<name>" or "out:<name>".
	var key := ""
	## On the top or bottom end, not on a collar (an execution port, To neighbour).
	var at_end := false
	var angle := 0.0
	var pinned := false
	var shape_radius := SHAPE_RADIUS
	var stem_length := LEG
	## Where along the pin, from the collar, the port's point is.
	var tip := 0.0


## What a Riser node is made of beyond the card's own parts.
class Parts:
	var pins: Array[Pin] = []
	## Half the collar's width and depth: where a pin leaves it.
	var half := Vector2.ZERO
	## Heights of the belts' middles and of the ends.
	var upper := 0.0
	var lower := 0.0
	var top := 0.0
	var bottom := 0.0
	var pure := false
	var operator := false
	## The node's full name, for the tip under the ray.
	var name := ""


static var _meshes: Dictionary = {}


## Makes [param card]'s Riser node for [param block] of [param graph], whose ports are [param inputs] and
## [param outputs]: its title as [param heading] says (Node heading), port shapes by type with
## [param shapes] (Port shapes On; else balls), values on pins with [param values] (Values not Window),
## [param class_icon] as the canvas's. Fills the card's ports, places, types, bounds and buttons' points.
static func build(card: XREBlueprintCanvas.Card, graph: XREBlueprintGraph, block: Dictionary, inputs: Array, outputs: Array,
		heading: StringName, shapes: bool, values: bool, class_icon: Callable) -> Parts:
	var parts := Parts.new()
	var group := XREBlueprintIcons.group_of(block, inputs, outputs)
	parts.pure = group == XREBlueprintIcons.Group.PURE
	parts.operator = XREBlueprintGraph.is_operator(block)
	var width := WIDTH if not parts.pure else DIE if parts.operator else SENSOR
	var band := HEIGHT - 2.0 * COLLAR if not parts.pure else DIE if parts.operator else SENSOR_BAND
	var height := band + 2.0 * COLLAR
	parts.half = Vector2.ONE * (width * 0.5 + COLLAR_WIDEN)
	parts.top = height * 0.5
	parts.bottom = -height * 0.5
	parts.upper = band * 0.5 + COLLAR * 0.5
	parts.lower = -parts.upper
	card.width = width + 2.0 * COLLAR_WIDEN
	card.height = height
	card.bounds = AABB(Vector3(-parts.half.x, parts.bottom, -parts.half.y), Vector3(parts.half.x * 2.0, height, parts.half.y * 2.0))
	var result := -1
	for spec: Array in outputs:
		if int(spec[1]) != XREBlueprintGraph.EXEC:
			result = int(spec[1])
			break
	var tint := XREBlueprintCanvas.type_color(result) if parts.pure and result >= 0 else Color.WHITE
	var band_color := PURE_BAND if parts.pure else XREBlueprintIcons.HEADS[group]
	card.mesh = XRERig.create_vr_mesh(XREBlueprintCanvas.shared_box(Vector3(width, band, width)), XREBlueprintCanvas.shared_material(band_color, true))
	card.mesh.name = "Body"
	card.node.add_child(card.mesh)
	# The prism's upright edges: a light line, a pure node's in its result's colour.
	# They are its frame, which a selection and the focus paint (D-072).
	card.frame_material = XREBlueprintCanvas.shared_material(Color(tint, 0.9) if parts.pure else Color(1, 1, 1, EDGE_SEEN), true)
	card.frame = XRERig.create_vr_mesh(_edges(width, band), card.frame_material)
	card.frame.name = "Frame"
	card.frame.set_meta(&"painted", true)
	card.node.add_child(card.frame)
	for sign: float in [1.0, -1.0]:
		var collar := XRERig.create_vr_mesh(XREBlueprintCanvas.shared_box(Vector3(parts.half.x * 2.0, COLLAR, parts.half.y * 2.0)), XREBlueprintCanvas.shared_material(COLLAR_COLOR, true))
		collar.name = "Collar"
		collar.position = Vector3(0, sign * parts.upper, 0)
		card.node.add_child(collar)
		var lid := XRERig.create_vr_mesh(XREBlueprintCanvas.shared_box(Vector3(parts.half.x * 2.0 - 0.002, 0.0006, parts.half.y * 2.0 - 0.002)), XREBlueprintCanvas.shared_material(COLLAR_TOP, true))
		lid.position = Vector3(0, sign * (parts.top + 0.0003), 0)
		card.node.add_child(lid)
	_add_faces(card, parts, block, width, band, heading, tint, class_icon)
	_add_pins(card, parts, graph, block, inputs, outputs, shapes, values)
	parts.name = XREBlueprintGraph.title(block)
	# The plus and the trash over the node (as over a card), the plus left.
	card.plus_point = Vector3(-0.022, parts.top + 0.03, 0)
	card.trash_point = Vector3(0.022, parts.top + 0.03, 0)
	card.face = 0.0
	return parts


## The height of [param block]'s node with its collars, from its ports [param inputs] and [param outputs]:
## for a layout before the node is made.
static func height_of(block: Dictionary, inputs: Array, outputs: Array) -> float:
	if XREBlueprintIcons.group_of(block, inputs, outputs) != XREBlueprintIcons.Group.PURE: return HEIGHT
	return (DIE if XREBlueprintGraph.is_operator(block) else SENSOR_BAND) + 2.0 * COLLAR


## The name and icon on each of the four faces; a pure node's icon on its top too, its name in its result's colour.
static func _add_faces(card: XREBlueprintCanvas.Card, parts: Parts, block: Dictionary, width: float, band: float, heading: StringName,
		tint: Color, class_icon: Callable) -> void:
	var text := title_of(block, heading)
	var icon: Variant = XREBlueprintIcons.icon_of(block, class_icon)
	var texture: Texture2D = icon if icon is Texture2D else XREBlueprintIcons.texture(icon as StringName, XREBlueprintCanvas.ICON_PIXELS, false) if icon is StringName else null
	var name_y := -band * 0.24
	var icon_size := band * 0.36
	var icon_y := band * 0.2
	if parts.operator:
		# A die: its sign alone, large, in its result's colour.
		text = XREBlueprintGraph.symbol(block)
		texture = null
		name_y = 0.0
	elif parts.pure:
		# A sensor: its icon on top, its name alone on the faces.
		name_y = 0.0
	var size := NAME_SIZE if not parts.operator else (30 if text.length() == 1 else 20)
	var shown := fit(text, size, NAME_LEAST, width * 0.9)
	for face: int in 4:
		var turn := Basis(Vector3.UP, face * PI * 0.5)
		var name := _label(shown[0], int(shown[1]))
		name.name = "Name"
		name.modulate = tint if parts.pure else Color.WHITE
		name.transform = Transform3D(turn, turn * Vector3(0, name_y, width * 0.5 + 0.0005))
		card.node.add_child(name)
	if texture == null: return
	var quads: Array[Transform3D] = []
	if parts.pure:
		quads.append(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, parts.top + 0.0008, 0)))
		icon_size = width * 0.6
	else:
		for face: int in 4:
			var turn := Basis(Vector3.UP, face * PI * 0.5)
			quads.append(Transform3D(turn, turn * Vector3(0, icon_y, width * 0.5 + 0.0006)))
	var visual := XRERig.create_vr_mesh(_quads(quads, icon_size), XREBlueprintCanvas.shared_material(tint if parts.pure and icon is StringName and not (icon as StringName) in XREBlueprintIcons.COLORED else Color.WHITE, true, texture))
	visual.name = "Icon"
	visual.sorting_offset = OVER_BODY
	card.node.add_child(visual)


## The name a node's faces show: the verb and the member in Member (Node heading), else the operation.
static func title_of(block: Dictionary, heading: StringName) -> String:
	if block.get("kind") == "entry": return "Entry"
	var own := str(block.get("vr_heading", ""))
	var mode := StringName(own) if own in [XREFeatureSettings.OPERATION, XREFeatureSettings.MEMBER] else heading
	if mode == XREFeatureSettings.MEMBER and XREBlueprintCanvas.can_head(block):
		var member := XREBlueprintCanvas.member_of(block)
		if not (member.contains(" ") or block.get("kind") in ["break", "make"]): member = member.capitalize()
		return "%s %s" % [XREBlueprintCanvas.verb_of(block), member]
	return XREBlueprintCanvas.operation_of(block)


## [param text] at [param size] or smaller down to [param least] so that it fits [param room], cut with an
## ellipsis past that: the text and its size.
static func fit(text: String, size: int, least: int, room: float) -> Array:
	var at := size
	while at > least and XREBlueprintCanvas.text_width(text, at) > room: at -= 1
	var shown := text
	while shown.length() > 2 and XREBlueprintCanvas.text_width(shown, at) > room: shown = shown.left(shown.length() - 2) + "…"
	return [shown, at]


## The pins of every port: inputs on the upper collar, outputs on the lower, laid at first as Belt ports
## Fixed would, until the canvas lays the belts to the wires.
static func _add_pins(card: XREBlueprintCanvas.Card, parts: Parts, graph: XREBlueprintGraph, block: Dictionary, inputs: Array, outputs: Array,
		shapes: bool, values: bool) -> void:
	card.inputs.resize(inputs.size())
	card.outputs.resize(outputs.size())
	card.input_types.resize(inputs.size())
	card.output_types.resize(outputs.size())
	card.ports.resize(inputs.size() + outputs.size())
	card.directions.resize(inputs.size() + outputs.size())
	var wired: Dictionary[int, bool] = {}
	for edge: Dictionary in graph.edges:
		if edge["to"] == block["id"]: wired[int(edge["to_port"])] = true
	var tokens := XREBlueprintTokens.port_keys(graph, block) if values else ([] as Array[String])
	var params: Dictionary = block.get("params", {})
	var pinned := XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE).get("pins", {}) as Dictionary
	for side: int in 2:
		var input := side == 0
		var specs := inputs if input else outputs
		for index: int in specs.size():
			var spec: Array = specs[index]
			var pin := Pin.new()
			pin.input = input
			pin.index = index
			pin.type = int(spec[1])
			pin.exec = pin.type == XREBlueprintGraph.EXEC
			pin.key = ("in:" if input else "out:") + str(spec[0])
			if pinned.has(pin.key):
				pin.pinned = true
				pin.angle = deg_to_rad(float(pinned[pin.key]))
			pin.root = Node3D.new()
			pin.root.name = "Pin"
			card.node.add_child(pin.root)
			var color := PIPE_COLOR if pin.exec else XREBlueprintCanvas.type_color(pin.type)
			if pin.exec:
				pin.stem_length = LEG
				pin.stem = XRERig.create_vr_mesh(_mesh(&"pipe", LEG), XREBlueprintCanvas.wire_material(PIPE_COLOR))
				pin.shape = XRERig.create_vr_mesh(_mesh(&"flange", 0.0), XREBlueprintCanvas.wire_material(PIPE_COLOR))
				pin.shape_radius = FLANGE_DEPTH * 0.5
			else:
				pin.stem = XRERig.create_vr_mesh(_mesh(&"stem", LEG), XREBlueprintCanvas.wire_material(color))
				pin.shape = XRERig.create_vr_mesh(_mesh(port_shape(pin.type) if shapes else &"sphere", 0.0), XREBlueprintCanvas.wire_material(color))
			pin.stem.name = "Stem"
			pin.shape.name = "Port"
			pin.root.add_child(pin.stem)
			pin.root.add_child(pin.shape)
			var name := str(spec[0])
			var named := not parts.operator and not name.is_empty() and not (pin.exec and name in ["In", "Then", "Out", "Exec"])
			if named: pin.flag = _add_flag(pin.root, name)
			var key: String = spec[2] if spec.size() > 2 else ""
			if input and not pin.exec and not wired.has(index) and key in tokens:
				var value := XREBlueprintTokens.shown(params.get(key), key, XREBlueprintTokens.expression_of(block, key))
				pin.cube = _add_cube(pin.root, value, color)
				pin.cube_width = clampf(VALUE_MIN + value.length() * VALUE_PER_CHAR, VALUE_MIN, VALUE_MAX)
			var at := index if input else inputs.size() + index
			card.ports[at] = pin.shape
			if input: card.input_types[index] = pin.type
			else: card.output_types[index] = pin.type
			parts.pins.append(pin)
	# A first lay, each belt as Belt ports Fixed; the canvas lays them to the wires next.
	for side: int in 2:
		var on_side: Array[Pin] = []
		for pin: Pin in parts.pins:
			if pin.input == (side == 0) and not pin.exec: on_side.append(pin)
		var angles := XRERiserBelts.lay(PackedFloat32Array(), PackedByteArray(), on_side.size(), true)
		for index: int in on_side.size():
			if not on_side[index].pinned: on_side[index].angle = angles[index]
	for pin: Pin in parts.pins:
		pin.at_end = pin.exec
		pose(card, parts, pin)


## A label of a node: one-sided, as all of them, and sorted over the node's merged body ([constant OVER_BODY]).
static func _label(text: String, size: int) -> Label3D:
	var label := XREBlueprintCanvas.label(text, size)
	label.double_sided = false
	label.sorting_offset = OVER_BODY
	return label


## A port's name on a flag across its pin, readable from both sides: over an input's pin, under an output's.
static func _add_flag(root: Node3D, text: String) -> Node3D:
	var flag := Node3D.new()
	flag.name = "Flag"
	root.add_child(flag)
	var width := XREBlueprintCanvas.text_width(text, FLAG_SIZE) + 0.008
	var back := XRERig.create_vr_mesh(XREBlueprintCanvas.shared_box(Vector3(width, FLAG_HEIGHT, 0.0008)), XREBlueprintCanvas.shared_material(FLAG_COLOR, true))
	flag.add_child(back)
	for side: float in [1.0, -1.0]:
		var label := _label(text, FLAG_SIZE)
		label.modulate = FLAG_TEXT
		label.transform = Transform3D(Basis(Vector3.UP, 0.0 if side > 0 else PI), Vector3(0, 0, side * 0.0006))
		flag.add_child(label)
	return flag


## A value's block on the end of its pin: its text on all four sides, a rim of the type's colour.
static func _add_cube(root: Node3D, text: String, color: Color) -> Node3D:
	var cube := Node3D.new()
	cube.name = "Value"
	root.add_child(cube)
	var width := clampf(VALUE_MIN + text.length() * VALUE_PER_CHAR, VALUE_MIN, VALUE_MAX)
	var rim := XRERig.create_vr_mesh(XREBlueprintCanvas.shared_box(Vector3(width, VALUE_HEIGHT, width)), XREBlueprintCanvas.shared_material(color, true))
	cube.add_child(rim)
	var inner := XRERig.create_vr_mesh(XREBlueprintCanvas.shared_box(Vector3(width + 0.0004, VALUE_HEIGHT * 0.8, width + 0.0004)), XREBlueprintCanvas.shared_material(VALUE_COLOR, true))
	cube.add_child(inner)
	var shown := fit(text, VALUE_SIZE, 11, width * 0.86)
	for face: int in 4:
		var turn := Basis(Vector3.UP, face * PI * 0.5)
		var label := _label(shown[0], int(shown[1]))
		label.modulate = VALUE_TEXT
		label.transform = Transform3D(turn, turn * Vector3(0, 0, width * 0.5 + 0.0006))
		cube.add_child(label)
	return cube


## Lays [param pin] of [param card] as its fields say: on its end, or on its belt at its angle, the pin out
## from where it leaves the collar; and gives the card its port's point and direction. True if it moved.
static func pose(card: XREBlueprintCanvas.Card, parts: Parts, pin: Pin) -> bool:
	var place: Transform3D
	var start := 0.0
	if pin.at_end:
		var up := pin.input
		place = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 if up else PI * 0.5), Vector3(0, parts.top if up else parts.bottom, 0))
	else:
		place = Transform3D(Basis(Vector3.UP, pin.angle), Vector3(0, parts.upper if pin.input else parts.lower, 0))
		start = XRERiserBelts.surface(parts.half, pin.angle)
	var length := PIPE_STUB if pin.at_end else pin.stem_length
	var along := Basis(Vector3.RIGHT, PI * 0.5)
	var stem_place := Transform3D(along.scaled(Vector3(1, length / LEG, 1)), Vector3(0, 0, start + length * 0.5))
	var shape_at := start + length + pin.shape_radius * 0.55
	var shape_place := Transform3D(along, Vector3(0, 0, shape_at))
	pin.tip = shape_at
	var moved := not place.is_equal_approx(pin.root.transform) or not stem_place.is_equal_approx(pin.stem.transform)
	pin.root.transform = place
	pin.stem.transform = stem_place
	pin.shape.transform = shape_place
	if pin.flag != null:
		pin.flag.visible = not pin.at_end
		var lift := COLLAR * 0.5 + FLAG_HEIGHT * 0.5 + FLAG_GAP
		pin.flag.position = Vector3(0, lift if pin.input else -lift, start + LEG * 0.5)
	if pin.cube != null:
		pin.cube.position = Vector3(0, 0, shape_at + pin.shape_radius + VALUE_GAP * 0.5 + pin.cube_width * 0.5)
	var point := place * Vector3(0, 0, shape_at)
	var direction := place.basis * Vector3.BACK
	var at := pin.index if pin.input else card.inputs.size() + pin.index
	if pin.input: card.inputs[pin.index] = point
	else: card.outputs[pin.index] = point
	card.directions[at] = direction
	if moved: card.reach_known = false
	return moved


## The shape of a port of [param type] (D-104 in 3D): bool an octahedron, int a cube, float a ball, text a
## capsule, vectors a tetrahedron, an object a hexagonal prism, any value a ring.
static func port_shape(type: int) -> StringName:
	match type:
		XREBlueprintGraph.BOOLEAN: return &"octahedron"
		XREBlueprintGraph.INTEGER: return &"cube"
		XREBlueprintGraph.NUMBER: return &"sphere"
		XREBlueprintGraph.TEXT: return &"capsule"
		XREBlueprintGraph.VECTOR2, XREBlueprintGraph.VECTOR3: return &"tetrahedron"
		XREBlueprintGraph.OBJECT: return &"hexagon"
		XREBlueprintGraph.VALUE: return &"ring"
	return &"sphere"


## The shared mesh of a pin's part [param kind] ([param length] for a stem): along Y, centred.
static func _mesh(kind: StringName, length: float) -> Mesh:
	var key := [kind, length]
	if _meshes.has(key): return _meshes[key]
	var mesh: Mesh
	var r := SHAPE_RADIUS
	match kind:
		&"stem", &"pipe":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = STEM_RADIUS if kind == &"stem" else PIPE_RADIUS
			cylinder.bottom_radius = cylinder.top_radius
			cylinder.height = length
			cylinder.radial_segments = 8 if kind == &"stem" else 12
			cylinder.rings = 1
			mesh = cylinder
		&"flange":
			var disc := CylinderMesh.new()
			disc.top_radius = FLANGE_RADIUS
			disc.bottom_radius = FLANGE_RADIUS
			disc.height = FLANGE_DEPTH
			disc.radial_segments = 20
			disc.rings = 1
			mesh = disc
		&"sphere":
			var ball := SphereMesh.new()
			ball.radius = r * 0.95
			ball.height = r * 1.9
			ball.radial_segments = 12
			ball.rings = 6
			mesh = ball
		&"cube":
			var box := BoxMesh.new()
			box.size = Vector3.ONE * r * 1.45
			mesh = box
		&"capsule":
			var capsule := CapsuleMesh.new()
			capsule.radius = r * 0.6
			capsule.height = r * 2.3
			capsule.radial_segments = 10
			capsule.rings = 2
			mesh = capsule
		&"hexagon":
			var prism := CylinderMesh.new()
			prism.top_radius = r
			prism.bottom_radius = r
			prism.height = r * 1.1
			prism.radial_segments = 6
			prism.rings = 1
			mesh = prism
		&"ring":
			var torus := TorusMesh.new()
			torus.inner_radius = r * 0.45
			torus.outer_radius = r
			torus.rings = 12
			torus.ring_segments = 6
			mesh = torus
		&"octahedron":
			mesh = _solid([Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, r, 0), Vector3(0, -r, 0), Vector3(0, 0, r), Vector3(0, 0, -r)],
					[0, 2, 4, 2, 1, 4, 1, 3, 4, 3, 0, 4, 2, 0, 5, 1, 2, 5, 3, 1, 5, 0, 3, 5])
		&"tetrahedron":
			var s := r * 1.25 / sqrt(3.0)
			mesh = _solid([Vector3(s, s, s), Vector3(-s, -s, s), Vector3(-s, s, -s), Vector3(s, -s, -s)], [0, 1, 2, 0, 3, 1, 0, 2, 3, 1, 3, 2])
	_meshes[key] = mesh
	return mesh


## A solid of flat faces from [param points] and their triangles, each face's own normal.
static func _solid(points: Array[Vector3], triangles: Array[int]) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for at: int in range(0, triangles.size(), 3):
		var a := points[triangles[at]]
		var b := points[triangles[at + 1]]
		var c := points[triangles[at + 2]]
		var normal := (b - a).cross(c - a).normalized()
		if normal.dot(a + b + c) < 0.0:
			normal = -normal
			var swap := b
			b = c
			c = swap
		vertices.append_array([a, c, b])
		normals.append_array([normal, normal, normal])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## One mesh of a prism's four upright edges, [param width] apart and [param band] tall.
static func _edges(width: float, band: float) -> Mesh:
	var key := [&"edges", width, band]
	if _meshes.has(key): return _meshes[key]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = Vector3(EDGE, band, EDGE)
	var out := width * 0.5 - EDGE * 0.4
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		surface.append_from(box, 0, Transform3D(Basis.IDENTITY, Vector3(corner.x * out, 0, corner.y * out)))
	var mesh := surface.commit()
	_meshes[key] = mesh
	return mesh


## One mesh of square quads [param size] across at [param places], facing +Z of each, textured whole.
static func _quads(places: Array[Transform3D], size: float) -> ArrayMesh:
	var key := [&"quads", places, size]
	if _meshes.has(key): return _meshes[key]
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var h := size * 0.5
	for place: Transform3D in places:
		var corners: Array[Vector3] = [Vector3(-h, h, 0), Vector3(h, h, 0), Vector3(h, -h, 0), Vector3(-h, -h, 0)]
		var uv: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for at: int in [0, 1, 2, 0, 2, 3]:
			vertices.append(place * corners[at])
			normals.append(place.basis * Vector3.BACK)
			uvs.append(uv[at])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[key] = mesh
	return mesh
