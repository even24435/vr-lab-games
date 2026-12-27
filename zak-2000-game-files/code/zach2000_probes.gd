extends Node
## External probes for the Zach 2000 (ЗАК-2000): each one its own METERS-menu item, a probe body on a cable ending in a
## plug. Bring the plug to the socket in the meter's bottom end (it snaps in within 3 cm, even from your hand); grab
## the plug again to unplug (the only way: the designer 2026-12-06, the cable never pulls out - walk off with the probe and
## the meter is dragged along on its cable, see cable_tether.gd). While one is plugged the meter gets a
## ЗОНД mode (zach2000.gd) that reads whatever is plugged in, with that probe's own over-range at its max.
##
## HOW TO ADD A PROBE: append one Dictionary to PROBES below. Nothing else needs to change.
##   id        unique short id ("pancake")
##   name      the METERS-menu button text
##   lcd       what the LCD title line says in ЗОНД mode after "ЗОНД · "
##   model     a script path whose instance has the builder methods below
##   build     method name: returns the probe's Node3D root. It must have a Marker3D "Sensor" (the detector's middle)
##             and a Marker3D "CableEnd" (where the cable leaves the handle; the cable runs out along +x of its parent)
##   colliders method name: returns the shapes in the root's frame (every visible solid), each one of
##               [box size, box centre]  /  [box size, box centre, Basis] (a turned box: a tilted handle)
##               ["cyl", radius, height, centre, Basis] (a cylinder, its axis along the Basis's y)
##   size      Vector3, the grabbable's first box (replaced by the colliders)
##   mount     Basis turning the model's frame into the body's frame (the pancake lies window-down)
##   grip      [origin, thumb-side axis, wrist axis] for main.grip_xf, in the body's frame
##   mass      kg
##   sens      cps per µSv/h Cs-137 gamma (µR/h: divide by 100; 1 µSv/h = 100 µR/h is the game's convention)
##   dead      s, the tube's dead time
##   para      true = paralysable dead time (folds back), false = non-paralysable
##   thr       keV, lowest photon energy it sees (field_at)
##   win       mg/cm² in front of the tube (field_at; -1 = main.gd's default)
##   beta, alpha, soft, hbeta   counts per unit of field_at's beta / main._alpha_at / soft beta / hard beta at the window
##   max       µSv/h shown before it reads over-range ("> max" in Р/ч on the LCD)
##   cmax      optional: cps (true rate) past which it also reads over-range
##   ext       how it reaches its max: "dtc" (counts, the meter corrects the dead time), "ttc" (time-to-count, as the
##             meter's own Бета-1-1 above 1 mSv/h: 1.5 ms hold, 1 / (wait - delay)), "auto" (counting while the tube
##             is not busy, time-to-count once rate x dead > 0.33: exactly what the meter does with its own Бета-1-1),
##             "none" (raw counts / sens)
##   sect      optional: independent sections in the tube (СБТ-10А: 10); rates and dead time are per section
##   hold, delay, cal   optional time-to-count timing for this tube (s): HV hold after a pulse, avalanche delay, the
##             delay the meter subtracts (defaults: the Бета-1-1's 1.5 ms / 0.5 µs / 0.52 µs)
##   desc      one line for the item's title meta (the hover text)
## Research per probe goes in (notes)

const MD := preload("res://models/zach2000_model.gd")
const PM := preload("res://models/zach2000_probes_model.gd")

