extends BaseTest


func test_matches_independent_reference_streams() -> void:
    # Expected values come from an arbitrary-precision Python implementation of the same
    # algorithm, so this checks int64 wraparound and the logical-shift masks.
    var r := SimRng.new(42, 3)
    var expected := [167319794, 1599489647, 1415779103, 1412393444, 1434527328]
    for i in expected.size():
        check_eq(r.next_u31(), expected[i], "seed 42 stream 3, draw %d" % i)
    var r2 := SimRng.new(-1, 0)
    var expected2 := [516187659, 655272339, 2132394964]
    for i in expected2.size():
        check_eq(r2.next_u31(), expected2[i], "seed -1 stream 0, draw %d" % i)


func test_reproducible_and_independent_streams() -> void:
    var a := SimRng.new(7, 2)
    var b := SimRng.new(7, 2)
    for i in 100:
        check_eq(a.next_u31(), b.next_u31(), "same seed and stream, draw %d" % i)
    var c := SimRng.new(7, 3)
    var d := SimRng.new(8, 2)
    var base := SimRng.new(7, 2)
    var same_c := 0
    var same_d := 0
    for i in 100:
        var v := base.next_u31()
        if c.next_u31() == v:
            same_c += 1
        if d.next_u31() == v:
            same_d += 1
    check(same_c < 3, "a different stream gives a different sequence (%d matches)" % same_c)
    check(same_d < 3, "a different seed gives a different sequence (%d matches)" % same_d)


func test_ranges() -> void:
    var r := SimRng.new(1, 0)
    for i in 5000:
        var u := r.next_u31()
        check(u >= 0 and u < 2147483648, "u31 in range")
        var f := r.next_float()
        check(f >= 0.0 and f < 1.0, "float in [0, 1)")
        var g := r.range_f(22.0, 38.0)
        check(g >= 22.0 and g < 38.0, "range_f in [22, 38)")


func test_distribution_is_roughly_uniform() -> void:
    var r := SimRng.new(123, 5)
    var bins := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    var n := 20000
    for i in n:
        bins[int(r.next_float() * 10.0)] += 1
    for b in 10:
        check(absi(bins[b] - n / 10) < 220, "bin %d holds %d of %d" % [b, bins[b], n])
