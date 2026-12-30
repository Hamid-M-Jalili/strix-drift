extends SceneTree
func _init() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main = main_scene.instantiate()
	root.add_child(main)
	await physics_frame
	var cam = main.get("camera")
	print("after 1 frame: is_processing=", cam.is_processing(), " pos=", cam.global_position)
	await physics_frame
	print("after 2 frames: is_processing=", cam.is_processing(), " pos=", cam.global_position)
	for i in range(60):
		await physics_frame
	print("after 62 frames: is_processing=", cam.is_processing(), " pos=", cam.global_position)
	quit(0)