const PROBES := [
	{"id": "pancake", "name": "Зонд ЗАК-2000 (pancake)", "lcd": "БДЗБ-2",
		"model": "res://models/zach2000_model.gd", "build": "build_probe", "colliders": "probe_colliders",
		"size": Vector3(0.150, 0.024, 0.062), "mount": Basis(Vector3.RIGHT, -PI * 0.5),
		"grip": [Vector3(0.079, 0.002, 0), Vector3.LEFT, Vector3.UP], "mass": 0.16,
		# 2" mica pancake (LND 7311 / Ludlum 44-9 class): 3300 cpm per mR/h Cs-137 = 5.5 cps per µSv/h, 80 µs
		# (main.gd LUD_PROBES "44-9"); window 1.7 mg/cm², behind a moulded mesh like the meter's (beta 1.0, alpha 0.15)
		"sens": 5.5, "dead": 80.0e-6, "para": false, "thr": 8.0, "win": 2.0, "beta": 1.0, "alpha": 0.15, "soft": 0.0,
		"max": 1.0e4, "ext": "dtc", "desc": "ЗАК-2000 pancake probe (ЗОНД α β γ), plug it into the meter's bottom socket"},
	# White Бета-1-1 probe in a Ludlum 44-9 shape (research §17): the meter's own tube (96-144 imp/µR Cs-137 = 3.3 cps
	# per µSv/h, 100 µs, 7-8 cm² mica 2.7-3.8 mg/cm²) behind a 44-9-style woven steel screen (79 % open, as the 44-9's,
	# so beta = the window-area ratio 7.5/15.5 = 0.48 and alpha = 0.15 x 0.48 x 20 %/15 % = 0.096); counting then
	# time-to-count exactly as the meter's own Бета-1-1, to the meter's own 100 Р/ч
	{"id": "beta11", "name": "Зонд ЗАК-2000 Бета-1-1", "lcd": "Бета-1-1",
		"model": "res://models/zach2000_probes_model.gd", "build": "build_beta", "colliders": "beta_colliders",
		"size": Vector3(0.20, 0.06, 0.06), "mount": Basis(), "grip": PM.BETA_GRIP, "mass": 0.24,
		"sens": 3.3, "dead": 100.0e-6, "para": false, "thr": 20.0, "win": 3.3, "beta": 0.48, "alpha": 0.096, "soft": 0.0,
		"max": 1.0e6, "ext": "auto", "desc": "ЗАК-2000 probe: Бета-1-1 in a 44-9-style white body, α β γ to 100 Р/ч; plug it into the meter's bottom socket"},
	# White СБТ-10А probe behind a woven steel grid (research §18): 10-section mica end-window counter, ОДО.339.326 ТУ
	# 322.5-402.3 imp/µR Cs-137 = ~10 cps per µSv/h, 50 µs per section (pocketmagic), ~30 cm² of mica (ESTIMATED from
	# the photo); per section counting then time-to-count. Max 50 Р/ч (5 Mcps at the datasheet sensitivity) and 10 Mcps
	{"id": "sbt10", "name": "Зонд ЗАК-2000 СБТ-10", "lcd": "СБТ-10А",
		"model": "res://models/zach2000_probes_model.gd", "build": "build_sbt", "colliders": "sbt_colliders",
		"size": Vector3(0.10, 0.05, 0.08), "mount": Basis(), "grip": PM.SBT_GRIP, "mass": 0.55,
		# beta: window 30 / 15.5 cm² x grid 64 % open / the 44-9's 79 % = 1.6; alpha: x 0.3 for the thicker mica (ESTIMATED)
		"sens": 10.0, "dead": 50.0e-6, "para": false, "sect": 10, "thr": 20.0, "win": 3.5, "beta": 1.6, "alpha": 0.07, "soft": 0.0,
		"max": 5.0e5, "cmax": 1.0e7, "ext": "auto", "desc": "ЗАК-2000 probe: СБТ-10А (10 sections) behind a steel grid, α β γ to 50 Р/ч; plug it into the meter's bottom socket"},
	# High-range GM probe to 10 000 000 Р/ч (research §19): a miniature high-range tube (ZP1300 class: 6.2 mm, 7 mm
	# sensitive, 11 µs) inside a tungsten-alloy attenuator; 1e-5 cps per µSv/h (0.1 cps per Р/ч) ESTIMATED so the top
	# is 1e6 cps true, 1 µs mean wait: time-to-count with a 0.2 ms hold and a 0.05 µs avalanche delay (ESTIMATED)
	{"id": "hr", "name": "Зонд ЗАК-2000 ВД (высокий диапазон)", "lcd": "ВД",
		"model": "res://models/zach2000_probes_model.gd", "build": "build_hr", "colliders": "hr_colliders",
		"size": Vector3(0.20, 0.03, 0.03), "mount": Basis(), "grip": PM.HR_GRIP, "mass": 0.45,
		"sens": 1.0e-5, "dead": 11.0e-6, "para": false, "thr": 50.0, "win": 1000.0, "beta": 0.0, "alpha": 0.0, "soft": 0.0,
		"hold": 0.2e-3, "delay": 0.05e-6, "cal": 0.052e-6,
		"max": 1.0e11, "ext": "auto", "desc": "ЗАК-2000 probe: high-range GM (ВД), γ only, to 10 000 000 Р/ч; plug it into the meter's bottom socket"},
	# Ludlum 44-2 in Zach white ((notes) §1): 1 x 1" NaI(Tl) on a PMT, 175 cpm per µR/h Cs-137 =
	# 291.7 cps per µSv/h, ~5 µs per pulse (scintillator + counting chain), the meter corrects it; 20 keV-1.5 MeV with the
	# thin crystal's photon-counting energy dependence ("nai": crystal cm, nai_factor); 0.8 mm Al face: only MeV betas
	# (hbeta ESTIMATED). Over-range past 50 мР/ч (500 µSv/h: n·τ 0.73, ESTIMATED)
	{"id": "nai2", "name": "Зонд ЗАК-2000 NaI 44-2", "lcd": "NaI 44-2",
		"model": "res://models/zach2000_probes_model.gd", "build": "build_nai", "colliders": "nai_colliders",
		"size": Vector3(0.21, 0.051, 0.051), "mount": Basis(), "grip": PM.NAI_GRIP, "handle": PM.NAI_HANDLE, "mass": 0.5,
		"sens": 291.7, "dead": 5.0e-6, "para": false, "thr": 20.0, "win": 1000.0, "beta": 0.0, "alpha": 0.0, "soft": 0.0, "hbeta": 0.15,
		"nai": 2.54, "max": 500.0, "ext": "dtc", "desc": "ЗАК-2000 probe: 1 x 1\" NaI(Tl) scintillator (44-2 style), γ 20 keV-1.5 MeV to 50 мР/ч; plug it into the meter's bottom socket"},
]
const SNAP := 0.03                       # m: the plug snaps into the socket this close
const LEAVE := 0.08                      # m: a plug just pulled out must get this far away before it can snap again
const CABLE_LEN := 1.2                   # m
const CT := preload("res://cable_tether.gd")
const CLIP_TOL := 0.08                   # m: let go of a probe with its handle this close to the clip's ring: it clips on
const CLIP_NEAR := 0.3                   # m: a held probe's handle this near the ring goes through its own meter (no shove)
const HANDLE_SLICE := 0.0135             # m: the handle is measured this far either side of where the fist goes

var m                                    # main.gd
var Z                                    # zach2000.gd
var probes: Array = []                   # live probes: {"def", "body", "plug", "sensor", "cable", "in", "leave"}
var _slots_done := false
var _meters: Array = []                  # every Zach 2000 that is out: [id, socket, root, body] (each player can have their own)
var clip_snaps := 0                      # snaps played (tests)
static var _snap_wav: AudioStreamWAV

