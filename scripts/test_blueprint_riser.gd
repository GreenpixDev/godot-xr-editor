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
	_test_ends()
	_test_spaces_field()
	var doc := XREBlueprintDocument.new()
	_check(doc.open_graph("res://benchmarks/blueprint_door.tres"), "the door's graph opens")
	_canvas = XREBlueprintCanvas.new()
	root.add_child(_canvas)
	# The settings' defaults, as the editor gives them: values on pins (Plugs).
	var s := XREFeatureSettings
	_canvas.set_parameter_modes(s.get_default(s.VALUE_INPUT), s.get_default(s.TARGET_INPUT), s.get_default(s.ANIMATION_WAIT), s.get_default(s.VARIABLE_INPUT))
	_test_cards(doc)
	_test_riser(doc)
	_test_parts(doc)
	_test_variable_pins(doc)
	_test_move(doc)
	_test_variants(doc)
	_test_gestures(doc)
	_test_held_wires(doc)
	_test_bends(doc)
	_test_buttons(doc)
	_test_turn_grid(doc)
	_test_levels(doc)
	_test_copies(doc)
	_test_names()
	_test_stretch(doc)
	_test_back_to_cards(doc)
	_test_connectors()
	_test_boxes_aside()
	_test_loop_sign()
	_test_stretched_as_new()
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
	var oblong := XRERiserBelts.lay(PackedFloat32Array([free]), PackedByteArray(), 1, false, Vector2(0.09, 0.045))
	_check(is_equal_approx(oblong[0], atan2(0.09, 0.045)), "on a node stretched apart, on its rectangle's corner: %.1f°" % rad_to_deg(oblong[0]))
	_check(is_equal_approx(XRERiserBelts.corner_angle(5, Vector2.ONE), TAU + PI * 0.75) and is_equal_approx(XRERiserBelts.corner_angle(-1, Vector2.ONE), -PI * 0.25),
			"a square's corners stay 90° apart from 45°")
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


## Riser ports (D-186): its values, what each needs, and where the connectors of one end stand
## (XRERiserEnds, the mockup's rule).
func _test_ends() -> void:
	var s := XREFeatureSettings
	_check(s.get_values(s.RISER_PORTS) == [s.BELTS, s.CONNECTORS] and s.get_default(s.RISER_PORTS) == s.BELTS, "Riser ports: Belts, the default, or Connectors")
	_check(s.get_values(s.PORT_VALUE) == [s.PARTS_AND_TAGS, s.TAGS_ONLY] and s.get_values(s.PARTS_BEHIND) == [s.FLUSH, s.LONG_NECKS], "Port value and Parts behind")
	var needs := s.DEFINITIONS[s.PARTS_BEHIND]["requires"] as Dictionary
	_check(needs.get(s.RISER_PORTS) == [s.CONNECTORS] and needs.get(s.PORT_VALUE) == [s.PARTS_AND_TAGS], "Parts behind acts with Connectors and their parts")
	var holds: Array[int] = []
	for width: float in [XREBlueprintRiser.WIDTH, XREBlueprintRiser.DIE, XREBlueprintRiser.SENSOR, XREBlueprintRiser.SQUARE, XREBlueprintRiser.VALUE_NODE.x, XRERiserEnds.GROWN]:
		holds.append(XRERiserEnds.capacity(width))
	_check(holds == [16, 5, 5, 5, 1, 9], "an end holds as many connectors as the mockup's table: %s" % str(holds))
	var lim := XRERiserEnds.limit(XREBlueprintRiser.WIDTH)
	var free := XRERiserEnds.FREE
	var alone := XRERiserEnds.lay(PackedVector2Array([free]), PackedByteArray([0]), PackedByteArray([0]), PackedVector2Array([Vector2.ZERO]), Vector2.ONE * lim)
	_check(alone[0] == Vector2.ZERO, "one connector without a wire takes the middle")
	var three := _ends([free, free, free], [1, 0, 0], lim)
	_check(three[0] == Vector2.ZERO and three[1].is_equal_approx(Vector2(-0.027, 0.027)) and three[2].is_equal_approx(Vector2(0.027, 0.027)),
			"the execution in the middle, the others on the corners: %s" % str(three))
	var aside := _ends([Vector2(0.3, 0.0)], [0], lim)
	_check(aside[0].is_equal_approx(Vector2(lim, 0)), "a wired one pulls to the rim towards a far neighbour: %s" % aside[0])
	var halfway := _ends([Vector2(0.0, 0.08)], [0], lim)
	_check(halfway[0].is_equal_approx(Vector2(0, lim * 0.5)), "a nearer neighbour pulls it less: %s" % halfway[0])
	var under := _ends([Vector2(0.01, 0.0)], [1], lim)
	_check(under[0] == Vector2.ZERO, "an execution wired from right above or below stays in the middle")
	var held := XRERiserEnds.lay(PackedVector2Array([free, Vector2(0.3, 0.0)]), PackedByteArray([0, 0]), PackedByteArray([1, 0]),
			PackedVector2Array([Vector2(lim, 0), Vector2.ZERO]), Vector2.ONE * lim)
	_check(held[0].is_equal_approx(Vector2(lim, 0)) and held[1].distance_to(held[0]) >= XRERiserEnds.MIN_APART - 0.0002,
			"a pinned connector stays, the one pulled there moves off it: %s" % str(held))
	var pair := _ends([Vector2(0.3, 0.0), Vector2(0.3, 0.0)], [1, 0], lim)
	_check(pair[1].distance_to(Vector2(lim, 0)) < 0.00001 and pair[0].distance_to(Vector2(lim - XRERiserEnds.MIN_APART, 0)) < 0.00001,
			"two pulled to one place of the rim: one stays on it, the other 23.5 mm inward: %s" % str(pair))
	var eight: Array = []
	eight.resize(8)
	eight.fill(Vector2(0.3, 0.3))
	var crowd := _ends(eight, [0, 0, 0, 0, 0, 0, 0, 0], lim)
	_check(_least_apart(crowd) >= XRERiserEnds.MIN_APART - 0.001 and _within(crowd, lim), "eight pulled one way part to 23.5 mm and stay on the end: %.1f mm" % (_least_apart(crowd) * 1000.0))
	var five := _ends([free, free, free, free, free], [0, 0, 0, 0, 0], XRERiserEnds.limit(XREBlueprintRiser.DIE))
	_check(_least_apart(five) >= XRERiserEnds.MIN_APART - 0.0002, "a die's end holds five: %.1f mm" % (_least_apart(five) * 1000.0))
	var still := XRERiserEnds.lay(PackedVector2Array([Vector2(0.3, 0), Vector2(0.3, 0)]), PackedByteArray([0, 0]), PackedByteArray([1, 0]),
			PackedVector2Array([Vector2(-0.03, -0.03), Vector2.ZERO]), Vector2.ONE * lim, true)
	_check(still[0].is_equal_approx(Vector2(-0.027, 0.027)) and still[1].is_equal_approx(Vector2(0.027, 0.027)), "Belt ports Fixed: free places in order, nothing pulls or pins: %s" % str(still))
	# A wide end (Node sides Stretch): out to its own rim along x and along z.
	var wide := XRERiserEnds.limits(Vector2(0.19, 0.09))
	var far := XRERiserEnds.lay(PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.0, -0.3), Vector2(0.3, 0.3)]), PackedByteArray([0, 0, 0]), PackedByteArray([0, 0, 0]),
			PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), wide)
	_check(far[0].is_equal_approx(Vector2(wide.x, 0)) and far[1].is_equal_approx(Vector2(0, -wide.y)) and far[2].is_equal_approx(Vector2(wide.y, wide.y)),
			"a wide end: each pulls out to its rim: %s" % str(far))


## Riser ports Connectors on the door's graph and an operator of its own: each value of Port value and of
## Parts behind.
func _test_connectors() -> void:
	var s := XREFeatureSettings
	var doc := XREBlueprintDocument.new()
	_check(doc.open_graph("res://benchmarks/blueprint_door.tres"), "the door's graph opens again")
	doc.add_block("operator", Vector2(900, 500))
	var operator: Dictionary = doc.graph.nodes.back()
	var id := int(operator["id"])
	_canvas.set_space(s.RISER)
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc, s.CONNECTORS)
	var ends := true
	var inside := true
	var apart := true
	var tagged := 0
	for card: XREBlueprintCanvas.Card in _cards():
		var parts := card.riser
		for pin: XREBlueprintRiser.Pin in parts.pins:
			if pin.mode == XREBlueprintRiser.Mode.FITTING:
				if pin.flag != null: tagged += 1
				continue
			if pin.mode != XREBlueprintRiser.Mode.CONNECTOR: ends = false
			# The Variable's pin is no port: its socket is checked by _test_variable_pins.
			if pin.index >= 0:
				var port := _canvas.port_position(card.id, pin.index, pin.input)
				var local := card.node.transform.affine_inverse() * port
				if pin.input != (local.y > parts.top) or not pin.input != (local.y < parts.bottom): ends = false
				if not _canvas.port_direction(card.id, pin.input, pin.index).is_equal_approx(card.node.basis * (Vector3.UP if pin.input else Vector3.DOWN)): ends = false
			if absf(pin.spot.x) > parts.end_limit.x + 0.0001 or absf(pin.spot.y) > parts.end_limit.y + 0.0001: inside = false
			for other: XREBlueprintRiser.Pin in parts.pins:
				if other != pin and other.mode == pin.mode and other.input == pin.input and other.spot.distance_to(pin.spot) < XRERiserEnds.MIN_APART - 0.001: apart = false
	_check(ends, "Connectors: inputs are sockets over the top end, outputs plugs under the bottom one")
	_check(inside and apart, "every connector stays on its end, none nearer than 23.5 mm")
	_check(tagged >= 2, "Branch's outlets keep their tee and wear tags: %d" % tagged)
	_test_plugs(doc)
	_test_tag_light()
	_test_tag_hit()
	_test_tags_on_side()
	var die := _card(id)
	var a := _pin(die, true, 0)
	var b := _pin(die, true, 1)
	_check(a != null and a.cube != null and b != null and b.cube != null and a.flag == null, "Parts and tags: an operator's values are parts in its sockets, no tags")
	if a == null or a.cube == null or b == null or b.cube == null: return
	var token := a.socket.visual
	_check(token.name == &"Token" and token.basis.x.normalized().is_equal_approx(Vector3.UP), "a part is the card's token turned upright")
	var labels := token.find_children("*", "Label3D", false, false)
	_check(labels.size() == 2 and token.basis.x.dot(Vector3.UP) > 0.0, "its value on both faces")
	_check(die.plus_point.y > die.riser.top + a.socket.center.y - die.riser.top + a.cube_width * 0.5, "the plus stands over the parts")
	var middle := die.node.transform * a.socket.center
	_canvas.intersect_ray(_canvas.to_global(middle + die.node.basis.z * 0.3), -die.node.basis.z, 0.6)
	_check(_canvas.get_hit_id() == id and _canvas.get_hit_socket_kind() == XREBlueprintCanvas.TOKEN, "a ray on a part takes its value: hit %d kind %d" % [_canvas.get_hit_id(), _canvas.get_hit_socket_kind()])
	_canvas.preview_token(id, a.socket.key, 4.0)
	var turned := XREBlueprintTokens.text(4.0, a.socket.key)
	_check(a.socket.text.text == turned and (a.socket.text.get_meta(&"back") as Label3D).text == turned, "a value turned shows on both faces: %s" % a.socket.text.text)
	var wired := 0
	for card: XREBlueprintCanvas.Card in _cards():
		for socket: XREBlueprintCanvas.Socket in card.sockets:
			if socket.kind != XREBlueprintCanvas.MEMBER: continue
			var end: Variant = _canvas.adapter_end(card.id)
			if end is Vector3 and (end as Vector3).y > (card.node.transform * socket.center).y: wired += 1
	_check(wired >= 2, "a Target's adapter is a part too, its wire leaves its far end: %d" % wired)
	# Parts behind: a pinned operator with one part behind the other.
	XREBlueprintGraph.set_space_value(operator, XREBlueprintGraph.RISER_SPACE, "ends", {a.key: Vector2(0, 0.0175), b.key: Vector2(0, -0.0175)})
	_canvas.rebuild(doc.graph)
	die = _card(id)
	a = _pin(die, true, 0)
	b = _pin(die, true, 1)
	_check(a.pinned and a.ring.visible and a.spot.is_equal_approx(Vector2(0, 0.0175)), "a pinned connector stands where it was put, with its ring")
	var front_top := a.socket.visual.position.y + a.cube_width * 0.5
	var flush := b.socket.visual.position.y - b.cube_width * 0.5
	_check(flush < front_top, "Flush: the back part starts as low as the front one")
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc, s.CONNECTORS, s.PARTS_AND_TAGS, s.LONG_NECKS)
	die = _card(id)
	a = _pin(die, true, 0)
	b = _pin(die, true, 1)
	front_top = a.socket.visual.position.y + a.cube_width * 0.5
	var raised := b.socket.visual.position.y - b.cube_width * 0.5
	_check(is_equal_approx(raised, front_top + XRERiserConnectors.OVER_PART), "Long necks: the back part starts above the front one: %.1f over %.1f mm" % [raised * 1000.0, front_top * 1000.0])
	# Tags only: the value inside the tag.
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc, s.CONNECTORS, s.TAGS_ONLY)
	die = _card(id)
	a = _pin(die, true, 0)
	_check(a.cube == null and a.flag != null and a.socket.visual.name == &"Board" and a.socket.text.name == &"Value",
			"Tags only: no parts, the value inside the port's tag")
	middle = die.node.transform * a.socket.center
	_canvas.intersect_ray(_canvas.to_global(middle + die.node.basis.z * 0.3), -die.node.basis.z, 0.6)
	_check(_canvas.get_hit_id() == id and _canvas.get_hit_socket_kind() == XREBlueprintCanvas.TOKEN, "a ray on the tag takes its value")
	_test_tag_merge(die, a)
	_test_tag_graph(die, doc)
	_test_tag_hit()
	# An end with more connectors than it holds grows.
	var many: Array = []
	for index: int in 6: many.append(["f%d" % index, XREBlueprintGraph.NUMBER, ""])
	var make := {"kind": "make", "params": {}}
	var result: Array = [["Result", XREBlueprintGraph.VALUE, ""]]
	_check(is_equal_approx(XREBlueprintRiser.size_of(make, many, result, s.DIE_AND_SENSOR, true).x, XRERiserEnds.GROWN)
			and is_equal_approx(XREBlueprintRiser.size_of(make, many, result, s.DIE_AND_SENSOR).x, XREBlueprintRiser.SENSOR), "a sensor with six inputs grows to 62 mm for connectors only")
	_test_connector_places(doc, id)
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)
	_check(_pin(_card(id), true, 0).mode != XREBlueprintRiser.Mode.CONNECTOR, "Belts: the pins back on the collars")


