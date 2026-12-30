extends SceneTree
## Probe Godot 4.8 vehicle physics API surface.

func _init() -> void:
	var vb := VehicleBody3D.new()
	print("=== VehicleBody3D properties ===")
	for p in vb.get_property_list():
		var nm := str(p["name"])
		if not nm.contains("/") and p["type"] in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 13, 14, 16, 17, 24]:
			print("  %s : %s" % [nm, type_string(p["type"])])
	print("=== VehicleBody3D methods (vehicle-related) ===")
	for m in vb.get_method_list():
		var nm := str(m["name"])
		if "steer" in nm or "engine" in nm or "brake" in nm or "force" in nm or "torque" in nm:
			print("  ", nm)

	var vw := VehicleWheel3D.new()
	print("=== VehicleWheel3D properties ===")
	for p in vw.get_property_list():
		var nm := str(p["name"])
		if not nm.contains("/"):
			print("  %s : %s" % [nm, type_string(p["type"])])
	print("=== VehicleWheel3D methods ===")
	for m in vw.get_method_list():
		var nm := str(m["name"])
		if not nm.begins_with("_"):
			print("  ", nm)
	quit(0)
