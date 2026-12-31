extends GutTest

func test_road_straight_is_on_road() -> void:
	assert_true(RoadBuilder.is_on_road(Vector3(0, 0, 200)), "straight at z=200")
	assert_true(RoadBuilder.is_on_road(Vector3(-300, 0, 0)), "straight at x=-300")

func test_infield_is_off_road() -> void:
	assert_false(RoadBuilder.is_on_road(Vector3(0, 0, 0)), "infield centre")
	assert_false(RoadBuilder.is_on_road(Vector3(100, 0, 100)), "infield")

func test_corner_arc_is_on_road() -> void:
	assert_true(RoadBuilder.is_on_road(Vector3(260, 0, 160 + 40)), "corner arc point")
