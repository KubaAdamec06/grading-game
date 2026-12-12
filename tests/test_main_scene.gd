extends GutTest
## Smoke test: the desk scene loads and both piles show the right number of sheets.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_scene_starts_with_full_left_pile_and_empty_right_pile() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var left: PaperPile = main.get_node("Desk/UngradedPile")
	var right: PaperPile = main.get_node("Desk/GradedPile")
	assert_eq(left.visible_sheet_count(), Config.PILE_MAX_VISIBLE_SHEETS)
	assert_eq(right.visible_sheet_count(), 0)


func test_left_pile_is_left_of_right_pile() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var left: Node3D = main.get_node("Desk/UngradedPile")
	var right: Node3D = main.get_node("Desk/GradedPile")
	assert_lt(left.global_position.x, right.global_position.x)


func test_pile_shrinks_and_grows_with_count() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var left: PaperPile = main.get_node("Desk/UngradedPile")
	left.set_count(1, Config.PILE_SIZE)
	assert_eq(left.visible_sheet_count(), 1)
	left.set_count(Config.PILE_SIZE, Config.PILE_SIZE)
	assert_eq(left.visible_sheet_count(), Config.PILE_MAX_VISIBLE_SHEETS)
	left.set_count(0, Config.PILE_SIZE)
	assert_eq(left.visible_sheet_count(), 0)
