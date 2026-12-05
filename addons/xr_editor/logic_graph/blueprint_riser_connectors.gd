@tool
class_name XRERiserConnectors
extends RefCounted
## Riser ports Connectors (D-186; mockup https://claude.ai/artifact/BwkHUjYgywkoSR9WDhx8wJ): a node's
## inputs are sockets on its top end and its outputs plugs under its bottom one, anywhere on the end
## ([XRERiserEnds]). With Port value Parts and tags a value is a card's token plugged upright into its
## socket, in the node's axes; a port's name is a tag on a stem over or under it, the further back its
## connector the further from the node. With Tags only the value is in the tag. A connector's pin
## ([XREBlueprintRiser.Pin]) is a node at its place on the end; [method lay] places a whole end, since
## the parts' necks and the tags' heights follow from all its connectors. Sizes in meters, the mockup's.

## An input's socket: a dark boss, a ring in its type's colour and, while no part fills it, its shape.
const BOSS_TOP := 0.0078
const BOSS_BOTTOM := 0.0086
const BOSS_HEIGHT := 0.005
const BOSS_COLOR := Color("0d1119")
const RING_RADIUS := 0.0082
const RING_TUBE := 0.0019
const RING_AT := 0.0054
const SOCKET_SHAPE := 0.0048
const SOCKET_SHAPE_AT := 0.0086
## An output's plug: a metal disc, a rod in its type's colour and its shape on the end.
const DISC_RADIUS := 0.0082
const DISC_HEIGHT := 0.003
const ROD_RADIUS := 0.0044
const ROD_FROM := 0.002
const ROD_TO := 0.012
const PLUG_SHAPE := 0.0062
const PLUG_SHAPE_AT := 0.0155
## An execution's flange, as thick as the fittings' ([constant XREBlueprintRiser.FLANGE_RADIUS]).
const FLANGE_HEIGHT := 0.006
## Where a wire ends over a socket, under a plug and at a flange.
const IN_POINT := 0.012
const OUT_POINT := 0.02
const EXEC_POINT := 0.007
## The white ring of a pinned connector: its radius (a flange's), its tube's, its height off the end.
const LOCK_RADIUS := 0.012
const LOCK_FLANGE := 0.0145
const LOCK_TUBE := 0.0012
const LOCK_AT := 0.0008
## A value's part: its tip in the socket, the stop on it, the neck and the token turned upright above.
const SEAT := 0.01
const NECK := 0.022
const TIP_RADIUS := 0.0062
const STOP_RADIUS := 0.0095
const STOP_HEIGHT := 0.0028
const STOP_AT := 0.0086
const NECK_RADIUS := 0.0045
const PART_HEIGHT := 0.022
const PART_DEPTH := 0.012
## Parts behind Long necks: a part whose connector is this much further back than another's, and nearer
## than a part is wide across, starts this far above it.
const BEHIND := 0.006
const OVER_PART := 0.006
## A name's tag: its height, the step between two on an end, where the first starts over a bare top end,
## over the parts and under a bottom end; its stem.
const TAG_HEIGHT := 0.0155
const TAG_STEP := 0.018
const TAG_TOP := 0.02
const TAG_OVER_PARTS := 0.006
const TAG_BOTTOM := 0.034
const STEM_RADIUS := 0.0009
const STEM_FROM := 0.009
const STEM_COLOR := Color("6b7488")
## The tag's plate: corners, the border in the type's colour, the fill, the value's pill and its inset.
const TAG_CORNER := 0.003
const TAG_BORDER := 0.0009
## The outline round a tag whose port a ray is on.
const LIT_BORDER := 0.0018
## A node on its side: from the lean (the sine of its axis off the vertical) its tags start to stand in
## the world's vertical, and the lean they fully do; the gap past the end they keep then.
const LEAN_FROM := 0.35
const LEAN_TO := 0.8
const FLAT_GAP := 0.008
const TAG_FILL := Color(0.063, 0.075, 0.106, 0.96)
const VALUE_PILL := Color("2c3342")
const PILL_INSET := 0.0016
const TAG_TEXT := Color("eef1f6")
const NAME_PAD := 0.007
const VALUE_PAD := 0.009
const NAME_SHIFT := 0.0006
## A layer of the plate over the one below.
const LAYER := 0.0001
## The Branch's tags beside its tee, the manifold's under its outlets, every other one lower; Loop Body's
## and Break's by a For Each's fittings.
const BRANCH_TAG := Vector2(0.05, 0.044)
const COMB_TAG := 0.064
const COMB_TAG_STEP := 0.018
const BODY_TAG := Vector2(0.065, 0.016)
const BREAK_TAG := Vector2(0.035, 0.018)

