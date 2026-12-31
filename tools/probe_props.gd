extends SceneTree

func _initialize() -> void:
	var w := VehicleWheel3D.new()
	for p in w.get_property_list():
		if "contact" in p.name or "suspension" in p.name or "length" in p.name or "spin" in p.name or "force" in p.name:
			print("WHEEL ", p.name, " = ", w.get(p.name))
	quit()
