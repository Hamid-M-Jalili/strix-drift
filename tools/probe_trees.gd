extends SceneTree

func _init() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	# wait 40 physics frames for chunks to populate
	await create_timer(1.0).timeout
	var zone: Node = inst.get_node("World/TreeZone")
	var total := 0
	var on_road := 0
	for layer in zone.pattern.layers:
		for chunk_origin in zone.chunks_for_layer(layer):
			var chunk: ScatterShotChunk = zone.chunks_for_layer(layer)[chunk_origin]
			total += chunk.active_instance_count
	print("TREES total=", total)
	quit()
