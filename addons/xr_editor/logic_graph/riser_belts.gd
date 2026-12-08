@tool
class_name XRERiserBelts
extends RefCounted
## Where the ports of a Riser node's belt stand round it (docs/graph_3d_riser.md, item 3): as connections
## do in draw.io, each port by itself. A floating port turns towards the sum of the directions to the far
## ends of its wires, as a sign's port on its rim does ([method XREBlueprintCanvas._lay_rims]); a pinned
## one stays at its angle; a port without a wire goes into the middle of the widest free gap, on a corner
## of the prism when the corner leaves room. No two nearer than [constant LEAST], or 360° / n past seven.
## Angles are radians about the vertical in the node's axes, 0 along +Z, as [code]atan2(x, z)[/code].
## Pure: no nodes; [method lay_into] allocates nothing once its buffers have grown (invariant 4).

## The least angle between two ports of a belt, as on a sign's rim (D-115).
const LEAST := deg_to_rad(50.0)
## Sweeps that push ports apart.
const SWEEPS := 24
## No wanted angle: the port has no wire.
const FREE := INF

## Buffers of [method lay_into], grown to the most ports a belt has had: which ports have their angle, the
## angles taken round the belt, the ports in the order of their angles.
static var _placed := PackedByteArray()
static var _taken := PackedFloat32Array()
static var _order := PackedInt32Array()


## The angle of each of [param count] ports: [param wanted][i] where its wires pull it ([constant FREE] for
## none), [param pinned][i] true where that angle is pinned and stays. [param fixed] lays them in their
## order at a step of 90° (360° / n past four) from the first face instead (Belt ports Fixed). The corners a
## port without a wire takes are those of a box [param half] wide each way in X and Z: a square's unless
## the node's sides are stretched apart (D-189).
static func lay(wanted: PackedFloat32Array, pinned: PackedByteArray, count: int, fixed: bool = false, half: Vector2 = Vector2.ONE) -> PackedFloat32Array:
	var angles := PackedFloat32Array()
	angles.resize(count)
	lay_into(angles, wanted, pinned, count, fixed, half)
	return angles


## As [method lay], into the first [param count] of [param angles], which holds that many: packed arrays are
## shared, so a caller's own buffers serve a layout of every frame without allocating.
static func lay_into(angles: PackedFloat32Array, wanted: PackedFloat32Array, pinned: PackedByteArray, count: int, fixed: bool = false, half: Vector2 = Vector2.ONE) -> void:
	if count == 0: return
	if fixed:
		var step := TAU / maxi(4, count)
		for index: int in count: angles[index] = index * step
		return
	if _placed.size() < count:
		_placed.resize(count)
		_taken.resize(count)
		_order.resize(count)
	for index: int in count:
		_placed[index] = 1 if wanted[index] != FREE else 0
		angles[index] = wanted[index] if _placed[index] != 0 else 0.0
	for index: int in count:
		if _placed[index] != 0: continue
		angles[index] = _free_angle(angles, count, index, half)
		_placed[index] = 1
	var least := minf(LEAST, TAU / count)
	if count * LEAST >= TAU:
		# Past seven the belt is full: 360° / n apart, in the order of their angles, from the first's. Sorted by
		# insertion, as the engine sorts so few, with no comparator to make.
		for index: int in count: _order[index] = index
		for at: int in range(1, count):
			var item := _order[at]
			var key := fposmod(angles[item], TAU)
			var to := at - 1
			while to >= 0 and fposmod(angles[_order[to]], TAU) > key:
				_order[to + 1] = _order[to]
				to -= 1
			_order[to + 1] = item
		var from := angles[_order[0]]
		for at: int in count:
			if index_pinned(pinned, _order[at]): from = angles[_order[at]] - at * least
		for at: int in count: angles[_order[at]] = wrapf(from + at * least, -PI, PI)
		return
	for _sweep: int in SWEEPS:
		var moved := false
		for first: int in count:
			for second: int in range(first + 1, count):
				var gap := angle_difference(angles[first], angles[second])
				var need := least - absf(gap)
				if need <= 0.0001: continue
				var first_pinned := index_pinned(pinned, first)
				var second_pinned := index_pinned(pinned, second)
				if first_pinned and second_pinned: continue
				var sign := 1.0 if gap >= 0.0 else -1.0
				if first_pinned: angles[second] += need * sign
				elif second_pinned: angles[first] -= need * sign
				else:
					angles[first] -= need * 0.5 * sign
					angles[second] += need * 0.5 * sign
				moved = true
		if not moved: break
	for index: int in count: angles[index] = wrapf(angles[index], -PI, PI)


## Whether port [param index] is pinned in [param pinned].
static func index_pinned(pinned: PackedByteArray, index: int) -> bool:
	return index < pinned.size() and pinned[index] != 0


## Where a port without a wire goes: on a corner of the box [param half] wide when no port is placed yet,
## the [param index]th corner; else into the widest gap between the placed ones, on the corner of its
## middle's quarter if that leaves [constant LEAST] on both sides, in its middle otherwise.
static func _free_angle(angles: PackedFloat32Array, count: int, index: int, half: Vector2) -> float:
	# The placed ones' angles round the belt, in order: sorted by insertion in the buffer, past its count stale.
	var taken := 0
	for other: int in count:
		if _placed[other] == 0: continue
		var angle := fposmod(angles[other], TAU)
		var to := taken - 1
		while to >= 0 and _taken[to] > angle:
			_taken[to + 1] = _taken[to]
			to -= 1
		_taken[to + 1] = angle
		taken += 1
	if taken == 0: return corner_angle(index, half)
	var best := -1.0
	var low := 0.0
	for at: int in taken:
		var high := _taken[at + 1] if at + 1 < taken else _taken[0] + TAU
		if high - _taken[at] > best:
			best = high - _taken[at]
			low = _taken[at]
	var middle := low + best * 0.5
	var corner := corner_angle(int(roundf((middle - PI * 0.25) / (PI * 0.5))), half)
	if corner - low >= LEAST and low + best - corner >= LEAST: return corner
	return middle


## The angle of corner [param index] of a box [param half] wide each way in X and Z: the corner of quarter
## [param index] counted from +Z towards +X, a whole turn more for each four.
static func corner_angle(index: int, half: Vector2) -> float:
	var first := atan2(half.x, half.y)
	var quarter := posmod(index, 4)
	var turn := TAU * float((index - quarter) / 4)
	return turn + (first if quarter == 0 else PI - first if quarter == 1 else PI + first if quarter == 2 else TAU - first)


## The angle that points along [param direction] (in the node's axes), [constant FREE] when it has no
## horizontal part.
static func angle_of(direction: Vector3) -> float:
	if Vector2(direction.x, direction.z).length_squared() < 1e-10: return FREE
	return atan2(direction.x, direction.z)


## The horizontal direction of [param angle].
static func direction_of(angle: float) -> Vector3:
	return Vector3(sin(angle), 0.0, cos(angle))


## How far from the axis a ray at [param angle] leaves a box [param half] wide each way in X and Z.
static func surface(half: Vector2, angle: float) -> float:
	var x := absf(sin(angle))
	var z := absf(cos(angle))
	var along_x := half.x / x if x > 1e-4 else INF
	var along_z := half.y / z if z > 1e-4 else INF
	return minf(along_x, along_z)
