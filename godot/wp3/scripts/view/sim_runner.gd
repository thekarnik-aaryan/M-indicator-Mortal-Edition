class_name SimRunner
extends Node
## Owns the Simulation and advances it exactly one tick per physics tick
## (project setting: 60 Hz, at most 4 steps per rendered frame). The only node that
## writes simulation state; the view reads it through get_run_state().

var simulation: Simulation
var latch := InputLatch.new()


func _ready() -> void:
    InputLatch.ensure_actions()


func start(tuning: Tuning, run_seed: int, service: int = SimTypes.Service.SLOW_LOCAL) -> void:
    simulation = Simulation.new(tuning)
    simulation.start_run(run_seed, service)


## The current state. Re-fetch it each frame: start_run() replaces the object.
func get_run_state() -> RunState:
    return simulation.run if simulation != null else null


## One tick with an explicit frame (also used by tests and replays).
func advance(frame: InputFrame) -> Array[Dictionary]:
    return simulation.step(frame)


func _unhandled_input(event: InputEvent) -> void:
    latch.on_event(event)


func _physics_process(_delta: float) -> void:
    if simulation == null or simulation.run.state == SimTypes.State.ENDED:
        return
    latch.thrust_held = Input.is_action_pressed(InputLatch.THRUST)
    advance(latch.consume())
