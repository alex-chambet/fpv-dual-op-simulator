class_name Sandbox
extends Node3D
## Sandbox mode: the Départementale countryside (SandboxWorld) with no time limit, no subject and no score.
## The drone flies freely and the gimbal operator films whatever they like: traffic, cyclists, villagers...
## Drone modes (key M cycles through them):
##  - "auto" (default with no pilot controller, i.e. no controller or only the gimbal's): the drone takes off by
##    itself and flies a random but smooth path around the map (AutoFlight), so the gimbal operator can test their
##    settings alone;
##  - "acro" (default when a second controller is the pilot's, menu > Paramètres > Configuration manette > Drone):
##    flown by the pilot as in the 2-player mode;
##  - "assisted": flown with the keyboard: I/K forward/back, J/L left/right, U/O turn, Y/H up/down, Shift = fast.
## Gimbal as in 2-player mode (controller, or WASD + Q/E); the up / down arrows tilt the pilot's FPV camera. Esc: pause, Backspace: drone back to the take-off spot.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const PROFILE_NAMES := ["Slow", "Medium", "Fast"]

## The world is built over several frames (see SandboxWorld.build): LoadingScreen waits for this before it
## hides, so the player never sees the half-built map.
signal build_complete
var built := false

## Lens of the gimbal camera (mm), set by the menu.
static var lens_mm := 24
## Which map to fly: "campagne" (the Départementale countryside) or "circuit" (the Nürburgring
## Grand-Prix-Strecke at half scale, with a field of racing cars lapping it). Set by the menu.
static var map := "campagne"
## Time of day / weather of this sandbox (Ambience; the menu choice, or drawn at random).
var ambience := "noon"
var _looks: EnvironmentBuilder
var _hud_base_size := 0

## The world: a SandboxWorld ("campagne") or a CircuitWorld ("circuit").
var world
var traffic: SandboxTraffic
var circuit: CircuitTraffic
var people: Pedestrians
var sky: SkyTraffic
var fauna: SandboxFauna
var drone: FpvDrone
var rig: GimbalRig
## Props and airflow of the drone (DroneVoice); the sandbox has no subject, so nothing else sounds.
var _voice: DroneVoice
## Focus of the gimbal camera (LensFocus), on the ground at the centre of the frame.
var _focus: LensFocus
var grass: GrassField
## Drone mode: "auto", "acro" or "assisted".
var mode := "auto"
var autopilot := AutoFlight.new()

var _env: WorldEnvironment
var _sun: DirectionalLight3D
var _body: Node3D
var _view: PilotView
var _tilt_hud: TiltIndicator
var _hud: Label
var _guide: FrameGuide
var _hud_layer: CanvasLayer
var _pause: PauseMenu
var _time := 0.0
var _yaw_rate := 0.0
var _vel := Vector3.ZERO


func _ready() -> void:
	# The build below is spread over several frames; nothing must touch this half-built scene meanwhile.
	set_process(false)
	set_process_unhandled_input(false)
	get_tree().paused = false
	BuildPulse.beat()
	Vegetation.snow_cover = 0.0
	Rocks.moss_amount = 0.25
	_build_environment()
	if map == "circuit":
		world = CircuitWorld.new()
		await world.build(self)
		BuildPulse.beat()
		circuit = CircuitTraffic.new()
		circuit.name = "CircuitTraffic"
		add_child(circuit)
		BuildPulse.beat()
		circuit.setup(world)
	else:
		world = SandboxWorld.new()
		await world.build(self)
		BuildPulse.beat()
		traffic = SandboxTraffic.new()
		traffic.name = "Traffic"
		add_child(traffic)
		traffic.setup(world)
		BuildPulse.beat()
		people = Pedestrians.new()
		people.name = "Pedestrians"
		add_child(people)
		people.setup(world)
		BuildPulse.beat()
		sky = SkyTraffic.new()
		sky.name = "SkyTraffic"
		add_child(sky)
		sky.setup(world)
		BuildPulse.beat()
		fauna = SandboxFauna.new()
		fauna.name = "Fauna"
		add_child(fauna)
		fauna.setup(world)
	BuildPulse.beat()
	_build_drone()
	BuildPulse.beat()
	_build_hud()
	BuildPulse.beat()
	grass = GrassField.new()
	grass.name = "Grass"
	add_child(grass)
	grass.setup(world.grass_params(), TerrainBuilder.last_info, world.mask, rig.camera)
	apply_graphics()
	set_process(true)
	set_process_unhandled_input(true)
	BuildPulse.beat()
	built = true
	build_complete.emit()


