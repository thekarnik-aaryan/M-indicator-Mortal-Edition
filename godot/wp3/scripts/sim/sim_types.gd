class_name SimTypes
extends RefCounted
## Shared enums for the simulation. No behaviour.

enum State { DWELL, DEPARTING, RUNNING, ARRIVING, DYING, ENDED }
enum Service { SLOW_LOCAL, FAST_LOCAL }
enum Lateral { OUT, IN, COOLDOWN }
enum Vertical { GROUND, AIR, STUMBLE }
enum HazardKind { MAST, PILLAR, LOW, PASSING }
enum Result { NONE, WON, FELL }
enum EventType {
    STATE_CHANGED,
    DOORS_CLOSING,
    NEIGHBOUR_BOARDED,
    PLATFORM_APPEARED,
    THRUST_STARTED,
    THRUST_RELEASED,
    THRUST_EXPIRED,
    JUMPED,
    CAUGHT,
    STUMBLED,
    SHOVED,
    SHOVE_NO_NEIGHBOUR,
    SHOVE_NO_TARGET,
    HIT,
    ARRIVED,
}
