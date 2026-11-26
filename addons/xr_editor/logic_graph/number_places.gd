@tool
class_name XREBlueprintNumberPlaces
extends RefCounted
## The places of a number on the drums or the clock face (D-176), as the
## concept's script keeps them: a sign, then the integer places, then the
## fraction ones, each a wheel at a real position that settles on a digit. A
## place rolls on when flung, eases to its digit when let go; with Carry it
## carries into the place above as an odometer does. Kept apart from the
## drawing so that the checks run it as the concept does.

## What a place is: the sign (+ or −), an integer digit or a fraction digit.
const SIGN := 0
const INTEGER := 1
const FRACTION := 2
## How many places a side may have: 1 to 7 integer places, 0 to 6 fraction
## ones, a millionth the finest ([constant XREBlueprintTokenEditor.SMALLEST]).
const MOST_INTEGER := 7
const MOST_FRACTION := 6
## The places a number opens with at least: three integer ones, two fraction ones but for an integer.
const FIRST_INTEGER := 3
const FIRST_FRACTION := 2
## A flung place rolls on while faster than this many digits a second, slowing by this rate.
const ROLL_LEAST := 0.8
const ROLL_DRAG := 3.2
## How fast a place eases to its digit, a share a second, and how near it snaps.
const EASE := 15.0
const SNAP := 0.002

var kinds := PackedInt32Array()
## Each place's wheel position: its digit is the nearest whole one, round 10 (the sign round 2).
var positions := PackedFloat64Array()
## The whole position each place was last counted at, for carrying.
var lasts := PackedInt32Array()
## Digits a second a flung place rolls at.
var speeds := PackedFloat64Array()
## The digit a place eases to, NAN for its nearest.
var targets := PackedFloat64Array()
## Whether the number is an integer: no fraction places.
var integer := false
## Carry On: a place through 9 → 0 adds one to the place above, through 0 → 9 takes one.
var carry := false
## The integer places a number may have: [constant MOST_INTEGER], 3 for a color's channel.
var most_integer := MOST_INTEGER


## Sets the places for [param value]: a sign place when [param signed], at
## least [constant FIRST_INTEGER] integer places and, but for an integer,
## [constant FIRST_FRACTION] fraction ones, as many as its digits need.
func setup(value: Variant, signed: bool) -> void:
	integer = value is int
	kinds.clear()
	positions.clear()
	lasts.clear()
	speeds.clear()
	targets.clear()
	var negative := float(value) < 0.0
	var size := absf(float(value))
	var whole := str(roundi(size)) if integer else ""
	var part := ""
	if not integer:
		var written := "%.6f" % size
		whole = written.get_slice(".", 0)
		part = written.get_slice(".", 1).rstrip("0")
		part += "0".repeat(maxi(FIRST_FRACTION - part.length(), 0))
	whole = "0".repeat(maxi(FIRST_INTEGER - whole.length(), 0)) + whole
	if signed: _append(SIGN, 1 if negative else 0)
	for index: int in whole.length(): _append(INTEGER, whole.unicode_at(index) - 48)
	for index: int in part.length(): _append(FRACTION, part.unicode_at(index) - 48)


func _append(kind: int, digit: int) -> void:
	_insert(kinds.size(), kind, digit)


func _insert(at: int, kind: int, digit: int) -> void:
	kinds.insert(at, kind)
	positions.insert(at, float(digit))
	lasts.resize(kinds.size())
	speeds.resize(kinds.size())
	targets.resize(kinds.size())
	# The arrays after [param at] move up one: their counts and motion go with them.
	for index: int in range(kinds.size() - 1, at, -1):
		lasts[index] = lasts[index - 1]
		speeds[index] = speeds[index - 1]
		targets[index] = targets[index - 1]
	lasts[at] = digit
	speeds[at] = 0.0
	targets[at] = NAN


func _remove(at: int) -> void:
	kinds.remove_at(at)
	positions.remove_at(at)
	lasts.remove_at(at)
	speeds.remove_at(at)
	targets.remove_at(at)


func size() -> int:
	return kinds.size()


## The digit place [param index] stands on: 0 to 9, the sign 1 for −.
func digit(index: int) -> int:
	return posmod(roundi(positions[index]), 2 if kinds[index] == SIGN else 10)


## How many places of [param kind] there are.
func count(kind: int) -> int:
	var result := 0
	for each: int in kinds:
		if each == kind: result += 1
	return result


