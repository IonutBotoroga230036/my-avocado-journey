extends Node
## Plays every sound. Autoload: Sfx.play("ui"), Sfx.play_at("wood", position).
## Files live in assets/audio. "wood_0.wav", "wood_1.wav"... are variations of "wood".

signal heard(what: String, at: Vector3, volume: float)  ## someone in this kitchen has very good ears. INF: wherever the avocado is

const DIR := "res://assets/audio/"
const NAMES := ["dig", "wood", "metal", "glass", "paper", "plant", "stone", "meow", "robot", "diva"]
const CAT := ["meow", "chirp", "yowl", "hiss", "cat_hurt", "purr", "bell", "snore", "yawn"]  ## these follow the cat slider
const SINGLE := ["twang", "stick", "tink", "zip", "climb", "boing", "splat", "pop", "door", "knife", "hum", "crinkle", "mumble", "power", "slide", "print", "register", "throw", "catch", "jump", "jump2", "land", "dash", "slam", "seed_hit", "hurt", "lose_seed", "heal", "call", "ui", "win", "lose",
	"chirp", "yowl", "hiss", "cat_hurt", "purr", "bell", "crash", "dizzy", "crunch", "snore", "freeze", "ice_break", "drip", "click", "clunk", "clink", "peel", "jingle", "creak", "heart", "hum_small", "fridge_hum", "squeak", "beep", "yawn", "tick", "birds", "rip", "whoosh",
	"peas", "splash", "power_down", "cork", "sticker", "heel", "slipper", "toaster", "blast", "fire", "caw", "flap", "squish", "rolling", "ding", "spring",
	"plop", "skid", "clang", "shing", "wobble", "toy_note", "sizzle", "tock", "sniff", "nom", "hamster", "squeal", "grumble", "spit", "inhale", "crack", "engine", "wind_up", "school",
	"music_sneak", "music_home", "music_fridge", "music_cat", "music_ice", "music_room", "music_hamster", "reunion",
	"vacuum", "boot", "good_night", "powder", "gulp", "strike", "music_two", "music_vacuum",
	"clap", "chop", "stream", "gurgle", "blender", "jam", "lid", "wind", "zap", "music_dinner", "music_blender", "goodbye", "music_alone",
	"thunder", "crickets", "rain", "rumble", "sprout", "grow", "music_soil", "music_dark", "music_down_there", "music_hands", "music_years_1", "music_years_2", "music_years_3", "music_end", "music_garden", "music_ride", "music_crow", "music_rain", "music_flight"]
const IN_TUNE := ["toy_note"]  ## everything else is a bit different every time

var _streams := {}
var _loops := {}
var _near: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _last := {}
var _clock := 0.0  ## seconds, also in a test that runs faster than real time
var _music: AudioStreamPlayer
var _purr: AudioStreamPlayer
var _reel: AudioStreamPlayer
var muted_music := false
var _tune := "music_sneak"
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "Effects", "Cat"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	for n in NAMES:
		_streams[n] = [load(DIR + n + "_0.wav"), load(DIR + n + "_1.wav"), load(DIR + n + "_2.wav")]
	for n in SINGLE:
		_streams[n] = [load(DIR + n + ".wav")]
	for i in 20:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Effects"
		p.unit_size = 11.0
		p.max_db = 3.0
		p.attenuation_filter_cutoff_hz = 20500.0
		add_child(p)
		_near.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_flat.append(p)
	_music = _looper("music_sneak", "Music")
	_purr = _looper("purr", "Cat")
	_reel = _looper("zip", "Effects")
	_reel.volume_db = -9.0
	Save.apply()


func _process(delta: float) -> void:
	_clock += delta / maxf(Engine.time_scale, 0.01)


## A copy that goes round and round. The original must never loop: play() uses it, and then nothing
## would ever stop it again.
func _looping(n: String) -> AudioStreamWAV:
	if not _loops.has(n):
		var s: AudioStreamWAV = (_streams[n][0] as AudioStreamWAV).duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		_loops[n] = s
	return _loops[n]


func _looper(n: String, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _looping(n)
	p.bus = bus
	add_child(p)
	return p


func _pick(n: String) -> AudioStream:
	var list: Array = _streams.get(n, [])
	if list.is_empty():
		push_warning("No sound called '%s'" % n)
		return null
	# Ten things breaking in the same instant should not be ten times as loud.
	if _clock - float(_last.get(n, -1.0)) < 0.045:
		return null
	_last[n] = _clock
	return list.pick_random()


func play_at(n: String, at: Vector3, volume := 1.0, pitch := 1.0) -> void:
	var s := _pick(n)
	if s == null:
		return
	heard.emit(n, at, volume)
	for p in _near:
		if not p.playing:
			p.stream = s
			p.bus = "Cat" if n in CAT else "Effects"
			p.global_position = at
			p.volume_db = linear_to_db(clampf(volume, 0.05, 1.5))
			p.pitch_scale = pitch * (1.0 if n in IN_TUNE else randf_range(0.93, 1.07))
			p.play()
			return


func play(n: String, volume := 1.0, pitch := 1.0) -> void:
	var s := _pick(n)
	if s == null:
		return
	heard.emit(n, Vector3.INF, volume)
	for p in _flat:
		if not p.playing:
			p.stream = s
			p.bus = "Cat" if n in CAT else "Effects"
			p.volume_db = linear_to_db(clampf(volume, 0.05, 1.5))
			p.pitch_scale = pitch
			p.play()
			return


## The string being pulled in.
func reel(on: bool, pitch := 1.0) -> void:
	_reel.pitch_scale = pitch
	if on != _reel.playing:
		_reel.playing = on


## A sound that goes on and on, attached to a place. Turn it up or down with its volume_db.
func ambience(n: String, parent: Node, at: Vector3, volume: float, reach := 14.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _looping(n)
	p.bus = "Cat" if n in CAT else "Effects"
	p.unit_size = reach
	p.volume_db = linear_to_db(volume)
	parent.add_child(p)
	p.global_position = at
	p.play(randf() * p.stream.get_length())
	return p


## Switches to another tune, or stops with "".
func tune(n: String) -> void:
	if n == "":
		music(false)
		return
	if _tune != n:
		_tune = n
		_music.pitch_scale = 1.0
		_music.stop()
		_music.stream = _looping(n)
	music(true)


## The same song in another version. It goes on at the same place, as if somebody just stopped playing along.
func hand_over(n: String) -> void:
	if _tune == n:
		return
	var at := _music.get_playback_position()
	var was_on := _music.playing
	_tune = n
	_music.stop()
	_music.stream = _looping(n)
	if was_on:
		_music.play(fmod(at, _music.stream.get_length()))


## A little faster and higher every time the boss gets serious. 1 is normal.
func hurry(how_much: float) -> void:
	create_tween().tween_property(_music, "pitch_scale", how_much, 0.6)


func music(on: bool) -> void:
	if _fade:
		_fade.kill()
	if on and not muted_music:
		_music.volume_db = 0.0
		if not _music.playing:
			_music.play()
	elif _music.playing:
		_fade = create_tween()
		_fade.tween_property(_music, "volume_db", -40.0, 1.2)
		_fade.tween_callback(_music.stop)


## Everything stops, except the music. For moments when nothing of the last scene should be left.
func quiet() -> void:
	purr(false)
	reel(false)
	for p in _near:
		p.stop()
	for p in _flat:
		p.stop()


func purr(on: bool) -> void:
	if on != _purr.playing:
		_purr.playing = on


func toggle_music() -> bool:
	muted_music = not muted_music
	music(not muted_music)
	return not muted_music
