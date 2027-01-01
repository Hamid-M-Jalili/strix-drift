extends SceneTree
## probe_collide: (1) a 4 m box stops the car before its face;
## (2) the car climbs a 15 deg ramp (y rises above 1.0 m).
## Run: --headless --path . -s res://tools/probe_collide.gd

var _frames := 0
var _car: VehicleBody3D
var _phase := 1
var _max_y := 0.0

func _initialize() -> void:
	InputSetup.setup()
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(600, 1, 600)
	cs.shape = bs
	cs.position = Vector3(0, -0.5, 0)
	ground.add_child(cs)
	root.add_child(ground)

	# Obstacle box: 4 m cube centred at z=-20, face at z=-18.
	var box := StaticBody3D.new()
	box.name = "ObstacleBox"
	var bcol := CollisionShape3D.new()
	var bshape := BoxShape3D.new()
	bshape.size = Vector3(4, 4, 4)
	bcol.shape = bshape
	box.add_child(bcol)
	box.position = Vector3(0, 2, -20)
	root.add_child(box)

	_car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	_car.position = Vector3(0, 0.6, 0)
	root.add_child(_car)

func _process(_delta: float) -> bool:
	_frames += 1
	if _phase == 1:
		if _frames == 2:
			Input.action_press("accelerate")
		if _frames == 240:
			Input.action_release("accelerate")
			print("BOX car_z=", _car.global_position.z, " speed=", _car.get_speed_kmh())
			if _car.global_position.z > -16.5:
				print("BOX PASS")
			else:
				print("BOX FAIL")
			# Phase 2: remove the box, add a ramp, reset the car.
			var ob := root.get_node_or_null("ObstacleBox")
			if ob:
				ob.queue_free()
			var ramp := StaticBody3D.new()
			ramp.name = "Ramp"
			var rcol := CollisionShape3D.new()
			var rshape := BoxShape3D.new()
			rshape.size = Vector3(10, 0.1, 10)
			rcol.shape = rshape
			ramp.add_child(rcol)
			ramp.position = Vector3(0, 1.05, -10)
			ramp.rotation_degrees = Vector3(15, 0, 0)
			root.add_child(ramp)
			_car.global_position = Vector3(0, 0.6, 8)
			_car.linear_velocity = Vector3.ZERO
			_car.angular_velocity = Vector3.ZERO
			_frames = 0
			_phase = 2
	elif _phase == 2:
		if _frames == 2:
			Input.action_press("accelerate")
		_max_y = maxf(_max_y, _car.global_position.y)
		if _frames == 240:
			Input.action_release("accelerate")
			print("RAMP max_y=", _max_y)
			if _max_y > 1.0:
				print("RAMP PASS")
			else:
				print("RAMP FAIL")
			quit()
	return false
