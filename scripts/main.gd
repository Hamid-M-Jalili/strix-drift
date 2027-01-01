class_name Main
extends Node3D
## Strix Drift — composition root. Builds the world, car, camera and UI
## at runtime by delegating to builder classes (InputSetup, RoadBuilder,
## TreeForest, CoinField). Like a Java Main class: it wires objects
## together but holds no building logic itself.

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

	InputSetup.setup()

	world = Node3D.new()
	world.name = "World"
	add_child(world)

	_build_environment()
	RoadBuilder.build(world)
	TreeForest.build(world)
	PropBuilder.build(world)
	_total_coins = CoinField.build(world, _on_coin_collected)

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

	# Tree trunk colliders: ScatterShot generates chunks lazily, so add
	# bodies once the chunks exist (second call is a no-op if already done).
	var zone := world.get_node_or_null("TreeZone") as ScatterShotZone
	if zone:
		get_tree().create_timer(2.0).timeout.connect(func() -> void: TreeForest.add_colliders(world, zone))
		get_tree().create_timer(6.0).timeout.connect(func() -> void: TreeForest.add_colliders(world, zone))


func _connect_signals() -> void:
	car.lap_completed.connect(_on_lap_completed)


func _build_environment() -> void:
	# Ground plane (physics + visual), size from GameConfig.
	var cfg := GameConfig.load_config()
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var col_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(cfg.ground_size, 1, cfg.ground_size)
	col_shape.shape = box
	col_shape.position = Vector3(0, -0.5, 0)
	ground.add_child(col_shape)
	world.add_child(ground)

	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(cfg.ground_size, cfg.ground_size)
	ground_mesh.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.2, 0.55, 0.25)
	ground_mesh.material_override = ground_mat
	world.add_child(ground_mesh)

	# Sky / environment
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.4, 0.7, 1.0)
	sky_mat.sky_horizon_color = Color(0.8, 0.9, 1.0)
	sky_mat.ground_bottom_color = Color(0.2, 0.4, 0.2)
	sky_mat.ground_horizon_color = Color(0.8, 0.9, 1.0)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	world.add_child(env_node)


func _process(_delta: float) -> void:
	# Restart (R)
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return

	# Timer + speed HUD
	if ui and ui.has_method("set_timer"):
		ui.set_timer(Time.get_ticks_msec() - _start_time_ms)
	if car and ui and ui.has_method("set_speed"):
		ui.set_speed(car.get_speed_kmh())

	# Lap start detection (first time car passes checkpoint 0 region)
	if not _lap_started and car and abs(car.global_position.z + 200.0) < 40.0 and abs(car.global_position.x) < 300.0:
		_lap_started = true

	# Finish condition: all coins collected
	if not _finished and _total_coins > 0 and _coins_collected >= _total_coins:
		_finished = true
		if ui and ui.has_method("show_finish"):
			ui.show_finish("ALL COINS COLLECTED!", Time.get_ticks_msec() - _start_time_ms, _coins_collected, _total_coins)


func _on_coin_collected() -> void:
	_coins_collected += 1
	if ui and ui.has_method("set_coins"):
		ui.set_coins(_coins_collected, _total_coins)
	if ui and ui.has_method("flash_message"):
		ui.flash_message("Coin collected! %d / %d" % [_coins_collected, _total_coins])


func _on_lap_completed(lap_ms: int) -> void:
	if _best_time_ms == 0 or lap_ms < _best_time_ms:
		_best_time_ms = lap_ms
	if ui and ui.has_method("flash_message"):
		ui.flash_message("Lap completed! %s" % _format_time(lap_ms))
	if ui and ui.has_method("set_best_time"):
		ui.set_best_time(_best_time_ms)
	if ui and ui.has_method("set_laps"):
		ui.set_laps(car.get_lap_count())


func _format_time(ms: int) -> String:
	var minutes := ms / 60000
	var seconds := (ms / 1000) % 60
	var cents := (ms / 10) % 100
	return "%d:%02d.%02d" % [minutes, seconds, cents]


func get_debug_state() -> Dictionary:
	return {
		"car_pos": car.global_position if car else Vector3.ZERO,
		"car_vel": car.linear_velocity if car else Vector3.ZERO,
		"car_rot": car.rotation if car else Vector3.ZERO,
		"car_steering": car.steering if car else 0.0,
		"car_engine_force": car.engine_force if car else 0.0,
		"car_brake": car.brake if car else 0.0,
		"car_speed_kmh": car.get_speed_kmh() if car else 0.0,
		"coins": _coins_collected,
		"laps": car.get_lap_count() if car else 0,
	}
