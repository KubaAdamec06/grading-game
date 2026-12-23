extends GutTest
## Knowledge upgrades (milestone 36): help per subject, like Quick Maffs for math.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const HELP := {
	StudentTest.Kind.SPELLING: Upgrades.Category.SPELLING_HELP,
	StudentTest.Kind.CAPITALS: Upgrades.Category.GEOGRAPHY_HELP,
	StudentTest.Kind.MATCHING: Upgrades.Category.MATCHING_HELP,
}


func test_each_subject_goes_flash_then_highlight_then_answer() -> void:
	for kind in HELP:
		var upgrades := Upgrades.new()
		var expected: Array[Upgrades.Hint] = [Upgrades.Hint.NONE, Upgrades.Hint.FLASH,
			Upgrades.Hint.HIGHLIGHT, Upgrades.Hint.ANSWER]
		for level in expected.size():
			assert_eq(upgrades.hint_for(kind), expected[level], "kind %d level %d" % [kind, level])
			upgrades.buy(HELP[kind])
		assert_eq(Upgrades.prices(HELP[kind]).size(), 3)


func test_a_subject_helper_helps_only_its_own_subject() -> void:
	var upgrades := Upgrades.new()
	for i in 3:
		upgrades.buy(Upgrades.Category.SPELLING_HELP)
	assert_eq(upgrades.hint_for(StudentTest.Kind.SPELLING), Upgrades.Hint.ANSWER)
	for kind in [StudentTest.Kind.MATH, StudentTest.Kind.QUIZ, StudentTest.Kind.CAPITALS,
			StudentTest.Kind.MATCHING, StudentTest.Kind.TRUE_FALSE]:
		assert_eq(upgrades.hint_for(kind), Upgrades.Hint.NONE, "kind %d" % kind)


func test_the_punch_card_highlights_true_false_and_the_see_through_key_shows_more() -> void:
	var upgrades := Upgrades.new()
	assert_eq(Upgrades.prices(Upgrades.Category.TRUE_FALSE_HELP).size(), 1, "one tier")
	upgrades.buy(Upgrades.Category.TRUE_FALSE_HELP)
	assert_eq(upgrades.hint_for(StudentTest.Kind.TRUE_FALSE), Upgrades.Hint.HIGHLIGHT)
	assert_eq(upgrades.hint_for(StudentTest.Kind.QUIZ), Upgrades.Hint.NONE, "not for multiple choice")
	while upgrades.buy(Upgrades.Category.KEYS):
		pass
	assert_eq(upgrades.hint_for(StudentTest.Kind.TRUE_FALSE), Upgrades.Hint.ANSWER)


func test_the_shop_has_a_knowledge_section_with_every_helper() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.start_game()
	main.desk_state().points = 1000
	main.open_shop()
	var shop: ShopPanel = main.find_children("*", "ShopPanel", true, false)[0]
	var texts: Array[String] = []
	for label in shop.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	assert_true(texts.has(Strings.SHOP_KNOWLEDGE_TITLE))
	for category in Upgrades.KNOWLEDGE:
		assert_true(shop.is_buy_enabled(category), "can buy %d" % category)
	shop.press_buy(Upgrades.Category.GEOGRAPHY_HELP)
	assert_eq(main.desk_state().upgrades.level(Upgrades.Category.GEOGRAPHY_HELP), 1)


func test_the_dictionary_and_the_globe_go_on_the_desk() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	var props: KnowledgeProps = main.get_node("Desk/KnowledgeProps")
	assert_false(props.dictionary.visible)
	assert_false(props.globe.visible)
	desk.points = 100000
	for i in Config.SPELLING_DESK_DICTIONARY_LEVEL:
		desk.buy_upgrade(Upgrades.Category.SPELLING_HELP)
	main.call("_refresh")
	assert_true(props.dictionary.visible)
	assert_false(props.globe.visible)
	for i in Config.GEOGRAPHY_DESK_GLOBE_LEVEL:
		desk.buy_upgrade(Upgrades.Category.GEOGRAPHY_HELP)
	main.call("_refresh")
	assert_true(props.globe.visible)


func _hold_kind(main: Node3D, kind: StudentTest.Kind) -> StudentTest:
	var desk: DeskState = main.desk_state()
	main.interact(DeskState.Target.UNGRADED_PILE)
	var index: int = 0
	var gen := TestGenerator.new(7, Config.PILE_SIZE)
	while TestGenerator.kind_for_index(index, Config.PILE_SIZE) != kind \
			or gen.generate(index).correct_count() == gen.generate(index).questions.size():
		index += 1
	desk.held_paper = gen.generate(index)
	main.start_marking()
	return desk.held_paper


func test_wrong_matching_lines_turn_red_and_show_their_partner() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	desk.points = 100000
	for i in 3:
		desk.buy_upgrade(Upgrades.Category.MATCHING_HELP)
	var paper: StudentTest = _hold_kind(main, StudentTest.Kind.MATCHING)
	await wait_process_frames(2)
	var lines: MatchLines = main.get_node("HUD/PaperPanel").get("_match_lines")
	assert_eq(lines.hint, Upgrades.Hint.ANSWER)
	var wrong: int = 0
	for line in lines.lines:
		if line[2]:
			wrong += 1
			assert_eq(lines.color_of(line), MatchLines.HINT_COLOR)
			assert_ne(line[3], line[1], "the partner is another word")
		else:
			assert_eq(lines.color_of(line), lines.color)
	assert_eq(wrong, paper.questions.size() - paper.correct_count())