## The index of the first place after the sign.
func first_digit() -> int:
	return 1 if not kinds.is_empty() and kinds[0] == SIGN else 0


## The number the places stand on: an int for an integer, else a float made
## from the digits as one whole number over a power of ten, no rounding.
func value() -> Variant:
	var negative := false
	var whole := 0
	var part := 0
	var scale := 1
	for index: int in kinds.size():
		match kinds[index]:
			SIGN: negative = digit(index) == 1
			INTEGER: whole = whole * 10 + digit(index)
			FRACTION:
				part = part * 10 + digit(index)
				scale *= 10
	if integer: return -whole if negative else whole
	var result := float(whole * scale + part) / float(scale)
	return -result if negative and result != 0.0 else result


## Whether place [param index] is a leading zero, drawn dim: an integer place
## before the first non-zero integer digit, never the units.
func leading_zero(index: int) -> bool:
	if kinds[index] != INTEGER: return false
	var last := -1
	for each: int in kinds.size():
		if kinds[each] == INTEGER: last = each
	if index == last: return false
	for each: int in range(first_digit(), index + 1):
		if kinds[each] == INTEGER and digit(each) != 0: return false
	return true


## Whether a + or − can act: on the [param left] side the integer places, 1
## to [member most_integer]; on the right the fraction ones, 0 to [constant MOST_FRACTION].
func can_change(left: bool, add: bool) -> bool:
	if left: return count(INTEGER) < most_integer if add else count(INTEGER) > 1
	if integer: return false
	return count(FRACTION) < MOST_FRACTION if add else count(FRACTION) > 0


## Adds a 0 place at the end of [param left] side, or takes the end place off
## with its digit; the index changed, or -1 when it can't.
func change(left: bool, add: bool) -> int:
	if not can_change(left, add): return -1
	if left:
		var at := first_digit()
		if add: _insert(at, INTEGER, 0)
		else: _remove(at)
		return at
	if add:
		_append(FRACTION, 0)
		return kinds.size() - 1
	_remove(kinds.size() - 1)
	return kinds.size()


## One digit step of place [param index] by [param steps], up a larger digit: the stick or the wheel.
func step(index: int, steps: int) -> void:
	if index < 0 or index >= kinds.size(): return
	speeds[index] = 0.0
	targets[index] = (roundf(positions[index]) if is_nan(targets[index]) else targets[index]) + steps


## Counts the digits each place passed since the last call; with [member carry]
## a place through 9 → 0 gives the place above one more, through 0 → 9 one
## less, as an odometer, and the top one through 9 → 0 a new place above
## (to [member most_integer]). Returns how many places it put on top: the
## indices after the sign moved up by that.
func carries() -> int:
	var insert := 0
	for index: int in kinds.size():
		var reached := roundi(positions[index])
		while lasts[index] != reached:
			var sign_of := signi(reached - lasts[index])
			var before := lasts[index]
			lasts[index] += sign_of
			if not carry or kinds[index] == SIGN: continue
			if (sign_of > 0 and posmod(lasts[index], 10) == 0) or (sign_of < 0 and posmod(before, 10) == 0):
				var above := index - 1
				if above >= 0 and kinds[above] != SIGN:
					targets[above] = (roundf(positions[above]) if is_nan(targets[above]) else targets[above]) + sign_of
					speeds[above] = 0.0
				elif sign_of > 0: insert += 1
	var added := 0
	for each: int in insert:
		if count(INTEGER) >= most_integer: break
		var at := first_digit()
		_insert(at, INTEGER, 0)
		targets[at] = 1.0
		added += 1
	return added


## Eases every place but [param held] toward its digit over [param delta]
## seconds, a flung one rolling on first; whether any still moves.
func settle(delta: float, held: int) -> bool:
	var moving := false
	for index: int in kinds.size():
		if index == held: continue
		if absf(speeds[index]) > ROLL_LEAST:
			positions[index] += speeds[index] * delta
			speeds[index] *= exp(-ROLL_DRAG * delta)
			moving = true
			continue
		speeds[index] = 0.0
		if is_nan(targets[index]): targets[index] = roundf(positions[index])
		var left := targets[index] - positions[index]
		if absf(left) < SNAP:
			positions[index] = targets[index]
			targets[index] = NAN
		else:
			positions[index] += left * minf(1.0, delta * EASE)
			moving = true
	return moving
