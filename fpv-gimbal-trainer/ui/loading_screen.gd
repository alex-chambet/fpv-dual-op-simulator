extends CanvasLayer
## Autoload "LoadingScreen". Launching a session (or the sandbox) can take a moment: the subject's path is planned, the terrain
## built and populated, all before the first frame of the new scene can show - without this, the player just sees
## the last frame of the menu (or of the previous run) hang for that long, which looks like a freeze or a crash.
## run() shows a full-screen loading screen, waits for it to actually be on screen, performs the scene change, then
## hides it again. While the scene builds itself in one go, the build calls BuildPulse.beat() from its long loops and the
## screen draws itself there (_pulse): it keeps moving, and the window keeps answering. Being an autoload, it lives under /root and is never freed by the scene change it wraps.

## A rotating ring (no GIF needed: Godot doesn't decode those anyway) next to "CHARGEMENT...", so there is always
## something visibly moving for the player to read as "it's working", even on frames where the dots haven't ticked
## over to their next stage yet. Drawn once, then turned: a redraw waits for the end of the frame, which does not
## come during a build, while the rotation of a Node2D reaches the renderer at once (not that of a Control, which waits
## for its redraw too). The dots are faded for the same reason.
class _Spinner extends Node2D:
	func _draw() -> void:
		draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 28, Color(Neon.CYAN, 0.18), 4.0, true)
		draw_arc(Vector2.ZERO, 15.0, 0.0, TAU * 0.6, 28, Neon.CYAN, 4.0, true)

const SPIN_SPEED := TAU * 0.9   ## rad/s

var _dots: Array[Label] = []
var _spinner: _Spinner
var _t := 0.0
var _t0 := 0


func _init() -> void:
	layer = 200
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	var bg := ColorRect.new()
	bg.color = Neon.NIGHT
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# keep_offsets = true: a fresh Control has a zero-size rect at this point; with keep_offsets = false Godot
	# would "preserve" that zero rect by making the offsets negative, leaving this stuck at size (0, 0) (see
	# the same fix in frame_guide.gd). _init() runs before the node is in the tree, where the parent area size
	# is 0 too, so this particular gotcha would not actually bite here - but keep_offsets = true is correct
	# either way and costs nothing.
	bg.set_anchors_preset(Control.PRESET_FULL_RECT, true)
	add_child(bg)

	var title := Label.new()
	title.text = "CHARGEMENT"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Neon.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER, true)
	title.position = Vector2(-220, -60)
	title.size = Vector2(440, 50)
	bg.add_child(title)

	for i in 3:
		var dot := Label.new()
		dot.text = "."
		dot.add_theme_font_size_override("font_size", 40)
		dot.add_theme_color_override("font_color", Neon.CYAN)
		dot.set_anchors_preset(Control.PRESET_CENTER, true)
		dot.position = Vector2(134 + 13 * i, -60)
		dot.size = Vector2(20, 50)
		bg.add_child(dot)
		_dots.append(dot)

	var centre := Control.new()
	centre.set_anchors_preset(Control.PRESET_CENTER, true)
	bg.add_child(centre)
	_spinner = _Spinner.new()
	_spinner.position = Vector2(-165, -35)
	centre.add_child(_spinner)


func _process(_delta: float) -> void:
	if visible:
		_animate()


## (on the clock, not on the frames: there are none during a build)
func _animate() -> void:
	_t = (Time.get_ticks_msec() - _t0) / 1000.0
	var shown := 1 + int(_t / 0.35) % 3
	for i in _dots.size():
		_dots[i].self_modulate.a = 1.0 if i < shown else 0.0
	_spinner.rotation = fmod(_t * SPIN_SPEED, TAU)


## A beat of a build in progress: the screen is drawn from inside it, and the window answers the system (after 5 s
## without that, Windows greys it out as "not responding").
func _pulse() -> void:
	_animate()
	DisplayServer.process_events()
	RenderingServer.force_draw()


