class_name UIConfig
extends Resource
## Central tuning for UI font sizes and durations only (car/world settings
## live in GameConfig). Edit values here — or in the Inspector on
## resources/ui_config.tres — and UI picks them up via UIConfig.load_config().


static var _instance: UIConfig = null


static func load_config() -> UIConfig:
	if _instance == null:
		if ResourceLoader.exists("res://resources/ui_config.tres"):
			_instance = load("res://resources/ui_config.tres") as UIConfig
		if _instance == null:
			_instance = UIConfig.new()
	return _instance


# ------------------------------------------------------------- fonts ----
## Timer label font size (px). Default 34.
@export var timer_font_size: int = 34
## Speed / coins / laps label font size (px). Default 22.
@export var stat_font_size: int = 22
## Center flash-message font size (px). Default 48.
@export var message_font_size: int = 48
## Finish-screen text font size (px). Default 30.
@export var finish_font_size: int = 30
## Controls-hint font size (px). Default 18.
@export var hint_font_size: int = 18
## Start overlay ("click to start") font size (px). Default 24.
@export var start_font_size: int = 24
## Black outline thickness around all HUD text (px). Default 6.
@export var outline_size: int = 6
## Start overlay outline thickness (px). Default 8.
@export var start_outline_size: int = 8


# ---------------------------------------------------------- durations ----
## How long (s) a center flash message stays visible. Default 2.5.
@export var message_duration: float = 2.5
## How long (s) the controls hint stays visible before fading. Default 12.
@export var hint_duration: float = 12.0
