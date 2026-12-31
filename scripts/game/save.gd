extends Node
## Settings and progress. Autoload: Save.read("audio", "cat"), Save.write("audio", "cat", 0.4).
## Everything is stored in user://save.cfg and applied right away.

const PATH := "user://save.cfg"
const DEFAULTS := {
	"audio": {"master": 0.9, "music": 0.7, "effects": 0.8, "cat": 0.55},
	"controls": {"mouse": 1.0, "stick": 1.0, "invert_y": false, "follow": false, "keys": {}},
	"video": {"fullscreen": false, "quality": 2, "shake": 1.0, "fov": 55.0, "view": 0},
	"game": {"tips": 0, "reading": 1.0, "language": "", "records": {}, "notes": true, "title_seed": 0},
	"progress": {"chapter": 0, "checkpoint": 0, "unlocked": 0, "bow": false, "name": "", "sticker": "plain", "stickers": [], "overripe": 0.0, "finished": false},
}
## Loudness of each channel when its slider is all the way up, in decibels.
const LOUDEST := {"master": 0.0, "music": -9.0, "effects": 0.0, "cat": -3.0}

var _file := ConfigFile.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_file.load(PATH)
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is WorldEnvironment:
			_apply_environment.call_deferred(n))
	apply()


func read(section: String, key: String) -> Variant:
	return _file.get_value(section, key, DEFAULTS[section][key])


func write(section: String, key: String, value: Variant) -> void:
	if read(section, key) == value:
		return
	_file.set_value(section, key, value)
	_file.save(PATH)
	apply()


func write_stats(chapter: int, list: Dictionary) -> void:
	_file.set_value("stats", "chapter_%d" % chapter, list)
	_file.save(PATH)


## {1: {...}, 2: {...}}
func all_stats() -> Dictionary:
	var all := {}
	if _file.has_section("stats"):
		for key in _file.get_section_keys("stats"):
			all[int(key.trim_prefix("chapter_"))] = (_file.get_value("stats", key) as Dictionary).duplicate()
	return all


## A new journey: everything he learned and counted is gone, settings stay.
func new_game() -> void:
	if _file.has_section("stats"):
		_file.erase_section("stats")
	for key in ["chapter", "checkpoint", "bow"]:
		_file.set_value("progress", key, DEFAULTS.progress[key])
	_file.save(PATH)


## `chapter` is where Continue goes, `unlocked` is the furthest he ever got.
func reached(chapter: int, checkpoint := 0) -> void:
	if Game.overripe:
		return
	write("progress", "chapter", chapter)
	write("progress", "checkpoint", checkpoint)
	write("progress", "unlocked", maxi(chapter, int(read("progress", "unlocked"))))
	Playtest.write("checkpoint", "%d.%d" % [chapter, checkpoint])


func apply() -> void:
	if TranslationServer.get_locale() != Ui.language():
		TranslationServer.set_locale(Ui.language())
	for channel: String in LOUDEST:
		var bus := AudioServer.get_bus_index(channel.capitalize())
		if bus < 0:
			continue
		var v := float(read("audio", channel))
		AudioServer.set_bus_mute(bus, v < 0.01)
		AudioServer.set_bus_volume_db(bus, linear_to_db(pow(maxf(v, 0.01), 1.6)) + float(LOUDEST[channel]))
	if DisplayServer.get_name() == "headless":
		return
	var full := bool(read("video", "fullscreen"))
	var now := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != now and not Engine.is_embedded_in_editor():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
	var quality := int(read("video", "quality"))
	var view := get_viewport()
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	view.scaling_3d_scale = [0.75, 1.0, 1.0][quality]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][quality], true)
	for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		_apply_environment(n)


## Low drops the expensive light effects, Medium keeps the important ones, High has everything.
func _apply_environment(world: WorldEnvironment) -> void:
	if not is_instance_valid(world) or world.environment == null:
		return
	var quality := int(read("video", "quality"))
	world.environment.ssao_enabled = quality >= 1
	world.environment.ssil_enabled = quality >= 2
	world.environment.volumetric_fog_enabled = quality >= 1
