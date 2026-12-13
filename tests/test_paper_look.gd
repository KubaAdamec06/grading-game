extends GutTest
## The paper's look: the bundled handwriting font, printed and handwritten parts of a row,
## the grade circle and margin spots (no boxes), and the answer key's printed header.

const MAIN_SCENE := preload("res://scenes/main.tscn")


func _marking(quiz: bool) -> Node3D:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	var desk: DeskState = main.desk_state()
	main.interact(DeskState.Target.UNGRADED_PILE)
	if quiz:
		TestHelpers.grade_perfectly(desk)
		main.interact(DeskState.Target.GRADED_PILE)
		main.interact(DeskState.Target.UNGRADED_PILE)
		desk.keys.take(desk.held_paper.key_id, true)
	main.start_marking()
	return main


func _panel(main: Node3D) -> PaperPanel:
	return main.find_children("*", "PaperPanel", true, false)[0]


func test_the_handwriting_font_is_bundled_with_its_licence() -> void:
	assert_true(ResourceLoader.exists(PaperFonts.HANDWRITING_PATH))
	assert_true(FileAccess.file_exists("res://assets/fonts/OFL.txt"))
	assert_ne(PaperFonts.handwriting(), ThemeDB.fallback_font)


func test_answers_are_handwritten_and_questions_printed() -> void:
	var main := _marking(false)
	var panel := _panel(main)
	await wait_process_frames(2)
	var answer: Label = panel.get(&"_answer_labels")[0]
	var paper: StudentTest = main.desk_state().held_paper
	assert_eq(answer.text, paper.questions[0].student_answer)
	assert_eq(answer.get_theme_font("font"), PaperFonts.handwriting())
	var row: Control = answer.get_parent()
	var prompt: Label = row.get_child(0)
	assert_eq(prompt.text, TextFormat.prompt_line(paper.questions[0], 0))
	assert_ne(prompt.get_theme_font("font"), PaperFonts.handwriting())


func test_no_boxes_marks_go_in_the_margin() -> void:
	var main := _marking(false)
	var panel := _panel(main)
	await wait_process_frames(2)
	assert_eq(panel.find_children("*", "Panel", true, false).size(), 0, "no grey boxes")
	assert_eq(panel.find_children("*", "GradeSpot", true, false).size(), 1)
	assert_eq(panel.mark_box_rect(0).size, PaperPanel.MARK_BOX_SIZE, "the same hit area as before")
	assert_eq(panel.grade_box_rect().size, PaperPanel.GRADE_BOX_SIZE)
	var ruled: RuledPaper = panel.find_children("*", "RuledPaper", true, false)[0]
	assert_eq(ruled.mark_spots.size(), main.desk_state().held_paper.questions.size())


func test_marks_still_land_where_they_are_drawn_on_the_tilted_sheet() -> void:
	var main := _marking(false)
	var panel := _panel(main)
	await wait_process_frames(2)
	for i in 2:
		assert_eq(panel.region_at(panel.mark_box_rect(i).get_center()), i)
	assert_eq(panel.region_at(panel.grade_box_rect().get_center()), InkStroke.GRADE_REGION)


func test_the_key_has_a_printed_header_but_the_no_key_note_does_not() -> void:
	var main := _marking(true)
	var panel := _panel(main)
	await wait_process_frames(2)
	var header: Control = panel.get(&"_key_header")
	assert_true(header.visible)
	var paper: StudentTest = main.desk_state().held_paper
	panel.show_paper(paper, Strings.KEY_NONE_OUT)
	assert_false(header.visible)


func test_the_sheets_stay_tilted_from_paper_to_paper() -> void:
	var main := _marking(false)
	var panel := _panel(main)
	await wait_process_frames(3)
	var stack: Control = panel.get(&"_stack")
	assert_almost_eq(stack.rotation, deg_to_rad(PaperPanel.PAPER_TILT_DEG), 0.0001)
	var tall := StudentTest.new(StudentTest.Kind.MATH, "Tall", "Ann")
	for i in 9:
		tall.questions.append(Question.new("%d + 1 =" % i, str(i + 1), str(i + 1)))
	panel.show_paper(tall)
	await wait_process_frames(3)
	assert_almost_eq(stack.rotation, deg_to_rad(PaperPanel.PAPER_TILT_DEG), 0.0001, "after a re-layout too")


func test_the_grade_can_be_drawn_anywhere_in_the_header() -> void:
	var main := _marking(false)
	var panel := _panel(main)
	await wait_process_frames(2)
	var circle: Rect2 = panel.grade_box_rect()
	var left_of_it := Vector2(circle.position.x - 80.0, circle.get_center().y)
	assert_eq(panel.region_at(left_of_it), InkStroke.GRADE_REGION)
