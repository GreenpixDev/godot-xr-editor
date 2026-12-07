@tool
class_name XREBlueprintRiser
extends RefCounted
## A node of Graph space Riser (docs/graph_3d_riser.md; mockup https://claude.ai/artifact/GCwqKcwdApstk2D5BfiFCk):
## a square prism with no front. Its name and icon on all four faces between two collars; inputs are pins
## on the upper collar, outputs on the lower, each with a two-sided flag of its name and, for a value set
## on the node, a block of the value on its end readable from every side. Execution ports are white
## flanges: on the top or bottom end, or on a collar like a pin when the neighbour is more beside than
## above or below (Pipe route To neighbour). A block's kind gives its fitting (item 4): an event's tap,
## Branch's tee, Sequence's and Switch's manifold, For Each's loop, Return's cap, Entry's flange; a pure
## node is a sensor or an operator's die, or a square with legs (Pure shape). Every part is a plain or
## shaded mesh or a flat label, for [XRECardMerge]; the icon is one mesh of quads. A pin is a node of its
## own: laying a belt only turns it ([method pose]). With Riser ports Connectors the pins are connectors on
## the ends instead of the collars ([XRERiserConnectors]). Sizes in meters, the mockup's (proposals of the
## requirements, "Числа и источники").

## The prism of a node with execution: width and depth, height with its collars.
const WIDTH := 0.09
const HEIGHT := 0.075
## The tallest a node with a name is stretched to, with its collars (Node height Stretch, D-188): enough
## for the longest name of the project's graphs in one line on a node lying on its side.
const TALLEST := 0.218
## The widest and deepest its prism is stretched to (Node sides Stretch, D-189): the longest side of a face
## a name fits.
const WIDEST := XRERiserNames.LONGEST
## A pure node's sensor and an operator's die; a square with legs; a Value's block.
const SENSOR := 0.06
const SENSOR_BAND := 0.036
const DIE := 0.05
const SQUARE := 0.056
const SQUARE_HEIGHT := 0.046
const VALUE_NODE := Vector2(0.035, 0.03)
## The collars the pins stand on: height, and how much wider than the prism each side.
const COLLAR := 0.014
const COLLAR_WIDEN := 0.005
## A pin: its stem's length and radius, the radius of the shape on its end; every other leg longer by this.
const LEG := 0.016
const LEG_STEP := 0.022
const STEM_RADIUS := 0.0022
const SHAPE_RADIUS := 0.0085
## An execution port: its pipe and flange; a fitting's pipes. Thinner than the mockup's 0.006 and 0.012 by
## a third (the author, 2026-11-30: thinner wires); a tee's knot with them.
const PIPE_RADIUS := 0.004
const FLANGE_RADIUS := 0.008
const FLANGE_DEPTH := 0.0035
const TEE_KNOT := 0.0075
const PIPE_STUB := 0.006
const TEE_DROP := 0.022
const TEE_ARM := 0.05
const COMB_STEP := 0.05
const COMB_LEG := 0.02
## How far back of the middle an event's tap stands where connectors take its top.
const TAP_BACK := 0.03
## How far apart outputs on one end stand (Pipe route Ends).
const END_STEP := 0.028
## The side of the box about the Variable pin's end the ray takes its socket by, as a card's socket.
const VARIABLE_REACH := 0.022
## A port's name flag; the gap before a value's puck. A token lies along its pin, its face across it (its x
## inwards, its front to the pin's right); a plug's height, a card's.
const FLAG_HEIGHT := 0.016
const FLAG_GAP := 0.003
const VALUE_GAP := 0.016
const TOKEN_TURN := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
const TOKEN_PLUG := 0.026
## Font sizes of the labels at 0.0007 m a pixel: the name (0.0125 m, down to 0.0095), larger alone; a flag and a value.
const NAME_SIZE := 18
const NAME_ALONE := 21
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
const METAL := Color("cfd4de")
## A loop's sign of the way back: a half ring of this radius, its tube as the mockup's by the pipe.
const LOOP_RADIUS := 0.016
const LOOP_TUBE := PIPE_RADIUS * 0.8
const LOOP_COLOR := Color("9aa6bd")
const TRUE_COLOR := Color("7be5b3")
const FALSE_COLOR := Color("e8879b")
## The prism's upright edges' width.
const EDGE := 0.0014
## The text and the icon are drawn after the node's merged body, which writes depth: on a face turned
## away they are hidden by the faces in front, on a face turned to the head they are over its colour.
const OVER_BODY := 0.05
## The meta of a pin's root: a held node merges everything else (D-183). The plus and the trash have it
## too: they move against a turning node.
const PIN_META := &"riser_pin"
## The meta of a fitting's part that goes with a side face as the node's sides stretch: how many times that
## face's way along x and along z.
const SIDE_META := &"riser_side"
## The plus and the trash over a node: aside from its middle, over its top end, and over its tags.
const BUTTON_ASIDE := 0.022
const BUTTON_HEIGHT := 0.03
const BUTTON_ROOM := 0.012

## Where a pin stands: on its belt at an angle; on the top or bottom end; fixed by its fitting; a leg; a
## connector anywhere on an end (Riser ports Connectors).
enum Mode { BELT, END, FITTING, LEG, CONNECTOR }


## How the nodes are made, from the settings.
class Options:
	## Node heading (the card's): Member or Operation.
	var heading := XREFeatureSettings.MEMBER
	## Port shapes On: shapes by type; else balls.
	var shapes := false
	## Values not Window: a value's token on its pin, a plug with Plugs, else a puck.
	var values := true
	var plugs := false
	## Targets with an adapter (D-059): a Target pin with a member to pick wears its adapter.
	var adapters := false
	var names := XREFeatureSettings.ICON_AND_NAME
	var pure := XREFeatureSettings.DIE_AND_SENSOR
	var route := XREFeatureSettings.TO_NEIGHBOUR
	## Riser ports Connectors; its Port value Tags only and its Parts behind Long necks.
	var connectors := false
	var tags_only := false
	var long_necks := false
	var class_icon := Callable()
	## Takes a block's target path and gives the scene object's name, or nothing, for the full name (D-188).
	var object_name := Callable()
	## Variables = Boxes: a Set and a shown Get have their Variable's pin, which its wire to the box leaves.
	var variables := false
	## Node height Stretch (D-188) and Node sides Stretch (D-189); Name overflow and Name facing (D-188).
	var stretches := true
	var widens := true
	var overflow := XREFeatureSettings.ICON_ONLY
	var facing := XREFeatureSettings.AFTER_45


## A port's pin: its node about the node's axis and what is on it.
class Pin:
	var root: Node3D
	var stem: MeshInstance3D
	var shape: MeshInstance3D
	var flag: Node3D
	## The board of a connector's tag ([constant XRERiserTags.BOARD]) in [member flag]; null without one.
	var board: Node3D
	## The value's token on its end, as a card's (the author, 2026-11-30): a plug or a puck as Values says,
	## its width, whether it is a plug, its middle's x in its own space; the adapter of a Target (D-059).
	var cube: Node3D
	var cube_width := 0.0
	var plug := false
	var token_left := 0.0
	## The value's token as the card's token socket: a ray on it opens the value's input (item 6).
	var socket: XREBlueprintCanvas.Socket
	## The white ring of a pinned pin, at its foot.
	var ring: MeshInstance3D
	var input := false
	## Its index among the node's inputs or outputs; -1 for the Variable's pin ([member Parts.variable]).
	var index := 0
	## The Variable's pin: the way its wire leaves it, in the node's axes.
	var leaves := Vector3.UP
	var type := 0
	var exec := false
	## Its key in [constant XREBlueprintGraph.VR_SPACES]'s pins: "in:<name>" or "out:<name>".
	var key := ""
	var mode := Mode.BELT
	## On its belt: its angle, and whether it is pinned there; may it go on an end (an execution port, To neighbour).
	var angle := 0.0
	var pinned := false
	var may_end := false
	## On an end: across it, for several outputs there.
	var across := 0.0
	## A fitting's or a leg's place in the node.
	var place := Transform3D.IDENTITY
	var shape_radius := SHAPE_RADIUS
	var stem_length := LEG
	## A connector's place on its end, (x, z) from the end's middle, and the one its block keeps for it while
	## pinned, which a narrower node holds to its end; where a fitting's tag stands.
	var spot := Vector2.ZERO
	var kept_spot := Vector2.ZERO
	var tag_at := Vector3.ZERO
	## How far a fitting's outlet and its tag go up for a stretch that moves the node's bottom (x times its
	## way) and its upper belt (y times that one's); the side face along x they go with, 1 or -1, else 0.
	var rides := Vector2.ZERO
	var aside := 0.0


