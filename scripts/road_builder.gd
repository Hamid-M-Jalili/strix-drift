class_name RoadBuilder
extends RefCounted
## Builds the ring road (visual only) and answers "is this point on the
## road?" for tree placement. Static-only builder, like a Java factory.


static func build(world: Node3D) -> void:
	# Road ring geometry from GameConfig.
	var cfg := GameConfig.load_config()
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.18, 0.18, 0.2)
	road_mat.roughness = 0.9

	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.9, 0.9, 0.9)
	line_mat.emission_enabled = true
	line_mat.emission = Color(0.9, 0.9, 0.9)
	line_mat.emission_energy_multiplier = 0.3

	# Straights
	var w := cfg.road_width
	var len_x := cfg.ring_half_width * 2.0
	var len_z := cfg.ring_half_depth * 2.0 + w
	_build_road_segment(world, Vector3(0, 0.01, -cfg.ring_half_depth), Vector3(len_x, 0.02, w), road_mat)
	_build_road_segment(world, Vector3(0, 0.01, cfg.ring_half_depth), Vector3(len_x, 0.02, w), road_mat)
	_build_road_segment(world, Vector3(-cfg.ring_half_width, 0.01, 0), Vector3(w, 0.02, len_z), road_mat)
	_build_road_segment(world, Vector3(cfg.ring_half_width, 0.01, 0), Vector3(w, 0.02, len_z), road_mat)

	# Corner arcs
	for cx in [-cfg.corner_center_offset_x, cfg.corner_center_offset_x]:
		for cz in [-cfg.corner_center_offset_z, cfg.corner_center_offset_z]:
			var arc := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = cfg.corner_radius - w / 2.0
			torus.outer_radius = cfg.corner_radius + w / 2.0
			torus.rings = 24
			torus.ring_segments = 8
			arc.mesh = torus
			arc.material_override = road_mat
			arc.position = Vector3(cx, 0.01, cz)
			world.add_child(arc)

	# Center lines (dashed effect via segments)
	for z in [-cfg.ring_half_depth, cfg.ring_half_depth]:
		for x in range(-280, 281, 20):
			_build_road_segment(world, Vector3(x, 0.03, z), Vector3(10, 0.01, 0.4), line_mat)
	for x in [-cfg.ring_half_width, cfg.ring_half_width]:
		for z in range(-180, 181, 20):
			_build_road_segment(world, Vector3(x, 0.03, z), Vector3(0.4, 0.01, 10), line_mat)

static func is_on_road(pos: Vector3) -> bool:
	# Road ring from GameConfig. Keep road_clearance from the centreline
	# so trees never sit on the tarmac.
	var cfg := GameConfig.load_config()
	if abs(abs(pos.z) - cfg.ring_half_depth) < cfg.road_clearance and abs(pos.x) <= cfg.ring_half_width + cfg.road_clearance:
		return true
	if abs(abs(pos.x) - cfg.ring_half_width) < cfg.road_clearance and abs(pos.z) <= cfg.ring_half_depth + cfg.road_clearance:
		return true
	for cx in [-cfg.corner_center_offset_x, cfg.corner_center_offset_x]:
		for cz in [-cfg.corner_center_offset_z, cfg.corner_center_offset_z]:
			if abs(Vector2(pos.x, pos.z).distance_to(Vector2(cx, cz)) - cfg.corner_radius) < cfg.road_clearance:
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



