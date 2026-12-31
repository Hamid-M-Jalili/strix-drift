class_name CoinField
extends RefCounted
## Spawns collectible coins around the road ring. When a car body enters
## a coin's area, the coin frees itself and calls on_collected.
## Static-only builder (like a Java factory).


static func build(world: Node3D, on_collected: Callable) -> int:
	var coin_mat := StandardMaterial3D.new()
	coin_mat.albedo_color = Color(1.0, 0.85, 0.2)
	coin_mat.emission_enabled = true
	coin_mat.emission = Color(1.0, 0.8, 0.2)
	coin_mat.emission_energy_multiplier = 0.6

	var positions: Array[Vector3] = [
		Vector3(-280, 1.5, -180), Vector3(-140, 1.5, -200), Vector3(0, 1.5, -200),
		Vector3(140, 1.5, -200), Vector3(280, 1.5, -180), Vector3(300, 1.5, 0),
		Vector3(280, 1.5, 180), Vector3(140, 1.5, 200), Vector3(0, 1.5, 200),
		Vector3(-140, 1.5, 200), Vector3(-280, 1.5, 180), Vector3(-300, 1.5, 0),
	]

	for p in positions:
		var area := Area3D.new()
		area.name = "Coin"
		area.add_to_group("coin")
		area.position = p

		var col_shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 2.5
		col_shape.shape = sphere
		area.add_child(col_shape)

		area.monitoring = true
		area.body_entered.connect(func(body: Node3D) -> void:
			if body.is_in_group("car") and is_instance_valid(area):
				area.queue_free()
				on_collected.call()
		)

		# Visual: spinning cylinder
		var vis := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.0
		cyl.bottom_radius = 1.0
		cyl.height = 0.2
		vis.mesh = cyl
		vis.material_override = coin_mat
		vis.rotation_degrees = Vector3(90, 0, 0)
		area.add_child(vis)

		world.add_child(area)
	return positions.size()