## What a Riser node is made of beyond the card's own parts.
class Parts:
	var pins: Array[Pin] = []
	## The Variable's pin, among [member pins] but no port of the block: its socket is the card's Variable
	## socket, as a card's (the mockup's Door); null without one.
	var variable: Pin
	## Half the collar's width and depth: where a pin leaves it.
	var half := Vector2.ZERO
	## Heights of the belts' middles and of the ends.
	var upper := 0.0
	var lower := 0.0
	var top := 0.0
	var bottom := 0.0
	## How far connectors' parts and tags reach over the top end (x) and under the bottom one (y).
	var ends_reach := Vector2.ZERO
	## The world's up in the node's axes its connectors' tags were laid for.
	var leaned := Vector3.UP
	var pure := false
	var operator := false
	## A square with legs, which faces the head when made.
	var legs := false
	## With connectors: how far from an end's middle they reach along x and z; Parts behind Long necks.
	var connectors := false
	var end_limit := Vector2.ZERO
	var long_necks := false
	## The node's name, for the tip over it, and in full — "operation · object.member" — for the tip's plate.
	var name := ""
	var full := ""
	## Every name on its faces, shown or not.
	var faces: Array[Label3D] = []
	## An icon of it: the one over its top, else its first face's.
	var icon: MeshInstance3D
	## What its faces show, fitted and turned; null for a square with legs.
	var looks: XRERiserNames
	## Node height Stretch: how much taller than standard it stands, its standard height, and 0 for a node
	## that doesn't stretch.
	var stretch := 0.0
	var standard := 0.0
	var stretches := false
	## The stretch its block keeps. What a stretch moves, from the node as built: the band, the upper belt's
	## and the top's heights; the parts that move with an end (1 the top's, -1 the bottom's), with the belts
	## (0) or in proportion to the top (2, a loop's sign), and their heights.
	var kept_stretch := 0.0
	var built_band := 0.0
	var built_upper := 0.0
	var built_top := 0.0
	var moved: Array[Node3D] = []
	var moved_with := PackedInt32Array()
	var moved_from := PackedFloat32Array()
	## The prism's width and depth, standard and now. Node sides Stretch: how much wider (x) and deeper (y)
	## than standard it stands, what its block keeps, the prism as built, and whether its sides stretch.
	var standard_width := 0.0
	var size := Vector2.ZERO
	var widen := Vector2.ZERO
	var kept_widen := Vector2.ZERO
	var built_size := Vector2.ZERO
	var widens := false
	## What a stretch of the sides moves of [member moved]: its place along x and z as built, and how many
	## times its side faces' ways it goes ([constant SIDE_META]).
	var moved_at := PackedVector2Array()
	var moved_aside := PackedVector2Array()
	## The collars and the slabs on their ends, made anew as the sides stretch; the icons on a top's corners.
	var collars: Array[MeshInstance3D] = []
	var slabs: Array[MeshInstance3D] = []
	var corner_icons := false


static var _meshes: Dictionary = {}


## Makes [param card]'s Riser node for [param block] of [param graph], whose ports are [param inputs] and
## [param outputs], as [param options] say. Fills the card's ports, places, types, bounds and buttons' points.
static func build(card: XREBlueprintCanvas.Card, graph: XREBlueprintGraph, block: Dictionary, inputs: Array, outputs: Array, options: Options) -> Parts:
	var parts := Parts.new()
	var group := XREBlueprintIcons.group_of(block, inputs, outputs)
	parts.pure = group == XREBlueprintIcons.Group.PURE
	parts.operator = XREBlueprintGraph.is_operator(block)
	parts.legs = parts.pure and options.pure == XREFeatureSettings.SQUARE_WITH_LEGS and block.get("kind") != "value"
	var value: bool = block.get("kind") == "value"
	var collared: bool = not parts.legs and not value
	parts.connectors = options.connectors
	parts.long_necks = options.long_necks
	parts.stretches = options.stretches and can_stretch(block, inputs, outputs, options.pure)
	parts.standard = size_of(block, inputs, outputs, options.pure, options.connectors).y
	var size := size_of(block, inputs, outputs, options.pure, options.connectors, stretch_of(block) if parts.stretches else 0.0)
	var width := size.x
	parts.widens = options.widens and can_stretch(block, inputs, outputs, options.pure)
	parts.standard_width = width
	if parts.widens: parts.widen = widen_of(block, width)
	parts.size = Vector2.ONE * width + parts.widen
	parts.end_limit = XRERiserEnds.limits(parts.size)
	var height := size.y
	parts.stretch = height - parts.standard
	var band := height - 2.0 * COLLAR if collared else height
	parts.half = parts.size * 0.5 + Vector2.ONE * (COLLAR_WIDEN if collared else 0.0)
	parts.top = height * 0.5
	parts.bottom = -height * 0.5
	parts.upper = band * 0.5 + COLLAR * 0.5 if collared else height * 0.225
	parts.lower = -parts.upper
	card.width = parts.half.x * 2.0
	card.height = height
	card.bounds = AABB(Vector3(-parts.half.x, parts.bottom, -parts.half.y), Vector3(parts.half.x * 2.0, height, parts.half.y * 2.0))
	var result := -1
	for spec: Array in outputs:
		if int(spec[1]) != XREBlueprintGraph.EXEC:
			result = int(spec[1])
			break
	var tint := XREBlueprintCanvas.type_color(result) if parts.pure and result >= 0 else Color.WHITE
	var band_color := VALUE_COLOR if value else PURE_BAND if parts.pure else XREBlueprintIcons.HEADS[group]
	card.mesh = XRERig.create_vr_mesh(XREBlueprintCanvas.shared_box(Vector3(parts.size.x, band, parts.size.y)), XREBlueprintCanvas.shared_material(band_color, true))
	card.mesh.name = "Body"
	card.node.add_child(card.mesh)
	# The prism's upright edges: a light line, a pure node's in its result's colour. They are its frame,
	# which a selection and the focus paint (D-072).
	card.frame_material = XREBlueprintCanvas.shared_material(Color(tint, 0.9) if parts.pure else Color(1, 1, 1, EDGE_SEEN), true)
	card.frame = XRERig.create_vr_mesh(_edges(parts.size, band), card.frame_material)
	card.frame.name = "Frame"
	card.frame.set_meta(&"painted", true)
	card.node.add_child(card.frame)
	if collared:
		for sign: float in [1.0, -1.0]:
			var collar := _part(card.node, _collar(parts), COLLAR_COLOR, Vector3(0, sign * parts.upper, 0))
			collar.name = "Collar"
			parts.collars.append(collar)
			parts.slabs.append(_part(card.node, _slab(parts), COLLAR_TOP, Vector3(0, sign * (parts.top + 0.0003), 0)))
	if value:
		var text := XREBlueprintTokens.text((block.get("params", {}) as Dictionary).get("value"), "value")
		_add_value_faces(card.node, parts, text, tint, width, band, options)
	else:
		_add_faces(card, parts, block, width, band, tint, options, options.connectors and (not inputs.is_empty() or _has_variable(block, options)))
	_add_fitting(card.node, parts, block, options.connectors and not inputs.is_empty())
	if parts.stretches or parts.widens: _keep_moved(card, parts, band)
	_add_pins(card, parts, graph, block, inputs, outputs, options)
	# The plus and the trash over the node (as over a card), the plus left; shown under the ray.
	lay_buttons(card, parts)
	# The faces' name in full, which a face may have cut.
	parts.name = title_of(block, options.heading)
	parts.full = full_name(graph, block, inputs, options.object_name)
	card.face = 0.0
	return parts


## The mesh of a collar and of the slab on its end, as wide and deep as [param parts] stand now.
static func _collar(parts: Parts) -> BoxMesh:
	return XREBlueprintCanvas.shared_box(Vector3(parts.half.x * 2.0, COLLAR, parts.half.y * 2.0))


static func _slab(parts: Parts) -> BoxMesh:
	return XREBlueprintCanvas.shared_box(Vector3(parts.half.x * 2.0 - 0.002, 0.0006, parts.half.y * 2.0 - 0.002))


## Whether [param block]'s node can be made taller (Node height Stretch) and wider and deeper (Node sides
## Stretch): one with a name on its faces — a node with execution or a sensor; not a die, a square with legs
## or a value.
static func can_stretch(block: Dictionary, inputs: Array, outputs: Array, pure: StringName) -> bool:
	if block.get("kind") == "value": return false
	if XREBlueprintIcons.group_of(block, inputs, outputs) != XREBlueprintIcons.Group.PURE: return true
	return pure != XREFeatureSettings.SQUARE_WITH_LEGS and not XREBlueprintGraph.is_operator(block)


