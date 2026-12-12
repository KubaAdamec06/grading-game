extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")


func test_pixel_scale_is_whole_and_keeps_about_240_rows() -> void:
	assert_eq(PixelView.pixel_scale_for(Vector2i(1280, 720)), 3)
	assert_eq(PixelView.pixel_scale_for(Vector2i(1920, 1080)), 4)
	assert_eq(PixelView.pixel_scale_for(Vector2i(2560, 1440)), 6)
	assert_eq(PixelView.pixel_scale_for(Vector2i(100, 50)), 1, "never zero")


func test_low_res_size() -> void:
	assert_eq(PixelView.low_res_size(Vector2i(1280, 720), 3), Vector2i(427, 240))
	assert_eq(PixelView.low_res_size(Vector2i(1920, 1080), 4), Vector2i(480, 270))
	assert_eq(PixelView.low_res_size(Vector2i(1, 1), 3), Vector2i(1, 1), "never zero")


func test_world_is_drawn_small_and_follows_the_player() -> void:
	var main: Node3D = add_child_autofree(MAIN_SCENE.instantiate())
	var view: PixelView = main.get_node("PixelView")
	var source: Camera3D = main.get_node("Player/Camera")
	var window_size: Vector2i = main.get_window().size
	assert_eq(view.render_size(), PixelView.low_res_size(window_size, PixelView.pixel_scale_for(window_size)))
	assert_true(main.get_viewport().disable_3d, "only the small view draws the world")
	main.get_node("Player").rotation.y = 0.8
	await wait_process_frames(2)
	assert_almost_eq(view.view_camera().global_position, source.global_position, Vector3.ONE * 0.001)
	assert_almost_eq(view.view_camera().global_basis.z, source.global_basis.z, Vector3.ONE * 0.001)
	assert_eq(view.view_camera().fov, source.fov)


func test_main_viewport_draws_3d_again_when_gone() -> void:
	var main: Node3D = MAIN_SCENE.instantiate()
	add_child(main)
	main.free()
	assert_false(get_viewport().disable_3d)
