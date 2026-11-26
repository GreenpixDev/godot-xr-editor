extends SceneTree
## Graph space Riser (docs/graph_3d_riser.md): its setting's values, the places each space keeps, the
## nodes' build, the belts' draw.io rule, the columns' layout, a move and its undo. Headless; the graph is
## the door's (benchmarks/blueprint_door.tres), opened as a document of its own and never saved.

var _checks := 0
var _failures := 0
var _canvas: XREBlueprintCanvas


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("test_blueprint_riser: FAILED " + message)


func _cards() -> Array:
	return _canvas.get("_cards") as Array


func _card(id: int) -> XREBlueprintCanvas.Card:
	for card: XREBlueprintCanvas.Card in _cards():
		if card.id == id: return card
	return null


func _run() -> void:
	_test_setting()
	_test_belts()
	_test_spaces_field()
	var doc := XREBlueprintDocument.new()
	_check(doc.open_graph("res://benchmarks/blueprint_door.tres"), "the door's graph opens")
	_canvas = XREBlueprintCanvas.new()
	root.add_child(_canvas)
	_test_cards(doc)
	_test_riser(doc)
	_test_move(doc)
	_test_variants(doc)
	_test_back_to_cards(doc)
	_canvas.queue_free()
	print("test_blueprint_riser: %d of %d checks failed" % [_failures, _checks])
	quit(1 if _failures > 0 else 0)


## Graph space: Cards first, the default; Riser the other value.
func _test_setting() -> void:
	_check(XREFeatureSettings.get_values(XREFeatureSettings.GRAPH_SPACE) == [XREFeatureSettings.CARDS, XREFeatureSettings.RISER],
			"Graph space is Cards or Riser")
	_check(XREFeatureSettings.get_default(XREFeatureSettings.GRAPH_SPACE) == XREFeatureSettings.CARDS, "Cards is the default")
	var features := XREFeatureSettings.new()
	_check(features.set_value(XREFeatureSettings.GRAPH_SPACE, XREFeatureSettings.RISER, false)
			and features.get_value(XREFeatureSettings.GRAPH_SPACE) == XREFeatureSettings.RISER, "Riser can be picked")


## The draw.io rule of a belt (item 3): towards the wire, apart by 50°, a pinned port stays, the free in a gap.
func _test_belts() -> void:
	var free := XRERiserBelts.FREE
	var one := XRERiserBelts.lay(PackedFloat32Array([0.3]), PackedByteArray([0]), 1)
	_check(is_equal_approx(one[0], 0.3), "a port turns to its wire")
	var two := XRERiserBelts.lay(PackedFloat32Array([0.0, 0.0]), PackedByteArray([0, 0]), 2)
	_check(absf(angle_difference(two[0], two[1])) >= XRERiserBelts.LEAST - 0.001 and is_zero_approx(two[0] + two[1]),
			"two ports to one neighbour part symmetrically to 50°")
	var held := XRERiserBelts.lay(PackedFloat32Array([0.0, 0.1]), PackedByteArray([1, 0]), 2)
	_check(is_zero_approx(held[0]) and held[1] >= XRERiserBelts.LEAST - 0.001, "a pinned port stays, the floating one moves off it")
	var corner := XRERiserBelts.lay(PackedFloat32Array([free]), PackedByteArray(), 1)
	_check(is_equal_approx(corner[0], PI * 0.25), "a lone port without a wire stands on a corner")
	var gap := XRERiserBelts.lay(PackedFloat32Array([0.0, free]), PackedByteArray(), 2)
	_check(absf(angle_difference(gap[0], gap[1])) > PI * 0.5, "a port without a wire goes into the widest gap")
	var eight := PackedFloat32Array()
	eight.resize(8)
	eight.fill(0.0)
	var crowd := XRERiserBelts.lay(eight, PackedByteArray(), 8)
	var least := TAU
	for first: int in 8:
		for second: int in range(first + 1, 8): least = minf(least, absf(angle_difference(crowd[first], crowd[second])))
	_check(least >= TAU / 8.0 - 0.01, "eight ports keep 45° between them: %.1f°" % rad_to_deg(least))
	var fixed := XRERiserBelts.lay(PackedFloat32Array([1.0, 1.0, 1.0]), PackedByteArray(), 3, true)
	_check(is_zero_approx(fixed[0]) and is_equal_approx(fixed[1], PI * 0.5) and is_equal_approx(fixed[2], PI), "Fixed: in order, 90° apart")
	_check(is_equal_approx(XRERiserBelts.surface(Vector2(0.05, 0.05), 0.0), 0.05)
			and is_equal_approx(XRERiserBelts.surface(Vector2(0.05, 0.05), PI * 0.25), 0.05 * sqrt(2.0)), "a pin leaves the collar's square at its surface")


