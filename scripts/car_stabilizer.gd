class_name CarStabilizer
extends RefCounted
## Keeps the car planted: anti-roll / anti-pitch torque, downforce and
## quadratic aero drag. Pure logic — Car owns one instance and calls
## apply() every physics frame. (Like a Java helper class: no scene node.)


## Spring torque fighting roll (local X axis) and pitch (local Z axis).
@export var roll_damp: float = 30.0
@export var roll_stiffness: float = 60.0
@export var pitch_damp: float = 30.0
@export var pitch_stiffness: float = 60.0
## Downforce above this speed (m/s), force = speed * factor downward.
@export var downforce_speed: float = 30.0
@export var downforce_factor: float = 2.0
## Quadratic drag coefficient: force = -v * |v|^2 * coefficient.
## With 3500 N engine force, 1.0 caps top speed at ~59 m/s (212 km/h).
@export var drag_coefficient: float = 1.0


func apply(body: VehicleBody3D) -> void:
	# Anti-roll / anti-pitch: damp angular velocity + spring back to upright.
	# apply_torque takes global-space torque, so use the body's global axes.
	var basis := body.global_transform.basis
	body.apply_torque(basis.x * (-body.angular_velocity.x * roll_damp - sin(body.rotation.x) * roll_stiffness))
	body.apply_torque(basis.z * (-body.angular_velocity.z * pitch_damp - sin(body.rotation.z) * pitch_stiffness))

	var speed := body.linear_velocity.length()
	if speed > downforce_speed:
		body.apply_central_force(Vector3.DOWN * speed * downforce_factor)
	if speed > 0.01:
		body.apply_central_force(-body.linear_velocity.normalized() * speed * speed * drag_coefficient)
