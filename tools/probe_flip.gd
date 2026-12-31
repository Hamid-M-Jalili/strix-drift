extends SceneTree

var _frames := 0
var _car: Node3D = null

func _initialize() -> void:
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())

func _process(_delta: float) -> bool:
	_frames += 1
	if _car == null and _frames >= 5:
		_car = get_first_node_in_group("car") as Node3D
		if _car != null:
			_car.rotation.x = PI  # upside down
			print("SET upside-down rot=", _car.rotation)
	if _car != null and _frames == 10:
		Input.action_press("flip_car")
	if _car != null and _frames == 11:
		print("AFTER FLIP rot=", _car.rotation, " pos=", _car.global_position, " vel=", _car.linear_velocity, " ang=", _car.angular_velocity)
	if _frames == 60:
		print("FINAL rot=", _car.rotation, " pos=", _car.global_position, " vel=", _car.linear_velocity)
		quit()
	return false
