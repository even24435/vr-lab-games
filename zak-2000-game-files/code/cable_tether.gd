extends Node
## Probe cables never pull out from distance (the designer, 2026-12-06: "make it so the cables wont disconnect"; research
## (notes)"Cables never pull out"). A plugged cable is a tether: past its length the end
## nobody holds is held to it like a rope (pull_end: its outward motion cancelled, the excess taken up by a collision-
## checked move, never through walls, tables or shielding; caught on something it rests and the drawn cable stretches). An end that is held, frozen (a
## pocket, the survey pole, a hover, a seat) or hidden is never moved; with both ends like that the cable only
## stretches. Unplugging is a deliberate act only (the meter's own unplug spot / grabbing the plug).
##
## Use: CableTether.of(main).add(ends) where ends is a Callable returning [body_a, body_b, point_a, point_b, length]
## while connected and [] otherwise (point_* = Node3D cable ends; length in m). zach2000_probes.gd runs its own copy
## of the same rule (pull_end below) for its plug / probe / meter.

const SPEED_MAX := 6.0                   # m/s: the most the cable ever drags anything (no flinging)
const CLOSE_MAX := 4.0                   # m/s: how fast a cable past its length is taken up (a collision-checked move)
const CLOSE_RAMP := 0.5                  # s: the take-up eases in over this long (a retry never hops the end)
const SWING_DAMP := 2.5                  # 1/s: a taut cable damps the swing across it (a dangling meter settles)
const MAX_DRAG_MASS := 2.0               # kg: anything heavier (the 6.4 kg rem ball) is never dragged by its cable: it stretches
const STALL_T := 1.0                     # s: a dragged end that has not followed its pull for this long is caught: the pull stops
const STALL_CMD := 0.75                  # m/s: only a real pull counts (a dangling end's tiny correction doesn't)
const STALL_MOVING := 0.5               # m/s: and moving slower than this overall (a swinging end is not caught)
const STALL_FRAC := 0.3                  # moving along the cable at under this share of the pull speed = not following
const STALL_SLACK := 0.05                # m: the cable this much shorter than when it stalled (or the far end moved
const STALL_FAR := 0.3                   # this far) and the pull tries again
const STALL_RETRY := 2.5                 # s: caught with nothing moving, it still tries again this often
const CATCH_DV := 1.0                    # m/s of outward speed cancelled in one tick = the cord caught it (a fall
                                         # brought up short); a swing on a taut cord only ever loses ~0.5 m/s a tick

var m                                    # main.gd
var entries: Dictionary = {}             # id -> Callable (one per cable: a meter rebuilt replaces its old entry)
var _anon := 0                           # unnamed cables: their own ids (a size-based id could hit a live one)
static var _stall: Dictionary = {}       # body instance id -> {"prev", "t", "cmd"; "cord", "to" while caught}

static func of(main: Node) -> Node:
	var n := main.get_node_or_null("CableTether")
	if n == null:
		n = load("res://cable_tether.gd").new()
		n.name = "CableTether"
		n.set("m", main)
		main.add_child(n)
	return n

func add(ends: Callable, id := "") -> void:
	if id == "":
		_anon += 1
		id = "_%d" % _anon
	var own: String = m.own_copies.key(id)
	if own != id:                             # a second one of that meter (own_copies.gd): its own cable, looked up on its own state
		entries[own] = func(): return m.own_copies.run(own, ends)
		return
	entries[id] = ends

## true = the cable may move this end (nothing else is holding it where it is)
static func movable(main, b) -> bool:
	if b == null or not is_instance_valid(b) or not (b is RigidBody3D):
		return false
	var rb := b as RigidBody3D
	return not rb.freeze and not main._is_held(rb) and not rb.has_meta("pocket") and rb.is_inside_tree() and rb.is_visible_in_tree() 		and rb.mass <= MAX_DRAG_MASS

