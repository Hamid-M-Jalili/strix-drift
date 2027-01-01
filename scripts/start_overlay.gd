class_name StartOverlay
extends Control
## Click-to-start overlay. Browsers require a user gesture before the game
## canvas reliably receives keyboard/controller input; this makes that
## gesture explicit and hides itself on first click/tap/key.

var _started := false
signal started


func _ready() -> void:
	var cfg := UIConfig.load_config()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	z_index = 100

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.55)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var label := Label.new()
	label.name = "Prompt"
	label.text = "STRIX DRIFT\n\nClick anywhere (or press any key) to start\n\nWASD / arrows — drive\nSPACE — jump · SHIFT — handbrake · F — flip · R — restart\nXbox: left stick steer · RT gas · LT brake · A drift · B flip · Start restart"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", cfg.start_font_size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", cfg.start_outline_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)


func _gui_input(event: InputEvent) -> void:
	if _started:
		return
	if event is InputEventMouseButton and event.pressed:
		_start()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if _started:
		return
	if event is InputEventKey and event.pressed:
		# Any key starts the game — but don't swallow R (restart) awkwardly;
		# first keypress just dismisses the overlay.
		_start()
		accept_event()
	elif event is InputEventJoypadButton and event.pressed:
		_start()
		accept_event()


func _start() -> void:
	if _started:
		return
	_started = true
	# Grab focus so subsequent key events reach the engine
	grab_focus()
	# Ask the browser to focus + pointer-lock the canvas (best effort)
	if DisplayServer.get_name() == "Web" or OS.has_feature("web"):
		_focus_canvas_js()
	visible = false
	started.emit()


func _focus_canvas_js() -> void:
	# Godot web exposes no direct JS bridge in GDScript; use a no-op safe path.
	# The canvas focus is handled by the browser's own click → focus flow.
	pass
