class_name AutoFlight
extends RefCounted
## Random but always smooth flight of the sandbox drone, so a gimbal operator alone can try their settings.
##
## A generator makes an endless queue of waypoints, alternating
##  - "road" legs: follow a road of the village / countryside 6 - 11 m above it (a few metres off its axis),
##  - "free" legs: cross the countryside or the village at 16 - 45 m, towards a random spot.
## Every leg is checked against the buildings and trees (the queue only holds legs that are clear), the drone
## stays inside the map and never goes lower than MIN_AGL above the ground (after take-off).
##
## The planned line is that of a point that follows the waypoints with a bounded acceleration, itself low-passed: the
## jerk is bounded, so it has no sudden change of direction or speed (bends are rounded, the speed drops in sharp
## turns, climbs and descents are gentle). The first waypoint is straight above the take-off spot: the drone lifts
## off by itself.
##
## The drone does not sit on that line: it chases it with the same mass as in the sessions (Airframe, same wander,
## pumping and turbulence), so an operator who sets up a gimbal here finds the same drone in a scored run.

const A_MAX := 3.2        ## horizontal acceleration limit, m/s2
const A_VERT := 1.8       ## vertical acceleration limit, m/s2
const ACC_TAU := 0.7      ## low-pass of the acceleration (s): bounds the jerk
const MIN_AGL := 4.0
const BOUND := 680.0
const FLOOR := 0.15       ## m, the drone resting on the ground (FpvDrone.radius)
## Yaw: rate asked per radian of error (1/s), its limit (rad/s) and its lag (s) - the nose starts and stops
## turning gently instead of jumping to full rate when the drone leaves its hover.
const YAW_GAIN := 1.6
const YAW_MAX := 1.2
const YAW_LAG := 0.35
## The hand of the pilot comes in over this height (m) and time (s): nothing moves a drone standing on the ground,
## nor one just taken over from another mode.
const HAND_AGL := 5.0
const HAND_TIME := 3.0

## The map: a SandboxWorld or a CircuitWorld (same ground / push / roads interface).
var world
## How far from the middle of the map the drone may wander, and the radius inside which it flies low
## (no tall trees). Both come from the world when it says so.
var area := Rect2(-BOUND, -BOUND, 2.0 * BOUND, 2.0 * BOUND)
var village_r := SandboxWorld.VILLAGE_R
## The drone: where it is, its speed, its attitude and its heading.
var position := Vector3.ZERO
var velocity := Vector3.ZERO
var attitude := Quaternion.IDENTITY
var heading := 0.0
## The planned line it chases: position, speed, smoothed acceleration.
var line := Vector3.ZERO
var line_velocity := Vector3.ZERO
var line_accel := Vector3.ZERO

var _air := Airframe.new()
var _t := 0.0
var _yaw_rate := 0.0
var _rng := RandomNumberGenerator.new()
var _queue: Array[Dictionary] = []   # {p, speed, r}


## Starts at `pos`: lifting off from the ground (takeoff) or taking over a drone already flying with velocity `vel`
## and attitude `att`.
func start(w, pos: Vector3, look: Vector3, takeoff := true, vel := Vector3.ZERO, att = null) -> void:
	world = w
	if w.has_method("flight_area"):
		area = w.call("flight_area")
	village_r = float(w.call("low_zone_radius")) if w.has_method("low_zone_radius") else SandboxWorld.VILLAGE_R
	_rng.randomize()
	position = pos
	velocity = vel
	line = pos
	line_velocity = vel
	line_accel = Vector3.ZERO
	heading = atan2(-look.x, -look.z)
	attitude = att if att != null else Quaternion(Vector3.UP, heading)
	_yaw_rate = 0.0
	_t = 0.0
	_air.set_seed(_rng.randi() % 100000)
	_air.ground_fn = Callable(world, "ground")
	_air.floor_height = FLOOR
	_air.start(pos, vel, attitude)
	_queue.clear()
	if takeoff:
		_queue.append({"p": pos + Vector3(0, 12.0, 0), "speed": 2.5, "r": 3.0})
	_extend()


