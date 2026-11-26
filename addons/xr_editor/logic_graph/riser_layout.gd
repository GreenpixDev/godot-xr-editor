@tool
class_name XRERiserLayout
extends RefCounted
## Where Riser nodes stand that have no place of their own yet (Riser layout, docs/graph_3d_riser.md,
## item 5). Columns: time runs down. Each chain of execution from its start (an event, an Entry, a block
## nothing executes) goes down a column from [member top], a gap of [constant GAP] between nodes; below
## [member low] it goes on at the top of a column [constant STEP] to the right. The branches of a block
## with several execution outputs (Branch, Sequence) start [constant BRANCH_DROP] below it,
## [constant BRANCH_SPREAD] apart side by side. Cards: the chains where their cards are. Spiral: the
## chains in their order round the head. A pure source stands by its first consumer, out from its column
## and a little higher (data flows down too), its own sources further out, in the order of their
## consumers' inputs. The rest stand in a row under the columns. Pure: positions only, in the graph's space.

## Gap between nodes in a column (proposal).
const GAP := 0.03
## Step between columns (proposal).
const STEP := 0.30
## How far below a block its branches start, and how far apart they stand (proposal).
const BRANCH_DROP := 0.12
const BRANCH_SPREAD := 0.28
## Where a source stands from its consumer: this far out from the column, a little higher; each further
## source of the same consumer a turn round it and higher (proposals; the mockup's "Вычисление" crown).
const SOURCE_ASIDE := 0.17
const SOURCE_RISE := 0.03
const SOURCE_STACK := 0.04
const SOURCE_TURN := deg_to_rad(55.0)
## Spiral (proposals): its radius round the head, a later branch's turn further out, the angle of the first
## node, the step and the drop a node.
const SPIRAL_RADIUS := 0.85
const SPIRAL_OUTER := 0.25
const SPIRAL_START := -70.0
const SPIRAL_STEP := 15.0
const SPIRAL_DROP := 0.045

## The top of a column and the lowest point a node may reach, in the graph's space.
var top := 0.22
var low := -0.53
## Riser layout: Columns, Cards or Spiral.
var mode := XREFeatureSettings.COLUMNS
## Cards: where each block's card is, in the graph's space.
var cards: Dictionary[int, Vector3] = {}
## Spiral: the head, in the graph's space.
var head := Vector3(0, 0.12, 1.0)
## The yaws the layout gives (Spiral turns each node to its middle), by id.
var yaws: Dictionary[int, float] = {}
var _graph: XREBlueprintGraph
var _heights: Dictionary[int, float] = {}
var _places: Dictionary[int, Vector3] = {}
var _right := 0.0
## The x of the column each node belongs to: a source's is its consumer's.
var _axes: Dictionary[int, float] = {}
## The chains' nodes in the order they were laid; those of a later branch.
var _order: Array[int] = []
var _outer: Dictionary[int, bool] = {}
## The execution edges by index, and each block's targets by output port, laid down once a layout.
var _exec_edges: Dictionary[int, bool] = {}
var _targets: Dictionary[int, Dictionary] = {}


