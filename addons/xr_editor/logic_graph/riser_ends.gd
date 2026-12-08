@tool
class_name XRERiserEnds
extends RefCounted
## Where the connectors of one end of a Riser node stand (Riser ports Connectors, D-186; mockup
## https://claude.ai/artifact/BwkHUjYgywkoSR9WDhx8wJ): anywhere on the end, a square or, with Node sides
## stretched (D-189), a rectangle, inputs on the top one and outputs on the bottom one. A pinned connector stays; a wired free one pulls towards the far
## ends of its wires, nearer the rim the more aside they are; the others stand in free places; none nearer
## than [constant MIN_APART]. A place is (x, z) in the node's axes from the end's middle, in meters.
## Pure: no nodes; [method lay_into] allocates nothing once its buffers have grown (invariant 4).

## The least distance between two connectors' middles, the spacing of the free places, the room a
## connector keeps from the prism's side (proposals of the mockup).
const MIN_APART := 0.0235
const SPREAD := 0.027
const INSET := 0.0075
## The width a die, a sensor or a square grows to when an end has more connectors than it holds.
const GROWN := 0.062
## Wires that end nearer than this to the node's axis pull no connector, but the execution to the middle;
## from this far aside they pull to the rim.
const MIDDLE_PULL := 0.025
const FULL_PULL := 0.16
## Sweeps that push connectors apart; the steps of the grid a connector still too near one looks over.
const SWEEPS := 60
const GRID := 16
## No wanted place: the connector has no wire.
const FREE := Vector2.INF
const _EPSILON := 1e-6
## The free places in the order they are taken, in steps of the spacing: corners, edges, the middle.
const _SLOTS: Array[Vector2] = [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(0, 1), Vector2(0, -1),
		Vector2(-1, 0), Vector2(1, 0), Vector2(0, 0)]

## Buffers of [method lay_into], grown to the most connectors an end has had: which stay, which have a place.
static var _stays := PackedByteArray()
static var _placed := PackedByteArray()


## How far from the middle, along x and along z, a connector may stand on the end of a prism [param width] wide.
static func limit(width: float) -> float:
	return maxf(0.0, width * 0.5 - INSET)


## [method limit] along x and along z of an end [param size] across each.
static func limits(size: Vector2) -> Vector2:
	return Vector2(limit(size.x), limit(size.y))


## How many connectors the end of a prism [param width] wide holds: a grid at [constant MIN_APART], and
## the middle of a 2 × 2 where it fits.
static func capacity(width: float) -> int:
	var lim := limit(width)
	var per := floori(2.0 * lim / MIN_APART + _EPSILON) + 1
	return per * per + (1 if per == 2 and lim * sqrt(2.0) >= MIN_APART else 0)


## The place of each connector of an end whose places reach [param lim] from its middle. [param wanted][i] is
## the middle of the far ends of connector i's wires in the node's axes (x, z), [constant FREE] for none;
## [param exec][i] marks an execution port; [param pinned][i] one that stands at [param spots][i].
## With [param fixed] (Belt ports Fixed) nothing pulls and nothing is pinned. [param lim] is how far the
## places reach along x and along z.
static func lay(wanted: PackedVector2Array, exec: PackedByteArray, pinned: PackedByteArray, spots: PackedVector2Array, lim: Vector2, fixed: bool = false) -> PackedVector2Array:
	var places := PackedVector2Array()
	places.resize(wanted.size())
	lay_into(places, wanted, exec, pinned, spots, wanted.size(), lim, fixed)
	return places