## How much taller than standard [param block] keeps its Riser node.
static func stretch_of(block: Dictionary) -> float:
	return float(XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE).get("stretch", 0.0))


## How much wider and deeper than a standard prism [param width] across [param block] keeps its Riser node,
## up to [constant WIDEST].
static func widen_of(block: Dictionary, width: float) -> Vector2:
	var kept := XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE).get("widen", Vector2.ZERO) as Vector2
	return kept.clamp(Vector2.ZERO, Vector2.ONE * maxf(0.0, WIDEST - width))


## Moves [param card]'s built node to stand [param stretch] taller and [param widen] wider (x) and deeper
## (y) than standard, without making it again: its body and edges made so, its collars, slabs and fittings
## with their ends and sides, its faces fitted again. A belt's pins are laid after ([method pose]).
static func stretch_to(card: XREBlueprintCanvas.Card, parts: Parts, stretch: float, widen: Vector2) -> void:
	var height := parts.standard + stretch
	var band := height - 2.0 * COLLAR
	var by := (band - parts.built_band) * 0.5
	var way := Vector2(-height * 0.5 - parts.bottom, band * 0.5 + COLLAR * 0.5 - parts.upper)
	var size := Vector2.ONE * parts.standard_width + widen
	# How much further out a side face along x and along z goes: than now, and than as built.
	var grew := (size - parts.size) * 0.5
	var aside := (size - parts.built_size) * 0.5
	var resized := not grew.is_zero_approx()
	parts.stretch = stretch
	parts.widen = widen
	parts.size = size
	parts.half = size * 0.5 + Vector2.ONE * COLLAR_WIDEN
	parts.end_limit = XRERiserEnds.limits(size)
	parts.top = height * 0.5
	parts.bottom = -height * 0.5
	parts.upper = band * 0.5 + COLLAR * 0.5
	parts.lower = -parts.upper
	card.width = parts.half.x * 2.0
	card.height = height
	card.bounds = AABB(Vector3(-parts.half.x, parts.bottom, -parts.half.y), Vector3(parts.half.x * 2.0, height, parts.half.y * 2.0))
	card.reach_known = false
	if resized: _resize_sides(card, parts)
	card.mesh.scale.y = band / parts.built_band
	card.frame.scale.y = band / parts.built_band
	for index: int in parts.moved.size():
		var with := parts.moved_with[index]
		var from := parts.moved_from[index]
		var part := parts.moved[index]
		part.position.y = from * parts.upper / parts.built_upper if with == 0 else from * parts.top / parts.built_top if with == 2 else from + with * by
		var ride := parts.moved_aside[index]
		if ride == Vector2.ZERO: continue
		var at := parts.moved_at[index]
		part.position.x = at.x + ride.x * aside.x
		part.position.z = at.y + ride.y * aside.y
	# A fitting's outlets and Break's inlet stay on the pipes moved above.
	for pin: Pin in parts.pins:
		if pin.mode != Mode.FITTING: continue
		var shift := Vector3(pin.aside * grew.x, pin.rides.dot(way), 0.0)
		pin.place.origin += shift
		pin.tag_at += shift
		pose(card, parts, pin)
	# Connectors go with their ends, their parts and tags with them, and raise the plus and the trash again.
	# Laid here: the canvas lays an end only when a place on it changes. A wider or narrower end is laid as a
	# node made anew lays it, its pinned connectors where the block keeps them; the canvas lays it to the
	# wires next.
	if parts.connectors:
		if resized:
			for pin: Pin in parts.pins:
				if pin.mode == Mode.CONNECTOR and pin.pinned: pin.spot = pin.kept_spot
			for side: int in 2: _lay_free(parts, side == 0)
		for side: int in 2: XRERiserConnectors.lay(card, parts, side == 1)
	lay_buttons(card, parts)
	if parts.looks != null:
		parts.looks.prism = parts.size
		parts.looks.end_size = parts.half * 2.0
		parts.looks.resize(band, parts.top)


## The body, the edges, the collars and the icons on a top's corners of [param card]'s node, as wide and
## deep as [param parts] stand now; their meshes are shared, one a size.
static func _resize_sides(card: XREBlueprintCanvas.Card, parts: Parts) -> void:
	card.mesh.mesh = XREBlueprintCanvas.shared_box(Vector3(parts.size.x, parts.built_band, parts.size.y))
	card.frame.mesh = _edges(parts.size, parts.built_band)
	for collar: MeshInstance3D in parts.collars: collar.mesh = _collar(parts)
	for slab: MeshInstance3D in parts.slabs: slab.mesh = _slab(parts)
	if parts.corner_icons: parts.icon.mesh = quads(_corner_places(parts.size, parts.built_top), parts.standard_width * 0.3)


## Turn grid: the turn nearest [param turn] of those made of a yaw, a pitch and a roll each a multiple of
## [param step] radians.
static func grid_turn(turn: Basis, step: float) -> Basis:
	var wanted := turn.orthonormalized().get_rotation_quaternion()
	var count := roundi(TAU / step)
	var upright := floori(PI * 0.5 / step + 0.001)
	var best := Basis.IDENTITY
	var nearest := -1.0
	for yaw: int in count:
		for pitch: int in range(-upright, upright + 1):
			for roll: int in count:
				var candidate := Basis.from_euler(Vector3(pitch * step, yaw * step, roll * step))
				var near := absf(candidate.get_rotation_quaternion().dot(wanted))
				if near > nearest + 0.000001:
					nearest = near
					best = candidate
	return best


## Stands the plus and the trash of [param card]'s Riser node upright over all it reaches, however the node
## is turned out of its column: the plus left of the trash as seen from the column's front. Their points are
## kept in the node's axes, as the rays read them. Returns whether they moved.
static func lay_buttons(card: XREBlueprintCanvas.Card, parts: Parts) -> bool:
	# A node not stood yet (while it is built) is upright in its column.
	var upright := Basis.IDENTITY
	var up := Vector3.UP
	if card.trash != null:
		var turn := card.node.basis.orthonormalized()
		upright = (turn.inverse() * Basis(Vector3.UP, card.yaw)).orthonormalized()
		up = turn.inverse() * Vector3.UP
	# Where they stand over an upright node, in the column's gap, unless the turned node and its tags reach higher.
	var side := absf(up.x) * parts.half.x + absf(up.z) * parts.half.y
	var reached := side + maxf(up.y * (parts.top + parts.ends_reach.x), up.y * (parts.bottom - parts.ends_reach.y))
	var height := maxf(parts.top + BUTTON_HEIGHT, reached + BUTTON_ROOM)
	var plus := upright * Vector3(-BUTTON_ASIDE, height, 0)
	var trash := upright * Vector3(BUTTON_ASIDE, height, 0)
	var moved := not (plus.is_equal_approx(card.plus_point) and trash.is_equal_approx(card.trash_point))
	card.plus_point = plus
	card.trash_point = trash
	if moved: card.reach_known = false
	if card.trash == null: return moved
	# Each keeps the scale a hover gave it.
	card.trash.transform = Transform3D(upright * Basis.from_scale(card.trash.scale), trash)
	for face: Node3D in card.plus_faces: face.transform = Transform3D(upright * Basis.from_scale(face.scale), plus)
	return moved


## Keeps what of [param card]'s node a stretch moves: all but its body, edges and faces. Its collars move
## here too, by their heights.
static func _keep_moved(card: XREBlueprintCanvas.Card, parts: Parts, band: float) -> void:
	parts.built_band = band
	parts.built_upper = parts.upper
	parts.built_top = parts.top
	parts.built_size = parts.size
	parts.kept_stretch = parts.stretch
	parts.kept_widen = parts.widen
	var faces: Array[Node] = []
	if parts.looks != null:
		for face: XRERiserNames.Face in parts.looks.faces:
			if face.name != null: faces.append(face.name)
			if face.icon != null: faces.append(face.icon)
	for child: Node in card.node.get_children():
		var part := child as Node3D
		if part == null or part == card.mesh or part == card.frame or faces.has(part): continue
		# The icons on a top are one mesh about the node's middle.
		var with := 1 if part == parts.icon else 0
		if part.name == &"Return": with = 2
		elif with == 0 and absf(part.position.y) >= band * 0.5 - 0.001: with = int(signf(part.position.y))
		parts.moved.append(part)
		parts.moved_with.append(with)
		parts.moved_from.append(part.position.y)
		parts.moved_at.append(Vector2(part.position.x, part.position.z))
		parts.moved_aside.append(part.get_meta(SIDE_META, Vector2.ZERO) as Vector2)