## While a scene builds: beats on, no 3D drawn behind the screen (a half-built world would be rendered and its shaders
## compiled at every beat), and no key or button reaching a scene that is not ready.
func _set_building(on: bool) -> void:
	BuildPulse.hook = _pulse if on else Callable()
	get_viewport().disable_3d = on
	get_viewport().set_disable_input(on)


## At most this many frames are drawn behind the loading screen after the scene change, and a frame
## this quick means there is nothing left to compile.
const WARM_FRAMES := 14
const WARM_FAST_MS := 45.0


## Shows the loading screen, waits for it to actually be drawn, runs `action` (typically a scene change), then
## hides it again. Not meant to be awaited: call it plainly (fire-and-forget) so the caller's own return value
## (e.g. a success bool checked right after) is unaffected.
func run(action: Callable, preload_path := "") -> void:
	_t0 = Time.get_ticks_msec()
	visible = true
	get_viewport().set_disable_input(true)   # (a second click on "Lancer" would launch twice)
	await get_tree().process_frame
	await get_tree().process_frame
	await _wake_renderer()
	_set_building(true)
	if preload_path != "" and ResourceLoader.load_threaded_request(preload_path) == OK:
		while ResourceLoader.load_threaded_get_status(preload_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
	action.call()
	# The scene change happens at the end of the frame: until then there is no current scene. (Looking for it at once
	# found nothing, so the sandbox was never waited for.)
	for _i in 10:
		await get_tree().process_frame
		if get_tree().current_scene != null:
			break
	# Some scenes (e.g. the sandbox) build themselves over several frames instead of in one shot, precisely so this
	# screen's "..." keeps animating while they do; wait for them to actually finish before warming up / hiding.
	var cs := get_tree().current_scene
	if cs != null and cs.has_signal("build_complete") and not cs.get("built"):
		await cs.build_complete
	_set_building(false)
	await _warm_up()
	visible = false


## Same, to open a scene file: its scripts, models and textures (up to 2 s the first time) are read by another thread
## while the screen turns.
func open_scene(path: String) -> void:
	run(func():
		var scene := ResourceLoader.load_threaded_get(path) as PackedScene
		if scene != null:
			get_tree().change_scene_to_packed(scene)
		else:
			get_tree().change_scene_to_file(path), path)


static var _awake := false

## Draws a tiny 3D image, hidden by the screen, before the first build. The engine has a second set of variants (12 more
## per shader) that it only loads once an image needs it, and then for every shader that already exists, in one go: 3 to
## 4 s of frozen screen when that came after the build, as on the roads, the circuit and the sandbox. The snow asks
## for it at once (subsurface scattering), which is why the ski levels never had that wait; this box does the same.
## Woken up before the build, the engine loads these variants in the background as the materials are created.
func _wake_renderer() -> void:
	if _awake:
		return
	_awake = true
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(64, 64)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	vp.add_child(cam)
	var mat := StandardMaterial3D.new()
	mat.subsurf_scatter_enabled = true
	mat.subsurf_scatter_strength = 0.25
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.material_override = mat
	box.position.z = -3.0
	vp.add_child(box)
	add_child(vp)
	cam.current = true
	for _i in 2:
		await get_tree().process_frame
	vp.queue_free()


## Holds the screen while the new scene draws its first frames.
##
## Building the scene is only half the wait. The first time a level is played, the first frame that
## shows it compiles the shader of every material that comes into view - measured at 941 ms on the
## ski slope, against 47 ms for the frames after it. Hiding the loading screen the moment the scene
## change returned put that second squarely in the player's face, as a frozen half-drawn level.
## Drawn behind the loading screen instead, it is just a load that took a moment longer, which is
## what the screen is for. Once the frames come back quick - the usual case, the shaders being
## cached on disk after the first time - this costs two frames.
func _warm_up() -> void:
	var fast := 0
	for _i in WARM_FRAMES:
		var t0 := Time.get_ticks_msec()
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 <= WARM_FAST_MS:
			fast += 1
			if fast >= 2:
				return
		else:
			fast = 0