## Where connectors stand (D-186): a free one pulls towards its wire's far end (Belt ports Draw.io, not
## Fixed); one taken by a ray is pinned where it is dragged, in one step, and freed again.
func _test_connector_places(doc: XREBlueprintDocument, id: int) -> void:
	var s := XREFeatureSettings
	XREBlueprintGraph.set_space_value(doc.graph.find_node(id), XREBlueprintGraph.RISER_SPACE, "ends", {})
	var edge: Dictionary = doc.graph.edges[0]
	var port := int(edge["from_port"])
	for mode: StringName in [s.DRAW_IO, s.FIXED]:
		_modes(mode, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc, s.CONNECTORS)
		var from := _card(int(edge["from"]))
		var to := _card(int(edge["to"]))
		var spot := _canvas.pin_spot(from.id, port, false)
		_canvas.preview_move(to.id, from.node.position + from.node.basis.x * 0.5)
		var pulled := _canvas.pin_spot(from.id, port, false)
		if mode == s.DRAW_IO:
			# Both outputs are pulled to that place of the rim: one stands on it, the other inward of it.
			var other := _canvas.pin_spot(from.id, 1 - port, false)
			_check(pulled.x > spot.x and absf(maxf(pulled.x, other.x) - from.riser.end_limit.x) < 0.0001 and absf(pulled.x - other.x) >= XRERiserEnds.MIN_APART - 0.001,
					"Draw.io: free connectors pull to the rim towards their neighbours, apart from each other: %s from %s, the other %s" % [pulled, spot, other])
		else:
			_check(pulled.is_equal_approx(spot) and not _canvas.can_pin(from.id, port, false), "Fixed: connectors stay in their places and take no pin")
		_canvas.rebuild(doc.graph)
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc, s.CONNECTORS)
	var card := _card(id)
	_check(_canvas.can_pin(id, 0, true) and _canvas.is_connector(id, 0, true), "a connector can be pinned")
	# From above, where the ray meets the end; level, with the hand.
	var frame := _canvas.global_transform * card.node.transform
	var over := frame * Vector3(0.012, card.riser.top + 0.4, -0.008)
	var down := -frame.basis.y.normalized()
	var reach := _canvas.end_reach(id, true, over, down)
	var met := _canvas.end_point(id, true, over, down, reach)
	_check(reach < 0.0 and met.distance_to(Vector2(0.012, -0.008)) < 0.0005, "a steep ray moves a connector where it meets the end: %s" % met)
	var level := frame * Vector3(0.0, card.riser.top + 0.01, 0.5)
	var ahead := -frame.basis.z.normalized()
	reach = _canvas.end_reach(id, true, level, ahead)
	var start := _canvas.end_point(id, true, level, ahead, reach)
	var shifted := _canvas.end_point(id, true, level + frame.basis.x.normalized() * 0.01 - frame.basis.z.normalized() * 0.006, ahead, reach)
	_check(reach > 0.4 and (shifted - start).distance_to(Vector2(0.01, -0.006)) < 0.0005, "a level ray moves it with the hand, aside and ahead: %s" % (shifted - start))
	var other := _canvas.pin_spot(id, 1, true)
	_canvas.preview_spot(id, 0, true, other)
	_check(_canvas.pin_spot(id, 0, true).is_equal_approx(other) and _canvas.pin_spot(id, 1, true).distance_to(other) >= XRERiserEnds.MIN_APART - 0.001
			and _canvas.is_pinned(id, 0, true), "dragged onto another, it stays and the free one makes room")
	_canvas.preview_spot(id, 0, true, Vector2(1.0, 0.003))
	var held := Vector2(card.riser.end_limit.x, 0.003)
	_check(_canvas.pin_spot(id, 0, true).distance_to(held) < 0.0002, "it stays on its end: %s" % _canvas.pin_spot(id, 0, true))
	var version := doc.history.get_version()
	_check(_canvas.commit_spot(doc, id, 0, true, Vector2(1.0, 0.003)) and doc.history.get_version() == version + 1, "let go, it is pinned in one step")
	var key := _pin(card, true, 0).key
	var ends: Dictionary = XREBlueprintGraph.space_place(doc.graph.find_node(id), XREBlueprintGraph.RISER_SPACE).get("ends", {})
	_check(ends.size() == 1 and (ends.get(key, Vector2.ZERO) as Vector2).distance_to(held) < 0.0002, "the block keeps its connector's place: %s" % ends)
	_canvas.rebuild(doc.graph)
	var pin := _pin(_card(id), true, 0)
	_check(pin.pinned and pin.ring.visible and pin.spot.distance_to(held) < 0.0002, "rebuilt, it stays pinned there, with its ring")
	doc.undo()
	_canvas.rebuild(doc.graph)
	pin = _pin(_card(id), true, 0)
	_check(not pin.pinned and not pin.ring.visible and pin.spot.distance_to(held) > 0.002, "undone, it is free again: %s" % pin.spot)
	doc.redo()
	_canvas.rebuild(doc.graph)
	_check(_pin(_card(id), true, 0).pinned, "redone, pinned")
	_check(_canvas.commit_spot(doc, id, 0, true, XRERiserEnds.FREE) and not (XREBlueprintGraph.space_place(doc.graph.find_node(id), XREBlueprintGraph.RISER_SPACE).get("ends", {}) as Dictionary).has(key), "freed, its place is gone")


## The tags of [param card] merge into meshes that turn their boards; held, each by itself, and one whose
## value ([param valued]) changes then merges again. How they look is test_blueprint_render's (D-186).
func _test_tag_merge(card: XREBlueprintCanvas.Card, valued: XREBlueprintRiser.Pin) -> void:
	var tags := 0
	var hidden := true
	for pin: XREBlueprintRiser.Pin in card.riser.pins:
		if pin.flag == null: continue
		tags += 1
		for part: Node in pin.flag.get_node(^"Board").find_children("*", "GeometryInstance3D", false, false):
			if (part as GeometryInstance3D).layers != 0: hidden = false
	var text := card.merge.get_board_text_mesh()
	var plates := 0
	for mesh: MeshInstance3D in card.merge.get_meshes():
		if mesh.visible and (mesh.mesh as ArrayMesh).custom_aabb.has_volume(): plates += 1
	_check(tags >= 2 and hidden and plates == 1 and text != null and (text.mesh as ArrayMesh).custom_aabb.has_volume(),
			"%d tags' plates and text are drawn as a mesh of boards each: %d of plates" % [tags, plates])
	_canvas.call("_loosen", card)
	_canvas.set("_loose_frame", 1 << 40)
	var alone := card.merge.get_tag_merges()
	_check(alone.size() == tags and card.merge.get_board_text_mesh() == null, "a held node's tags merge their text each by itself: %d of %d" % [alone.size(), tags])
	valued.socket.text.text = "7"
	var stale := alone.filter(func(tag: XRECardMerge) -> bool: return XRECardMerge.card_state(tag.card_node, true) != tag.state).size()
	_canvas.call("_merge_card", card)
	var fresh := alone.all(func(tag: XRECardMerge) -> bool: return XRECardMerge.card_state(tag.card_node, true) == tag.state)
	_check(stale == 1 and fresh, "a value changed while held merges its tag again: %d stale" % stale)
	_canvas.call("_settle")
	_check(card.merge.get_tag_merges().is_empty() and card.merge.get_board_text_mesh() != null, "the hold over, the card takes its tags back")


## Tag drawing Per graph (stage 7): the tags of every settled node are the graph's meshes, none of a node's own;
## a held node draws its own till the hold is over; one moved once is taken in where it stands, one that keeps
## moving draws its own till it stands [constant XREBlueprintCanvas.LOOSE_FRAMES] frames. Per node again, as before.
func _test_tag_graph(card: XREBlueprintCanvas.Card, doc: XREBlueprintDocument) -> void:
	var s := XREFeatureSettings
	_check(s.get_values(s.TAG_DRAWING) == [s.PER_NODE, s.PER_GRAPH] and s.get_default(s.TAG_DRAWING) == s.PER_NODE, "Tag drawing: Per node, the default, or Per graph")
	_check(_canvas.set_tag_drawing(s.PER_GRAPH) and not _canvas.set_tag_drawing(s.PER_GRAPH), "Per graph is set once")
	var tags := _canvas.get("_tag_merge") as XRERiserTagMerge
	var taken := 0
	var own := 0
	for other: XREBlueprintCanvas.Card in _cards():
		if other.riser == null: continue
		if tags.holds(other.id) and other.merge.boards_out: taken += 1
		if other.merge.get_board_text_mesh() != null: own += 1
	var text := tags.get_text_mesh()
	_check(taken >= 2 and own == 0 and tags.mesh_count() >= 2 and text != null and (text.mesh as ArrayMesh).custom_aabb.has_volume() and text.get_parent() == _canvas,
			"Per graph: %d nodes' tags are the graph's %d meshes, no node draws its own: %d" % [taken, tags.mesh_count(), own])
	var merges := tags.merges
	_canvas.call("_flush_tags")
	_check(tags.merges == merges, "nothing changed, the graph's tags are not merged again")
	# Held: its own tags, each by itself; the hold over, the graph's again.
	_canvas.call("_loosen", card)
	_check(not tags.holds(card.id) and not card.merge.boards_out and card.merge.get_tag_merges().size() >= 2, "a held node draws its own tags")
	_canvas.call("_settle")
	_check(tags.holds(card.id) and card.merge.boards_out and card.merge.get_board_text_mesh() == null and tags.place_of(card.id).is_equal_approx(card.node.transform),
			"the hold over, its tags are the graph's again, where it stands")
	# Moved once (an undo, inspect): taken in where it stands; moved again within a few frames: its own tags.
	var start := card.node.transform
	card.tags_stirred = -100
	card.node.position += Vector3(0.05, 0, 0)
	var retaken := _canvas.tags_retaken
	_canvas.call("_flush_tags")
	_check(_canvas.tags_retaken == retaken + 1 and tags.holds(card.id) and tags.place_of(card.id).is_equal_approx(card.node.transform) and not tags.dirty,
			"moved once, its tags are taken in where it stands")
	card.node.position += Vector3(0.05, 0, 0)
	var evicted := _canvas.tags_evicted
	_canvas.call("_flush_tags")
	_check(_canvas.tags_evicted == evicted + 1 and card.tags_moving and not tags.holds(card.id) and card.merge.get_board_text_mesh() != null,
			"moved again at once, it draws its own tags")
	card.tags_stirred = -100
	_canvas.call("_flush_tags")
	_check(not card.tags_moving and tags.holds(card.id) and tags.place_of(card.id).is_equal_approx(card.node.transform) and card.merge.get_board_text_mesh() == null,
			"standing still, it is the graph's again")
	card.node.transform = start
	card.tags_stirred = -100
	_canvas.call("_flush_tags")
	# Graph detail's farthest level hides the node and so its tags in the graph's meshes.
	var labels := (tags.get("_labels") as Array).size()
	_canvas.call("_set_level", card, 3)
	_canvas.call("_flush_tags")
	var far := (tags.get("_labels") as Array).size()
	_canvas.call("_set_level", card, 0)
	_canvas.call("_flush_tags")
	_check(far < labels and (tags.get("_labels") as Array).size() == labels, "a node at the farthest level hides its tags: %d of %d labels, then all again" % [far, labels])
	# Graph detail By distance, levels 1 and 2 hide a node's flags and values: so do the graph's meshes.
	_canvas.set_detail(s.BY_DISTANCE, s.NORMAL)
	var own_labels := card.merge.get_board_labels().size()
	_canvas.call("_set_level", card, 1)
	_canvas.call("_flush_tags")
	var level_one := (tags.get("_labels") as Array).size()
	_canvas.call("_set_level", card, 0)
	_canvas.call("_flush_tags")
	_check(own_labels > 0 and card.merge.get_board_labels().size() == own_labels and level_one == labels - own_labels and (tags.get("_labels") as Array).size() == labels,
			"level 1 drops the node's %d tag labels from the graph's text: %d of %d, then all again" % [own_labels, level_one, labels])
	_canvas.set_detail(s.FULL, s.NORMAL)
	# A rebuild takes every node's tags in anew.
	_canvas.rebuild(doc.graph)
	var after := 0
	for other: XREBlueprintCanvas.Card in _cards():
		if other.riser != null and tags.holds(other.id): after += 1
	_check(after == taken, "rebuilt, the graph takes the same nodes' tags: %d of %d" % [after, taken])
	_check(_canvas.set_tag_drawing(s.PER_NODE), "Per node again")
	own = 0
	for other: XREBlueprintCanvas.Card in _cards():
		if other.merge != null and other.merge.get_board_text_mesh() != null: own += 1
	_check(own == taken and tags.mesh_count() == 0, "Per node: each node draws its own tags again, the graph's meshes none: %d, %d" % [own, tags.mesh_count()])


