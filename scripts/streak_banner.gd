class_name StreakBanner
extends Label
## "5 IN A ROW! ..." popping up over the class when a streak of perfect tests reaches one of
## Config.STREAK_MILESTONES, then drifting up and fading. Frees itself.

const FONT_SIZE: int = 46
const OUTLINE_SIZE: int = 12
const GOLD := Color(1.0, 0.86, 0.35)
const INK := Color(0.16, 0.09, 0.05)
const TOP_SHARE: float = 0.2
const TILT_DEG: float = -2.5
const POP_FROM: float = 0.3
const POP_SECONDS: float = 0.4
const FADE_SECONDS: float = 0.5
const RISE: float = 40.0


func _init(words: String) -> void:
	text = words
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_override("font", PaperFonts.handwriting())
	add_theme_font_size_override("font_size", FONT_SIZE)
	add_theme_color_override("font_color", GOLD)
	add_theme_color_override("font_outline_color", INK)
	add_theme_constant_override("outline_size", OUTLINE_SIZE)


func _ready() -> void:
	size = get_combined_minimum_size()
	var screen: Vector2 = get_viewport_rect().size
	position = Vector2((screen.x - size.x) * 0.5, screen.y * TOP_SHARE)
	pivot_offset = size * 0.5
	rotation_degrees = TILT_DEG
	scale = Vector2.ONE * POP_FROM
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, POP_SECONDS) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(Config.STREAK_BANNER_SECONDS)
	tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	tween.parallel().tween_property(self, "position:y", position.y - RISE, FADE_SECONDS)
	tween.tween_callback(queue_free)
