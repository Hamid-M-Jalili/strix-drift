extends SceneTree
func _init() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main = main_scene.instantiate()
	root.add_child(main)
	for i in range(120):
		await physics_frame
	var cam = main.get("camera")
	var car = main.get("car")
	print("cam node: ", cam)
	print("cam script: ", cam.get_script() if cam else "NO CAM")
	print("cam pos: ", cam.global_position if cam else "?")
	print("car pos: ", car.global_position if car else "?")
	print("main script process_mode: ", main.process_mode)
	quit(0)
