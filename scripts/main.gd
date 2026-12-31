extends Node3D
## Strix Drift — main entry point. Builds the world, car, camera and UI at runtime.

const CAR_SCENE := "res://scenes/car.tscn"

var car: Node3D
var camera: Camera3D
var world: Node3D
var ui: CanvasLayer

var _start_time_ms: int = 0
var _best_time_ms: int = 0
var _coins_collected: int = 0
var _total_coins: int = 0
var _finished: bool = false
var _lap_started: bool = false


func _ready() -> void:
	randomize()
	_start_time_ms = Time.get_ticks_msec()

	_setup_input()

	world = Node3D.new()
	world.name = "World"
	add_child(world)

	_build_environment()

	var car_scene: PackedScene = load(CAR_SCENE)
	car = car_scene.instantiate()
	car.position = Vector3(0, 0.6, 0) # drop in above the wheels so suspension settles once
	add_child(car)

	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.current = true
	# Set the script BEFORE add_child: attaching a script to a node that is
	# already inside the tree (inside _ready) leaves is_processing() false
	# and _physics_process never fires. Force it on explicitly too.
	var cam_script := load("res://scripts/chase_camera.gd")
	camera.set_script(cam_script)
	camera.target = car
	add_child(camera)
	camera.set_physics_process(true)

	ui = CanvasLayer.new()
	ui.name = "UI"
	add_child(ui)
	var ui_script := load("res://scripts/ui.gd")
	ui.set_script(ui_script)
	ui.game = self

	# Click-to-start overlay (browser focus fix)
	var overlay := Control.new()
	overlay.name = "StartOverlay"
	overlay.set_script(load("res://scripts/start_overlay.gd"))
	ui.add_child(overlay)

	# Debug state printer (console every second during development)
	var dbg := Node.new()
	dbg.name = "DebugState"
	dbg.set_script(load("res://tools/debug_state.gd"))
	add_child(dbg)

	_connect_signals()


func _setup_input() -> void:
	_add_action("accelerate", [KEY_W, KEY_UP])
	_add_action("brake_reverse", [KEY_S, KEY_DOWN])
	_add_action("steer_left", [KEY_A, KEY_LEFT])
	_add_action("steer_right", [KEY_D, KEY_RIGHT])
	_add_action("handbrake", [KEY_SHIFT])
	_add_action("jump", [KEY_SPACE])
	_add_action("flip_car", [KEY_F])
	_add_action("restart", [KEY_R])
	_add_gamepad()


func _add_action(action_name: String, keys: Array) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	for k in keys:
		var ev := InputEventKey.new()
		ev.keycode = k
		InputMap.action_add_event(action_name, ev)


