class_name InputLatch
extends RefCounted
## Turns device input into one InputFrame per simulation tick. Press edges that
## happen between ticks are remembered until the next tick consumes them, so a
## short tap is never lost at a low render rate. Contains no gameplay rules.

const THRUST := &"thrust"
const JUMP := &"jump"
const SHOVE := &"shove"

var thrust_held: bool = false
var _thrust_tap: bool = false
var _jump_edge: bool = false
var _shove_edge: bool = false


## Registers the default keyboard bindings if the actions do not exist yet.
## (Touch controls arrive with the UI package and will drive the same actions.)
static func ensure_actions() -> void:
    _ensure(THRUST, [KEY_DOWN, KEY_S])
    _ensure(JUMP, [KEY_SPACE, KEY_UP, KEY_W])
    _ensure(SHOVE, [KEY_X, KEY_E])


static func _ensure(action: StringName, keys: Array) -> void:
    if InputMap.has_action(action):
        return
    InputMap.add_action(action)
    for k in keys:
        var ev := InputEventKey.new()
        ev.physical_keycode = k as Key
        InputMap.action_add_event(action, ev)


## Records press edges from an input event (call from _unhandled_input).
func on_event(event: InputEvent) -> void:
    if event.is_echo():
        return
    if event.is_action_pressed(JUMP):
        _jump_edge = true
    if event.is_action_pressed(SHOVE):
        _shove_edge = true
    if event.is_action_pressed(THRUST):
        _thrust_tap = true


## The frame for the tick about to run. Clears the one-shot edges.
func consume() -> InputFrame:
    var frame := InputFrame.make(thrust_held or _thrust_tap, _jump_edge, _shove_edge)
    _thrust_tap = false
    _jump_edge = false
    _shove_edge = false
    return frame
