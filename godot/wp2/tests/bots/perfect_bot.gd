class_name PerfectBot
extends PlanningBot
## Instant reactions and catches the rail as soon as it is safe. Must survive
## every schedule, including catch-required (tier 1) gaps.


func _init() -> void:
    reaction_ticks = 0
    use_catch = true
