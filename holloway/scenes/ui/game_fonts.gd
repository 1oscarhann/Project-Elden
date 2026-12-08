class_name GameFonts
## The game's two pixel fonts (art pass 2). Godot's default (smooth Open
## Sans) is never used: the project theme's default font is DISPLAY, and
## ThemeDB.fallback_font is set to it at startup (Settings), so anything that
## asks for "a font" gets a pixel one.
##
##  - DISPLAY, Pixelify Sans (the cover's font): the title, menus, credits,
##    pause, settings, signs, debug overlays.
##  - TEXT, VT323 (a terminal font): the bottom text (both voices), the
##    checklist, the content card, the brightness screen.
##
## Both are imported with antialiasing, hinting and subpixel positioning off,
## and no system fallback. Sizes are picked so the glyphs come out even at
## 640x360 (read off the outlines with fontTools, checked in renders):
##  - Pixelify Sans: its pixel grid is 1000/11 units (its B runs 60..151..241
##    ..433..525), so 11 px = 1 game pixel per font pixel, 22 = 2. Any other
##    size rounds some rows to 2 px and some to 1 (uneven stems).
##    Its B (open at the middle-left, corners cut) and its 5 look like a G and
##    an S at 11 px: that's the typeface, not the rendering.
##  - VT323: 20 or 25. Its metrics land on whole pixels there (advance 400
##    units: 8 / 10 px; ascent 800: 16 / 20 px). 25 is its native size; below
##    20 the m and w fall apart.

const DISPLAY_PATH := "res://fonts/PixelifySans.ttf"
const TEXT_PATH := "res://fonts/VT323-Regular.ttf"
const DISPLAY_SIZE := 11
const DISPLAY_BIG := 22
const DISPLAY_HUGE := 44
const TEXT_SIZE := 20
const TEXT_LARGE := 25


static func display() -> Font:
	return load(DISPLAY_PATH)


static func text() -> Font:
	return load(TEXT_PATH)


## A Control in the terminal font at `size`.
static func use_text(c: Control, size := TEXT_SIZE) -> void:
	c.add_theme_font_override("font", text())
	c.add_theme_font_size_override("font_size", size)
	if c is RichTextLabel:
		for k in ["normal_font", "bold_font", "italics_font", "mono_font"]:
			c.add_theme_font_override(k, text())
		for k in ["normal_font_size", "bold_font_size", "italics_font_size", "mono_font_size"]:
			c.add_theme_font_size_override(k, size)


## A Control in the display font at `size`.
static func use_display(c: Control, size := DISPLAY_SIZE) -> void:
	c.add_theme_font_override("font", display())
	c.add_theme_font_size_override("font_size", size)
	if c is RichTextLabel:
		for k in ["normal_font", "bold_font", "italics_font", "mono_font"]:
			c.add_theme_font_override(k, display())
		for k in ["normal_font_size", "bold_font_size", "italics_font_size", "mono_font_size"]:
			c.add_theme_font_size_override(k, size)
