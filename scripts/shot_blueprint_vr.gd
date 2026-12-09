@tool
extends Node
## Screenshots of the spatial graph as the headset shows it, for looking at by
## eye: a windowed editor (not headless, no XR) with fake controllers opens the
## graph of the selected object and saves views from the head to
## build/shots/. The plugin runs it with `-- --xre-shot-blueprint-vr`; it keeps
## the editor's saved feature settings, so the shots show what the user sees.
## The graph is the user's own: every edit the clicks make is undone before
## the editor quits, since the graph saves its draft on the way out.

const SIZE := Vector2i(1600, 1200)
const FOLDER := "res://build/shots"

var _document: XREDocument
var _service: XREBlueprints
var _rig: XRERig
var _viewport: SubViewport
var _right: XRControllerTracker
var _left: XRControllerTracker


func _init(document: XREDocument) -> void:
	_document = document


func _ready() -> void:
	_run.call_deferred()


func _frames(count: int = 3) -> void:
	for frame: int in count: await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image := _viewport.get_texture().get_image()
	image.save_png(FOLDER + "/" + name + ".png")
	print("shot_blueprint_vr: ", ProjectSettings.globalize_path(FOLDER + "/" + name + ".png"))


## Points the right hand's ray at [param point] from [param front] of it.
func _aim(point: Vector3, front: Vector3) -> void:
	_right.set_pose(&"aim", Transform3D(Basis.looking_at(-front), point + front * 0.4), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)


## Puts the head at [param from], looking at [param at].
func _look(from: Vector3, at: Vector3) -> void:
	_rig.camera.global_transform = Transform3D(Basis.looking_at(at - from, Vector3.UP), from)


## D-115: the graph from its side and from behind, where Card mirror and Node
## back lay the cards out as a mirror's; the head back where it was.
func _shot_sides(head: Vector3, cards: Array) -> void:
	if cards.is_empty(): return
	var center := Vector3.ZERO
	for card: XREBlueprintCanvas.Card in cards: center += card.node.global_position
	center /= cards.size()
	var away := head - center
	away.y = 0.0
	for step: Array in [["25_side", PI * 0.5], ["25b_behind", PI * 0.8], ["25c_back", PI]]:
		_look(center + away.rotated(Vector3.UP, step[1] as float) + Vector3.UP * (head.y - center.y), center)
		await _frames(4)
		await _shot(step[0] as String)
	# From where the graph reads left to right: square to the sum of its wires'
	# directions, 1 m out from its cards' nearest edge.
	var bases: Dictionary[int, Vector3] = {}
	var middle := Vector3.ZERO
	for card: XREBlueprintCanvas.Card in cards:
		bases[card.id] = card.base
		middle += card.base
	middle /= cards.size()
	var flow := Vector3.ZERO
	for edge: Dictionary in _service.blueprint.graph.edges:
		if not bases.has(edge["from"]) or not bases.has(edge["to"]): continue
		var step: Vector3 = bases[edge["to"]] - bases[edge["from"]]
		step.y = 0.0
		if not step.is_zero_approx(): flow += step.normalized()
	flow = flow.normalized() if not flow.is_zero_approx() else Vector3.RIGHT
	var forward := Vector3(flow.z, 0, -flow.x)
	var nearest := 0.0
	for point: Vector3 in bases.values(): nearest = minf(nearest, (point - middle).dot(forward))
	var canvas := _service.canvas
	var view := middle + forward * (nearest - 1.0)
	view.y = middle.y + 0.12
	_look(canvas.to_global(view), canvas.to_global(middle))
	await _frames(4)
	await _shot("25d_view")
	_look(head, center)
	await _frames(4)


## D-093: the palette's tiles and task chips, the ring at a card's plus, the
## next-block suggestions there and the copy button; the user's settings back.
func _shot_d090(head: Vector3, host: Node3D) -> void:
	var keys: Array[StringName] = [XREFeatureSettings.BLOCK_PALETTE, XREFeatureSettings.PALETTE_GROUPS, XREFeatureSettings.NEXT_SUGGESTIONS, XREFeatureSettings.BLOCK_COPY]
	var saved: Dictionary[StringName, StringName] = {}
	for key: StringName in keys: saved[key] = _document.features.get_value(key)
	var panels := _service.panels
	var card: int = _service.blueprint.graph.nodes[0]["id"] if not _service.blueprint.graph.nodes.is_empty() else -1
	_document.features.set_value(XREFeatureSettings.NEXT_SUGGESTIONS, XREFeatureSettings.OFF)
	for groups: StringName in [XREFeatureSettings.SOURCES, XREFeatureSettings.TASKS]:
		_document.features.set_value(XREFeatureSettings.BLOCK_PALETTE, XREFeatureSettings.TILES)
		_document.features.set_value(XREFeatureSettings.PALETTE_GROUPS, groups)
		if card >= 0: _service.call("_show_block_palette", card)
		else: _service.open_block_menu()
		await _frames(6)
		var window := panels.find_window(XREBlueprintPaletteTab)
		if window != null:
			_look(window.global_position + window.global_basis.z * 0.7, window.global_position)
			await _shot("17b_tiles_%s" % groups)
		_service.close_block_palette()
		await _frames(3)
	_document.features.set_value(XREFeatureSettings.PALETTE_GROUPS, XREFeatureSettings.SOURCES)
	if card >= 0:
		var plus := _service.canvas.plus_position(card)
		_document.features.set_value(XREFeatureSettings.BLOCK_PALETTE, XREFeatureSettings.RING)
		_service.call("_show_block_palette", card)
		await _frames(4)
		var ring := _service.get("_choice") as XREBlueprintRing
		_look(head, plus)
		await _shot("17c_ring")
		if ring != null and ring.is_open():
			ring.open_sector(XREBlueprintRing.ORDER.find("Flow"))
			await _shot("17d_ring_flow")
		_service.call("_close_inputs")
		_document.features.set_value(XREFeatureSettings.BLOCK_PALETTE, XREFeatureSettings.LIST)
		_document.features.set_value(XREFeatureSettings.NEXT_SUGGESTIONS, XREFeatureSettings.ON)
		_service.call("_show_block_palette", card)
		await _frames(4)
		_look(head, plus)
		await _shot("17e_suggestions")
		_service.call("_close_inputs")
		_document.features.set_value(XREFeatureSettings.BLOCK_COPY, XREFeatureSettings.ON)
		await _frames(4)
		_look(head, host.global_position)
		await _shot("17f_copy_button")
		# The copy on its way: a stand-in that looks as the card does (D-114).
		# The trigger held with the ray off the graph, so the copy follows it and nothing else takes it.
		if card >= 0:
			_aim(Vector3(-50, 1.6, -1), Vector3.BACK)
			_right.set_input(&"trigger", 1.0)
			await _frames()
			_service.call("_start_copy", card, _rig.right_hand, _service.canvas.to_global(_service.canvas.get_block_position(card)))
			_service.set("_drag_distance", 0.5)
			await _frames(4)
			var ghost := _service.get("_ghost") as Node3D
			if ghost != null: _look(ghost.global_position + ghost.global_basis.z.normalized() * 0.35, ghost.global_position)
			await _shot("17g_copy_stand_in")
			_service.call("_end_drag", false)
			_right.set_input(&"trigger", 0.0)
			_aim(Vector3(-50, 0, 0), Vector3.BACK)
			await _frames()
	for key: StringName in keys: _document.features.set_value(key, saved[key])
	await _frames(3)


## D-140: Switch, Sequence, Break Vector4 and Make Transform3D, each in focus,
## then with the ray on its second output's name, which keeps its × or eye.
func _shot_pins() -> void:
	var switch := XREBlueprintGraph.make_switch(0, "int", Vector2.ZERO)
	# A third case with a long value, as the author's.
	switch["params"]["cases"] = 3
	switch["params"]["case_2"] = 194513308
	var blocks: Array[Dictionary] = [switch, XREBlueprintGraph.make_node(0, "sequence", Vector2.ZERO)]
	for action: Dictionary in XREBlueprintActions.new().call("_struct_actions") as Array:
		if action["id"] in ["struct:break:Vector4", "struct:make:Transform3D"]: blocks.append(action["block"])
	for index: int in blocks.size():
		_service.call("_add_from_menu", {"id": "shot:pins_%d" % index, "title": XREBlueprintGraph.title(blocks[index]), "target": null, "block": blocks[index]})
		await _frames(6)
		var added_id: int = _service.blueprint.graph.nodes.back()["id"]
		var card: XREBlueprintCanvas.Card = null
		for each: XREBlueprintCanvas.Card in _service.canvas.get("_cards") as Array:
			if each.id == added_id: card = each
		if card == null: continue
		var face := card.node.global_transform
		var front := face.basis.z.normalized()
		_look(face.origin + front * 0.3, face.origin)
		_aim(face.origin, front)
		await _shot("30_pins_%d_focus" % index)
		var pins := card.inputs if card.pin_input else card.outputs
		if card.pin_marks.size() > 1 and pins.size() > 1:
			var mark := card.pin_marks[1].position if card.pin_marks[1] != null else pins[1]
			_aim(card.node.to_global((mark + Vector3(pins[1].x, pins[1].y, mark.z)) * 0.5), front)
			await _shot("30_pins_%d_name" % index)
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
		_service.blueprint.undo()
		await _frames(3)


## Mean script time of the next frames, in ms, printed with [param label].
func _time_frames(label: String, count: int = 120) -> void:
	var sum := 0.0
	for frame: int in count:
		await get_tree().process_frame
		sum += Performance.get_monitor(Performance.TIME_PROCESS)
	print("shot_blueprint_vr: %s: process %.2f ms mean over %d frames" % [label, sum / count * 1000.0, count])


func _dump(node: Node, depth: int) -> void:
	var line := "  ".repeat(depth) + "%s [%s]" % [node.name, node.get_class()]
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		var material := (node as MeshInstance3D).material_override
		if material == null and mesh != null and mesh.get_surface_count() > 0: material = mesh.surface_get_material(0)
		line += " mesh=%s tris=%d vis=%s" % [mesh.get_class() if mesh != null else "-", mesh.get_faces().size() / 3 if mesh != null else 0, (node as Node3D).visible]
		if material is BaseMaterial3D: line += " std alpha=%d prio=%d color=%s" % [(material as BaseMaterial3D).transparency, material.render_priority, (material as BaseMaterial3D).albedo_color]
		elif material is ShaderMaterial: line += " shader prio=%d" % material.render_priority
	elif node is Label3D:
		line += " text='%s' vis=%s" % [(node as Label3D).text, (node as Node3D).visible]
	elif node is Node3D:
		line += " vis=%s" % (node as Node3D).visible
	print("DUMP ", line)
	for child: Node in node.get_children(): _dump(child, depth + 1)