## An execution's input is a dark socket with a white ring, its output a metal base with a white pin under it;
## an output named Result wears no tag.
func _test_plugs(doc: XREBlueprintDocument) -> void:
	var sockets := 0
	var plugs := 0
	var results := 0
	for card: XREBlueprintCanvas.Card in _cards():
		var outputs := doc.graph.ports(doc.graph.find_node(card.id), false)
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			if pin.mode != XREBlueprintRiser.Mode.CONNECTOR or pin.index < 0: continue
			if not pin.input and str((outputs[pin.index] as Array)[0]) == "Result":
				results += 1
				_check(pin.flag == null, "an output named Result wears no tag")
			if not pin.exec: continue
			var stem := (pin.stem as MeshInstance3D).mesh as CylinderMesh
			var port := pin.shape as MeshInstance3D
			if pin.input:
				sockets += 1
				_check(is_equal_approx(stem.bottom_radius, XRERiserConnectors.BOSS_BOTTOM) and port.mesh is TorusMesh and pin.root.get_node_or_null(^"Shape") == null,
						"an execution's input is a socket with a ring")
			else:
				plugs += 1
				_check(is_equal_approx(stem.bottom_radius, XRERiserConnectors.DISC_RADIUS) and port.mesh is CylinderMesh and port.position.y < stem.height * -0.5,
						"an execution's output is a base with a pin under it")
	_check(sockets > 0 and plugs > 0, "the graph has executions in and out: %d, %d (results %d)" % [sockets, plugs, results])


## A node laid on its side: its connectors' tags stand past their ends by half their width, one over another
## in the world's vertical, none inside the node; upright again, as before.
func _test_tags_on_side() -> void:
	var tried := 0
	for card: XREBlueprintCanvas.Card in _cards():
		var tagged := card.riser.pins.filter(func(pin: XREBlueprintRiser.Pin) -> bool: return pin.flag != null and pin.mode == XREBlueprintRiser.Mode.CONNECTOR)
		if tagged.is_empty(): continue
		var upright: Array[Vector3] = []
		for pin: XREBlueprintRiser.Pin in tagged: upright.append((pin.flag.get_node(^"Board") as Node3D).position)
		var forward := Basis(Vector3.UP, card.yaw) * Vector3.BACK
		var middle := card.node.global_position
		_canvas.turn_held(card.id, Basis(_canvas.global_basis * forward, PI * 0.5), middle, Vector3.ZERO)
		var heights: Array[Vector2] = []
		for pin: XREBlueprintRiser.Pin in tagged:
			var board := pin.flag.get_node(^"Board") as Node3D
			var width := (board.get_meta(&"size") as Vector2).x
			var at := card.node.transform.affine_inverse() * (_canvas.global_transform.affine_inverse() * board.global_position)
			var past := at.y - card.riser.top if pin.input else card.riser.bottom - at.y
			_check(past >= width * 0.5, "on its side, a tag stands past its end: %.3f for a width of %.3f" % [past, width])
			heights.append(Vector2(1.0 if pin.input else -1.0, board.global_position.y))
		for index: int in heights.size():
			for other: int in index:
				if heights[index].x == heights[other].x: _check(absf(heights[index].y - heights[other].y) > 0.0155, "and over one another, not into each other")
		_canvas.turn_held(card.id, Basis.IDENTITY, middle, Vector3.ZERO)
		for index: int in tagged.size():
			_check(((tagged[index] as XREBlueprintRiser.Pin).flag.get_node(^"Board") as Node3D).position.is_equal_approx(upright[index]), "upright again, as before")
		tried += 1
		if tried >= 4: return
	_check(tried > 0, "nodes with tags")


## A ray on a connector outlines its tag in white; off it, the outline goes.
func _test_tag_light() -> void:
	for card: XREBlueprintCanvas.Card in _cards():
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			if pin.flag == null or pin.index < 0: continue
			var board := pin.flag.get_node(^"Board") as Node3D
			_canvas.hover_actions(card.id, false, false, true, pin.index, pin.input)
			var outline := board.get_node_or_null(^"Lit") as Node3D
			_check(outline != null and outline.visible, "a ray on a connector outlines its tag")
			_canvas.hover_actions(-1, false, false, true)
			_check(outline != null and not outline.visible, "and off it, no outline")
			return
	_check(false, "a connector with a tag")


## A ray on a tag ends on its plate, as the shader turns it to the eye, not in the air before it (the
## author, 2026-12-07); it is on the connector the tag names, or the value it holds, and outlines the tag.
func _test_tag_hit() -> void:
	var named := 0
	var valued := 0
	for card: XREBlueprintCanvas.Card in _cards():
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			if pin.board == null or pin.index < 0 or pin.mode != XREBlueprintRiser.Mode.CONNECTOR: continue
			var holds := pin.socket != null and pin.socket.visual == pin.board
			if (holds and valued >= 2) or (not holds and named >= 2): continue
			var at := pin.board.global_position
			var out := 1.0 if pin.input else -1.0
			# From over a top end's tag, or under a bottom end's, and in front: nothing of the node between.
			var head := at + Vector3(0.0, out * 0.12, 0.25)
			_canvas.face_user(head)
			var aim := (at - head).normalized()
			var distance := _canvas.intersect_ray(head, aim, 2.0)
			var label := "%s %s of #%d" % ["value" if holds else "name", pin.key, card.id]
			_check(absf(distance - head.distance_to(at)) < 0.003, "a ray on a tag's %s ends on its plate: %.4f for %.4f" % [label, distance, head.distance_to(at)])
			if holds:
				valued += 1
				_check(_canvas.get_hit_id() == card.id and _canvas.get_hit_socket() >= 0 and _canvas.get_hit_socket_kind() in [XREBlueprintCanvas.TOKEN, XREBlueprintCanvas.MEMBER], "on a tag with a value it is on the value: %s" % label)
				_canvas.hover_socket(card.id, _canvas.get_hit_socket(), true)
				var outline := pin.board.get_node_or_null(^"Lit") as Node3D
				_check(outline != null and outline.visible, "and the tag is outlined: %s" % label)
				_canvas.hover_socket(-1, -1, true)
				_check(outline != null and not outline.visible, "and not once the ray is off it: %s" % label)
			else:
				named += 1
				_check(_canvas.get_hit_id() == card.id and _canvas.get_hit_port() == pin.index and _canvas.get_hit_input() == pin.input and _canvas.get_hit_socket() < 0, "on a name's tag it is on the connector: %s" % label)
				_canvas.hover_actions(card.id, false, false, true, _canvas.get_hit_port(), _canvas.get_hit_input())
				var outline := pin.board.get_node_or_null(^"Lit") as Node3D
				_check(outline != null and outline.visible, "and the tag is outlined: %s" % label)
				_canvas.hover_actions(-1, false, false, true)
			# Past the plate's edge it is not on this tag.
			var side := Vector3.UP.cross((head - at).normalized()).normalized()
			var wide := (pin.board.get_meta(&"size") as Vector2).x * 0.5 + 0.02
			_canvas.intersect_ray(head, (at + side * wide - head).normalized(), 2.0)
			_check(not (_canvas.get_hit_id() == card.id and _canvas.get_hit_port() == pin.index and _canvas.get_hit_input() == pin.input and _canvas.get_hit_socket() < 0 and not holds),
					"2 cm off its plate a ray is not on the tag: %s" % label)
	_check(named >= 1, "a name's tag was tried: %d" % named)


func _pin(card: XREBlueprintCanvas.Card, input: bool, index: int) -> XREBlueprintRiser.Pin:
	if card == null or card.riser == null: return null
	for pin: XREBlueprintRiser.Pin in card.riser.pins:
		if pin.input == input and pin.index == index: return pin
	return null


## Connectors without pinned places, pulled towards [param wanted].
func _ends(wanted: Array, exec: Array, lim: float) -> PackedVector2Array:
	var pinned := PackedByteArray()
	pinned.resize(wanted.size())
	var spots := PackedVector2Array()
	spots.resize(wanted.size())
	return XRERiserEnds.lay(PackedVector2Array(wanted), PackedByteArray(exec), pinned, spots, Vector2.ONE * lim)


func _least_apart(places: PackedVector2Array) -> float:
	var least := INF
	for first: int in places.size():
		for second: int in range(first + 1, places.size()): least = minf(least, places[first].distance_to(places[second]))
	return least


func _within(places: PackedVector2Array, lim: float) -> bool:
	for place: Vector2 in places:
		if absf(place.x) > lim + 1e-6 or absf(place.y) > lim + 1e-6: return false
	return true


## The places of the other spaces: checked, left out of the structure.
func _test_spaces_field() -> void:
	_check(XREBlueprintGraph.valid_spaces({"riser": {"ends": {"in:A": Vector2(0.01, -0.02)}}}), "a connector's place on an end is valid")
	_check(not XREBlueprintGraph.valid_spaces({"riser": {"ends": {"in:A": [0.01, -0.02]}}}), "a place as an array is refused")
	_check(not XREBlueprintGraph.valid_spaces({"riser": {"ends": {"in:A": Vector2(INF, 0)}}}), "a place off every end is refused")
	_check(not XREBlueprintGraph.valid_spaces({"riser": {"ends": []}}), "the places on ends are a dictionary")
	_check(XREBlueprintGraph.valid_spaces({"riser": {"position": Vector3.ONE, "yaw": 0.5, "pins": {"in:A": 90.0}}}), "a full place is valid")
	_check(not XREBlueprintGraph.valid_spaces({"riser": {"position": Vector2.ONE}}), "a place in 2D is refused")
	_check(not XREBlueprintGraph.valid_spaces({"riser": {"pins": {"in:A": "left"}}}), "a pin's angle is a number")
	_check(not XREBlueprintGraph.valid_spaces([]), "the places are a dictionary")
	_check(XREBlueprintGraph.valid_spaces({"riser": {"tilt": Quaternion(Vector3.RIGHT, 0.5)}}), "a tilt (Node turn Free) is a quaternion")
	_check(not XREBlueprintGraph.valid_spaces({"riser": {"tilt": Vector3.ONE}}), "a tilt in angles is refused")
	_check(not XREBlueprintGraph.valid_spaces({"riser": {"tilt": Quaternion(0, 0, 0, 0)}}), "a tilt of no length is refused")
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


