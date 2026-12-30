extends SceneTree
func _init() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main = main_scene.instantiate()
	root.add_child(main)
	for i in range(30):
		await physics_frame
	var cam = main.get("camera")
	var car = main.get("car")
	print("start car=", car.global_position, " cam=", cam.global_position)
	Input.action_press("accelerate")
	for i in range(180):
		await physics_frame
	print("after accel: car=", car.global_position, " vel=", car.linear_velocity, " cam=", cam.global_position)
	quit(0)
