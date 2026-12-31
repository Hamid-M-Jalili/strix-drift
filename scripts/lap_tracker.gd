class_name LapTracker
extends RefCounted
## Tracks checkpoints around the ring road and emits lap_completed.
## Pure logic (like a Java class) — Car owns one instance and calls
## update() every physics frame with the car's position.

signal lap_completed(lap_time_ms: int)

const TOTAL_CHECKPOINTS := 8

var _lap_start_ms: int = 0
var _lap_count: int = 0
var _last_checkpoint: int = -1
var _checkpoints_passed: int = 0


func _init() -> void:
	_lap_start_ms = Time.get_ticks_msec()


func get_lap_count() -> int:
	return _lap_count


func update(pos: Vector3) -> void:
	var cp := _checkpoint_for(pos)
	if cp == _last_checkpoint:
		return
	if _last_checkpoint == -1:
		_last_checkpoint = cp
		_checkpoints_passed = 1
	elif cp == (_last_checkpoint + 1) % TOTAL_CHECKPOINTS:
		_last_checkpoint = cp
		_checkpoints_passed += 1
		if _checkpoints_passed >= TOTAL_CHECKPOINTS:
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
		return 0 # south straight (start/finish)
	if cx > 260.0 and cz > -240.0 and cz < 0.0:
		return 1 # south-east corner
	if abs(cx - 300.0) < 40.0 and abs(cz) < 240.0:
		return 2 # east straight
	if cz > 160.0 and cx > 0.0:
		return 3 # north-east corner
	if abs(cz - 200.0) < 40.0 and abs(cx) < 300.0:
		return 4 # north straight
	if cx < -260.0 and cz > 0.0:
		return 5 # north-west corner
	if abs(cx + 300.0) < 40.0 and abs(cz) < 240.0:
		return 6 # west straight
	return 7 # south-west corner
