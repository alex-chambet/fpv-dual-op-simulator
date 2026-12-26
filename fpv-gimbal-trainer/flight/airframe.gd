class_name Airframe
extends RefCounted
## The mass of the drone: it chases a planned line the way a pilot flies it. Shared by every automatic flight -
## the sessions (FlightPath) and the sandbox (AutoFlight) - so the drone has the same inertia everywhere.
## Changing anything here changes how recorded sessions replay: bump DroneDifficulty.FLIGHT_VERSION.

const MAX_ACCEL := 35.0     ## m/s², horizontal: a 9" X8 at thrust-to-weight 3.8 (see FpvDrone)
const MAX_SINK := 1.5       ## m/s², most a late throttle in a turn pulls the drone down
const SPEED_JUMP := 5.0     ## m/s in one frame: a discontinuity of the line, not a manoeuvre
const ATTITUDE_LAG := 0.12  ## s, the frame follows the thrust direction the pilot commands

## Filtering of the line the airframe chases (smooth_line). The line is a baked curve sampled once per frame; its
## position is good to a centimetre, which is nothing - but differentiated twice at 60 Hz a centimetre is 36 m/s².
## Fed straight into the airframe, those isolated spikes (measured: 23 - 50 m/s² against a normal 0.2 m/s²) were
## the commanded acceleration, so the thrust axis - the attitude of the drone, and what the drone view shows -
## flipped by up to 70 degrees in a single frame and came back. A pilot does not do that: his sticks have
## bandwidth. Each stage is a first-order filter with this time constant (s).
const LINE_VEL_TAU := 0.05   ## line speed, from the position
const LINE_ACC_TAU := 0.15   ## line acceleration, from the speed
const ATT_ACC_TAU := 0.10    ## acceleration that tilts the frame (the spring's output)
const FLOOR_MARGIN := 0.25   ## m above the 1 m floor that the aim point keeps, so the drone does not graze it

## See FlightPath.smooth_line.
var smooth_line := true
## How tightly the pilot holds the line: natural frequency (Hz) and damping of the chase, across / along the
## path and in height (throttle is held less precisely than the sticks).
var track_hz := 0.55
var track_hz_vertical := 0.35
var track_damping := 0.62
## The pilot's small corrections (m, Hz): see FlightPath.wander.
var wander := 0.3
var pump := 0.22
var wander_freq := 0.35
var pump_freq := 0.5
## Share of the extra lift a banked turn needs that the pilot gives late (the drone sinks, then is caught).
var turn_sink := 0.6
## Share of the line's acceleration the pilot anticipates (stick input before the error builds up): the rest
## shows as lag / overshoot.
var anticipation := 0.5
## Small shaking of the frame.
var turbulence_tilt_deg := 1.0
var turbulence_freq := 0.8
## Ground height (Callable(x, z) -> m): the drone never sinks closer than `floor_height` to it, and aims
## `floor_margin` above that.
var ground_fn := Callable()
var floor_height := 1.0
var floor_margin := FLOOR_MARGIN

# simulated position / velocity, last target, acceleration and attitude
var _x := Vector3.ZERO
var _v := Vector3.ZERO
var _p_prev := Vector3.ZERO
var _pv_prev := Vector3.ZERO
var _pv_raw := Vector3.ZERO     # unfiltered line speed of the previous frame (to spot a real jump)
var _pa_s := Vector3.ZERO       # filtered line acceleration
var _acc := Vector3.ZERO
var _acc_s := Vector3.ZERO      # filtered acceleration that sets the attitude
var _q := Quaternion.IDENTITY
var _air_ready := false
var _noise := FastNoiseLite.new()   # frequency 1: `freq` is in Hz


func _init(noise_seed := 1) -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	set_seed(noise_seed)


func set_seed(noise_seed: int) -> void:
	_noise.seed = noise_seed


func noise(channel: int, freq: float, t: float) -> float:
	return clampf(_noise.get_noise_2d(t * freq, channel * 37.1) * 1.4, -1.0, 1.0)


## Forgets the state: the next step starts on the line, at rest.
func reset() -> void:
	_air_ready = false


