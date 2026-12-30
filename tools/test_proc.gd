extends SceneTree
func _init() -> void:
	var main := Node3D.new()
	root.add_child(main)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.set_script(load("res://scripts/chase_camera.gd"))

	print("before: cam.is_processing=", cam.is_processing(), " main.is_processing=", main.is_processing(), " root.is_processing=", root.is_processing())
	main.set_process(true)
	cam.set_process(true)
	print("after set_process: cam.is_processing=", cam.is_processing())
	for i in range(30):
		await physics_frame
	print("cam pos: ", cam.global_position)
	quit(0)
