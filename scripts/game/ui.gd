class_name Ui
extends RefCounted
## Shared look of all menus: paper, ink, and the orange of the seed.

const FONT := preload("res://assets/fonts/PixelifySans.ttf")
const BOLD := preload("res://assets/fonts/PixelifySansBold.ttf")
const INK := Color(0.10, 0.09, 0.08)
const PAPER := Color(0.99, 0.96, 0.88)
const ORANGE := Color(1.0, 0.62, 0.22)
const RUST := Color(0.70, 0.32, 0.08)
## Every language the game speaks, the way its speakers write it. The texts are in assets/lang,
## see tools/update_languages.py for how to add one.
const LANGUAGES := {"en": "English", "de": "Deutsch", "es": "Español", "fr": "Français", "nl": "Nederlands", "ro": "Română"}


## The language that is on right now: what he picked, or what his computer speaks.
static func language() -> String:
	var picked := str(Save.read("game", "language"))
	if LANGUAGES.has(picked):
		return picked
	var here := OS.get_locale_language()
	return here if LANGUAGES.has(here) else "en"


## A text in the language of the player. For places that cannot call tr().
static func words(text: String) -> String:
	return TranslationServer.translate(text)


## The biggest letters, up to `size`, with which a text still fits. Some languages need more room.
static func fit(font: Font, text: String, size: int, wide: float) -> int:
	var now := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return size if now <= wide else maxi(int(size * wide / now), 8)


## 754.3 seconds is 12:34.3
static func clock(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds / 60.0), fmod(seconds, 60.0)]


static func bold() -> Font:
	return BOLD


static func box(fill: Color, border: Color, width := 4, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.content_margin_left = pad * 1.6
	s.content_margin_right = pad * 1.6
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	s.anti_aliasing = false
	return s


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = 28
	for kind in ["Button", "OptionButton"]:
		t.set_font("font", kind, bold())
		t.set_font_size("font_size", kind, 32)
		t.set_color("font_color", kind, INK)
		t.set_color("font_hover_color", kind, INK)
		t.set_color("font_focus_color", kind, INK)
		t.set_color("font_hover_pressed_color", kind, INK)
		t.set_color("font_pressed_color", kind, PAPER)
		t.set_color("font_disabled_color", kind, Color(INK, 0.35))
		t.set_stylebox("normal", kind, box(PAPER, INK))
		t.set_stylebox("hover", kind, box(ORANGE, INK))
		t.set_stylebox("focus", kind, box(Color(ORANGE, 0.0), ORANGE, 6))
		t.set_stylebox("pressed", kind, box(RUST, INK))
		t.set_stylebox("disabled", kind, box(Color(PAPER, 0.45), Color(INK, 0.5)))
	t.set_font("font", "LineEdit", bold())
	t.set_font_size("font_size", "LineEdit", 36)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", RUST)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.4))
	t.set_color("selection_color", "LineEdit", Color(ORANGE, 0.6))
	t.set_color("font_selected_color", "LineEdit", INK)
	t.set_stylebox("normal", "LineEdit", box(PAPER, INK))
	t.set_stylebox("focus", "LineEdit", box(Color(ORANGE, 0.0), ORANGE, 6))
	t.set_color("font_color", "Label", PAPER)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 9)
	t.set_stylebox("panel", "PanelContainer", box(Color(INK, 0.86), Color(PAPER, 0.9), 4, 22))
	var track := box(Color(0.32, 0.29, 0.26), PAPER, 3, 0)
	track.content_margin_top = 9
	track.content_margin_bottom = 9
	t.set_stylebox("slider", "HSlider", track)
	var fill := box(ORANGE, PAPER, 3, 0)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ORANGE.lightened(0.25), PAPER, 3, 0))
	var knob := _square(22, PAPER, INK)
	t.set_icon("grabber", "HSlider", knob)
	t.set_icon("grabber_highlight", "HSlider", _square(26, ORANGE, INK))
	t.set_icon("grabber_disabled", "HSlider", knob)
	for kind in ["CheckButton", "CheckBox"]:
		t.set_color("font_color", kind, PAPER)
	return t


static func _square(size: int, fill: Color, border: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(border)
	img.fill_rect(Rect2i(4, 4, size - 8, size - 8), fill)
	return ImageTexture.create_from_image(img)