static var _meshes: Dictionary = {}


## A connector's meshes for [param pin] on its root, its port in [param color]: a flange for an execution,
## else a socket of an input, [param filled] by a part or not, or a plug of an output. Gives the pin its
## stem, its shape (the card's port, which a hover scales) and its lock ring.
static func add_connector(pin: XREBlueprintRiser.Pin, color: Color, shapes: bool, filled: bool) -> void:
	var out := 1.0 if pin.input else -1.0
	var port: MeshInstance3D
	if pin.exec:
		port = _solid(pin.root, XREBlueprintRiser.cylinder(XREBlueprintRiser.FLANGE_RADIUS, XREBlueprintRiser.FLANGE_RADIUS, FLANGE_HEIGHT), XREBlueprintRiser.PIPE_COLOR, Vector3(0, out * FLANGE_HEIGHT * 0.5, 0))
		pin.stem = port
	elif pin.input:
		pin.stem = _solid(pin.root, XREBlueprintRiser.cylinder(BOSS_TOP, BOSS_BOTTOM, BOSS_HEIGHT), BOSS_COLOR, Vector3(0, BOSS_HEIGHT * 0.5, 0))
		port = _solid(pin.root, XREBlueprintRiser.torus(RING_RADIUS, RING_TUBE), color, Vector3(0, RING_AT, 0))
		if not filled: _solid(pin.root, XREBlueprintRiser.port_mesh(pin.type, shapes, SOCKET_SHAPE), color, Vector3(0, SOCKET_SHAPE_AT, 0)).name = "Shape"
	else:
		pin.stem = _solid(pin.root, XREBlueprintRiser.cylinder(DISC_RADIUS, DISC_RADIUS, DISC_HEIGHT), XREBlueprintRiser.METAL, Vector3(0, -DISC_HEIGHT * 0.5, 0))
		_solid(pin.root, XREBlueprintRiser.cylinder(ROD_RADIUS, ROD_RADIUS, ROD_TO - ROD_FROM), color, Vector3(0, -(ROD_FROM + ROD_TO) * 0.5, 0))
		port = _solid(pin.root, XREBlueprintRiser.port_mesh(pin.type, shapes, PLUG_SHAPE), color, Vector3(0, -PLUG_SHAPE_AT, 0))
	pin.stem.name = "Stem"
	port.name = "Port"
	pin.shape = port
	pin.ring = _solid(pin.root, XREBlueprintRiser.torus(LOCK_FLANGE if pin.exec else LOCK_RADIUS, LOCK_TUBE), Color.WHITE, Vector3(0, out * LOCK_AT, 0))
	pin.ring.name = "Pinned"


## The part of a value on [param pin]'s socket: a card's token of [param value] of [param key], shown as
## [param shown] in the colour of [param type] or the value's, turned upright, its text on both faces
## reading upwards. The caller fills the socket this gives the pin.
static func add_part(pin: XREBlueprintRiser.Pin, value: Variant, key: String, shown: String, type: int = -1) -> void:
	var color := XREBlueprintCanvas.type_color(type if type >= 0 else XREBlueprintTokens.color_type(value, key))
	var part := Node3D.new()
	part.name = "Value"
	pin.root.add_child(part)
	_solid(part, XREBlueprintRiser.cylinder(TIP_RADIUS, TIP_RADIUS, SEAT), color, Vector3(0, SEAT * 0.5, 0))
	_solid(part, XREBlueprintRiser.cylinder(STOP_RADIUS, STOP_RADIUS, STOP_HEIGHT), color, Vector3(0, STOP_AT, 0))
	var neck := _solid(part, XREBlueprintRiser.cylinder(NECK_RADIUS, NECK_RADIUS, NECK), color, Vector3.ZERO)
	neck.name = "Neck"
	var width := XREBlueprintTokens.width(shown)
	var token := XREBlueprintCanvas.make_token(value, key, width, false, false, false, type, shown, true, Vector2(PART_HEIGHT, PART_DEPTH))
	part.add_child(token)
	_mirror(token, Basis(Vector3.RIGHT, PI))
	pin.cube = part
	pin.cube_width = width
	pin.socket = XREBlueprintCanvas.Socket.new()
	pin.socket.visual = token
	pin.socket.base_scale = token.scale
	pin.socket.text = token.get_meta(&"text") as Label3D


