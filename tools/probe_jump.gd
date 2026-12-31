extends SceneTree

var _frames := 0
var _car: Node3D = null
var _max_y := 0.0

func _initialize() -> void:
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())

func _process(_delta: float) -> bool:
	_frames += 1
	if _car == null and _frames >= 5:
		_car = get_first_node_in_group("car") as Node3D
	if _car != null:
		_max_y = maxf(_max_y, _car.global_position.y)
	if _car != null and _frames == 10:
		Input.action_press("jump")
	if _frames == 120:
		print("JUMP max_y=", _max_y, " final_y=", _car.global_position.y, " vel=", _car.linear_velocity)
		quit()
	return false
