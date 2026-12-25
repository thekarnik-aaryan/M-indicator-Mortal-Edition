class_name BaselineBot
extends PlanningBot
## Competent but never catches the rail, with a 10 tick (0.17 s) reaction delay,
## 2 ticks inside the validator's 12 tick slack. Must survive every tier 0 schedule.


func _init() -> void:
    reaction_ticks = 10
    use_catch = false
