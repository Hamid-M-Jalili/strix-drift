extends SceneTree

func _init() -> void:
	var visual: Node3D = (load("res://models/kenney/raceCarRed.glb") as PackedScene).instantiate()
	visual.scale = Vector3.ONE * 3.0
	visual.position = Vector3(-1.05, 0.10, -1.99)
	visual.rotation_degrees.y = 180.0
	root.add_child(visual)
	await process_frame
	var stack: Array[Node] = [visual]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi:
			print(mi.name, " world_aabb=", mi.global_transform * mi.mesh.get_aabb())
		for c in n.get_children():
			stack.push_front(c)
	print("visual rotation=", visual.rotation_degrees, " scale=", visual.scale)
	quit()