func setup(main, zach) -> void:
	m = main
	Z = zach
	name = "Zach2000Probes"

static func def_of(id: String) -> Dictionary:
	for d in PROBES:
		if String(d["id"]) == id:
			return d
	return {}

## The probe plugged into the meter right now ({} when none)
func plugged() -> Dictionary:
	var on: String = m.own_copies.key(Z.ID)          # (the Zach 2000 in use: the first one, or a friend's own)
	for p in probes:
		if bool(p["in"]) and p["on"] == on and is_instance_valid(p["body"]) and is_instance_valid(p["plug"]):
			return p
	return {}

# ================================================================= menu
func _add_slots() -> void:
	var found := false
	for s in m.slots:
		if String(s["title"]) == "Zach 2000 (ЗАК-2000)":
			found = true
			break
	if not found:
		return
	_slots_done = true
	var prev: String = m.slot_cat
	m.slot_cat = "METERS"
	for d in PROBES:
		var id: String = d["id"]
		m._slot(Vector3.ZERO, 0.0, String(d["name"]), func(): spawn(id))
		m.slots[m.slots.size() - 1]["on_free"] = func(): _forget_freed()
	m.slot_cat = prev
	m._sort_menu()

# ================================================================= build
func spawn(id: String, pos := Vector3(-1.70, 0.95, 0.10)) -> Dictionary:
	var d := def_of(id)
	if d.is_empty():
		return {}
	var model = load(String(d["model"])).new()
	var proot: Node3D = model.call(String(d["build"]))
	var rb: RigidBody3D = m.grabbable(pos, d["size"], float(d["mass"]))
	rb.name = "Zach2000Probe_" + id
	var low: float = _mount(rb, proot, model.call(String(d["colliders"])), Transform3D(d["mount"], Vector3.ZERO))
	rb.position.y = 0.925 + 0.0005 - low
	var g: Array = d["grip"]
	var hg: Array = d.get("handle", g)            # a probe whose clip / cradle point differs from the fist's (the 44-2)
	rb.set_meta("handle_grip", m.grip_xf(hg[0], hg[1], hg[2]))      # (the handle's own axes: the clip, the pole's cradle)
	# (fist round the handle, head ahead and a touch down, window down, cable out the back - main.grip_from_ctrl)
	# (the fist 15 mm further back along the handle: held ahead of the fist, the head clears the fingers)
	var fw: Vector3 = m.HOLD_FWD
	var up: Vector3 = m.HOLD_UP
	if id in ["hr", "nai2"]:
		# (the straight tube probes, held round their tube like a torch: head 30 deg up of ahead, 25 deg off the fist's
		# own axis - at 5 deg down the tube crossed the fist at 60 deg and the index went 5 mm into it, the 44-2's 15 mm)
		fw = Vector3(0, 0.5, -0.866)
		up = Vector3(0, 0.866, 0.5)
	rb.set_meta("grip", m.grip_from_ctrl(g[0] + Vector3(0.015, 0, 0), Vector3.LEFT, fw, Vector3.UP, up))
	rb.set_meta("grip_one_way", true)
	# meter_care.gd: a drop can break it the way this kind breaks (a NaI crystal cracks, a GM window punctures)
	rb.add_to_group("care_probe")
	rb.set_meta("care_id", "zach2000")
	rb.set_meta("care_kind", "crystal" if d.has("nai") else ("rattle" if String(d["id"]) == "hr" else "window"))
	rb.set_meta("title", String(d["desc"]))
	rb.set_meta("z2k_probe", id)
	m.remember_spawn(rb)
	var plug := _build_plug(rb.position + Vector3(0.0, 0.0, 0.10))
	rb.add_collision_exception_with(plug)
	var cable := {"conn": proot.find_child("CableEnd", true, false), "tail": plug.find_child("CableOut", true, false),
		"a_dir": Vector3(1, 0, 0), "b_dir": Vector3(0, 1, 0), "len": CABLE_LEN, "excl": [rb.get_rid(), plug.get_rid()] as Array[RID],
		"segs": m._eb_make_cable_segs(18, 0.0021, m.plastic(Color(0.86, 0.86, 0.85), 0.5))}
	var p := {"def": d, "body": rb, "plug": plug, "sensor": proot.find_child("Sensor", true, false), "cable": cable,
		"in": false, "leave": false, "on": ""}          # (on: the id of the Zach 2000 it is plugged into)
	probes.append(p)
	return p

## main._thermo_mount with turned boxes and cylinders as well: the model under the body, one collision shape per
## entry (see "colliders" in the header); returns the lowest point of the shapes in the body's frame
func _mount(rb: RigidBody3D, root: Node3D, cols: Array, xf: Transform3D) -> float:
	for c in rb.get_children():
		if c is CollisionShape3D:
			rb.remove_child(c)
			c.free()
	root.transform = xf
	rb.add_child(root)
	var low := INF
	for e in cols:
		var cs := CollisionShape3D.new()
		var pts: Array = []
		if e[0] is String:                                      # ["cyl", radius, height, centre, Basis]
			var sh := CylinderShape3D.new()
			sh.radius = float(e[1])
			sh.height = float(e[2])
			cs.shape = sh
			cs.transform = xf * Transform3D(e[4] if e.size() > 4 else Basis(), e[3])
			for i in 16:
				var a := TAU * i / 16.0
				for y in [-0.5, 0.5]:
					pts.append(Vector3(cos(a) * sh.radius, y * sh.height, sin(a) * sh.radius))
		else:
			var sh := BoxShape3D.new()
			sh.size = e[0]
			cs.shape = sh
			cs.transform = xf * Transform3D(e[2] if e.size() > 2 else Basis(), e[1])
			var hs: Vector3 = (e[0] as Vector3) * 0.5
			for i in 8:
				pts.append(Vector3(hs.x if i & 1 else -hs.x, hs.y if i & 2 else -hs.y, hs.z if i & 4 else -hs.z))
		rb.add_child(cs)
		for p in pts:
			low = minf(low, (cs.transform * (p as Vector3)).y)
	if m.loaded and OS.has_feature("android"):
		m._vis_ranges(root)
	return low