func _add_gamepad() -> void:
	# Xbox controller: left stick steer, RT gas, LT brake/reverse,
	# A = handbrake/drift, Start = restart. D-pad also steers.
	# Triggers are axes (not buttons) in Godot 4 — mapped in car.gd raw.
	_add_joy_button("steer_left", JOY_BUTTON_DPAD_LEFT, 0)
	_add_joy_button("steer_right", JOY_BUTTON_DPAD_RIGHT, 0)
	_add_joy_button("handbrake", JOY_BUTTON_A, 0)
	_add_joy_button("flip_car", JOY_BUTTON_B, 0)
	_add_joy_button("restart", JOY_BUTTON_START, 0)
	# Left stick X as analog steer axis
	_add_joy_motion("steer_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_motion("steer_right", JOY_AXIS_LEFT_X, 1.0)


func _add_joy_button(action_name: String, button: int, device: int) -> void:
	if not InputMap.has_action(action_name):
		return
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.device = device
	InputMap.action_add_event(action_name, ev)


func _add_joy_motion(action_name: String, axis: int, value: float) -> void:
	if not InputMap.has_action(action_name):
		return
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	ev.device = -1
	InputMap.action_add_event(action_name, ev)


func _connect_signals() -> void:
	var coin_group := get_tree().get_nodes_in_group("coin")
	_total_coins = coin_group.size()
	if car.has_signal("lap_completed"):
		car.lap_completed.connect(_on_lap_completed)


func _process(_delta: float) -> void:
	if _finished:
		return
	var elapsed := Time.get_ticks_msec() - _start_time_ms
	if ui and ui.has_method("set_timer"):
		ui.set_timer(elapsed)
	if car and ui and ui.has_method("set_speed") and car.has_method("get_speed_kmh"):
		ui.set_speed(car.get_speed_kmh())


func _on_coin_collected() -> void:
	_coins_collected += 1
	if ui and ui.has_method("set_coins"):
		ui.set_coins(_coins_collected, _total_coins)
	if _coins_collected >= _total_coins and _total_coins > 0:
		_finish("ALL COINS!")


func _on_lap_completed(lap_time_ms: int) -> void:
	if _best_time_ms == 0 or lap_time_ms < _best_time_ms:
		_best_time_ms = lap_time_ms
		if ui and ui.has_method("set_best_time"):
			ui.set_best_time(_best_time_ms)
		if ui and ui.has_method("flash_message"):
			ui.flash_message("NEW BEST LAP!")


func _finish(reason: String) -> void:
	if _finished:
		return
	_finished = true
	var elapsed := Time.get_ticks_msec() - _start_time_ms
	if ui and ui.has_method("show_finish"):
		ui.show_finish(reason, elapsed, _coins_collected, _total_coins)
	print("FINISH: %s in %d ms, coins %d/%d" % [reason, elapsed, _coins_collected, _total_coins])


func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey and event.pressed and event.keycode == KEY_R) or Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().quit()


func get_debug_state() -> String:
	var parts: Array = []
	parts.append("car=%s" % ("null" if car == null else str(car.global_position)))
	if car and car is VehicleBody3D:
		parts.append("vel=%s" % str(car.linear_velocity))
	if camera:
		parts.append("cam=%s" % str(camera.global_position))
	if ui and ui.has_method("_debug_label"):
		parts.append("ui=ok")
	return " | ".join(parts)


func _build_environment() -> void:
	# Ground — visual plane PLUS a physics body so the car has something to drive on
	var ground_body := StaticBody3D.new()
	ground_body.name = "GroundBody"
	var ground_col := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(600, 2, 600)
	ground_col.shape = ground_shape
	ground_col.position = Vector3(0, -1, 0)  # top surface at y=0
	ground_body.add_child(ground_col)
	world.add_child(ground_body)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 600)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.35, 0.55, 0.3)
	ground_mat.roughness = 1.0
	ground.material_override = ground_mat
	ground.name = "Ground"
	ground.position = Vector3(0, 0.01, 0)
	world.add_child(ground)

	# Road ring (flat boxes forming a loop)
	_build_road()

	# Obstacles / ramps / boxes
	_build_scenery()

	# Coins
	_build_coins()

	# Lighting
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	world.add_child(sun)

	var env := WorldEnvironment.new()
	var env_res := Environment.new()
	env_res.background_mode = Environment.BG_COLOR
	env_res.background_color = Color(0.55, 0.75, 0.95)
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_res.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = env_res
	world.add_child(env)


