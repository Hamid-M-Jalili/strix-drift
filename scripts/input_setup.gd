class_name InputSetup
extends RefCounted
## Registers every InputMap action (keyboard + gamepad) once, at startup.
## Static-only helper, like a Java utility class.


static func setup() -> void:
	_add_action("accelerate", [KEY_W, KEY_UP])
	_add_action("brake_reverse", [KEY_S, KEY_DOWN])
	_add_action("steer_left", [KEY_A, KEY_LEFT])
	_add_action("steer_right", [KEY_D, KEY_RIGHT])
	_add_action("handbrake", [KEY_SHIFT])
	_add_action("jump", [KEY_SPACE])
	_add_action("flip_car", [KEY_F])
	_add_action("restart", [KEY_R])
	_add_gamepad()


static func _add_action(action_name: String, keys: Array) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	for k in keys:
		var ev := InputEventKey.new()
		ev.keycode = k
		InputMap.action_add_event(action_name, ev)


static func _add_gamepad() -> void:
	# Xbox controller: left stick steer, RT gas, LT brake/reverse,
	# A = handbrake/drift, Start = restart. D-pad also steers.
	# Triggers are axes (not buttons) in Godot 4 — mapped in car.gd raw.
	_add_joy_button("steer_left", JOY_BUTTON_DPAD_LEFT, 0)
	_add_joy_button("steer_right", JOY_BUTTON_DPAD_RIGHT, 0)
	_add_joy_button("handbrake", JOY_BUTTON_A, 0)
	_add_joy_button("flip_car", JOY_BUTTON_B, 0)
	_add_joy_button("restart", JOY_BUTTON_START, 0)
	# Left stick X as analog steer axis
	_add_joy_motion("steer_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_motion("steer_right", JOY_AXIS_LEFT_X, 1.0)


static func _add_joy_button(action_name: String, button: int, device: int) -> void:
	if not InputMap.has_action(action_name):
		return
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.device = device
	InputMap.action_add_event(action_name, ev)


static func _add_joy_motion(action_name: String, axis: int, factor: float) -> void:
	if not InputMap.has_action(action_name):
		return
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = factor
	InputMap.action_add_event(action_name, ev)
