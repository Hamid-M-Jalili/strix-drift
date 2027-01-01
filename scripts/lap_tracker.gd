class_name LapTracker
extends RefCounted
## Tracks checkpoints around the ring road and emits lap_completed.
## Pure logic (like a Java class) — Car owns one instance and calls
## update() every physics frame with the car's position.

signal lap_completed(lap_time_ms: int)

var _lap_start_ms: int = 0
var _lap_count: int = 0
var _last_checkpoint: int = -1
var _checkpoints_passed: int = 0


func _init() -> void:
	_lap_start_ms = Time.get_ticks_msec()


func get_lap_count() -> int:
	return _lap_count


func update(pos: Vector3) -> void:
	var total := GameConfig.load_config().checkpoint_count
	var cp := _checkpoint_for(pos)
	if cp == _last_checkpoint:
		return
	if _last_checkpoint == -1:
		_last_checkpoint = cp
		_checkpoints_passed = 1
	elif cp == (_last_checkpoint + 1) % total:
		_last_checkpoint = cp
		_checkpoints_passed += 1
		if _checkpoints_passed >= total:
			_checkpoints_passed = 0
			_last_checkpoint = 0
			var now := Time.get_ticks_msec()
			var lap_ms := now - _lap_start_ms
			_lap_start_ms = now
			_lap_count += 1
			lap_completed.emit(lap_ms)


func _checkpoint_for(pos: Vector3) -> int:
	# Ring road from GameConfig. Checkpoints go counter-clockwise.
	var cfg := GameConfig.load_config()
	var band := cfg.checkpoint_band
	var w := cfg.ring_half_width
	var d := cfg.ring_half_depth
	var cx := pos.x
	var cz := pos.z
	if abs(cz + d) < band and abs(cx) < w:
		return 0 # south straight (start/finish)
	if cx > w - cfg.corner_radius and cz > -(d + band) and cz < 0.0:
		return 1 # south-east corner
	if abs(cx - w) < band and abs(cz) < d + band:
		return 2 # east straight
	if cz > d - cfg.corner_radius and cx > 0.0:
		return 3 # north-east corner
	if abs(cz - d) < band and abs(cx) < w:
		return 4 # north straight
	if cx < -(w - cfg.corner_radius) and cz > 0.0:
		return 5 # north-west corner
	if abs(cx + w) < band and abs(cz) < d + band:
		return 6 # west straight
	return 7 # south-west corner