## Makes the plate of [param pin]'s tag, which shows its value (Port value Tags only), its token socket,
## which the caller fills.
static func use_tag(pin: XREBlueprintRiser.Pin) -> void:
	var board := pin.flag.get_node(^"Board") as Node3D
	pin.socket = XREBlueprintCanvas.Socket.new()
	pin.socket.visual = board
	pin.socket.base_scale = board.scale
	pin.socket.text = board.get_node(^"Value") as Label3D


## All of [param token] but its body (its first part) again on its back, turned by [param turn]; its labels
## one-sided.
static func _mirror(token: Node3D, turn: Basis) -> void:
	var back := Transform3D(turn, Vector3.ZERO)
	var front := token.get_meta(&"text") as Label3D
	for part: Node in token.get_children().slice(1):
		var copy := part.duplicate() as Node3D
		copy.transform = back * (part as Node3D).transform
		token.add_child(copy)
		if part == front: front.set_meta(&"back", copy)
	for part: Node in token.get_children():
		if part is Label3D: (part as Label3D).double_sided = false


## A tag of [param name] and [param value] (either may be empty) with a border in [param color], under
## [param root]: a holder with its stem, if [param stemmed], and the plate that turns to the eye. Returns
## the holder.
static func add_tag(root: Node3D, name: String, value: String, color: Color, stemmed: bool) -> Node3D:
	var tag := Node3D.new()
	tag.name = "Flag"
	root.add_child(tag)
	if stemmed: _solid(tag, XREBlueprintRiser.cylinder(STEM_RADIUS, STEM_RADIUS, 1.0), STEM_COLOR, Vector3.ZERO).name = "Stem"
	var board := Node3D.new()
	board.name = "Board"
	board.set_meta(XRERiserTags.BOARD, true)
	tag.add_child(board)
	var named := XREBlueprintCanvas.text_width(name, XREBlueprintRiser.FLAG_SIZE) + NAME_PAD if not name.is_empty() else 0.0
	var valued := XREBlueprintCanvas.text_width(value, XREBlueprintRiser.FLAG_SIZE) + VALUE_PAD if not value.is_empty() else 0.0
	var width := named + valued
	var left := -width * 0.5
	var outer := Rect2(left, -TAG_HEIGHT * 0.5, width, TAG_HEIGHT)
	_plate(board, _rounded(outer.grow(-TAG_BORDER), TAG_CORNER - TAG_BORDER, 0.0), TAG_FILL)
	_plate(board, _frame(outer, TAG_CORNER, TAG_BORDER), color)
	if not name.is_empty() and not value.is_empty():
		var pill := Rect2(left + named, -TAG_HEIGHT * 0.5 + PILL_INSET, valued - PILL_INSET, TAG_HEIGHT - 2.0 * PILL_INSET)
		_plate(board, _rounded(pill, pill.size.y * 0.5, LAYER), VALUE_PILL)
	if not name.is_empty(): _tag_text(board, name, left + named * 0.5 + NAME_SHIFT, TAG_TEXT).name = "Name"
	if not value.is_empty():
		var room := valued - (PILL_INSET if not name.is_empty() else 0.0)
		_tag_text(board, value, left + named + room * 0.5, XREBlueprintCanvas.MEMBER_COLOR).name = "Value"
	board.set_meta(&"size", Vector2(width, TAG_HEIGHT))
	return tag