## Takes over a drone already in flight: no jump of position, speed or attitude.
func start(pos: Vector3, vel: Vector3, attitude: Quaternion) -> void:
	_x = pos
	_v = vel
	_p_prev = pos
	_pv_prev = vel
	_pv_raw = vel
	_pa_s = Vector3.ZERO
	_acc = Vector3.ZERO
	_acc_s = Vector3.ZERO
	_q = attitude
	_air_ready = true


## Moves the drone and its line together, out of an obstacle: a shift, not a manoeuvre to chase.
func shift(d: Vector3) -> void:
	_x += d
	_p_prev += d


func position() -> Vector3:
	return _x


func velocity() -> Vector3:
	return _v


func attitude() -> Quaternion:
	return _q


## One step: a mass pulled towards where the pilot aims - the planned point plus the slow
## wander of a hand-flown line - by a damped spring with feed-forward of the line's speed (no lag at a steady
## speed, a little lag / overshoot when the line accelerates or turns). Deterministic for a given sequence of
## time steps (noise driven by t), so replays reproduce it.
## `t`: clock of the noise (s). `p`: the planned point. `fwd`: horizontal heading of the line. `buffet`: offset of
## the fine turbulence. `path_basis`: orientation of the line (only the legacy start uses it).
func step(delta: float, t: float, p: Vector3, fwd: Vector3, buffet: Vector3, path_basis := Basis.IDENTITY) -> void:
	var right := fwd.cross(Vector3.UP)
	# The line, and the offset of the pilot's wander / pumping / the fine turbulence (which goes through the
	# mass too: the frame is buffeted, it does not teleport). Only the line's own speed and acceleration are
	# fed forward: the offset is a slow position error the spring smooths out.
	var o := right * (noise(6, wander_freq, t) * wander) + fwd * (noise(7, wander_freq * 0.8, t) * wander * 0.6) \
			+ Vector3.UP * (noise(8, pump_freq, t) * pump) + buffet
	# The floor, seen by the pilot BEFORE the drone hits it: when the wander / pumping would take the aim point
	# below 1 m of the ground (a hover on a slope: the ground rises 0.3 m when the drone drifts 0.5 m sideways),
	# the aim point stays above it. The hard clamp at the end was the only floor, and a clamp is a snap: the
	# position was pushed out in one step, the spring answered, and the frame tilted 30 degrees and back - in
	# every hover on a slope (the countdown of a descent, of a freeride face).
	if smooth_line and ground_fn.is_valid():
		var aim := p + o
		var floor_aim := float(ground_fn.call(aim.x, aim.z)) + floor_height + floor_margin
		if aim.y < floor_aim:
			o.y += floor_aim - aim.y
	if not _air_ready or _x.distance_to(p + o) > 40.0:  # first frame, or the path was restarted
		_x = p + o
		_v = Vector3.ZERO
		_p_prev = p
		_pv_prev = Vector3.ZERO
		_pv_raw = Vector3.ZERO
		_pa_s = Vector3.ZERO
		_acc = Vector3.ZERO
		_acc_s = Vector3.ZERO
		_q = path_basis.get_rotation_quaternion()
		if smooth_line:
			# level, with the heading of the path: the follower's own basis is tilted by the slope of the path (-35
			# degrees nose-down at the start wall of a freeride face), and the frame used to start the countdown
			# in that attitude and straighten up in half a second
			_q = Basis(right, Vector3.UP, -fwd).get_rotation_quaternion()
		_air_ready = true
	var pv_raw := (p - _p_prev) / delta
	var pv := pv_raw
	var jumped := (pv - _pv_prev).length() > SPEED_JUMP
	if smooth_line:
		jumped = (pv_raw - _pv_raw) .length() > SPEED_JUMP
		pv = _pv_prev.lerp(pv_raw, 1.0 - exp(-delta / LINE_VEL_TAU))
	_pv_raw = pv_raw
	var pa := (pv - _pv_prev) / delta * anticipation
	if smooth_line:
		_pa_s = _pa_s.lerp((pv - _pv_prev) / delta, 1.0 - exp(-delta / LINE_ACC_TAU))
		pa = _pa_s * anticipation
	# A line whose speed jumps in one frame is not something to chase (the subject's flying start at "GO"):
	# the pilot was already on the move, the drone takes the jump as it is.
	if jumped:
		pv = pv_raw
		_v += pv - _pv_prev
		_pv_prev = pv
		_pa_s = Vector3.ZERO
		pa = Vector3.ZERO
	var w := TAU * track_hz
	var wv := TAU * track_hz_vertical
	var n := maxi(1, ceili(delta / 0.01))
	var h := delta / n
	for i in n:
		var u := float(i + 1) / n
		var e := _p_prev.lerp(p, u) + o - _x
		var ev := _pv_prev.lerp(pv, u) - _v
		var a := pa + Vector3(e.x * w * w + ev.x * 2.0 * track_damping * w, e.y * wv * wv + ev.y * 2.0 * track_damping * wv,
				e.z * w * w + ev.z * 2.0 * track_damping * w)
		var a_h := Vector2(a.x, a.z)
		if a_h.length() > MAX_ACCEL:
			a_h = a_h.limit_length(MAX_ACCEL)
			a.x = a_h.x
			a.z = a_h.y
		# banking costs lift: the drone sinks in a hard turn until the pilot catches it (the "pump")
		a.y -= minf(turn_sink * (sqrt(9.81 * 9.81 + a_h.length_squared()) - 9.81), MAX_SINK)
		_v += a * h
		_x += _v * h
		_acc = a
	_p_prev = p
	_pv_prev = pv
	if ground_fn.is_valid():
		var floor_y := float(ground_fn.call(_x.x, _x.z)) + floor_height
		if _x.y < floor_y:
			_x.y = floor_y
			_v.y = maxf(_v.y, 0.0)
	# attitude: the thrust axis tilts to produce the acceleration (plus the small turbulence of the frame)
	var acc_att := _acc
	if smooth_line:
		_acc_s = _acc_s.lerp(_acc, 1.0 - exp(-delta / ATT_ACC_TAU))
		acc_att = _acc_s
	var up := (acc_att + Vector3(0.0, 9.81, 0.0)).normalized()
	var f := (fwd - up * fwd.dot(up)).normalized()
	var b := Basis(f.cross(up), up, -f) * Basis.from_euler(Vector3(
			deg_to_rad(noise(1, turbulence_freq, t) * turbulence_tilt_deg), 0.0, deg_to_rad(noise(2, turbulence_freq, t) * turbulence_tilt_deg)))
	_q = _q.slerp(b.get_rotation_quaternion(), 1.0 - exp(-delta / ATTITUDE_LAG))


