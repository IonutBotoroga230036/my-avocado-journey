class_name MenuUi
extends CanvasLayer
## Main menu, pause menu, chapter list, settings and keys. One panel, several pages.

signal turned(page: String)
signal dressed(look: String)  ## he puts on another sticker
signal picked(what: String)  ## "new", "continue", "resume", "restart", "menu", "quit" or "chapter:2"

const QUALITY := ["Low", "Medium", "High"]

var home := "main"  ## page that Back returns to: "main" or "pause"
var _root: Control
var _page: Control
var _where := ""
var _from := ""  ## the page the list of languages was opened from
var _asking := ""  ## the next key he presses is for this
var _asked: Button
var _sets: Array[Button] = []  ## mouse and keyboard, only the keyboard


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = Ui.theme()
	add_child(_root)
	visible = false


func is_open() -> bool:
	return visible


func open(page: String) -> void:
	if page in ["main", "pause"]:
		home = page
	if page == "language" and _where != "language":
		_from = _where
	visible = true
	_where = page
	_asking = ""
	turned.emit(page)
	if _page:
		_page.queue_free()
	_page = null
	match page:
		"main": _show_main()
		"pause": _show_pause()
		"chapters": _show_chapters()
		"settings": _show_settings()
		"keys": _show_keys()
		"name": _show_name()
		"stickers": _show_stickers()
		"overripe": _show_overripe()
		"rooms": _show_rooms()
		"language": _show_languages()


func close() -> void:
	visible = false
	if _page:
		_page.queue_free()
		_page = null


## Esc or B: one step back. Returns false when there is nowhere to go back to.
func back() -> bool:
	if _where == "language" and _from != "":
		open(_from)
		return true
	if _where == "keys":
		open("settings")
		return true
	if _where in ["settings", "chapters", "name", "stickers", "overripe", "language", "rooms"]:
		open(home)
		return true
	return false


func _column(at_left: bool, width: float) -> VBoxContainer:
	var holder := MarginContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_theme_constant_override("margin_left", 96)
	holder.add_theme_constant_override("margin_right", 96)
	holder.add_theme_constant_override("margin_bottom", 70)
	holder.add_theme_constant_override("margin_top", 60)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(holder)
	_page = holder
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = width
	list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if at_left else Control.SIZE_SHRINK_CENTER
	list.size_flags_vertical = Control.SIZE_SHRINK_END if at_left else Control.SIZE_SHRINK_CENTER
	list.add_theme_constant_override("separation", 12)
	holder.add_child(list)
	return list


func _button(parent: Node, text: String, what: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func() -> void:
		Sfx.play("ui")
		what.call())
	b.focus_entered.connect(func() -> void: Sfx.play("ui", 0.25, 1.4))
	b.mouse_entered.connect(b.grab_focus)
	parent.add_child(b)
	return b


func _title(parent: Node, text: String, size := 64) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Ui.bold())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 18)
	parent.add_child(l)


func _say(what: String) -> Callable:
	return func() -> void: picked.emit(what)


func _focus_first(parent: Node) -> void:
	for c in parent.find_children("*", "BaseButton", true, false):
		if not (c as BaseButton).disabled:
			(c as BaseButton).grab_focus.call_deferred()
			return


func _show_main() -> void:
	var list := _column(true, 380)
	var chapter := int(Save.read("progress", "chapter"))
	if chapter > 0:
		_button(list, "Continue", _say("continue"))
	_button(list, "New game", func() -> void: open("name"))
	_button(list, "Chapters", func() -> void: open("chapters"))
	if OS.is_debug_build():
		_button(list, "Test rooms", func() -> void: open("rooms"))
	# Not before he has seen the garden. In test builds everything is open.
	_button(list, Story.OVER, func() -> void: open("overripe"), OS.is_debug_build() or int(Save.read("progress", "unlocked")) >= 3)
	_button(list, "Stickers", func() -> void: open("stickers"))
	_button(list, "Settings", func() -> void: open("settings"))
	_button(list, "Quit", _say("quit"))
	_language_button()
	_test_version()
	_focus_first(list)