## A white outline round [param pin]'s tag while a ray is on its port, so that it shows which connector the
## ray has (the author, 2026-12-05). Returns whether anything changed.
static func light_tag(pin: XREBlueprintRiser.Pin, lit: bool) -> bool:
	var board := pin.flag.get_node_or_null(^"Board") as Node3D if pin.flag != null else null
	if board == null: return false
	var outline := board.get_node_or_null(^"Lit") as Node3D
	if outline != null:
		if outline.visible == lit: return false
		outline.visible = lit
		return true
	if not lit: return false
	var size: Vector2 = board.get_meta(&"size")
	outline = XRERig.create_vr_mesh(_frame(Rect2(-size * 0.5, size).grow(LIT_BORDER), TAG_CORNER + LIT_BORDER, LIT_BORDER), XRERiserTags.material(Color.WHITE))
	outline.name = "Lit"
	board.add_child(outline)
	return true


static func _tag_text(board: Node3D, text: String, x: float, color: Color) -> Label3D:
	var label := XREBlueprintCanvas.label(text, XREBlueprintRiser.FLAG_SIZE)
	label.double_sided = false
	label.outline_size = 0
	label.sorting_offset = XREBlueprintRiser.OVER_BODY
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector3(x, 0, 2.0 * LAYER)
	label.modulate = color
	board.add_child(label)
	return label


static func _plate(board: Node3D, mesh: Mesh, color: Color) -> void:
	var plate := XRERig.create_vr_mesh(mesh, XRERiserTags.material(color))
	board.add_child(plate)


static func _solid(parent: Node3D, mesh: Mesh, color: Color, point: Vector3) -> MeshInstance3D:
	var part := XRERig.create_vr_mesh(mesh, XREBlueprintCanvas.wire_material(color))
	part.position = point
	parent.add_child(part)
	return part


## Places the connectors of one end of [param card], [param input] its top one: each at its [member
## XREBlueprintRiser.Pin.spot], its part's neck and its tag's height as the whole end has them; gives the
## card its ports' points and directions, and keeps the plus and the trash above all the end reaches.
## True if anything moved.
static func lay(card: XREBlueprintCanvas.Card, parts: XREBlueprintRiser.Parts, input: bool) -> bool:
	var out := 1.0 if input else -1.0
	var side: Array[XREBlueprintRiser.Pin] = []
	for pin: XREBlueprintRiser.Pin in parts.pins:
		if pin.input == input and pin.mode == XREBlueprintRiser.Mode.CONNECTOR: side.append(pin)
	# The front ones (the greater z) first.
	var ordered := side.duplicate()
	ordered.sort_custom(func(a: XREBlueprintRiser.Pin, b: XREBlueprintRiser.Pin) -> bool: return a.spot.y > b.spot.y)
	var necks: Dictionary[XREBlueprintRiser.Pin, float] = {}
	var tops: Dictionary[XREBlueprintRiser.Pin, float] = {}
	var tall := 0.0
	for pin: XREBlueprintRiser.Pin in ordered:
		if pin.cube == null: continue
		var neck := NECK
		if parts.long_necks:
			for other: XREBlueprintRiser.Pin in tops:
				if other.spot.y > pin.spot.y + BEHIND and absf(other.spot.x - pin.spot.x) < PART_HEIGHT: neck = maxf(neck, tops[other] + OVER_PART - SEAT)
		necks[pin] = neck
		tops[pin] = SEAT + neck + pin.cube_width
		tall = maxf(tall, tops[pin])
	var tagged := side.filter(func(pin: XREBlueprintRiser.Pin) -> bool: return pin.flag != null)
	tagged.sort_custom(func(a: XREBlueprintRiser.Pin, b: XREBlueprintRiser.Pin) -> bool:
		return out * a.spot.y > out * b.spot.y if not is_equal_approx(a.spot.y, b.spot.y) else a.spot.x < b.spot.x)
	var heights: Dictionary[XREBlueprintRiser.Pin, float] = {}
	var reached := TAG_BOTTOM
	if input: reached = tall + TAG_OVER_PARTS if tall > 0.0 else TAG_TOP
	for pin: XREBlueprintRiser.Pin in tagged:
		heights[pin] = reached + TAG_HEIGHT * 0.5
		reached += TAG_STEP
	# A node on its side: the tags, wide along its axis then, stand one over another in the world's
	# vertical, each past the end by half its width.
	var up := world_up(card)
	var level := Vector2(up.x, up.z).length()
	var flat := smoothstep(LEAN_FROM, LEAN_TO, level)
	var aside := Vector3(up.x, 0.0, up.z) / level if flat > 0.0 else Vector3.ZERO
	var stacked := tagged.duplicate()
	if flat > 0.0: stacked.sort_custom(func(a: XREBlueprintRiser.Pin, b: XREBlueprintRiser.Pin) -> bool: return a.spot.dot(Vector2(aside.x, aside.z)) < b.spot.dot(Vector2(aside.x, aside.z)))
	var moved := false
	for pin: XREBlueprintRiser.Pin in side:
		var place := Transform3D(Basis.IDENTITY, Vector3(pin.spot.x, parts.top if input else parts.bottom, pin.spot.y))
		moved = moved or not place.is_equal_approx(pin.root.transform)
		pin.root.transform = place
		if pin.cube != null:
			moved = _lay_part(pin, necks[pin]) or moved
		if pin.flag != null:
			var from: float = tops[pin] if pin.cube != null else STEM_FROM
			var at := Vector3(0.0, out * heights[pin], 0.0)
			if flat > 0.0:
				var width := (pin.flag.get_node(^"Board").get_meta(&"size") as Vector2).x
				var level_at := (stacked.find(pin) - (stacked.size() - 1) * 0.5) * TAG_STEP
				at.y = out * lerpf(heights[pin], from + FLAT_GAP + width * 0.5, flat)
				at += aside * (level_at - pin.spot.dot(Vector2(aside.x, aside.z))) * flat
			moved = _lay_tag(pin.flag, out * from, at) or moved
		_lay_socket(pin, place.origin, up)
		pin.ring.visible = pin.pinned
		var point := IN_POINT if input else OUT_POINT
		if pin.exec: point = EXEC_POINT
		var at := place.origin + Vector3(0, out * point, 0)
		# The Variable's pin is no port: its socket takes its place.
		if pin.index < 0:
			XREBlueprintRiser.seat_variable(pin, at, Vector3(0, out, 0))
			continue
		if input: card.inputs[pin.index] = at
		else: card.outputs[pin.index] = at
		card.directions[pin.index if input else card.inputs.size() + pin.index] = Vector3(0, out, 0)
	var beyond := reached if not tagged.is_empty() else tall
	if input: parts.ends_reach.x = beyond
	else: parts.ends_reach.y = beyond
	XREBlueprintRiser.lay_buttons(card, parts)
	if moved: card.reach_known = false
	return moved


