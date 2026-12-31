extends SceneTree
## Holds throttle for 12 s, reports top speed (drag cap ~59 m/s).

var _frame := 0
var _car: Node3D

func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/main.tscn")
	var main: Node = ps.instantiate()
	root.add_child(main)

func _process(_delta: float) -> bool:
	_frame += 1
	if _car == null or not is_instance_valid(_car):
		_car = root.get_node_or_null("Main/Car")
		if _car == null:
			for n in root.get_children():
				if n.has_node("Car"):
					_car = n.get_node("Car")
					break
		if _car == null:
			return false
	if _frame < 720:
		# Full throttle: set engine_force directly (input actions need a window).
		_car.engine_force = -3500.0
		if _frame % 60 == 0:
			print("TOPSPEED f=%d speed=%.1f km/h (%.1f m/s) pos_y=%.2f" % [_frame, _car.linear_velocity.length() * 3.6, _car.linear_velocity.length(), _car.global_position.y])
	else:
		print("FINAL top speed: %.1f km/h (%.1f m/s)" % [_car.linear_velocity.length() * 3.6, _car.linear_velocity.length()])
		quit()
		return true
	return false
