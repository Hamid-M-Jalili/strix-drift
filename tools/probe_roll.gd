extends SceneTree
## Roll probe: accelerate 1 s, then hold FULL steer right for 3 s at low
## speed (full 22 deg steer — where the car flips side to side). Pass:
## max roll (forward-axis angle) < 0.35 rad (~20 deg) and car upright
## at the end.

var _frames := 0
var _car: Node = null
var _max_roll := 0.0

func _initialize() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	get_root().add_child(packed.instantiate())

func _process(_delta: float) -> bool:
	_frames += 1
	if _car == null:
		_car = get_first_node_in_group("car")
	if _car != null and _frames >= 2 and _frames <= 210:
		Input.action_press("accelerate")
	if _car != null and _frames >= 31 and _frames <= 210:
		Input.action_press("steer_right")
	if _car != null and _frames >= 121 and _frames <= 210:
		Input.action_press("handbrake")
		_max_roll = maxf(_max_roll, absf(_car.rotation.z))

	if _car != null and _frames == 211:
		Input.action_release("steer_right")
		Input.action_release("accelerate")
		Input.action_release("handbrake")
	if _car != null and _frames == 300:
		print("ROLL max_roll=%.3f rad (%.1f deg) final_roll=%.3f rad speed=%.1f km/h" % [_max_roll, rad_to_deg(_max_roll), _car.rotation.z, _car.linear_velocity.length() * 3.6])
		if _max_roll < 0.35 and absf(_car.rotation.z) < 0.35:
			print("ROLL PASS")
		else:
			print("ROLL FAIL")
		quit()
	return false