## Above the globe: which version this is, and how to tell somebody what is wrong with it.
func _test_version() -> void:
	if not Playtest.is_on():
		return
	var l := Label.new()
	l.text = "%s %s   F9: %s" % [tr("Test version"), ProjectSettings.get_setting("application/config/version"), tr("write a note")]
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override("font_size", 20)
	l.modulate = Color(1, 1, 1, 0.75)
	var corner := MarginContainer.new()
	corner.set_anchors_preset(Control.PRESET_FULL_RECT)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.add_theme_constant_override("margin_bottom", 58)  # the globe is right under it
	_page.add_child(corner)
	corner.add_child(l)
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	l.size_flags_vertical = Control.SIZE_SHRINK_END


## In the corner, with a globe on it, for everybody who cannot read the rest of the menu.
func _language_button() -> void:
	var corner := MarginContainer.new()
	corner.set_anchors_preset(Control.PRESET_FULL_RECT)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(corner)
	var b := _button(corner, "      " + str(Ui.LANGUAGES[Ui.language()]), func() -> void: open("language"))
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_END
	b.draw.connect(func() -> void:
		var m := Vector2(34, b.size.y * 0.5)
		b.draw_arc(m, 14.0, 0, TAU, 32, Ui.INK, 3.5)
		b.draw_line(m - Vector2(14, 0), m + Vector2(14, 0), Ui.INK, 3)
		b.draw_line(m - Vector2(0, 14), m + Vector2(0, 14), Ui.INK, 3)
		b.draw_set_transform(m, 0.0, Vector2(0.48, 1.0))
		b.draw_arc(Vector2.ZERO, 14.0, 0, TAU, 32, Ui.INK, 4)
		b.draw_set_transform(Vector2.ZERO))


func _show_languages() -> void:
	var list := _column(_from != "settings" or home == "main", 420)
	_title(list, "Language", 52)
	var now: Button
	for code: String in Ui.LANGUAGES:
		var b := _button(list, Ui.LANGUAGES[code], func() -> void:
			Save.write("game", "language", code)
			open("language"))
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if code == Ui.language():
			now = b
	_button(list, "Back", back)
	if now:
		now.grab_focus.call_deferred()


## Every avocado gets a sticker. This one gets a name.
func _show_name() -> void:
	var list := _column(true, 460)
	_title(list, "What is he called?", 52)
	var preview := Control.new()
	preview.custom_minimum_size = Vector2(330, 220)
	list.add_child(preview)
	var edit := LineEdit.new()
	edit.max_length = Story.NAME_LENGTH
	edit.placeholder_text = tr("write a name")
	edit.text = str(Save.read("progress", "name"))
	edit.context_menu_enabled = false
	edit.select_all_on_focus = true
	list.add_child(edit)
	var shown := func() -> String: return edit.text.strip_edges() if edit.text.strip_edges() != "" else "Avocado"
	preview.draw.connect(func() -> void: Sticker.paint(preview, shown.call(), str(Save.read("progress", "sticker")), Vector2(330, 220)))
	edit.text_changed.connect(func(_t: String) -> void:
		preview.queue_redraw()
		Sfx.play("print", 0.5, randf_range(0.9, 1.1)))
	var start := func() -> void:
		Save.write("progress", "name", shown.call())
		Sfx.play("peel")
		picked.emit("new")
	edit.text_submitted.connect(func(_t: String) -> void: start.call())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	list.add_child(row)
	var go := _button(row, "Stick it on", start)
	_button(row, "Surprise me", func() -> void:
		var old := edit.text
		while edit.text == old:
			edit.text = Story.NAMES.pick_random()
		preview.queue_redraw())
	_button(row, "Back", back)
	if Input.get_connected_joypads().is_empty():
		edit.grab_focus.call_deferred()
	else:
		go.grab_focus.call_deferred()


