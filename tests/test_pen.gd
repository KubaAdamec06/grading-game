extends GutTest
## The pen seen on the paper: it follows the mouse, sits on the line while writing, lifts in
## between, and shows its ink.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const STEP: float = 1.0 / 60.0


func test_the_pen_glides_after_the_mouse() -> void:
	var pen := PenMotion.new(Vector2.ZERO)
	pen.follow(Vector2(100, 0), false, STEP)
	assert_between(pen.tip.x, 1.0, 99.0, "on its way, not there at once")
	for i in 60:
		pen.follow(Vector2(100, 0), false, STEP)
	assert_almost_eq(pen.tip.x, 100.0, 0.5, "catches up within a second")
	assert_eq(pen.lift, 1.0, "lifted while not writing")


func test_the_glide_does_not_depend_on_the_frame_rate() -> void:
	var fast := PenMotion.new()
	var slow := PenMotion.new()
	for i in 4:
		fast.follow(Vector2(100, 50), false, STEP)
	slow.follow(Vector2(100, 50), false, STEP * 4.0)
	assert_almost_eq(fast.tip.x, slow.tip.x, 0.01)
	assert_almost_eq(fast.tip.y, slow.tip.y, 0.01)


func test_writing_puts_the_nib_on_the_line() -> void:
	var pen := PenMotion.new()
	pen.follow(Vector2(40, 30), true, STEP)
	assert_eq(pen.tip, Vector2(40, 30))
	assert_lt(pen.lift, 1.0, "pressing down")
	for i in 10:
		pen.follow(Vector2(40, 30), true, STEP)
	assert_eq(pen.lift, 0.0, "on the paper")
	pen.follow(Vector2(40, 30), false, STEP)
	assert_gt(pen.lift, 0.0, "lifts off after the stroke")
	pen.follow(Vector2(90, 90), false, -1.0)
	assert_eq(pen.tip, Vector2(40, 30), "no going back in time")


func test_the_pen_draws_on_the_paper() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.interact(DeskState.Target.UNGRADED_PILE)
	main.start_marking()
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	await wait_process_frames(2)
	var box: Rect2 = panel.mark_box_rect(0)
	panel.begin_stroke(box.position + Vector2(5, 5))
	panel.draw_to(box.get_center())
	await wait_process_frames(1)
	assert_eq(panel.pen_tip(), box.get_center(), "nib on the end of the line")
	panel.end_stroke()
	var away: Vector2 = panel.pen_target()
	assert_ne(away, box.get_center(), "off to the mouse or aside")
	for i in 60:
		panel.move_pen(STEP)
	assert_eq(panel.pen_lift(), 1.0, "lifted again")
	assert_almost_eq(panel.pen_tip().distance_to(away), 0.0, 1.0, "and there")
	assert_lt(panel.pen_ink(), 1.0, "the barrel shows the ink used")
	assert_almost_eq(panel.pen_ink(), main.desk_state().pen.fraction(), 0.001)


func test_lift_stays_between_down_and_up() -> void:
	var pen := PenMotion.new()
	pen.follow(Vector2(5, 5), true, 100.0)
	assert_eq(pen.lift, 0.0)
	pen.follow(Vector2(5, 5), false, 100.0)
	assert_eq(pen.lift, 1.0)
	assert_eq(pen.tip, Vector2(5, 5), "a huge step lands on the target")
	pen.follow(Vector2(50, 50), false, 0.0)
	assert_eq(pen.tip, Vector2(5, 5), "no time, no move")


func test_the_ink_window_stays_in_range() -> void:
	var sprite: PenSprite = autofree(PenSprite.new())
	sprite.ink = 2.0
	assert_eq(sprite.ink, 1.0)
	sprite.ink = -1.0
	assert_eq(sprite.ink, 0.0)