## The part's neck [param neck] long and its token on it.
static func _lay_part(pin: XREBlueprintRiser.Pin, neck: float) -> bool:
	var stretch := pin.cube.get_node(^"Neck") as Node3D
	var length := neck + 0.001
	stretch.transform = Transform3D(Basis.from_scale(Vector3(1, length / NECK, 1)), Vector3(0, SEAT - 0.001 + length * 0.5, 0))
	var token := pin.socket.visual
	var place := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, SEAT + neck + pin.cube_width * 0.5, 0))
	if place.is_equal_approx(token.transform): return false
	token.transform = place
	return true


## The world's up in the axes of [param card]'s node, upright while the node is built.
static func world_up(card: XREBlueprintCanvas.Card) -> Vector3:
	if card.trash == null: return Vector3.UP
	return (card.node.basis.orthonormalized().inverse() * Vector3.UP).normalized()


## The tag's stem from [param from] along y of its connector to its plate at [param at].
static func _lay_tag(tag: Node3D, from: float, at: Vector3) -> bool:
	var stem := tag.get_node(^"Stem") as Node3D
	var start := Vector3(0.0, from, 0.0)
	var along := at - start
	var length := maxf(along.length(), 0.0001)
	var turn := Basis.IDENTITY
	if not Vector2(along.x, along.z).is_zero_approx(): turn = Basis(Quaternion(Vector3.UP, along / length))
	stem.transform = Transform3D(turn * Basis.from_scale(Vector3(1.0, length, 1.0)), start + along * 0.5)
	var board := tag.get_node(^"Board") as Node3D
	if board.position.is_equal_approx(at): return false
	board.position = at
	return true


