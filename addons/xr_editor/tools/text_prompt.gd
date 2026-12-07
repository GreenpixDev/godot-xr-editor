@tool
class_name XRETextPrompt
extends Node3D
## Asks for a short text in the headset (D-193): a preset's name, from the Settings window. Opens the
## keyboard of Rename ([XREVirtualKeyboard], [XREObjectShortcut]) before the head and below the eyes, both
## hands typing on it; Done gives the text to [method ask]'s callback, a trigger off the keyboard or its ×
## leaves it, the callback not called. Set as [member XREDocument.ask_text] by the plugin.
## [br][br]
## Lives under the [XRERig] after the panels, the manipulator and the shortcut: it takes the hands the
## panel's click left in the frame, which the panels see claimed from the next one.

## The keyboard: this far before the head and below the eyes, as the graph's opens (D-057).
const KEYBOARD_AHEAD := 0.65
const KEYBOARD_DROP := 0.38

var _rig: XRERig
var _keyboard: XREVirtualKeyboard
var _done: Callable
## The frame the keyboard opened in: the trigger that pressed the button asking is still pressed in it.
var _opened_frame := -1
var _hands: Array[XREHand] = []
var _claimed: Array[XREHand] = []


func _init(rig: XRERig, theme: Theme = null) -> void:
	_rig = rig
	_hands = [rig.left_hand, rig.right_hand]
	_keyboard = XREVirtualKeyboard.new(theme)
	_keyboard.name = "PromptKeyboard"
	_keyboard.set_on_top(true)
	_keyboard.set_top_sorting(XREPanelSurface.OVER_FOCUS_SORTING + 1.0)
	_keyboard.applied.connect(_on_applied)
	add_child(_keyboard)


func _exit_tree() -> void:
	_keyboard.close()
	_finish()


## Shows the keyboard with [param text] to edit; [param done] is called with the text it is given. False,
## and nothing shown, if the keyboard is shown already. [param title] is the asker's, for the log.
func ask(title: String, text: String, done: Callable) -> bool:
	if _keyboard.is_shown() or not is_inside_tree():
		return false
	_done = done
	_opened_frame = Engine.get_process_frames()
	_keyboard.open_text(text)
	var head := _rig.camera.global_position
	var up := _rig.global_basis.y.normalized()
	var upright := XREPanels.facing(head - _rig.camera.global_basis.z, head, up)
	var point := head - upright.z * KEYBOARD_AHEAD - up * KEYBOARD_DROP
	_keyboard.global_transform = Transform3D(upright * Basis(Vector3.RIGHT, -XREVirtualKeyboard.TILT), point)
	print("XR Editor: asks for %s" % title)
	_claim_hands()
	_focus(true)
	return true


## Whether the keyboard is shown.
func is_asking() -> bool:
	return _keyboard.is_shown()


func get_keyboard() -> XREVirtualKeyboard:
	return _keyboard


func _process(_delta: float) -> void:
	if not _keyboard.is_shown():
		if not _claimed.is_empty():
			_finish()
		return
	_claim_hands()
	var frame := Engine.get_process_frames()
	for hand: XREHand in _claimed:
		if not hand.get_has_tracking_data():
			_keyboard.leave_pointer(hand)
			continue
		var direction := -hand.global_basis.z.normalized()
		var distance := _keyboard.intersect_ray(hand.global_position, direction, XREPanels.POINT_DISTANCE)
		if distance >= 0.0:
			_keyboard.hover_pointer(hand, _keyboard.get_hit_pixel())
			hand.show_ray(distance, true)
		else:
			_keyboard.leave_pointer(hand)
			hand.show_ray(XREHand.RAY_LENGTH, false)
		_keyboard.poll_trigger(hand, distance >= 0.0)
		# A trigger off the keyboard leaves the text as it was; not the one that pressed the button asking.
		if hand.trigger_pressed and distance < 0.0 and frame > _opened_frame:
			_keyboard.close()
		if not _keyboard.is_shown():
			_done = Callable()
			return


func _on_applied(text: String) -> void:
	var done := _done
	_done = Callable()
	if done.is_valid():
		done.call(text)


func _claim_hands() -> void:
	for hand: XREHand in _hands:
		if not hand in _claimed and hand.is_free_for(self):
			hand.claim(self)
			_claimed.append(hand)


## Gives the hands back.
func _finish() -> void:
	for hand: XREHand in _claimed:
		hand.unclaim(self)
	_claimed.clear()
	_focus(false)


## Draws the rays over the keyboard, or takes that back.
func _focus(enabled: bool) -> void:
	for hand: XREHand in _hands:
		hand.set_overlay(enabled)
		hand.set_on_top(enabled)
