extends SceneTree
## Verify ScatterShot built-in collision bodies exist after generation.

func _initialize() -> void:
	var inst := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(inst)
	await create_timer(6.0).timeout
	var zone := inst.get_node("World/TreeZone") as ScatterShotZone
	var instances := 0
	var bodies := 0
	for l in zone._layer_chunks:
		for origin in zone._layer_chunks[l]:
			var chunk = zone._layer_chunks[l][origin]
			instances += chunk.active_instance_count
			bodies += chunk.active_body_count
	print("TREE PROBE instances=", instances, " bodies=", bodies)
	print("TREE PROBE ", "PASS" if bodies > 0 and bodies == instances else "FAIL")
	quit()
