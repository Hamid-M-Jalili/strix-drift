extends SceneTree
func _init() -> void:
	var target := Node3D.new()
	target.position = Vector3(0, 1, 0)
	root.add_child(target)

	var main := Node3D.new()
	root.add_child(main)
	var cam2 := Camera3D.new()
	main.add_child(cam2)
	var s = load("res://scripts/chase_camera.gd")
	cam2.set_script(s)
	cam2.target = target

	print("cam2 script: ", cam2.get_script() != null)
	print("cam2 process_mode: ", cam2.process_mode)
	print("cam2 is_processing: ", cam2.is_processing())
	print("main process_mode: ", main.process_mode)
	print("root process_mode: ", root.process_mode)
	print("root is_processing: ", root.is_processing())
	for i in range(60):
		await physics_frame
	print("cam2 pos: ", cam2.global_position)
	quit(0)