## The cable's plug: a white moulded body (Ø9 x 22 mm, grip ribs), nickel shell and pin at the -y end, the cable's
## strain relief at +y. Its own small grabbable.
func _build_plug(pos: Vector3) -> RigidBody3D:
	var plug: RigidBody3D = m.grabbable(pos, Vector3(0.010, 0.032, 0.010), 0.03)
	plug.name = "Zach2000ProbePlug"
	# one round collider over the whole plug, pin (-0.018) to strain relief (+0.019)
	var pcs := plug.get_child(0) as CollisionShape3D
	var pcy := CylinderShape3D.new()
	pcy.radius = 0.0047
	pcy.height = 0.037
	pcs.shape = pcy
	pcs.position = Vector3(0, 0.0005, 0)
	plug.continuous_cd = true                    # small and pulled about on its cable: no tunnelling
	var white: StandardMaterial3D = m.plastic(Color(0.93, 0.93, 0.91), 0.45)
	var nickel: StandardMaterial3D = m.metal(Color(0.80, 0.80, 0.82), 0.25)
	m.cyl(plug, 0.0045, 0.022, Vector3(0, 0.002, 0), white, Vector3.ZERO, -1.0, 20)
	for i in 4:
		m.cyl(plug, 0.0047, 0.0008, Vector3(0, -0.002 + i * 0.0025, 0), m.plastic(Color(0.82, 0.82, 0.80), 0.55), Vector3.ZERO, -1.0, 20)
	m.cyl(plug, 0.0034, 0.006, Vector3(0, -0.012, 0), nickel, Vector3.ZERO, -1.0, 18)
	m.cyl(plug, 0.0010, 0.004, Vector3(0, -0.016, 0), nickel, Vector3.ZERO, -1.0, 8)
	m.cyl(plug, 0.0028, 0.006, Vector3(0, 0.016, 0), white, Vector3.ZERO, 0.0020, 14)
	var mk := Marker3D.new()
	mk.name = "CableOut"
	mk.position = Vector3(0, 0.019, 0)
	plug.add_child(mk)
	plug.set_meta("title", "ЗАК-2000 probe plug: bring it to the socket in the meter's bottom end")
	plug.set_meta("grip", m.grip_xf(Vector3(0, 0.004, 0), Vector3.UP, Vector3.BACK))
	return plug

# ================================================================= plug / unplug
func _process(_dt: float) -> void:
	if m == null:
		return
	if not _slots_done:
		_add_slots()
	_forget_freed()
	_meters.clear()
	m.own_copies.every(Z.ID, _find_meter)
	m.own_copies.every(Z.ID, _clip_now)
	for p in probes:
		m._eb_update_cable(p["cable"])
		var plug: RigidBody3D = p["plug"]
		if bool(p["in"]):
			m.own_copies.run(p["on"], _keep_in.bind(p))
			continue
		if _meters.is_empty():
			continue
		var far := true
		for e in _meters:
			var dist := plug.global_position.distance_to(_seat_xf(e[2], e[1]).origin)
			far = far and dist > LEAVE
			if not bool(p["leave"]) and not bool(p["in"]) and dist < SNAP:
				m.own_copies.run(e[0], func():
					if plugged().is_empty():
						plug_in(p, e[3], e[2], e[1]))
		if bool(p["leave"]) and far:
			p["leave"] = false

func _find_meter() -> void:
	var s: Dictionary = Z.st.get(Z.ID, {})
	if not s.is_empty() and is_instance_valid(s.get("body")) and is_instance_valid(s.get("socket")):
		_meters.append([m.own_copies.key(Z.ID), s["socket"], s["root"], s["body"]])

func _clip_now() -> void:
	var s: Dictionary = Z.st.get(Z.ID, {})
	if not s.is_empty() and is_instance_valid(s.get("body")) and is_instance_valid(s.get("socket")):
		_clip_update(s["body"], s["root"])
	else:
		_clip_update(null, null)

## Plugged in: the plug sits in its meter's socket.
func _keep_in(p: Dictionary) -> void:
	var s: Dictionary = Z.st.get(Z.ID, {})
	# grabbed off the socket (the one deliberate way out) or the meter gone: out. Never from distance.
	if s.is_empty() or not is_instance_valid(s.get("body")) or not is_instance_valid(s.get("socket")) or m._is_held(p["plug"]):
		unplug(p)
		return
	(p["plug"] as Node3D).global_transform = _seat_xf(s["root"], s["socket"])