func _build_environment() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = ProceduralSkyMaterial.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_white = 4.0
	e.ssao_enabled = true
	e.glow_enabled = true
	e.fog_enabled = true
	e.adjustment_enabled = true
	_env = WorldEnvironment.new()
	_env.environment = e
	add_child(_env)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.5
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(_sun)
	var looks := EnvironmentBuilder.new()
	_looks = looks
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	ambience = Ambience.pick(rng, false)
	looks.style = Ambience.variant(load(_style_path()), ambience)
	looks.apply_to_scene(_env, _sun)
	Ambience.finish(ambience, _env.environment, looks.style)
	var cam_look := CanvasLayer.new()
	cam_look.set_script(load("res://ui/camera_look.gd"))
	add_child(cam_look)


## Ambiences the pause menu offers here (no falling snow on the farmland) and the current one.
func ambience_choices() -> Array:
	return Ambience.IDS.filter(func(id): return id != "snowfall")


func current_ambience() -> String:
	return ambience


## Changes the light of the sandbox (pause menu).
func set_ambience(id: String) -> void:
	if _looks == null or id == ambience:
		return
	ambience = id
	var ground = world.get("terrain_material") if world != null else null
	Ambience.switch(id, load(_style_path()), _looks, _env, _sun, self,
			rig.camera if rig != null else null, ground as Material)
	apply_graphics()


## Look of the current map.
static func _style_path() -> String:
	return "res://scenarios/environments/styles/%s.tres" % ("circuit" if map == "circuit" else "departementale")


## Name of the current map, for the display.
static func map_name() -> String:
	return "Nürburgring" if map == "circuit" else "Départementale"

## Applies the graphics quality (GraphicsSettings); called again when it changes in the pause menu.
func apply_graphics() -> void:
	GraphicsSettings.apply(_env.environment, _sun, get_viewport())
	if _hud != null:
		if _hud_base_size == 0:
			_hud_base_size = _hud.get_theme_font_size("font_size")
		_hud.add_theme_font_size_override("font_size", roundi(_hud_base_size * float(GraphicsSettings.HUD_SCALES[GraphicsSettings.hud_size])))
		_hud.modulate.a = GraphicsSettings.hud_opacity
	if _guide != null:
		_guide.queue_redraw()
	Vegetation.update_ranges(get_tree())
	if grass != null:
		grass.apply_quality()


func _build_drone() -> void:
	drone = FpvDrone.new()
	drone.name = "Drone"
	add_child(drone)
	drone.ground_fn = Callable(world, "ground")
	drone.obstacle_fn = Callable(self, "_obstacle_push")
	_body = Node3D.new()
	_body.name = "DroneBody"
	_body.top_level = true
	add_child(_body)
	rig = load("res://gimbal/gimbal_rig.tscn").instantiate()
	rig.yaw_follow = false  # the gimbal stays independent of the drone
	rig.heading_provider = func(): return drone.heading
	_body.add_child(rig)
	rig.camera.fov = SessionConfig.fov_for(lens_mm)
	rig.camera.far = 9000.0
	rig.camera.add_child(MotionBlur.new())
	# the lens, focused on whatever the gimbal is pointed at (there is no subject here, so the focus
	# follows the ground under the centre of the frame)
	_focus = LensFocus.new()
	_focus.name = "LensFocus"
	rig.camera.add_child(_focus)
	_focus.setup(rig.camera, lens_mm)
	# the drone the operator is sitting on: props and airflow, here driven by the pilot rather than
	# by a planned path (there is no subject in the sandbox, so there is no subject voice)
	_voice = DroneVoice.new()
	_voice.name = "DroneVoice"
	_body.add_child(_voice)
	_voice.setup()
	mode = "acro" if ControllerInput.has_pilot_device() else "auto"
	_reset_drone()


