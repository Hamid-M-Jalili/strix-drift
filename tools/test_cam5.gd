extends SceneTree
func _init() -> void:
	var main := Node3D.new()
	root.add_child(main)
	var target := Node3D.new()
	root.add_child(target)
	var cam := Camera3D.new()
	cam.set_script(load("res://scripts/chase_camera.gd"))
	cam.target = target
	cam.current = true
	main.add_child(cam)
	print("is_processing right after add: ", cam.is_processing())
	for i in range(30):
		await physics_frame
	print("cam pos: ", cam.global_position)
	quit(0)