## Parts as on cards (the author, 2026-11-30), with the settings' defaults: a value's plug along its pin, its
## face on both sides; a Target's adapter, its wire to the object out of its far end; the mockup's solid box,
## written at its top, read out of its lower belt, its value taken by the ray from any side.
func _test_parts(doc: XREBlueprintDocument) -> void:
	_canvas.rebuild(doc.graph)
	var tokens := 0
	var plugs := 0
	var adapters := 0
	var two_sided := true
	for card: XREBlueprintCanvas.Card in _cards():
		if card.riser == null: continue
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			if pin.cube == null: continue
			var labels := 0
			for part: Node in pin.cube.get_children():
				if part is Label3D: labels += 1
			if labels != 2: two_sided = false
			if pin.socket.kind == XREBlueprintCanvas.MEMBER:
				adapters += 1
				var end: Variant = _canvas.adapter_end(card.id)
				var along := _canvas.port_direction(card.id, true, pin.index)
				var out := (end as Vector3) - _canvas.port_position(card.id, pin.index, true) if end is Vector3 else Vector3.ZERO
				_check(out.length() > 0.03 and out.normalized().dot(along) > 0.95, "a Target's adapter lies along its pin, its wire leaves its far end: %s along %s" % [out, along])
				# No gap: the wire starts where the adapter's body ends.
				var body := (pin.cube.get_child(0) as MeshInstance3D).mesh.get_aabb()
				var far := card.node.transform * (pin.root.transform * (pin.cube.transform * Vector3(body.position.x, 0, 0)))
				_check((end as Vector3).distance_to(far) < 0.001, "the wire to the object starts on the adapter's far end: %.1f mm off" % ((end as Vector3).distance_to(far) * 1000.0))
				# The ray coming along the pin onto it takes its member, as on a card (from above, a column's node
				# over it would take the ray).
				var on := card.node.transform * pin.socket.center
				_canvas.intersect_ray(_canvas.to_global(on + along * 0.3), -along, 0.6)
				_check(_canvas.get_hit_id() == card.id and _canvas.get_hit_socket_kind() == XREBlueprintCanvas.MEMBER, "the ray on the adapter takes its member: hit %d kind %d" % [_canvas.get_hit_id(), _canvas.get_hit_socket_kind()])
				continue
			tokens += 1
			if pin.plug and pin.socket.kind == XREBlueprintCanvas.TOKEN: plugs += 1
	_check(tokens > 0 and plugs == tokens, "a value is a plug on its pin's end, Values Plugs: %d of %d" % [plugs, tokens])
	_check(adapters >= 2, "each Set Property's Target wears its adapter: %d" % adapters)
	_check(two_sided, "a token's face and text are on both its sides")
	_check_token_faces("Plugs")
	var s := XREFeatureSettings
	_canvas.set_parameter_modes(s.PUCKS, s.get_default(s.TARGET_INPUT), s.get_default(s.ANIMATION_WAIT), s.get_default(s.VARIABLE_INPUT))
	_canvas.rebuild(doc.graph)
	_check_token_faces("Pucks")
	_canvas.set_parameter_modes(s.get_default(s.VALUE_INPUT), s.get_default(s.TARGET_INPUT), s.get_default(s.ANIMATION_WAIT), s.get_default(s.VARIABLE_INPUT))
	_canvas.rebuild(doc.graph)
	_test_token_turn(doc)
	var boxes := _canvas.get("_boxes") as XREBlueprintBoxes
	_check(boxes.box_count() > 0, "the door's variable has its box")
	if boxes.box_count() == 0: return
	var name := boxes.box_name(0)
	var middle := boxes.box_point(name)
	var size := XREBlueprintBoxes.SOLID_SIZE
	_check(s.get_values(s.BOX_WIRES) == [s.FROM_CENTRE, s.BOX_PINS] and s.get_default(s.BOX_WIRES) == s.FROM_CENTRE, "Box wires: From centre by default, or Pins")
	var meshes := boxes.find_children("*", "MeshInstance3D", true, false).size()
	var aim := Vector3(1, 0.1, 0.2)
	for writes: bool in [true, false]:
		var floating := boxes.box_end(name, middle + aim, writes)
		var out := floating[0] - middle
		_check(floating[1].is_equal_approx(aim.normalized()) and out.normalized().is_equal_approx(aim.normalized()) and is_equal_approx(out.x, size.x * 0.5),
				"%s from the box's middle towards the other end, out of its side: %s %s" % ["a write" if writes else "a read", out, floating[1]])
	_check(_canvas.set_box_wires(false), "Box wires switch to Pins")
	_canvas.rebuild(doc.graph)
	middle = boxes.box_point(name)
	_check(boxes.find_children("*", "MeshInstance3D", true, false).size() == meshes + 2 * boxes.box_count(), "with Pins each box has its pin: a stem and a port")
	var write := boxes.box_end(name, middle + Vector3(1, 0, 0), true)
	_check(write[0].y > middle.y + size.y * 0.5 and write[1].is_equal_approx(Vector3.UP), "a Set writes the box at its top pin")
	var read := boxes.box_end(name, middle + Vector3(1, 0.3, 0))
	_check(is_equal_approx(read[0].x, middle.x + size.x * 0.5) and read[0].y < middle.y and read[1].is_equal_approx(Vector3.RIGHT),
			"a read leaves the box's lower belt level towards its reader: %s %s" % [read[0] - middle, read[1]])
	_canvas.set_box_wires(true)
	_canvas.rebuild(doc.graph)
	middle = boxes.box_point(name)
	for side: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]:
		boxes.intersect_ray(middle + side * 0.5 + Vector3(0, -0.012, 0), -side, 1.0)
		_check(boxes.has_hit() and boxes.get_hit_part() == XREBlueprintBoxes.TOKEN, "the ray on the box's lower part from %s takes its value" % side)
	boxes.intersect_ray(middle + Vector3(0.5, 0.015, 0), Vector3.LEFT, 1.0)
	_check(boxes.has_hit() and boxes.get_hit_part() == XREBlueprintBoxes.BODY, "on its lid, the box itself")


## The first token turned shows its value on both its sides.
func _test_token_turn(doc: XREBlueprintDocument) -> void:
	for card: XREBlueprintCanvas.Card in _cards():
		for socket: XREBlueprintCanvas.Socket in card.sockets:
			if card.riser == null or socket.kind != XREBlueprintCanvas.TOKEN: continue
			_canvas.preview_token(card.id, socket.key, null, "7.5 s")
			var behind := socket.text.get_meta(&"back") as Label3D
			_check(socket.text.text == "7.5 s" and behind.text == "7.5 s", "a value turned shows on both sides: %s, %s" % [socket.text.text, behind.text])
			_canvas.rebuild(doc.graph)
			return


## The Variable's pin (D-187): a Set and a shown Get wire it to their Variable's box, on Belts and on
## Connectors; without Boxes there is none.
func _test_variable_pins(doc: XREBlueprintDocument) -> void:
	var s := XREFeatureSettings
	var boxes := _canvas.get("_boxes") as XREBlueprintBoxes
	for ports: StringName in [s.BELTS, s.CONNECTORS]:
		_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc, ports)
		_canvas.update_wires()
		for kind: String in ["set_variable", "get_variable"]:
			var card := _card(int(_block(doc, kind).get("id", -1)))
			var pin: XREBlueprintRiser.Pin = card.riser.variable if card != null else null
			_check(pin != null and card.sockets.has(pin.socket) and pin.socket.kind == XREBlueprintCanvas.VARIABLE, "%s: %s has its Variable's pin" % [ports, kind])
			if pin == null: continue
			var links: Array = (_canvas.get("_variable_links") as Array).filter(func(link: XREBlueprintCanvas.Wire) -> bool: return link.from == card)
			_check(links.size() == 1, "%s: %s has one wire to its box: %d" % [ports, kind, links.size()])
			if links.size() != 1: continue
			var wire := links[0] as XREBlueprintCanvas.Wire
			_check(wire.writes == (kind == "set_variable"), "%s: a Set's wire writes its box, a Get's reads it" % ports)
			var at := _canvas.socket_position(card.id, XREBlueprintCanvas.VARIABLE)
			var box := boxes.box_end(wire.variable, at, wire.writes)
			var last := wire.mesh.get_point(wire.mesh.get_point_count() - 1)
			_check(wire.mesh.get_point(0).is_equal_approx(at) and last.is_equal_approx(box[0]),
					"%s: %s's wire runs from its pin to the box: %s %s, the box %s" % [ports, kind, wire.mesh.get_point(0) - at, last, box[0]])
			var local := card.node.transform.affine_inverse() * at
			var toward := (card.node.basis * pin.leaves).normalized()
			if ports == s.CONNECTORS:
				_check(is_equal_approx(pin.leaves.y, 1.0) and local.y > card.riser.top, "%s: the socket stands over the top end: %s" % [ports, local])
			else:
				var way := boxes.box_point(wire.variable) - card.node.position
				way.y = 0.0
				_check(absf(pin.leaves.y) < 0.001 and toward.dot(way.normalized()) > 0.5 and Vector2(local.x, local.z).length() > card.riser.half.x,
						"%s: %s's pin points at its box from the belt: %s towards %s" % [ports, kind, toward, way.normalized()])
			# A short ray in from outside the node: a long one would meet the box or a node beside first.
			var radial := card.node.basis * Vector3(local.x, 0, local.z)
			radial = card.node.basis.z if radial.length() < 0.001 else radial.normalized()
			_canvas.intersect_ray(_canvas.to_global(at + radial * 0.06), -radial, 0.08)
			_check(_canvas.get_hit_id() == card.id and _canvas.get_hit_socket_kind() == XREBlueprintCanvas.VARIABLE,
					"%s: the ray on %s's socket takes it: hit %d kind %d" % [ports, kind, _canvas.get_hit_id(), _canvas.get_hit_socket_kind()])
	_canvas.set_parameter_modes(s.get_default(s.VALUE_INPUT), s.get_default(s.TARGET_INPUT), s.get_default(s.ANIMATION_WAIT), s.WINDOW)
	_canvas.rebuild(doc.graph)
	_check(set_card_of(doc).riser.variable == null, "Variables Window: no pin for the Variable")
	_canvas.set_parameter_modes(s.get_default(s.VALUE_INPUT), s.get_default(s.TARGET_INPUT), s.get_default(s.ANIMATION_WAIT), s.get_default(s.VARIABLE_INPUT))
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)


## A box without a place of its own stands 0.2 m from the axis of the column its first user feeds, on the
## side without sources, clear of the nodes (D-187); with a place, there. The station's switch, never saved.
func _test_boxes_aside() -> void:
	var doc := XREBlueprintDocument.new()
	_check(doc.open_graph("res://demo/station_switch.tres"), "the station's switch opens")
	_canvas.set_space(XREFeatureSettings.RISER)
	_canvas.center_graph(doc.graph)
	_canvas.rebuild(doc.graph)
	var boxes := _canvas.get("_boxes") as XREBlueprintBoxes
	var source := _card(int(_block(doc, "operator").get("id", -1)))
	var column := set_card_of(doc)
	_check(boxes.box_count() == 1 and source != null and column != null, "the switch has its box, Not and Set Variable")
	if boxes.box_count() != 1 or source == null or column == null: return
	var box := boxes.box_point("lit")
	var aside := box.x - column.node.position.x
	_check(absf(absf(aside) - XREBlueprintCanvas.RISER_BOX_ASIDE) < 0.001 and absf(box.z - column.node.position.z) < 0.001,
			"the box stands 0.2 m from the axis of Set Variable's column: %s from %s" % [box, column.node.position])
	var beside := source.node.position.x - column.node.position.x
	_check(absf(beside) > 0.05 and signf(aside) == -signf(beside), "on the side without the source: the box %.2f, Not %.2f" % [aside, beside])
	_check(absf(box.y - source.node.position.y - 0.03) < 0.001, "by the height of its first user: %.3f over Not" % (box.y - source.node.position.y))
	var covered: Array[String] = []
	var half := XREBlueprintBoxes.SOLID_SIZE * 0.5
	for card: XREBlueprintCanvas.Card in _cards():
		if card.riser == null: continue
		var way := card.node.position - box
		if absf(way.x) < half.x + card.riser.half.x and absf(way.z) < half.z + card.riser.half.y \
				and way.y + card.riser.top > -half.y and way.y + card.riser.bottom < half.y: covered.append(card.riser.name)
	_check(covered.is_empty(), "it covers no node: %s" % str(covered))
	var variable: Dictionary = doc.graph.variables[0]
	XREBlueprintGraph.set_space_value(variable, XREBlueprintGraph.RISER_SPACE, "position", Vector3(0.4, -0.1, 0.05))
	_canvas.rebuild(doc.graph)
	_check(boxes.box_point("lit").is_equal_approx(Vector3(0.4, -0.1, 0.05)), "a box with a place of its own stands there: %s" % boxes.box_point("lit"))


## For Each wears the sign of its return on its right face, on Belts and on Connectors (D-187).
func _test_loop_sign() -> void:
	var s := XREFeatureSettings
	var doc := XREBlueprintDocument.new()
	_check(doc.open_graph("res://benchmarks/blueprint_door.tres"), "the door's graph opens for a loop")
	doc.add_block("for_each", Vector2(900, 500))
	var id := int((doc.graph.nodes.back() as Dictionary)["id"])
	_canvas.set_space(s.RISER)
	for ports: StringName in [s.BELTS, s.CONNECTORS]:
		_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc, ports)
		var card := _card(id)
		var signs := card.node.find_children("Return", "MeshInstance3D", true, false)
		_check(signs.size() == 1, "%s: For Each has the sign of its return: %d" % [ports, signs.size()])
		if signs.size() != 1: continue
		var sign_mesh := signs[0] as MeshInstance3D
		var bounds := sign_mesh.transform * sign_mesh.mesh.get_aabb()
		_check(bounds.end.x > card.riser.half.x + XREBlueprintRiser.LOOP_RADIUS * 0.8 and bounds.position.x > card.riser.half.x * 0.5
				and absf(bounds.size.y - 2.0 * (XREBlueprintRiser.LOOP_RADIUS + XREBlueprintRiser.LOOP_TUBE)) < 0.002,
				"%s: a half ring standing out of the right face: %s, the collar %s" % [ports, bounds, card.riser.half])
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)


## Each token of a pin is centred on it, a face of it lying on each side of its body, none off it.
func _check_token_faces(values: String) -> void:
	var seen := 0
	for card: XREBlueprintCanvas.Card in _cards():
		if card.riser == null: continue
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			if pin.cube == null: continue
			seen += 1
			var body := (pin.cube.get_child(0) as MeshInstance3D).mesh.get_aabb()
			var front := 0
			var behind := 0
			for part: Node in pin.cube.get_children():
				if not part.has_meta(&"face"): continue
				var face := part as MeshInstance3D
				var bounds := face.transform * face.mesh.get_aabb()
				if absf(bounds.position.z - body.end.z) < 0.0002: front += 1
				if absf(bounds.end.z - body.position.z) < 0.0002: behind += 1
			_check(absf(body.get_center().z) < 0.0002 and front == 1 and behind == 1,
					"%s: a token's faces lie on its body, centred on the pin: body %s, %d in front, %d behind" % [values, body, front, behind])
	_check(seen > 0, "%s: the door's nodes have tokens" % values)