## The places of the other spaces: checked, left out of the structure.
func _test_spaces_field() -> void:
	_check(XREBlueprintGraph.valid_spaces({"riser": {"position": Vector3.ONE, "yaw": 0.5, "pins": {"in:A": 90.0}}}), "a full place is valid")
	_check(not XREBlueprintGraph.valid_spaces({"riser": {"position": Vector2.ONE}}), "a place in 2D is refused")
	_check(not XREBlueprintGraph.valid_spaces({"riser": {"pins": {"in:A": "left"}}}), "a pin's angle is a number")
	_check(not XREBlueprintGraph.valid_spaces([]), "the places are a dictionary")
	var graph := XREBlueprintGraph.new()
	graph.nodes = [XREBlueprintGraph.make_node(1, "ready", Vector2.ZERO)]
	var before := graph.structure_key()
	XREBlueprintGraph.set_space_value(graph.nodes[0], XREBlueprintGraph.RISER_SPACE, "position", Vector3(1, 2, 3))
	_check(graph.structure_key() == before, "a Riser place is placement, not structure")
	_check(XREBlueprintGraph.space_place(graph.nodes[0], XREBlueprintGraph.RISER_SPACE)["position"] == Vector3(1, 2, 3), "the place is kept")
	graph.nodes[0][XREBlueprintGraph.VR_SPACES] = "riser"
	_check(graph.validate().size() > 0, "a broken place fails the graph's check")


## Cards: as before, no Riser parts at all.
func _test_cards(doc: XREBlueprintDocument) -> void:
	_check(_canvas.get_space() == XREFeatureSettings.CARDS and not _canvas.riser(), "a canvas starts in Cards")
	_canvas.center_graph(doc.graph)
	_canvas.rebuild(doc.graph)
	var none := true
	for card: XREBlueprintCanvas.Card in _cards():
		if card.riser != null or not card.directions.is_empty(): none = false
	_check(none and not _cards().is_empty(), "cards have no pins and leave their wires by their sides")