## Airframe state at the start of a recorded run (replays restore it).
func state() -> Dictionary:
	return {"x": [_x.x, _x.y, _x.z], "v": [_v.x, _v.y, _v.z], "p": [_p_prev.x, _p_prev.y, _p_prev.z],
			"pv": [_pv_prev.x, _pv_prev.y, _pv_prev.z], "a": [_acc.x, _acc.y, _acc.z],
			"q": [_q.x, _q.y, _q.z, _q.w], "ready": _air_ready,
			"pvr": [_pv_raw.x, _pv_raw.y, _pv_raw.z], "pas": [_pa_s.x, _pa_s.y, _pa_s.z],
			"as": [_acc_s.x, _acc_s.y, _acc_s.z]}


func restore(d: Dictionary) -> void:
	_x = Vector3(d.x[0], d.x[1], d.x[2])
	_v = Vector3(d.v[0], d.v[1], d.v[2])
	_p_prev = Vector3(d.p[0], d.p[1], d.p[2])
	_pv_prev = Vector3(d.pv[0], d.pv[1], d.pv[2])
	_acc = Vector3(d.a[0], d.a[1], d.a[2])
	_q = Quaternion(d.q[0], d.q[1], d.q[2], d.q[3])
	_air_ready = bool(d.ready)
	# the filter states exist only in flight model 4 recordings
	for pair in [["pvr", "_pv_raw"], ["pas", "_pa_s"], ["as", "_acc_s"]]:
		var a = d.get(pair[0], [0.0, 0.0, 0.0])
		set(pair[1], Vector3(a[0], a[1], a[2]))
