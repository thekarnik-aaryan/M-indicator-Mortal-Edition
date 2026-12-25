class_name HitMath
extends RefCounted
## Swept hazard-vs-player collision (spec Sec 4). Exact for any speed, step length
## or box shape: it cannot tunnel and it cannot miss a corner clip.
##
## Over one step the hazard centre z and the player's x and jump height all move
## linearly with the step fraction f in [0, 1]. The boxes overlap exactly when six
## strict linear inequalities hold at once (z within reach on both sides, x
## overlapping on both sides, y overlapping on both sides). Each inequality holds
## on one interval of f, so the boxes touch during the step iff the intersection
## of those intervals with [0, 1] is non-empty. (Testing only the ends of the z
## interval is NOT enough when both x and y constrain the player: their overlap
## intervals can intersect strictly inside the step while neither end satisfies both.)
##
## Frame: z grows toward the camera; the hazard moves +z; the player sits at z = 0.
## Touching (zero-width overlap) is not a hit.


## True if the hazard touches the player at any moment of one step.
## z_prev / z_now: hazard centre at the start / end of the step.
## px_*, py_*: player x and jump height (above the footboard) at the start / end.
static func swept_hit(
    z_prev: float, z_now: float, half_width: float,
    x0: float, x1: float, y0: float, y1: float,
    px_prev: float, px_now: float, py_prev: float, py_now: float,
    t: Tuning
) -> bool:
    var reach := half_width + t.player_half_z
    var hx := t.player_half_x
    var feet_prev := t.footboard_y + py_prev
    var feet_now := t.footboard_y + py_now
    var h := t.player_height
    var lo := 0.0
    var hi := 1.0
    # z: -reach < z(f) < reach
    lo = maxf(lo, _lower(z_prev + reach, z_now + reach))
    hi = minf(hi, _upper(z_prev + reach, z_now + reach))
    lo = maxf(lo, _lower(reach - z_prev, reach - z_now))
    hi = minf(hi, _upper(reach - z_prev, reach - z_now))
    # x: player's outer edge beyond x0 and inner edge short of x1
    lo = maxf(lo, _lower(px_prev + hx - x0, px_now + hx - x0))
    hi = minf(hi, _upper(px_prev + hx - x0, px_now + hx - x0))
    lo = maxf(lo, _lower(x1 - px_prev + hx, x1 - px_now + hx))
    hi = minf(hi, _upper(x1 - px_prev + hx, x1 - px_now + hx))
    # y: player's top above y0 and feet below y1
    lo = maxf(lo, _lower(feet_prev + h - y0, feet_now + h - y0))
    hi = minf(hi, _upper(feet_prev + h - y0, feet_now + h - y0))
    lo = maxf(lo, _lower(y1 - feet_prev, y1 - feet_now))
    hi = minf(hi, _upper(y1 - feet_prev, y1 - feet_now))
    # Strict inequalities give open ends, so a single point (lo == hi) is not a hit.
    return lo < hi


## For the linear function g(f) = g0 + (g1 - g0) * f, given by its values at the ends
## of the step: the lower bound of {f : g(f) > 0}. -INF if g is positive from f = 0,
## +INF if g is never positive. Working from the end values (not slope and intercept)
## keeps exact-touch cases exact: g1 == 0 yields a bound of exactly 1.
static func _lower(g0: float, g1: float) -> float:
    if g0 > 0.0:
        return -INF
    if g1 > 0.0:
        return g0 / (g0 - g1)
    return INF


## The matching upper bound of {f : g(f) > 0}: +INF if g stays positive to f = 1,
## -INF if g is never positive.
static func _upper(g0: float, g1: float) -> float:
    if g0 > 0.0:
        if g1 > 0.0:
            return INF
        return g0 / (g0 - g1)
    if g1 > 0.0:
        return INF
    return -INF