## A move: the Riser place alone is written, the first one keeps the layout, undo takes it back.
func _test_move(doc: XREBlueprintDocument) -> void:
	var event := _card(int(doc.graph.nodes[0]["id"]))
	var start := event.node.position
	var cards_before: Array[Vector2] = []
	for block: Dictionary in doc.graph.nodes: cards_before.append(block["position"])
	# Clear of every column, so that it stands where it is let go.
	var away := Vector3(0.6, 0, 0.4)
	_canvas.preview_move(event.id, start + away)
	_check(_canvas.commit_move(doc, event.id), "a Riser move commits")
	var moved := XREBlueprintGraph.space_place(doc.graph.find_node(event.id), XREBlueprintGraph.RISER_SPACE)
	_check(moved.get("position") is Vector3 and (moved["position"] as Vector3).is_equal_approx(start + away), "it keeps its Riser place")
	var all_placed := true
	var cards_same := true
	for index: int in doc.graph.nodes.size():
		var block: Dictionary = doc.graph.nodes[index]
		if _card(int(block["id"])) != null and not XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE).get("position") is Vector3: all_placed = false
		if block["position"] != cards_before[index]: cards_same = false
	_check(all_placed, "the first move keeps the layout of the others")
	_check(cards_same, "a Riser move changes no card's place")
	_check(_canvas.sync_placement(doc.graph) and _card(event.id).node.position.is_equal_approx(start + away), "the canvas shows the place without a rebuild")
	doc.undo()
	_check(not doc.graph.find_node(event.id).has(XREBlueprintGraph.VR_SPACES), "undo takes the move back as one step")
	_canvas.sync_placement(doc.graph)
	_check(_card(event.id).node.position.is_equal_approx(start), "and the node goes back to its layout's place")


## The first block of [param kind] in [param doc]'s graph, or an empty one.
func _block(doc: XREBlueprintDocument, kind: String) -> Dictionary:
	for block: Dictionary in doc.graph.nodes:
		if block.get("kind") == kind and _card(int(block["id"])) != null: return block
	return {}


func _modes(belts: StringName, route: StringName, layout: StringName, names: StringName, pure: StringName, doc: XREBlueprintDocument,
		ports: StringName = XREFeatureSettings.BELTS, port_value: StringName = XREFeatureSettings.PARTS_AND_TAGS, behind: StringName = XREFeatureSettings.FLUSH) -> void:
	_canvas.set_riser_modes(belts, route, layout, names, pure, ports, port_value, behind)
	_canvas.rebuild(doc.graph)


## Riser's variants (item 8): each value of Belt ports, Pipe route, Riser layout, Node names and Pure shape,
## and the fittings of the catalogue (item 4).
func _test_variants(doc: XREBlueprintDocument) -> void:
	var s := XREFeatureSettings
	_check(_canvas.get_riser_modes() == [s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, s.BELTS, s.PARTS_AND_TAGS, s.FLUSH], "the canvas starts with the first values")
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


## The gestures of item 6 as the canvas does them: pin and free a pin, snap to a column, turn a column,
## turn a node in the hands (Node turn), turn free pins to a wire, a value's block under the ray.
## A drag, a group's move and a column's turn lay again only the wires of the nodes they moved and their
## neighbours (stage 7): every wire then stands as a full [method XREBlueprintCanvas.update_wires] lays it.
func _test_held_wires(doc: XREBlueprintDocument) -> void:
	_canvas.rebuild(doc.graph)
	var held: XREBlueprintCanvas.Card = null
	var most := -1
	var wires := _canvas.get("_riser_wires") as Dictionary
	for card: XREBlueprintCanvas.Card in _cards():
		var count := (wires.get(card.id, []) as Array).size()
		if card.riser != null and count > most:
			held = card
			most = count
	var ids: Array[int] = [held.id]
	var starts: Array[Vector3] = [held.node.position]
	var yaws: Array[float] = [held.yaw]
	for gesture: String in ["drag", "group", "column"]:
		match gesture:
			"drag": _canvas.preview_move(held.id, held.node.position + Vector3(0.12, 0.05, -0.08))
			"group": _canvas.preview_group(ids, starts, Vector3(-0.1, 0, 0.06))
			"column": _canvas.preview_column(ids, starts, yaws, starts[0] + Vector3(0.2, 0, 0), 0.7)
		var laid := _wire_points()
		_canvas.update_wires()
		var full := _wire_points()
		var same := laid.size() == full.size()
		for index: int in mini(laid.size(), full.size()):
			if laid[index].size() != full[index].size(): same = false
			for point: int in mini(laid[index].size(), full[index].size()):
				if not laid[index][point].is_equal_approx(full[index][point]): same = false
		_check(same and laid.size() > 0, "%s: the wires laid again stand as all laid anew: %d wires" % [gesture, laid.size()])
	_canvas.call("_settle")
	_canvas.rebuild(doc.graph)


## Every wire's points, in the order of the canvas's wires.
func _wire_points() -> Array[PackedVector3Array]:
	var points: Array[PackedVector3Array] = []
	for wire: XREBlueprintCanvas.Wire in _canvas.get("_wires") as Array:
		var line := PackedVector3Array()
		if wire.mesh != null:
			for index: int in wire.mesh.get_point_count(): line.append(wire.mesh.get_point(index))
		points.append(line)
	return points


func _test_gestures(doc: XREBlueprintDocument) -> void:
	_canvas.rebuild(doc.graph)
	var set_card := set_card_of(doc)
	# A belt's pin: slid and pinned, a white ring at its foot; freed again.
	var port := -1
	for pin: XREBlueprintRiser.Pin in set_card.riser.pins:
		if pin.input and pin.index >= 0 and pin.mode == XREBlueprintRiser.Mode.BELT: port = pin.index
	_check(port >= 0 and _canvas.can_pin(set_card.id, port, true), "a belt's pin can be pinned")
	_canvas.preview_pin(set_card.id, port, true, 1.0)
	_check(_canvas.commit_pin(doc, set_card.id, port, true, 1.0), "pinning commits")
	var pins: Dictionary = XREBlueprintGraph.space_place(doc.graph.find_node(set_card.id), XREBlueprintGraph.RISER_SPACE).get("pins", {})
	_check(pins.size() == 1 and is_equal_approx(float(pins.values()[0]), snappedf(rad_to_deg(1.0), 0.1)), "the block keeps its pin's angle in degrees")
	_canvas.rebuild(doc.graph)
	set_card = set_card_of(doc)
	var pinned: XREBlueprintRiser.Pin = null
	for pin: XREBlueprintRiser.Pin in set_card.riser.pins:
		if pin.input and pin.index == port: pinned = pin
	_check(pinned.pinned and is_equal_approx(pinned.angle, deg_to_rad(snappedf(rad_to_deg(1.0), 0.1))) and pinned.ring.visible, "rebuilt, it stays pinned, with its ring")
	_check(_canvas.commit_pin(doc, set_card.id, port, true, NAN), "freeing commits")
	_check(not XREBlueprintGraph.space_place(doc.graph.find_node(set_card.id), XREBlueprintGraph.RISER_SPACE).has("pins")
			or (XREBlueprintGraph.space_place(doc.graph.find_node(set_card.id), XREBlueprintGraph.RISER_SPACE)["pins"] as Dictionary).is_empty(), "freed, its angle is gone")
	doc.undo()
	doc.undo()
	_canvas.rebuild(doc.graph)
	# A value's block is the card's token: the ray on it opens its input.
	var tokens := 0
	for card: XREBlueprintCanvas.Card in _cards():
		for socket: XREBlueprintCanvas.Socket in card.sockets:
			if socket.kind == XREBlueprintCanvas.TOKEN and socket.visual != null:
				tokens += 1
				var center := card.node.transform * socket.center
				_canvas.intersect_ray(_canvas.to_global(center + Vector3(0, 0.3, 0)), Vector3.DOWN, 0.6)
				_check(_canvas.get_hit_id() == card.id and _canvas.get_hit_socket() >= 0, "the ray on a value's block picks its token")
				break
		if tokens > 0: break
	_check(tokens > 0, "a value set on a node has its block as a token")
	# Let go 4 cm off a column's axis, a node stands on it.
	set_card = set_card_of(doc)
	var other: XREBlueprintCanvas.Card = null
	for card: XREBlueprintCanvas.Card in _cards():
		if card != set_card and card.riser != null and not card.riser.pure: other = card
	_canvas.preview_move(set_card.id, other.node.position + Vector3(0.04, 0.2, 0))
	_canvas.commit_move(doc, set_card.id)
	var kept: Vector3 = XREBlueprintGraph.space_place(doc.graph.find_node(set_card.id), XREBlueprintGraph.RISER_SPACE)["position"]
	_check(is_equal_approx(kept.x, other.node.position.x) and is_equal_approx(kept.z, other.node.position.z),
			"let go by a column, it stands on its axis: %s by %s" % [kept, other.node.position])
	doc.undo()
	_canvas.rebuild(doc.graph)
	# A column turned about its axis by its pipe: its nodes and their sources go round, one step.
	var pipe := -1
	for index: int in doc.graph.edges.size():
		var from := _card(int(doc.graph.edges[index]["from"]))
		if from != null and from.output_types[int(doc.graph.edges[index]["from_port"])] == XREBlueprintGraph.EXEC: pipe = index
	var column := _canvas.column_of_edge(pipe)
	_check(column.size() >= 2, "a pipe's column has its nodes: %d" % column.size())
	var starts: Array[Vector3] = []
	var yaws: Array[float] = []
	for id: int in column:
		starts.append(_canvas.get_block_position(id))
		yaws.append(_canvas.get_block_yaw(id))
	_canvas.preview_column(column, starts, yaws, starts[0], PI * 0.5)
	_check(is_equal_approx(_canvas.get_block_yaw(column[0]), wrapf(yaws[0] + PI * 0.5, -PI, PI)), "the column turns its nodes")
	_check(_canvas.commit_column(doc, column) and is_equal_approx(float(XREBlueprintGraph.space_place(doc.graph.find_node(column[0]), XREBlueprintGraph.RISER_SPACE).get("yaw", 0.0)), wrapf(yaws[0] + PI * 0.5, -PI, PI)),
			"and keeps their yaws as one step")
	doc.undo()
	_canvas.rebuild(doc.graph)
	# Node turn: turned in the hands; Stays keeps the turn about the vertical to the nearest 90°.
	set_card = set_card_of(doc)
	var contact := _canvas.to_global(set_card.node.position)
	_canvas.turn_held(set_card.id, Basis(Vector3.UP, 1.4) * Basis(Vector3.RIGHT, 0.5), contact, Vector3.ZERO)
	_check(not set_card.node.basis.is_equal_approx(Basis.IDENTITY), "a node turns in the hands")
	_canvas.keep_turn(set_card.id, Basis(Vector3.UP, 1.4) * Basis(Vector3.RIGHT, 0.5))
	_check(is_equal_approx(set_card.yaw, PI * 0.5) and set_card.node.basis.is_equal_approx(Basis(Vector3.UP, PI * 0.5)), "Stays: to the nearest 90° about the vertical, upright")
	_canvas.rebuild(doc.graph)
	# A wire drawn from a node leaves its port the port's own way: Branch's False to the right, not the card's side.
	var branch := _card(int(_block(doc, "branch").get("id", -1)))
	if branch != null:
		var preview := _canvas.get("_preview") as XREGraphWire
		for out: int in 2:
			_canvas.show_connection(branch.id, out, false, branch.node.position + Vector3(0, -0.5, 0.3))
			var leaving := (preview.get_point(1) - preview.get_point(0)).normalized()
			_check(leaving.dot(_canvas.port_direction(branch.id, false, out)) > 0.9, "a wire drawn from Branch's output %d leaves along its pipe: %s" % [out, leaving])
		_canvas.hide_connection()
	# A wire drawn to a node turns its free pins to the hand, and gives them back.
	set_card = set_card_of(doc)
	var free: XREBlueprintRiser.Pin = null
	for pin: XREBlueprintRiser.Pin in set_card.riser.pins:
		if pin.input and pin.mode == XREBlueprintRiser.Mode.BELT and pin.cube != null: free = pin
	if free != null:
		var before := free.angle
		var hand := set_card.node.position + Vector3(sin(before + 2.0), 0, cos(before + 2.0)) * 0.3
		_canvas.reach_pins(set_card.id, hand, true)
		_check(absf(angle_difference(free.angle, before + 2.0)) < 0.05, "a free pin turns to the hand drawing a wire")
		_canvas.hide_connection()
		_check(absf(angle_difference(free.angle, before)) < 0.05, "and back to its place when the wire ends")


