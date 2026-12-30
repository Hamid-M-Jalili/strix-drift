extends SceneTree
func _init() -> void:
	var target := Node3D.new()
	target.position = Vector3(0, 1, 0)
	root.add_child(target)

	var cam := Camera3D.new()
	root.add_child(cam)
	var s = load("res://scripts/chase_camera.gd")
	cam.set_script(s)
	cam.target = target
	cam.current = true

	for i in range(60):
		await physics_frame
	print("cam pos after 60 frames: ", cam.global_position)
	print("cam has script: ", cam.get_script() != null)
	print("cam process_mode: ", cam.process_mode)
	quit(0)