## Riser: solid nodes at the layout's places, pins to their neighbours, nothing turning to the head.
func _test_riser(doc: XREBlueprintDocument) -> void:
	var positions: Dictionary[int, Vector2] = {}
	for block: Dictionary in doc.graph.nodes: positions[int(block["id"])] = block["position"]
	_check(_canvas.set_space(XREFeatureSettings.RISER) and _canvas.riser(), "the canvas switches to Riser")
	_check(not _canvas.set_space(XREFeatureSettings.RISER), "switching to the same space changes nothing")
	_canvas.rebuild(doc.graph)
	var solid := true
	for card: XREBlueprintCanvas.Card in _cards():
		if card.riser == null or card.frame == null or card.directions.size() != card.ports.size(): solid = false
	_check(solid and not _cards().is_empty(), "every node is a Riser node with a direction for each port")
	var same := true
	for block: Dictionary in doc.graph.nodes:
		if block["position"] != positions[int(block["id"])] or block.has(XREBlueprintGraph.VR_SPACES): same = false
	_check(same, "showing Riser writes nothing: the cards' places are as they were")
	# Time runs down: an execution wire goes from a node to one below it.
	var down := true
	var execs := 0
	for edge: Dictionary in doc.graph.edges:
		var from := _card(int(edge["from"]))
		var to := _card(int(edge["to"]))
		if from == null or to == null or from.output_types[int(edge["from_port"])] != XREBlueprintGraph.EXEC: continue
		execs += 1
		if to.node.position.y >= from.node.position.y: down = false
	_check(execs > 0 and down, "the columns run down: every execution wire goes to a lower node (%d)" % execs)
	# A pin turns to its wire: a data output's pin points at the node it feeds, horizontally, when that
	# node is beside it (one straight below pulls it nowhere: it stands on a corner).
	var turned := 0
	var aside := 0
	for edge: Dictionary in doc.graph.edges:
		var from := _card(int(edge["from"]))
		var to := _card(int(edge["to"]))
		if from == null or to == null or from.output_types[int(edge["from_port"])] == XREBlueprintGraph.EXEC: continue
		var toward := to.node.position - from.node.position
		toward.y = 0.0
		if toward.length() < 0.01: continue
		aside += 1
		var direction := _canvas.port_direction(from.id, false, int(edge["from_port"]))
		if direction.dot(toward.normalized()) > 0.9 and absf(direction.y) < 0.001: turned += 1
	_check(aside > 0 and turned == aside, "a data output's pin points at the node beside it its wire goes to: %d of %d" % [turned, aside])
	var event := _card(int(doc.graph.nodes[0]["id"]))
	_canvas.face_user(event.node.global_position + Vector3(1.5, 0.2, 0.3))
	_check(event.node.basis.is_equal_approx(Basis.IDENTITY), "a Riser node doesn't turn to the head")
	_check(_canvas.turns_on_grab(event.id) == false, "nor does a grab turn it")
	# Merged whole, whatever Graph drawing and Graph text ask: few meshes a node.
	_check(_canvas.merged_count(event.id) > 0 and _canvas.merged_count(event.id) <= 4, "a Riser node is merged: %d meshes" % _canvas.merged_count(event.id))
	# Picked by its prism, its port by its pin's end.
	var through := _canvas.to_global(event.node.position + Vector3(0, 0, 0.5))
	_check(_canvas.intersect_ray(through, Vector3.FORWARD, 1.0) >= 0 and _canvas.get_hit_id() == event.id, "the ray picks the prism from any side")
	var side := _canvas.to_global(event.node.position + Vector3(0.5, 0, 0))
	_check(_canvas.intersect_ray(side, Vector3.LEFT, 1.0) >= 0 and _canvas.get_hit_id() == event.id, "and from its side")
	var port := _canvas.port_position(event.id, 0, false)
	var out := _canvas.port_direction(event.id, false, 0)
	var across := out.cross(Vector3.UP) if absf(out.y) < 0.9 else Vector3.RIGHT
	_canvas.intersect_ray(_canvas.to_global(port + across.normalized() * 0.2), -across.normalized(), 0.4)
	_check(_canvas.get_hit_id() == event.id and _canvas.get_hit_port() == 0 and not _canvas.get_hit_input(),
			"a pin's end picks its port: hit %d port %d input %s wire %d at %s out %s" % [_canvas.get_hit_id(), _canvas.get_hit_port(), _canvas.get_hit_input(), _canvas.get_hit_wire(), port, out])


