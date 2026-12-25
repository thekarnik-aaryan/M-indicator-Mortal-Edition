class_name Tuning
extends Resource
## Every simulation constant in one place. Defaults match the HTML prototype
## (hang-on-western-line-3d-v3) unless a comment says otherwise.
## Distances are metres, speeds m/s, durations integer ticks.

@export_group("Timebase")
@export var tick_rate: int = 60
@export var segment_count: int = 8
## Ticks from RUNNING start to the stop at the next station (30 s).
@export var segment_ticks: int = 1800

@export_group("Speed")
@export var base_speed: float = 16.0
@export var speed_per_segment: float = 1.2
@export var departure_accel: float = 7.0
## Linear braking ticks at the end of the segment (3 s).
@export var brake_ticks: int = 180

@export_group("Station flow")
@export var dwell_depart_ticks: int = 72
@export var neighbour_board_tick: int = 36
## Remaining stopping distance at which the platform appears (spec Sec 2).
@export var platform_ahead_m: float = 71.0
@export var platform_stop_z: float = -1.0
## Platform is hidden once it slides past this z after departure.
@export var platform_hide_z: float = 50.0

@export_group("Death")
@export var dying_ticks: int = 54
@export var dying_speed_factor: float = 0.3
## Per-tick fraction toward the dying speed (prototype: dt * 3 at 60 Hz).
@export var dying_speed_k: float = 0.05
@export var dying_target_x: float = 4.0
@export var dying_lateral_k: float = 0.0667
@export var dying_fall_speed: float = 4.0
@export var dying_min_y: float = -0.8

@export_group("Thrust")
@export var lateral_out_x: float = 2.05
@export var lateral_in_x: float = 1.65
## Per-tick fraction toward the lateral target (prototype rate 18 per second).
@export var lateral_k: float = 0.259
@export var thrust_release_cooldown_ticks: int = 6
@export var thrust_expiry_cooldown_ticks: int = 36
@export var thrust_budget_numerator: float = 14.6
@export var thrust_budget_margin: float = 0.10
@export var thrust_budget_min: float = 0.45
@export var thrust_budget_max: float = 1.10
@export var thrust_budget_speed_floor: float = 12.0

@export_group("Jump")
@export var jump_air_ticks: int = 42
@export var jump_height: float = 1.5
## A jump press at or after this air tick is a catch (0.42 s).
@export var catch_min_tick: int = 26
@export var stumble_ticks: int = 30

@export_group("Shove")
## Eligible hazards have a leading edge between these distances ahead.
@export var shove_min_ahead: float = 0.2
@export var shove_max_ahead: float = 30.0

@export_group("Score")
@export var score_per_metre: float = 0.1
@export var catch_score: float = 10.0
@export var shove_score: float = 5.0
@export var arrival_score: float = 50.0