## The album. What he has found he can wear, for the rest there is a hint.
func _show_stickers() -> void:
	var list := _column(true, 840)
	var have := Sticker.found()
	_title(list, tr("Stickers") + "  %d / %d" % [have.size(), Sticker.LOOKS.size()], 52)
	var panel := PanelContainer.new()
	list.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	panel.add_child(rows)
	var grid := GridContainer.new()
	grid.columns = 7  # all of them have to fit on one page, together with the hint below
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	rows.add_child(grid)
	var words := Label.new()
	words.custom_minimum_size = Vector2(760, 74)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_font_size_override("font_size", 26)
	rows.add_child(words)
	var now := [str(Save.read("progress", "sticker"))]
	var worn: Button
	for look: String in Sticker.LOOKS:
		var got := have.has(look)
		var b := Button.new()
		b.custom_minimum_size = Vector2(110, 76)
		b.draw.connect(func() -> void: _draw_look(b, look, got, now[0] == look))
		b.mouse_entered.connect(b.grab_focus)
		b.focus_entered.connect(func() -> void:
			Sfx.play("ui", 0.25, 1.4)
			var all: Dictionary = Sticker.LOOKS[look]
			words.text = "%s.  %s" % [tr(all.top), tr(all.bottom)] if got and look != "plain" else tr(all.where))
		b.pressed.connect(func() -> void:
			if not got:
				Sfx.play("tink", 0.6)
				return
			now[0] = look
			Save.write("progress", "sticker", look)
			Sfx.play("peel", 0.8)
			dressed.emit(look)
			for other in grid.get_children():
				(other as Control).queue_redraw())
		grid.add_child(b)
		if look == now[0]:
			worn = b
	_button(list, "Back", back)
	if worn:
		worn.grab_focus.call_deferred()


## One for every new toy. Only in test builds, see test_room.gd.
func _show_rooms() -> void:
	var list := _column(home == "main", 620)
	_title(list, "Test rooms", 52)
	for i in TestRoom.ROOMS.size():
		var r: Dictionary = TestRoom.ROOMS[i]
		_button(list, "%s:  %s" % [r.name, r.line], _say("room:%d" % i), ResourceLoader.exists(r.scene))
	_button(list, "Back", back)
	_focus_first(list)


func _show_overripe() -> void:
	var list := _column(true, 520)
	_title(list, Story.OVER, 64)
	for line: String in Story.OVER_ABOUT:
		var l := Label.new()
		l.text = line
		l.add_theme_font_size_override("font_size", 34)
		list.add_child(l)
	var best := float(Save.read("progress", "overripe"))
	if best > 0.0:
		var l := Label.new()
		l.text = tr(Story.OVER_BEST) + "  " + Ui.clock(best)
		l.add_theme_color_override("font_color", Ui.ORANGE)
		l.add_theme_font_override("font", Ui.bold())
		l.add_theme_font_size_override("font_size", 38)
		list.add_child(l)
	_button(list, "Go", _say("overripe"))
	_button(list, "Back", back)
	_focus_first(list)


func _draw_look(b: Button, look: String, got: bool, worn: bool) -> void:
	var size := Vector2(1.5, 1.0) * (b.size.y - 12.0)
	var at := (b.size - size) * 0.5
	if got:
		b.draw_set_transform(at)
		Sticker.paint(b, Story.hero_name(), look, size, at)
	else:
		b.draw_set_transform(b.size * 0.5, 0.0, Vector2(1.48, 1.0))
		b.draw_circle(Vector2.ZERO, size.y * 0.47, Color(Ui.INK, 0.22))
		b.draw_set_transform(Vector2.ZERO)
		b.draw_string(Ui.bold(), Vector2(0, b.size.y * 0.5 + 14), "?", HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 38, Color(Ui.INK, 0.45))
	if worn:
		b.draw_set_transform(Vector2.ZERO)
		b.draw_rect(Rect2(Vector2(3, 3), b.size - Vector2(6, 6)), Ui.RUST, false, 6)


func _show_pause() -> void:
	var list := _column(false, 420)
	_title(list, "Paused")
	_button(list, "Keep going", _say("resume"))
	_button(list, "Start over" if Game.overripe else "Restart from here", _say("restart"))
	if get_parent() is TestRoom:
		_button(list, "Test rooms", func() -> void: open("rooms"))
	_button(list, "Settings", func() -> void: open("settings"))
	if Playtest.is_on():
		_button(list, "Write a note", Playtest.ask)
	_button(list, "Main menu", _say("menu"))
	_focus_first(list)


