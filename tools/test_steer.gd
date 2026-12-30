extends SceneTree
func _init() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main = main_scene.instantiate()
	root.add_child(main)
	for i in range(30):
		await physics_frame
	var car = main.get("car")
	Input.action_press("accelerate")
	for i in range(60):
		await physics_frame
	var start_rot = car.rotation.y
	print("before steer: rot_y=", start_rot)
	Input.action_press("steer_right")
	for i in range(60):
		await physics_frame
	print("after steer_right: rot_y=", car.rotation.y, " delta=", car.rotation.y - start_rot, " pos=", car.global_position)
	quit(0)