## A move: the Riser place alone is written, the first one keeps the layout, undo takes it back.
func _test_move(doc: XREBlueprintDocument) -> void:
	var event := _card(int(doc.graph.nodes[0]["id"]))
	var start := event.node.position
	var cards_before: Array[Vector2] = []
	for block: Dictionary in doc.graph.nodes: cards_before.append(block["position"])
	_canvas.preview_move(event.id, start + Vector3(0.2, 0, 0))
	_check(_canvas.commit_move(doc, event.id), "a Riser move commits")
	var moved := XREBlueprintGraph.space_place(doc.graph.find_node(event.id), XREBlueprintGraph.RISER_SPACE)
	_check(moved.get("position") is Vector3 and (moved["position"] as Vector3).is_equal_approx(start + Vector3(0.2, 0, 0)), "it keeps its Riser place")
	var all_placed := true
	var cards_same := true
	for index: int in doc.graph.nodes.size():
		var block: Dictionary = doc.graph.nodes[index]
		if _card(int(block["id"])) != null and not XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE).get("position") is Vector3: all_placed = false
		if block["position"] != cards_before[index]: cards_same = false
	_check(all_placed, "the first move keeps the layout of the others")
	_check(cards_same, "a Riser move changes no card's place")
	_check(_canvas.sync_placement(doc.graph) and _card(event.id).node.position.is_equal_approx(start + Vector3(0.2, 0, 0)), "the canvas shows the place without a rebuild")
	doc.undo()
	_check(not doc.graph.find_node(event.id).has(XREBlueprintGraph.VR_SPACES), "undo takes the move back as one step")
	_canvas.sync_placement(doc.graph)
	_check(_card(event.id).node.position.is_equal_approx(start), "and the node goes back to its layout's place")


## The first block of [param kind] in [param doc]'s graph, or an empty one.
func _block(doc: XREBlueprintDocument, kind: String) -> Dictionary:
	for block: Dictionary in doc.graph.nodes:
		if block.get("kind") == kind and _card(int(block["id"])) != null: return block
	return {}


func _modes(belts: StringName, route: StringName, layout: StringName, names: StringName, pure: StringName, doc: XREBlueprintDocument) -> void:
	_canvas.set_riser_modes(belts, route, layout, names, pure)
	_canvas.rebuild(doc.graph)