## An unplugged plug stays on its cable. A plug left hovering beside its probe (menu spawn / room reset) lets go once
## the probe has left its hover. Past the cable's length the end nobody holds is pulled toward the other with a
## velocity (never teleported: physics keeps it out of walls, tables and shielding; caught on something, it stays
## and the cable goes out of sight). An end that is frozen by something else (a pocket, a container, the survey
## pole's cradle, a hover) or held is never moved.
func _tether(p: Dictionary, plug: RigidBody3D, body: RigidBody3D, cord: float) -> void:
	var plug_held: bool = m._is_held(plug)
	var body_held: bool = m._is_held(body)
	if plug.freeze and plug.freeze_mode == RigidBody3D.FREEZE_MODE_STATIC and plug.has_meta("spawn_hover") and not plug.has_meta("pocket") 			and not plug_held and not body.freeze:
		plug.freeze = false
	if cord <= CABLE_LEN:
		return
	var a: RigidBody3D = body if plug_held and not body_held else plug
	var b: RigidBody3D = plug if a == body else body
	if m._is_held(a) or a.freeze or a.has_meta("pocket"):
		return
	# along the cable: just the pull speed (no overshoot); across it: as it was; caught on something: it rests
	CT.pull_end(a, b.global_position, a.global_position, cord, CABLE_LEN)

## the cable's pull runs on the physics tick (the same step as gravity: no frame-rate-dependent sag)
func _physics_process(_dt: float) -> void:
	if m == null:
		return
	for p in probes:
		if not is_instance_valid(p["plug"]) or not is_instance_valid(p["body"]):
			continue
		var plug: RigidBody3D = p["plug"]
		var body: RigidBody3D = p["body"]
		_clip_ride(body)
		if bool(p["in"]):
			m.own_copies.run(p["on"], _tether_in.bind(plug, body))
			continue
		_tether(p, plug, body, plug.global_position.distance_to(body.global_position))

## Plugged in: the cable runs from the seated plug (riding the meter) to the probe. Past its length whichever of the
## probe / the meter nobody holds is dragged (the lighter if both are loose); held, frozen (the pole, a pocket) or
## pocketed both ends: it only stretches. It never unplugs.
func _tether_in(plug: RigidBody3D, body: RigidBody3D) -> void:
	var s: Dictionary = Z.st.get(Z.ID, {})
	if s.is_empty() or not is_instance_valid(s.get("body")):
		return
	var meter: RigidBody3D = s["body"]
	# the socket end from the meter as it is now (the seated plug is placed per frame: several physics ticks behind)
	var pe: Vector3 = _seat_xf(s["root"], s["socket"]).origin if is_instance_valid(s.get("socket")) else plug.global_position
	var cord := pe.distance_to(body.global_position)
	var mv = CT.pick(m, body, meter)
	if mv == body:
		CT.pull_end(body, pe, body.global_position, cord, CABLE_LEN)
	elif mv == meter:
		CT.pull_end(meter, body.global_position, pe, cord, CABLE_LEN)

## where the plug sits when it is in: its pin end (-y) into the socket, its body along the meter's long axis outward
func _seat_xf(root: Node3D, sock: Node3D) -> Transform3D:
	var b := root.global_transform.basis.orthonormalized() * Basis(Vector3.BACK, PI)
	return Transform3D(b, sock.global_position + b * Vector3(0, 0.010, 0))

func plug_in(p: Dictionary, rb: RigidBody3D, root: Node3D, sock: Node3D) -> void:
	var plug: RigidBody3D = p["plug"]
	m._drop_if_held(plug)
	plug.add_collision_exception_with(rb)
	plug.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	plug.freeze = true
	plug.linear_velocity = Vector3.ZERO
	plug.angular_velocity = Vector3.ZERO
	plug.global_transform = _seat_xf(root, sock)
	p["in"] = true
	p["on"] = m.own_copies.key(Z.ID)
	plug.set_meta("grab_bonus", -0.03)          # seated: a hand on the meter's lower half takes the meter, not the plug
	_attach_meta(p, rb)
	Z.probe_changed()

## "attached_meter" = the Zach 2000's body on everything of a plugged probe (body, plug, cable segments) while it is
## in, so other tools (the survey pole) can leave the meter's own probe out of their sweeps; removed when unplugged
func _attach_meta(p: Dictionary, meter) -> void:
	var nodes: Array = [p.get("body"), p.get("plug")]
	nodes.append_array((p.get("cable", {}) as Dictionary).get("segs", []))
	for n in nodes:
		if n == null or not is_instance_valid(n):
			continue
		if meter != null and is_instance_valid(meter):
			(n as Node).set_meta("attached_meter", meter)
		elif (n as Node).has_meta("attached_meter"):
			(n as Node).remove_meta("attached_meter")

## keep_hover (room reset): a probe hovering at its spawn spot keeps its plug hovering too
func unplug(p: Dictionary, keep_hover := false) -> void:
	m.own_copies.run(p["on"] if m.own_copies.has(p["on"]) else Z.ID, _unplug.bind(p, keep_hover))

func _unplug(p: Dictionary, keep_hover: bool) -> void:
	p["in"] = false
	p["leave"] = true
	_attach_meta(p, null)
	var plug = p.get("plug")
	if plug != null and is_instance_valid(plug):
		var prb := plug as RigidBody3D
		prb.remove_meta("grab_bonus")
		var body = p.get("body")
		if keep_hover and prb.has_meta("spawn_hover") and body != null and is_instance_valid(body) and (body as Node).has_meta("spawn_hover") and body != null and is_instance_valid(body) and (body as RigidBody3D).freeze:
			prb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC   # room reset: the probe hovers again, so does its plug
			prb.freeze = true
		else:
			prb.freeze = false
		var s: Dictionary = Z.st.get(Z.ID, {})
		if not s.is_empty() and is_instance_valid(s.get("body")):
			(plug as RigidBody3D).remove_collision_exception_with(s["body"])
	Z.probe_changed()

## every probe out: room reset (keep_hover: a hovering probe keeps its plug hovering) or the meter rebuilt (plugs free)
func unplug_all(keep_hover := false) -> void:
	var on: String = m.own_copies.key(Z.ID)
	for p in probes:
		if bool(p["in"]) and p["on"] == on:
			unplug(p, keep_hover)