func _reset_drone() -> void:
	var p: Vector3 = world.start_pos
	p.y = world.ground(p.x, p.z) + drone.radius
	drone.reset_to(p, world.start_look)
	drone.armed = mode != "acro"
	_vel = Vector3.ZERO
	_yaw_rate = 0.0
	_body.global_position = drone.position
	if mode == "auto":
		autopilot.start(world, drone.position, world.start_look)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "HUD"
	add_child(_hud_layer)
	_guide = FrameGuide.new()
	_guide.fraction = 1.0  # the good-framing zone fills the whole screen, as in a real session
	_hud_layer.add_child(_guide)
	_hud = Label.new()
	_hud.position = Vector2(12, 12)
	_hud.add_theme_color_override("font_shadow_color", Color(0.1, 0, 0.2, 0.85))
	_hud.add_theme_constant_override("shadow_outline_size", 5)
	_hud_layer.add_child(_hud)
	_view = PilotView.new()
	add_child(_view)
	_view.build(_hud_layer, drone, DuoSession.dual_screen)
	# as in the 2-player mode: the arrow keys tilt the pilot's camera (up raises it), the gimbal keeps WASD + Q / E
	rig.arrows_enabled = false
	_tilt_hud = TiltIndicator.new()
	_hud_layer.add_child(_tilt_hud)
	_pause = PauseMenu.new()
	_pause.lens_mm = lens_mm
	_pause.lens_editable = true  # nothing is scored in the sandbox
	_pause.lens_changed.connect(func(mm: int):
		lens_mm = mm
		rig.camera.fov = SessionConfig.fov_for(mm)
		_focus.set_lens(mm))
	_pause.guide_changed.connect(_guide.queue_redraw)
	add_child(_pause)
	_pause.resume_requested.connect(_close_pause)
	_pause.restart_requested.connect(func():
		get_tree().paused = false
		LoadingScreen.run(func(): get_tree().reload_current_scene()))
	_pause.quit_requested.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file(MENU_SCENE))


## What the gimbal is pointed at, in metres: the ground under the centre of the frame, found by
## walking the view ray in steps that grow with the distance (coarse far away, fine close by, where
## the depth of field is actually narrow). Pointed at the sky, it returns a distance past which
## nothing is blurred any more.
func _focus_distance() -> float:
	var cam := rig.camera
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	if dir.y > -0.01:
		return LensFocus.MAX_FAR
	var t := 2.0
	while t < 900.0:
		var p := from + dir * t
		if p.y <= world.ground(p.x, p.z):
			return t
		t += maxf(t * 0.08, 1.0)
	return LensFocus.MAX_FAR


func _obstacle_push(pos: Vector3, r: float) -> Vector3:
	var best: Vector3 = world.push(pos, r)
	for node in [traffic, circuit, fauna]:
		if node == null:
			continue
		var p: Vector3 = node.push(pos, r)
		if p.length() > best.length():
			best = p
	return best


func _process(delta: float) -> void:
	_time += delta
	if mode == "auto":
		_fly_auto(delta)
	elif mode == "assisted":
		_fly_assisted(delta)
	else:
		var inp: Array = ControllerInput.pilot_inputs
		if not drone.armed and float(inp[0]) <= DuoSession.ARM_THROTTLE:
			drone.armed = true
		drone.step(delta, inp)
	_body.global_position = drone.position
	_voice.update(delta, drone.position)
	_focus.update(delta, _focus_distance())
	_tilt_hud.step_keys(drone, delta)
	_view.set_shown(mode == "acro")
	_update_hud()


## Random smooth flight (AutoFlight), with the inertia of the drone of a session.
func _fly_auto(delta: float) -> void:
	autopilot.step(delta)
	var push := _obstacle_push(autopilot.position, drone.radius)  # (safety net: the generated legs are clear already)
	if push.length() > 0.0:
		autopilot.push_out(push)
	drone.position = autopilot.position
	drone.velocity = autopilot.velocity
	drone.heading = autopilot.heading
	drone.orientation = autopilot.attitude
	drone._sync()


## M: auto -> assisted -> acro (only with a pilot controller) -> auto. The drone keeps its position and speed.
func _next_mode() -> void:
	var order := ["auto", "assisted"]
	if ControllerInput.has_pilot_device():
		order.append("acro")
	mode = order[(order.find(mode) + 1) % order.size()]
	match mode:
		"auto":
			autopilot.start(world, drone.position, Vector3(-sin(drone.heading), 0.0, -cos(drone.heading)), false, drone.velocity,
					drone.orientation)
			drone.armed = true
		"assisted":
			_vel = drone.velocity
			_yaw_rate = 0.0
			drone.armed = true
		"acro":
			drone.armed = false  # the pilot arms it again with the throttle at its minimum