## XRE_SHOT_ONLY=stats: what the open graph costs to draw, as the headset's
## renderer sees it (nodes by class, transparent surfaces, draw calls).
func _stats() -> void:
	await _frames(20)
	await _time_frames("graph open")
	var counts: Dictionary[String, int] = {}
	var transparent := 0
	var surfaces := 0
	var stack: Array[Node] = [_service]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		counts[node.get_class()] = counts.get(node.get_class(), 0) + 1
		for child: Node in node.get_children(): stack.push_back(child)
		if node is GeometryInstance3D and (node as GeometryInstance3D).visible:
			surfaces += 1
			var material := (node as GeometryInstance3D).material_override
			if node is MeshInstance3D and material == null: material = (node as MeshInstance3D).get_active_material(0)
			if node is Label3D or (material is BaseMaterial3D and (material as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED): transparent += 1
	print("shot_blueprint_vr: nodes by class: ", counts)
	var names: Dictionary[String, int] = {}
	var all: Array[Node] = [_service.canvas]
	while not all.is_empty():
		var each: Node = all.pop_back()
		for child: Node in each.get_children(): all.push_back(child)
		if each is GeometryInstance3D and (each as GeometryInstance3D).is_visible_in_tree():
			var key := each.get_class() + " " + String(each.name).rstrip("0123456789@")
			names[key] = names.get(key, 0) + 1
			if each is MeshInstance3D and (each as MeshInstance3D).mesh != null and key.contains("@MeshInstance3D"):
				var mesh := (each as MeshInstance3D).mesh
				var detail := "%s surfaces=%d verts=%d" % [mesh.get_class(), mesh.get_surface_count(), mesh.get_faces().size()]
				names[detail] = names.get(detail, 0) + 1
	var drawn: Dictionary[String, int] = {}
	var walk: Array[Node] = [_service.canvas]
	while not walk.is_empty():
		var each: Node = walk.pop_back()
		for child: Node in each.get_children(): walk.push_back(child)
		if not (each is GeometryInstance3D) or not (each as GeometryInstance3D).is_visible_in_tree(): continue
		var kind := each.get_class()
		if each is Label3D:
			if (each as Label3D).text.is_empty(): continue
			kind = "Label3D"
		elif each is MeshInstance3D:
			var m := (each as MeshInstance3D).mesh
			kind = "Mesh " + (m.get_class() if m != null else "-") + (" shader" if (each as MeshInstance3D).material_override is ShaderMaterial or (m != null and m.get_surface_count() > 0 and m.surface_get_material(0) is ShaderMaterial) else "")
		drawn[kind] = drawn.get(kind, 0) + 1
	print("shot_blueprint_vr: drawn objects by kind: ", drawn)
	print("shot_blueprint_vr: visible geometry by name: ", names)
	if OS.has_environment("XRE_DUMP_CARD"):
		var cards := _service.canvas.get("_cards") as Array
		var card := cards[int(OS.get_environment("XRE_DUMP_CARD")) % cards.size()] as XREBlueprintCanvas.Card
		_dump(card.node, 0)
	var views: Array[Node] = _rig.find_children("*", "SubViewport", true, false)
	for view: Node in views:
		var sub := view as SubViewport
		print("shot_blueprint_vr: subviewport %s size %s update %d in tree visible %s parent %s" % [sub.get_path(), sub.size, sub.render_target_update_mode, (sub.get_parent() as Node3D).is_visible_in_tree() if sub.get_parent() is Node3D else "n/a", sub.get_parent().name])
	print("shot_blueprint_vr: visible geometry instances %d, transparent or text %d" % [surfaces, transparent])
	_service.close_graph()
	await _time_frames("graph closed")
	print("shot_blueprint_vr: draw calls %d, objects %d, primitives %d" % [
		_viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		_viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
		_viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])


## Draw calls of the view now, after a few frames.
func _draw_calls() -> int:
	await _frames(4)
	await RenderingServer.frame_post_draw
	return _viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)


## XRE_SHOT_ONLY=numbers (D-199): a Delay's seconds on the drums in 3D, flat
## and on the clock face, close and from the side; a signed number with its
## sign drum; a lit drum and ±; the drums for a vector's component and a 3D
## color's channel; the view's draw calls with the input closed and open. The
## user's settings back after.
func _shot_numbers(head: Vector3, host: Node3D) -> void:
	var features := _document.features
	var saved := {}
	for key: StringName in [XREFeatureSettings.NUMBER_INPUT, XREFeatureSettings.VALUE_INPUT, XREFeatureSettings.COLOR_INPUT]: saved[key] = features.get_value(key)
	features.set_value(XREFeatureSettings.VALUE_INPUT, XREFeatureSettings.PLUGS)
	_service.add_block("delay")
	await _frames(6)
	var delay: int = _service.blueprint.graph.nodes.back()["id"]
	_service.call("_set_token", delay, "seconds", 1.5, "Set Token")
	await _frames(6)
	var number := _service.get("_number") as XREBlueprintNumberInput
	var token := _service.canvas.token_transform(delay, "seconds").origin
	var front := _card_of(delay).node.global_basis.z.normalized()
	var eye := token + front * 0.45 + Vector3(0.03, 0.12, 0.0)
	for mode: StringName in [XREFeatureSettings.DRUMS, XREFeatureSettings.FLAT_DRUMS, XREFeatureSettings.CLOCK]:
		features.set_value(XREFeatureSettings.NUMBER_INPUT, mode)
		_look(eye, token + Vector3(0, 0.1, 0))
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
		var closed := await _draw_calls()
		_service.call("_open_number_token", delay, "seconds", "", 1.5)
		var opened := await _draw_calls()
		print("shot_blueprint_vr: draw calls %s: closed %d, open %d" % [mode, closed, opened])
		await _shot("30_number_%s" % mode)
		var middle := number.global_transform * Vector3(0, number.get_plate_middle(), 0)
		_look(middle + number.global_basis.z * 0.28, middle)
		await _shot("30b_number_%s_close" % mode)
		# Under the ray: a drum lit (the clock: a place), then a +.
		var lit := number.item_of_place(3)
		_aim(number.global_transform * number.point_of(lit), number.global_basis.z.normalized())
		await _shot("30c_number_%s_lit" % mode)
		_aim(number.global_transform * number.point_of(number.item_of_button(XREBlueprintNumberInput.LEFT_ADD)), number.global_basis.z.normalized())
		await _shot("30d_number_%s_plus" % mode)
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
		if mode == XREFeatureSettings.DRUMS:
			_look(middle + number.global_basis.x * 0.25 + number.global_basis.z * 0.12, middle)
			await _shot("30e_number_drums_side")
		_service.call("_end_number", false)
		# A signed number: the sign's drum or cell first.
		var pose := Transform3D(XREPanels.facing(token, head, Vector3.UP), token)
		_service.call("_open_number", {"block": delay, "key": "seconds", "box": ""}, Transform3D(pose.basis, pose.origin + pose.basis.z * XREBlueprintTokenEditor.WIDGET_LEAD), -0.25, NAN)
		middle = number.global_transform * Vector3(0, number.get_plate_middle(), 0)
		_look(middle + number.global_basis.z * 0.3, middle)
		await _shot("30f_number_%s_signed" % mode)
		_service.call("_end_number", false)
		# Opened on a number the graph hasn't: the token shows the graph's again.
		_service.canvas.preview_token(delay, "seconds", 1.5)
	# A vector's Y on the drums, where the keypad stood.
	features.set_value(XREFeatureSettings.NUMBER_INPUT, XREFeatureSettings.DRUMS)
	_service.add_block("set_property")
	await _frames(3)
	var setter: int = _service.blueprint.graph.nodes.back()["id"]
	_service.blueprint.choose_target(setter, host)
	_service.call("_set_token", setter, "property", "position", "Set Token")
	_service.call("_set_token", setter, "value", Vector3(1, 0.5, 0), "Set Token")
	await _frames(3)
	_look(head, host.global_position)
	await _frames()
	_service.call("_open_vector", setter, "value", "", Vector3(1, 0.5, 0))
	await _frames(4)
	_service.vector_panel.get_component_button(1).pressed.emit()
	await _frames(4)
	_look(head, number.global_position)
	await _shot("31_vector_component_drums")
	_service.call("_end_vector", false)
	await _frames(3)
	# A 3D color's R.
	features.set_value(XREFeatureSettings.COLOR_INPUT, XREFeatureSettings.GLOBE)
	_service.add_block("equals")
	await _frames(4)
	var equal: int = _service.blueprint.graph.nodes.back()["id"]
	_service.call("_set_token", equal, "a", Color("3399e6"), "Set Token")
	await _frames(4)
	_look(head, host.global_position)
	await _frames()
	_service.call("_open_color", equal, "a", "", Color("3399e6"))
	await _frames(6)
	_service.color_panel.get_channel_button(0).pressed.emit()
	await _frames(4)
	_look(head, number.global_position)
	await _shot("32_color_channel_drums")
	_service.call("_end_color", false)
	await _frames(3)
	for key: StringName in saved: features.set_value(key, saved[key])


## The graph's own functions (docs/blueprint_functions.md): a call under the
## ray with its open button, the Functions window (D-148), then the body —
## Entry and Return, under the ray with their plus, the badge over the Entry,
## the window under it — and the pure Entry.
func _shot_functions() -> void:
	var blueprint := _service.blueprint
	var name := blueprint.create_function(false, "open_door")
	blueprint.add_function_pin(name, true)
	blueprint.add_function_pin(name, false)
	# Deep in VR, as a card moved by hand is.
	var call := blueprint.add_function_call(name, Vector2(-600, 700), {}, 0.4)
	await _frames(6)
	var card := _card_of(call)
	if card == null: return
	var face := card.node.global_transform
	var front := face.basis.z.normalized()
	_look(face.origin + front * 0.35, face.origin)
	_aim(face.origin, front)
	await _shot("40_fn_call_focus")
	var window := _service.panels.find_window(XREBlueprintFunctionsTab)
	if window == null: return
	var toward := window.global_basis.z.normalized()
	_look(window.global_position + toward * 0.45, window.global_position)
	await _shot("41_fn_plates")
	_aim(Vector3(-50, 0, 0), Vector3.BACK)
	# The same head before and after: the body's Entry takes the call's place, as deep.
	var canvas := _service.canvas
	var place := canvas.position_from_block(blueprint.graph.find_node(call))
	var head := canvas.to_global(place + Vector3(0.15, 0.05, 0.8))
	var seen := canvas.to_global(place + Vector3(0.15, 0.0, 0.0))
	_look(head, seen)
	await _shot("46_fn_open_before")
	_service.open_function(name, place, true)
	await _frames(10)
	_look(head, seen)
	await _shot("47_fn_open_after")
	# Farther back: the badge over the Entry, the window under it.
	_look(canvas.to_global(place + Vector3(0.1, -0.1, 1.1)), canvas.to_global(place + Vector3(0.1, -0.12, 0.0)))
	await _shot("51_fn_badge_window")
	var entry := _card_of(1)
	var ending := _card_of(2)
	if entry == null or ending == null: return
	var middle := (entry.node.global_position + ending.node.global_position) * 0.5
	_look(middle + front * 0.6, middle)
	await _shot("42_fn_body")
	_aim(entry.node.global_position, front)
	_look(entry.node.global_position + front * 0.35, entry.node.global_position)
	await _shot("43_fn_entry_focus")
	_aim(ending.node.global_position, front)
	_look(ending.node.global_position + front * 0.35, ending.node.global_position)
	await _shot("44_fn_return_focus")
	_service.set_function_pure(true)
	await _frames(10)
	entry = _card_of(1)
	if entry != null:
		_aim(entry.node.global_position, front)
		_look(entry.node.global_position + front * 0.35, entry.node.global_position)
		await _shot("45_fn_entry_pure")
	_aim(Vector3(-50, 0, 0), Vector3.BACK)
	# From the window: whichever function, a new one too, its Entry stands in one place over it.
	toward = window.global_basis.z.normalized()
	head = window.global_position + toward * 0.75 + Vector3.UP * 0.12
	seen = window.global_position + Vector3.UP * 0.12
	_service.open_function("")
	await _frames(6)
	_service.call("_open_from_plates", name)
	await _frames(10)
	_look(head, seen)
	await _shot("48_fn_row_first")
	_service.call("_create_from_plates")
	await _frames(10)
	_look(head, seen)
	await _shot("49_fn_row_new")
	_service.call("_open_from_plates", name)
	await _frames(10)
	_look(head, seen)
	await _shot("50_fn_row_back")
	_service.open_function("")
	await _frames(6)


## Trigger down and up on the right hand.
func _click() -> void:
	_right.set_input(&"trigger", 0.0)
	await _frames()
	_right.set_input(&"trigger", 1.0)
	await _frames()
	_right.set_input(&"trigger", 0.0)
	await _frames()


func _card_of(id: int) -> XREBlueprintCanvas.Card:
	for each: XREBlueprintCanvas.Card in _service.canvas.get("_cards") as Array:
		if each.id == id: return each
	return null


