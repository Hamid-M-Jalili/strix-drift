extends SceneTree
func _init() -> void:
	var target := Node3D.new()
	root.add_child(target)
	var main := Node3D.new()
	root.add_child(main)
	var cam2 := Camera3D.new()
	cam2.set_script(load("res://scripts/chase_camera.gd"))
	cam2.target = target
	main.add_child(cam2)
	print("is_processing after add: ", cam2.is_processing())
	for i in range(30):
		await physics_frame
	print("cam2 pos: ", cam2.global_position)
	quit(0)