## A wire in Riser takes bends (D-192, the author, 2026-12-07), kept in the canvas's meters in its place in
## that space; an elbow pipe's bends are its route's and none are made there.
func _test_bends(doc: XREBlueprintDocument) -> void:
	var s := XREFeatureSettings
	_canvas.rebuild(doc.graph)
	_canvas.set_bends_shown(true)
	# A value wire, else any; its pipe route is no matter to it.
	var edge := -1
	for index: int in doc.graph.edges.size():
		var from := _card(int(doc.graph.edges[index]["from"]))
		if from != null and from.output_types[int(doc.graph.edges[index]["from_port"])] != XREBlueprintGraph.EXEC: edge = index
	_check(edge >= 0, "a wire that is no pipe")
	if edge < 0: return
	var piece := _canvas.wire_pieces(edge)[0]
	var middle := piece.get_point(piece.get_point_count() / 2)
	var pushed := middle + Vector3(0.05, 0.03, 0.04)
	_check(_canvas.insert_bend(edge, 0, middle) == 0 and _canvas.bend_count(edge) == 1 and _canvas.wire_pieces(edge).size() == 2, "Riser: a wire takes a bend")
	_canvas.preview_bend(edge, 0, pushed)
	_check(_canvas.wire_bends(edge)[0].is_equal_approx(pushed), "and it moves")
	_check(_canvas.commit_bends(doc, edge, "Bend Wire"), "and the bend commits as one edit")
	var kept: Variant = XREBlueprintGraph.space_place(doc.graph.edges[edge], XREBlueprintGraph.RISER_SPACE).get("bends")
	_check(kept is PackedVector3Array and (kept as PackedVector3Array).size() == 1 and (kept as PackedVector3Array)[0].is_equal_approx(pushed), "the edge keeps it in the canvas's meters: %s" % kept)
	_check(not doc.graph.edges[edge].has("vr_bends") and doc.graph.validate().is_empty(), "in its place in the Riser space, not as the cards' bend; the graph is valid: %s" % [doc.graph.validate()])
	_canvas.rebuild(doc.graph)
	_check(_canvas.bend_count(edge) == 1 and _canvas.wire_bends(edge)[0].is_equal_approx(pushed), "rebuilt, the wire is bent as it was")
	_canvas.preview_bend(edge, 0, pushed + Vector3(0.1, 0, 0))
	_canvas.reset_bends(doc.graph, edge)
	_check(_canvas.wire_bends(edge)[0].is_equal_approx(pushed), "a drag given up puts the kept bend back")
	_canvas.remove_bend(edge)
	_check(_canvas.commit_bends(doc, edge, "Straighten Wire") and not doc.graph.edges[edge].has(XREBlueprintGraph.VR_SPACES), "straightened, the edge keeps none, and no empty place")
	doc.undo()
	_canvas.rebuild(doc.graph)
	_check(_canvas.bend_count(edge) == 1, "undone, the bend is back")
	doc.undo()
	_canvas.rebuild(doc.graph)
	_check(_canvas.bend_count(edge) == 0, "and undone again, it is gone")
	# Cards and Riser keep their own: a bend of the cards' is not Riser's.
	_canvas.set_space(s.CARDS)
	_canvas.rebuild(doc.graph)
	_canvas.set_bends_shown(true)
	_check(_canvas.bend_count(edge) == 0, "the cards' wire has none of Riser's")
	_canvas.set_space(s.RISER)
	_canvas.rebuild(doc.graph)
	# An elbow pipe's bends are its route's.
	var pipe := -1
	for index: int in doc.graph.edges.size():
		var from := _card(int(doc.graph.edges[index]["from"]))
		if from != null and from.output_types[int(doc.graph.edges[index]["from_port"])] == XREBlueprintGraph.EXEC: pipe = index
	_modes(s.DRAW_IO, s.ENDS_ELBOWS, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)
	_canvas.set_bends_shown(true)
	_check(pipe >= 0 and _canvas.insert_bend(pipe, 0, Vector3.ZERO) == -1 and not _canvas.commit_bends(doc, pipe, "Bend Wire"), "an elbow pipe takes none")
	_check(_canvas.bend_refusal(pipe).begins_with("An elbow pipe"), "and says why: %s" % _canvas.bend_refusal(pipe))
	_modes(s.DRAW_IO, s.ENDS_CURVED, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)
	_canvas.set_bends_shown(true)
	_check(_canvas.insert_bend(pipe, 0, _canvas.wire_pieces(pipe)[0].get_point(1)) == 0, "a curved pipe takes one")
	_canvas.reset_bends(doc.graph, pipe)
	_canvas.set_bends_shown(false)
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)


## The plus and the trash stand upright over a node however it is turned, and Delete icons hides the trash.
func _test_buttons(doc: XREBlueprintDocument) -> void:
	_canvas.rebuild(doc.graph)
	var card := set_card_of(doc)
	var top := card.riser.top + XREBlueprintRiser.BUTTON_HEIGHT
	_check(card.plus_point.is_equal_approx(Vector3(-XREBlueprintRiser.BUTTON_ASIDE, top, 0))
			and card.trash_point.is_equal_approx(Vector3(XREBlueprintRiser.BUTTON_ASIDE, top, 0)), "upright, the plus and the trash over the node")
	var column := _canvas.global_basis * Basis(Vector3.UP, card.yaw)
	# Held clear of the column, so that no node near it takes a ray.
	var middle := card.node.global_position + column.z * 0.5
	var turns: Dictionary[String, Basis] = {
		"upside down": Basis(column.x, PI),
		"on its side": Basis(column.z, PI * 0.5),
		"tipped over": Basis(column.x, PI * 0.5) * Basis(column.y, 1.0),
	}
	for state: String in turns:
		_canvas.turn_held(card.id, turns[state], middle, Vector3.ZERO)
		var trash := card.node.global_transform * card.trash_point
		var plus := card.node.global_transform * card.plus_point
		var highest := -INF
		for index: int in 8: highest = maxf(highest, (card.node.global_transform * card.bounds.get_endpoint(index)).y)
		_check(is_equal_approx(trash.y, plus.y) and trash.y > highest, "%s, the trash and the plus stay over the node: %s %s, its top %s" % [state, trash, plus, highest])
		_check((trash - plus).is_equal_approx(column.x * XREBlueprintRiser.BUTTON_ASIDE * 2.0), "%s, the plus stays left of the trash" % state)
		_check(card.trash.global_basis.orthonormalized().is_equal_approx(column.orthonormalized()), "%s, the trash stands upright" % state)
		card.trash.visible = true
		# From just before the trash: farther out, a node in front would take the ray.
		_canvas.intersect_ray(trash + column.z * 0.03, -column.z, 0.06)
		_check(_canvas.get_hit_id() == card.id and _canvas.get_hit_delete(), "%s, a ray at the trash finds it" % state)
	_canvas.preview_inspect(card.id, middle, Basis(column.x, 2.5), 1.0)
	_check((card.node.global_transform * card.trash_point).y > card.node.global_position.y and card.trash.global_basis.y.normalized().is_equal_approx(Vector3.UP),
			"pulled to the hand and turned, the trash stays up")
	_canvas.preview_inspect(card.id, Vector3.ZERO, Basis.IDENTITY, 0.0)
	_check(card.trash_point.is_equal_approx(Vector3(XREBlueprintRiser.BUTTON_ASIDE, top, 0)), "back in its place, as before")
	_canvas.keep_turn(card.id, Basis(column.x, PI), true)
	_check((card.node.global_transform * card.trash_point).y > card.node.global_position.y, "a node kept upside down keeps its trash over it")
	_canvas.rebuild(doc.graph)
	var s := XREFeatureSettings
	_check(s.get_values(s.DELETE_ICONS) == [s.SHOWN, s.HIDDEN] and s.get_default(s.DELETE_ICONS) == s.SHOWN, "Delete icons: Shown by default, or Hidden")
	_check(_canvas.set_trash_shown(false), "the trash can be hidden")
	_canvas.rebuild(doc.graph)
	card = set_card_of(doc)
	var bare := true
	for other: XREBlueprintCanvas.Card in _cards():
		if other.trash.get_child_count() > 0: bare = false
	_check(bare, "hidden, no node has a trash")
	card.trash.visible = true
	var at := card.node.global_transform * card.trash_point
	_canvas.intersect_ray(at + column.z * 0.03, -column.z, 0.06)
	_check(not _canvas.get_hit_delete(), "and a ray where it was deletes nothing")
	_canvas.set_trash_shown(true)
	_canvas.rebuild(doc.graph)
	_check(set_card_of(doc).trash.get_child_count() == 1, "shown again")


## Turn grid: a node let go snaps to the nearest yaw, pitch and roll in steps, and its column's turn in them.
func _test_turn_grid(doc: XREBlueprintDocument) -> void:
	var s := XREFeatureSettings
	_check(s.get_values(s.TURN_GRID) == [s.OFF, s.GRID_45, s.GRID_22] and s.get_default(s.TURN_GRID) == s.OFF, "Turn grid: Off by default, 45° or 22.5°")
	for step: float in [PI / 4.0, PI / 8.0]:
		var wanted := Basis.from_euler(Vector3(step, step * 2.0, -step))
		var near := Basis(Vector3(1, 2, 3).normalized(), 0.08) * wanted
		_check(XREBlueprintRiser.grid_turn(near, step).is_equal_approx(wanted), "a turn near a step of %.1f° snaps to it" % rad_to_deg(step))
		_check(XREBlueprintRiser.grid_turn(Basis.IDENTITY, step).is_equal_approx(Basis.IDENTITY), "an upright node stays upright")
	_canvas.rebuild(doc.graph)
	var card := set_card_of(doc)
	var id := card.id
	var column := Basis(Vector3.UP, card.yaw)
	_canvas.preview_carry(id, Basis(column.x, deg_to_rad(52.0)), card.node.global_position + Vector3(0, 0, 0.5), Vector3.ZERO)
	var middle := card.node.position
	_canvas.snap_turn(id, PI / 4.0)
	_check(card.node.basis.is_equal_approx(Basis(column.x, PI / 4.0) * column) and card.node.position.is_equal_approx(middle),
			"a node tipped 52° snaps to 45° about its middle")
	_check(_canvas.commit_move(doc, id), "and commits")
	_canvas.rebuild(doc.graph)
	_check(_card(id).node.basis.is_equal_approx(Basis(column.x, PI / 4.0) * column), "kept snapped")
	doc.undo()
	_canvas.rebuild(doc.graph)


## Graph detail By distance on Riser nodes (item 9): flags and values go past 1.2 m, the name past 1.6 m, the
## node into the distant mesh past 5.6 m.
func _test_levels(doc: XREBlueprintDocument) -> void:
	_canvas.set_detail(XREFeatureSettings.BY_DISTANCE, XREFeatureSettings.NORMAL)
	_canvas.rebuild(doc.graph)
	var card := set_card_of(doc)
	var flag: XREBlueprintRiser.Pin = null
	for pin: XREBlueprintRiser.Pin in card.riser.pins:
		if pin.flag != null and pin.mode == XREBlueprintRiser.Mode.BELT: flag = pin
	for step: Array in [[0.5, 0], [1.4, 1], [1.9, 2], [7.0, 3], [0.5, 0]]:
		_canvas.face_user(_canvas.to_global(card.node.position + Vector3(0, 0, step[0] as float)))
		_canvas.settle_levels()
		_check(_canvas.get_level(card.id) == step[1], "at %.1f m the node is at level %d: %d" % [step[0], step[1], _canvas.get_level(card.id)])
	_canvas.face_user(_canvas.to_global(card.node.position + Vector3(0, 0, 1.4)))
	_canvas.settle_levels()
	var hidden := (_canvas.call("_level_hidden", card) as Array)
	_check(flag != null and hidden.has(flag.flag.get_child(0)) and not hidden.has(card.riser.faces[0]), "level 1 hides the flags, not the name")
	_canvas.set_detail(XREFeatureSettings.FULL, XREFeatureSettings.NORMAL)


func set_card_of(doc: XREBlueprintDocument) -> XREBlueprintCanvas.Card:
	return _card(int(_block(doc, "set_variable").get("id", -1)))


func _names_shown(card: XREBlueprintCanvas.Card) -> int:
	var count := 0
	for label: Label3D in card.riser.faces:
		if label.visible: count += 1
	return count


func _icon_of(card: XREBlueprintCanvas.Card) -> Node:
	return card.riser.icon


## Copies pasted in Riser stand round the hand as their blocks stand; the clipboard's blocks keep theirs.
func _test_copies(doc: XREBlueprintDocument) -> void:
	_canvas.rebuild(doc.graph)
	# The name of a node under a ray, near too, over it (the mockup's tip under the ray); gone with the ray.
	var named := set_card_of(doc)
	_canvas.hover_actions(named.id, false, false, true)
	_check(_canvas.tip_text() == named.riser.full and named.riser.full.contains(" · "), "the ray on a node shows its name in full: '%s'" % _canvas.tip_text())
	_canvas.hover_actions(-1, false, false, true)
	_check(_canvas.tip_text().is_empty(), "and the ray off it takes it away")
	var blocks: Array[Dictionary] = []
	for block: Dictionary in doc.graph.nodes.slice(0, 3): blocks.append(block)
	var point := Vector3(0.5, -0.2, 0.4)
	var copies := _canvas.place_copies(blocks, blocks[0], point)
	var first := XREBlueprintGraph.space_place(copies[0], XREBlueprintGraph.RISER_SPACE).get("position", Vector3.INF) as Vector3
	var second := XREBlueprintGraph.space_place(copies[1], XREBlueprintGraph.RISER_SPACE).get("position", Vector3.INF) as Vector3
	_check(first.is_equal_approx(point), "the first copy stands at the hand: %s" % first)
	_check((second - first).is_equal_approx(_canvas.riser_position(blocks[1]) - _canvas.riser_position(blocks[0])), "the others round it as their blocks stand")
	var own := XREBlueprintGraph.space_place(blocks[0], XREBlueprintGraph.RISER_SPACE).get("position", Vector3.INF) as Vector3
	_check(not own.is_equal_approx(point), "the copied blocks keep their own places")