func test_without_the_matching_help_lines_stay_plain() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	_hold_kind(main, StudentTest.Kind.MATCHING)
	await wait_process_frames(2)
	var lines: MatchLines = main.get_node("HUD/PaperPanel").get("_match_lines")
	for line in lines.lines:
		assert_eq(lines.color_of(line), lines.color)


func test_a_flash_on_matching_lines_fades() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	main.desk_state().points = 100000
	main.desk_state().buy_upgrade(Upgrades.Category.MATCHING_HELP)
	_hold_kind(main, StudentTest.Kind.MATCHING)
	var lines: MatchLines = main.get_node("HUD/PaperPanel").get("_match_lines")
	assert_eq(lines.hint, Upgrades.Hint.FLASH)
	assert_eq(lines.flash, 1.0)
	await wait_seconds(Config.QUICK_MAFFS_FLASH_SECONDS + 0.2)
	assert_eq(lines.flash, 0.0)


func test_a_wrong_spelling_is_highlighted_on_the_paper() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var desk: DeskState = main.desk_state()
	desk.points = 100000
	desk.buy_upgrade(Upgrades.Category.SPELLING_HELP)
	desk.buy_upgrade(Upgrades.Category.SPELLING_HELP)
	var paper: StudentTest = _hold_kind(main, StudentTest.Kind.SPELLING)
	await wait_process_frames(2)
	var panel: PaperPanel = main.get_node("HUD/PaperPanel")
	for i in paper.questions.size():
		var red: bool = panel.answer_color(i) == PaperPanel.HINT_COLOR
		assert_eq(red, not paper.questions[i].is_student_correct(), "answer %d" % i)


func test_every_category_has_a_name_and_no_knowledge_tier_outruns_its_hints() -> void:
	assert_eq(Strings.UPGRADE_CATEGORY_NAMES.size(), Upgrades.Category.size())
	assert_gt(Upgrades.STAMP_ITEMS, Upgrades.Category.size())
	for category in [Upgrades.Category.SPELLING_HELP, Upgrades.Category.GEOGRAPHY_HELP,
			Upgrades.Category.MATCHING_HELP]:
		assert_lt(Upgrades.prices(category).size(), Upgrades.KNOWLEDGE_HINTS.size())
		assert_eq(Upgrades.names(category).size(), Upgrades.prices(category).size())
		assert_eq(Upgrades.descriptions(category).size(), Upgrades.prices(category).size())


func test_history_biology_and_geography_help_their_own_quizzes() -> void:
	var expected: Array[Upgrades.Hint] = [Upgrades.Hint.NONE, Upgrades.Hint.FLASH,
		Upgrades.Hint.HIGHLIGHT, Upgrades.Hint.ANSWER]
	for subject in Upgrades.QUIZ_SUBJECT_HELP.size():
		var upgrades := Upgrades.new()
		var help: Upgrades.Category = Upgrades.QUIZ_SUBJECT_HELP[subject]
		for level in expected.size():
			assert_eq(upgrades.hint_for(StudentTest.Kind.QUIZ, -1, subject), expected[level],
				"%s level %d" % [Strings.QUIZ_SUBJECTS[subject], level])
			for other in Upgrades.QUIZ_SUBJECT_HELP.size():
				if other != subject:
					assert_eq(upgrades.hint_for(StudentTest.Kind.QUIZ, -1, other), Upgrades.Hint.NONE,
						"%s doesn't help %s" % [Strings.QUIZ_SUBJECTS[subject], Strings.QUIZ_SUBJECTS[other]])
			upgrades.buy(help)
	var upgrades := Upgrades.new()
	upgrades.buy(Upgrades.Category.HISTORY_HELP)
	while upgrades.buy(Upgrades.Category.KEYS):
		pass
	assert_eq(upgrades.hint_for(StudentTest.Kind.QUIZ, -1, 1), Upgrades.Hint.ANSWER, "the see-through key still wins")
	assert_eq(Upgrades.QUIZ_SUBJECT_HELP[0], Upgrades.Category.GEOGRAPHY_HELP, "the atlas helps geography quizzes too")


func test_the_held_quiz_gets_its_subjects_help() -> void:
	var desk := DeskState.new(4, 200)
	desk.points = 100000
	for index in 200:
		var paper: StudentTest = desk.generator.generate(index)
		if paper.kind == StudentTest.Kind.QUIZ and paper.key_id == 2:
			desk.held_paper = paper
			break
	assert_eq(desk.held_paper.key_id, 2, "found a biology quiz")
	assert_eq(desk.marking_hint(), Upgrades.Hint.NONE)
	assert_true(desk.buy_upgrade(Upgrades.Category.BIOLOGY_HELP))
	assert_eq(desk.marking_hint(), Upgrades.Hint.FLASH)


func test_a_save_from_before_history_and_biology_help_still_loads() -> void:
	var upgrades := Upgrades.new()
	upgrades.buy(Upgrades.Category.SPELLING_HELP)
	var data: Dictionary = upgrades.save_state()
	var old_levels: Array = data["levels"].slice(0, Upgrades.Category.HISTORY_HELP)
	data["levels"] = old_levels
	var loaded := Upgrades.new()
	var reader := SaveReader.new()
	loaded.load_state(data, reader)
	assert_true(reader.ok, "loads")
	assert_eq(loaded.level(Upgrades.Category.SPELLING_HELP), 1)
	assert_eq(loaded.level(Upgrades.Category.HISTORY_HELP), 0)
	assert_eq(loaded.level(Upgrades.Category.BIOLOGY_HELP), 0)
