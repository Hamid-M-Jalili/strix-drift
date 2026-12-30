extends SceneTree
func _init() -> void:
	var target := Node3D.new()
	target.position = Vector3(0, 1, 0)
	root.add_child(target)

	# Exactly mirror main.gd's wiring
	var cam := Camera3D.new()
	cam.name = "ChaseCamera"
	cam.current = true
	root.add_child(cam)
	var s = load("res://scripts/chase_camera.gd")
	cam.set_script(s)
	cam.target = target

	for i in range(60):
		await physics_frame
	print("A) direct-child cam pos: ", cam.global_position)

	# Now mirror the real hierarchy: Main(Node3D) -> cam
	var main := Node3D.new()
	root.add_child(main)
	var cam2 := Camera3D.new()
	main.add_child(cam2)
	cam2.set_script(s)
	cam2.target = target
	for i in range(60):
		await physics_frame
	print("B) nested cam pos: ", cam2.global_position)
	quit(0)