func step(dt: float) -> void:
	if dt <= 0.0:
		return
	while _queue.size() < 8:
		_extend()
	var w: Dictionary = _queue[0]
	var to: Vector3 = w.p - line
	var reach: float = maxf(float(w.r), Vector2(line_velocity.x, line_velocity.z).length() * 1.6)
	if Vector2(to.x, to.z).length() < reach and absf(to.y) < 12.0 and _queue.size() > 1:
		_queue.pop_front()
	_step_line(dt)
	_step_yaw(dt)
	_step_drone(dt)


## Moves the drone and its line together, out of an obstacle.
func push_out(push: Vector3) -> void:
	line += push
	position += push
	_air.shift(push)


## The planned line, towards the first waypoint of the queue.
func _step_line(dt: float) -> void:
	var w: Dictionary = _queue[0]
	var to: Vector3 = w.p - line
	var to_h := Vector3(to.x, 0.0, to.z)
	var vel_h := Vector3(line_velocity.x, 0.0, line_velocity.z)
	var dir := to_h.normalized() if to_h.length() > 0.01 else Vector3.ZERO
	# slower in sharp turns and close to the ground (take-off), never stopping
	var turn := 0.0
	if vel_h.length() > 1.0 and dir != Vector3.ZERO:
		turn = clampf(vel_h.angle_to(dir) / PI, 0.0, 1.0)
	var agl: float = line.y - world.ground(line.x, line.z)
	var factor := lerpf(1.0, 0.4, turn) * smoothstep(1.5, 7.0, agl)
	var want := dir * float(w.speed) * factor
	want.y = clampf(to.y * 0.5, -3.0, 3.5)
	var a_cmd := (want - line_velocity) / 0.9
	var ah := Vector2(a_cmd.x, a_cmd.z)
	if ah.length() > A_MAX:
		ah = ah.normalized() * A_MAX
	a_cmd = Vector3(ah.x, clampf(a_cmd.y, -A_VERT, A_VERT), ah.y)
	line_accel += (a_cmd - line_accel) * (1.0 - exp(-dt / ACC_TAU))
	line_velocity += line_accel * dt
	line += line_velocity * dt
	var floor_y: float = world.ground(line.x, line.z) + FLOOR
	if line.y < floor_y:
		line.y = floor_y
		line_velocity.y = maxf(line_velocity.y, 0.0)


## The nose turns towards the direction of flight (of the line: the drone's own wander must not steer it).
func _step_yaw(dt: float) -> void:
	var vh := Vector2(line_velocity.x, line_velocity.z)
	var want := 0.0
	if vh.length() > 0.5:
		var err := angle_difference(heading, atan2(-vh.x, -vh.y))
		want = clampf(err * YAW_GAIN, -YAW_MAX, YAW_MAX) * smoothstep(0.5, 2.5, vh.length())
	_yaw_rate += (want - _yaw_rate) * (1.0 - exp(-dt / YAW_LAG))
	heading = wrapf(heading + _yaw_rate * dt, -PI, PI)


## The mass that chases the line, with the hand and the air of a scored run.
func _step_drone(dt: float) -> void:
	_t += dt
	var hand := smoothstep(0.0, HAND_TIME, _t) * smoothstep(FLOOR, HAND_AGL, line.y - world.ground(line.x, line.z))
	_air.wander = ScenarioBase.RUN_WANDER * hand
	_air.pump = ScenarioBase.RUN_PUMP * hand
	_air.turbulence_tilt_deg = ScenarioBase.RUN_TURB_TILT_DEG * hand
	_air.floor_margin = Airframe.FLOOR_MARGIN * hand
	var fwd := Vector3(-sin(heading), 0.0, -cos(heading))
	var f := _air.turbulence_freq
	var buffet := Vector3(_air.noise(3, f, _t), _air.noise(4, f, _t), _air.noise(5, f, _t)) * ScenarioBase.RUN_TURB_POS * hand
	_air.step(dt, _t, line, fwd, buffet)
	position = _air.position()
	velocity = _air.velocity()
	attitude = _air.attitude()


# --- Generator ------------------------------------------------------------------------------------------

