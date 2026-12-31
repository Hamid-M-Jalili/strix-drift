class_name TreeForest
extends RefCounted
## ScatterShot forest: Kenney trees scattered over a 600x600 zone,
## with density modulators keeping the road ring clear.
## Static-only builder (like a Java factory).


static func build(world: Node3D) -> void:
	# ScatterShot: blue-noise distribution (no clusters, no grid gaps) over
	# the whole 600x600 ground. Grid 12 m x density 0.27 = ~500 trees.
	# Road exclusion is done with -1-density modulators (22 m from centreline).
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
	collection.min_scale = 5.0 # Kenney trees are ~1.5 m; 5-8x => 7.5-12 m tall
	collection.max_scale = 8.0
	collection.min_yaw = 0.0
	collection.max_yaw = TAU
	collection.random_offset_x = 0.5
	collection.random_offset_z = 0.5
	collection.align = ScatterShotCollection.Align.WORLD
	collection.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED

	var layer := ScatterShotLayer.new()
	layer.collections = [collection]
	layer.density = 0.27 # ~500 after road modulators remove ~26% of cells
	layer.grid_scale = 12.0
	layer.view_distance = 420.0
	layer.fade_distance = 400.0
	layer.chunk_size = 32
	layer.raycast_mask = 1

	var pattern := ScatterShotPattern.new()
	pattern.layers = [layer]

	var zone := ScatterShotZone.new()
	zone.name = "TreeZone"
	zone.shape = ScatterShotShape.Shape.RECT
	zone.rect_size = Vector2(600.0, 600.0)
	zone.density = 1.0
	zone.hardness = 1.0
	zone.depth = 50.0
	zone.pattern = pattern
	zone.position = Vector3(0, 20, 0) # raycasts down 50 m onto the ground
	world.add_child(zone)

	# Road modulators: density -1 cancels the zone's +1 inside the band.
	for pos in [Vector3(0, 0, -200), Vector3(0, 0, 200)]:
		var m := ScatterShotModulator.new()
		m.shape = ScatterShotShape.Shape.RECT
		m.rect_size = Vector2(644.0, 44.0)
		m.density = -1.0
		m.hardness = 1.0
		m.position = pos
		world.add_child(m)
	for pos in [Vector3(-300, 0, 0), Vector3(300, 0, 0)]:
		var m := ScatterShotModulator.new()
		m.shape = ScatterShotShape.Shape.RECT
		m.rect_size = Vector2(44.0, 444.0)
		m.density = -1.0
		m.hardness = 1.0
		m.position = pos
		world.add_child(m)
	for pos in [Vector3(-260, 0, -160), Vector3(-260, 0, 160), Vector3(260, 0, -160), Vector3(260, 0, 160)]:
		var m := ScatterShotModulator.new()
		m.shape = ScatterShotShape.Shape.CIRCLE
		m.circle_radius = 62.0
		m.density = -1.0
		m.hardness = 1.0
		m.position = pos
		world.add_child(m)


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