## The width and the height with its collars of [param block]'s node, from its ports, with Pure shape [param
## pure]. With [param connectors] a die, a sensor or a square whose end has more than it holds grows to
## [constant XRERiserEnds.GROWN]. A node that can stretch stands [param stretch] taller, up to [constant TALLEST].
static func size_of(block: Dictionary, inputs: Array, outputs: Array, pure: StringName, connectors: bool = false, stretch: float = 0.0) -> Vector2:
	var size := _standard_size(block, inputs, outputs, pure, connectors)
	if stretch > 0.0 and can_stretch(block, inputs, outputs, pure): size.y = minf(size.y + stretch, TALLEST)
	return size


static func _standard_size(block: Dictionary, inputs: Array, outputs: Array, pure: StringName, connectors: bool) -> Vector2:
	if block.get("kind") == "value": return VALUE_NODE
	if XREBlueprintIcons.group_of(block, inputs, outputs) != XREBlueprintIcons.Group.PURE: return Vector2(WIDTH, HEIGHT)
	var square := pure == XREFeatureSettings.SQUARE_WITH_LEGS
	var die := not square and XREBlueprintGraph.is_operator(block)
	var width := SQUARE if square else DIE if die else SENSOR
	var grown := connectors and most_on_end(block, inputs, outputs) > XRERiserEnds.capacity(width)
	if grown: width = XRERiserEnds.GROWN
	if square: return Vector2(width, SQUARE_HEIGHT)
	# A die stays a die: its band grows with its width.
	if die: return Vector2(width, width + 2.0 * COLLAR)
	return Vector2(width, SENSOR_BAND + 2.0 * COLLAR)


## The height of [param block]'s node with its collars, for a layout before the node is made.
static func height_of(block: Dictionary, inputs: Array, outputs: Array, pure: StringName = XREFeatureSettings.DIE_AND_SENSOR, connectors: bool = false) -> float:
	return size_of(block, inputs, outputs, pure, connectors).y


## The most connectors on one end of [param block]: its ports, but those a fitting holds.
static func most_on_end(block: Dictionary, inputs: Array, outputs: Array) -> int:
	var kind := str(block.get("kind", ""))
	var exec_outs := 0
	for spec: Array in outputs:
		if int(spec[1]) == XREBlueprintGraph.EXEC: exec_outs += 1
	var top := inputs.size()
	var bottom := outputs.size()
	if kind in ["branch", "sequence", "switch"]: bottom -= exec_outs
	if kind in ["for_each", "for_each_pair"]:
		bottom -= mini(1, exec_outs)
		for spec: Array in inputs:
			if str(spec[0]) == "Break": top -= 1
	return maxi(top, bottom)


## The name and the icon on the faces as Node names says ([XRERiserNames]); a sensor's icon on its top, its
## name in its result's colour; a die's sign alone; a square with legs a sign or an icon over its name.
## [param crowned]: connectors stand on its top, so a sensor shows its icon on its faces as the others.
static func _add_faces(card: XREBlueprintCanvas.Card, parts: Parts, block: Dictionary, width: float, band: float, tint: Color, options: Options, crowned: bool) -> void:
	var text := title_of(block, options.heading)
	var icon: Variant = XREBlueprintIcons.icon_of(block, options.class_icon)
	var texture: Texture2D = icon if icon is Texture2D else XREBlueprintIcons.texture(icon as StringName, XREBlueprintCanvas.ICON_PIXELS, false) if icon is StringName else null
	var icon_tint := tint if parts.pure and icon is StringName and not (icon as StringName) in XREBlueprintIcons.COLORED else Color.WHITE
	if parts.legs:
		if parts.operator:
			text = XREBlueprintGraph.symbol(block)
			_face_names(card, parts, text, 30 if text.length() == 1 else 20, width, 0.0, tint)
			return
		_face_names(card, parts, text, NAME_SIZE, width, -band * 0.25, tint)
		if texture != null: parts.icon = _icons(card, _faces(width, band * 0.15), band * 0.38, icon_tint, texture)
		return
	var looks := _looks(parts, band, options)
	looks.text = text
	looks.tint = tint if parts.pure else Color.WHITE
	looks.texture = texture
	looks.icon_tint = icon_tint
	if parts.operator:
		looks.text = XREBlueprintGraph.symbol(block)
		looks.fixed = 30 if looks.text.length() == 1 else 20
		looks.texture = null
	elif parts.pure and not crowned:
		# A sensor: its icon on its top, its name alone on the faces.
		if texture != null:
			parts.icon = _icons(card, [Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, parts.top + 0.0008, 0))], width * 0.6, icon_tint, texture)
			looks.top_taken = true
	else:
		match options.names:
			XREFeatureSettings.ICON:
				looks.icon_alone = texture != null
			XREFeatureSettings.NAME:
				looks.most = NAME_ALONE
				# The icon on the top, round the pipe: four of it; none where connectors stand.
				if texture != null and not crowned:
					parts.icon = _icons(card, _corner_places(parts.size, parts.top), width * 0.3, icon_tint, texture)
					parts.corner_icons = true
					looks.top_taken = true
			XREFeatureSettings.NAME_ON_AIM:
				looks.most = NAME_ALONE
				looks.on_aim = texture != null
			_:
				looks.icon_over = texture != null
	looks.build(card.node)
	for face: XRERiserNames.Face in looks.faces:
		if face.name != null: parts.faces.append(face.name)
	if parts.icon == null: parts.icon = looks.faces[0].icon


## [param parts]'s faces, to be told what they show and built: a node as wide and deep as they stand with
## [param band] between its collars.
static func _looks(parts: Parts, band: float, options: Options) -> XRERiserNames:
	var looks := XRERiserNames.new()
	looks.prism = parts.size
	looks.band = band
	looks.end_size = parts.half * 2.0
	looks.top = parts.top
	looks.icon_only = options.overflow == XREFeatureSettings.ICON_ONLY
	looks.turns = options.facing == XREFeatureSettings.AFTER_45
	parts.looks = looks
	return looks


## Shows a Name on aim node's name in place of its icon while the ray is on it ([param aimed]), or the icon
## back; true if that changed. Its card is merged again by the caller.
static func aim(parts: Parts, aimed: bool) -> bool:
	return parts.looks != null and parts.looks.aim(aimed)


## The places of the icons on the four corners of a top [param top] high of a prism [param size] across.
static func _corner_places(size: Vector2, top: float) -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		places.append(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(corner.x * size.x * 0.26, top + 0.0008, corner.y * size.y * 0.26)))
	return places


## The places of a quad on each face, its middle [param height] over the band's.
static func _faces(width: float, height: float) -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for face: int in 4:
		var turn := Basis(Vector3.UP, face * PI * 0.5)
		places.append(Transform3D(turn, turn * Vector3(0, height, width * 0.5 + 0.0006)))
	return places


## [param text] on all four faces of a square with legs at [param height], fitted to the face.
static func _face_names(card: XREBlueprintCanvas.Card, parts: Parts, text: String, size: int, width: float, height: float, tint: Color) -> void:
	var fitted := fit(text, size, NAME_LEAST, width * 0.9)
	for face: int in 4:
		var turn := Basis(Vector3.UP, face * PI * 0.5)
		var name := _label(fitted[0], int(fitted[1]))
		name.name = "Name"
		name.modulate = tint
		name.transform = Transform3D(turn, turn * Vector3(0, height, width * 0.5 + 0.0005))
		card.node.add_child(name)
		parts.faces.append(name)


## The icon at [param places], one mesh.
static func _icons(card: XREBlueprintCanvas.Card, places: Array[Transform3D], size: float, tint: Color, texture: Texture2D) -> MeshInstance3D:
	var visual := XRERig.create_vr_mesh(quads(places, size), XREBlueprintCanvas.shared_material(tint, true, texture))
	visual.name = "Icon"
	visual.sorting_offset = OVER_BODY
	card.node.add_child(visual)
	return visual


## A Value's block: its value on its four sides, turned as names are.
static func _add_value_faces(node: Node3D, parts: Parts, text: String, tint: Color, width: float, height: float, options: Options) -> void:
	var fitted := fit(text, VALUE_SIZE, 11, width * 0.9)
	var looks := _looks(parts, height, options)
	looks.text = str(fitted[0])
	looks.fixed = int(fitted[1])
	looks.tint = VALUE_TEXT
	looks.build(node)
	_part(node, XREBlueprintCanvas.shared_box(Vector3(width + 0.0006, 0.0012, width + 0.0006)), tint, Vector3(0, height * 0.5, 0))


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


