class_name TreeForest
extends RefCounted
## ScatterShot forest: Kenney trees scattered over a 600x600 zone,
## with density modulators keeping the road ring clear.
## Static-only builder (like a Java factory).


static func build(world: Node3D) -> void:
	# ScatterShot: blue-noise distribution (no clusters, no grid gaps).
	# Tuning lives in GameConfig; road exclusion is -1-density modulators.
	var cfg := GameConfig.load_config()
	var tree_names := [
		"tree_pineTallA", "tree_pineTallB", "tree_pineRoundA", "tree_default",
		"tree_oak", "tree_cone", "tree_blocks", "tree_palmTall",
	]
	var library := MeshLibrary.new()
	# ScatterShot builds one StaticBody3D per instance from the MeshLibrary
	# item shapes (chunk.gd _add_mesh); without shapes there is no collision.
	# Shapes are in unscaled GLB units: ScatterShot scales mesh and body by
	# the same factor, so measure each trunk's AABB from its GLB.
	for i in range(tree_names.size()):
		library.create_item(i)
		library.set_item_mesh(i, _kenney_tree_mesh(tree_names[i]))
		library.set_item_name(i, tree_names[i])
		var ta := _trunk_aabb(tree_names[i])
		var trunk := CylinderShape3D.new()
		trunk.radius = maxf(maxf(absf(ta.position.x), absf(ta.position.x + ta.size.x)),
				maxf(absf(ta.position.z), absf(ta.position.z + ta.size.z)))
		trunk.height = ta.size.y
		library.set_item_shapes(i, [trunk, Transform3D(Basis(), Vector3(0, ta.position.y + ta.size.y * 0.5, 0))])

	var collection := ScatterShotMeshes.new()
	collection.mesh_library = library
	collection.collision_layer = 1 # car mask is 1; default collection layer is 2
	collection.mesh_proportions = [10, 10, 10, 10, 10, 10, 10, 10]
	collection.min_scale = cfg.forest_min_scale # Kenney trees are ~1.5 m
	collection.max_scale = cfg.forest_max_scale
	collection.min_yaw = 0.0
	collection.max_yaw = TAU
	collection.random_offset_x = 0.5
	collection.random_offset_z = 0.5
	collection.align = ScatterShotCollection.Align.WORLD
	collection.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED

	var layer := ScatterShotLayer.new()
	layer.collections = [collection]
	layer.density = cfg.forest_density
	layer.grid_scale = cfg.forest_grid_scale
	layer.view_distance = 420.0
	layer.fade_distance = 400.0
	layer.chunk_size = 32
	layer.raycast_mask = 1

	var pattern := ScatterShotPattern.new()
	pattern.layers = [layer]

	var zone := ScatterShotZone.new()
	zone.name = "TreeZone"
	zone.shape = ScatterShotShape.Shape.RECT
	zone.rect_size = Vector2(cfg.forest_zone_size, cfg.forest_zone_size)
	zone.density = 1.0
	zone.hardness = 1.0
	zone.depth = 50.0
	zone.pattern = pattern
	zone.position = Vector3(0, 20, 0) # raycasts down 50 m onto the ground
	world.add_child(zone)

	# Spawn clearing: keep the car spawn point (0,0,0) tree-free.
	var spawn := ScatterShotModulator.new()
	spawn.shape = ScatterShotShape.Shape.CIRCLE
	spawn.circle_radius = 12.0
	spawn.density = -1.0
	spawn.hardness = 1.0
	spawn.position = Vector3.ZERO
	world.add_child(spawn)

	# Road modulators: density -1 cancels the zone's +1 inside the band.
	var band := cfg.road_clearance * 2.0
	for pos in [Vector3(0, 0, -cfg.ring_half_depth), Vector3(0, 0, cfg.ring_half_depth)]:
		var m := ScatterShotModulator.new()
		m.shape = ScatterShotShape.Shape.RECT
		m.rect_size = Vector2(cfg.ring_half_width * 2.0 + band + 44.0, band)
		m.density = -1.0
		m.hardness = 1.0
		m.position = pos
		world.add_child(m)
	for pos in [Vector3(-cfg.ring_half_width, 0, 0), Vector3(cfg.ring_half_width, 0, 0)]:
		var m := ScatterShotModulator.new()
		m.shape = ScatterShotShape.Shape.RECT
		m.rect_size = Vector2(band, cfg.ring_half_depth * 2.0 + band + 44.0)
		m.density = -1.0
		m.hardness = 1.0
		m.position = pos
		world.add_child(m)
	for pos in [Vector3(-cfg.corner_center_offset_x, 0, -cfg.corner_center_offset_z), Vector3(-cfg.corner_center_offset_x, 0, cfg.corner_center_offset_z), Vector3(cfg.corner_center_offset_x, 0, -cfg.corner_center_offset_z), Vector3(cfg.corner_center_offset_x, 0, cfg.corner_center_offset_z)]:
		var m := ScatterShotModulator.new()
		m.shape = ScatterShotShape.Shape.CIRCLE
		m.circle_radius = cfg.corner_radius + cfg.road_clearance
		m.density = -1.0
		m.hardness = 1.0
		m.position = pos
		world.add_child(m)


## AABB of the trunk (woodBark material) surface of a Kenney tree GLB,
## in unscaled GLB units, for the collision cylinder.
static func _trunk_aabb(tree_name: String) -> AABB:
	var inst: Node3D = (load("res://models/kenney/%s.glb" % tree_name) as PackedScene).instantiate()
	var stack: Array[Node] = [inst]
	var result := AABB()
	var first := true
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi: MeshInstance3D = n as MeshInstance3D
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.mesh.surface_get_material(s)
				if mat == null or not mat.resource_name.begins_with("woodBark"):
					continue
				var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				var t := Transform3D.IDENTITY
				var p: Node3D = mi
				while p != null:
					t = t * p.transform
					p = p.get_parent() as Node3D
				for v in verts:
					var c := t * v
					if first:
						result = AABB(c, Vector3.ZERO)
						first = false
					else:
						result = result.expand(c)
		for c in n.get_children():
			stack.push_back(c)
	return result


## Combine every MeshInstance3D in a Kenney .glb into one ArrayMesh
## (one surface per source surface, materials preserved).
static func _kenney_tree_mesh(tree_name: String) -> ArrayMesh:
	var ps: PackedScene = load("res://models/kenney/%s.glb" % tree_name)
	var inst: Node3D = ps.instantiate()
	var st := SurfaceTool.new()
	var stack: Array[Node] = [inst]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi: MeshInstance3D = n as MeshInstance3D
			for s in range(mi.mesh.get_surface_count()):
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				st.generate_normals()
				st.append_from(mi.mesh, s, mi.transform)
				st.commit()
		for c in n.get_children():
			stack.push_back(c)
	return st.commit() as ArrayMesh
