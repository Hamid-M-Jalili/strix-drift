class_name ChaseCamera
extends Camera3D
## Smooth third-person chase camera. Follows behind the car with exponential smoothing.
## NOTE: scripts attached at runtime (set_script after add_child) never get _ready(),
## so everything initializes lazily in _physics_process.

@export var target: Node3D

var _current_pos := Vector3.ZERO
var _current_look := Vector3.ZERO
var _initialized := false
var _debug_printed := false


func _physics_process(delta: float) -> void:
	if not _debug_printed:
		_debug_printed = true
		print("CHASE PHYSICS: node=", name, " target=", target)
	if target == null or not is_instance_valid(target):
		return

	var cfg := GameConfig.load_config()
	var tpos: Vector3 = target.global_position
	# The car's front is modeled at local -Z (see car.gd wheel positions), so the
	# camera must sit behind the car at +Z and look toward -Z.
	var forward := -target.global_basis.z
	if forward.length_squared() < 0.001:
		forward = Vector3(0, 0, 1)
	forward = forward.normalized()

	var desired_pos := tpos - forward * cfg.camera_distance + Vector3(0, cfg.camera_height, 0)
	var desired_look := tpos + forward * cfg.camera_look_ahead + Vector3(0, 1.5, 0)

	if not _initialized:
		_current_pos = desired_pos
		_current_look = desired_look
		_initialized = true
	else:
		var k_pos := 1.0 - exp(-cfg.camera_pos_smooth * delta)
		var k_rot := 1.0 - exp(-cfg.camera_rot_smooth * delta)
		_current_pos = _current_pos.lerp(desired_pos, k_pos)
		_current_look = _current_look.lerp(desired_look, k_rot)

	global_position = _current_pos
	look_at(_current_look, Vector3.UP)