## [param block]'s name in full, as the tip's plate says it (the mockup's, D-188): the operation, then what it
## works on — "object.member", the object by [param object_name] from its target path —: "Set Property ·
## Lamp.light_energy", "Set Variable · requested_open", "On Area Entered · Button", "Make Vector3 (0, 1, 0)".
## Its ports are [param inputs]. A target that comes by a wire is not named.
static func full_name(graph: XREBlueprintGraph, block: Dictionary, inputs: Array, object_name: Callable = Callable()) -> String:
	var kind := str(block.get("kind", ""))
	var params: Dictionary = block.get("params", {})
	var wired: Dictionary[int, bool] = {}
	for edge: Dictionary in graph.edges:
		if edge["to"] == block["id"]: wired[int(edge["to_port"])] = true
	var text := title_of(block, XREFeatureSettings.MEMBER) if kind == "signal" else graph.title_of(block)
	if kind == "make":
		var values := PackedStringArray()
		for index: int in inputs.size():
			var key := str((inputs[index] as Array)[2]) if (inputs[index] as Array).size() > 2 else str((inputs[index] as Array)[0])
			if not wired.has(index) and params.has(key): values.append(XREBlueprintTokens.text(params[key], key))
		if not values.is_empty() and values.size() == inputs.size(): text += " (%s)" % ", ".join(values)
		return text
	var object := ""
	var path := str(params.get("target", ""))
	var target := XREBlueprintGraph.target_port(block)
	if not path.is_empty() and not (target >= 0 and wired.has(target)):
		if object_name.is_valid(): object = str(object_name.call(path))
		if object.is_empty() and path != "." and not path.ends_with(".."): object = path.get_file()
	var member := XREBlueprintCanvas.member_of(block) if kind != "signal" and kind != "break" and XREBlueprintCanvas.can_head(block) else ""
	# A loop works on the variable it is given.
	if kind.begins_with("for_each"):
		for edge: Dictionary in graph.edges:
			if edge["to"] != block["id"]: continue
			var source := graph.find_node(edge["from"])
			if source.get("kind") == "get_variable": member = str((source.get("params", {}) as Dictionary).get("variable", ""))
	var detail := object if member.is_empty() else member if object.is_empty() else object + "." + member
	return text if detail.is_empty() else "%s · %s" % [text, detail]


## [param text] at [param size] or smaller down to [param least] so that it fits [param room], cut with an
## ellipsis past that: the text and its size.
static func fit(text: String, size: int, least: int, room: float) -> Array:
	var at := size
	while at > least and XREBlueprintCanvas.text_width(text, at) > room: at -= 1
	var shown := text
	while shown.length() > 2 and XREBlueprintCanvas.text_width(shown, at) > room: shown = shown.left(shown.length() - 2) + "…"
	return [shown, at]


## The shape of a block's kind beyond its ports (item 4): an event's tap on its top, Entry's flange,
## Return's cap, the pipes of Branch's tee and of Sequence's and Switch's manifold. [param crowned]:
## connectors stand on its top, so an event's tap is set back.
static func _add_fitting(node: Node3D, parts: Parts, block: Dictionary, crowned: bool) -> void:
	match str(block.get("kind", "")):
		"signal":
			# Set back where connectors take the top, it goes with the back face.
			var back := -(TAP_BACK + parts.widen.y * 0.5) if crowned else 0.0
			var rod := _part(node, _mesh(&"rod", 0.026), METAL, Vector3(0, parts.top + 0.013, back))
			var bar := _part(node, _mesh(&"bar", 0.04), METAL, Vector3(0, parts.top + 0.026, back), Basis(Vector3.BACK, PI * 0.5))
			if crowned:
				for part: MeshInstance3D in [rod, bar]: part.set_meta(SIDE_META, Vector2(0, -1))
		"entry":
			_part(node, _mesh(&"disc", 0.06), XREBlueprintIcons.HEADS[XREBlueprintIcons.Group.MINE], Vector3(0, parts.top + 0.004, 0))
		"return":
			_part(node, _mesh(&"disc", 0.028), METAL, Vector3(0, parts.bottom - 0.005, 0))
		"branch":
			_pipe(node, Vector3(0, parts.bottom, 0), Vector3(0, parts.bottom - TEE_DROP, 0))
			_part(node, _mesh(&"knot", TEE_KNOT), METAL, Vector3(0, parts.bottom - TEE_DROP, 0))
		"sequence", "switch":
			# A manifold: down from the node, a bar along its outlets.
			var outlets := _exec_outputs(block)
			var y := parts.bottom - TEE_DROP
			var half_bar := (outlets - 1) * COMB_STEP * 0.5
			_pipe(node, Vector3(0, parts.bottom, 0), Vector3(0, y, 0))
			if outlets > 1: _pipe(node, Vector3(-half_bar, y, 0), Vector3(half_bar, y, 0))
			for index: int in outlets: _part(node, _mesh(&"knot", PIPE_RADIUS * 1.4), PIPE_COLOR, Vector3(-half_bar + index * COMB_STEP, y, 0))
		"for_each", "for_each_pair":
			# The loop: its body's outlet on an arm to the right, Break's inlet on the left.
			var y := parts.upper * 0.2
			var arm := _pipe(node, Vector3(parts.half.x, y, 0), Vector3(parts.half.x + 0.035, y, 0))
			var knot := _part(node, _mesh(&"knot", PIPE_RADIUS * 1.4), PIPE_COLOR, Vector3(parts.half.x + 0.035, y, 0))
			# The sign of the way back: a half ring out of the right face, under the arm (the mockup's).
			var back := _part(node, _mesh(&"return", LOOP_RADIUS), LOOP_COLOR, Vector3(parts.size.x * 0.5, -parts.top * 0.25, 0), Basis(Vector3.BACK, -PI * 0.5))
			back.name = "Return"
			for part: MeshInstance3D in [arm, knot, back]: part.set_meta(SIDE_META, Vector2(1, 0))


## How many execution outputs [param block] has: Sequence's and Switch's outlets.
static func _exec_outputs(block: Dictionary) -> int:
	var params: Dictionary = block.get("params", {})
	if block.get("kind") == "sequence": return int(params.get("outputs", 2))
	return int(params.get("cases", 2)) + 1


## A piece of [param mesh] in [param color] at [param point] of [param node].
static func _part(node: Node3D, mesh: Mesh, color: Color, point: Vector3, turn: Basis = Basis.IDENTITY) -> MeshInstance3D:
	var part := XRERig.create_vr_mesh(mesh, XREBlueprintCanvas.shared_material(color, true))
	part.transform = Transform3D(turn, point)
	node.add_child(part)
	return part


## A white pipe from [param from] to [param to] in [param node].
static func _pipe(node: Node3D, from: Vector3, to: Vector3) -> MeshInstance3D:
	var along := to - from
	var part := XRERig.create_vr_mesh(_mesh(&"pipe", LEG), XREBlueprintCanvas.wire_material(PIPE_COLOR))
	var up := along.normalized()
	var side := up.cross(Vector3.BACK) if absf(up.z) < 0.9 else up.cross(Vector3.RIGHT)
	var basis := Basis(side.normalized(), up, side.normalized().cross(up)) * Basis.from_scale(Vector3(1, along.length() / LEG, 1))
	part.transform = Transform3D(basis, from + along * 0.5)
	node.add_child(part)
	return part


