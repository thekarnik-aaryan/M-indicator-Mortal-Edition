class_name Timeline
extends RefCounted
## Closed-form speed and stopping-distance profile for one segment.
## All functions are pure. Speeds are for the tick that STARTS at the given
## index; distance per tick is speed / tick_rate.
##
## Braking is linear in speed over the last brake_ticks ticks:
## speed(k) = v * (segment_ticks - k) / brake_ticks, so it reaches 0 at
## segment_ticks. Distances are exact sums of that discrete profile, so the
## integrated simulation and these closed forms agree to float precision.


const FAST_LOCAL_STOP_STATIONS := [0, 4, 8] # Churchgate, Mumbai Central, Dadar


static func segment_speed(t: Tuning, seg: int, service: int = SimTypes.Service.SLOW_LOCAL) -> float:
    # `seg` is the current progression step (0-based). The table values are
    # per-step speed increments in m/s, accumulated on the existing base speed.
    # Fast Local still gains a step when it passes a station without stopping.
    var increments: Array[float] = t.fast_speed_increments_mps if service == SimTypes.Service.FAST_LOCAL else t.slow_speed_increments_mps
    var speed := t.base_speed
    var steps := clampi(seg + 1, 0, increments.size())
    for i in range(steps):
        speed += increments[i]
    return speed


## Station index 0 is the origin. Fast Local only stops at 0, 4 and 8 on this route.
static func station_is_stop(service: int, station_index: int) -> bool:
    if service == SimTypes.Service.FAST_LOCAL:
        return station_index in FAST_LOCAL_STOP_STATIONS
    return true


## Segment `seg` runs from station seg to station seg + 1.
static func segment_stops_at_end(service: int, seg: int) -> bool:
    return station_is_stop(service, seg + 1)


## Full distance covered during a 30-second segment when the train does not brake.
static func segment_distance(t: Tuning, v: float) -> float:
    return v * float(t.segment_ticks) / float(t.tick_rate)


## Begin showing the platform this many metres before a non-stop station.
static func pass_platform_appear_tick(t: Tuning, v: float) -> int:
    var ticks_ahead := ceili(t.platform_ahead_m * float(t.tick_rate) / maxf(v, 0.001))
    return maxi(0, t.segment_ticks - ticks_ahead)


static func brake_start_tick(t: Tuning) -> int:
    return t.segment_ticks - t.brake_ticks


## Total distance covered while braking: v * N * (N + 1) / (2 * N * R).
static func brake_distance(t: Tuning, v: float) -> float:
    return v * float(t.brake_ticks + 1) / (2.0 * float(t.tick_rate))


## Distance still to travel from the START of tick run_tick until the stop.
static func remaining_distance(t: Tuning, v: float, run_tick: int) -> float:
    if run_tick >= t.segment_ticks:
        return 0.0
    var bs := brake_start_tick(t)
    if run_tick <= bs:
        return float(bs - run_tick) * v / float(t.tick_rate) + brake_distance(t, v)
    var m := float(t.segment_ticks - run_tick)
    return v * m * (m + 1.0) / (2.0 * float(t.brake_ticks) * float(t.tick_rate))


## First run tick at which ARRIVING begins: the last tick whose remaining
## distance is still >= platform_ahead_m (floor, so the platform never appears
## closer than planned). Differs from the spec's continuous 28.5 - 71/v by at
## most one tick because the discrete brake distance is 1.5083 v, not 1.5 v.
static func arrival_tick(t: Tuning, v: float) -> int:
    var steady_m := t.platform_ahead_m - brake_distance(t, v)
    return floori(float(brake_start_tick(t)) - steady_m * float(t.tick_rate) / v)


static func speed_at_run_tick(t: Tuning, v: float, run_tick: int, stop_at_end: bool = true) -> float:
    if not stop_at_end:
        return v
    if run_tick < brake_start_tick(t):
        return v
    if run_tick >= t.segment_ticks:
        return 0.0
    return v * float(t.segment_ticks - run_tick) / float(t.brake_ticks)


## Speed during DEPARTING tick number depart_tick (0-based), capped at v.
static func departure_speed(t: Tuning, v: float, depart_tick: int) -> float:
    return minf(v, t.departure_accel * float(depart_tick + 1) / float(t.tick_rate))


## Platform centre z at the START of tick run_tick while ARRIVING.
static func platform_z_arriving(t: Tuning, v: float, run_tick: int) -> float:
    return t.platform_stop_z - remaining_distance(t, v, run_tick)
