class_name BuildPulse
## Heartbeat of the long builds. Building a world takes seconds inside a few functions (terrain, vegetation,
## planning), during which the engine draws nothing: the loading screen stood still and Windows declared the game
## "not responding". Those functions call beat() in their outer loops, and the loading screen draws itself then.
##
## Nothing is built in another order or on another frame because of it, so replays are not affected. Outside a
## loading screen (tests, tools, the pause menu) a beat does nothing. Main thread only.

## Set by LoadingScreen while it is up.
static var hook := Callable()

const PERIOD_US := 33000
static var _next := 0


static func beat() -> void:
	if not hook.is_valid():
		return
	var now := Time.get_ticks_usec()
	if now < _next:
		return
	hook.call()
	_next = Time.get_ticks_usec() + PERIOD_US