## The pins of every port, each where its node's kind, Pipe route and Pure shape put it.
static func _add_pins(card: XREBlueprintCanvas.Card, parts: Parts, graph: XREBlueprintGraph, block: Dictionary, inputs: Array, outputs: Array, options: Options) -> void:
	card.inputs.resize(inputs.size())
	card.outputs.resize(outputs.size())
	card.input_types.resize(inputs.size())
	card.output_types.resize(outputs.size())
	card.ports.resize(inputs.size() + outputs.size())
	card.directions.resize(inputs.size() + outputs.size())
	var kind := str(block.get("kind", ""))
	var wired: Dictionary[int, bool] = {}
	for edge: Dictionary in graph.edges:
		if edge["to"] == block["id"]: wired[int(edge["to_port"])] = true
	var tokens := XREBlueprintTokens.port_keys(graph, block) if options.values else ([] as Array[String])
	var params: Dictionary = block.get("params", {})
	var kept := XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE)
	var pinned := kept.get("pins", {}) as Dictionary
	var ends := kept.get("ends", {}) as Dictionary
	var exec_outs: Array[int] = []
	for index: int in outputs.size():
		if int((outputs[index] as Array)[1]) == XREBlueprintGraph.EXEC: exec_outs.append(index)
	var legs_in: Array[int] = []
	var legs_out: Array[int] = []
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
			var name := str(spec[0])
			if options.connectors:
				if ends.has(pin.key):
					pin.pinned = true
					pin.spot = ends[pin.key]
					pin.kept_spot = pin.spot
			elif pinned.has(pin.key):
				pin.pinned = true
				pin.angle = deg_to_rad(float(pinned[pin.key]))
			if parts.legs and not options.connectors:
				pin.mode = Mode.LEG
				if input: legs_in.append(index)
				else: legs_out.append(index)
			elif pin.exec:
				_place_exec(pin, parts, kind, name, exec_outs, options.route)
			# Connectors: all but what a fitting holds stands on an end.
			if options.connectors and pin.mode != Mode.FITTING:
				pin.mode = Mode.CONNECTOR
				pin.may_end = false
			pin.root = Node3D.new()
			pin.root.name = "Pin"
			# A held node merges all but its pins, which move each frame (D-183).
			pin.root.set_meta(PIN_META, true)
			card.node.add_child(pin.root)
			var color := PIPE_COLOR if pin.exec else XREBlueprintCanvas.type_color(pin.type)
			# What the port holds: a Target's adapter (D-059), a value's token, or neither.
			var key: String = spec[2] if spec.size() > 2 else ""
			var member := XREBlueprintTokens.member_key(block)
			var adapter := input and options.adapters and key == "target" and kind != "signal" and not wired.has(index) and not member.is_empty()
			var valued := not adapter and input and not pin.exec and not wired.has(index) and key in tokens
			var shown := ""
			if adapter: shown = XREBlueprintTokens.adapter_text(block)
			elif valued: shown = XREBlueprintTokens.shown(params.get(key), key, XREBlueprintTokens.expression_of(block, key))
			var tagged := options.tags_only and (adapter or valued)
			if pin.mode == Mode.CONNECTOR:
				XRERiserConnectors.add_connector(pin, color, options.shapes, (adapter or valued) and not options.tags_only)
			else:
				_add_stem(pin, color, options.shapes)
			if kind == "branch" and not input and pin.exec:
				# The tee's arm is marked by its branch's colour.
				var ring := _part(pin.root, _mesh(&"ring", 0.0), TRUE_COLOR if index == exec_outs[0] else FALSE_COLOR, Vector3(0, 0, TEE_ARM * 0.64), Basis.IDENTITY)
				ring.scale = Vector3.ONE * 1.12
			var named := not parts.operator and not name.is_empty() and not (pin.exec and name in ["In", "Then", "Out", "Exec"])
			# Connectors: an output's plug tells a result by itself (the author, 2026-12-05).
			if options.connectors and not input and name == "Result": named = false
			if not options.connectors:
				if named: pin.flag = _add_flag(pin.root, name)
			elif kind != "value" and (named or tagged):
				pin.flag = XRERiserConnectors.add_tag(pin.root, name if named else "", shown if tagged else "", color, pin.mode == Mode.CONNECTOR)
				pin.board = pin.flag.get_node(^"Board") as Node3D
				if pin.mode == Mode.FITTING: pin.tag_at = XRERiserConnectors.fitted_tag(parts, pin, kind, exec_outs.find(index), exec_outs.size())
			if adapter or valued:
				var type := XREBlueprintGraph.OBJECT if adapter else -1
				if pin.mode != Mode.CONNECTOR: _add_token(pin, null if adapter else params.get(key), "" if adapter else key, shown, adapter or options.plugs, type)
				elif tagged: XRERiserConnectors.use_tag(pin)
				else: XRERiserConnectors.add_part(pin, null if adapter else params.get(key), "" if adapter else key, shown, type)
				if adapter:
					pin.socket.kind = XREBlueprintCanvas.MEMBER
					pin.socket.key = member
					pin.socket.type = XREBlueprintGraph.OBJECT
					pin.socket.value = shown
				else:
					pin.socket.kind = XREBlueprintCanvas.TOKEN
					pin.socket.key = key
					pin.socket.type = XREBlueprintTokens.color_type(params.get(key), key)
					pin.socket.port = index
					pin.socket.value = params.get(key)
				card.sockets.append(pin.socket)
			if pin.mode == Mode.BELT:
				pin.ring = _part(pin.root, _mesh(&"lock", 0.0), Color.WHITE, Vector3.ZERO)
				pin.ring.name = "Pinned"
			var at := index if input else inputs.size() + index
			card.ports[at] = pin.shape
			if input: card.input_types[index] = pin.type
			else: card.output_types[index] = pin.type
			parts.pins.append(pin)
	if _has_variable(block, options):
		var pin := _add_variable_pin(card, parts, graph, block, options)
		if pin.mode == Mode.LEG: legs_in.append(pin.index)
	if parts.legs and not options.connectors: _place_legs(parts, legs_in, legs_out)
	# A first lay of each belt, as Belt ports Fixed, and of each end with no wires; the canvas lays them to
	# the wires next.
	for side: int in 2:
		var on_side: Array[Pin] = []
		for pin: Pin in parts.pins:
			if pin.input == (side == 0) and pin.mode == Mode.BELT: on_side.append(pin)
		var angles := XRERiserBelts.lay(PackedFloat32Array(), PackedByteArray(), on_side.size(), true)
		for index: int in on_side.size():
			if not on_side[index].pinned: on_side[index].angle = angles[index]
		if options.connectors: _lay_free(parts, side == 0)
	for pin: Pin in parts.pins:
		if pin.mode != Mode.CONNECTOR: pose(card, parts, pin)
	if options.connectors:
		for side: int in 2: XRERiserConnectors.lay(card, parts, side == 0)


static func _has_variable(block: Dictionary, options: Options) -> bool:
	return options.variables and block.get("kind") in ["get_variable", "set_variable"]


## The Variable's pin of a Set or a shown Get, an input's on the upper belt, with Connectors on the top end,
## and its socket in its variable's colour. Its wire goes to the variable's box: a Set's into the pin on
## its lid, a Get's from its lower belt (the mockup's Door). It is not pinned by hand.
static func _add_variable_pin(card: XREBlueprintCanvas.Card, parts: Parts, graph: XREBlueprintGraph, block: Dictionary, options: Options) -> Pin:
	var variable := graph.find_variable(str((block.get("params", {}) as Dictionary).get("variable", "")))
	var pin := Pin.new()
	pin.input = true
	pin.index = -1
	pin.type = XREBlueprintGraph.port_type(XREBlueprintGraph.variable_type(variable)) if not variable.is_empty() else XREBlueprintGraph.VALUE
	pin.key = "var:variable"
	if options.connectors: pin.mode = Mode.CONNECTOR
	elif parts.legs: pin.mode = Mode.LEG
	pin.root = Node3D.new()
	pin.root.name = "Pin"
	pin.root.set_meta(PIN_META, true)
	card.node.add_child(pin.root)
	var color := XREBlueprintCanvas.type_color(pin.type)
	if options.connectors: XRERiserConnectors.add_connector(pin, color, options.shapes, false)
	else:
		_add_stem(pin, color, options.shapes)
		if pin.mode == Mode.BELT:
			pin.ring = _part(pin.root, _mesh(&"lock", 0.0), Color.WHITE, Vector3.ZERO)
			pin.ring.name = "Pinned"
	if not options.connectors: pin.flag = _add_flag(pin.root, "Variable")
	else:
		pin.flag = XRERiserConnectors.add_tag(pin.root, "Variable", "", color, true)
		pin.board = pin.flag.get_node(^"Board") as Node3D
	var socket := XREBlueprintCanvas.Socket.new()
	socket.kind = XREBlueprintCanvas.VARIABLE
	socket.key = "variable"
	socket.type = pin.type
	socket.port = -1
	socket.visual = pin.shape
	socket.base_scale = Vector3.ONE
	pin.socket = socket
	card.sockets.append(socket)
	parts.pins.append(pin)
	parts.variable = pin
	return pin


## Puts the Variable pin's socket at [param point], where its wire leaves it along [param direction], both
## in the node's axes.
static func seat_variable(pin: Pin, point: Vector3, direction: Vector3) -> void:
	pin.socket.center = point
	pin.socket.size = Vector3.ONE * VARIABLE_REACH
	pin.leaves = direction


