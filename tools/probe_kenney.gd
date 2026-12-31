extends SceneTree

func _init() -> void:
	print("MeshLibrary methods: ", MeshLibrary.new().get_method_list().filter(func(m): return m.name.begins_with("set_item") or m.name.begins_with("get_item")))
	for name in ["tree_pineTallA", "tree_default", "tree_oak", "raceCarRed"]:
		var ps: PackedScene = load("res://models/kenney/%s.glb" % name)
		var inst: Node3D = ps.instantiate()
		var mi: MeshInstance3D = null
		var stack: Array[Node] = [inst]
		while stack.size() > 0 and mi == null:
			var n: Node = stack.pop_back()
			if n is MeshInstance3D:
				mi = n as MeshInstance3D
			for c in n.get_children():
				stack.push_back(c)
		var aabb: AABB = mi.mesh.get_aabb()
		print(name, " mesh=", mi.mesh.get_class(), " surfaces=", mi.mesh.get_surface_count(),
			" aabb=", aabb, " mat=", mi.mesh.surface_get_material(0))
		# global aabb after transform
		var ga: AABB = mi.transform * aabb
		print("  transformed aabb=", ga, " node_pos=", mi.position, " node_scale=", mi.scale)
		# union of all mesh instances (car is a hierarchy)
		var union: AABB = AABB()
		var first := true
		var stack2: Array[Node] = [inst]
		while stack2.size() > 0:
			var n: Node = stack2.pop_back()
			if n is MeshInstance3D:
				var m: MeshInstance3D = n as MeshInstance3D
				var t: AABB = m.transform * m.mesh.get_aabb()
				if first:
					union = t
					first = false
				else:
					union = union.merge(t)
			for c in n.get_children():
				stack2.push_back(c)
		print("  UNION aabb=", union)
		if name == "raceCarRed":
			var stack3: Array[Node] = [inst]
			while stack3.size() > 0:
				var n: Node = stack3.pop_back()
				if n is MeshInstance3D:
					var m: MeshInstance3D = n as MeshInstance3D
					print("   node=", m.name, " aabb=", m.transform * m.mesh.get_aabb())
				for c in n.get_children():
					stack3.push_back(c)
	quit()
