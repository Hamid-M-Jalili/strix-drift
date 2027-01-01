class_name CarStabilizer
extends RefCounted
## Keeps the car planted: anti-roll / anti-pitch torque, downforce and
## quadratic aero drag. Pure logic — Car owns one instance and calls
## apply() every physics frame. (Like a Java helper class: no scene node.)


## All tuning lives in GameConfig (resources/game_config.tres).
## Pitch = local X axis (nose up/down); roll = local Z axis = forward
## axis (side-to-side tipping). Roll gets the stronger pair: the car
## flips side to side, not nose over tail.


func apply(body: VehicleBody3D, wheels: Array[VehicleWheel3D] = []) -> void:
	var cfg := GameConfig.load_config()
	# Anti-roll / anti-pitch: damp angular velocity + spring back to upright.
	# apply_torque takes global-space torque, so use the body's global axes.
	var basis := body.global_transform.basis
	body.apply_torque(basis.x * (-body.angular_velocity.x * cfg.pitch_damp - sin(body.rotation.x) * cfg.pitch_stiffness))
	body.apply_torque(basis.z * (-body.angular_velocity.z * cfg.roll_damp - sin(body.rotation.z) * cfg.roll_stiffness))
	# Yaw damping: fight spin about the local Y axis.
	body.apply_torque(basis.y * (-body.angular_velocity.y * cfg.yaw_damp))

	var speed := body.linear_velocity.length()
	if speed > cfg.downforce_speed:
		body.apply_central_force(Vector3.DOWN * speed * cfg.downforce_factor)
	if speed > 0.01:
		body.apply_central_force(-body.linear_velocity.normalized() * speed * speed * cfg.drag_coefficient)

	# Sway bars: front axle (wheels 0,1) and rear axle (wheels 2,3).
	# Roll angle about the forward (local Z) axis: body rolled → outside
	# wheels compress. Push the loaded side down, lift the other.
	var speed_factor: float = 1.0 + speed * cfg.sway_bar_speed_growth
	var force: float = sin(body.rotation.z) * cfg.sway_bar_stiffness * speed_factor
	for pair in [[0, 1], [2, 3]]:
		if wheels.size() >= 4:
			_sway_bar(body, wheels[pair[0]], wheels[pair[1]], force, cfg.sway_bar_max_force)


func _sway_bar(body: VehicleBody3D, left: VehicleWheel3D, right: VehicleWheel3D, force: float, max_force: float) -> void:
	# Positive rotation.z drops the left (-X) side. Push left up, right
	# down to level the body. Clamp: a big roll would fling the body.
	force = clampf(force, -max_force, max_force)
	if absf(force) < 1.0:
		return
	body.apply_force(Vector3.UP * force, left.global_position)
	body.apply_force(Vector3.DOWN * force, right.global_position)