## Keeps `a` within the cable's length `cl` of `to` (now `cord` apart; `from` = a's own cable end): a one-sided
## distance constraint. Past the length, a's motion away from the far end (relative to the far end's own motion) is
## cancelled, never replaced by an inward speed of its own; the swing across the cable is damped (SWING_DAMP); the
## excess is taken up by moving a toward the far end (at most CLOSE_MAX, easing in over CLOSE_RAMP; tested first and
## skipped if anything at all is in the way: a thin wall is never pushed into or through - Fable saw a 1 cm wall
## crossed with the probe 8 m beyond it).
## No velocity is added, so a meter dangling from a held probe settles. (Setting the along speed outright every tick
## pumped energy in: it swung higher and higher; an inward "closing speed" flung it past the hand.) Caught on
## something (pulled, not coming along and hardly moving for STALL_T) the pull stops so the body can rest, until the
## cable slackens, the far end moves on, or STALL_RETRY has passed.
static func pull_end(a: RigidBody3D, to: Vector3, from: Vector3, cord: float, cl: float) -> void:
	var key := a.get_instance_id()
	var fr := Engine.get_physics_frames()
	if fr % 300 == 0:
		_prune(fr)
	if cord <= cl or not is_finite(cord):
		_stall.erase(key)
		return
	var dt := Engine.time_scale / float(Engine.physics_ticks_per_second)     # (one physics step of game time)
	var rec: Dictionary = _stall.get(key, {})
	if rec.is_empty() or fr - int(rec["f"]) > 2:              # new, or left over from an earlier pull: start afresh
		rec = {"prev": a.global_position, "to_prev": to, "t": 0.0, "cmd": 0.0, "f": fr}
		_stall[key] = rec
	rec["f"] = fr
	var vf: Vector3 = ((to - (rec["to_prev"] as Vector3)) / dt).limit_length(SPEED_MAX)   # the far end's own motion
	rec["to_prev"] = to
	if rec.has("cord"):
		rec["since"] = float(rec.get("since", 0.0)) + dt
		if cord < float(rec["cord"]) - STALL_SLACK or to.distance_to(rec["to"]) > STALL_FAR or float(rec["since"]) > STALL_RETRY:
			rec.erase("cord")                        # slack, the far end moved, or time to try again
			rec["t"] = 0.0
			rec["cmd"] = 0.0
			rec["ramp"] = 0.0
		else:
			rec["prev"] = a.global_position
			return                                   # caught: the cable stretches, the body rests
	var dir := to - from
	if dir.length() < 1e-5:
		return
	dir = dir.normalized()
	# did it follow last tick's pull? Caught = pulled hard yet not coming along AND hardly moving at all (a swing on
	# the cable moves across it: not caught). Contact jitter against a wall shows as short spikes, so good ticks only
	# wind the timer back.
	var moved := a.global_position - (rec["prev"] as Vector3)
	var along := moved.dot(dir) / dt
	rec["prev"] = a.global_position
	if float(rec["cmd"]) > STALL_CMD and along < STALL_FRAC * float(rec["cmd"]) and moved.length() / dt < STALL_MOVING:
		rec["t"] = float(rec["t"]) + dt
		if float(rec["t"]) > STALL_T:
			rec["cord"] = cord
			rec["to"] = to
			rec["since"] = 0.0
			return
	else:
		rec["t"] = maxf(0.0, float(rec["t"]) - 2.0 * dt)
	var v := a.linear_velocity
	if not v.is_finite():
		v = Vector3.ZERO
	var vr := v.dot(dir)
	var vfr := minf(vf.dot(dir), SPEED_MAX)
	var across := (v - dir * vr) * exp(-SWING_DAMP * dt)
	if vfr - vr > CATCH_DV:
		a.set_meta("tether_f", fr)     # the cord caught it this tick (meter_care: that stop is not a drop; a swing is)
	a.linear_velocity = (across + dir * maxf(vr, vfr)).limit_length(SPEED_MAX)
	rec["ramp"] = minf(float(rec.get("ramp", 0.0)) + dt / CLOSE_RAMP, 1.0)
	var step := minf(cord - cl, CLOSE_MAX * dt * float(rec["ramp"]))
	rec["cmd"] = (step / dt + maxf(vfr, 0.0)) if cord - cl > 0.1 else 0.0   # (the last few cm: a hanging end, not a pull)
	a.sleeping = false
	rec["prev"] = a.global_position                  # (next tick: this take-up plus the physics step's motion)
	if step > 1e-5:
		var hit := KinematicCollision3D.new()
		var mv := dir * step
		if a.test_move(a.global_transform, mv, hit, 0.002):
			mv = mv.slide(hit.get_normal())          # something in the way: along its face only (round a corner,
			if mv.length() < 1e-5 or a.test_move(a.global_transform, mv, null, 0.002):   # over a floor), or not at all
				mv = Vector3.ZERO
		a.global_position += mv

## drop records of freed bodies and of pulls long over
static func _prune(fr: int) -> void:
	for k in _stall.keys():
		if not is_instance_id_valid(k) or fr - int((_stall[k] as Dictionary).get("f", 0)) > 600:
			_stall.erase(k)

## Which end the cable moves: the one nobody holds; both free, the lighter (the probe); neither, none (it stretches).
static func pick(main, a, b):
	var ma := movable(main, a)
	var mb := movable(main, b)
	if ma and mb:
		return a if (a as RigidBody3D).mass <= (b as RigidBody3D).mass else b
	if ma:
		return a
	if mb:
		return b
	return null

func _physics_process(_dt: float) -> void:
	if m == null:
		return
	for id in entries.keys():
		var e: Callable = entries[id]
		if not e.is_valid():
			entries.erase(id)
			continue
		var r = e.call()
		if not (r is Array) or (r as Array).size() < 5:
			continue
		var a = r[0]
		var b = r[1]
		var pa = r[2]
		var pb = r[3]
		if not is_instance_valid(a) or not is_instance_valid(b) or not is_instance_valid(pa) or not is_instance_valid(pb):
			entries.erase(id)                     # its meter / probe is gone (unspawned): its lambda's captures are freed
			continue
		var p0: Vector3 = (pa as Node3D).global_position
		var p1: Vector3 = (pb as Node3D).global_position
		var cord := p0.distance_to(p1)
		var mv = pick(m, a, b)
		if mv == null:
			continue
		if mv == a:
			pull_end(a, p1, p0, cord, float(r[4]))
		else:
			pull_end(b, p0, p1, cord, float(r[4]))