## As [method lay], for the first [param count] connectors of the arrays, into the first [param count] of
## [param places], which holds that many: packed arrays are shared, so a caller's own buffers serve a layout of
## every frame without allocating.
static func lay_into(places: PackedVector2Array, wanted: PackedVector2Array, exec: PackedByteArray, pinned: PackedByteArray, spots: PackedVector2Array,
		count: int, lim: Vector2, fixed: bool = false) -> void:
	if _stays.size() < count:
		_stays.resize(count)
		_placed.resize(count)
	for index: int in count:
		places[index] = Vector2.ZERO
		_placed[index] = 0
		_stays[index] = 1 if not fixed and index < pinned.size() and pinned[index] != 0 else 0
		if _stays[index] != 0:
			places[index] = spots[index].clamp(-lim, lim)
			_placed[index] = 1
			continue
		if fixed or wanted[index] == FREE: continue
		var toward := wanted[index]
		var is_exec := index < exec.size() and exec[index] != 0
		if toward.length() < MIDDLE_PULL:
			if is_exec:
				places[index] = Vector2.ZERO
				_placed[index] = 1
			continue
		# Out along its direction to the rim of the end, as far as the wire's end is aside.
		var rim := minf(lim.x / maxf(absf(toward.x), _EPSILON), lim.y / maxf(absf(toward.y), _EPSILON))
		places[index] = toward * (rim * minf(1.0, toward.length() / FULL_PULL))
		_placed[index] = 1
	var spacing := lim.min(Vector2(SPREAD, SPREAD))
	for index: int in count:
		if _placed[index] != 0: continue
		# One alone, and the execution, take the middle.
		var middle_first := count == 1 or index < exec.size() and exec[index] != 0
		var best := Vector2.ZERO
		var best_room := -1.0
		for step: int in range(-1 if middle_first else 0, _SLOTS.size()):
			var slot := Vector2.ZERO if step < 0 else _SLOTS[step] * spacing
			var room := 9.0
			for other: int in count:
				if _placed[other] != 0: room = minf(room, places[other].distance_to(slot))
			if room >= MIN_APART - _EPSILON:
				best = slot
				break
			if room > best_room:
				best = slot
				best_room = room
		places[index] = best
		_placed[index] = 1
	for _sweep: int in SWEEPS:
		var moved := false
		for first: int in count:
			for second: int in range(first + 1, count):
				var apart := places[second] - places[first]
				var gap := apart.length()
				if gap >= MIN_APART - _EPSILON or _stays[first] != 0 and _stays[second] != 0: continue
				var along := apart / gap if gap >= 1e-5 else Vector2.RIGHT
				var need := MIN_APART - gap
				_part(places, first, second, along * need, lim)
				# One of two free ones held by the rim of the end still leaves half the way to the other, which goes
				# inward sweep by sweep, as in the mockup. Where the rim takes it all (the one to move is the one it
				# holds: wires to one neighbour pull two to one place by a pinned one, or a crowd) they would stay on
				# top of each other: along the rim then, to the middle.
				if places[first].distance_to(places[second]) < gap + need * 0.25:
					var side := along.orthogonal()
					if side.dot(places[first] + places[second]) > 0.0: side = -side
					_part(places, first, second, side * need, lim)
				moved = true
		if not moved: break
	# Whatever the sweeps could not part goes to the nearest place with room.
	for index: int in count:
		if _stays[index] == 0 and _room(places, count, index, places[index]) < MIN_APART - 0.001: places[index] = _nearest_room(places, count, index, lim)


## Moves connectors [param first] and [param second] apart by [param by], from the first to the second; one
## that stays leaves it all to the other.
static func _part(places: PackedVector2Array, first: int, second: int, by: Vector2, lim: Vector2) -> void:
	var first_stays := _stays[first] != 0
	var second_stays := _stays[second] != 0
	var share := 0.0 if first_stays else 1.0 if second_stays else 0.5
	if not first_stays: places[first] = (places[first] - by * share).clamp(-lim, lim)
	if not second_stays: places[second] = (places[second] + by * (1.0 - share)).clamp(-lim, lim)


## How near the nearest other of the [param count] connectors is to [param at]: of those before [param index]
## and those that stay.
static func _room(places: PackedVector2Array, count: int, index: int, at: Vector2) -> float:
	var room := 9.0
	for other: int in count:
		if other != index and (other < index or _stays[other] != 0): room = minf(room, places[other].distance_to(at))
	return room


## The place of a grid over the end nearest to where connector [param index] is that has room, else the
## roomiest one.
static func _nearest_room(places: PackedVector2Array, count: int, index: int, lim: Vector2) -> Vector2:
	var best := places[index]
	var near := INF
	var roomiest := places[index]
	var most := -1.0
	for row: int in GRID + 1:
		for column: int in GRID + 1:
			var at := Vector2(column, row) / float(GRID) * 2.0 * lim - lim
			var room := _room(places, count, index, at)
			if room > most:
				most = room
				roomiest = at
			if room >= MIN_APART - _EPSILON and at.distance_squared_to(places[index]) < near:
				near = at.distance_squared_to(places[index])
				best = at
	return best if near < INF else roomiest