## A probe with the saved settings: new blocks from the menu as they appear,
## the trash under the ray, and the trigger held on a wired input.
func _shot_probe(head: Vector3, host: Node3D) -> void:
	var blocks: Array[Dictionary] = [XREBlueprintGraph.make_node(0, "print", Vector2.ZERO), XREBlueprintGraph.make_node(0, "make_array", Vector2.ZERO)]
	var added: Array[int] = []
	for index: int in blocks.size():
		_service.call("_add_from_menu", {"id": "shot:probe_%d" % index, "title": XREBlueprintGraph.title(blocks[index]), "target": null, "block": blocks[index]})
		await _frames(6)
		added.append(int(_service.blueprint.graph.nodes.back()["id"]))
	# An array variable and a dictionary one, as the menu's New Array[int] variable adds them (D-141).
	var at := _service.canvas.get_block_position(added[0]) + Vector3(0, -0.3, 0)
	_service.call("_add_new_variable", {"value": [1, 2, 3] as Array[int], "at": at, "wire": {}}, "doors")
	_service.call("_add_new_variable", {"value": {"open": Color.GREEN} as Dictionary[String, Color], "at": at + Vector3(0.4, 0, 0), "wire": {}}, "lamps")
	await _frames(6)
	print("shot_blueprint_vr: variables %s, last error '%s'" % [_service.blueprint.graph.variables.map(func(variable: Dictionary) -> String: return str(variable["name"])), _service.blueprint.last_error])
	_look(_service.canvas.to_global(at) + _service.canvas.global_basis.z * 0.6, _service.canvas.to_global(at))
	await _shot("40_probe_variables")
	_look(head, host.global_position)
	await _shot("40_probe_overview")
	for id: int in added:
		var card := _card_of(id)
		var face := card.node.global_transform
		var front := face.basis.z.normalized()
		print("shot_blueprint_vr: card %d basis x %s z %s, mirrored %s, canvas z %s" % [id, face.basis.x, face.basis.z, card.node.scale, _service.canvas.global_basis.z])
		_look(face.origin + front * 0.35, face.origin)
		_aim(face.origin, front)
		await _shot("40_probe_card_%d" % id)
		var trash := card.node.to_global(card.trash_point)
		_aim(trash, front)
		await _frames()
		print("shot_blueprint_vr: trash of %d visible %s at %s" % [id, card.trash.visible if card.trash != null else null, trash])
		var distance := _service.canvas.intersect_ray(trash + front * 0.4, -front, 2.0)
		print("shot_blueprint_vr: canvas ray %s: id %d delete %s port %d socket %d pin_row %d wire %d trash scale %s" % [distance, _service.canvas.get_hit_id(), _service.canvas.get_hit_delete(),
				_service.canvas.get_hit_port(), _service.canvas.get_hit_socket(), _service.canvas.get_hit_pin_row(), _service.canvas.get_hit_wire(), card.trash.scale])
		await _shot("40_probe_trash_%d" % id)
		await _click()
		print("shot_blueprint_vr: after the trash click block %d is %s, last error '%s'" % [id, "gone" if _service.blueprint.graph.find_node(id).is_empty() else "still there", _service.blueprint.last_error])
		if not _service.blueprint.graph.find_node(id).is_empty():
			_service.delete_block(id)
			print("shot_blueprint_vr: delete_block(%d) directly: %s, last error '%s'" % [id, "gone" if _service.blueprint.graph.find_node(id).is_empty() else "still there", _service.blueprint.last_error])
		await _frames(6)
	# The trigger held on an input with a wire.
	var graph := _service.blueprint.graph
	for edge: Dictionary in graph.edges:
		var card := _card_of(int(edge["to"]))
		if card == null: continue
		var port := _service.canvas.to_global(_service.canvas.port_position(int(edge["to"]), int(edge["to_port"]), true))
		var front := card.node.global_basis.z.normalized()
		_look(port + front * 0.4, port)
		_aim(port, front)
		await _frames()
		await _shot("40_probe_port")
		var edges := graph.edges.size()
		_right.set_input(&"trigger", 1.0)
		await _frames(4)
		print("shot_blueprint_vr: held on wired input %s of %d: pending %d, edges %d -> %d" % [edge["to_port"], edge["to"], int(_service.get("_pending_id")), edges, graph.edges.size()])
		await _shot("40_probe_port_held")
		_right.set_input(&"trigger", 0.0)
		await _frames(4)
		print("shot_blueprint_vr: let go: pending %d, edges %d" % [int(_service.get("_pending_id")), graph.edges.size()])
		break