func _show_chapters() -> void:
	var list := _column(true, 520)
	_title(list, "Chapters", 52)
	# In test builds every chapter is open.
	var reached := 99 if OS.is_debug_build() else int(Save.read("progress", "unlocked"))
	for i in Story.CHAPTERS.size():
		var open_now: bool = i == 0 or reached > i or (reached >= i + 1)
		var ready_now: bool = Story.CHAPTERS[i].scene != ""
		var text: String = "%d  %s" % [i + 1, tr(Story.CHAPTERS[i].name)]
		if not ready_now:
			text += "  (%s)" % tr("not built yet")
		_button(list, text, _say("chapter:%d" % (i + 1)), open_now and ready_now)
	_button(list, "Back", back)
	_focus_first(list)


func _show_settings() -> void:
	var list := _column(false, 820)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	list.add_child(row)
	_title(row, "Settings", 52)
	(row.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(row, "Keys", func() -> void: open("keys"))
	_button(row, "Reset all", func() -> void:
		for section in ["audio", "controls", "video", "game"]:
			for key: String in Save.DEFAULTS[section]:
				if not key in ["language", "records"]:
					Save.write(section, key, Save.DEFAULTS[section][key])
		Controls.apply()
		open("settings"))
	var out := _button(row, "Back", back)
	var panel := PanelContainer.new()
	list.add_child(panel)
	var both := VBoxContainer.new()
	both.add_theme_constant_override("separation", 16)
	panel.add_child(both)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 9)
	both.add_child(grid)
	_slider(grid, "Everything", "audio", "master", 0.0, 1.0)
	_slider(grid, "Music", "audio", "music", 0.0, 1.0)
	_slider(grid, "Effects", "audio", "effects", 0.0, 1.0, "wood")
	_slider(grid, "The cat", "audio", "cat", 0.0, 1.0, "meow")
	_slider(grid, "Mouse speed", "controls", "mouse", 0.2, 3.0)
	_slider(grid, "Stick speed", "controls", "stick", 0.2, 3.0)
	_slider(grid, "Field of view", "video", "fov", 40.0, 95.0)
	_slider(grid, "Screen shake", "video", "shake", 0.0, 1.0)
	_slider(grid, "Time to read", "game", "reading", 0.7, 2.0)
	grid = GridContainer.new()  # and everything that is just a button, two next to each other
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 9)
	both.add_child(grid)
	_name(grid, "Language")
	var speak := _button(grid, Ui.LANGUAGES[Ui.language()], func() -> void: open("language"))
	speak.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	speak.custom_minimum_size.x = 200
	speak.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_choice(grid, "Camera", "video", "view", ["Behind him", "Through his eyes"])
	_choice(grid, "Graphics", "video", "quality", QUALITY)
	_toggle(grid, "Full screen", "video", "fullscreen")
	_choice(grid, "Tips", "game", "tips", ["Corner", "Middle", "Off"])
	_toggle(grid, "Look upside down", "controls", "invert_y")
	if Playtest.ON:
		_toggle(grid, "Notes for the maker", "game", "notes")
		_button(grid, "Show my notes", Playtest.show_folder).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	out.grab_focus.call_deferred()


# --- keys -----------------------------------------------------------------------------

## Every key can be changed: click it, then press another one.
func _show_keys() -> void:
	var list := _column(false, 1000)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	list.add_child(row)
	_title(row, "Keys", 52)
	(row.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sets.clear()
	for one: Array in [[tr("Mouse and keyboard"), {}], [tr("Only the keyboard"), Controls.ONE_KEYBOARD]]:
		var b := _button(row, one[0], func() -> void:
			Controls.use_set(one[1])
			open("keys"))
		b.toggle_mode = true
		b.set_pressed_no_signal(Controls.is_set(one[1]))
		_sets.append(b)
	var out := _button(row, "Back", back)
	var panel := PanelContainer.new()
	list.add_child(panel)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 8)
	panel.add_child(grid)
	var half := ceili(Controls.LIST.size() / 2.0)
	for i in half * 2:
		var n := i / 2 + (half if i % 2 else 0)
		if n >= Controls.LIST.size():
			grid.add_child(Control.new())
			grid.add_child(Control.new())
		else:
			_key_button(grid, Controls.LIST[n][0], Controls.LIST[n][1])
	_name(grid, "Camera follows him")
	var follow := Button.new()
	follow.text = "On" if Save.read("controls", "follow") else "Off"
	follow.mouse_entered.connect(follow.grab_focus)
	follow.pressed.connect(func() -> void:
		Save.write("controls", "follow", not Save.read("controls", "follow"))
		follow.text = "On" if Save.read("controls", "follow") else "Off"
		Sfx.play("ui"))
	grid.add_child(follow)
	out.grab_focus.call_deferred()


