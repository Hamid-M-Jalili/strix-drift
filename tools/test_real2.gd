extends SceneTree
func _init() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main = main_scene.instantiate()
	root.add_child(main)
	for i in range(120):
		await physics_frame
	var cam = main.get("camera")
	print("cam script: ", cam.get_script())
	print("cam is_processing: ", cam.is_processing())
	print("cam process_mode: ", cam.process_mode)
	print("cam pos: ", cam.global_position)
	print("cam current: ", cam.current)
	quit(0)