func _build_road() -> void:
	# Simple rounded-rectangle ring road, approximated with box segments.
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.25, 0.25, 0.28)
	road_mat.roughness = 0.9

	var half_w := 300.0
	var half_h := 200.0
	var road_w := 14.0
	var seg_len := 20.0

	# Four straight segments + corner arcs approximated by segments.
	var segments: Array = []
	# Top and bottom straights (along X)
	for x in range(-int(half_w), int(half_w), int(seg_len)):
		segments.append([Vector3(x + seg_len / 2.0, 0.02, -half_h), Vector3(seg_len, 0, road_w)])
		segments.append([Vector3(x + seg_len / 2.0, 0.02, half_h), Vector3(seg_len, 0, road_w)])
	# Left and right straights (along Z)
	for z in range(-int(half_h), int(half_h), int(seg_len)):
		segments.append([Vector3(-half_w, 0.02, z + seg_len / 2.0), Vector3(road_w, 0, seg_len)])
		segments.append([Vector3(half_w, 0.02, z + seg_len / 2.0), Vector3(road_w, 0, seg_len)])

	# Corner arcs (quarter circles at each corner)
	var corner_radius := 40.0
	var corners: Array[Vector3] = [
		Vector3(-half_w + corner_radius, 0, -half_h + corner_radius),
		Vector3(half_w - corner_radius, 0, -half_h + corner_radius),
		Vector3(-half_w + corner_radius, 0, half_h - corner_radius),
		Vector3(half_w - corner_radius, 0, half_h - corner_radius),
	]
	var arc_segs := 10
	for c in corners:
		for i in range(arc_segs):
			var a0 := -PI / 2.0 + (TAU / 4.0) * (float(i) / arc_segs)
			var a1 := -PI / 2.0 + (TAU / 4.0) * (float(i + 1) / arc_segs)
			var mid_a := (a0 + a1) / 2.0
			var r := corner_radius
			var pos := c + Vector3(cos(mid_a), 0, sin(mid_a)) * r
			var chord := (Vector3(cos(a1), 0, sin(a1)) - Vector3(cos(a0), 0, sin(a0))) * r
			var seg := BoxMesh.new()
			seg.size = Vector3(chord.length() + 1.0, 0.1, road_w)
			var mi := MeshInstance3D.new()
			mi.mesh = seg
			mi.material_override = road_mat
			mi.position = pos + Vector3(0, 0.02, 0)
			mi.rotation_degrees = Vector3(0, rad_to_deg(-mid_a), 0)
			world.add_child(mi)

	for s in segments:
		var seg := BoxMesh.new()
		seg.size = s[1]
		var mi := MeshInstance3D.new()
		mi.mesh = seg
		mi.material_override = road_mat
		mi.position = s[0]
		world.add_child(mi)


func _build_scenery() -> void:
	# 500 Kenney trees scattered with ScatterShot (blue-noise distribution),
	# over the whole ground, infield included.
	_build_scatter_trees()

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	# A few ramps and boxes near the road for fun
	_build_ramp(Vector3(0, 0, -230.0), Vector3(10, 0.1, 10), 15.0)
	_build_ramp(Vector3(120, 0, 230.0), Vector3(10, 0.1, 10), -15.0)

	var box_mat := StandardMaterial3D.new()
	box_mat.albedo_color = Color(0.8, 0.5, 0.2)
	for i in range(8):
		var bm := BoxMesh.new()
		bm.size = Vector3(4, 4, 4)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = box_mat
		mi.position = Vector3(rng.randf_range(-250, 250), 2, rng.randf_range(-150, 150))
		world.add_child(mi)


func _build_scatter_trees() -> void:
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
func _kenney_tree_mesh(tree_name: String) -> ArrayMesh:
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


func _on_road(pos: Vector3) -> bool:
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


func _build_ramp(pos: Vector3, size: Vector3, angle_deg: float) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.6, 0.65)
	mi.material_override = mat
	mi.position = pos + Vector3(0, size.y / 2.0 + 1.0, 0)
	mi.rotation_degrees = Vector3(angle_deg, 0, 0)
	world.add_child(mi)


func _build_coins() -> void:
	# Coins placed around the road ring.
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
		area.body_entered.connect(_on_coin_body_entered.bind(area))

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


func _on_coin_body_entered(body: Node3D, coin: Area3D) -> void:
	if body == car or (body and body.is_in_group("car")):
		if coin and is_instance_valid(coin):
			coin.queue_free()
			_on_coin_collected()