## Assisted flight (keyboard): the sticks give velocities, the drone accelerates smoothly and holds its position.
func _fly_assisted(delta: float) -> void:
	var fast := Input.is_key_pressed(KEY_SHIFT)
	var fwd := _key(KEY_I) - _key(KEY_K)
	var side := _key(KEY_L) - _key(KEY_J)
	var up := _key(KEY_Y) - _key(KEY_H)
	var turn := _key(KEY_O) - _key(KEY_U)
	var speed := 20.0 if fast else 9.0
	var yaw_basis := Basis(Vector3.UP, drone.heading)
	var target := yaw_basis * Vector3(side * speed, up * (6.0 if fast else 3.5), -fwd * speed)
	var before := _vel
	_vel = _vel.move_toward(target, (9.0 if fast else 6.0) * delta)
	_yaw_rate = move_toward(_yaw_rate, -turn * deg_to_rad(75.0), deg_to_rad(240.0) * delta)
	drone.heading = wrapf(drone.heading + _yaw_rate * delta, -PI, PI)
	var p := drone.position + _vel * delta
	var push := _obstacle_push(p, drone.radius)
	if push.length() > 0.0:
		p += push
		var n := push.normalized()
		_vel -= n * minf(_vel.dot(n), 0.0)
	var gy: float = world.ground(p.x, p.z) + drone.radius
	if p.y < gy:
		p.y = gy
		_vel.y = maxf(_vel.y, 0.0)
	p.y = minf(p.y, drone.max_height)
	drone.position = p
	drone.velocity = _vel
	# the body leans with the acceleration, like a real quad (the gimbal compensates)
	var acc := (_vel - before) / maxf(delta, 0.0001)
	var local := yaw_basis.inverse() * acc
	var tilt := Basis(Vector3.UP, drone.heading) * Basis(Vector3.RIGHT, clampf(local.z * 0.05, -0.5, 0.5)) \
			* Basis(Vector3.BACK, clampf(-local.x * 0.05, -0.5, 0.5))
	# (with the lag of the frame: no snap on a key press, nor when taking over from the automatic flight)
	drone.orientation = drone.orientation.slerp(tilt.get_rotation_quaternion(), 1.0 - exp(-delta / Airframe.ATTITUDE_LAG))
	drone._sync()


func _key(k: Key) -> float:
	return 1.0 if Input.is_key_pressed(k) else 0.0


func _update_hud() -> void:
	var gy: float = world.ground(drone.position.x, drone.position.z)
	var label := "AUTO : décollage puis vol aléatoire fluide" if mode == "auto" else ("ASSISTÉ (clavier : I/K J/L avancer / côtés, U/O tourner, Y/H monter / descendre, Maj rapide)" if mode == "assisted" \
			else "ACRO (manette pilote)" + ("" if drone.armed else " - DÉSARMÉ : gaz au minimum pour armer"))
	var t := int(_time)
	var vehicles := circuit.count() if circuit != null else traffic.count()
	_hud.text = "BAC À SABLE - %s   temps libre %02d:%02d   %d véhicules\nDrone %s\nAlt %.0f m   %.0f km/h   %d mm   gimbal pan %+.0f°  tilt %+.0f°  roll %+.0f°" % [
			map_name(), t / 60, t % 60, vehicles, label, drone.position.y - gy, drone.speed_kmh(), lens_mm,
			rig.angles[0], rig.angles[1], rig.angles[2]]
	if _view.osd != null:
		_view.osd.text = "PILOTE   ALT %.0f m   %.0f km/h   %s" % [drone.position.y - gy, drone.speed_kmh(),
				mode if mode != "acro" else ("acro, %d crash" % drone.crash_count)]


func current_gimbal_profile() -> int:
	return rig.pan_profile


func set_gimbal_profile(p: int) -> void:
	_set_profile(p)


func _set_profile(p: GimbalRig.SpeedProfile) -> void:
	rig.pan_profile = p
	rig.tilt_profile = p
	rig.roll_profile = p
	GimbalRig.save_default_profile(p)


func _open_pause() -> void:
	get_tree().paused = true
	_pause.open()


func _close_pause() -> void:
	_pause.close()
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			_open_pause()
		KEY_1:
			_set_profile(GimbalRig.SpeedProfile.SLOW)
		KEY_2:
			_set_profile(GimbalRig.SpeedProfile.MEDIUM)
		KEY_3:
			_set_profile(GimbalRig.SpeedProfile.FAST)
		KEY_G:
			FrameGuide.show_thirds = not FrameGuide.show_thirds
			FrameGuide.save_thirds()
			_guide.queue_redraw()
		KEY_M:
			_next_mode()
		KEY_BACKSPACE:
			_reset_drone()
		KEY_F1:
			_hud_layer.visible = not _hud_layer.visible
		_:
			return
	get_viewport().set_input_as_handled()
