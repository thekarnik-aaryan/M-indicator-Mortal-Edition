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
## Cumulative speed increments (m/s) applied by progression step. The first
## entry applies on the first running stretch; each following stretch adds the
## next entry. Values are provisional balance parameters supplied by the owner.
@export var slow_speed_increments_mps: Array[float] = [
    1.20, 1.35, 1.50, 1.65, 1.80, 1.95, 2.10, 2.25, 2.40, 2.55, 2.70,
]
@export var fast_speed_increments_mps: Array[float] = [
    1.45, 1.60, 1.75, 1.90, 2.05, 2.20, 2.35, 2.50, 2.65, 2.80, 2.95,
]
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

@export_group("Player hurtbox")
## x in [px - half_x, px + half_x], z in [-half_z, +half_z], y in [feet, feet + height].
## Inset from the visual model so near misses feel fair.
@export var player_half_x: float = 0.15
@export var player_half_z: float = 0.20
@export var player_height: float = 1.75
@export var footboard_y: float = 0.9

@export_group("Hazards")
## Empty means "use HazardDef.defaults()". data/tuning.tres lists the four .tres files.
@export var hazard_defs: Array[HazardDef] = []
## Off by default so the WP1 simulation behaviour is unchanged; data/tuning.tres turns it on.
@export var generate_hazards: bool = false
@export var spawn_ahead_m: float = 55.0
## A passed hazard is retired once its trailing edge is this far behind the player.
@export var hazard_retire_m: float = 14.0
## Track coordinate (m since RUNNING began) of the first hazard centre.
@export var hazard_first_s: float = 85.0
@export var hazard_gap_min: float = 22.0
@export var hazard_gap_max: float = 38.0
@export var hazard_gap_shrink_per_segment: float = 0.8
@export var hazard_gap_after_passing_extra: float = 14.0
## Last hazard must clear the player this far before ARRIVING begins.
@export var hazard_clear_margin_m: float = 3.0
## Safety bound on generated hazards per segment.
@export var gen_max_hazards: int = 64

@export_group("Solvability")
## Human reaction slack between consecutive actions (0.2 s).
@export var solve_slack_ticks: int = 12
## A merged thrust hold must fit the budget with this margin (0.1 s).
@export var solve_merge_margin_ticks: int = 6
## Catch-required gaps are only allowed from this segment, at most this many per segment.
@export var tier_b_from_segment: int = 4
@export var tier_b_max_per_segment: int = 1


func hazard_def(kind: int) -> HazardDef:
    for d in hazard_defs:
        if d.kind == kind:
            return d
    return HazardDef.default_for(kind)