## The keyboard typing the block menu's search: the menu opened by a card's
## plus, then by a wire let go in empty space; a click on a key each time.
func _shot_keyboard() -> void:
	var graph := _service.blueprint.graph
	var keyboard := _service.get("_keyboard") as XREPanelSurface
	for from_wire: bool in [false, true]:
		var id: int = graph.nodes[0]["id"]
		if from_wire:
			var edge: Dictionary = graph.edges[0]
			var card := _card_of(int(edge["from"]))
			var front := card.node.global_basis.z.normalized()
			var port := _service.canvas.to_global(_service.canvas.port_position(int(edge["from"]), int(edge["from_port"]), false))
			_aim(port, front)
			await _frames()
			_right.set_input(&"trigger", 1.0)
			await _frames(4)
			_aim(port + front * 0.25 + Vector3.UP * 0.3, front)
			await _frames(4)
			_right.set_input(&"trigger", 0.0)
			await _frames(6)
		else:
			_service.call("_show_block_palette", id)
			await _frames(6)
		# Search… on the ring opens the window where it was (D-094).
		if not _service.is_block_palette_shown():
			_service.call("_choose_offered", {"list": true})
			await _frames(6)
		var window := _service.call("_menu_window") as XREPanelSurface
		print("shot_blueprint_vr: keyboard, from a wire %s: menu shown %s, pending %d" % [from_wire, _service.is_block_palette_shown(), int(_service.get("_pending_id"))])
		if window == null: continue
		var head := window.global_position + window.global_basis.z.normalized() * 0.7
		_look(head, window.global_position)
		_service.block_menu.text_edit_requested.emit(_service.block_menu.search)
		await _frames(6)
		print("shot_blueprint_vr: keyboard shown %s, menu shown %s" % [keyboard.is_visible_in_tree(), _service.is_block_palette_shown()])
		await _shot("41_keyboard_%s_open" % from_wire)
		var key := keyboard.pixel_to_global(keyboard.size_px * Vector2(0.3, 0.5))
		var origin := key + keyboard.global_basis.z.normalized() * 0.3
		_right.set_pose(&"aim", _rig.global_transform.affine_inverse() * Transform3D(Basis.looking_at(key - origin), origin), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		await _click()
		await _frames(4)
		print("shot_blueprint_vr: after a key: keyboard shown %s, menu shown %s, pending %d" % [keyboard.is_visible_in_tree(), _service.is_block_palette_shown(), int(_service.get("_pending_id"))])
		await _shot("41_keyboard_%s_typed" % from_wire)
		_service.call("_close_inputs")
		_service.close_block_palette()
		_service.cancel_connection()
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
		await _frames(6)


## Collections (D-143) with the mockup's views: a For Each over an array
## variable and Make blocks with grid ports, a dictionary variable, a rack, an
## array of the three cubes; then Stack, Rack and Collection wire. Settings
## change in memory only; the graph's edits are undone by the caller.
func _shot_collections(head: Vector3, host: Node3D) -> void:
	var features := _document.features
	var saved_path := features.path
	features.path = ""
	var keys: Array[StringName] = [XREFeatureSettings.COLLECTION_PORT, XREFeatureSettings.COLLECTION_LITERAL, XREFeatureSettings.COLLECTION_WIRE, XREFeatureSettings.SCENE_COLLECTION]
	var before: Array[StringName] = []
	for key: StringName in keys: before.append(features.get_value(key))
	var doc := _service.blueprint
	var at := _service.canvas.get_block_position(int(doc.graph.nodes[0]["id"])) + Vector3(0.0, 0.5, 0.15)
	_service.call("_add_new_variable", {"value": [1, 2, 5] as Array[int], "at": at, "wire": {}}, "scores")
	_service.call("_add_new_variable", {"value": {"open": Color.GREEN, "closed": Color.RED} as Dictionary[String, Color], "at": at + Vector3(0.45, 0, 0), "wire": {}}, "lamps")
	var ids: Array[int] = []
	for block: Dictionary in [XREBlueprintGraph.make_node(0, "for_each", Vector2.ZERO), XREBlueprintGraph.make_node(0, "make_array", Vector2.ZERO),
			XREBlueprintGraph.make_node(0, "make_dictionary", Vector2.ZERO), XREBlueprintGraph.make_collection(0, "array_pick_random", Vector2.ZERO),
			XREBlueprintGraph.make_collection(0, "dictionary_get", Vector2.ZERO), XREBlueprintGraph.make_node(0, "for_each", Vector2.ZERO)]:
		_service.call("_add_from_menu", {"id": "shot:collections", "title": XREBlueprintGraph.title(block), "target": null, "block": block})
		await _frames(4)
		ids.append(int(doc.graph.nodes.back()["id"]))
	for index: int in ids.size(): _service.canvas.preview_move(ids[index], at + Vector3(0.32 * (index % 3), -0.3 - 0.3 * (index / 3), 0))
	_service.canvas.commit_moves(doc, ids)
	var getter := XREBlueprintGraph.make_node(0, "get_variable", Vector2.ZERO)
	getter["params"]["variable"] = "scores"
	var scores := doc.insert_block(getter, Vector2.ZERO)
	doc.connect_blocks(scores, 0, ids[0], 1)
	getter["params"]["variable"] = "lamps"
	var lamps := doc.insert_block(getter, Vector2.ZERO)
	doc.connect_blocks(lamps, 0, ids[4], 0)
	doc.set_parameter(ids[3], "collection", [1, 2, 5] as Array[int])
	var cubes: Array[Node] = []
	for name: String in ["RedCube", "GreenCube", "BlueCube"]: cubes.append(_document.get_scene_root().get_node(name))
	doc.wire_selection(ids[5], cubes)
	await _frames(8)
	var middle := _service.canvas.to_global(at + Vector3(0.32, -0.45, 0))
	var front := _service.canvas.global_basis.z.normalized()
	for variant: Array in [["50_collections_grid", XREFeatureSettings.GRID, XREFeatureSettings.MAKE, XREFeatureSettings.OFF],
			["51_collections_stack_rack_wire", XREFeatureSettings.STACK, XREFeatureSettings.RACK, XREFeatureSettings.ON]]:
		features.set_value(XREFeatureSettings.COLLECTION_PORT, variant[1])
		features.set_value(XREFeatureSettings.COLLECTION_LITERAL, variant[2])
		features.set_value(XREFeatureSettings.COLLECTION_WIRE, variant[3])
		await _frames(8)
		_look(middle + front * 1.1, middle)
		await _shot(variant[0])
		for index: int in [0, 1, 3, 4]:
			var card := _card_of(ids[index])
			if card == null: continue
			var face := card.node.global_transform
			_look(face.origin + face.basis.z.normalized() * 0.4 - face.basis.x.normalized() * 0.05, face.origin)
			await _shot("%s_card_%d" % [variant[0], index])
	# D-144: the ray on Make Array's [1], its × right of its name; on a puck of scores, the × over it.
	features.set_value(XREFeatureSettings.COLLECTION_PORT, XREFeatureSettings.GRID)
	await _frames(8)
	var make_card := _card_of(ids[1])
	if make_card != null:
		var pin := make_card.node.to_global(make_card.inputs[1])
		var normal := make_card.node.global_basis.z.normalized()
		_aim(pin, normal)
		_look(pin + normal * 0.35 + make_card.node.global_basis.x.normalized() * 0.05, pin)
		await _frames(4)
		await _shot("52_make_pin_mark")
	for box: XREBlueprintBoxes.Box in _service.canvas.get_boxes().get("_boxes") as Array:
		if box.name != "scores" or box.item_points.is_empty(): continue
		# The head first: the box turns to it (D-090), then the ray at its puck as it stands.
		var puck := box.node.global_transform * box.item_points[0]
		_look(puck + box.node.global_basis.z.normalized() * 0.3 + box.node.global_basis.x.normalized() * 0.04, puck)
		await _frames(4)
		_aim(box.node.global_transform * box.item_points[0], box.node.global_basis.z.normalized())
		await _frames(4)
		await _shot("53_box_item_mark")
	# The rack's plus under the ray, then a click (Rack is on from the last variant).
	features.set_value(XREFeatureSettings.COLLECTION_PORT, XREFeatureSettings.STACK)
	var rack_card := _card_of(ids[3])
	if rack_card != null:
		var plus := rack_card.node.to_global(rack_card.rack_plus_point)
		var normal := rack_card.node.global_basis.z.normalized()
		_aim(plus, normal)
		await _frames(3)
		print("shot_blueprint_vr: rack %s, ray on the plus: id %d plus %s rack %s" % [rack_card.rack_rect, _service.canvas.get_hit_id(), _service.canvas.get_hit_rack_plus(), _service.canvas.get_hit_rack()])
		await _click()
		print("shot_blueprint_vr: after the plus: %s, error '%s'" % [(doc.graph.find_node(ids[3])["params"] as Dictionary).get("collection"), doc.last_error])
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
	features.set_value(XREFeatureSettings.SCENE_COLLECTION, XREFeatureSettings.ON)
	_look(head, host.global_position)
	await _frames(6)
	await _shot("52_collections_scene_array")
	for index: int in keys.size(): features.set_value(keys[index], before[index])
	features.path = saved_path


## XRE_SHOT_ONLY=riser: the graph in Graph space Riser (docs/graph_3d_riser.md) from the head, then from
## the front, the side, behind, 45° and above round the nodes' bounds, then each node close from two
## sides and the corner between; the user's Graph space back at the end.
func _shot_riser(head: Vector3) -> void:
	var saved := _document.features.get_value(XREFeatureSettings.GRAPH_SPACE)
	_document.features.set_value(XREFeatureSettings.GRAPH_SPACE, XREFeatureSettings.RISER, false)
	await _frames(10)
	var canvas := _service.canvas
	var cards := canvas.get("_cards") as Array
	if cards.is_empty():
		_document.features.set_value(XREFeatureSettings.GRAPH_SPACE, saved, false)
		return
	var bounds := AABB((cards[0] as XREBlueprintCanvas.Card).node.global_position, Vector3.ZERO)
	for card: XREBlueprintCanvas.Card in cards: bounds = bounds.merge(card.node.global_transform * card.bounds)
	var center := bounds.get_center()
	var reach := maxf(bounds.size.length() * 0.75, 0.6)
	_look(head, center)
	await _shot("40_riser_head")
	var front := head - center
	front.y = 0.0
	front = front.normalized() if not front.is_zero_approx() else Vector3.BACK
	for view: Array in [["41_riser_front", 0.0, 0.0], ["42_riser_side", PI * 0.5, 0.0], ["43_riser_back", PI, 0.0], ["44_riser_corner", PI * 0.25, 0.25], ["45_riser_top", 0.0, 1.4]]:
		var turned := front.rotated(Vector3.UP, view[1] as float)
		var eye := center + turned * reach * cos(view[2] as float) + Vector3.UP * reach * sin(view[2] as float)
		_look(eye, center + Vector3(0.001, 0, 0) if (view[2] as float) > 1.0 else center)
		await _frames(4)
		await _shot(view[0] as String)
	for index: int in mini(cards.size(), 6):
		var card: XREBlueprintCanvas.Card = cards[index]
		var at := card.node.global_position
		for side: Array in [["a", 0.0], ["b", PI * 0.25], ["c", PI]]:
			var eye := at + front.rotated(Vector3.UP, side[1] as float) * 0.32 + Vector3.UP * 0.05
			_look(eye, at)
			await _frames(4)
			await _shot("46_riser_node_%d_%s" % [card.id, side[0]])
	# The name under the ray, over the node, turned to the head.
	var named: XREBlueprintCanvas.Card = cards[mini(1, cards.size() - 1)]
	_aim(named.node.global_position, front)
	_look(named.node.global_position + front * 0.4 + Vector3.UP * 0.1, named.node.global_position + Vector3.UP * 0.05)
	await _frames(4)
	print("shot_blueprint_vr: the tip under the ray says '%s'" % canvas.tip_text())
	await _shot("46_riser_tip")
	_aim(Vector3(-50, 0, 0), Vector3.BACK)
	# Node turn Free: the named node tilted as a hand would let it go, from two sides; then back.
	canvas.keep_turn(named.id, Basis(Vector3.RIGHT, 0.6) * Basis(Vector3.BACK, 0.45), true)
	await _frames(4)
	for side: Array in [["a", 0.0], ["b", PI * 0.5]]:
		var at := named.node.global_position
		_look(at + front.rotated(Vector3.UP, side[1] as float) * 0.34 + Vector3.UP * 0.06, at)
		await _frames(4)
		await _shot("49_riser_tilt_%s" % side[0])
	canvas.preview_transform(named.id, named.node.transform)
	await _frames(4)
	# Node inspect (D-185): the node by a right hand at the hip, ahead of its aim, as the head sees it.
	var hand_at := head + front.rotated(Vector3.UP, PI) * 0.3 + Vector3.DOWN * 0.25 + front.cross(Vector3.DOWN) * 0.15
	var by_hand := hand_at + front.rotated(Vector3.UP, PI) * XREBlueprints.INSPECT_REACH
	canvas.preview_inspect(named.id, by_hand, Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.4), 1.0)
	_look(head, by_hand)
	await _frames(4)
	await _shot("49_riser_inspect")
	canvas.preview_inspect(named.id, by_hand, Basis.IDENTITY, 0.0)
	await _frames(4)
	# A value's token and a Target's adapter close, aslant from both sides: a face off its body shows there.
	var taken: Array[int] = []
	for card: XREBlueprintCanvas.Card in canvas.get("_cards") as Array:
		if card.riser == null: continue
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			if pin.cube == null or pin.socket.kind in taken: continue
			taken.append(pin.socket.kind)
			var at := card.node.global_transform * pin.socket.center
			var turn := pin.cube.global_basis.orthonormalized()
			for side: Array in [["a", 1.0], ["b", -1.0]]:
				_look(at + (turn.z * (side[1] as float) * 0.55 + turn.x * 0.75 + Vector3.UP * 0.35).normalized() * 0.16, at)
				await _frames(4)
				await _shot("49_riser_token_%d_%s" % [pin.socket.kind, side[0]])
	# The variables' solid boxes (the mockup's), close, and each with the nodes wired to it, on Belts and
	# on Connectors (D-187).
	var boxes := canvas.get("_boxes") as XREBlueprintBoxes
	var chosen := _document.features.get_value(XREFeatureSettings.RISER_PORTS)
	for ports: StringName in XREFeatureSettings.get_values(XREFeatureSettings.RISER_PORTS):
		_document.features.set_value(XREFeatureSettings.RISER_PORTS, ports, false)
		await _frames(8)
		for index: int in mini(boxes.box_count(), 2):
			var variable := boxes.box_name(index)
			var at := canvas.to_global(boxes.box_point(variable))
			_look(at + front.rotated(Vector3.UP, PI * 0.2) * 0.28 + Vector3.UP * 0.08, at)
			await _frames(4)
			await _shot("49_riser_box_%d_%s" % [index, ports])
			var wired := AABB(at, Vector3.ZERO)
			for card: XREBlueprintCanvas.Card in canvas.get("_cards") as Array:
				if card.riser != null and card.riser.variable != null and str((_service.blueprint.graph.find_node(card.id).get("params") as Dictionary).get("variable", "")) == variable:
					wired = wired.expand(card.node.global_position)
			var middle := wired.get_center()
			for side: Array in [["a", 0.0], ["b", PI * 0.3]]:
				_look(middle + front.rotated(Vector3.UP, side[1] as float) * maxf(wired.size.length() * 1.3, 0.55) + Vector3.UP * 0.12, middle)
				await _frames(4)
				await _shot("49_riser_box_%d_%s_wired_%s" % [index, ports, side[0]])
	_document.features.set_value(XREFeatureSettings.RISER_PORTS, chosen, false)
	await _frames(8)
	# Each value of Riser's variants (item 8), from the corner 45° and close to a node they change.
	for key: StringName in [XREFeatureSettings.NODE_NAMES, XREFeatureSettings.PURE_SHAPE, XREFeatureSettings.PIPE_ROUTE, XREFeatureSettings.RISER_LAYOUT, XREFeatureSettings.BELT_PORTS]:
		var before := _document.features.get_value(key)
		for value: StringName in XREFeatureSettings.get_values(key):
			_document.features.set_value(key, value, false)
			await _frames(8)
			var eye := center + front.rotated(Vector3.UP, PI * 0.25) * reach + Vector3.UP * reach * 0.25
			_look(eye, center)
			await _shot("47_riser_%s_%s" % [key, value])
			if key in [XREFeatureSettings.NODE_NAMES, XREFeatureSettings.PURE_SHAPE]:
				var near := canvas.get("_cards") as Array
				var shown: XREBlueprintCanvas.Card = null
				for card: XREBlueprintCanvas.Card in near:
					if card.riser != null and (card.riser.pure == (key == XREFeatureSettings.PURE_SHAPE)): shown = card
				if shown != null:
					_look(shown.node.global_position + front.rotated(Vector3.UP, PI * 0.2) * 0.3 + Vector3.UP * 0.06, shown.node.global_position)
					await _shot("47_riser_%s_%s_near" % [key, value])
		_document.features.set_value(key, before, false)
		await _frames(6)
	# Every fitting in the graph close, and Sequence's and Switch's manifolds on blocks added for the shot
	# (the graph's history goes back to where it started when the shots end).
	for kind: String in ["sequence", "switch"]:
		_service.blueprint.add_block(kind, Vector2(0, 600))
	await _frames(10)
	for ports: StringName in XREFeatureSettings.get_values(XREFeatureSettings.RISER_PORTS):
		_document.features.set_value(XREFeatureSettings.RISER_PORTS, ports, false)
		await _frames(8)
		for card: XREBlueprintCanvas.Card in canvas.get("_cards") as Array:
			var block := _service.blueprint.graph.find_node(card.id)
			if not block.get("kind") in ["signal", "branch", "sequence", "switch", "for_each", "for_each_pair", "return", "entry", "value"]: continue
			var at := card.node.global_position + Vector3.DOWN * 0.03
			_look(at + front * 0.3 + Vector3.UP * 0.08, at)
			await _frames(4)
			await _shot("48_riser_fitting_%s_%d_%s" % [block["kind"], card.id, ports])
			# The right face, where For Each wears the sign of its return.
			if str(block["kind"]).begins_with("for_each"):
				_look(at + front.rotated(Vector3.UP, PI * 0.28) * 0.3 + Vector3.UP * 0.08, at)
				await _frames(4)
				await _shot("48_riser_fitting_%s_%d_%s_right" % [block["kind"], card.id, ports])
	_document.features.set_value(XREFeatureSettings.RISER_PORTS, chosen, false)
	await _frames(8)
	# Entry's disc and Return's cap: in a function's body, which the graphs of the project have no other way.
	var name := _service.blueprint.create_function(false, "riser_fn")
	_service.blueprint.add_function_pin(name, true)
	_service.blueprint.add_function_pin(name, false)
	_service.open_function(name, Vector3.ZERO, true)
	await _frames(10)
	for card: XREBlueprintCanvas.Card in canvas.get("_cards") as Array:
		var block := _service.blueprint.graph.find_node(card.id)
		if not block.get("kind") in ["entry", "return"]: continue
		var at := card.node.global_position
		_look(at + front * 0.3 + Vector3.UP * 0.08, at)
		await _frames(4)
		await _shot("48_riser_fitting_%s_%d" % [block["kind"], card.id])
	_service.open_function("")
	await _frames(6)
	_look(head, center)
	_document.features.set_value(XREFeatureSettings.GRAPH_SPACE, saved, false)
	await _frames(6)


