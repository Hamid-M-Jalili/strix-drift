class_name Car
extends VehicleBody3D
## The player car. Arcade chase car, RWD layout: rear wheels drive,
## front wheels steer. Composes a CarStabilizer (anti-roll, downforce,
## drag) and a LapTracker (checkpoints). Like a Java class: fields,
## constructor-ish _ready(), and methods.

signal lap_completed(lap_time_ms: int)

var _cfg: GameConfig

var _current_steer := 0.0
var _handbrake := false

var _stabilizer: CarStabilizer
var _lap_tracker: LapTracker

# Wheel refs
var _front_left: VehicleWheel3D
var _front_right: VehicleWheel3D
var _rear_left: VehicleWheel3D
var _rear_right: VehicleWheel3D


func _ready() -> void:
	add_to_group("car")
	_cfg = GameConfig.load_config()
	_stabilizer = CarStabilizer.new()
	_lap_tracker = LapTracker.new()
	_lap_tracker.lap_completed.connect(func(ms: int) -> void: lap_completed.emit(ms))
	_build_car()


func _build_car() -> void:
	# Low centre of mass + angular damping: much less roll/pitch spin.
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = _cfg.center_of_mass
	angular_damp = _cfg.angular_damp

	# Chassis collision
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 0.6, 4.0)
	col.shape = box
	col.position = Vector3(0, 0.5, 0)
	add_child(col)

	# Body visual — Kenney Racing Kit race car (CC0). GLB is 0.73x1.35 m
	# with front toward +Z; scale 3x and rotate 180 deg so front = -Z.
	# The GLB scene has a child-node offset (+1.05, +2.0 in x/z at 3x scale)
	# and the body origin sits 0.25 above ground, hence the position below.
	var visual: Node3D = (load("res://models/kenney/raceCarRed.glb") as PackedScene).instantiate()
	visual.scale = Vector3.ONE * 3.0
	visual.position = Vector3(-1.05, 0.10, -1.99)
	visual.rotation_degrees.y = 180.0
	add_child(visual)

	# Wheels
	var wheel_mesh := CylinderMesh.new()
	wheel_mesh.top_radius = 0.4
	wheel_mesh.bottom_radius = 0.4
	wheel_mesh.height = 0.3
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.1, 0.1, 0.1)

	var wheel_positions := [
		Vector3(-0.95, 0.4, -1.0), # front left (matches GLB front axle at -1.0)
		Vector3(0.95, 0.4, -1.0),  # front right
		Vector3(-0.95, 0.4, 1.4),  # rear left
		Vector3(0.95, 0.4, 1.4),   # rear right
	]

	_front_left = _make_wheel(wheel_positions[0], wheel_mesh, wheel_mat, true)
	_front_right = _make_wheel(wheel_positions[1], wheel_mesh, wheel_mat, true)
	_rear_left = _make_wheel(wheel_positions[2], wheel_mesh, wheel_mat, false)
	_rear_right = _make_wheel(wheel_positions[3], wheel_mesh, wheel_mat, false)


func _make_wheel(pos: Vector3, mesh: CylinderMesh, mat: StandardMaterial3D, front: bool) -> VehicleWheel3D:
	var wheel := VehicleWheel3D.new()
	wheel.position = pos

	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.4
	col.shape = shape
	wheel.add_child(col)

	var vis := MeshInstance3D.new()
	vis.mesh = mesh
	vis.material_override = mat
	vis.rotation_degrees = Vector3(0, 0, 90)
	wheel.add_child(vis)

	# Wheel tuning — Godot defaults + rest_length 0.1
	wheel.wheel_radius = _cfg.wheel_radius
	wheel.wheel_friction_slip = _cfg.front_wheel_friction if front else _cfg.rear_wheel_friction
	wheel.use_as_steering = front
	wheel.use_as_traction = not front

	add_child(wheel)
	return wheel



