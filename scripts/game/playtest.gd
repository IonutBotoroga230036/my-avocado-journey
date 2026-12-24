extends Node
## For test players: writes down what happens while somebody plays, into a small table on this
## computer. Nothing is ever sent anywhere. F9 opens a box for a note and keeps a picture of the
## moment. Autoload: Playtest.write("checkpoint", "3").
##
## tools/read_playtests.py turns a pile of these tables into one overview.
## Before the game goes into a shop: set ON to false.

const ON := true
const HOME := "user://playtests"
const PARCEL := "my_avocado_notes.zip"
const EVERY := 10.0  ## seconds between two lines about where he is
const KEY := KEY_F9
const HEAD := "second,chapter,played,event,detail,x,y,z,fps"

var folder := ""  ## of this evening, empty as long as nobody has played

var _file: FileAccess
var _wait := EVERY
var _notes := 0
var _last := {}
var _box: CanvasLayer
var _was_paused := false
var _mouse := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		set_process(false)


func is_on() -> bool:
	return ON and bool(Save.read("game", "notes"))


## One line in the table. Where he is and how long he has been playing comes for free.
func write(event: String, detail := "") -> void:
	if not is_on():
		return
	# Twenty times the same hint in a row is still only one.
	if event == "hint" and _last.get(event, "") == detail:
		return
	_last[event] = detail
	if _file == null and not _begin():
		return
	var game := get_tree().get_first_node_in_group("game") as Game
	var at := game.hero.global_position if game and game.hero else Vector3.ZERO
	var cells := ["%.1f" % (Time.get_ticks_msec() * 0.001), str(game.number) if game else "", "%.1f" % game.played if game else "", event, '"%s"' % detail.replace('"', "'").replace("\n", " "),
		"%.1f" % at.x, "%.1f" % at.y, "%.1f" % at.z, str(roundi(Engine.get_frames_per_second()))]
	_file.store_line(",".join(cells))
	_file.flush()


func _begin() -> bool:
	var now := Time.get_datetime_string_from_system().replace("T", "_").replace(":", "-").left(16)
	folder = "%s/%s_%s" % [HOME, now, "%04x" % (randi() & 0xFFFF)]
	DirAccess.make_dir_recursive_absolute(folder)
	_file = FileAccess.open(folder + "/log.csv", FileAccess.WRITE)
	if _file == null:
		return false
	_file.store_line(HEAD)
	write("computer", " | ".join([str(ProjectSettings.get_setting("application/config/version")), OS.get_name(), RenderingServer.get_video_adapter_name(), "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"graphics %d" % int(Save.read("video", "quality")), Ui.language(), "keyboard only" if _only_keys() else "mouse"]))
	return true


func _only_keys() -> bool:
	return not InputMap.action_get_events("use").any(func(e: InputEvent) -> bool: return e is InputEventMouseButton)


func _process(delta: float) -> void:
	if get_tree().paused or not is_on():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	var game := get_tree().get_first_node_in_group("game") as Game
	if game and game.stage == Game.Stage.PLAY:
		write("here")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _file:
		write("closed the window")


# --- a note -----------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not is_on():
		return
	if _box:
		if key.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_put_away()
	elif key.keycode == KEY:
		get_viewport().set_input_as_handled()
		ask()


## Everything stops, and he can say what he thinks.
func ask() -> void:
	if _box or not is_on():
		return
	_box = CanvasLayer.new()
	var picture := get_viewport().get_texture().get_image()  # before the box is in it
	_was_paused = get_tree().paused
	_mouse = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_box.layer = 60
	_box.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_box)
	var dark := ColorRect.new()
	dark.color = Color(0.05, 0.05, 0.04, 0.72)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.theme = Ui.theme()
	_box.add_child(dark)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.add_child(middle)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 860
	list.add_theme_constant_override("separation", 14)
	middle.add_child(list)
	var title := Label.new()
	title.text = Story.TEST_ASK
	title.add_theme_font_override("font", Ui.bold())
	title.add_theme_font_size_override("font_size", 48)
	list.add_child(title)
	var kinds := GridContainer.new()
	kinds.columns = 4
	kinds.add_theme_constant_override("h_separation", 10)
	list.add_child(kinds)
	var group := ButtonGroup.new()
	group.allow_unpress = true
	for kind: String in Story.TEST_KINDS:
		var b := Button.new()
		b.text = Story.TEST_KINDS[kind]
		b.toggle_mode = true
		b.button_group = group
		b.set_meta("kind", kind)
		b.focus_mode = Control.FOCUS_NONE
		kinds.add_child(b)
	var words := TextEdit.new()
	words.custom_minimum_size.y = 170
	words.placeholder_text = Story.TEST_WORDS
	words.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	list.add_child(words)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	list.add_child(row)
	var keep := Button.new()
	keep.text = Story.TEST_KEEP
	keep.pressed.connect(func() -> void:
		var picked := group.get_pressed_button()
		_keep(str(picked.get_meta("kind")) if picked else "note", words.text.strip_edges(), picture)
		_put_away())
	row.add_child(keep)
	var never := Button.new()
	never.text = Story.TEST_NEVER
	never.pressed.connect(_put_away)
	row.add_child(never)
	words.grab_focus.call_deferred()


func _keep(kind: String, words: String, picture: Image) -> void:
	_notes += 1
	var file := "note_%02d.jpg" % _notes
	write("note", "%s | %s | %s" % [kind, words, file])
	if picture and folder != "":
		var k := minf(1.0, 1280.0 / picture.get_width())
		picture.resize(roundi(picture.get_width() * k), roundi(picture.get_height() * k), Image.INTERPOLATE_BILINEAR)
		picture.save_jpg(folder.path_join(file), 0.82)
	Sfx.play("stick", 0.6)


func _put_away() -> void:
	if _box == null:
		return
	_box.queue_free()
	_box = null
	get_tree().paused = _was_paused
	Input.mouse_mode = _mouse


## Packs everything into one file and shows where it is, ready to be sent to whoever made this.
func show_folder() -> void:
	DirAccess.make_dir_recursive_absolute(HOME)
	var zip := ZIPPacker.new()
	if zip.open(HOME.path_join(PARCEL)) == OK:
		for evening in DirAccess.get_directories_at(HOME):
			for file in DirAccess.get_files_at(HOME.path_join(evening)):
				zip.start_file(evening.path_join(file))
				zip.write_file(FileAccess.get_file_as_bytes(HOME.path_join(evening).path_join(file)))
				zip.close_file()
		zip.close()
	OS.shell_open(ProjectSettings.globalize_path(HOME))