## A pin's stem and shape: an execution's pipe and flange, else a stem and its type's shape.
static func _add_stem(pin: Pin, color: Color, shapes: bool) -> void:
	if pin.exec:
		pin.stem = XRERig.create_vr_mesh(_mesh(&"pipe", LEG), XREBlueprintCanvas.wire_material(PIPE_COLOR))
		pin.shape = XRERig.create_vr_mesh(_mesh(&"flange", 0.0), XREBlueprintCanvas.wire_material(PIPE_COLOR))
		pin.shape_radius = FLANGE_DEPTH * 0.5
	else:
		pin.stem = XRERig.create_vr_mesh(_mesh(&"stem", LEG), XREBlueprintCanvas.wire_material(color))
		pin.shape = XRERig.create_vr_mesh(port_mesh(pin.type, shapes), XREBlueprintCanvas.wire_material(color))
	pin.stem.name = "Stem"
	pin.shape.name = "Port"
	pin.root.add_child(pin.stem)
	pin.root.add_child(pin.shape)


## The places of the connectors of one end, [param input] the top one, with no wires.
static func _lay_free(parts: Parts, input: bool) -> void:
	var side: Array[Pin] = []
	var wanted := PackedVector2Array()
	var exec := PackedByteArray()
	var pinned := PackedByteArray()
	var spots := PackedVector2Array()
	for pin: Pin in parts.pins:
		if pin.input != input or pin.mode != Mode.CONNECTOR: continue
		side.append(pin)
		wanted.append(XRERiserEnds.FREE)
		exec.append(1 if pin.exec else 0)
		pinned.append(1 if pin.pinned else 0)
		spots.append(pin.spot)
	var places := XRERiserEnds.lay(wanted, exec, pinned, spots, parts.end_limit)
	for index: int in side.size(): side[index].spot = places[index]


## Where an execution port of a [param kind] block stands: the fittings' outputs on their pipes, the
## loop's Break on its left; else an end (Ends, or To neighbour till the canvas lays it), several outputs
## on one end side by side.
static func _place_exec(pin: Pin, parts: Parts, kind: String, name: String, exec_outs: Array[int], route: StringName) -> void:
	var order := exec_outs.find(pin.index)
	var count := exec_outs.size()
	if not pin.input and kind == "branch":
		pin.mode = Mode.FITTING
		var side := -1.0 if order == 0 else 1.0
		pin.place = Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(0, parts.bottom - TEE_DROP, 0))
		pin.rides = Vector2(1, 0)
		pin.stem_length = TEE_ARM
		return
	if not pin.input and kind in ["sequence", "switch"]:
		pin.mode = Mode.FITTING
		var x := (order - (count - 1) * 0.5) * COMB_STEP
		pin.place = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, parts.bottom - TEE_DROP, 0))
		pin.rides = Vector2(1, 0)
		pin.stem_length = COMB_LEG
		return
	if kind in ["for_each", "for_each_pair"] and (not pin.input and order == 0 or pin.input and name == "Break"):
		pin.mode = Mode.FITTING
		# Loop Body hangs down from the end of its arm; Break goes into the left face.
		var turn := Basis(Vector3.RIGHT, PI * 0.5) if not pin.input else Basis(Vector3.UP, -PI * 0.5)
		pin.place = Transform3D(turn, Vector3(parts.half.x + 0.035, parts.upper * 0.2, 0) if not pin.input else Vector3(-parts.half.x, 0.0, 0))
		pin.rides = Vector2(0, 0.2) if not pin.input else Vector2.ZERO
		pin.aside = -1.0 if pin.input else 1.0
		pin.stem_length = 0.03 if not pin.input else LEG
		return
	pin.mode = Mode.END
	pin.may_end = route == XREFeatureSettings.TO_NEIGHBOUR
	var ends := maxi(1, count - (1 if kind in ["for_each", "for_each_pair"] else 0))
	var at := order - (1 if kind in ["for_each", "for_each_pair"] else 0)
	pin.across = 0.0 if pin.input or ends <= 1 else (at - (ends - 1) * 0.5) * END_STEP


## A square with legs: inputs stand up from its top in a row, every other one longer; outputs hang down.
static func _place_legs(parts: Parts, ins: Array[int], outs: Array[int]) -> void:
	for pin: Pin in parts.pins:
		var row := ins if pin.input else outs
		var order := row.find(pin.index)
		var span := minf(SQUARE * 0.8, 0.02 * (row.size() - 1)) if pin.input else 0.03
		var x := 0.0 if row.size() <= 1 else -span * 0.5 + span * order / (row.size() - 1)
		pin.place = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 if pin.input else PI * 0.5), Vector3(x, parts.top if pin.input else parts.bottom, 0))
		pin.stem_length = LEG + (LEG_STEP if pin.input and order % 2 == 1 else 0.0)


## A label of a node: one-sided, as all of them, and sorted over the node's merged body ([constant OVER_BODY]).
static func _label(text: String, size: int) -> Label3D:
	var label := XREBlueprintCanvas.label(text, size)
	label.double_sided = false
	label.sorting_offset = OVER_BODY
	return label


## A port's name on a flag across its pin, readable from both sides.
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


## A value's token on the end of [param pin], as a card's (the author, 2026-11-30, in place of the mockup's
## block): [param value] of [param key] shown as [param shown], a plug with [param plug] else a puck, in the
## colour of [param type] or the value's. It stands upright along the pin, its face on both sides, as the
## flag's: readable from either side of the pin. Gives the pin its socket, which the caller fills.
static func _add_token(pin: Pin, value: Variant, key: String, shown: String, plug: bool, type: int = -1) -> void:
	var width := XREBlueprintTokens.width(shown)
	# Centred on the pin: a plug of a card lies in front of its origin, the card's face.
	var token := XREBlueprintCanvas.make_token(value, key, width, plug, false, false, type, shown, true)
	token.name = "Value"
	pin.root.add_child(token)
	pin.cube = token
	pin.cube_width = width
	pin.plug = plug
	pin.token_left = -XREBlueprintCanvas.PLUG_GAP - width * 0.5 if plug else 0.0
	# All but its body (the first part) again on its back, turned about its middle.
	var back := Transform3D(Basis(Vector3.UP, PI), Vector3(pin.token_left * 2.0, 0, 0))
	var front := token.get_meta(&"text") as Label3D
	for part: Node in token.get_children().slice(1):
		var copy := part.duplicate() as Node3D
		copy.transform = back * (part as Node3D).transform
		token.add_child(copy)
		if part == front: front.set_meta(&"back", copy)
	for part: Node in token.get_children():
		if part is Label3D: (part as Label3D).double_sided = false
	pin.socket = XREBlueprintCanvas.Socket.new()
	pin.socket.visual = token
	pin.socket.base_scale = token.scale
	pin.socket.text = token.get_meta(&"text") as Label3D


