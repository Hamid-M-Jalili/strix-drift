extends SceneTree

var _frames := 0
var _car: VehicleBody3D
var _inst: Node

func _initialize() -> void:
	_inst = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_inst)

func _process(_delta: float) -> bool:
	_frames += 1
	if _car == null and _inst.has_node("Car"):
		_car = _inst.get_node("Car")
	if _car != null and _frames == 2:
		Input.action_press("accelerate")
	if _car != null and _frames == 120:
		Input.action_press("steer_right")
	if _car != null and _frames <= 300:
		if _frames % 30 == 0:
			print("f=", _frames, " rot_y=", rad_to_deg(_car.rotation.y), " ang=", _car.angular_velocity, " vel=", _car.linear_velocity, " pos=", _car.global_position, " steer=", _car.steering, " FL_steer=", _car._front_left.steering)
	elif _car != null and _frames == 301:
		print("FINAL rot_y=", rad_to_deg(_car.rotation.y), " vel=", _car.linear_velocity)
		quit()
	return false