## XRE_SHOT_ONLY=stretch: Riser's names and heights (D-188) on the open graph — the node with the longest name
## standing, on its side at the standard height and stretched until the name fits, tipped forward with an end
## to the head, and with Name overflow Ellipsis; then the tip's plate At ray, Auto and the name Over node.
## The turns and stretches are previews, taken back; the settings back at the end.
func _shot_stretch(head: Vector3) -> void:
	var features := _document.features
	var keys: Array[StringName] = XREFeatureSettings.get_keys(XREFeatureSettings.Category.EDITOR, &"riser")
	var before: Array[StringName] = []
	for key: StringName in keys: before.append(features.get_value(key))
	for key: StringName in keys: features.set_value(key, XREFeatureSettings.get_default(key), false)
	features.set_value(XREFeatureSettings.GRAPH_SPACE, XREFeatureSettings.RISER, false)
	await _frames(10)
	var canvas := _service.canvas
	var chosen := _longest_name()
	if chosen < 0:
		print("shot_blueprint_vr: no node to stretch")
	else:
		var front := head - _riser_card(chosen).node.global_position
		front.y = 0.0
		front = front.normalized() if not front.is_zero_approx() else Vector3.BACK
		var side := Vector3.UP.cross(front)
		var home := _riser_card(chosen).node.transform
		print("shot_blueprint_vr: stretching '%s'" % _riser_card(chosen).riser.full)
		await _shot_node(chosen, "50_stretch_a_standing", front, 0.34)
		# On its side, across the view.
		canvas.keep_turn(chosen, Basis(front, PI * 0.5), true)
		canvas.update_wires()
		await _shot_node(chosen, "50_stretch_b_lying", front, 0.34)
		var stretch := _fitting_stretch(chosen)
		print("shot_blueprint_vr: the name fits lying at %d mm" % roundi(_riser_card(chosen).height * 1000.0))
		await _shot_node(chosen, "50_stretch_c_lying_stretched", front, 0.4)
		await _shot_node(chosen, "50_stretch_d_lying_above", (front + Vector3.UP * 1.1).normalized(), 0.4)
		canvas.preview_transform(chosen, home)
		await _frames(4)
		canvas.preview_stretch(chosen, stretch, _riser_card(chosen).node.global_position)
		await _shot_node(chosen, "50_stretch_e_standing_stretched", (front + side * 0.6).normalized(), 0.45)
		# Tipped forward past upright: its top end to the head.
		canvas.preview_transform(chosen, home)
		canvas.keep_turn(chosen, Basis(side, PI * 0.5), true)
		canvas.update_wires()
		await _shot_node(chosen, "50_stretch_f_pitched", front, 0.32)
		canvas.preview_transform(chosen, home)
		features.set_value(XREFeatureSettings.NAME_OVERFLOW, XREFeatureSettings.ELLIPSIS, false)
		await _frames(8)
		canvas.keep_turn(chosen, Basis(front, PI * 0.5), true)
		canvas.update_wires()
		await _shot_node(chosen, "50_stretch_g_ellipsis_lying", front, 0.34)
		canvas.preview_transform(chosen, home)
		features.set_value(XREFeatureSettings.NAME_OVERFLOW, XREFeatureSettings.ICON_ONLY, false)
		for value: StringName in XREFeatureSettings.get_values(XREFeatureSettings.NAME_TIP):
			features.set_value(XREFeatureSettings.NAME_TIP, value, false)
			await _frames(8)
			var card := _riser_card(chosen)
			var at := card.node.global_position + front * (card.riser.half.y + 0.001) + side * 0.02
			_aim(at, (front + side * 0.35 + Vector3.DOWN * 0.2).normalized())
			_look(card.node.global_position + front * 0.55 + Vector3.UP * 0.12, card.node.global_position)
			await _frames(6)
			print("shot_blueprint_vr: Name tip %s says '%s', side %d" % [value, canvas.tip_text(), canvas.tip_side()])
			await _shot("51_tip_%s" % value)
			_aim(Vector3(-50, 0, 0), Vector3.BACK)
		features.set_value(XREFeatureSettings.NAME_TIP, XREFeatureSettings.AUTO, false)
		# The ends go with a stretch: the node and a fitted one, on belts, connectors with parts, and tags only.
		var fitted := _fitted_node()
		for variant: Array in [["h_belts", XREFeatureSettings.BELTS, XREFeatureSettings.PARTS_AND_TAGS],
				["i_parts", XREFeatureSettings.CONNECTORS, XREFeatureSettings.PARTS_AND_TAGS], ["j_tags", XREFeatureSettings.CONNECTORS, XREFeatureSettings.TAGS_ONLY]]:
			features.set_value(XREFeatureSettings.RISER_PORTS, variant[1] as StringName, false)
			features.set_value(XREFeatureSettings.PORT_VALUE, variant[2] as StringName, false)
			await _frames(10)
			for id: int in [chosen, fitted]:
				if id < 0: continue
				var at_home := _riser_card(id).node.transform
				canvas.preview_stretch(id, 0.06, _riser_card(id).node.global_position)
				print("shot_blueprint_vr: %s stretched '%s'" % [variant[0], _riser_card(id).riser.full])
				await _shot_node(id, "50_stretch_%s_%d" % [variant[0], id], (front + side * 0.6).normalized(), 0.55)
				canvas.preview_transform(id, at_home)
				canvas.end_stretch()
	for index: int in keys.size(): features.set_value(keys[index], before[index], false)
	await _frames(4)


## XRE_SHOT_ONLY=presets: the Settings window before the head with the chip of the preset in use, then with
## the menu of presets open and the delete of a row asked (D-193). The presets are the document's, as saved.
func _shot_presets(head: Vector3) -> void:
	var panels := _service.panels
	if panels == null:
		print("shot_blueprint_vr: no panels")
		return
	var window := panels.open_window(XRESettingsTab)
	var ahead := head - _rig.camera.global_basis.z.normalized() * 0.8
	window.global_transform = Transform3D(XREPanels.facing(ahead, head, Vector3.UP), ahead)
	_look(head, ahead)
	var tab := window.tab as XRESettingsTab
	await _frames(12)
	print("shot_blueprint_vr: presets %s, the chip says %s" % [_document.presets.get_names(), tab.get_presets_text()])
	await _shot("61_presets_chip")
	tab.get_presets_toggle().button_pressed = true
	var names := _document.presets.get_names()
	if not names.is_empty(): tab.get_preset_button(names[0], XRESettingsTab.PRESET_DELETE).pressed.emit()
	await _frames(12)
	print("shot_blueprint_vr: row notes %s / %s" % [tab.get_preset_note(names[0]) if not names.is_empty() else "", tab.get_preset_note(names[1]) if names.size() > 1 else ""])
	await _shot("61_presets_menu")
	tab.get_presets_toggle().button_pressed = false


## XRE_SHOT_ONLY=feedback: what the author's headset notes of 2026-12-05 changed, on the open graph with
## connectors, Tags only and Variables as boxes — the node with the longest name widened until a face shows it,
## wider and deeper; a For Each added and widened, its loop with its side; a wired node on its side under the
## ray, its tags clear and its plus and trash upright; the ends of that node, its execution sockets and pins;
## the variable boxes with their wires. The settings back at the end.
func _shot_feedback(head: Vector3) -> void:
	var features := _document.features
	var keys: Array[StringName] = XREFeatureSettings.get_keys(XREFeatureSettings.Category.EDITOR, &"riser")
	keys.append_array([XREFeatureSettings.VARIABLE_INPUT, XREFeatureSettings.DELETE_ICONS, XREFeatureSettings.CARD_PLUS])
	var before: Array[StringName] = []
	for key: StringName in keys: before.append(features.get_value(key))
	for key: StringName in keys: features.set_value(key, XREFeatureSettings.get_default(key), false)
	features.set_value(XREFeatureSettings.GRAPH_SPACE, XREFeatureSettings.RISER, false)
	features.set_value(XREFeatureSettings.RISER_PORTS, XREFeatureSettings.CONNECTORS, false)
	features.set_value(XREFeatureSettings.PORT_VALUE, XREFeatureSettings.TAGS_ONLY, false)
	features.set_value(XREFeatureSettings.VARIABLE_INPUT, XREFeatureSettings.BOXES, false)
	_service.blueprint.add_block("for_each", Vector2(1500, 1100))
	var each := int(_service.blueprint.graph.nodes.back()["id"])
	await _frames(12)
	var canvas := _service.canvas
	var chosen := _longest_name()
	if chosen >= 0:
		var front := head - _riser_card(chosen).node.global_position
		front.y = 0.0
		front = front.normalized() if not front.is_zero_approx() else Vector3.BACK
		var side := Vector3.UP.cross(front)
		var home := _riser_card(chosen).node.transform
		print("shot_blueprint_vr: widening '%s'" % _riser_card(chosen).riser.full)
		await _shot_node(chosen, "52_sides_a_standard", (front + side * 0.5).normalized(), 0.42)
		var wide := 0.0
		var own := _riser_card(chosen).node.global_basis.z.normalized()
		while wide < canvas.widen_limit(chosen) and not _riser_card(chosen).riser.looks.faces[0].name.visible:
			wide += 0.004
			canvas.preview_widen(chosen, Vector2(wide, 0.0), _riser_card(chosen).node.global_position)
		print("shot_blueprint_vr: the name fits %d mm wider" % roundi(wide * 1000.0))
		await _shot_node(chosen, "52_sides_b_wider", (own + side * 0.4).normalized(), 0.42)
		canvas.preview_widen(chosen, Vector2(wide, 0.05), _riser_card(chosen).node.global_position)
		await _shot_node(chosen, "52_sides_c_deeper", (own + side * 0.8 + Vector3.UP * 0.7).normalized(), 0.45)
		await _close_end(chosen, "52_sides_d_top", 1.0)
		canvas.preview_transform(chosen, home)
		canvas.end_stretch()
		# On its side across the view, under the ray: the tags clear of it and over the arrows, the buttons upright.
		canvas.keep_turn(chosen, Basis(front, PI * 0.5), true)
		canvas.update_wires()
		await _frames(4)
		_aim(_riser_card(chosen).node.global_position, front)
		await _shot_node(chosen, "53_side_a_front", front, 0.42)
		await _shot_node(chosen, "53_side_b_slant", (front + side * 0.7 + Vector3.UP * 0.3).normalized(), 0.45)
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
		canvas.preview_transform(chosen, home)
		await _frames(4)
		await _close_end(chosen, "54_exec_top", 1.0)
		await _close_end(chosen, "54_exec_bottom", -1.0)
		# The ray on a tagged connector: its tag outlined. Then the ray on the node with Delete icons Shown and Hidden.
		var near := (_riser_card(chosen).node.global_basis.z.normalized() + side * 0.35 + Vector3.UP * 0.45).normalized()
		# The controller itself is aimed: the service hovers what its ray hits, over any hover set by hand.
		for pin: XREBlueprintRiser.Pin in _riser_card(chosen).riser.pins:
			if pin.flag == null or pin.index < 0: continue
			var card := _riser_card(chosen)
			var port := canvas.to_global(canvas.call("_port_position", card, pin.index, pin.input) as Vector3)
			_aim(port, (near + card.node.global_basis.y.normalized() * (1.0 if pin.input else -1.0)).normalized())
			await _frames(12)
			var lit := pin.flag.get_node_or_null(^"Board/Lit") as Node3D
			print("shot_blueprint_vr: tag lit under the ray: %s" % (lit != null and lit.visible))
			await _shot_node(chosen, "56_tag_lit", near, 0.26)
			break
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
		# The ray on a tag's plate, not on its port: it ends on the plate and the tag is outlined (the author, 2026-12-07).
		for pin: XREBlueprintRiser.Pin in _riser_card(chosen).riser.pins:
			if pin.board == null or pin.index < 0: continue
			var plate := pin.board.global_position
			_aim(plate, near)
			await _frames(12)
			var lit := pin.board.get_node_or_null(^"Lit") as Node3D
			var reached := canvas.intersect_ray(plate + near * 0.4, -near, 2.0)
			print("shot_blueprint_vr: tag plate under the ray: lit %s, port %d, socket %d, the ray ends %.1f mm off the plate" % [lit != null and lit.visible, canvas.get_hit_port(), canvas.get_hit_socket(), absf(reached - 0.4) * 1000.0])
			await _shot_node(chosen, "56b_tag_plate", near, 0.26)
			break
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
		# A bend made on a Riser wire: its knot under the ray, the wire through it (the author, 2026-12-07).
		for edge: int in _service.blueprint.graph.edges.size():
			var from := _riser_card(int(_service.blueprint.graph.edges[edge]["from"]))
			if from == null or from.output_types[int(_service.blueprint.graph.edges[edge]["from_port"])] == XREBlueprintGraph.EXEC: continue
			var piece := canvas.wire_pieces(edge)[0]
			var knot_at := piece.get_point(piece.get_point_count() / 2) + Vector3(0.0, 0.05, 0.06)
			if canvas.insert_bend(edge, 0, knot_at) < 0: continue
			var knot := canvas.to_global(canvas.wire_bends(edge)[0])
			var toward := (near * 1.0).normalized()
			_aim(knot, toward)
			await _frames(12)
			print("shot_blueprint_vr: Riser bend under the ray: wire %d, knot %d" % [canvas.get_hit_wire(), canvas.get_hit_bend()])
			_look(knot + toward * 0.5 + Vector3.UP * 0.03, knot)
			await _frames(6)
			await _shot("56c_riser_bend")
			_aim(Vector3(-50, 0, 0), Vector3.BACK)
			canvas.reset_bends(_service.blueprint.graph, edge)
			break
		for value: StringName in XREFeatureSettings.get_values(XREFeatureSettings.DELETE_ICONS):
			features.set_value(XREFeatureSettings.DELETE_ICONS, value, false)
			await _frames(12)
			var node := _riser_card(chosen).node
			_aim(node.global_position, node.global_basis.z.normalized())
			await _frames(12)
			await _shot_node(chosen, "57_delete_%s" % value, near, 0.34)
			_aim(Vector3(-50, 0, 0), Vector3.BACK)
		features.set_value(XREFeatureSettings.DELETE_ICONS, XREFeatureSettings.SHOWN, false)
		# The same hover with Focus On, to compare with Front, which draws the node's parts without the depth test.
		var focus := features.get_value(XREFeatureSettings.FOCUS)
		features.set_value(XREFeatureSettings.FOCUS, XREFeatureSettings.ON, false)
		await _frames(12)
		var hovered := _riser_card(chosen).node
		_aim(hovered.global_position, hovered.global_basis.z.normalized())
		await _frames(12)
		await _shot_node(chosen, "58_hover_focus_on", near, 0.34)
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
		# Hover outline (D-194) alone: Focus Off, the node under the ray outlined and nothing else lit.
		features.set_value(XREFeatureSettings.FOCUS, XREFeatureSettings.OFF, false)
		features.set_value(XREFeatureSettings.HOVER_OUTLINE, XREFeatureSettings.ON, false)
		# A selected node keeps its own frame over the outline, so none is selected for this shot.
		var was_selected: Array = (canvas.get("_selected") as Array).duplicate()
		_service.select_block(-1)
		await _frames(12)
		_aim(hovered.global_position, hovered.global_basis.z.normalized())
		await _frames(12)
		await _shot_node(chosen, "58b_hover_outline", near, 0.34)
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
		if not was_selected.is_empty(): _service.select_block(int(was_selected[0]))
		features.set_value(XREFeatureSettings.HOVER_OUTLINE, XREFeatureSettings.OFF, false)
		features.set_value(XREFeatureSettings.FOCUS, focus, false)
		await _frames(12)
		# Front from below, level and from behind (D-191): nothing of the node shows through itself.
		var turned := _riser_card(chosen).node.global_basis.z.normalized()
		for view: Array in [["below", (turned + Vector3.DOWN * 0.8).normalized()], ["level", turned], ["behind", (-turned + Vector3.UP * 0.5).normalized()]]:
			var seen := _riser_card(chosen).node
			_aim(seen.global_position, turned)
			await _frames(12)
			await _shot_node(chosen, "59_front_%s" % (view[0] as String), view[1] as Vector3, 0.34)
			_aim(Vector3(-50, 0, 0), Vector3.BACK)
		# And over the nearest other node, looked at through it: still over everything.
		var own_at := _riser_card(chosen).node.global_position
		var nearest: XREBlueprintCanvas.Card = null
		for other: XREBlueprintCanvas.Card in canvas.get("_cards") as Array:
			if other.id == chosen or other.riser == null: continue
			if nearest == null or other.node.global_position.distance_to(own_at) < nearest.node.global_position.distance_to(own_at): nearest = other
		if nearest != null:
			var through := (nearest.node.global_position - own_at).normalized()
			_aim(own_at, turned)
			await _frames(12)
			_look(nearest.node.global_position + through * 0.3, own_at)
			await _frames(4)
			await _shot("59_front_through")
			_aim(Vector3(-50, 0, 0), Vector3.BACK)
			await _frames(12)
			await _shot("59_front_through_off")
		await _frames(12)
	var loop := _riser_card(each)
	if loop != null:
		var facing := loop.node.global_basis.z.normalized()
		await _shot_node(each, "52_loop_a_standard", facing, 0.4)
		canvas.preview_widen(each, Vector2(0.07, 0.04), loop.node.global_position)
		await _shot_node(each, "52_loop_b_widened", (facing + Vector3.UP * 0.35).normalized(), 0.45)
		canvas.preview_transform(each, loop.node.transform)
		canvas.end_stretch()
	var boxes := canvas.get_boxes()
	var shown := 0
	for variable: Dictionary in _service.blueprint.graph.variables:
		var name := str(variable.get("name", ""))
		if shown >= 2 or not boxes.has_box(name): continue
		var at := canvas.to_global(boxes.box_point(name))
		var toward := head - at
		toward.y = 0.0
		toward = toward.normalized() if not toward.is_zero_approx() else Vector3.BACK
		_look(at + toward * 0.45 + Vector3.UP * 0.12, at)
		await _shot("55_box_%d" % shown)
		# Under the ray, from above: a box is a solid too (D-191).
		_aim(at, toward)
		_look(at + toward * 0.2 + Vector3.UP * 0.22, at)
		await _frames(12)
		await _shot("59_front_box_%d" % shown)
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
		await _frames(4)
		shown += 1
	_look(head, canvas.global_position)
	await _shot("55_graph")
	for index: int in keys.size(): features.set_value(keys[index], before[index], false)
	await _frames(4)


