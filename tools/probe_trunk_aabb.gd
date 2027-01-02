extends SceneTree
## Measure per-surface AABBs of each Kenney tree GLB (unscaled units).

func _initialize() -> void:
	for name in ["tree_pineTallA", "tree_pineTallB", "tree_pineRoundA", "tree_default",
			"tree_oak", "tree_cone", "tree_blocks", "tree_palmTall"]:
		var inst: Node3D = (load("res://models/kenney/%s.glb" % name) as PackedScene).instantiate()
		root.add_child(inst)
		print("== ", name)
		var stack: Array[Node] = [inst]
		while stack.size() > 0:
			var n: Node = stack.pop_back()
			if n is MeshInstance3D:
				var mi: MeshInstance3D = n as MeshInstance3D
				for s in range(mi.mesh.get_surface_count()):
					var mat := mi.mesh.surface_get_material(s)
					var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
					var t := mi.global_transform
					var mn := t * verts[0]
					var mx := t * verts[0]
					for v in verts:
						var c := t * v
						mn = mn.min(c)
						mx = mx.max(c)
					print("  surf ", s, " mat=", mat.resource_name if mat else "?", " aabb_min=", mn, " aabb_max=", mx)
			for c in n.get_children():
				stack.push_back(c)
	quit()
