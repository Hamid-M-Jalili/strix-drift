class_name PropBuilder
extends RefCounted
## Decorative props: a few ramps and boxes near the road for fun.
## Static-only builder (like a Java factory).


static func build(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var angle := GameConfig.load_config().ramp_angle_deg
	_build_ramp(world, Vector3(0, 0, -230.0), Vector3(10, 0.1, 10), angle)
	_build_ramp(world, Vector3(120, 0, 230.0), Vector3(10, 0.1, 10), -angle)

	var box_mat := StandardMaterial3D.new()
	box_mat.albedo_color = Color(0.8, 0.5, 0.2)
	var bs := GameConfig.load_config().box_size
	for i in range(8):
		var body := StaticBody3D.new()
		body.name = "ObstacleBox"
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(bs, bs, bs)
		col.shape = shape
		body.add_child(col)
		var bm := BoxMesh.new()
		bm.size = Vector3(bs, bs, bs)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = box_mat
		body.add_child(mi)
		body.position = Vector3(rng.randf_range(-250, 250), bs * 0.5, rng.randf_range(-150, 150))
		world.add_child(body)


static func _build_ramp(world: Node3D, pos: Vector3, size: Vector3, angle_deg: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Ramp"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.6, 0.65)
	mi.material_override = mat
	body.add_child(mi)
	body.position = pos + Vector3(0, size.y / 2.0 + 1.0, 0)
	body.rotation_degrees = Vector3(angle_deg, 0, 0)
	world.add_child(body)
