class_name RoadBuilder
extends RefCounted
## Builds the ring road (visual only) and answers "is this point on the
## road?" for tree placement. Static-only builder, like a Java factory.


static func build(world: Node3D) -> void:
	# Road ring: straights at |x|=300 / |z|=200 (width 14), corner arcs
	# radius 40 centred at (+/-260, +/-160).
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.18, 0.18, 0.2)
	road_mat.roughness = 0.9

	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.9, 0.9, 0.9)
	line_mat.emission_enabled = true
	line_mat.emission = Color(0.9, 0.9, 0.9)
	line_mat.emission_energy_multiplier = 0.3

	# Straights
	_build_road_segment(world, Vector3(0, 0.01, -200), Vector3(600, 0.02, 14), road_mat)
	_build_road_segment(world, Vector3(0, 0.01, 200), Vector3(600, 0.02, 14), road_mat)
	_build_road_segment(world, Vector3(-300, 0.01, 0), Vector3(14, 0.02, 400), road_mat)
	_build_road_segment(world, Vector3(300, 0.01, 0), Vector3(14, 0.02, 400), road_mat)

	# Corner arcs
	for cx in [-260.0, 260.0]:
		for cz in [-160.0, 160.0]:
			var arc := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 33.0
			torus.outer_radius = 47.0
			torus.rings = 24
			torus.ring_segments = 8
			arc.mesh = torus
			arc.material_override = road_mat
			arc.position = Vector3(cx, 0.01, cz)
			world.add_child(arc)

	# Center lines (dashed effect via segments)
	for z in [-200.0, 200.0]:
		for x in range(-280, 281, 20):
			_build_road_segment(world, Vector3(x, 0.03, z), Vector3(10, 0.01, 0.4), line_mat)
	for x in [-300.0, 300.0]:
		for z in range(-180, 181, 20):
			_build_road_segment(world, Vector3(x, 0.03, z), Vector3(0.4, 0.01, 10), line_mat)

static func is_on_road(pos: Vector3) -> bool:
	# Road ring: straights at |x|=300 / |z|=200 (width 14), corner arcs
	# radius 40 centred at (+/-260, +/-160). Keep 22 m from the centreline
	# (15 m clear of the road edge) so trees never sit on the tarmac.
	if abs(abs(pos.z) - 200.0) < 22.0 and abs(pos.x) <= 315.0:
		return true
	if abs(abs(pos.x) - 300.0) < 22.0 and abs(pos.z) <= 215.0:
		return true
	for cx in [-260.0, 260.0]:
		for cz in [-160.0, 160.0]:
			if abs(Vector2(pos.x, pos.z).distance_to(Vector2(cx, cz)) - 40.0) < 22.0:
				return true
	return false


static func _build_road_segment(world: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	world.add_child(mi)