## Faces of a node [param band] tall as [XRERiserNames] makes them, showing [param text] under an icon.
func _faces_of(text: String, icon_only: bool, turns: bool, band: float = 0.047) -> XRERiserNames:
	var node := Node3D.new()
	root.add_child(node)
	var looks := XRERiserNames.new()
	looks.text = text
	looks.texture = ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8))
	looks.icon_over = true
	looks.icon_only = icon_only
	looks.turns = turns
	looks.prism = Vector2.ONE * XREBlueprintRiser.WIDTH
	looks.band = band
	looks.end_size = looks.prism + Vector2.ONE * 2.0 * XREBlueprintRiser.COLLAR_WIDEN
	looks.top = band * 0.5 + XREBlueprintRiser.COLLAR
	looks.build(node)
	return looks


## Name overflow and Name facing (D-188, the mockup's v3): a face shows a name whole in one line or its icon
## alone; a turned node's names turn by quarters, with a margin of 5° past 45°, its ends among its faces.
func _test_names() -> void:
	var s := XREFeatureSettings
	_check(s.get_values(s.NODE_HEIGHT) == [s.STRETCHES, s.FIXED] and s.get_values(s.STRETCH_FROM) == [s.BOTH_WAYS, s.PULLED_END], "Node height: Stretch, the default, or Fixed; Stretch Both ways or Pulled end")
	_check(s.get_values(s.NODE_SIDES) == [s.STRETCHES, s.FIXED] and s.get_default(s.NODE_SIDES) == s.STRETCHES, "Node sides: Stretch, the default, or Fixed")
	var wide := _faces_of("Tween Property Light Energy", true, true)
	wide.prism.x = XREBlueprintRiser.WIDEST
	wide.end_size.x = XREBlueprintRiser.WIDEST + 2.0 * XREBlueprintRiser.COLLAR_WIDEN
	_check(wide.resize(wide.band, wide.top) and wide.faces[0].name.visible and wide.faces[0].name.text == "Tween Property Light Energy" and not wide.faces[1].name.visible,
			"on a widened node the long name stands whole on its wide faces, the side faces as before")
	_check(is_equal_approx(wide.faces[1].icon.position.x, XREBlueprintRiser.WIDEST * 0.5 + XRERiserNames.ICON_OUT)
			and is_equal_approx(wide.faces[0].icon.position.z, XREBlueprintRiser.WIDTH * 0.5 + XRERiserNames.ICON_OUT), "each face stands out as far as its side: %s, %s" % [wide.faces[1].icon.position, wide.faces[0].icon.position])
	_check(s.get_values(s.NAME_OVERFLOW) == [s.ICON_ONLY, s.ELLIPSIS] and s.get_values(s.NAME_FACING) == [s.AFTER_45, s.ON_FACES], "Name overflow and Name facing")
	_check(s.get_values(s.NAME_TIP) == [s.AUTO, s.AT_RAY, s.OVER_NODE], "Name tip: Auto, At ray or Over node")
	var short := _faces_of("Set Text", true, true)
	var front := short.faces[0]
	_check(front.name.visible and front.name.text == "Set Text" and front.icon.position.y > 0.0 and front.name.position.y < 0.0, "a name that fits stands whole under its icon")
	var long := _faces_of("Tween Property Light Energy", true, true)
	front = long.faces[0]
	_check(not front.name.visible and front.icon.visible and is_zero_approx(front.icon.position.y), "one that doesn't leaves the icon alone")
	var cut := _faces_of("Tween Property Light Energy", false, false)
	_check(cut.faces[0].name.visible and cut.faces[0].name.text.ends_with("…") and cut.faces.size() == 4, "Ellipsis, On faces: the name cut, four faces")
	_check(not cut.lay(Vector3.RIGHT), "On faces: a turned node's names stay with it")
	# Lying on its side, its axes see the vertical along its x.
	_check(long.lay(Vector3.RIGHT) and long.faces[1].way < 0 and long.faces[3].way < 0 and not long.faces[1].icon.visible, "lying, the faces that look up and down show nothing")
	_check(long.faces[0].way == 2 and not long.faces[0].name.visible, "the others turn; at the standard height the long name still doesn't fit")
	_check(long.resize(0.18, 0.104) and long.faces[0].name.visible and long.faces[0].name.text == "Tween Property Light Energy"
			and absf(long.faces[0].name.basis.x.normalized().y) > 0.99, "stretched, it runs along the node, whole")
	var ends := 0
	for face: XRERiserNames.Face in long.faces:
		if face.end and face.way >= 0 and face.icon.visible and face.name == null: ends += 1
	_check(ends == 2, "and the ends that now stand upright show the icon alone")
	var margin := _faces_of("Set Text", true, true)
	margin.lay(Vector3(sin(deg_to_rad(47.0)), cos(deg_to_rad(47.0)), 0))
	_check(margin.faces[0].way == 0, "at 47° a name keeps its way")
	margin.lay(Vector3(sin(deg_to_rad(53.0)), cos(deg_to_rad(53.0)), 0))
	_check(margin.faces[0].way == 2, "at 53° it turns")
	margin.lay(Vector3(sin(deg_to_rad(43.0)), cos(deg_to_rad(43.0)), 0))
	_check(margin.faces[0].way == 2, "and back only past the margin")


## Node height Stretch (D-188): a node with a name made taller by a preview, kept by the move's commit in one
## step, taken back by its undo, up to the tallest; the nodes below stay. Name tip: the plate beside, at the
## ray, or the name over the node.
func _test_stretch(doc: XREBlueprintDocument) -> void:
	var s := XREFeatureSettings
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)
	var card := set_card_of(doc)
	var id := card.id
	var height := card.height
	_check(_canvas.can_stretch(id) and is_equal_approx(_canvas.stretch_limit(id), XREBlueprintRiser.TALLEST - XREBlueprintRiser.HEIGHT), "a Set stretches, up to the tallest")
	var others := {}
	for other: XREBlueprintCanvas.Card in _cards():
		if other.id != id: others[other.id] = other.node.position
	var before := card.node.transform
	_canvas.preview_stretch(id, 0.06, card.node.global_position)
	_check(is_equal_approx(card.height, height + 0.06) and is_equal_approx(card.riser.top * 2.0, height + 0.06) and card.mesh.scale.y > 1.5
			and card.node.transform.is_equal_approx(before), "stretched about its middle, its body with it")
	_canvas.preview_transform(id, before)
	_check(is_equal_approx(card.height, height) and is_equal_approx(card.mesh.scale.y, 1.0), "a cancelled hold takes the height back")
	_canvas.preview_stretch(id, 0.06, card.node.global_position)
	_check(_canvas.commit_move(doc, id), "the stretch commits")
	var place := XREBlueprintGraph.space_place(doc.graph.find_node(id), XREBlueprintGraph.RISER_SPACE)
	_check(is_equal_approx(float(place.get("stretch", 0.0)), 0.06), "its block keeps the stretch: %s" % place.get("stretch"))
	_check(_canvas.sync_placement(doc.graph) and is_equal_approx(_card(id).height, height + 0.06), "shown without a rebuild")
	var stayed := true
	for other: XREBlueprintCanvas.Card in _cards():
		if other.id != id and not other.node.position.is_equal_approx(others[other.id] as Vector3): stayed = false
	_check(stayed, "the nodes round it stay where they stood")
	doc.undo()
	_canvas.sync_placement(doc.graph)
	_check(is_equal_approx(_card(id).height, height), "undo takes the stretch back as one step")
	doc.redo()
	_canvas.rebuild(doc.graph)
	card = _card(id)
	_check(is_equal_approx(card.height, height + 0.06), "a node made anew stands as tall")
	_canvas.set_riser_looks(s.FIXED, s.ICON_ONLY, s.AFTER_45, s.AUTO)
	_canvas.rebuild(doc.graph)
	_check(is_equal_approx(_card(id).height, height) and not _canvas.can_stretch(id), "Fixed: the standard height")
	_canvas.set_riser_looks(s.STRETCHES, s.ICON_ONLY, s.AFTER_45, s.AUTO)
	_canvas.rebuild(doc.graph)
	doc.undo()
	_canvas.rebuild(doc.graph)
	_test_widen(doc)
	_test_front(doc)
	var value := {"kind": "value", "params": {"value": 1.0}}
	_check(not XREBlueprintRiser.can_stretch(value, [], [], s.DIE_AND_SENSOR), "a value doesn't stretch")
	# Carried onto its side, a node's names turn; let go, they stay turned.
	card = _card(id)
	var start := card.node.transform
	_canvas.preview_carry(id, Basis(Vector3.BACK, PI * 0.5), card.node.global_position, Vector3.ZERO)
	var ways := card.riser.looks.get_ways()
	_check(ways.count(-1) == 2 and ways.has(2) or ways.count(-1) == 2 and ways.has(3), "carried onto its side, its faces turn: %s" % str(ways))
	_canvas.preview_transform(id, start)
	_check(card.riser.looks.get_ways().count(0) == 4, "back, they stand again")
	# The tip's plate.
	card = _card(id)
	var head := _canvas.to_global(card.node.position + Vector3(0, 0.05, 0.7))
	_canvas.face_user(head)
	_canvas.hover_actions(id, false, false, true)
	var plate := _canvas.tip_plate()
	_check(plate != null and _canvas.tip_text() == card.riser.full and card.riser.full.begins_with("Set Variable · "), "the plate says the name in full: '%s'" % _canvas.tip_text())
	_check(plate != null and _canvas.tip_side() >= 0 and plate.global_position.distance_to(head) < card.node.global_position.distance_to(head), "Auto: beside the node or over it, towards the head")
	_canvas.set_riser_looks(s.STRETCHES, s.ICON_ONLY, s.AFTER_45, s.AT_RAY)
	_canvas.rebuild(doc.graph)
	card = _card(id)
	var point := card.node.global_position + Vector3(0.01, 0.0, 0.05)
	_canvas.point_tip(point, true)
	_canvas.hover_actions(id, false, false, true)
	plate = _canvas.tip_plate()
	_check(plate != null and plate.global_position.distance_to(point) < 0.07 + plate.size.x, "At ray: by the ray's point")
	_canvas.set_riser_looks(s.STRETCHES, s.ICON_ONLY, s.AFTER_45, s.OVER_NODE)
	_canvas.rebuild(doc.graph)
	card = _card(id)
	_canvas.hover_actions(id, false, false, true)
	_check(_canvas.tip_plate() == null and _canvas.tip_text() == card.riser.name, "Over node: the name over it, as before")
	_canvas.hover_actions(-1, false, false, true)
	_check(_canvas.tip_text().is_empty(), "and the ray off it takes it away")
	_canvas.set_riser_looks(s.STRETCHES, s.ICON_ONLY, s.AFTER_45, s.AUTO)
	_canvas.rebuild(doc.graph)


