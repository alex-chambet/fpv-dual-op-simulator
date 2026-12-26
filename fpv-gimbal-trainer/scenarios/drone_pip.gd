class_name DronePip
extends Node
## 1-player mode: the view of the drone's own FPV camera as a small picture in the bottom-right corner, so the
## camera operator can see which way the drone is looking and guess where it goes next.
##
## The body of the scripted drone (Airframe) only leans to accelerate: at a steady speed it is level, and a camera
## tilted up on a level drone films the sky. A real one leans into the air it flies through. That lean is added
## HERE, for the picture only: the body, the flight and the replays do not depend on it.

const PIP_WIDTH := 0.22      # share of the screen width (4:3)
const PIP_MARGIN := 14.0
const GRAVITY := 9.81
## Drag of the airframe (FpvDrone, fitted on a real flight). Above DRAG_MAX (m/s²) it levels off: a drone that
## follows a car at 150 km/h is a slicker machine than the 9" X8, it does not fly on its side.
const DRAG_LINEAR := 0.074
const DRAG_QUADRATIC := 0.018
const DRAG_MAX := 8.0
## The camera is fixed on the frame. Like a pilot before take-off, it is set for the flight to come: at cruise
## speed it looks along the trajectory (degrees above the nose).
const TILT_MIN := 0.0
const TILT_MAX := 25.0
const WIND_LAG := 0.35       # s, the lean follows the speed (the scripted start is instantaneous)
const FRAME_LAG := 0.12      # s
const YAW_LAG := 0.25        # s, the nose comes round to the new heading
const YAW_RATE := 150.0      # deg/s, at most
const SUPERSAMPLE := 1.6     # the lens enlarges the middle of the picture

## Barrel distortion of a wide FPV lens: straight lines curve towards the edges, instead of the stretched corners of
## a flat projection. HALF is half the diagonal field of view of the camera (105 degrees high, 4:3), in radians;
## the corners of the source picture land on the corners of the result. No uniform on purpose (Metal, see docs).
const LENS := """shader_type canvas_item;
const float HALF = 1.1395;
void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.6, 1.2);
	float r = length(d);
	vec2 q = r > 0.0001 ? d / r * tan(r * HALF) / tan(HALF) : d;
	vec3 c = texture(TEXTURE, q / vec2(1.6, 1.2) + 0.5).rgb;
	COLOR = vec4(c * (1.0 - 0.35 * r * r * r), 1.0);
}
"""

## Shown or not (pause menu > Gameplay); kept in the menu preferences.
static var enabled := true

var _flight: FlightPath
var _tilt := 0.0             # rad
var _wind := Vector3.ZERO    # filtered speed of the drone
var _up := Vector3.UP
var _yaw := 0.0
var _placed := false
var _pip: TextureRect
var _vp: SubViewport
var _cam: Camera3D
var _frame: Panel


static func save_enabled() -> void:
	var path := "user://menu_prefs.json"
	var prefs := {}
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(parsed) == TYPE_DICTIONARY:
			prefs = parsed
	prefs["drone_pip"] = enabled
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(prefs, "\t"))


## `flight` is the drone to follow, `cruise` its usual speed (m/s), `hud` the layer that receives the picture.
func setup(flight: FlightPath, cruise: float, hud: Node) -> void:
	_flight = flight
	_tilt = _camera_tilt(flight.curve, cruise)
	process_priority = 100   # after the flight has placed the body
	_pip = TextureRect.new()
	_pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var lens := ShaderMaterial.new()
	lens.shader = Shader.new()
	lens.shader.code = LENS
	_pip.material = lens
	_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_pip)
	_vp = SubViewport.new()
	_vp.size = Vector2i(384, 288)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_pip.add_child(_vp)
	_pip.texture = _vp.get_texture()
	_cam = Camera3D.new()
	_cam.fov = 105.0
	_cam.near = 0.05
	_cam.far = 3000.0
	_vp.add_child(_cam)
	_cam.current = true
	_frame = Panel.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_border_width_all(2)
	sb.border_color = Neon.PURPLE.lightened(0.3)
	_frame.add_theme_stylebox_override("panel", sb)
	_pip.add_child(_frame)
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	var tag := Label.new()
	tag.text = "VUE DRONE"
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", Color.WHITE)
	tag.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	tag.add_theme_constant_override("shadow_offset_x", 1)
	tag.add_theme_constant_override("shadow_offset_y", 1)
	tag.position = Vector2(6, 3)
	_frame.add_child(tag)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _process(delta: float) -> void:
	if _pip == null or _flight == null:
		return
	if _pip.visible != enabled:
		_pip.visible = enabled
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED
	if not enabled:
		return
	var body := _flight.body.global_transform
	var nose := -body.basis.z
	var yaw := atan2(-nose.x, -nose.z) if Vector2(nose.x, nose.z).length() > 0.05 else _yaw
	var v := _flight.drone_velocity()
	if not _placed:
		_placed = true
		_wind = v
		_yaw = yaw
	_wind = _wind.lerp(v, 1.0 - exp(-delta / WIND_LAG))
	var turn := angle_difference(_yaw, yaw) * (1.0 - exp(-delta / YAW_LAG))
	_yaw += clampf(turn, -deg_to_rad(YAW_RATE) * delta, deg_to_rad(YAW_RATE) * delta)
	# the body's up axis is the thrust that accelerates it; the thrust that holds it against the air comes on top
	var up := body.basis.y.normalized()
	up = (up * (GRAVITY / maxf(up.y, 0.3)) + drag(_wind)).normalized()
	_up = _up.lerp(up, 1.0 - exp(-delta / FRAME_LAG)).normalized()
	var f := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	f = (f - _up * f.dot(_up)).normalized()
	var frame := Basis(f.cross(_up), _up, -f)
	_cam.global_transform = Transform3D(frame * Basis(Vector3.RIGHT, _tilt), body.origin + frame * Vector3(0.0, 0.03, -0.12))


## Thrust (m/s²) that holds the speed `v` against the air.
static func drag(v: Vector3) -> Vector3:
	var speed := v.length()
	if speed < 0.01:
		return Vector3.ZERO
	return v / speed * DRAG_MAX * tanh(speed * (DRAG_LINEAR + DRAG_QUADRATIC * speed) / DRAG_MAX)


## Camera angle (rad above the nose) that looks along the trajectory at cruise speed, on the mean slope of the path.
static func _camera_tilt(path: Curve3D, cruise: float) -> float:
	var pts := path.get_baked_points()
	var flat := 0.0
	for i in range(1, pts.size()):
		flat += Vector2(pts[i].x - pts[i - 1].x, pts[i].z - pts[i - 1].z).length()
	var slope := atan2(pts[-1].y - pts[0].y, flat) if flat > 1.0 else 0.0
	var push := drag(Vector3(0.0, sin(slope), -cos(slope)) * cruise)
	return clampf(atan2(-push.z, GRAVITY + push.y) + slope, deg_to_rad(TILT_MIN), deg_to_rad(TILT_MAX))


func _layout() -> void:
	var screen := get_viewport().get_visible_rect().size
	var w := screen.x * PIP_WIDTH
	var h := w * 0.75
	_pip.position = Vector2(screen.x - w - PIP_MARGIN, screen.y - h - PIP_MARGIN)
	_pip.size = Vector2(w, h)
	_vp.size = Vector2i(Vector2(w, h) * get_viewport().get_stretch_transform().get_scale() * SUPERSAMPLE)
