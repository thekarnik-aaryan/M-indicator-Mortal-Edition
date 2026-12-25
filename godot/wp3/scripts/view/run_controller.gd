class_name RunController
extends Node3D
## Root of the Run scene. Wires SimRunner (simulation) to World (view). No gameplay logic.

@export var run_seed: int = 1
## Defaults to data/tuning.tres.
@export var tuning: Tuning

@onready var sim_runner: SimRunner = $SimRunner
@onready var world: WorldView = $World


func _ready() -> void:
    if tuning == null:
        tuning = load("res://data/tuning.tres") as Tuning
    sim_runner.start(tuning, run_seed)
    world.bind(sim_runner.get_run_state, tuning)