## Places for the blocks of [param heights] (id to its node's height) of [param graph] that
## [param known] (id to place) has none for; the known ones stay and are not returned.
func lay(graph: XREBlueprintGraph, heights: Dictionary[int, float], known: Dictionary[int, Vector3]) -> Dictionary[int, Vector3]:
	_graph = graph
	_heights = heights
	_places = known.duplicate()
	# Which edges carry execution, and each block's execution targets in its outputs' order, once a layout.
	_exec_edges.clear()
	_targets.clear()
	for index: int in graph.edges.size():
		var edge: Dictionary = graph.edges[index]
		var source := graph.find_node(edge["from"])
		if source.is_empty(): continue
		var outputs := graph.ports(source, false)
		var port := int(edge["from_port"])
		if port < 0 or port >= outputs.size() or int((outputs[port] as Array)[1]) != XREBlueprintGraph.EXEC: continue
		_exec_edges[index] = true
		var from := int(edge["from"])
		if not _targets.has(from): _targets[from] = {}
		(_targets[from] as Dictionary)[port] = int(edge["to"])
	_axes.clear()
	_order.clear()
	_outer.clear()
	yaws.clear()
	# Columns from x 0 whatever is placed already: a node placed by hand moves none of the others.
	_right = -INF
	var executed: Dictionary[int, bool] = {}
	for edge: Dictionary in graph.edges:
		if _is_exec_edge(edge): executed[int(edge["to"])] = true
	# Chains of execution, each from where it starts.
	for block: Dictionary in graph.nodes:
		var id: int = block["id"]
		if not heights.has(id) or _places.has(id) or executed.has(id) or not _executes(block): continue
		var x := 0.0 if is_inf(_right) else _right + STEP
		_chain(id, x, top, false)
	# Blocks reached only from a placed one: below their source.
	var again := true
	while again:
		again = false
		for edge: Dictionary in graph.edges:
			if not _is_exec_edge(edge) or _places.has(int(edge["to"])) or not _places.has(int(edge["from"])) or not heights.has(int(edge["to"])): continue
			var from: Vector3 = _places[int(edge["from"])]
			_chain(int(edge["to"]), from.x, from.y - _half(int(edge["from"])) - BRANCH_DROP, false)
			again = true
	# The columns stand about the graph's middle, in front of the head.
	var left := INF
	var right := -INF
	for id: int in _order:
		left = minf(left, _places[id].x)
		right = maxf(right, _places[id].x)
	var shift := -(left + right) * 0.5 if left <= right else 0.0
	for id: int in _order:
		_places[id] += Vector3(shift, 0, 0)
		_axes[id] += shift
	if mode == XREFeatureSettings.CARDS:
		# Where the cards are: time left to right, as there.
		for id: int in _order:
			if cards.has(id): _places[id] = cards[id]
	elif mode == XREFeatureSettings.SPIRAL:
		# Round the head, 15° and 4.5 cm down a node; a later branch on a turn 25 cm further out.
		for index: int in _order.size():
			var id := _order[index]
			var angle := deg_to_rad(SPIRAL_START + index * SPIRAL_STEP)
			var radius := SPIRAL_RADIUS + (SPIRAL_OUTER if _outer.has(id) else 0.0)
			_places[id] = Vector3(head.x + sin(angle) * radius, top - index * SPIRAL_DROP, head.z - cos(angle) * radius)
			yaws[id] = -angle
	# Sources, from the consumers placed so far outwards.
	var pending := true
	while pending:
		pending = false
		var stacked: Dictionary[int, int] = {}
		for edge: Dictionary in graph.edges:
			var source := int(edge["from"])
			var consumer := int(edge["to"])
			if _places.has(source) or not heights.has(source) or not _places.has(consumer) or _is_exec_edge(edge): continue
			var at: Vector3 = _places[consumer]
			var count: int = stacked.get(consumer, 0)
			stacked[consumer] = count + 1
			# Out from the column's axis, the way its consumer already stands off it (else to its right); each
			# further source of the same consumer a step round it and up, in the order of the consumer's inputs.
			var out := Vector3(at.x - _axis_of(consumer), 0, at.z) if mode == XREFeatureSettings.COLUMNS else Vector3.ZERO
			out = out.normalized() if out.length() > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, yaws.get(consumer, 0.0))
			var round := out.rotated(Vector3.UP, floori((count + 1) * 0.5) * SOURCE_TURN * (1.0 if count % 2 == 0 else -1.0))
			_places[source] = at + round * SOURCE_ASIDE + Vector3(0, SOURCE_RISE + count * SOURCE_STACK, 0)
			_axes[source] = _axis_of(consumer)
			if yaws.has(consumer): yaws[source] = yaws[consumer]
			pending = true
	# The rest in a row under the columns.
	var row := 0.0
	for block: Dictionary in graph.nodes:
		var id: int = block["id"]
		if not heights.has(id) or _places.has(id): continue
		_places[id] = Vector3(row, low - 0.1, 0.0)
		row += 0.12
	var fresh: Dictionary[int, Vector3] = {}
	for id: int in _places:
		if not known.has(id): fresh[id] = _places[id]
	return fresh


## Lays the chain from [param id] down a column at [param x] from [param from_top]; [param outer] for a
## later branch's.
func _chain(id: int, x: float, from_top: float, outer: bool) -> void:
	var y := from_top
	var current := id
	while current >= 0 and not _places.has(current) and _heights.has(current):
		var height: float = _heights[current]
		if y - height < low and y < top - 0.001:
			x = maxf(x, _right) + STEP
			y = top
		_places[current] = Vector3(x, y - height * 0.5, 0.0)
		_axes[current] = x
		_order.append(current)
		if outer: _outer[current] = true
		_right = maxf(_right, x)
		y -= height + GAP
		var next: Array[int] = _exec_targets(current)
		if next.size() > 1:
			# Branches side by side below it, each a column of its own.
			var below := y - BRANCH_DROP + GAP
			for index: int in next.size():
				if _places.has(next[index]): continue
				var offset := (index - (next.size() - 1) * 0.5) * BRANCH_SPREAD
				_chain(next[index], x + offset, below, outer or index > 0)
			return
		current = next[0] if next.size() == 1 else -1


## The blocks [param id]'s execution outputs go to, in the order of its outputs.
func _exec_targets(id: int) -> Array[int]:
	var targets: Array[int] = []
	var by_port: Dictionary = _targets.get(id, {})
	var ports := by_port.keys()
	ports.sort()
	for port: Variant in ports: targets.append(int(by_port[port]))
	return targets


## The x of [param id]'s column: its own x for a node placed by hand.
func _axis_of(id: int) -> float:
	return _axes.get(id, (_places[id] as Vector3).x if _places.has(id) else 0.0)


func _half(id: int) -> float:
	return float(_heights.get(id, 0.075)) * 0.5


func _executes(block: Dictionary) -> bool:
	for spec: Array in _graph.ports(block, false):
		if int(spec[1]) == XREBlueprintGraph.EXEC: return true
	for spec: Array in _graph.ports(block, true):
		if int(spec[1]) == XREBlueprintGraph.EXEC: return true
	return false


func _is_exec_edge(edge: Dictionary) -> bool:
	var targets: Dictionary = _targets.get(int(edge["from"]), {})
	return targets.get(int(edge["from_port"]), -1) == int(edge["to"])