## A stretchable node of the open graph with pipes of its own (Branch, Sequence, Switch, For Each), -1 for none.
func _fitted_node() -> int:
	for card: XREBlueprintCanvas.Card in _service.canvas.get("_cards") as Array:
		if card.riser == null or not card.riser.stretches: continue
		if str(_service.blueprint.graph.find_node(card.id).get("kind")) in ["for_each", "for_each_pair", "branch", "sequence", "switch"]: return card.id
	return -1


## The stretchable Riser node of the open graph with the longest name, -1 for none.
func _longest_name() -> int:
	var found := -1
	var length := 0.0
	for card: XREBlueprintCanvas.Card in _service.canvas.get("_cards") as Array:
		if card.riser == null or not card.riser.stretches: continue
		var wide := XREBlueprintCanvas.text_width(card.riser.name, XREBlueprintRiser.NAME_SIZE)
		if wide > length:
			length = wide
			found = card.id
	return found


func _riser_card(id: int) -> XREBlueprintCanvas.Card:
	for card: XREBlueprintCanvas.Card in _service.canvas.get("_cards") as Array:
		if card.id == id: return card
	return null


## Stretches node [param id] a step at a time until a face shows its name, and returns that stretch.
func _fitting_stretch(id: int) -> float:
	var canvas := _service.canvas
	var stretch := 0.0
	while stretch < canvas.stretch_limit(id) and not _riser_card(id).riser.faces.any(func(label: Label3D) -> bool: return label.visible):
		stretch = minf(stretch + 0.004, canvas.stretch_limit(id))
		canvas.preview_stretch(id, stretch, _riser_card(id).node.global_position)
	return stretch


## Shoots node [param id] from [param reach] away towards [param front].
func _shot_node(id: int, name: String, front: Vector3, reach: float) -> void:
	var at := _riser_card(id).node.global_position
	_look(at + front * reach + Vector3.UP * 0.03, at)
	await _frames(6)
	await _shot(name)


## XRE_SHOT_ONLY=connectors: Riser ports Connectors (D-186) on the open graph with a block of each form added
## for the shot, in Parts and tags (Flush and Long necks) and Tags only: from the head and the corner, then
## each form close, alone, from the front, the side, behind and above. The settings back at the end.
func _shot_connectors(head: Vector3) -> void:
	var features := _document.features
	var keys: Array[StringName] = XREFeatureSettings.get_keys(XREFeatureSettings.Category.EDITOR, &"riser")
	var before: Array[StringName] = []
	for key: StringName in keys:
		before.append(features.get_value(key))
		features.set_value(key, XREFeatureSettings.get_default(key), false)
	features.set_value(XREFeatureSettings.GRAPH_SPACE, XREFeatureSettings.RISER, false)
	features.set_value(XREFeatureSettings.RISER_PORTS, XREFeatureSettings.CONNECTORS, false)
	await _frames(10)
	var graph := _service.blueprint.graph
	var added: Array[int] = []
	var place := 0
	for kind: String in ["operator", "set_property", "branch", "sequence", "for_each", "signal", "get_property", "value"]:
		_service.blueprint.add_block(kind, Vector2(1400 + 320 * (place % 4), 900 + 260 * (place / 4)))
		added.append(int(graph.nodes.back()["id"]))
		place += 1
	# Four values on one end: two in front of two, which Long necks lifts apart.
	var array := XREBlueprintGraph.make_node(0, "make_array", Vector2(1400, 1420))
	(array["params"] as Dictionary).merge({"count": 4, "item_2": 2, "item_3": 3}, true)
	added.append(_service.blueprint.insert_block(array, Vector2(1400, 1420)))
	await _frames(10)
	for variant: Array in [["parts", XREFeatureSettings.PARTS_AND_TAGS, XREFeatureSettings.FLUSH], ["necks", XREFeatureSettings.PARTS_AND_TAGS, XREFeatureSettings.LONG_NECKS],
			["tags", XREFeatureSettings.TAGS_ONLY, XREFeatureSettings.FLUSH]]:
		features.set_value(XREFeatureSettings.PORT_VALUE, variant[1] as StringName, false)
		features.set_value(XREFeatureSettings.PARTS_BEHIND, variant[2] as StringName, false)
		await _frames(10)
		var canvas := _service.canvas
		var cards := canvas.get("_cards") as Array
		var bounds := AABB((cards[0] as XREBlueprintCanvas.Card).node.global_position, Vector3.ZERO)
		for card: XREBlueprintCanvas.Card in cards: bounds = bounds.merge(card.node.global_transform * card.bounds)
		var center := bounds.get_center()
		var front := head - center
		front.y = 0.0
		front = front.normalized() if not front.is_zero_approx() else Vector3.BACK
		_look(head, center)
		await _shot("60_connectors_%s_head" % variant[0])
		_look(center + front.rotated(Vector3.UP, PI * 0.25) * maxf(bounds.size.length() * 0.6, 0.6) + Vector3.UP * 0.2, center)
		await _shot("60_connectors_%s_corner" % variant[0])
		for card: XREBlueprintCanvas.Card in cards:
			if not card.id in added: continue
			var kind := str(graph.find_node(card.id).get("kind"))
			for other: XREBlueprintCanvas.Card in cards: other.node.visible = other == card
			var at := card.node.global_position + Vector3.UP * 0.015
			var facing := card.node.global_basis.z.normalized()
			for view: Array in [["front", 0.0, 0.12], ["side", PI * 0.5, 0.12], ["back", PI, 0.12], ["above", 0.45, 0.85]]:
				var turned := facing.rotated(Vector3.UP, view[1] as float)
				_look(at + (turned * cos(view[2] as float) + Vector3.UP * sin(view[2] as float)) * 0.3, at)
				await _frames(4)
				await _shot("61_connectors_%s_%s_%s" % [variant[0], kind, view[0]])
		for card: XREBlueprintCanvas.Card in cards: card.node.visible = true
	features.set_value(XREFeatureSettings.PORT_VALUE, XREFeatureSettings.PARTS_AND_TAGS, false)
	features.set_value(XREFeatureSettings.PARTS_BEHIND, XREFeatureSettings.FLUSH, false)
	await _frames(10)
	await _shot_connector_places(added)
	await _shot_connector_forms(added)
	for index: int in keys.size(): features.set_value(keys[index], before[index], false)
	await _frames(10)


