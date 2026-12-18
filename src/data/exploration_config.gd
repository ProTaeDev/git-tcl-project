class_name ExplorationConfig
extends Resource
## Tunable configuration for Phase B Exploration Movement, Stamina, Field Leader,
## and Moonlight Rescue (covers all Open Decisions P1 so values can be tuned live).

enum SprintMode {
	SMART_TOGGLE,
	STICKY_TOGGLE,
	HOLD,
}

@export_group("Movement (P1)")
@export var walk_speed: float = 210.0
@export var sprint_speed: float = 345.0
## Default Sprint input mode: SMART_TOGGLE (tap Shift to latch; auto-stops on idle / tap Shift / 0 Stamina).
@export var sprint_mode: SprintMode = SprintMode.SMART_TOGGLE
## How quickly speed ramps up from Walk to Sprint (px/s^2).
@export var sprint_accel_rate: float = 1600.0
## Smooth Deceleration rate when easing from Sprint back down to Walk (px/s^2).
@export var sprint_decel_rate: float = 850.0
## Smooth coast-down rate when releasing movement keys (px/s^2).
@export var stop_decel_rate: float = 1450.0
## Idle grace window before Smart Toggle Sprint auto-cancels (prevents drop during direction changes).
@export var smart_toggle_stop_grace: float = 0.16
## Preserves sprint takeoff momentum while airborne even if Shift is released mid-jump.
@export var sprint_jump_momentum_carry: bool = true
## Horizontal air control multiplier while jumping (1.0 = full control).
@export var air_control_factor: float = 0.92
## Upward initial velocity on Jump (Z-axis in pixels/sec).
@export var jump_velocity: float = 360.0
## Downward gravity on Jump (Z-axis in pixels/sec^2).
@export var jump_gravity: float = 1150.0
## Maximum height of low obstacles that the player can jump over when z >= height.
@export var low_obstacle_height: float = 24.0
## Brief grace window (coyote time) after leaving safe ground where Jump still works.
@export var coyote_time: float = 0.10

@export_group("Sprint Stamina (Field Only — Separate from Battle AP)")
@export var max_stamina: float = 100.0
@export var sprint_drain_per_sec: float = 32.0
@export var stamina_regen_per_sec: float = 28.0
## Pause after stopping sprint before regeneration begins.
@export var stamina_regen_delay: float = 0.45
## Minimum stamina required to sprint again after hitting 0 (exhausted lockout).
@export var exhausted_recover_threshold: float = 25.0
## Optional stamina cost per Jump (default 0.0 per Brief 2.1 — tunable for playtest).
@export var jump_stamina_cost: float = 0.0
## Seconds to keep Stamina bar visible after refilling to 100% before auto-hiding.
@export var stamina_hide_delay: float = 0.65

@export_group("Free Field Leader Rules (P1)")
@export var allow_swap_in_air: bool = false
@export var allow_swap_while_chased: bool = false
@export var allow_swap_during_rescue: bool = false

@export_group("Moonlight Rescue (P1)")
## Minimum distance from a hazard edge required before recording a Last Safe Position.
@export var safe_position_margin: float = 18.0
## Duration of fall animation phase (seconds).
@export var rescue_fall_duration: float = 0.42
## Duration of moonlight beam & glide-back phase (seconds).
@export var rescue_return_duration: float = 0.58
## Player collision radius on the 2D ground plane.
@export var player_radius: float = 14.0
## Ledge forgiveness: hero only falls when their entire foot core (center + perimeter) is over a hazard.
@export var foot_support_radius: float = 11.0


func duplicate_config() -> ExplorationConfig:
	return duplicate(true) as ExplorationConfig