func _physics_process(delta: float) -> void:
	# --- Input ---
	if Input.is_action_just_pressed("flip_car"):
		_flip_right()
	if Input.is_action_just_pressed("jump") and _on_ground():
		linear_velocity.y = _cfg.jump_velocity
	var steer_input := Input.get_axis("steer_left", "steer_right")
	var throttle_input := Input.get_axis("brake_reverse", "accelerate")
	var joy_throttle := _gamepad_throttle()
	if absf(joy_throttle) > absf(throttle_input):
		throttle_input = joy_throttle
	_handbrake = Input.is_action_pressed("handbrake") or _gamepad_handbrake()

	# --- Steering (speed-sensitive) ---
	var speed_kmh := linear_velocity.length() * 3.6
	var speed_factor := clampf(1.0 - speed_kmh / _cfg.steer_falloff_divisor_kmh, _cfg.steer_falloff_floor, 1.0)
	var target_steer := deg_to_rad(_cfg.max_steer_deg) * speed_factor * -steer_input
	# Quicker when turning in, gentler return to center
	var rate := _cfg.steer_in_rate if abs(target_steer) > abs(_current_steer) else _cfg.steer_out_rate
	_current_steer = move_toward(_current_steer, target_steer, rate * delta)
	steering = _current_steer
	if _front_left:
		_front_left.steering = _current_steer
	if _front_right:
		_front_right.steering = _current_steer

	# Engine / brakes (body-level; wheels inherit via traction flags)
	# VehicleBody3D drives +Z for positive engine_force, but the car's front
	# is -Z, so negate: Up (throttle +1) -> -Z forward, Down (-1) -> +Z reverse.
	var max_force := _cfg.engine_power * _cfg.force_multiplier
	if _handbrake:
		engine_force = 0.0
		brake = _cfg.brake_power * _cfg.force_multiplier
	else:
		engine_force = -throttle_input * max_force
		brake = 0.0

	# Handbrake locks rear wheels only (drift)
	if _handbrake:
		if _rear_left:
			_rear_left.brake = _cfg.brake_power * _cfg.force_multiplier
		if _rear_right:
			_rear_right.brake = _cfg.brake_power * _cfg.force_multiplier
		if _front_left:
			_front_left.brake = 0.0
		if _front_right:
			_front_right.brake = 0.0

	# Stability: anti-roll torque, downforce, aero drag, sway bars.
	_stabilizer.apply(self, [_front_left, _front_right, _rear_left, _rear_right])

	_lap_tracker.update(global_position)


## Flip the car back on its wheels: keep yaw, zero pitch/roll, kill spin,
## lift it clear of the ground and give it a small hop.
func _flip_right() -> void:
	rotation = Vector3(0.0, rotation.y, 0.0)
	angular_velocity = Vector3.ZERO
	global_position.y = maxf(global_position.y, _cfg.flip_lift_height)
	linear_velocity = Vector3(linear_velocity.x, _cfg.flip_hop_velocity, linear_velocity.z)
	_current_steer = 0.0


func _on_ground() -> bool:
	return (_front_left and _front_left.is_in_contact()) or \
		(_front_right and _front_right.is_in_contact()) or \
		(_rear_left and _rear_left.is_in_contact()) or \
		(_rear_right and _rear_right.is_in_contact())


func _gamepad_handbrake() -> bool:
	for dev in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(dev, JOY_BUTTON_A):
			return true
	return false


## Xbox triggers arrive as raw axes on Windows; read them defensively.
func _gamepad_throttle() -> float:
	var out := 0.0
	for dev in Input.get_connected_joypads():
		var lt := _axis_value(dev, 4)
		var rt := _axis_value(dev, 5)
		if rt > 0.05:
			out = maxf(out, rt)
		if lt > 0.05:
			out = minf(out, -lt)
	return out


func _axis_value(dev: int, axis: int) -> float:
	if axis < 0:
		return 0.0
	var v: float = Input.get_joy_axis(dev, axis)
	return v


func get_speed_kmh() -> float:
	return linear_velocity.length() * 3.6


func get_lap_count() -> int:
	return _lap_tracker.get_lap_count()

