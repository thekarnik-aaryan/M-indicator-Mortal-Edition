class_name BotBase
extends RefCounted
## A bot reads the simulation state each tick and returns the InputFrame to play.
## The base class does nothing (DoNothingBot behaviour).


func decide(_run: RunState, _t: Tuning) -> InputFrame:
    return InputFrame.new()
