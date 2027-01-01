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
	for i in range(tree_names.size()):
		library.create_item(i)
		library.set_item_mesh(i, _kenney_tree_mesh(tree_names[i]))
		library.set_item_name(i, tree_names[i])

	var collection := ScatterShotMeshes.new()
	collection.mesh_library = library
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


## Add a StaticBody3D + trunk CylinderShape3D for every generated tree
## instance. ScatterShot generates chunks lazily (camera-driven), so call
## this a couple of seconds after build(); safe to call more than once.
static func add_colliders(world: Node3D, zone: ScatterShotZone) -> void:
	if zone.has_meta("colliders_added"):
		return
	var cfg := GameConfig.load_config()
	var stack: Array[Node] = [zone]
	var found := 0
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
			var mm := (n as MultiMeshInstance3D).multimesh
			var base: Transform3D = (n as Node3D).global_transform
			for i in range(mm.instance_count):
				var t := mm.get_instance_transform(i)
				var body := StaticBody3D.new()
				body.name = "TreeTrunk"
				var col := CollisionShape3D.new()
				var cyl := CylinderShape3D.new()
				cyl.radius = cfg.tree_trunk_radius
				cyl.height = cfg.tree_trunk_height
				col.shape = cyl
				col.position = Vector3(0, cfg.tree_trunk_height * 0.5, 0)
				body.add_child(col)
				world.add_child(body)
				body.global_transform = base * t
				found += 1
		for c in n.get_children():
			stack.push_back(c)
	if found > 0:
		zone.set_meta("colliders_added", true)
		print("TreeForest: added ", found, " trunk colliders")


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