func _key_button(grid: Node, action: String, text: String) -> void:
	_name(grid, text)
	var b := Button.new()
	b.custom_minimum_size = Vector2(190, 42)
	b.set_meta("action", action)
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func() -> void: Sfx.play("ui", 0.25, 1.4))
	b.pressed.connect(func() -> void:
		Sfx.play("ui")
		if _asking != "":
			_asked.queue_redraw()
		_asking = action
		_asked = b
		b.queue_redraw())
	b.draw.connect(func() -> void:
		if _asking == action:
			var words := tr("press a key")
			b.draw_string(Ui.BOLD, Vector2(0, b.size.y * 0.5 + 8), words, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, Ui.fit(Ui.BOLD, words, 24, b.size.x - 20.0), Ui.RUST)
			return
		var look := Controls.look_of(action)
		if look == "":
			return
		var k := 0.70
		Prompt.draw(b, [[look]], Vector2((b.size.x - Prompt.width([[look]], k)) * 0.5, b.size.y * 0.5 + 1.0), k))
	grid.add_child(b)


## Waiting for a key: the next one is it. Esc leaves everything as it was.
func _input(event: InputEvent) -> void:
	if _asking == "" or not visible or not event.is_pressed() or event.is_echo():
		return
	var code := 0
	if event is InputEventKey:
		code = (event as InputEventKey).physical_keycode
	elif event is InputEventMouseButton and not (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		code = -(event as InputEventMouseButton).button_index
	else:
		return
	get_viewport().set_input_as_handled()
	var action := _asking
	_asking = ""
	if code != KEY_ESCAPE and code != 0:
		Controls.change(action, code)
		Sfx.play("stick", 0.7, 1.2)
		for i in _sets.size():
			_sets[i].set_pressed_no_signal(Controls.is_set([{}, Controls.ONE_KEYBOARD][i]))
	for b in _page.find_children("*", "Button", true, false):
		(b as Button).queue_redraw()


func _name(grid: Node, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size.x = 230
	grid.add_child(l)


func _slider(grid: Node, text: String, section: String, key: String, low: float, high: float, sample := "") -> void:
	_name(grid, text)
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 1.0 if high > 10.0 else 0.05
	s.value = float(Save.read(section, key))
	s.custom_minimum_size = Vector2(380, 34)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(s)
	var number := Label.new()
	number.custom_minimum_size.x = 80
	grid.add_child(number)
	var show_value := func(v: float) -> void:
		number.text = str(roundi(v)) if high > 10.0 else "%d%%" % roundi(v * 100.0)
	show_value.call(s.value)
	s.value_changed.connect(func(v: float) -> void:
		show_value.call(v)
		Save.write(section, key, v)
		if sample != "":  # let him hear what he is changing
			Sfx.play(sample, 0.8))


func _toggle(grid: Node, text: String, section: String, key: String) -> void:
	_choice(grid, text, section, key, ["Off", "On"])


## A button that steps through a few options.
func _choice(grid: Node, text: String, section: String, key: String, options: Array) -> void:
	_name(grid, text)
	var b := Button.new()
	var is_switch := DEFAULTS_BOOL.has(key)
	b.text = options[int(Save.read(section, key))]
	b.custom_minimum_size.x = 200
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(func() -> void:
		var next := (int(Save.read(section, key)) + 1) % options.size()
		if is_switch:
			Save.write(section, key, next == 1)
		else:
			Save.write(section, key, next)
		b.text = options[next]
		Sfx.play("ui"))
	grid.add_child(b)


const DEFAULTS_BOOL := ["invert_y", "fullscreen"]
