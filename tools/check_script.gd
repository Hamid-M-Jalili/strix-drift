extends SceneTree
func _init() -> void:
	var s = load("res://scripts/chase_camera.gd")
	print("chase_camera.gd loaded: ", s != null)
	if s:
		print("script class: ", s.get_instance_base_type() if s.has_method("get_instance_base_type") else "?")
	var m = load("res://scripts/main.gd")
	print("main.gd loaded: ", m != null)
	quit(0)
