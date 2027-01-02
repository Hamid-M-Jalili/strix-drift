extends SceneTree
## Spin test: accelerate 6 s, hold steer_right 3 s at speed, release, and
## assert the car does not spin: peak yaw rate < 0.9 rad/s while steering,
## yaw < 75 deg while steering (34 deg max steer), and yaw drift < 20 deg
## within 1 s of release.

var _frames := 0
var _car: VehicleBody3D
var _inst: Node
var _peak_yaw_rate := 0.0
var _max_yaw_deg := 0.0
var _yaw_at_release := 0.0

func _initialize() -> void:
	_inst = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_inst)

func _process(_delta: float) -> bool:
	_frames += 1
	if _car == null and _inst.has_node("Car"):
		_car = _inst.get_node("Car")
	if _car != null and _frames == 2:
		Input.action_press("accelerate")
	if _car != null and _frames == 360:
		Input.action_press("steer_right")
	if _car != null and _frames > 360 and _frames <= 540:
		_peak_yaw_rate = maxf(_peak_yaw_rate, absf(_car.angular_velocity.y))
		_max_yaw_deg = maxf(_max_yaw_deg, absf(rad_to_deg(_car.rotation.y)))

	if _car != null and _frames == 541:
		_yaw_at_release = rad_to_deg(_car.rotation.y)
		Input.action_release("steer_right")
	if _car != null and _frames == 600:
		var yaw_drift := absf(rad_to_deg(_car.rotation.y) - _yaw_at_release)
		print("SPIN peak_yaw_rate=%.3f max_yaw=%.1f deg yaw_drift_after_release=%.1f deg speed=%.1f km/h" % [_peak_yaw_rate, _max_yaw_deg, yaw_drift, _car.linear_velocity.length() * 3.6])
		if _peak_yaw_rate < 0.9 and _max_yaw_deg < 75.0 and yaw_drift < 20.0:
			print("SPIN PASS")
		else:
			print("SPIN FAIL")
		quit()
	return false
