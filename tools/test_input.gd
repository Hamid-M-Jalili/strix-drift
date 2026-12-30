extends SceneTree
## Verify the game defines all input actions the car script reads.

func _init() -> void:
	# Load the main scene's script setup by running main.gd's _setup_input via a bare Main node
	var main_script := load("res://scripts/main.gd")
	if main_script == null:
		print("FAIL: main.gd did not load")
		quit(1)
		return
	var node := Node3D.new()
	node.set_script(main_script)
	root.add_child(node)
	# Tree may not be active yet in a -s script; _ready fires once it starts running
	for i in range(3):
		await physics_frame
	var needed := ["accelerate", "brake_reverse", "steer_left", "steer_right", "handbrake", "restart"]
	var missing := []
	for a in needed:
		if not InputMap.has_action(a):
			missing.append(a)
	if missing.is_empty():
		print("PASS: all input actions defined: ", needed)
	else:
		print("FAIL: missing actions: ", missing)
		quit(1)
	quit(0)