func _last() -> Vector3:
	return _queue.back().p if not _queue.is_empty() else line


func _extend() -> void:
	for _try in 12:
		if _rng.randf() < 0.5:
			if _road_leg():
				return
		elif _free_leg():
			return
	# nothing clear found: climb straight up and try again from there
	var up: Vector3 = _last() + Vector3(0, 20.0, 0)
	_queue.append({"p": up, "speed": 4.0, "r": 6.0})


func _free_leg() -> bool:
	var a := _last()
	var x := clampf(a.x + _rng.randf_range(-420.0, 420.0), area.position.x, area.end.x)
	var z := clampf(a.z + _rng.randf_range(-420.0, 420.0), area.position.y, area.end.y)
	var p := Vector3(x, float(world.ground(x, z)) + _rng.randf_range(16.0, 45.0), z)
	if Vector2(p.x - a.x, p.z - a.z).length() < 120.0 or not _clear(a, p):
		return false
	_queue.append({"p": p, "speed": _rng.randf_range(9.0, 16.0), "r": 16.0})
	return true


func _road_leg() -> bool:
	var candidates: Array[Dictionary] = []
	var all_roads: Array = world.roads
	for r in all_roads:
		if r.kind != "track":
			candidates.append(r)
	if candidates.is_empty():
		return false
	var road: Dictionary = candidates[_rng.randi() % candidates.size()]
	var pts: PackedVector3Array = road.pts
	var n := pts.size()
	var a := _last()
	var best := 0
	var bd := INF
	for i in n:
		var d := Vector2(pts[i].x - a.x, pts[i].z - a.z).length()
		if d < bd:
			bd = d
			best = i
	var dir := 1 if _rng.randf() < 0.5 else -1
	var count := _rng.randi_range(6, 14)
	var height := _rng.randf_range(10.5, 14.0)  # just above the roofs (9 m) in the village
	var lateral := _rng.randf_range(-1.5, 1.5)
	var speed := _rng.randf_range(8.0, 13.0)
	var closed: bool = road.closed
	var leg: Array[Dictionary] = []
	var prev := a
	for k in count:
		var i := best + dir * k * 15
		if closed:
			i = posmod(i, n)
		elif i < 0 or i >= n:
			break
		var c := pts[i]
		var t := pts[mini(i + 3, n - 1) if not closed else (i + 3) % n] - pts[maxi(i - 3, 0) if not closed else posmod(i - 3, n)]
		t.y = 0.0
		var side := t.normalized().cross(Vector3.UP) if t.length() > 0.001 else Vector3.RIGHT
		# low in the village (no tall trees), above the crowns of the roadside plane trees outside it
		var h := height if Vector2(c.x, c.z).length() < village_r + 20.0 else height + 9.0
		var p := Vector3(c.x, float(world.ground(c.x, c.z)) + h, c.z) + side * lateral
		if not area.has_point(Vector2(p.x, p.z)) or not _clear(prev, p, 3.5 if h < 16.0 else 5.0):
			break
		leg.append({"p": p, "speed": speed, "r": 10.0})
		prev = p
	if leg.size() < 4:
		return false
	for e in leg:
		_queue.append(e)
	return true


## True if the leg a -> b is clear of buildings and trees (radius 5 m) and above the ground. The drone
## does not fly the straight line: it climbs or descends at once (up to 3 m/s) and then flies level at
## the height of b, well below the line when it comes down from a high leg. So the level line at the
## height of b is checked as well - without it, a drone coming down to a leg along the circuit skimmed
## the roof of a grandstand that the straight line passed 10 m above.
func _clear(a: Vector3, b: Vector3, radius := 5.0) -> bool:
	var len := a.distance_to(b)
	var steps := maxi(2, int(len / 4.0))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		if p.y < float(world.ground(p.x, p.z)) + MIN_AGL and i > 0:
			return false
		var push_out: Vector3 = world.push(p, radius)
		if push_out.length() > 0.0:
			return false
		if absf(p.y - b.y) > 1.0:
			push_out = world.push(Vector3(p.x, b.y, p.z), radius)
			if push_out.length() > 0.0:
				return false
	return true
