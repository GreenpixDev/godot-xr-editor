@tool
class_name XRERiserBelts
extends RefCounted
## Where the ports of a Riser node's belt stand round it (docs/graph_3d_riser.md, item 3): as connections
## do in draw.io, each port by itself. A floating port turns towards the sum of the directions to the far
## ends of its wires, as a sign's port on its rim does ([method XREBlueprintCanvas._lay_rims]); a pinned
## one stays at its angle; a port without a wire goes into the middle of the widest free gap, on a corner
## of the prism when the corner leaves room. No two nearer than [constant LEAST], or 360° / n past seven.
## Angles are radians about the vertical in the node's axes, 0 along +Z, as [code]atan2(x, z)[/code].
## Pure: no nodes, no allocation beyond the result.

## The least angle between two ports of a belt, as on a sign's rim (D-115).
const LEAST := deg_to_rad(50.0)
## Sweeps that push ports apart.
const SWEEPS := 24
## No wanted angle: the port has no wire.
const FREE := INF


## The angle of each of [param count] ports: [param wanted][i] where its wires pull it ([constant FREE] for
## none), [param pinned][i] true where that angle is pinned and stays. [param fixed] lays them in their
## order at a step of 90° (360° / n past four) from the first face instead (Belt ports Fixed). The corners a
## port without a wire takes are those of a box [param half] wide each way in X and Z: a square's unless
## the node's sides are stretched apart (D-189).
static func lay(wanted: PackedFloat32Array, pinned: PackedByteArray, count: int, fixed: bool = false, half: Vector2 = Vector2.ONE) -> PackedFloat32Array:
	var angles := PackedFloat32Array()
	angles.resize(count)
	if count == 0: return angles
	if fixed:
		var step := TAU / maxi(4, count)
		for index: int in count: angles[index] = index * step
		return angles
	var placed: Array[bool] = []
	placed.resize(count)
	for index: int in count:
		placed[index] = wanted[index] != FREE
		angles[index] = wanted[index] if placed[index] else 0.0
	for index: int in count:
		if placed[index]: continue
		angles[index] = _free_angle(angles, placed, index, half)
		placed[index] = true
	var least := minf(LEAST, TAU / count)
	if count * LEAST >= TAU:
		# Past seven the belt is full: 360° / n apart, in the order of their angles, from the first's.
		var order: Array[int] = []
		for index: int in count: order.append(index)
		order.sort_custom(func(a: int, b: int) -> bool: return fposmod(angles[a], TAU) < fposmod(angles[b], TAU))
		var from := angles[order[0]]
		for at: int in count:
			if index_pinned(pinned, order[at]): from = angles[order[at]] - at * least
		for at: int in count: angles[order[at]] = wrapf(from + at * least, -PI, PI)
		return angles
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
	return angles


## Whether port [param index] is pinned in [param pinned].
static func index_pinned(pinned: PackedByteArray, index: int) -> bool:
	return index < pinned.size() and pinned[index] != 0


## Where a port without a wire goes: on a corner of the box [param half] wide when no port is placed yet,
## the [param index]th corner; else into the widest gap between the placed ones, on the corner of its
## middle's quarter if that leaves [constant LEAST] on both sides, in its middle otherwise.
static func _free_angle(angles: PackedFloat32Array, placed: Array[bool], index: int, half: Vector2) -> float:
	var taken := PackedFloat32Array()
	for other: int in angles.size():
		if placed[other]: taken.append(fposmod(angles[other], TAU))
	if taken.is_empty(): return corner_angle(index, half)
	taken.sort()
	var best := -1.0
	var low := 0.0
	for at: int in taken.size():
		var high := taken[at + 1] if at + 1 < taken.size() else taken[0] + TAU
		if high - taken[at] > best:
			best = high - taken[at]
			low = taken[at]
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