## The forms the variants do not show: a node with six values on one end, grown for them; the pure nodes as
## squares with legs; Entry and Return in a function's body. The settings are the first variant's.
func _shot_connector_forms(added: Array[int]) -> void:
	var array := XREBlueprintGraph.make_node(0, "make_array", Vector2(1400, 1700))
	(array["params"] as Dictionary).merge({"count": 6, "item_2": 2, "item_3": 3, "item_4": 4, "item_5": 5}, true)
	var grown := _service.blueprint.insert_block(array, Vector2(1400, 1700))
	await _frames(10)
	await _shot_alone(grown, "63_connectors_grown")
	_document.features.set_value(XREFeatureSettings.PURE_SHAPE, XREFeatureSettings.SQUARE_WITH_LEGS, false)
	await _frames(10)
	for id: int in [added[0], added[6], added.back()]:
		await _shot_alone(id, "63_connectors_square_%s" % _service.blueprint.graph.find_node(id).get("kind"))
	_document.features.set_value(XREFeatureSettings.PURE_SHAPE, XREFeatureSettings.DIE_AND_SENSOR, false)
	var function := _service.blueprint.create_function(false, "connector_fn")
	_service.blueprint.add_function_pin(function, true)
	_service.blueprint.add_function_pin(function, false)
	_service.open_function(function, Vector3.ZERO, true)
	await _frames(10)
	var body: Array[int] = []
	for card: XREBlueprintCanvas.Card in _service.canvas.get("_cards") as Array:
		if str(_service.blueprint.graph.find_node(card.id).get("kind")) in ["entry", "return"]: body.append(card.id)
	for id: int in body:
		await _shot_alone(id, "63_connectors_%s" % _service.blueprint.graph.find_node(id).get("kind"))
	_service.open_function("")
	await _frames(6)


## Node [param id] alone, close, from the front and above.
func _shot_alone(id: int, title: String) -> void:
	var card := _card_of(id)
	if card == null:
		push_error("shot_blueprint_vr: no card for %s" % title)
		return
	var cards := _service.canvas.get("_cards") as Array
	for other: XREBlueprintCanvas.Card in cards: other.node.visible = other == card
	var at := card.node.global_position + Vector3.UP * 0.015
	var facing := card.node.global_basis.z.normalized()
	for view: Array in [["front", 0.0, 0.12], ["above", 0.45, 0.85]]:
		var turned := facing.rotated(Vector3.UP, view[1] as float)
		_look(at + (turned * cos(view[2] as float) + Vector3.UP * sin(view[2] as float)) * 0.34, at)
		await _frames(4)
		await _shot("%s_%s" % [title, view[0]])
	for other: XREBlueprintCanvas.Card in cards: other.node.visible = true


## Connectors that left their free places: two inputs of the added Set put by hand, with their rings, from
## above; and the added For Each, two of its outputs wired and those neighbours moved aside, its connectors
## pulled their way, from below. The moves are previews, drawn again after; the wires are undone by the run.
func _shot_connector_places(added: Array[int]) -> void:
	var canvas := _service.canvas
	var graph := _service.blueprint.graph
	var set_block := added[1]
	var each := added[4]
	var array: int = added.back()
	canvas.preview_spot(set_block, 0, true, Vector2(-0.032, -0.03))
	canvas.preview_spot(set_block, 1, true, Vector2(0.032, 0.024))
	await _close_end(set_block, "62_connectors_pinned", 1.0)
	canvas.rebuild(graph)
	await _frames(6)
	# For Each's outputs: Loop Body, Element, Index, Completed.
	if not _service.blueprint.connect_blocks(each, 3, set_block, 0) or not _service.blueprint.connect_blocks(each, 2, array, 0):
		push_error("shot_blueprint_vr: the For Each outputs were not wired")
		return
	await _frames(10)
	var card := _card_of(each)
	var aside := card.node.position + card.node.basis.x.normalized() * 0.5
	canvas.preview_move(set_block, aside + Vector3.DOWN * 0.25)
	canvas.preview_move(array, aside + Vector3.DOWN * 0.45)
	await _close_end(each, "62_connectors_pulled", -1.0)
	canvas.rebuild(graph)
	await _frames(6)


## The end of node [param id], its top ([param way] 1) or its bottom one (-1), close and alone, from the
## front of it and from straight over it.
func _close_end(id: int, title: String, way: float) -> void:
	await _frames(6)
	var cards := _service.canvas.get("_cards") as Array
	var card := _card_of(id)
	if card == null: return
	for other: XREBlueprintCanvas.Card in cards: other.node.visible = other == card
	var at := card.node.global_transform * Vector3(0.0, card.riser.top if way > 0.0 else card.riser.bottom, 0.0)
	var facing := card.node.global_basis.z.normalized()
	for view: Array in [["slant", 0.7], ["over", 1.45]]:
		_look(at + (facing * cos(view[1] as float) + Vector3.UP * way * sin(view[1] as float)) * 0.26, at)
		await _frames(4)
		await _shot("%s_%s" % [title, view[0]])
	for other: XREBlueprintCanvas.Card in cards: other.node.visible = true


