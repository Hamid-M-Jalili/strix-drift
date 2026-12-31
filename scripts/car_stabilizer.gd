class_name CarStabilizer
extends RefCounted
## Keeps the car planted: anti-roll / anti-pitch torque, downforce and
## quadratic aero drag. Pure logic — Car owns one instance and calls
## apply() every physics frame. (Like a Java helper class: no scene node.)


## Spring torque fighting pitch (local X axis, nose up/down) and roll
## (local Z axis = forward axis, side-to-side tipping). Roll gets the
## stronger pair: the car flips side to side, not nose over tail.
@export var roll_damp: float = 30.0
@export var roll_stiffness: float = 60.0
@export var pitch_damp: float = 60.0
@export var pitch_stiffness: float = 120.0
## Yaw damping: torque fighting angular velocity about the local Y axis.
## Nothing else fights yaw, so without this the car spins freely.
@export var yaw_damp: float = 80.0
## Downforce above this speed (m/s), force = speed * factor downward.
@export var downforce_speed: float = 30.0
@export var downforce_factor: float = 3.5
## Quadratic drag coefficient: force = -v * |v|^2 * coefficient.
## With 3500 N engine force, 1.0 caps top speed at ~59 m/s (212 km/h).
@export var drag_coefficient: float = 1.0
## Sway bar: transfers load between left/right wheels on each axle.
## Godot 4.8 exposes no per-wheel compression, so the bar reads the roll
## angle (sin of the forward-axis rotation) and pushes the loaded side
## down / lifts the other. Load transfer grows with speed, hence the
## speed factor.
@export var sway_bar_stiffness: float = 5000.0
@export var sway_bar_max_force: float = 2000.0


func apply(body: VehicleBody3D, wheels: Array[VehicleWheel3D] = []) -> void:
	# Anti-roll / anti-pitch: damp angular velocity + spring back to upright.
	# apply_torque takes global-space torque, so use the body's global axes.
	var basis := body.global_transform.basis
	body.apply_torque(basis.x * (-body.angular_velocity.x * roll_damp - sin(body.rotation.x) * roll_stiffness))
	body.apply_torque(basis.z * (-body.angular_velocity.z * pitch_damp - sin(body.rotation.z) * pitch_stiffness))
	# Yaw damping: fight spin about the local Y axis.
	body.apply_torque(basis.y * (-body.angular_velocity.y * yaw_damp))

	var speed := body.linear_velocity.length()
	if speed > downforce_speed:
		body.apply_central_force(Vector3.DOWN * speed * downforce_factor)
	if speed > 0.01:
		body.apply_central_force(-body.linear_velocity.normalized() * speed * speed * drag_coefficient)

	# Sway bars: front axle (wheels 0,1) and rear axle (wheels 2,3).
	# Roll angle about the forward (local Z) axis: body rolled → outside
	# wheels compress. Push the loaded side down, lift the other.
	var speed_factor: float = 1.0 + speed * 0.05
	var force: float = sin(body.rotation.z) * sway_bar_stiffness * speed_factor
	for pair in [[0, 1], [2, 3]]:
		if wheels.size() >= 4:
			_sway_bar(body, wheels[pair[0]], wheels[pair[1]], force)


func _sway_bar(body: VehicleBody3D, left: VehicleWheel3D, right: VehicleWheel3D, force: float) -> void:
	# Positive rotation.z drops the left (-X) side. Push left up, right
	# down to level the body. Clamp: a big roll would fling the body.
	force = clampf(force, -sway_bar_max_force, sway_bar_max_force)
	if absf(force) < 1.0:
		return
	body.apply_force(Vector3.UP * force, left.global_position)
	body.apply_force(Vector3.DOWN * force, right.global_position)
