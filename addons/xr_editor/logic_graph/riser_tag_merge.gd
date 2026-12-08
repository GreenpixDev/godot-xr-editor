@tool
class_name XRERiserTagMerge
extends RefCounted
## Tag drawing Per graph (stage 7 of docs/graph_3d_riser.md, the author's decision of 2026-12-04): the plates and
## the text of the name tags of every settled Riser node ([XRERiserTags], D-186) as one mesh of plates for each
## look and one mesh of text for the whole graph, children of the canvas, in place of a mesh of plates and one of
## text on each node. A node's [XRECardMerge] gathers its tags as before but leaves them to this merge
## ([member XRECardMerge.boards_out]); here they are placed by the node's transform in the canvas's space, each
## board's middle into CUSTOM0 for the shader that turns it to the eye, and merged again, all of them, once in a
## frame that any of them changed in. A held node and one that moves draw their own tags till they stand.

## By block id: the node's merge, and its transform in the canvas when it was last taken in.
var _merges: Dictionary[int, XRECardMerge] = {}
var _places: Dictionary[int, Transform3D] = {}
## The canvas the meshes are children of.
var _host: Node3D
## By the plates' look: the merged mesh; the merged text.
var _meshes: Dictionary = {}
var _text: MeshInstance3D
var _text_merger: XRETextMerger
## Whether something of the tags changed since the last [method merge].
var dirty := false
## Merges made, for the tests and probes.
var merges := 0
## The lists [method merge] fills, kept from one merge to the next.
var _list_meshes: Dictionary = {}
var _list_places: Dictionary = {}
var _list_colors: Dictionary = {}
var _list_pivots: Dictionary = {}
var _list_sorting: Dictionary = {}
var _labels: Array = []
var _label_places: Array = []
var _label_seen := PackedFloat32Array()
var _label_pivots := PackedVector3Array()


func _init(host: Node3D) -> void:
	_host = host


## Takes [param merge]'s tags, of block [param id] whose node stands at [param place] in the canvas, into the
## graph's meshes from the next [method merge] on; again with a new place when the node moved.
func join(id: int, merge: XRECardMerge, place: Transform3D) -> void:
	_merges[id] = merge
	_places[id] = place
	dirty = true


## The tags of block [param id] are no longer the graph's.
func leave(id: int) -> void:
	if not _merges.has(id): return
	_merges.erase(id)
	_places.erase(id)
	dirty = true


## Whether the tags of block [param id] are in the graph's meshes.
func holds(id: int) -> bool:
	return _merges.has(id)


## Where the node of block [param id] stood when its tags were last taken in.
func place_of(id: int) -> Transform3D:
	return _places.get(id, Transform3D.IDENTITY)


## Forgets every node's tags, as a rebuild frees the nodes; the meshes draw nothing after the next merge.
func clear() -> void:
	_merges.clear()
	_places.clear()
	dirty = true


