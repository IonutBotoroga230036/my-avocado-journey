@tool
class_name Loading
extends CanvasLayer
## What he looks at while the next room is being built. It lies over everything, stays when the
## scene changes, and takes the picture away again when the room is ready.
##
## Building a room takes a second or two. The rooms do it in small bites and come up for air in
## between with `await Loading.breath()`, so the picture never stands still. Without a loading
## screen (tests, a room started from the editor) breath() does nothing at all.

const BITE := 22000  ## microseconds of building before the next picture is due
const SHUT_IN := 0.42
const OPEN_IN := 0.62

static var screen: Loading  ## the one that is on right now
static var hurry := false  ## for tests: no show, and no waiting

var show_: LoadingShow
var _curtain: TextureRect
var _paint: ShaderMaterial
var _since := 0
var _go_on := false
var _quick := false
var _wants_out := false  ## somebody has closed the window. Not in the middle of this
var _log := false


## Changes the scene behind a curtain. `who` is the number of the chapter, its name is on the
## curtain, see LoadingShow. `quick` is for starting over: no name, as short as it can be. `shut` is
## for when there is nothing to see yet. `dark` is for when there should be nothing to see.
static func go(tree: SceneTree, path: String, who := 0, quick := false, shut := false, dark := false) -> void:
	if screen:
		return
	screen = Loading.new()
	screen.show_ = LoadingShow.new(who, quick or hurry)
	screen.show_.dark = dark
	screen._quick = quick
	tree.root.add_child(screen)
	screen._run(path, shut)


## Between two pieces of work: lets the picture move on when it is time to. `share` is how much of
## the room is done.
static func breath(share := -1.0) -> void:
	if screen == null:
		return
	if share >= 0.0:
		screen.show_.share = maxf(screen.show_.share, share)
	if Time.get_ticks_usec() - screen._since < BITE:
		return
	if screen._log:
		print("  bite of %.0f ms at %.2f" % [(Time.get_ticks_usec() - screen._since) / 1000.0, screen.show_.share])
	await pause()


## Other threads are busy: the next picture, whatever the time.
static func pause() -> void:
	if screen:
		await screen.get_tree().process_frame
	if screen:
		screen._since = Time.get_ticks_usec()


## Waits for a group of threads without standing still.
static func wait_for_group(task: int) -> void:
	while screen and not WorkerThreadPool.is_group_task_completed(task):
		await pause()
	WorkerThreadPool.wait_for_group_task_completion(task)


## The room is ready. Comes back when the curtain is about to open.
static func over() -> void:
	if screen == null:
		return
	screen.show_.is_ready = true
	while screen and not screen._go_on:
		await screen.get_tree().process_frame


## Is there a curtain that is just opening? Then nobody has to fade in as well.
static func is_opening() -> bool:
	return screen != null and screen._go_on


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(show_)
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://shaders/iris.gdshader")
	_curtain = TextureRect.new()
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_curtain.texture = show_.get_texture()
	_curtain.material = _paint
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_curtain)
	_fit()
	_open(1.0)
	get_viewport().size_changed.connect(_fit)


## As sharp as the window, and everything in it as big as in the rest of the game.
func _fit() -> void:
	show_.size = get_window().size
	show_.size_2d_override = Vector2i(get_viewport().get_visible_rect().size)
	show_.size_2d_override_stretch = true


## The hole grows out of the half that waits, and then it is everywhere.
func _open(how_far: float) -> void:
	if show_.dark:
		_curtain.material = null
		_curtain.modulate.a = 1.0 - how_far
		return
	_paint.set_shader_parameter("open", how_far)
	var all := get_viewport().get_visible_rect().size
	_paint.set_shader_parameter("middle", (show_.waiting_place() / all).lerp(Vector2(0.5, 0.53), how_far))


## Nobody presses anything in the scene behind it.
func _input(_event: InputEvent) -> void:
	if _go_on:
		return
	get_viewport().set_input_as_handled()


## Other threads are busy with the next room, and they do not like it when everything is gone.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_wants_out = true


func _run(path: String, shut: bool) -> void:
	var tree := get_tree()
	tree.paused = true
	tree.auto_accept_quit = false
	ResourceLoader.load_threaded_request(path)
	await _slide(1.0, 0.0, 0.0 if hurry or shut else (SHUT_IN * 0.6 if _quick else SHUT_IN))
	tree.root.disable_3d = true  # nobody can see it
	show_.play()
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await tree.process_frame
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene
	_since = Time.get_ticks_usec()
	tree.change_scene_to_packed(scene)
	await show_.finished
	tree.root.disable_3d = false
	for i in 2:  # the first picture of a new room is the slowest one
		await tree.process_frame
	tree.paused = false
	tree.auto_accept_quit = true
	if _wants_out:
		tree.quit()
	_go_on = true
	await tree.process_frame
	await _slide(0.0, 1.0, 0.0 if hurry else (OPEN_IN * 0.6 if _quick else OPEN_IN))
	screen = null
	queue_free()


func _slide(from: float, to: float, seconds: float) -> void:
	var t := 0.0
	while t < 1.0 and seconds > 0.0:
		await get_tree().process_frame
		t = minf(t + minf(get_process_delta_time(), 0.05) / seconds, 1.0)
		_open(lerpf(from, to, t * t * (3.0 - 2.0 * t)))
	_open(to)
