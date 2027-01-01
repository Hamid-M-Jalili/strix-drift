class_name GameConfig
extends Resource
## Central tuning for everything except UI fonts/durations (see UIConfig).
## Edit values here — or in the Inspector on resources/game_config.tres —
## and every consumer picks them up via GameConfig.load_config(). Each
## setting has a ## comment: what it does, its units, and what
## raising/lowering changes.


static var _instance: GameConfig = null


static func load_config() -> GameConfig:
	if _instance == null:
		if ResourceLoader.exists("res://resources/game_config.tres"):
			_instance = load("res://resources/game_config.tres") as GameConfig
		if _instance == null:
			_instance = GameConfig.new()
	return _instance


# ---------------------------------------------------------------- car ----
## Engine force in "power units" (multiplied by force_multiplier). Higher =
## faster acceleration and higher top speed. Default 35.
@export var engine_power: float = 35.0
## Brake force in "power units" (multiplied by force_multiplier). Higher =
## shorter braking distances. Default 45.
@export var brake_power: float = 45.0
## Multiplier applied to engine_power / brake_power to get Newtons. Default 100.
@export var force_multiplier: float = 100.0
## Maximum steering angle of the front wheels, in degrees. Higher = tighter
## turns at low speed. Default 34.
@export var max_steer_deg: float = 34.0
## How fast (rad/s) the wheels turn INTO a steer input. Higher = snappier
## steering. Default 3.5.
@export var steer_in_rate: float = 3.5
## How fast (rad/s) the wheels return to centre when you let go. Higher =
## twitchier; lower = the car keeps turning a moment longer. Default 2.5.
@export var steer_out_rate: float = 2.5
## Steering shrinks with speed: factor = clamp(1 - kmh / divisor, floor, 1).
## Higher divisor = more steering at speed (and more spin risk). Default 90.
@export var steer_falloff_divisor_kmh: float = 90.0
## Minimum steering factor at top speed. Higher = more steer at 130 km/h
## (and a full spin if too high). Default 0.015.
@export var steer_falloff_floor: float = 0.015
## Vertical velocity (m/s) given on jump (Space, grounded only). Higher =
## higher hop. Default 4.5 (apex ~0.5 m).
@export var jump_velocity: float = 4.5
## On flip (F), the car is lifted to at least this height (m) so it lands
## upright. Default 0.8.
@export var flip_lift_height: float = 0.8
## On flip (F), the car is given this upward velocity (m/s) for a small hop.
## Default 5.0.
@export var flip_hop_velocity: float = 5.0
## Wheel radius (m). Also the collision sphere radius. Default 0.4.
@export var wheel_radius: float = 0.4
## Front wheel lateral friction (slip). Higher = front wheels bite harder
## (more steering grip, more spin at speed). Default 11.5.
@export var front_wheel_friction: float = 11.5
## Rear wheel lateral friction (slip). Higher = rear axle grips more (less
## tail-out, less drift). Default 12.0.


# ---------------------------------------------------------- stabilizer ----
## Torque fighting roll (local Z axis = forward axis, side-to-side tipping).
## Higher = the car resists rolling over. Default 60.
@export var roll_damp: float = 60.0
## Spring torque pulling the car back to upright after a roll. Higher =
## stronger self-righting. Default 120.
@export var roll_stiffness: float = 120.0
## Torque fighting pitch (local X axis, nose up/down). Higher = less
## nose-diving / nose-up. Default 30.
@export var pitch_damp: float = 30.0
## Spring torque pulling the car back to level after a pitch. Default 60.
@export var pitch_stiffness: float = 60.0
## Torque fighting yaw (spin about the local Y axis). Higher = the car
## straightens itself faster after a turn. Default 80.
@export var yaw_damp: float = 80.0
## Downforce only applies above this speed (m/s). Default 30 (~108 km/h).
@export var downforce_speed: float = 30.0
## Downforce force = speed * factor, pushing down. Higher = planted at speed.
## Default 3.5.
@export var downforce_factor: float = 3.5
## Quadratic aero drag coefficient: force = -v * |v|^2 * coefficient.
## Higher = lower top speed. Default 1.0 (caps ~127 km/h with engine 35).
@export var drag_coefficient: float = 1.0
## Sway-bar force per unit of roll angle (sin of rotation.z), in Newtons.
## Higher = stiffer side-to-side load transfer. Default 5000.
@export var sway_bar_stiffness: float = 5000.0
## Hard clamp on sway-bar force (N) so a big roll can't fling the body.
## Default 2000.
@export var sway_bar_max_force: float = 2000.0
## Sway-bar force grows with speed: factor = 1 + speed * growth. Default 0.05.
@export var sway_bar_speed_growth: float = 0.05