## Riser's variants (item 8): each value of Belt ports, Pipe route, Riser layout, Node names and Pure shape,
## and the fittings of the catalogue (item 4).
func _test_variants(doc: XREBlueprintDocument) -> void:
	var s := XREFeatureSettings
	_check(_canvas.get_riser_modes() == [s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR], "the canvas starts with the first values")
	_check(not _canvas.set_riser_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR), "the same values change nothing")
	_canvas.rebuild(doc.graph)
	# Fittings: Branch's outputs leave its tee sideways, True left, False right.
	var branch := _card(int(_block(doc, "branch").get("id", -1)))
	_check(branch != null and _canvas.port_direction(branch.id, false, 0).is_equal_approx(Vector3.LEFT)
			and _canvas.port_direction(branch.id, false, 1).is_equal_approx(Vector3.RIGHT), "Branch's tee: True left, False right")
	var event := _card(int(_block(doc, "signal").get("id", -1)))
	_check(event != null and event.node.find_children("", "MeshInstance3D", true, false).size() > 0 and event.riser.pins.size() > 0, "an event is built with its tap")
	# Belt ports Fixed: a belt's pins in order, 90° apart.
	_modes(s.FIXED, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)
	var fixed := true
	for card: XREBlueprintCanvas.Card in _cards():
		var angles: Array[float] = []
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			if pin.input and pin.mode == XREBlueprintRiser.Mode.BELT: angles.append(pin.angle)
		for index: int in angles.size():
			if not is_equal_approx(wrapf(angles[index] - index * TAU / maxi(4, angles.size()), -PI, PI), 0.0): fixed = false
	_check(fixed, "Fixed: every belt's pins stand in order, 90° apart")
	# Pipe route Ends, curved: every execution port on an end, the pipe in at the top and out at the bottom.
	_modes(s.DRAW_IO, s.ENDS_CURVED, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)
	var ends := true
	for card: XREBlueprintCanvas.Card in _cards():
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			if pin.exec and pin.mode == XREBlueprintRiser.Mode.BELT: ends = false
	var set_card := _card(int(_block(doc, "set_variable").get("id", -1)))
	_check(ends and set_card != null and _canvas.port_direction(set_card.id, true, 0).is_equal_approx(Vector3.UP), "Ends: execution in on the top, out at the bottom")
	# Pipe route Ends, elbows: a pipe to a node beside runs through elbows.
	_modes(s.DRAW_IO, s.ENDS_ELBOWS, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)
	_canvas.update_wires()
	var elbowed := 0
	for index: int in doc.graph.edges.size():
		var from := _card(int(doc.graph.edges[index]["from"]))
		if from != null and from.output_types[int(doc.graph.edges[index]["from_port"])] == XREBlueprintGraph.EXEC and _canvas.bend_count(index) >= 2: elbowed += 1
	_check(elbowed > 0, "Elbows: execution pipes bend in elbows (%d)" % elbowed)
	# Riser layout Cards: where the cards are; with Ends it is Columns.
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.CARDS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)
	var first: Dictionary = doc.graph.nodes[0]
	_check(_card(int(first["id"])).node.position.is_equal_approx(_canvas.position_from_block(first)), "Cards: a node stands where its card is")
	_modes(s.DRAW_IO, s.ENDS_CURVED, s.CARDS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)
	_check(not _card(int(first["id"])).node.position.is_equal_approx(_canvas.position_from_block(first)), "Cards with Ends lays out as Columns")
	# Riser layout Spiral: round the head, each node turned to the middle.
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.SPIRAL, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)
	var spiral := _card(int(first["id"]))
	var head := _canvas.to_local(_canvas.get("_head_position") as Vector3)
	var from_head := spiral.node.position - head
	_check(absf(Vector2(from_head.x, from_head.z).length() - XRERiserLayout.SPIRAL_RADIUS) < 0.01 and not is_zero_approx(spiral.yaw), "Spiral: on the circle round the head, turned")
	# Node names.
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON, s.DIE_AND_SENSOR, doc)
	_check(_names_shown(set_card_of(doc)) == 0 and _icon_of(set_card_of(doc)) != null, "Icon: the icon alone on the faces")
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.NAME, s.DIE_AND_SENSOR, doc)
	_check(_names_shown(set_card_of(doc)) == 4, "Name: the name on all four faces")
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.NAME_ON_AIM, s.DIE_AND_SENSOR, doc)
	var aimed := set_card_of(doc)
	_check(_names_shown(aimed) == 0, "Name on aim: no name till the ray is on it")
	_check(XREBlueprintRiser.aim(aimed.riser, true) and _names_shown(aimed) == 4 and not aimed.riser.icon.visible, "under the ray the name takes the icon's place")
	_check(XREBlueprintRiser.aim(aimed.riser, false) and _names_shown(aimed) == 0, "and gives it back")
	# Pure shape Square with legs: a pure node's inputs stand up, its result hangs down.
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.SQUARE_WITH_LEGS, doc)
	var pure: XREBlueprintCanvas.Card = null
	for card: XREBlueprintCanvas.Card in _cards():
		if card.riser.pure and card.riser.legs: pure = card
	_check(pure != null and _canvas.port_direction(pure.id, false, 0).is_equal_approx(Vector3.DOWN), "Square with legs: the result is a leg down")
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)


func set_card_of(doc: XREBlueprintDocument) -> XREBlueprintCanvas.Card:
	return _card(int(_block(doc, "set_variable").get("id", -1)))


func _names_shown(card: XREBlueprintCanvas.Card) -> int:
	var count := 0
	for label: Label3D in card.riser.faces:
		if label.visible: count += 1
	return count


func _icon_of(card: XREBlueprintCanvas.Card) -> Node:
	return card.riser.icon


## Back to Cards: the cards where they were.
func _test_back_to_cards(doc: XREBlueprintDocument) -> void:
	_check(_canvas.set_space(XREFeatureSettings.CARDS), "the canvas switches back to Cards")
	_canvas.rebuild(doc.graph)
	var card := _card(int(doc.graph.nodes[0]["id"]))
	_check(card.riser == null and card.node.position.is_equal_approx(_canvas.position_from_block(doc.graph.nodes[0])), "a card stands at its card's place again")
