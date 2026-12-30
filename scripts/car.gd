extends VehicleBody3D
## Arcade chase car. Tuned for fun, not simulation.
## RWD layout: rear wheels drive, front wheels steer.

signal lap_completed(lap_time_ms: int)

@export var max_speed_kmh := 140.0
@export var engine_force_power := 55.0
@export var brake_power := 45.0
@export var max_steer_deg := 32.0
@export var steer_speed := 5.0
@export var steer_return := 8.0

var _current_steer := 0.0
var _handbrake := false

# Lap timing
var _lap_start_ms := 0
var _lap_count := 0
var _last_checkpoint := -1
var _checkpoints_passed := 0
var _total_checkpoints := 8

# Wheel refs
var _front_left: VehicleWheel3D
var _front_right: VehicleWheel3D
var _rear_left: VehicleWheel3D
var _rear_right: VehicleWheel3D


func _ready() -> void:
	add_to_group("car")
	_build_car()
	_lap_start_ms = Time.get_ticks_msec()


func _build_car() -> void:
	# Chassis collision
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 0.6, 4.0)
	col.shape = box
	col.position = Vector3(0, 0.5, 0)
	add_child(col)

	# Body visual — low-poly boxes
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.9, 0.2, 0.2)
	body_mat.metallic = 0.3
	body_mat.roughness = 0.4

	var chassis := MeshInstance3D.new()
	var chassis_mesh := BoxMesh.new()
	chassis_mesh.size = Vector3(1.8, 0.5, 4.0)
	chassis.mesh = chassis_mesh
	chassis.material_override = body_mat
	chassis.position = Vector3(0, 0.55, 0)
	add_child(chassis)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.4, 0.45, 1.8)
	cabin.mesh = cabin_mesh
	var cabin_mat := StandardMaterial3D.new()
	cabin_mat.albedo_color = Color(0.15, 0.15, 0.2)
	cabin.material_override = cabin_mat
	cabin.position = Vector3(0, 1.0, -0.2)
	add_child(cabin)

	# Wheels
	var wheel_mesh := CylinderMesh.new()
	wheel_mesh.top_radius = 0.4
	wheel_mesh.bottom_radius = 0.4
	wheel_mesh.height = 0.3
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.1, 0.1, 0.1)

	var wheel_positions := [
		Vector3(-0.95, 0.4, -1.3),  # front left
		Vector3(0.95, 0.4, -1.3),   # front right
		Vector3(-0.95, 0.4, 1.4),   # rear left
		Vector3(0.95, 0.4, 1.4),    # rear right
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

	# Wheel tuning — grippy arcade
	wheel.wheel_radius = 0.4
	wheel.wheel_rest_length = 0.1
	wheel.suspension_stiffness = 30.0
	wheel.suspension_max_force = 800.0
	wheel.wheel_friction_slip = 1.2 if front else 1.0
	wheel.use_as_steering = front
	wheel.use_as_traction = not front

	add_child(wheel)
	return wheel


func _physics_process(delta: float) -> void:
	# --- Input ---
	var steer_input := Input.get_axis("steer_left", "steer_right")
	var throttle_input := Input.get_axis("brake_reverse", "accelerate")
	var joy_throttle := _gamepad_throttle()
	if absf(joy_throttle) > absf(throttle_input):
		throttle_input = joy_throttle
	_handbrake = Input.is_key_pressed(KEY_SPACE) or _gamepad_handbrake()

	# Speed-sensitive steering: less angle at speed
	var speed_kmh := linear_velocity.length() * 3.6
	var speed_factor := clampf(1.0 - speed_kmh / (max_speed_kmh * 1.5), 0.3, 1.0)

	# VehicleBody3D with forward = -Z needs the opposite steering sign from +Z.
	# steer_input is +1 for steer_right, but +steering turns the car toward -X
	# when facing -Z, so negate it.
	var target_steer := deg_to_rad(max_steer_deg) * steer_input * speed_factor
	# Smooth toward target: quicker when turning in, gentler return to center
	var rate := steer_speed if abs(target_steer) > abs(_current_steer) else steer_return
	_current_steer = move_toward(_current_steer, target_steer, rate * delta)
	steering = _current_steer

	# Engine / brakes (body-level; wheels inherit via traction flags)
	var max_force := engine_force_power * 100.0
	if _handbrake:
		engine_force = 0.0
		brake = brake_power * 100.0
	else:
		engine_force = throttle_input * max_force
		# Reverse uses brake channel when throttle is negative and car is stopped
		if throttle_input < 0.0 and speed_kmh < 2.0:
			engine_force = 0.0
			brake = abs(throttle_input) * brake_power * 100.0
		else:
			brake = 0.0

	# Handbrake locks rear wheels only (drift)
	if _handbrake:
		if _rear_left:
			_rear_left.brake = brake_power * 100.0
		if _rear_right:
			_rear_right.brake = brake_power * 100.0
		if _front_left:
			_front_left.brake = 0.0
		if _front_right:
			_front_right.brake = 0.0

	# Light downforce for high-speed stability
	var speed := linear_velocity.length()
	if speed > 5.0:
		apply_central_force(-global_basis.z * linear_velocity * 0.5)


func _check_lap_progress() -> void:
	# 8 checkpoints around the ring road; passing all in order = lap.
	var pos := global_position
	var cp := _checkpoint_for(pos)
	if cp != _last_checkpoint:
		if _last_checkpoint == -1:
			_last_checkpoint = cp
			_checkpoints_passed = 1
		elif cp == (_last_checkpoint + 1) % _total_checkpoints:
			_last_checkpoint = cp
			_checkpoints_passed += 1
			if _checkpoints_passed >= _total_checkpoints:
				_checkpoints_passed = 0
				_last_checkpoint = 0
				var now := Time.get_ticks_msec()
				var lap_ms := now - _lap_start_ms
				_lap_start_ms = now
				_lap_count += 1
				lap_completed.emit(lap_ms)


func _checkpoint_for(pos: Vector3) -> int:
	# Ring road: half_w=300, half_h=200. Checkpoints go counter-clockwise.
	var cx := pos.x
	var cz := pos.z
	if abs(cz + 200.0) < 40.0 and abs(cx) < 300.0:
		return 0  # south straight (start/finish)
	if cx > 260.0 and cz > -240.0 and cz < 0.0:
		return 1  # south-east corner
	if abs(cx - 300.0) < 40.0 and abs(cz) < 240.0:
		return 2  # east straight
	if cz > 160.0 and cx > 0.0:
		return 3  # north-east corner
	if abs(cz - 200.0) < 40.0 and abs(cx) < 300.0:
		return 4  # north straight
	if cx < -260.0 and cz > 0.0:
		return 5  # north-west corner
	if abs(cx + 300.0) < 40.0 and abs(cz) < 240.0:
		return 6  # west straight
	return 7  # south-west corner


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
	return _lap_count
