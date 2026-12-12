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


func test_picking_up_and_putting_down_updates_piles_and_hand() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var left: PaperPile = main.get_node("Desk/UngradedPile")
	var right: PaperPile = main.get_node("Desk/GradedPile")
	var hand: HeldPaper = main.get_node("Player/Camera/HeldPaper")
	var text: Label3D = main.get_node("Player/Camera/HeldPaper/Text")
	assert_false(hand.visible)

	assert_eq(main.interact(DeskState.Target.UNGRADED_PILE), DeskState.Action.PICK_UP)
	assert_true(hand.visible)
	assert_eq(text.text, TextFormat.paper_body(main.desk_state().held_paper))
	assert_eq(right.visible_sheet_count(), 0)

	assert_eq(main.interact(DeskState.Target.UNGRADED_PILE), DeskState.Action.NONE, "one paper at a time")

	assert_eq(main.interact(DeskState.Target.GRADED_PILE), DeskState.Action.PUT_DOWN)
	assert_false(hand.visible)
	assert_eq(right.visible_sheet_count(), 1)
	assert_eq(left.visible_sheet_count(),
		PileState.visible_sheets(Config.PILE_SIZE - 1, Config.PILE_SIZE, Config.PILE_MAX_VISIBLE_SHEETS))


func test_crosshair_finds_the_piles() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var camera: Camera3D = main.get_node("Player/Camera")
	var left: Node3D = main.get_node("Desk/UngradedTarget")
	var right: Node3D = main.get_node("Desk/GradedTarget")
	await wait_physics_frames(2)
	camera.look_at(left.global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.UNGRADED_PILE)
	camera.look_at(right.global_position)
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.GRADED_PILE)
	camera.look_at(camera.global_position + Vector3(0, 1, -1))
	await wait_physics_frames(2)
	assert_eq(main.get("_looked_at"), DeskState.Target.NONE)