## Node sides Stretch (D-189): a node with a name made wider and deeper apart by a preview, kept by the
## move's commit in one step, up to the widest; Fixed keeps it standard; a narrower node holds a pinned
## connector on its end and gives it back its place.
func _test_widen(doc: XREBlueprintDocument) -> void:
	var s := XREFeatureSettings
	var card := set_card_of(doc)
	var id := card.id
	var width := card.width
	var most := XREBlueprintRiser.WIDEST - XREBlueprintRiser.WIDTH
	_check(_canvas.can_widen(id) and is_equal_approx(_canvas.widen_limit(id), most), "a Set widens, up to the widest")
	var before := card.node.transform
	_canvas.preview_widen(id, Vector2(0.05, 1.0), card.node.global_position)
	var box := (card.mesh.mesh as BoxMesh).size
	_check(is_equal_approx(card.width, width + 0.05) and is_equal_approx(box.x, XREBlueprintRiser.WIDTH + 0.05) and is_equal_approx(box.z, XREBlueprintRiser.WIDEST)
			and is_equal_approx(card.bounds.size.z, card.riser.half.y * 2.0) and card.node.transform.is_equal_approx(before),
			"wider and deeper apart, the depth held to the widest: %s %s" % [box, card.bounds.size])
	_canvas.preview_transform(id, before)
	_check(is_equal_approx(card.width, width) and is_equal_approx((card.mesh.mesh as BoxMesh).size.x, XREBlueprintRiser.WIDTH), "a cancelled hold takes the width back")
	_canvas.preview_widen(id, Vector2(0.05, 0.02), card.node.global_position)
	var version := doc.history.get_version()
	_check(_canvas.commit_move(doc, id) and doc.history.get_version() == version + 1, "the widening commits in one step")
	var place := XREBlueprintGraph.space_place(doc.graph.find_node(id), XREBlueprintGraph.RISER_SPACE)
	_check((place.get("widen", Vector2.ZERO) as Vector2).is_equal_approx(Vector2(0.05, 0.02)) and not place.has("stretch"), "its block keeps its width and depth: %s" % place.get("widen"))
	_check(_canvas.sync_placement(doc.graph) and is_equal_approx(_card(id).width, width + 0.05), "shown without a rebuild")
	doc.undo()
	_canvas.sync_placement(doc.graph)
	_check(is_equal_approx(_card(id).width, width), "undo takes it back")
	doc.redo()
	_canvas.rebuild(doc.graph)
	_check(is_equal_approx(_card(id).width, width + 0.05) and is_equal_approx(_card(id).riser.size.y, XREBlueprintRiser.WIDTH + 0.02), "a node made anew stands as wide")
	_canvas.set_riser_looks(s.STRETCHES, s.ICON_ONLY, s.AFTER_45, s.AUTO, s.FIXED)
	_canvas.rebuild(doc.graph)
	_check(is_equal_approx(_card(id).width, width) and not _canvas.can_widen(id) and _canvas.can_stretch(id), "Node sides Fixed: the standard width, the height still to give")
	_canvas.set_riser_looks(s.STRETCHES, s.ICON_ONLY, s.AFTER_45, s.AUTO)
	_canvas.rebuild(doc.graph)
	# A connector pinned far out on the wide end, then the node narrowed in the hands and let go as it was.
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc, s.CONNECTORS)
	card = _card(id)
	var far := Vector2(card.riser.end_limit.x, 0.0)
	_check(_canvas.commit_spot(doc, id, 0, true, far), "a connector pinned on the wide end's rim")
	_canvas.sync_placement(doc.graph)
	card = _card(id)
	before = card.node.transform
	_canvas.preview_widen(id, Vector2.ZERO, card.node.global_position)
	var held := _canvas.pin_spot(id, 0, true)
	_check(absf(held.x - XRERiserEnds.limit(XREBlueprintRiser.WIDTH)) < 0.0001, "narrowed, the end holds it: %s" % held)
	# Frames without a preview settle the held nodes; the stretched one's tags keep their text on their plates.
	_canvas.call("_settle")
	var alone := 0
	var texts := 0
	for pin: XREBlueprintRiser.Pin in card.riser.pins:
		if pin.flag == null: continue
		for label: Node in pin.flag.get_node(^"Board").find_children("*", "Label3D", false, false):
			texts += 1
			if (label as Label3D).layers != 0: alone += 1
	_check(texts > 0 and alone == 0, "a stretched node's tags merge their text with their plates: %d of %d drawn alone" % [alone, texts])
	_canvas.preview_transform(id, before)
	_check(_canvas.pin_spot(id, 0, true).distance_to(far) < 0.0002, "and the cancelled hold gives it its place back: %s" % _canvas.pin_spot(id, 0, true))
	doc.undo()
	doc.undo()
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)
	# A node of its own, unwired, widened: its free belt pins stand on its rectangle's corners.
	doc.add_block("for_each", Vector2(1800, 1400))
	var loose := int((doc.graph.nodes.back() as Dictionary)["id"])
	_canvas.rebuild(doc.graph)
	var lone := _card(loose)
	_canvas.preview_widen(loose, Vector2(0.09, 0.0), lone.node.global_position)
	var belted := 0
	var cornered := 0
	for pin: XREBlueprintRiser.Pin in lone.riser.pins:
		if pin.mode != XREBlueprintRiser.Mode.BELT or not pin.input: continue
		belted += 1
		for quarter: int in 4:
			if absf(angle_difference(pin.angle, XRERiserBelts.corner_angle(quarter, lone.riser.half))) < 0.001: cornered += 1
	_check(belted > 0 and cornered == belted and lone.riser.half.x > lone.riser.half.y,
			"a widened node's free belt pins stand on its corners: %d of %d" % [cornered, belted])
	_canvas.preview_transform(loose, lone.node.transform)
	_canvas.end_stretch()
	doc.undo()
	_canvas.rebuild(doc.graph)


## Focus Front on a node with volume (D-191): its parts keep their depth test and are drawn after a cover
## that takes the depth under it back; its text stays over them; out of focus it is as before.
func _test_front(doc: XREBlueprintDocument) -> void:
	var id := set_card_of(doc).id
	var modes := _canvas.get_focus_modes()
	_canvas.set_focus_modes(XREFeatureSettings.FRONT, XREFeatureSettings.DIM)
	var card := _card(id)
	var plain := card.mesh.material_override
	var order := card.mesh.sorting_offset
	_canvas.set_focus(Vector3i(id, -1, -1))
	var body := card.mesh.material_override as StandardMaterial3D
	var edges := card.frame.material_override as StandardMaterial3D
	var cover := card.node.get_node_or_null(NodePath(XREBlueprintFocus.COVER)) as MeshInstance3D
	_check(body != null and not body.no_depth_test and edges != null and not edges.no_depth_test, "Front: a solid node keeps its depth test")
	_check(cover != null and cover.visible and cover.sorting_offset < card.mesh.sorting_offset and card.mesh.sorting_offset < XREBlueprintFocus.TOP_SORTING,
			"Front: its cover is drawn before its parts, they before what lies over them")
	var texts := card.node.find_children("*", "Label3D", true, false)
	var over := 0
	for label: Node in texts:
		if (label as Label3D).no_depth_test and (label as Label3D).sorting_offset > card.mesh.sorting_offset: over += 1
	_check(not texts.is_empty() and over == texts.size(), "Front: its text lies over its parts: %d of %d" % [over, texts.size()])
	if cover == null: return
	# D-196: ALPHA written as a constant hung Quest 2's GPU at the cover's first draw; a uniform's zero doesn't.
	var look := cover.material_override as ShaderMaterial
	var code := look.shader.code if look != null and look.shader != null else ""
	var constant := RegEx.create_from_string("ALPHA\\s*=\\s*[-+]?[0-9.]+\\s*;").search(code)
	var seen: Variant = look.get_shader_parameter(&"seen") if look != null else null
	_check(code.contains("uniform float seen = 0.0;") and code.contains("ALPHA = seen;") and constant == null
			and (seen == null or (seen is float and is_zero_approx(seen as float))),
			"Front: the cover's alpha is a uniform's zero, not a constant")
	var covered := cover.transform * AABB(Vector3.ONE * -0.5, Vector3.ONE)
	_check(covered.encloses(card.mesh.transform * card.mesh.get_aabb()), "Front: the cover holds the body: %s" % covered)
	_canvas.preview_widen(id, Vector2(0.05, 0.0), card.node.global_position)
	var wider := cover.transform * AABB(Vector3.ONE * -0.5, Vector3.ONE)
	_check(wider.size.x > covered.size.x + 0.04, "Front: the cover widens with the node: %.3f, %.3f" % [covered.size.x, wider.size.x])
	_canvas.preview_transform(id, card.node.transform)
	_canvas.end_stretch()
	_canvas.set_focus(Vector3i(-1, -1, -1))
	_check(not cover.visible and card.mesh.material_override == plain and is_equal_approx(card.mesh.sorting_offset, order), "Front: out of focus as before")
	_canvas.set_focus_modes(modes[0], modes[1])


## With each kind of ports, every node that stretches: stretched in the hands, taller or wider and deeper, it
## is what it is when made anew so, and a hold cancelled or the stretch undone puts every part back.
func _test_stretched_as_new() -> void:
	var s := XREFeatureSettings
	var doc := XREBlueprintDocument.new()
	_check(doc.open_graph("res://benchmarks/blueprint_door.tres"), "the door's graph opens to stretch")
	var at := Vector2(900, 500)
	for kind: String in ["sequence", "switch", "for_each", "signal", "branch", "get_property", "set_property", "entry", "return"]:
		doc.insert_block(XREBlueprintGraph.make_node(0, kind, at), at)
		at.x += 320.0
	_canvas.set_space(s.RISER)
	_canvas.set_riser_looks(s.STRETCHES, s.ICON_ONLY, s.AFTER_45, s.AUTO)
	for variant: Array in [["belts", s.BELTS, s.PARTS_AND_TAGS, s.FLUSH], ["parts", s.CONNECTORS, s.PARTS_AND_TAGS, s.FLUSH],
			["long necks", s.CONNECTORS, s.PARTS_AND_TAGS, s.LONG_NECKS], ["tags", s.CONNECTORS, s.TAGS_ONLY, s.FLUSH],
			["ends", s.BELTS, s.PARTS_AND_TAGS, s.FLUSH, s.ENDS_CURVED]]:
		var route: StringName = variant[4] if variant.size() > 4 else s.TO_NEIGHBOUR
		_modes(s.DRAW_IO, route, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc, variant[1] as StringName, variant[2] as StringName, variant[3] as StringName)
		var tried := PackedStringArray()
		var wrong := PackedStringArray()
		for block: Dictionary in doc.graph.nodes.duplicate():
			var id := int(block["id"])
			if _card(id) == null or not _canvas.can_stretch(id): continue
			var kind := str(block["kind"])
			tried.append(kind)
			for way: String in ["taller", "wider and deeper"]:
				var card := _card(id)
				var home := card.node.transform
				var standard := _part_boxes(card)
				_stretch_by(id, way, card.node.global_position)
				var carried := _part_boxes(card)
				_canvas.preview_transform(id, home)
				_note(wrong, kind, way + " cancelled", _missing(standard, _part_boxes(card)))
				_stretch_by(id, way, card.node.global_position)
				# Where it is: a node let go by a column would snap to its axis (item 6).
				_canvas.commit_column(doc, [id])
				_canvas.end_stretch()
				_canvas.sync_placement(doc.graph)
				doc.undo()
				_canvas.sync_placement(doc.graph)
				_note(wrong, kind, way + " undone", _missing(standard, _part_boxes(_card(id))))
				doc.redo()
				_canvas.rebuild(doc.graph)
				_note(wrong, kind, way + " made anew", _missing(_part_boxes(_card(id)), carried))
				doc.undo()
				_canvas.rebuild(doc.graph)
		_check(tried.size() >= 5 and wrong.is_empty(), "%s: %s stretch whole; not: %s" % [variant[0], ", ".join(tried), "; ".join(wrong)])
	_modes(s.DRAW_IO, s.TO_NEIGHBOUR, s.COLUMNS, s.ICON_AND_NAME, s.DIE_AND_SENSOR, doc)


## Stretches the held node [param id] one [param way] by a preview, its middle at [param middle].
func _stretch_by(id: int, way: String, middle: Vector3) -> void:
	if way == "taller": _canvas.preview_stretch(id, 0.06, middle)
	else: _canvas.preview_widen(id, Vector2(0.05, 0.03), middle)


## Adds to [param wrong] what of a [param kind] node is [param missing] when [param state].
func _note(wrong: PackedStringArray, kind: String, state: String, missing: PackedStringArray) -> void:
	if not missing.is_empty(): wrong.append("%s %s: %s" % [kind, state, ", ".join(missing.slice(0, 3))])


## The boxes of a card's own parts in its node's space, merges and hidden ones left out (a name or an icon a
## face doesn't show may keep the place it had), with their classes and names.
func _part_boxes(card: XREBlueprintCanvas.Card) -> Array[Array]:
	var into: Array[Array] = []
	var back := card.node.global_transform.affine_inverse()
	for child: Node in card.node.find_children("*", "VisualInstance3D", true, false):
		var part := child as VisualInstance3D
		if child.has_meta(XRECardMerge.MERGED) or not part.visible: continue
		var text := (part as Label3D).text if part is Label3D else ""
		into.append([(back * part.global_transform) * part.get_aabb(), "%s '%s' of %s" % [part.get_class(), text if not text.is_empty() else str(part.name), part.get_parent().name]])
	return into


## What of [param expected] has no box within half a millimetre among [param among].
func _missing(expected: Array[Array], among: Array[Array]) -> PackedStringArray:
	var left := among.duplicate()
	var missing := PackedStringArray()
	for entry: Array in expected:
		var box := entry[0] as AABB
		var found := -1
		for index: int in left.size():
			var other := (left[index] as Array)[0] as AABB
			if other.position.distance_to(box.position) < 0.0005 and other.end.distance_to(box.end) < 0.0005:
				found = index
				break
		if found >= 0:
			left.remove_at(found)
			continue
		# The nearest of its size, to say how far off it stands.
		var near := Vector3.INF
		for other: Array in left:
			var at := (other[0] as AABB).get_center()
			if (other[0] as AABB).size.distance_to(box.size) < 0.0005 and at.distance_to(box.get_center()) < near.distance_to(box.get_center()): near = at
		missing.append("%s at %s size %s, nearest %s" % [entry[1], box.get_center(), box.size, near])
	if missing.is_empty() and not left.is_empty(): missing.append("%d parts more than made anew" % left.size())
	return missing


## Back to Cards: the cards where they were.
func _test_back_to_cards(doc: XREBlueprintDocument) -> void:
	_check(_canvas.set_space(XREFeatureSettings.CARDS), "the canvas switches back to Cards")
	_canvas.rebuild(doc.graph)
	var card := _card(int(doc.graph.nodes[0]["id"]))
	_check(card.riser == null and card.node.position.is_equal_approx(_canvas.position_from_block(doc.graph.nodes[0])), "a card stands at its card's place again")
	# Pasted among cards, a copy has no Riser place: Riser's layout gives it one.
	var placed := doc.graph.nodes[0].duplicate(true)
	XREBlueprintGraph.set_space_value(placed, XREBlueprintGraph.RISER_SPACE, "position", Vector3(1, 2, 3))
	var copies := _canvas.place_copies([placed], placed, Vector3.ZERO)
	_check(not XREBlueprintGraph.space_place(copies[0], XREBlueprintGraph.RISER_SPACE).has("position"), "a copy pasted among cards loses its Riser place")