## drop probes whose body or plug has been freed (cleared from the menu): their cable goes with the slot; free leftovers
func _forget_freed() -> void:
	var keep := []
	var changed := []
	for p in probes:
		var ok: bool = is_instance_valid(p["body"]) and is_instance_valid(p["plug"]) and not (p["body"] as Node).is_queued_for_deletion() and not (p["plug"] as Node).is_queued_for_deletion()
		if ok:
			keep.append(p)
			continue
		if bool(p["in"]):
			changed.append(p["on"])
		for n in [p["body"], p["plug"]]:
			if n != null and is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
				(n as Node).queue_free()
		for sg in (p["cable"] as Dictionary).get("segs", []):
			if is_instance_valid(sg) and not (sg as Node).is_queued_for_deletion():
				(sg as Node).queue_free()
	probes = keep
	for on in changed:
		if on == Z.ID or m.own_copies.has(on):
			m.own_copies.run(on, Z.probe_changed)

# ================================================================= the case clip
## A probe let go near the clip on the meter's left edge clips on (main.gd's seat: metas seat_in / seat_off /
## seat_basis / seat_tol, then main._try_seat on release; it rides with the meter, pockets and the survey pole's
## sleeve handle seated things); grab it to take it off. Its cable stays plugged. The clip's ring opens to the
## handle of whichever probe is in it. Like Ludlum's detector clips it holds any probe that fits it (each of the
## Zach 2000's own probes, plugged or not), one at a time: while one is in, the others are not offered the seat.
## The meter gone (cleared from the menu) a clipped probe is let go: unfrozen, it falls. The distance is measured
## from the handle point the ring holds (meta seat_pt), not the probe's origin (in the fist the handle is what you
## bring to the clip), and a held probe near the clip passes through its own meter, so the meter's case can't hold
## it off (the designer in VR: "probe click isnt working"). Snapping in plays a spring-clip snap.
## With more than one Zach 2000 out: whose clip this probe is offered (the one it is in, else the nearest).
func _clip_of(body: RigidBody3D) -> Object:
	if m.seated.has(body):
		return m.seated[body][0]
	var best: Object = null
	var bd := INF
	for e in _meters:
		var d := body.global_position.distance_squared_to((e[3] as Node3D).global_position)
		if d < bd:
			bd = d
			best = e[3]
	return best

func _clip_update(rb: RigidBody3D, root: Node3D) -> void:
	var s: Dictionary = Z.st.get(Z.ID, {})
	var clip: Dictionary = s.get("clip", {})
	var in_clip = null
	for p in probes:
		var body: RigidBody3D = p["body"]
		if m.seated.has(body):
			var host = (m.seated[body] as Array)[0]
			if not is_instance_valid(host) or (rb != null and host == rb and clip.is_empty()):
				_clip_release(body)
			elif host == rb:
				in_clip = p
	for p in probes:
		var body: RigidBody3D = p["body"]
		if rb != null and _meters.size() > 1 and _clip_of(body) != rb:
			if not m._is_held(body) or body.global_position.distance_to(rb.global_position) > 0.4:
				body.remove_collision_exception_with(rb)          # (it left this one's clip: solid to each other again)
			continue
		if rb == null or root == null or clip.is_empty() or (in_clip != null and in_clip != p):
			if body.has_meta("seat_in") and (not is_instance_valid(body.get_meta("seat_in")) or body.get_meta("seat_in") == rb):
				body.remove_meta("seat_in")               # the meter gone, or the clip taken by another probe
			continue
		var c := clip_fit(p)
		var seat: Transform3D = root.transform * (c["xf"] as Transform3D)
		if not body.has_meta("seat_in") or body.get_meta("seat_in") != rb 				or not (body.get_meta("seat_off", Vector3.INF) as Vector3).is_equal_approx(seat.origin):
			body.set_meta("seat_in", rb)
			body.set_meta("seat_off", seat.origin)
			body.set_meta("seat_basis", seat.basis)
			body.set_meta("seat_tol", CLIP_TOL)
		body.set_meta("seat_pt", c["pt"])
		var hd := body.to_global(c["pt"]).distance_to(rb.global_transform * (seat * (c["pt"] as Vector3)))
		if in_clip == p:
			body.set_meta("keep_exception", true)       # taken off: no kick from the meter it sat inside
		elif m._is_held(body) and hd < CLIP_NEAR:
			body.add_collision_exception_with(rb)      # brought to the clip: the case doesn't hold it off the ring,
			body.add_collision_exception_with(p["plug"])          # nor its own plug in the socket
			body.set_meta("keep_exception", true)
		elif body.has_meta("keep_exception") and not m._is_held(body) and hd > 0.3:
			body.remove_meta("keep_exception")
			body.remove_collision_exception_with(rb)
	var now: Object = in_clip["body"] if in_clip != null else null
	if now != null and now != s.get("clip_last") and rb != null:
		_snap(rb)
	if not s.is_empty():
		s["clip_last"] = now
	if clip.is_empty() or s.get("model") == null:
		return
	if in_clip == null:
		s["model"].fit_clip(clip, 0.0, 0.0)
	else:
		var cf: Dictionary = clip_fit(in_clip)
		s["model"].fit_clip(clip, float(cf["r"]), float(cf["extra"]))

