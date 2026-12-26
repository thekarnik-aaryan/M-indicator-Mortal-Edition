class_name HazardGenerator
extends RefCounted
## Builds one segment's hazard schedule from (run seed, segment index) only, so it
## never depends on player behaviour. Raw spacing and type weights follow the
## prototype; SolvabilityValidator.repair() then makes the result survivable.


static func build(
    t: Tuning, run_seed: int, seg: int, service: int = SimTypes.Service.SLOW_LOCAL
) -> HazardSchedule:
    var rng := SimRng.new(run_seed, seg)
    var v := Timeline.segment_speed(t, seg, service)
    var stop_at_end := Timeline.segment_stops_at_end(service, seg)
    var d_arr := SolvabilityValidator.arrival_distance(t, v, stop_at_end)
    var sch := HazardSchedule.new()
    var pos := t.hazard_first_s
    for i in t.gen_max_hazards:
        var kind := _pick_kind(t, rng, seg)
        sch.add(kind, pos)
        var gap := rng.range_f(t.hazard_gap_min, t.hazard_gap_max) - t.hazard_gap_shrink_per_segment * float(seg)
        if kind == SimTypes.HazardKind.PASSING:
            gap += t.hazard_gap_after_passing_extra
        pos += gap
        if pos > d_arr:
            break
    SolvabilityValidator.repair(t, seg, sch, service)
    return sch


static func _pick_kind(t: Tuning, rng: SimRng, seg: int) -> int:
    var defs := HazardDef.defaults() if t.hazard_defs.is_empty() else t.hazard_defs
    var total := 0.0
    for d in defs:
        total += _weight(d, seg)
    var r := rng.next_float() * total
    var acc := 0.0
    var last_kind := defs[0].kind
    for d in defs:
        var w := _weight(d, seg)
        if w <= 0.0:
            continue
        acc += w
        last_kind = d.kind
        if r < acc:
            return d.kind
    return last_kind


static func _weight(d: HazardDef, seg: int) -> float:
    return d.weight_late if seg >= d.gate_segment else d.weight_early
