extends "res://tests/test_case.gd"
## TOWN-V06 (Jared: "trees intersect houses"): the tree placement bounds check rejects any tree whose
## canopy footprint overlaps a building box, and keeps trees in open ground.

const D := preload("res://scripts/world/style_dressing.gd")


func test_tree_inside_house_is_rejected() -> void:
	var house := AABB(Vector3(0, 0, 0), Vector3(6, 7, 5))
	check(D.tree_hits_building(Vector3(3, 0, 2.5), 2.4, [house]), "tree in the middle of a house")


func test_canopy_overlapping_wall_is_rejected() -> void:
	var house := AABB(Vector3(0, 0, 0), Vector3(6, 7, 5))
	# trunk 1.5 m outside the wall, canopy radius 2.4: the leaves would go through the wall
	check(D.tree_hits_building(Vector3(7.5, 0, 2.5), 2.4, [house]), "canopy through the wall")


func test_tree_in_open_ground_is_kept() -> void:
	var house := AABB(Vector3(0, 0, 0), Vector3(6, 7, 5))
	check(not D.tree_hits_building(Vector3(10.0, 0, 2.5), 2.4, [house]), "4 m clear of the wall")
	check(not D.tree_hits_building(Vector3(3, 0, 2.5), 2.4, []), "no buildings")


func test_building_far_below_or_above_is_ignored() -> void:
	# a house down the slope whose roof is below the tree base cannot touch it
	var low := AABB(Vector3(0, -20, 0), Vector3(6, 7, 5))
	check(not D.tree_hits_building(Vector3(3, 0, 2.5), 2.4, [low]), "house far below the tree")
