extends SceneTree
## Print the per-item trunk collision shape radii/heights from TreeForest.

func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	TreeForest.build(world)
	var zone := world.get_node("TreeZone") as ScatterShotZone
	var lib: MeshLibrary = zone.pattern.layers[0].collections[0].mesh_library
	for i in range(lib.get_item_count()):
		var shapes: Array = lib.get_item_shapes(i)
		var cyl := shapes[0] as CylinderShape3D
		var off := shapes[1] as Transform3D
		print("SHAPE ", lib.get_item_name(i), " radius=", cyl.radius, " height=", cyl.height, " offset_y=", off.origin.y)
	quit()
