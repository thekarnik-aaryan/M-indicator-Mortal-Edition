extends BaseTest

const EnvironmentScript = preload("res://scripts/view/mumbai_environment.gd")

const EXPECTED_FROM := [
    "CHURCHGATE", "MARINE LINES", "CHARNI ROAD", "GRANT ROAD",
    "MUMBAI CENTRAL", "MAHALAXMI", "LOWER PAREL", "PRABHADEVI"
]
const EXPECTED_TO := [
    "MARINE LINES", "CHARNI ROAD", "GRANT ROAD", "MUMBAI CENTRAL",
    "MAHALAXMI", "LOWER PAREL", "PRABHADEVI", "DADAR"
]
const EXPECTED_STYLES := [
    "heritage", "coastal", "chawl", "market",
    "rail_yard", "racecourse", "mills", "dense_dadar"
]


func test_all_eight_inter_station_profiles_exist() -> void:
    for i in range(8):
        var profile: Dictionary = EnvironmentScript.profile_for_segment(i)
        check_eq(profile["from"], EXPECTED_FROM[i], "segment %d origin" % i)
        check_eq(profile["to"], EXPECTED_TO[i], "segment %d destination" % i)
        check_eq(profile["style"], EXPECTED_STYLES[i], "segment %d style" % i)
        check(String(profile["name"]).length() > 5, "segment %d has a district name" % i)
        check(profile["colors"].size() >= 3, "segment %d has a building palette" % i)


func test_profile_lookup_clamps_to_first_and_last_segment() -> void:
    var first: Dictionary = EnvironmentScript.profile_for_segment(-1)
    var last: Dictionary = EnvironmentScript.profile_for_segment(99)
    check_eq(first["from"], "CHURCHGATE", "negative index selects first profile")
    check_eq(last["to"], "DADAR", "large index selects final profile")


func test_profiles_are_distinct_and_cover_route() -> void:
    var used_styles: Dictionary = {}
    for i in range(8):
        var profile: Dictionary = EnvironmentScript.profile_for_segment(i)
        used_styles[String(profile["style"])] = true
    check_eq(used_styles.size(), 8, "each station pair has a distinct environment style")