## Lays [param pin] of [param card] as its fields say — on its belt at its angle, the pin out from where it
## leaves the collar; on its end; where its fitting or leg is; a connector with its whole end — and gives
## the card its port's point and direction. True if it moved.
static func pose(card: XREBlueprintCanvas.Card, parts: Parts, pin: Pin) -> bool:
	if pin.mode == Mode.CONNECTOR: return XRERiserConnectors.lay(card, parts, pin.input)
	var place: Transform3D
	var start := 0.0
	var length := pin.stem_length
	match pin.mode:
		Mode.BELT:
			place = Transform3D(Basis(Vector3.UP, pin.angle), Vector3(0, parts.upper if pin.input else parts.lower, 0))
			start = XRERiserBelts.surface(parts.half, pin.angle)
		Mode.END:
			place = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 if pin.input else PI * 0.5), Vector3(pin.across, parts.top if pin.input else parts.bottom, 0))
			length = PIPE_STUB
		_:
			place = pin.place
	var along := Basis(Vector3.RIGHT, PI * 0.5)
	var stem_place := Transform3D(along.scaled(Vector3(1, length / LEG, 1)), Vector3(0, 0, start + length * 0.5))
	var shape_at := start + length + pin.shape_radius * 0.55
	var moved := not place.is_equal_approx(pin.root.transform) or not stem_place.is_equal_approx(pin.stem.transform)
	pin.root.transform = place
	pin.stem.transform = stem_place
	pin.shape.transform = Transform3D(along, Vector3(0, 0, shape_at))
	# Upright and across a leg or an end, as on a belt; facing the node's front and back.
	var upright := place.basis.inverse() if pin.mode in [Mode.LEG, Mode.END] else Basis.IDENTITY
	if pin.flag != null:
		pin.flag.visible = pin.mode != Mode.END
		match pin.mode:
			Mode.BELT:
				var lift := COLLAR * 0.5 + FLAG_HEIGHT * 0.5 + FLAG_GAP
				pin.flag.transform = Transform3D(Basis.IDENTITY, Vector3(0, lift if pin.input else -lift, start + LEG * 0.5))
			Mode.FITTING:
				if parts.connectors: pin.flag.transform = place.affine_inverse() * Transform3D(Basis.IDENTITY, pin.tag_at)
				else: pin.flag.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -FLAG_HEIGHT, length * 0.6))
			Mode.LEG:
				var width := XREBlueprintCanvas.text_width(pin.flag.get_child(1).get("text") as String, FLAG_SIZE) * 0.5 + 0.014
				pin.flag.transform = Transform3D(upright, place.affine_inverse() * (place * Vector3(0, 0, length * 0.5) + Vector3(width, 0, 0)))
	if pin.cube != null:
		# Along the pin, its plug's cap on the pin's end, a puck past it; on a leg upright in the node's axes,
		# reaching right.
		var height := TOKEN_PLUG if pin.plug else XREBlueprintTokens.HEIGHT
		var turn := upright if pin.mode == Mode.LEG else TOKEN_TURN
		var reach := shape_at if pin.plug else shape_at + pin.shape_radius + VALUE_GAP * 0.5
		if pin.mode == Mode.LEG: reach += height * 0.5
		elif not pin.plug: reach += pin.cube_width * 0.5
		pin.cube.transform = Transform3D(turn, Vector3(0, 0, reach))
		var middle := place * (pin.cube.transform * Vector3(pin.token_left, 0, 0))
		# Where an adapter's wire to its object leaves: its far end, in the node's space (D-059).
		if pin.socket != null and pin.socket.kind == XREBlueprintCanvas.MEMBER:
			pin.cube.set_meta(&"adapter_end", place * (pin.cube.transform * Vector3(pin.token_left - pin.cube_width * 0.5, 0, 0)))
		if pin.socket != null:
			# The bounds of the token as it lies, in the node's space: a box about it any way a pin turned it
			# took its neighbour's ray.
			var span := Vector3(pin.cube_width + (XREBlueprintCanvas.PLUG_GAP if pin.plug else 0.0), height + 0.004, XREBlueprintCanvas.PLUG_DEPTH + 0.004)
			var to_node := place * pin.cube.transform
			var bounds := AABB(middle, Vector3.ZERO)
			for corner: int in 8:
				var sign := Vector3(1 if corner & 1 else -1, 1 if corner & 2 else -1, 1 if corner & 4 else -1)
				bounds = bounds.expand(to_node * (Vector3(pin.token_left, 0, 0) + span * sign * 0.5))
			pin.socket.center = bounds.get_center()
			pin.socket.size = bounds.size
	if pin.ring != null:
		pin.ring.visible = pin.pinned and pin.mode == Mode.BELT
		pin.ring.transform = Transform3D(along, Vector3(0, 0, start + 0.004))
	var point := place * Vector3(0, 0, shape_at)
	var direction := place.basis * Vector3.BACK
	if pin.index < 0:
		seat_variable(pin, point, direction)
		if moved: card.reach_known = false
		return moved
	var index := pin.index if pin.input else card.inputs.size() + pin.index
	if pin.input: card.inputs[pin.index] = point
	else: card.outputs[pin.index] = point
	card.directions[index] = direction
	if moved: card.reach_known = false
	return moved


## The shared mesh of a port of [param type]: its shape with [param shapes] (Port shapes On), else a ball;
## [param radius] if not a pin's.
static func port_mesh(type: int, shapes: bool, radius: float = 0.0) -> Mesh:
	return _mesh(port_shape(type) if shapes else &"sphere", radius)


## The shared cylinder along Y, centred, [param top] and [param bottom] its radii.
static func cylinder(top: float, bottom: float, height: float) -> Mesh:
	var key := [&"cylinder", top, bottom, height]
	if _meshes.has(key): return _meshes[key]
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 20 if maxf(top, bottom) > 0.003 else 8
	mesh.rings = 1
	_meshes[key] = mesh
	return mesh


## The shared flat ring about Y, [param radius] to its tube's middle, [param tube] thick each way.
static func torus(radius: float, tube: float) -> Mesh:
	var key := [&"torus", radius, tube]
	if _meshes.has(key): return _meshes[key]
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - tube
	mesh.outer_radius = radius + tube
	mesh.rings = 20
	mesh.ring_segments = 6
	_meshes[key] = mesh
	return mesh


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


## The shared mesh of a part [param kind] ([param length] for a stem, a rod, a bar; a disc's or a knot's radius;
## a port shape's, 0 a pin's): along Y, centred.
static func _mesh(kind: StringName, length: float) -> Mesh:
	var key := [kind, length]
	if _meshes.has(key): return _meshes[key]
	var mesh: Mesh
	var r := length if length > 0.0 else SHAPE_RADIUS
	match kind:
		&"stem", &"pipe", &"rod", &"bar":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = {&"stem": STEM_RADIUS, &"pipe": PIPE_RADIUS, &"rod": 0.003, &"bar": 0.0035}[kind]
			cylinder.bottom_radius = cylinder.top_radius
			cylinder.height = length
			cylinder.radial_segments = 8 if kind == &"stem" else 12
			cylinder.rings = 1
			mesh = cylinder
		&"flange", &"disc":
			var disc := CylinderMesh.new()
			disc.top_radius = FLANGE_RADIUS if kind == &"flange" else length
			disc.bottom_radius = disc.top_radius
			disc.height = FLANGE_DEPTH if kind == &"flange" else 0.008
			disc.radial_segments = 24
			disc.rings = 1
			mesh = disc
		&"knot":
			var knot := SphereMesh.new()
			knot.radius = length
			knot.height = length * 2.0
			knot.radial_segments = 12
			knot.rings = 6
			mesh = knot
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
		&"lock":
			var lock := TorusMesh.new()
			lock.inner_radius = 0.0037
			lock.outer_radius = 0.0073
			lock.rings = 16
			lock.ring_segments = 6
			mesh = lock
		&"ring":
			var torus := TorusMesh.new()
			torus.inner_radius = r * 0.45
			torus.outer_radius = r
			torus.rings = 12
			torus.ring_segments = 6
			mesh = torus
		&"return":
			mesh = _half_ring(length, LOOP_TUBE)
		&"octahedron":
			mesh = _solid([Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, r, 0), Vector3(0, -r, 0), Vector3(0, 0, r), Vector3(0, 0, -r)],
					[0, 2, 4, 2, 1, 4, 1, 3, 4, 3, 0, 4, 2, 0, 5, 1, 2, 5, 3, 1, 5, 0, 3, 5])
		&"tetrahedron":
			var s := r * 1.25 / sqrt(3.0)
			mesh = _solid([Vector3(s, s, s), Vector3(-s, -s, s), Vector3(-s, s, -s), Vector3(s, -s, -s)], [0, 1, 2, 0, 3, 1, 0, 2, 3, 1, 3, 2])
	_meshes[key] = mesh
	return mesh


## The upper half of a ring about Z, [param radius] to its tube's middle, the tube's radius [param tube], its
## ends open: [TorusMesh] has no arc.
static func _half_ring(radius: float, tube: float) -> ArrayMesh:
	const STEPS := 16
	const SIDES := 8
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for step: int in STEPS:
		for side: int in SIDES:
			# The four corners of a quad, round the arc then round the tube.
			var points: Array[Vector3] = []
			var faces: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var turn := PI * (step + corner.x) / STEPS
				var around := TAU * (side + corner.y) / SIDES
				var radial := Vector3(cos(turn), sin(turn), 0)
				var normal := radial * cos(around) + Vector3.BACK * sin(around)
				points.append(radial * radius + normal * tube)
				faces.append(normal)
			# Clockwise seen from outside, as Godot's front faces are.
			for corner: int in [0, 2, 1, 1, 2, 3]:
				vertices.append(points[corner])
				normals.append(faces[corner])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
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


## One mesh of a prism's four upright edges, [param size] apart along x and z and [param band] tall.
static func _edges(size: Vector2, band: float) -> Mesh:
	var key := [&"edges", size, band]
	if _meshes.has(key): return _meshes[key]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = Vector3(EDGE, band, EDGE)
	var out := size * 0.5 - Vector2.ONE * EDGE * 0.4
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		surface.append_from(box, 0, Transform3D(Basis.IDENTITY, Vector3(corner.x * out.x, 0, corner.y * out.y)))
	var mesh := surface.commit()
	_meshes[key] = mesh
	return mesh


## One mesh of square quads [param size] across at [param places], facing +Z of each, textured whole.
static func quads(places: Array[Transform3D], size: float) -> ArrayMesh:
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