func _run() -> void:
	# XRE_SHOT_SCENE names the scene to shoot in, for when the editor reopens another one.
	var wanted := OS.get_environment("XRE_SHOT_SCENE")
	var asked := false
	for frame: int in 600:
		await get_tree().process_frame
		if _document.get_scene_root() != null and not EditorInterface.get_resource_filesystem().is_scanning():
			if wanted.is_empty() or _document.get_scene_root().scene_file_path == wanted: break
			if not asked:
				asked = true
				EditorInterface.open_scene_from_path(wanted)
	var scene := _document.get_scene_root() as Node3D
	if scene == null:
		printerr("shot_blueprint_vr: no scene")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(FOLDER)
	# XRE_SHOT_FEATURES=key=value,key=value: settings for this run only, not saved (as the graph lab's, D-164).
	for pair: String in OS.get_environment("XRE_SHOT_FEATURES").split(",", false):
		var parts := pair.split("=")
		if parts.size() != 2 or not _document.features.set_value(StringName(parts[0].strip_edges()), StringName(parts[1].strip_edges()), false):
			printerr("shot_blueprint_vr: XRE_SHOT_FEATURES: %s not set" % pair)
	for key: StringName in XREFeatureSettings.DEFINITIONS:
		print("shot_blueprint_vr: setting %s = %s" % [key, _document.features.get_value(key)])
	_right = XRControllerTracker.new()
	_right.name = &"right_hand"
	_right.type = XRServer.TRACKER_CONTROLLER
	_left = XRControllerTracker.new()
	_left.name = &"left_hand"
	_left.type = XRServer.TRACKER_CONTROLLER
	XRServer.add_tracker(_right)
	XRServer.add_tracker(_left)
	for tracker: XRControllerTracker in [_left, _right]:
		tracker.set_pose(&"aim", Transform3D(Basis.IDENTITY, Vector3(-50, 0, 0)), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	_rig = XRERig.new()
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.world_3d = scene.get_world_3d()
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.add_child(_rig)
	add_child(_viewport)
	_rig.camera.current = true
	_rig.camera.fov = 90.0
	var icons := XREIcons.new(_document, _rig)
	_rig.add_child(icons)
	var palette := XREPalette.new(_document, _rig)
	_rig.add_child(palette)
	var panels := XREPanels.new(_document, _rig, palette, EditorInterface.get_editor_theme(), 1.0)
	_rig.add_child(panels)
	_service = XREBlueprints.new(_document, _rig, icons, EditorInterface.get_editor_theme())
	_rig.add_child(_service)
	panels.set_blueprints(_service)
	# XRE_SHOT_HOST names another object of the scene whose graph to shoot.
	var host_name := OS.get_environment("XRE_SHOT_HOST") if OS.has_environment("XRE_SHOT_HOST") else "GreenCube"
	var host := scene.get_node_or_null(NodePath(host_name)) as Node3D
	if host == null:
		printerr("shot_blueprint_vr: no %s in %s (%s)" % [host_name, scene.name, scene.scene_file_path])
		get_tree().quit(1)
		return
	# Standing about where the user stood: a step back from the table, eyes at 1.6 m.
	var head := Vector3(host.global_position.x - 0.1, 1.6, host.global_position.z + 1.1)
	_look(head, host.global_position)
	_document.select([host], XREDocument.Source.TOOL)
	await _frames()
	_service.open_selected()
	await _frames(10)
	var start := _service.blueprint.history.get_version()
	# XRE_SHOT_ONLY=pins shoots only the cards whose pins change (D-140).
	# XRE_SHOT_ONLY=functions shoots only the graph's own functions (docs/blueprint_functions.md).
	if OS.get_environment("XRE_SHOT_ONLY") in ["pins", "probe", "keyboard", "collections", "functions", "stats", "riser", "connectors", "stretch", "feedback", "presets", "numbers"]:
		match OS.get_environment("XRE_SHOT_ONLY"):
			"presets": await _shot_presets(head)
			"riser": await _shot_riser(head)
			"stretch": await _shot_stretch(head)
			"feedback": await _shot_feedback(head)
			"connectors": await _shot_connectors(head)
			"numbers": await _shot_numbers(head, host)
			"pins": await _shot_pins()
			"probe": await _shot_probe(head, host)
			"keyboard": await _shot_keyboard()
			"collections": await _shot_collections(head, host)
			"functions": await _shot_functions()
			"stats": await _stats()
		while _service.blueprint.history.get_version() > start: _service.blueprint.undo()
		await _frames()
		print("shot_blueprint_vr: done, graph back to version %d" % _service.blueprint.history.get_version())
		get_tree().quit(0)
		return
	_look(head, host.global_position)
	await _shot("01_overview")
	var cards := _service.canvas.get("_cards") as Array
	await _shot_sides(head, cards)
	for card: XREBlueprintCanvas.Card in cards:
		var face := card.node.global_transform
		_look(face.origin + face.basis.z.normalized() * 0.35, face.origin)
		await _shot("02_card_%d" % card.id)
	# Each card again under the ray: in focus, with its trash as Node style shows it (D-099).
	for card: XREBlueprintCanvas.Card in cards:
		var face := card.node.global_transform
		_aim(face.origin, face.basis.z.normalized())
		_look(face.origin + face.basis.z.normalized() * 0.35, face.origin)
		await _shot("02b_card_%d_focus" % card.id)
	_aim(Vector3(-50, 0, 0), Vector3.BACK)
	# The ray from a hand below and to the right onto a card in focus: it must stay over the card, its ports and tokens.
	var target_card := cards[1] as XREBlueprintCanvas.Card
	var card_pose := target_card.node.global_transform
	var eye := card_pose.origin + card_pose.basis.z.normalized() * 0.6
	_look(eye, card_pose.origin)
	var hand_point := eye + Vector3(0.15, -0.3, -0.05)
	_right.set_pose(&"aim", Transform3D(Basis.looking_at(card_pose.origin - hand_point), hand_point), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await _shot("24_ray_on_card")
	_aim(Vector3(-50, 0, 0), Vector3.BACK)
	_look(head, host.global_position)
	await _shot("03_objects")
	_look(head.lerp(host.global_position, 0.6), host.global_position)
	await _shot("04_objects_close")
	_service.call("_open_petals", 1, host, host.global_position)
	_look(head, host.global_position)
	await _shot("05_petals")
	_look(head.lerp(host.global_position, 0.5), host.global_position + Vector3(0.1, 0.1, 0))
	await _shot("06_petals_close")
	(_service.get("_petals") as XREBlueprintPetals).close()
	_document.select([], XREDocument.Source.TOOL)
	await _frames()
	_look(head, host.global_position)
	await _shot("07_member_petals")
	_look(head + Vector3(0.5, 0, 0), host.global_position)
	await _shot("08_member_petals_side")
	# A click on Rotate X's connected In port, then the ray off to the side.
	var front := (cards[1] as XREBlueprintCanvas.Card).node.global_basis.z.normalized()
	var port := _service.canvas.to_global(_service.canvas.port_position(2, 0, true))
	_aim(port, front)
	await _frames()
	_right.set_input(&"trigger", 1.0)
	await _frames()
	_right.set_input(&"trigger", 0.0)
	await _frames()
	_aim(port + Vector3(0.0, -0.25, 0.1), front)
	_look(port + front * 0.6 + Vector3(0, 0.1, 0), port)
	await _shot("09_port_click")
	_service.cancel_connection()
	await _frames()
	# A click on the Angle token: the keyboard.
	var token := _service.canvas.token_transform(2, "angle").origin
	_aim(token, front)
	await _frames()
	_right.set_input(&"trigger", 1.0)
	await _frames(2)
	_right.set_input(&"trigger", 0.0)
	await _frames(6)
	_aim(Vector3(-50, 0, 0), front)
	_look(token + front * 0.6 + Vector3(0, 0.1, 0), token)
	await _shot("10_keyboard")
	_look(head, token)
	await _shot("11_keyboard_far")
	(_service.get("_keyboard") as XREVirtualKeyboard).close()
	# The Vector window of a vector token, the rest dimmed (D-061).
	var editor := _service.get("_token_editor") as XREBlueprintTokenEditor
	var vector_block := -1
	for block: Dictionary in _service.blueprint.graph.nodes:
		if (block["params"] as Dictionary).get("value") is Vector3: vector_block = block["id"]
	if vector_block < 0:
		# A graph without one gets a Set position, undone with the rest before the editor quits.
		_service.add_block("set_property")
		await _frames(3)
		vector_block = _service.blueprint.graph.nodes.back()["id"]
		_service.blueprint.choose_target(vector_block, host)
		_service.call("_set_token", vector_block, "property", "position", "Set Token")
		_service.call("_set_token", vector_block, "value", Vector3(1, 0.5, 0), "Set Token")
		await _frames(3)
	if vector_block >= 0:
		_look(head, host.global_position)
		await _frames()
		_service.call("_open_vector", vector_block, "value", "", Vector3(1, 0.5, 0))
		await _frames(4)
		var vector_window := panels.find_window(XREBlueprintVectorTab)
		if vector_window != null:
			var at := vector_window.global_position
			_look(at + vector_window.global_basis.z * 0.75 + Vector3(0.1, 0.1, 0), at)
			await _shot("12_vector_window")
			editor.begin_pull(1)
			editor.pull_to(1, 0.1, 0.0)
			await _shot("12b_vector_pulled")
			_look(head, at)
			await _shot("12c_vector_dimmed")
			# The keypad of one axis, low on the window, square to the eyes (D-067).
			_service.vector_panel.get_component_button(1).pressed.emit()
			await _frames(4)
			_look(head, (_service.get("_keyboard") as Node3D).global_position.lerp(at, 0.5))
			await _shot("12d_vector_axis_keypad")
			(_service.get("_keyboard") as XREVirtualKeyboard).close()
			_service.set("_token_edit", {})
			panels.call("_close_window", vector_window)
			await _frames(3)
	# The number line of a number held by the trigger (D-062).
	var number_pose := Transform3D(XREPanels.facing(token, head, Vector3.UP), token)
	editor.open_dial(number_pose, 1.5)
	editor.line_to(0.05, 0.0)
	_look(token + front * 0.5 + Vector3(0, 0.05, 0), token)
	await _shot("16_number_line")
	# A Delay's line begins at zero (D-064).
	editor.open_dial(number_pose, 0.0, 0.0)
	editor.line_to(0.05, 0.0)
	await _shot("16b_number_line_zero")
	editor.close()
	# The block menu: the chips, the row of sections, the search (D-063).
	_service.open_block_menu()
	await _frames(6)
	var menu_window := panels.find_window(XREBlueprintPaletteTab)
	if menu_window != null:
		_look(menu_window.global_position + menu_window.global_basis.z * 0.7, menu_window.global_position)
		await _shot("17_block_menu")
	_service.close_block_palette()
	await _frames(3)
	await _shot_d090(head, host)
	# The Color window (D-064): the 2D picker, then the globe of colors; the user's setting back.
	var colors := _document.features.get_value(XREFeatureSettings.COLOR_INPUT)
	_look(head, host.global_position)
	_service.add_block("equals")
	await _frames(4)
	var equal: int = _service.blueprint.graph.nodes.back()["id"]
	_service.call("_set_token", equal, "a", Color("3399e6"), "Set Token")
	await _frames(4)
	for mode: StringName in [XREFeatureSettings.PICKER, XREFeatureSettings.GLOBE]:
		_document.features.set_value(XREFeatureSettings.COLOR_INPUT, mode)
		_look(head, host.global_position)
		await _frames()
		_service.call("_open_color", equal, "a", "", Color("3399e6"))
		await _frames(6)
		var color_window := panels.find_window(XREBlueprintColorTab)
		if color_window == null: continue
		var at := color_window.global_position
		_look(head, at)
		await _shot("18_color_%s" % mode)
		if mode == XREFeatureSettings.GLOBE:
			editor.turn_globe(0.9, 0.35)
			_look(at + color_window.global_basis.z * 0.45 + Vector3(0.05, 0.05, 0), at)
			await _shot("18b_color_globe_turned")
			# The pipette in the right hand instead of its controller (D-065), aimed at the cards.
			_look(head, at)
			var hand_at := head + (at - head) * 0.75 + _rig.camera.global_basis.x * 0.14
			var aim_basis := Basis.looking_at(host.global_position - hand_at, Vector3.UP)
			_right.set_pose(&"aim", Transform3D(aim_basis, hand_at), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
			_right.set_pose(&"grip", Transform3D(aim_basis, hand_at + aim_basis.z * 0.05), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
			_service.color_panel.get_pipette_button().toggled.emit(true)
			await _frames(4)
			_look(head, hand_at)
			await _shot("18c_pipette")
			print("shot_blueprint_vr: Color window pixel ", color_window.color_at_pixel(Vector2(20, color_window.size_px.y * 0.5)), " right controller shown ", _rig.right_controller.is_model_shown())
			_service.color_panel.get_pipette_button().toggled.emit(false)
			_right.set_pose(&"aim", Transform3D(Basis.IDENTITY, Vector3(-50, 0, 0)), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		panels.call("_close_window", color_window)
		await _frames(3)
	_document.features.set_value(XREFeatureSettings.COLOR_INPUT, colors)
	# Operators as Unreal draws them (D-065), beside Equal: an integer into Add, a vector scaled, a comparison, logic.
	var values := _document.features.get_value(XREFeatureSettings.VALUE_INPUT)
	_document.features.set_value(XREFeatureSettings.VALUE_INPUT, XREFeatureSettings.PUCKS)
	var graph := _service.blueprint.graph
	var corner: Vector2 = graph.find_node(equal)["position"]
	var count := _service.blueprint.insert_block(XREBlueprintGraph.make_node(0, "value", Vector2.ZERO), corner + Vector2(-320, 170))
	_service.blueprint.set_parameter(count, "value", 4)
	var sum := _service.blueprint.insert_block(XREBlueprintGraph.make_operator(0, "add", Vector2.ZERO), corner + Vector2(0, 170))
	_service.blueprint.connect_blocks(count, 0, sum, 0)
	var scaled := _service.blueprint.insert_block(XREBlueprintGraph.make_operator(0, "multiply", Vector2.ZERO), corner + Vector2(0, 330))
	_service.blueprint.set_parameter(scaled, "a", Vector3(1, 2, 3))
	_service.blueprint.set_parameter(scaled, "b", 2.0)
	_service.blueprint.insert_block(XREBlueprintGraph.make_operator(0, "less_equal", Vector2.ZERO), corner + Vector2(260, 170))
	_service.blueprint.insert_block(XREBlueprintGraph.make_operator(0, "and", Vector2.ZERO), corner + Vector2(260, 330))
	_service.blueprint.insert_block(XREBlueprintGraph.make_operator(0, "not", Vector2.ZERO), corner + Vector2(500, 330))
	await _frames(6)
	var middle := _service.canvas.to_global(_service.canvas.get_block_position(sum))
	_look(middle + _service.canvas.global_basis.z * 0.55 + Vector3(0.12, 0.05, 0), middle + Vector3(0.12, -0.05, 0))
	await _shot("19_operators")
	# A variable's start value is a puck, with plugs too.
	var variables := _document.features.get_value(XREFeatureSettings.VARIABLE_INPUT)
	_document.features.set_value(XREFeatureSettings.VALUE_INPUT, XREFeatureSettings.PLUGS)
	_document.features.set_value(XREFeatureSettings.VARIABLE_INPUT, XREFeatureSettings.BOXES)
	await _frames(6)
	if not graph.variables.is_empty():
		var box := _service.canvas.to_global(_service.canvas.get_boxes().box_point(str(graph.variables[0]["name"])))
		_look(box + _service.canvas.global_basis.z * 0.35 + Vector3(0.05, 0.08, 0), box)
		await _shot("20_variable_box")
		# Close enough to see its rim over the lid (D-114).
		_look(box + _service.canvas.global_basis.z * 0.12, box)
		await _shot("20b_variable_box_close")
	_document.features.set_value(XREFeatureSettings.VALUE_INPUT, values)
	_document.features.set_value(XREFeatureSettings.VARIABLE_INPUT, variables)
	await _frames(3)
	var tray := panels.find_window(XREBlueprintTokensTab)
	if tray != null:
		_look(tray.global_position + tray.global_basis.z * 0.6, tray.global_position)
		await _shot("13_tray")
	# Targets as adapters, then the user's setting back.
	var targets := _document.features.get_value(XREFeatureSettings.TARGET_INPUT)
	_document.features.set_value(XREFeatureSettings.TARGET_INPUT, XREFeatureSettings.ADAPTER)
	await _frames(6)
	_look(head, host.global_position)
	await _shot("14_adapters")
	for card: XREBlueprintCanvas.Card in _service.canvas.get("_cards") as Array:
		var frame := card.node.global_transform
		_look(frame.origin + frame.basis.z.normalized() * 0.4 - frame.basis.x.normalized() * 0.1, frame.origin)
		await _shot("15_adapter_card_%d" % card.id)
	_document.features.set_value(XREFeatureSettings.TARGET_INPUT, targets)
	print("shot_blueprint_vr: dimmer shown ", (_service.get("_dimmer") as Node3D).is_visible_in_tree())
	_service.cancel_connection()
	_service.close_block_palette()
	# Branch, Get Time and Random under the ray, as Node style and Node shrink show them (D-106).
	var extras: Array[Dictionary] = [XREBlueprintGraph.make_node(0, "branch", Vector2.ZERO),
			XREBlueprintGraph.make_call(0, XREBlueprintFunctions.static_function("XREBlueprintLibrary", "get_time"), Vector2.ZERO),
			XREBlueprintGraph.make_call(0, XREBlueprintFunctions.global("randi_range"), Vector2.ZERO)]
	for index: int in extras.size():
		_service.call("_add_from_menu", {"id": "shot:extra_%d" % index, "title": XREBlueprintGraph.title(extras[index]), "target": null, "block": extras[index]})
		await _frames(6)
		var added_id: int = _service.blueprint.graph.nodes.back()["id"]
		var extra: XREBlueprintCanvas.Card = null
		for card: XREBlueprintCanvas.Card in _service.canvas.get("_cards") as Array:
			if card.id == added_id: extra = card
		if extra == null: continue
		var spot := extra.node.global_transform
		_aim(spot.origin, spot.basis.z.normalized())
		_look(spot.origin + spot.basis.z.normalized() * 0.5, spot.origin)
		await _shot("23_extra_%d_focus" % index)
		_aim(Vector3(-50, 0, 0), Vector3.BACK)
		# Each where the one before stood: taken back before the next.
		_service.blueprint.undo()
		await _frames(3)
	# An engine method's card, Rotate X, under the ray: its class's icon on the header's circle (D-099).
	_service.call("_add_from_menu", {"id": "shot:rotate_x", "title": "Rotate X", "target": null,
			"block": XREBlueprintGraph.make_call(0, XREBlueprintFunctions.method("Node3D", "rotate_x"), Vector2.ZERO)})
	await _frames(6)
	var added := _service.canvas.get("_cards") as Array
	var rotate := added.back() as XREBlueprintCanvas.Card
	var at := rotate.node.global_transform
	_aim(at.origin, at.basis.z.normalized())
	_look(at.origin + at.basis.z.normalized() * 0.35, at.origin)
	await _shot("22_engine_method_focus")
	_aim(Vector3(-50, 0, 0), Vector3.BACK)
	while _service.blueprint.history.get_version() > start: _service.blueprint.undo()
	await _frames()
	print("shot_blueprint_vr: done, graph back to version %d" % _service.blueprint.history.get_version())
	get_tree().quit(0)