## The clip's snap: a stainless spring clip closing on a handle - a sharp tick (the lips passing the widest point)
## and a short bright ring of the strap (~3.4 kHz, 6.9 kHz), ~40 ms, on the meter.
func _snap(rb: Node3D) -> void:
	clip_snaps += 1
	if _snap_wav == null:
		var rate := 22050
		var n := int(rate * 0.045)
		var data := PackedByteArray()
		data.resize(n * 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in n:
			var t := float(i) / rate
			var v := (rng.randf() * 2.0 - 1.0) * exp(-t * 900.0) * 0.7 \
				+ (sin(TAU * 3400.0 * t) * 0.35 + sin(TAU * 6900.0 * t) * 0.15) * exp(-t * 140.0)
			data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
		_snap_wav = AudioStreamWAV.new()
		_snap_wav.format = AudioStreamWAV.FORMAT_16_BITS
		_snap_wav.mix_rate = rate
		_snap_wav.data = data
	var ap := AudioStreamPlayer3D.new()
	ap.stream = _snap_wav
	ap.volume_db = -10.0
	ap.unit_size = 1.5
	rb.add_child(ap)             # on the meter: never a stray child of main
	ap.play()
	ap.finished.connect(ap.queue_free)

## out of a clip whose meter is gone: unseated, unfrozen (it falls), no seat to return to
func _clip_release(body: RigidBody3D) -> void:
	m.seated.erase(body)
	if body.has_meta("seat_in"):
		body.remove_meta("seat_in")
	if body.has_meta("keep_exception"):
		body.remove_meta("keep_exception")
	if not m._is_held(body) and not body.has_meta("pocket") and not body.has_meta("on_pole"):
		body.freeze = false
		body.sleeping = false

## In the clip: placed on the physics tick too (the meter moved by a hand or the pole: no lag, no jitter).
func _clip_ride(body: RigidBody3D) -> void:
	if not m.seated.has(body) or m._is_held(body):
		return
	var host = m.seated[body][0]
	if not body.has_meta("z2k_probe") or not is_instance_valid(host) or not (host as Node).has_meta("title") 			or String(host.get_meta("title")) != "Zach 2000 (ЗАК-2000)":
		return
	body.global_transform = (host as Node3D).global_transform * Transform3D(body.get_meta("seat_basis", Basis()), m.seated[body][1])

## Where probe p sits in the clip, in the meter's model frame: {"xf": body -> model, "r": handle radius, "extra": the
## neck lengthened so nothing of the probe is inside the case}. The handle (its grip slice) in the ring along the case,
## head toward the bottom end, window facing out (-x).
func clip_fit(p: Dictionary) -> Dictionary:
	if p.has("clip"):
		return p["clip"]
	var body: RigidBody3D = p["body"]
	var g: Transform3D = body.get_meta("handle_grip", body.get_meta("grip"))
	var gi := g.affine_inverse()
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var pts: Array = []
	var inv := body.global_transform.affine_inverse()
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		var xf: Transform3D = inv * (mi as Node3D).global_transform
		for si in mesh.get_surface_count():
			var vs: PackedVector3Array = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for v in vs:
				var vb: Vector3 = xf * v
				pts.append(vb)
				var q: Vector3 = gi * vb
				if absf(q.y) < HANDLE_SLICE:
					lo = lo.min(q)
					hi = hi.max(q)
	if lo.x == INF:
		lo = Vector3(-0.012, -HANDLE_SLICE, -0.012)
		hi = -lo
	var rh := maxf(hi.x - lo.x, hi.z - lo.z) * 0.5
	var c_b: Vector3 = g * Vector3((hi.x + lo.x) * 0.5, 0.0, (hi.z + lo.z) * 0.5)
	var a_b: Vector3 = g.basis.y.normalized()                 # along the handle toward the head
	var w := Vector3.DOWN                                      # the window (every Zach 2000 probe: body -y)
	var wp := w - a_b * a_b.dot(w)
	if wp.length() < 0.2:
		wp = g.basis.z.normalized() - a_b * a_b.dot(g.basis.z.normalized())
	wp = wp.normalized()
	var ux := -wp
	var uy := -a_b
	var fr := Basis(ux, uy, ux.cross(uy).normalized())         # model axes in the body frame
	var mb := fr.transposed()
	var xf := Transform3D(mb, Vector3(MD.clip_ring_x(rh), MD.CLIP_Y, 0.0) - mb * c_b)
	# nothing of it inside the case (a wide head beside the case): the neck gets longer by what it takes
	var extra := 0.0
	for v in pts:
		var q: Vector3 = xf * (v as Vector3)
		if q.y > -MD.L * 0.5 - 0.002 and q.y < MD.L * 0.5 + 0.002:          # (beside the case, never over a face)
			extra = maxf(extra, q.x - (-MD.W * 0.5 - 0.0015))
	xf.origin.x -= extra
	p["clip"] = {"xf": xf, "r": rh, "extra": extra, "pt": c_b}     # pt: the handle point the ring holds (body frame)
	return p["clip"]

# ================================================================= measuring
## NaI(Tl) energy dependence (research: lab_batch_A.md §1). keV, µ/ρ (cm²/g, no coherent) for NaI and Al, µen/ρ for
## air (rounded NIST XCOM / X-ray mass-energy-absorption values; the I K-edge at 33.2 keV)
const NAI_E := [15.0, 20.0, 30.0, 33.1, 33.3, 40.0, 50.0, 60.0, 80.0, 100.0, 150.0, 200.0, 300.0, 400.0, 500.0, 662.0, 800.0, 1000.0, 1250.0, 1500.0, 2000.0, 3000.0]
const NAI_MU := [49.0, 22.5, 7.6, 5.9, 32.5, 19.6, 10.9, 6.6, 3.1, 1.72, 0.60, 0.31, 0.155, 0.112, 0.094, 0.077, 0.068, 0.058, 0.052, 0.047, 0.041, 0.036]
const AL_MU := [7.9, 3.4, 1.1, 0.85, 0.84, 0.53, 0.35, 0.27, 0.20, 0.17, 0.138, 0.122, 0.104, 0.093, 0.084, 0.074, 0.067, 0.061, 0.055, 0.050, 0.043, 0.036]
const AIR_MUEN := [1.33, 0.539, 0.154, 0.118, 0.117, 0.0683, 0.041, 0.0304, 0.0241, 0.0233, 0.025, 0.0267, 0.0287, 0.0295, 0.0297, 0.0293, 0.0288, 0.0279, 0.0267, 0.0255, 0.0235, 0.0206]
const NAI_RHO := 3.67
const NAI_AL_CM := 0.08                  # the front face (ESTIMATED 0.8 mm Al)
var _nai_cache := {}

static func _lerp_tab(tab: Array, e: float) -> float:
	if e <= float(NAI_E[0]):
		return float(tab[0])
	for i in range(1, NAI_E.size()):
		if e <= float(NAI_E[i]):
			var e0 := float(NAI_E[i - 1])
			var e1 := float(NAI_E[i])
			# log-log between the table points (attenuation is a power law in between)
			var t := log(e / e0) / log(e1 / e0)
			return exp(lerpf(log(float(tab[i - 1])), log(float(tab[i])), t))
	return float(tab[tab.size() - 1])

## counts per photon of energy e (keV) in a crystal t cm thick, face on, behind the Al face; 0 below thr
static func nai_eff(e: float, t: float, thr: float) -> float:
	if e < thr:
		return 0.0
	return (1.0 - exp(-_lerp_tab(NAI_MU, e) * NAI_RHO * t)) * exp(-_lerp_tab(AL_MU, e) * 2.70 * NAI_AL_CM)

## counts per unit dose from a set of lines [[keV, intensity], ...]: Σ I ε(E) / Σ I E µen(E). Lines under 30 keV (Am-241's
## 17 keV Np L X-rays and the like) are taken as stopped in the source's own capsule: in neither sum (ESTIMATED)
static func nai_resp(lines: Array, t: float, thr: float) -> float:
	var c := 0.0
	var dd := 0.0
	for l in lines:
		var e := float(l[0])
		var w := float(l[1])
		if e < 30.0:
			continue
		c += w * nai_eff(e, t, thr)
		dd += w * e * _lerp_tab(AIR_MUEN, e)
	return c / dd if dd > 0.0 else 0.0

## A field part's count rate per µSv/h relative to the game's Cs-137 (1.0 = as calibrated). The X-ray tube by its live
## spectrum; a source by its "peaks"; anything without lines (soil, a factory patch without a spec) 1.0.
func nai_factor(key: String, t: float, thr: float) -> float:
	var ref: float = _nai_cache.get("|ref", -1.0)
	if ref < 0.0:
		ref = nai_resp(m.SOURCES["cs137"]["peaks"], t, thr)
		_nai_cache["|ref"] = ref
	if key == "tube":
		# the tube's spectrum changes with its kV / filter: worked out again at most twice a second
		var tc = _nai_cache.get("|tube")
		if tc != null and Time.get_ticks_msec() - int(tc[1]) < 500:
			return float(tc[0])
		var lines := []
		var sh: PackedFloat32Array = m.tube_shape
		for i in sh.size():
			if sh[i] > 0.0:
				lines.append([m._bin_energy(i + 0.5), sh[i]])
		var tf := nai_resp(lines, t, thr) / ref if not lines.is_empty() else 1.0
		_nai_cache["|tube"] = [tf, Time.get_ticks_msec()]
		return tf
	if _nai_cache.has(key):
		return _nai_cache[key]
	var spec: Dictionary = m.SOURCES.get(key, {})
	if spec.is_empty() and m.emitters.has(key) and is_instance_valid(m.emitters[key]):
		spec = m.SOURCES.get(String((m.emitters[key] as Node).get_meta("spec", key)), {})
	var pk: Array = spec.get("peaks", [])
	var fct := nai_resp(pk, t, thr) / ref if not pk.is_empty() else 1.0
	_nai_cache[key] = fct
	return fct

## counts per second the plugged probe's tube sees (its own field query: a second detector)
func probe_n(p: Dictionary) -> float:
	var sn = p.get("sensor")
	if sn == null or not is_instance_valid(sn):
		return 0.0
	var d: Dictionary = p["def"]
	var pos: Vector3 = (sn as Node3D).global_position
	var f: Dictionary = m.field_at(pos, float(d["thr"]), Vector3.ZERO, float(d.get("win", -1.0)))
	var gd := float(f["dose"])
	if d.has("nai"):
		# a thin NaI crystal counts photons: each source's share by its own lines (Cs-137 = 1; background as Cs-137)
		var pts: Dictionary = f["parts"]
		for k in pts:
			gd += float(pts[k]) * (nai_factor(String(k), float(d["nai"]), float(d["thr"])) - 1.0)
	var n := gd * float(d["sens"]) + float(f["beta"]) * float(d.get("beta", 0.0)) + float(f["sbeta"]) * float(d.get("soft", 0.0)) + float(f["hbeta"]) * float(d.get("hbeta", 0.0))
	if float(d.get("alpha", 0.0)) > 0.0:
		n += float(m._alpha_at(pos, false)) * float(d["alpha"])
	if m.batch_a and m.batch_a.care and p.has("body") and is_instance_valid(p["body"]):
		n *= m.batch_a.care.body_factor(p["body"], n, 0.1)        # a broken probe (meter_care.gd)
	return n
