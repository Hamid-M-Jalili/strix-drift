extends SceneTree

var _frames := 0
var _car: Node = null

func _initialize() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	get_root().add_child(packed.instantiate())

func _process(_delta: float) -> bool:
	_frames += 1
	if _car == null:
		_car = get_first_node_in_group("car")
	if _car != null and _frames > 200 and _frames % 20 == 0:
		for w in _car.get_children():
			if w is VehicleWheel3D:
				for child in w.get_children():
					if child is MeshInstance3D:
						print("f=%d wheel %s child_global_y=%.4f child_local_y=%.4f" % [_frames, w.position, child.global_position.y, child.position.y])
	if _frames > 300:
		return true
	return false
