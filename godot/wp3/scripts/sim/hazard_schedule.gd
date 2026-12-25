class_name HazardSchedule
extends RefCounted
## One segment's hazards in track order. s is the track coordinate (metres since
## RUNNING began) at which the hazard's centre passes the player.

var kinds: PackedInt64Array = PackedInt64Array()
var s: PackedFloat64Array = PackedFloat64Array()
## tiers[i] is 1 if the gap before hazard i is only solvable by catching, else 0.
var tiers: PackedInt64Array = PackedInt64Array()


func size() -> int:
    return kinds.size()


func add(kind: int, pos: float, tier: int = 0) -> void:
    kinds.append(kind)
    s.append(pos)
    tiers.append(tier)


func pop_last() -> void:
    kinds.resize(kinds.size() - 1)
    s.resize(s.size() - 1)
    tiers.resize(tiers.size() - 1)


## Moves hazard `index` and every later hazard further along the track.
func shift_from(index: int, metres: float) -> void:
    for j in range(index, s.size()):
        s[j] += metres


func catch_required_count() -> int:
    var n := 0
    for tier in tiers:
        n += tier
    return n