## Merges the tags of every node taken in, as they are now.
func merge() -> void:
	dirty = false
	merges += 1
	for key: Array in _list_meshes:
		(_list_meshes[key] as Array).clear()
		(_list_places[key] as Array).clear()
		# Packed arrays in a dictionary: put back, not changed in place.
		_list_colors[key] = PackedColorArray()
		_list_pivots[key] = PackedVector3Array()
		_list_sorting[key] = -INF
	_labels.clear()
	_label_places.clear()
	_label_seen.clear()
	_label_pivots.clear()
	var label_sorting := -INF
	for id: int in _merges:
		var merge := _merges[id]
		# A node hidden (Graph detail's farthest level) hides its tags: its level's change merges it again.
		if not merge.boards_out or not merge.card_node.visible: continue
		var place := _places[id]
		# A board is turned by the shader: only the node's size goes into a part's place on it.
		var size := Transform3D(Basis.from_scale(place.basis.get_scale()), Vector3.ZERO)
		var lists := merge.get_board_lists()
		for key: Array in lists:
			if key[0] != &"board": continue
			var list: Array = lists[key]
			var count := (list[0] as Array).size()
			if count == 0: continue
			if not _list_meshes.has(key):
				_list_meshes[key] = []
				_list_places[key] = []
				_list_colors[key] = PackedColorArray()
				_list_pivots[key] = PackedVector3Array()
				_list_sorting[key] = -INF
			var places: Array = _list_places[key]
			var colors: PackedColorArray = _list_colors[key]
			var pivots: PackedVector3Array = _list_pivots[key]
			var part_places: Array = list[1]
			var part_pivots: PackedVector3Array = list[4]
			(_list_meshes[key] as Array).append_array(list[0] as Array)
			colors.append_array(list[2] as PackedColorArray)
			for index: int in count:
				places.append(size * (part_places[index] as Transform3D))
				pivots.append(place * part_pivots[index])
			_list_colors[key] = colors
			_list_pivots[key] = pivots
			var sorting: PackedFloat32Array = list[3]
			_list_sorting[key] = maxf(float(_list_sorting[key]), sorting[sorting.size() - 1])
		var labels := merge.get_board_labels()
		if labels.is_empty(): continue
		_labels.append_array(labels)
		var label_places := merge.get_board_label_places()
		var label_pivots := merge.get_board_label_pivots()
		for index: int in labels.size():
			_label_places.append(size * (label_places[index] as Transform3D))
			_label_pivots.append(place * label_pivots[index])
		_label_seen.append_array(merge.get_board_label_seen())
		label_sorting = maxf(label_sorting, merge.get_board_label_sorting())
	for key: Array in _list_meshes:
		var count := (_list_meshes[key] as Array).size()
		var mesh: MeshInstance3D = _meshes.get(key)
		if count == 0:
			if mesh != null: mesh.visible = false
			continue
		if mesh == null:
			mesh = _made("MergedTags")
			_meshes[key] = mesh
		mesh.visible = true
		mesh.sorting_offset = float(_list_sorting[key])
		XRECardMerge.merger().merge(mesh.mesh as ArrayMesh, _list_meshes[key], _list_places[key], _list_colors[key], count,
				XRECardMerge.material_of(key), _list_pivots[key])
	if _labels.is_empty():
		if _text != null: _text.visible = false
		return
	if _text == null: _text = _made("MergedTagText")
	_text.visible = true
	_text.sorting_offset = label_sorting
	if _text_merger == null:
		_text_merger = XRETextMerger.new()
		_text_merger.set_board_shaders(XRERiserTags.text_shader(false), XRERiserTags.text_shader(true))
	_text_merger.merge(_text.mesh as ArrayMesh, _labels, _label_places, _label_seen, _labels.size(), _label_pivots)


## A merged mesh of the graph's tags, under the canvas. Sorted by the canvas's origin, not its box: the plates and
## the text then keep the order their sorting offsets give them, as on a node.
func _made(title: String) -> MeshInstance3D:
	var mesh := XRERig.create_vr_mesh(ArrayMesh.new(), null)
	mesh.name = title
	mesh.sorting_use_aabb_center = false
	mesh.set_meta(&"painted", true)
	mesh.set_meta(XRECardMerge.MERGED, true)
	_host.add_child(mesh)
	return mesh


## How many meshes of the graph's tags draw now.
func mesh_count() -> int:
	var count := 0
	for key: Array in _meshes:
		if (_meshes[key] as MeshInstance3D).visible: count += 1
	if _text != null and _text.visible: count += 1
	return count


## The plates' meshes, for the tests.
func get_meshes() -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	for key: Array in _meshes: meshes.append(_meshes[key])
	return meshes


## The text's mesh, for the tests; null when there is none.
func get_text_mesh() -> MeshInstance3D:
	return _text if _text != null and _text.visible else null


## Forgets the nodes and frees the meshes.
func release() -> void:
	_merges.clear()
	_places.clear()
	for key: Array in _meshes:
		if is_instance_valid(_meshes[key]): (_meshes[key] as MeshInstance3D).queue_free()
	_meshes.clear()
	if is_instance_valid(_text): _text.queue_free()
	_text = null