## The bounds of the pin's socket in the node's space, its connector at [param at]; where an adapter's wire
## to its object leaves.
static func _lay_socket(pin: XREBlueprintRiser.Pin, at: Vector3, up: Vector3) -> void:
	if pin.socket == null or pin.index < 0: return
	var out := 1.0 if pin.input else -1.0
	var leaves := at + Vector3(0, out * IN_POINT, 0)
	if pin.cube != null:
		var token := pin.socket.visual
		var top := token.position.y + pin.cube_width * 0.5
		pin.socket.center = at + token.position
		pin.socket.size = Vector3(PART_HEIGHT + 0.004, pin.cube_width + 0.004, PART_DEPTH + 0.004)
		leaves = at + Vector3(0, top - 0.004, 0)
	else:
		var board := pin.socket.visual
		var size := board.get_meta(&"size") as Vector2
		pin.socket.center = at + (board.get_parent() as Node3D).position + board.position
		# The tag turns about the world's vertical: its width across both level ways.
		var extents := Vector3.ZERO
		for axis: int in 3: extents[axis] = absf(up[axis]) * (size.y + 0.0035) + sqrt(maxf(1.0 - up[axis] * up[axis], 0.0)) * size.x
		pin.socket.size = extents
	if pin.socket.kind == XREBlueprintCanvas.MEMBER: pin.socket.visual.set_meta(&"adapter_end", leaves)


## Where the tag of a fitted outlet or Break's inlet stands, in the node's space.
static func fitted_tag(parts: XREBlueprintRiser.Parts, pin: XREBlueprintRiser.Pin, kind: String, order: int, count: int) -> Vector3:
	if kind == "branch": return Vector3(BRANCH_TAG.x * (-1.0 if order == 0 else 1.0), parts.bottom - BRANCH_TAG.y, 0)
	if kind in ["sequence", "switch"]:
		return Vector3((order - (count - 1) * 0.5) * XREBlueprintRiser.COMB_STEP, parts.bottom - COMB_TAG - (order % 2) * COMB_TAG_STEP, 0)
	if pin.input: return Vector3(-parts.half.x - BREAK_TAG.x, BREAK_TAG.y, 0)
	return Vector3(parts.half.x + BODY_TAG.x, parts.upper * 0.2 + BODY_TAG.y, 0)


## A rounded rectangle [param rect] of corner radius [param corner] on a tag's board, flat at [param depth], facing +Z.
static func _rounded(rect: Rect2, corner: float, depth: float) -> ArrayMesh:
	var key := [&"rounded", rect, corner, depth]
	if _meshes.has(key): return _meshes[key]
	var edge := outline(rect, corner)
	var vertices := PackedVector3Array()
	var middle := rect.get_center()
	for index: int in edge.size():
		var a := edge[index]
		var b := edge[(index + 1) % edge.size()]
		vertices.append_array([Vector3(middle.x, middle.y, depth), Vector3(b.x, b.y, depth), Vector3(a.x, a.y, depth)])
	var mesh := XRERiserTags.plate(vertices)
	_meshes[key] = mesh
	return mesh


## The border [param width] wide inside the rounded rectangle [param rect].
static func _frame(rect: Rect2, corner: float, width: float) -> ArrayMesh:
	var key := [&"frame", rect, corner, width]
	if _meshes.has(key): return _meshes[key]
	var outer := outline(rect, corner)
	var inner := outline(rect.grow(-width), corner - width)
	var vertices := PackedVector3Array()
	for index: int in outer.size():
		var next := (index + 1) % outer.size()
		for point: Vector2 in [inner[index], outer[next], outer[index], inner[index], inner[next], outer[next]]:
			vertices.append(Vector3(point.x, point.y, 0.0))
	var mesh := XRERiserTags.plate(vertices)
	_meshes[key] = mesh
	return mesh


## The points round a rounded rectangle, anticlockwise.
static func outline(rect: Rect2, corner: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var r := minf(corner, minf(rect.size.x, rect.size.y) * 0.5)
	var centers: Array[Vector2] = [Vector2(rect.end.x - r, rect.end.y - r), Vector2(rect.position.x + r, rect.end.y - r),
			Vector2(rect.position.x + r, rect.position.y + r), Vector2(rect.end.x - r, rect.position.y + r)]
	for quarter: int in 4:
		for step: int in 4:
			points.append(centers[quarter] + Vector2.from_angle((quarter + step / 3.0) * PI * 0.5) * r)
	return points
