class_name PaperFonts
extends RefCounted
## The fonts on the paper: the students' handwriting (a bundled OFL font, see
## assets/fonts/OFL.txt) and the printed questions (the engine's default font, which the
## labels use too; a little bolder for titles).

const HANDWRITING_PATH: String = "res://assets/fonts/PatrickHand-Regular.ttf"
const TITLE_EMBOLDEN: float = 0.6

static var _handwriting: Font
static var _title: Font


## The students' handwriting (falls back to the default font if the file is missing).
static func handwriting() -> Font:
	if _handwriting == null:
		if ResourceLoader.exists(HANDWRITING_PATH):
			_handwriting = load(HANDWRITING_PATH)
		else:
			_handwriting = ThemeDB.fallback_font
	return _handwriting


## A printed title: the default font, emboldened.
static func title() -> Font:
	if _title == null:
		var bold := FontVariation.new()
		bold.base_font = ThemeDB.fallback_font
		bold.variation_embolden = TITLE_EMBOLDEN
		_title = bold
	return _title
