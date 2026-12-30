extends SceneTree
## Headless physics test: does the car accelerate under input?

func _init() -> void:
	# Define the input actions the car script expects
	_add_action("accelerate", [KEY_W])
	_add_action("brake_reverse", [KEY_S])
	_add_action("steer_left", [KEY_A])
	_add_action("steer_right", [KEY_D])

	# Ground
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(200, 1, 200)
	cs.shape = bs
	cs.position = Vector3(0, -0.5, 0)
	ground.add_child(cs)
	root.add_child(ground)

	# Car
	var car_scene: PackedScene = load("res://scenes/car.tscn")
	if car_scene == null:
		print("FAIL: could not load car.tscn")
		quit(1)
		return
	var car := car_scene.instantiate()
	car.position = Vector3(0, 1.5, 0)
	root.add_child(car)

	Input.action_press("accelerate")

	var start := Time.get_ticks_msec()
	for i in range(240):  # ~4 seconds at 60 Hz
		await physics_frame
		if i == 120:
			print("t=2s velocity: ", car.linear_velocity, " pos: ", car.global_position)

	var elapsed := Time.get_ticks_msec() - start
	var speed: float = car.linear_velocity.length()
	print("RESULT: speed=%.2f m/s (%.1f km/h) after %d ms, pos=%s" % [speed, speed * 3.6, elapsed, car.global_position])
	if speed > 3.0:
		print("PASS: car accelerates")
	else:
		print("FAIL: car did not move")
	quit(0 if speed > 3.0 else 1)


func _add_action(action_name: String, keys: Array) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	for k in keys:
		var ev := InputEventKey.new()
		ev.keycode = k
		InputMap.action_add_event(action_name, ev)
