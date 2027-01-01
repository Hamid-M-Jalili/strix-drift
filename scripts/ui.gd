class_name UI
extends CanvasLayer
## HUD: timer, speed, coins, laps, messages, finish screen.

var game: Node = null

var _timer_label: Label
var _speed_label: Label
var _coins_label: Label
var _lap_label: Label
var _message_label: Label
var _finish_panel: Control
var _finish_text: Label
var _hint_label: Label
var _message_timer := 0.0
var _hint_timer := 0.0


func _ready() -> void:
	var cfg := UIConfig.load_config()
	_hint_timer = cfg.hint_duration
	layer = 1

	# --- Top-left stats ---
	var stats := VBoxContainer.new()
	stats.position = Vector2(24, 20)
	stats.add_theme_constant_override("separation", 6)
	add_child(stats)

	_timer_label = _make_label(cfg.timer_font_size)
	_speed_label = _make_label(cfg.stat_font_size)
	_coins_label = _make_label(cfg.stat_font_size)
	_lap_label = _make_label(cfg.stat_font_size)
	stats.add_child(_timer_label)
	stats.add_child(_speed_label)
	stats.add_child(_coins_label)
	stats.add_child(_lap_label)

	set_timer(0)
	set_coins(0, 0)
	_lap_label.text = "Laps: 0"

	# --- Center message (fades) ---
	_message_label = _make_label(cfg.message_font_size)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.position = Vector2(-400, 180)
	_message_label.size = Vector2(800, 60)
	_message_label.modulate.a = 0.0
	add_child(_message_label)

	# --- Controls hint (fades after a while) ---
	_hint_label = _make_label(cfg.hint_font_size)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.position = Vector2(-400, 640)
	_hint_label.size = Vector2(800, 40)
	_hint_label.text = "WASD / arrows to drive  ·  SPACE jump  ·  SHIFT handbrake  ·  F flip  ·  R restart"
	_hint_label.modulate.a = 0.8
	add_child(_hint_label)

	# --- Finish panel ---
	_finish_panel = Control.new()
	_finish_panel.visible = false
	_finish_panel.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_finish_panel)

	var panel_box := ColorRect.new()
	panel_box.color = Color(0, 0, 0, 0.75)
	panel_box.position = Vector2(-300, -120)
	panel_box.size = Vector2(600, 240)
	_finish_panel.add_child(panel_box)

	_finish_text = _make_label(cfg.finish_font_size)
	_finish_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_finish_text.position = Vector2(-300, -80)
	_finish_text.size = Vector2(600, 160)
	_finish_panel.add_child(_finish_text)


func _make_label(size_px: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", UIConfig.load_config().outline_size)
	l.text = ""
	return l


func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			_message_label.modulate.a = 0.0
	if _hint_timer > 0.0:
		_hint_timer -= delta
		if _hint_timer <= 0.0:
			_hint_label.modulate.a = 0.0


func set_timer(ms: int) -> void:
	if _timer_label:
		var minutes := ms / 60000
		var seconds := (ms / 1000) % 60
		var cents := (ms / 10) % 100
		_timer_label.text = "%d:%02d.%02d" % [minutes, seconds, cents]


func set_speed(kmh: float) -> void:
	if _speed_label:
		_speed_label.text = "%d km/h" % int(kmh)


func set_laps(count: int) -> void:
	if _lap_label:
		_lap_label.text = "Laps: %d" % count


func set_coins(collected: int, total: int) -> void:
	if _coins_label:
		_coins_label.text = "Coins: %d / %d" % [collected, total]


func set_best_time(ms: int) -> void:
	if _lap_label:
		var minutes := ms / 60000
		var seconds := (ms / 1000) % 60
		var cents := (ms / 10) % 100
		_lap_label.text = "Best lap: %d:%02d.%02d" % [minutes, seconds, cents]


func flash_message(text: String) -> void:
	if _message_label:
		_message_label.text = text
		_message_label.modulate.a = 1.0
		_message_timer = UIConfig.load_config().message_duration


func show_finish(reason: String, elapsed_ms: int, coins: int, total: int) -> void:
	if _finish_panel:
		_finish_panel.visible = true
	if _finish_text:
		var minutes := elapsed_ms / 60000
		var seconds := (elapsed_ms / 1000) % 60
		var cents := (elapsed_ms / 10) % 100
		_finish_text.text = "%s\n\nTime: %d:%02d.%02d\nCoins: %d / %d\n\nPress R to restart" % [
			reason, minutes, seconds, cents, coins, total
		]