# ------------------------------------------------------------- camera ----
## Distance (m) the chase camera sits behind the car. Default 9.
@export var camera_distance: float = 9.0
## Height (m) above the car the camera sits. Default 4.5.
@export var camera_height: float = 4.5
## How far (m) ahead of the car the camera looks. Default 8.
@export var camera_look_ahead: float = 8.0
## Camera position smoothing rate (higher = follows tighter). Default 6.
@export var camera_pos_smooth: float = 6.0
## Camera look-target smoothing rate (higher = aim follows tighter). Default 10.
@export var camera_rot_smooth: float = 10.0


# --------------------------------------------------------------- world ----
## Ground plane size (m, square). Default 600.
@export var ground_size: float = 600.0
## Ring road half-extent along X (m): straights run at |x| = 300. Default 300.
@export var ring_half_width: float = 300.0
## Ring road half-extent along Z (m): straights run at |z| = 200. Default 200.
@export var ring_half_depth: float = 200.0
## Road width (m). Default 14.
@export var road_width: float = 14.0
## Corner arc radius (m), centred at (+/-260, +/-160). Default 40.
@export var corner_radius: float = 40.0
## Corner-arc centre offset along X (m): ring_half_width - corner_radius. Default 260.
@export var corner_center_offset_x: float = 260.0
## Corner-arc centre offset along Z (m): ring_half_depth - corner_radius. Default 160.
@export var corner_center_offset_z: float = 160.0
## Keep trees this far (m) from the road centreline. Default 22.
@export var road_clearance: float = 22.0
## Coin pickup sphere radius (m). Default 2.5.
@export var coin_pickup_radius: float = 2.5
## Height (m) coins float above the ground. Default 1.5.
@export var coin_height: float = 1.5
## Forest density (ScatterShot cells filled). Higher = more trees. Default 0.27.
@export var forest_density: float = 0.27
## Forest scatter grid cell size (m). Default 12.
@export var forest_grid_scale: float = 12.0
## Smallest tree scale (Kenney trees are ~1.5 m; 5x => ~7.5 m). Default 5.
@export var forest_min_scale: float = 5.0
## Largest tree scale. Default 8.
@export var forest_max_scale: float = 8.0
## Forest scatter zone size (m, square). Default 600.
@export var forest_zone_size: float = 600.0
## Number of lap checkpoints around the ring. Default 8.
@export var checkpoint_count: int = 8
## Half-width (m) of each checkpoint detection band. Default 40.
@export var checkpoint_band: float = 40.0
## Ramp tilt angle (degrees). Default 15.
@export var ramp_angle_deg: float = 15.0
## Size (m, cube) of the decorative obstacle boxes. Default 4.
@export var box_size: float = 4.0
## Collision cylinder radius (m) for tree trunks. Default 0.6.
@export var tree_trunk_radius: float = 0.6
## Collision cylinder height (m) for tree trunks, centred on the trunk.
## Default 8.
@export var tree_trunk_height: float = 8.0

@export var rear_wheel_friction: float = 12.0
## Centre of mass offset (m). Lower Y = less roll/pitch spin. Default (0, -0.3, 0).
@export var center_of_mass: Vector3 = Vector3(0, -0.3, 0)
## Built-in angular damping of the body. Higher = less spin of any kind.
## Default 2.0.
@export var angular_damp: float = 2.0
