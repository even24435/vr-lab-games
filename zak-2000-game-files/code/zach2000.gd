extends Node
## Zach 2000 (ЗАК-2000): the designer's own dream meter (research with sources
## (notes)). A SOEKS-shaped white handheld (models/zach2000_model.gd), all Russian, with
## exactly two detectors (the designer, 2026-12-06: "just the beta-1-1 on the counter and the neutron pin diode at the very top"):
##   - a Бета-1-1 mica end-window GM behind the back mesh: the gamma channel, 3.3 cps per µSv/h Cs-137
##     (96-144 imp/µR, consensus-group), 100 µs (td-automatika). It is read through main.gd's _tick_meters (DET
##     "zach2000"): the betas and alphas that get through the mesh are counted like everything else and shown as gamma
##     dose. Nothing separates them (the designer: "it just counts it as that gamma because nothing is perfect").
##     Up to 1 mSv/h it counts pulses (the meter corrects its own 100 µs dead time). Above that it changes to
##     TIME-TO-COUNT (research §12: Canberra GP-series TTC probes, US 5206513, the 2026 J306 paper): after each pulse
##     the HV is dropped for 1.5 ms (active quench, the tube fully recovers), re-applied, and the time to the next
##     pulse is measured; the true rate is 1 / (mean wait - avalanche delay). No dead-time pile-up, so the one tube
##     reaches 1 Sv/h. This top end is GAME PHYSICS for the designer's dream meter (no real Бета-1-1 instrument does it).
##     The avalanche delay (0.5 µs) and its 4 % calibration error are ESTIMATED; they make it over-read a little near
##     the top (measured in tests/zach2000_test.gd: +3 % at 0.5 Sv/h, +5 % at 0.9 Sv/h), as a real TTC tube does when
##     the wait gets that short.
##     The Бета-1-1 is read 10 times a second (this script calls main._tick_meters for it, like the probe's own query),
##     not only on main.gd's staggered round (~2 Hz with many meters out), so a quick pass over a source is caught.
##   - a neutron PIN diode under a ¹⁰B converter at the very top end of the case: (n,α) gives 1.47 MeV alphas + 0.84 MeV
##     ⁷Li, far above what gamma Compton electrons leave in a thin silicon layer, so a pulse-height threshold rejects
##     gamma completely. It reads its own neutron dose rate (field_at "ndose"), to 2 Sv/h. Sensitivity / dead time
##     ESTIMATED.
## (The built-in СБМ-21 high-range tube was removed by the designer on 2026-12-06; the pancake is now one of four plug-in
## probes, below.)
## The display is calibrated on pure Cs-137 gamma: true rate / sensitivity.
## Clicks: the approved MKS click (sounds/mks_click.pcm), pitched up 12 % with a sharper attack. Timing copies the designer's
## own recording of his MKS-01SA1M above 70 µSv/h (Downloads/above 70usv mks.MP3, analysed in the research note §8):
## its sound routine runs on a ~51 ms frame clock and gives at most one click per frame that had a count, so at high
## rates it becomes a steady ~20 Hz motorboat "du-go-du-go" whose loudness swells in two humps every ~23 frames
## (~1.2 s), with a faint pre-tick at the top of each hump. Low rates stay single random clicks (most frames empty).
## From 100 µSv/h to 20 mSv/h (and gently on, capped) the throb gets ~20 % faster and the click ~10 % higher, smooth on
## a log scale (the designer: "starts to go higher and faster the higher the radiation"); below 100 µSv/h it is unchanged.
## Alarm sounds: only over-range (the designer, 2026-12-06: "stop the alarm thing completely", then the overload back "a bit
## like RadiaCode's"): his RadiaCode max-out recording (sounds/rc_maxout.ogg) then the MKS overload "voice"
## (sounds/mks_overload.ogg), both pitched down to OL_PITCH, looping while over-range and held; the clicks go on under
## it. The other thresholds only show on the LCD (ПРЕВЫШЕН ПОРОГ / НЕЙТРОНЫ! / ПОРОГ ДОЗЫ). Keys give a 30 ms tick.
## The back has a Radiascan-701-style filter shutter over the Бета-1-1 window (research §14): slid open (the default,
## the designer's "it just counts it as that gamma") the betas and alphas through the mesh are counted as gamma; closed, its
## steel filter plate stops them and the reading is the true gamma. Use it to slide it (two detents, open / closed),
## with the OTHER hand: the hand holding the meter can't work it or the keys with its trigger (main._find_interact
## "not_by_holder" / "not_by_holder_trigger"; the keys still take that hand's fingertip), and the LCD shows "β ЗАКР."
## in the bottom-left corner while it is closed.
## LEDs (front, in the window recess, emission only): left flashes with every α β γ count of the detector that is
## reading (green < 100 µSv/h, red from 100), right with every neutron count (green <= 1 cps, red above); above
## LED_FUSE cps the flashes would fuse, so the LED just stays lit. The LCD's bottom-right corner shows neutron cps / Sv/h.
## External probes (zach2000_probes.gd, a data table: see "HOW TO ADD A PROBE" there; four now: pancake, white
## Бета-1-1, СБТ-10А, high-range ВД): each its own METERS item on a cable with a plug. Plugged into the socket in the
## bottom end, ONLY THE PROBE READS (the designer, 2026-12-07): the meter's own Бета-1-1 is out (no counts, clicks, LED,
## reading or gamma dose) and the main screen is ЗОНД (the probe's reading in Р units, its own over-range; РЕЖИМ goes
## ЗОНД / ДОЗА / ПОРОГ). Unplugged, back to ГАММА with the Бета-1-1 starting afresh. The neutron PIN diode is a separate
## detector and reads either way. A fresh probe shows "---" (НАБОР) until it has 5 counts.
## Field queries run on one fixed-phase clock: the Бета-1-1 or the probe 10 / s (phase 0 / +33 ms), the PIN diode
## 5 / s (+66 ms), none while the meter is put away (main.gd's staggered round skips it: "self_tick").
## Over-range indications clear only after 1 s below 0.97 x their limit (no on/off chatter right at the limit).
## Wiring: meters5.gd (IDS "zach2000") creates this node and passes build / reset_all through.

const MD := preload("res://models/zach2000_model.gd")
const Face := preload("res://zach2000_face.gd")
const Probes := preload("res://zach2000_probes.gd")
const ID := "zach2000"

const S_LO := 3.3                        # Бета-1-1, cps per µSv/h Cs-137
const TAU_LO := 100.0e-6
const TTC_HOLD := 1.5e-3                 # s the HV stays low after each pulse in time-to-count (Canberra: 1.5-2 ms)
const TTC_DELAY := 0.5e-6                # s avalanche formation delay after re-arming (ESTIMATED)
const TTC_DELAY_CAL := 0.52e-6           # what the meter subtracts: its calibration is 4 % off (ESTIMATED)
const S_N := 1.0                         # PIN diode, counts per µSv/h neutron (ESTIMATED)
const TAU_N := 0.5e-6
const G_MAX := 1.0e6                     # µSv/h: 1 Sv/h gamma
const N_MAX := 2.0e6                     # µSv/h: 2 Sv/h neutron
const SW_UP := 1000.0                    # µSv/h: pulse counting -> time-to-count
const SW_DN := 700.0
const THR_STEPS := [0.3, 1.0, 3.0, 10.0, 30.0, 100.0, 1000.0, 10000.0]      # µSv/h
const THR_DEF := 3
const N_THR := 10.0                      # µSv/h neutron alarm
const DOSE_THR := 1000.0                 # µSv dose alarm (1 mSv)
const MODES := ["gamma", "probe", "dose", "thr"]      # "probe" only while a probe is plugged in
const PITCH := 1.12                      # the click and the overload recording, a bit higher than the MKS
const FRAME_T := 0.051                   # MKS sound frame (s): 50-52 ms between clicks in the designer's recording
const FRAME_MIN := 0.040                 # the frame clock speeds up a little with log(rate), to here
## per-frame click loudness over one cycle, read off the recording (peak 0.33 = 1.0): two swells, a deep and a shallow dip
const CONTOUR := [0.29, 0.41, 0.60, 0.68, 0.85, 0.89, 1.0, 0.97, 0.76, 0.87, 0.59, 0.51, 0.56, 0.66, 0.83, 0.86, 0.98, 0.94, 1.0, 0.91, 0.69, 0.75, 0.51]
const PRE_TICK := [7, 19]                # frames with the faint tick 10.6 ms before the click (top of each swell)
const DOUBLE := 11                       # the shallow dip: the click comes 11 ms early and a second follows 11.7 ms later
const LED_ON := 0.040                    # s an LED stays lit per count
const LED_RED_AT := 100.0                # µSv/h: left LED turns red
const N_LED_RED := 1.0                   # neutron cps: right LED red above
const LVL_LO := 100.0                    # µSv/h: the throb starts to rise here ...
const LVL_HI := 20000.0                  # ... and is +RISE_SPD faster, +RISE_PITCH higher here (then on to LVL_CAP)
const LVL_CAP := 1.3                     # rise capped at 1.3x the 100 µSv/h -> 20 mSv/h step (~200 mSv/h)
const RISE_SPD := 0.20
const RISE_PITCH := 0.10
const LED_FUSE := 25.0                   # cps: above this the 40 ms flashes would run together: the LED stays lit
const OVER_CLR := 0.97                   # over-range clears once below this x its limit for OVER_DWELL s
const OVER_DWELL := 1.0
const PR_MIN_N := 5.0                    # counts a probe channel collects after a restart before it shows a reading
const FEED_MAX := 1024                   # frames written per _feed at most (no burst after the stream ran dry)
const OL_PITCH := 0.88                   # the two overload recordings, a bit lower than the real ones
const OL_GAP := [0.3, 1.0]               # s after the RadiaCode burst, after the MKS voice
const N_VAR := 7                         # pre-resampled click pitches across the rise (cheap: no per-click resampling)

var m                                    # main.gd
var M3                                   # meters3.gd
var st := {}
var P                                    # zach2000_probes.gd: the external probes and the plug / socket

func setup(main) -> void:
	m = main
	M3 = main.meters3
	name = "Zach2000"
	P = Probes.new()
	add_child(P)
	P.setup(main, self)
	if OS.get_environment("ZACH_TEST") != "" or OS.get_environment("ZACH_DEMO") != "":
		(func():
			var t: Node = load("res://tests/zach2000_test.gd").new()
			add_child(t)
			t.call("run", m)).call_deferred()

func reset_all() -> void:
	m.own_copies.every(ID, _reset_one)

func _reset_one() -> void:
	if st.has(ID) and st[ID].has("reset"):
		(st[ID]["reset"] as Callable).call()

func _process(dt: float) -> void:
	if m != null:
		m.own_copies.every(ID, _step.bind(dt))

func _step(dt: float) -> void:
	if not st.has(ID):
		return
	var s: Dictionary = st[ID]
	if not m.meters.has(ID) or not is_instance_valid(s.get("body")):
		st.erase(ID)
		return
	update(s, m.meters[ID], dt)

# ================================================================= build
func build(pos: Vector3) -> void:
	if st.has(ID):
		st.erase(ID)
	var model = MD.new()
	var root: Node3D = model.build()
	var clip: Dictionary = model.build_clip(root)          # the probe clip on the left edge (zach2000_probes.gd)
	var rb := M3._mount(pos, MD.SIZE, 0.12, root, model.colliders()) as RigidBody3D
	rb.name = "Zach2000"
	rb.set_meta("title", "Zach 2000 (ЗАК-2000)")
	# held like a phone (the designer): upright in the palm, the screen to your face, fingers round the back and one long
	# side, the thumb on the other (model +y -> body -z: the top; model +z -> body +y: the screen)
	# (the screen turned 35 deg about the long axis toward the fingers' side, as a phone is tilted to the thumb: held
	# square on, the thumb lay across the screen's lower half - 5 of its keep-clear zones hidden; 15-25 deg, 1-5)
	rb.set_meta("grip", m.grip_from_ctrl(Vector3(0, 0, 0.02), Vector3(0, 0, -1), Vector3(0, 0.94, -0.34), Vector3.UP, Basis(Vector3(0, 0.94, -0.34), deg_to_rad(35.0)) * Vector3(0, 0.34, 0.94)))
	rb.set_meta("grip_one_way", true)
	var disp := root.find_child("Display", true, false) as MeshInstance3D
	var fv := _face_vp(rb, MD.DISPLAY_PX)
	var hold := disp.get_parent() as Node3D
	var q := QuadMesh.new()
	q.size = MD.DISPLAY_SIZE
	m._mi(hold, q, disp.position + Vector3(0, 0, 0.0001), fv[1])
	m._mi(hold, q, disp.position + Vector3(0, 0, 0.0009), m.glass_mat(0.03, 0.0))
	disp.visible = false
	var hints := {"Left": "РЕЖИМ: гамма / доза / порог", "Mid": "ВКЛ · ПОДСВ. (три раза быстро: выкл.)", "Right": "ЗВУК (в ДОЗА: сброс, в ПОРОГ: изменить)"}
	for k in MD.KEYS:
		var kn := root.find_child("Key_" + k, true, false) as Node3D
		var z: Area3D = m.interact_zone(kn, Vector3(0.017 if k == "Mid" else 0.011, 0.011, 0.011), Vector3(0, 0, 0.002), "call")
		z.set_meta("call_target", self)
		z.set_meta("call_method", "key")
		z.set_meta("call_arg", k)
		z.set_meta("press_dir", Vector3(0, 0, -1))
		z.set_meta("hint", hints[k])
		z.set_meta("not_by_holder_trigger", rb)     # the holding hand's 6 cm trigger sphere reaches the keys: other hand / fingertip
	m._register(ID, root.find_child("Sensor", true, false) as Node3D, [rb], {"face": fv[0], "needle": null, "clicker": {}, "self_tick": true})
	# the filter shutter on the back: a use zone on it slides it between its two detents
	var shn := root.find_child("Shutter", true, false) as Node3D
	if shn != null:
		var sz: Area3D = m.interact_zone(shn, Vector3(MD.SHUT_SIZE.x, MD.SHUT_SIZE.y, 0.008), Vector3(0, 0, MD.SHUT_Z - 0.002), "call")
		sz.set_meta("call_target", self)
		sz.set_meta("call_method", "shutter")
		sz.set_meta("call_arg", "")
		sz.set_meta("press_dir", Vector3(0, -1, 0))
		sz.set_meta("hint", "ШТОРКА: γ ЗАКР. / β ОТКР. (другой рукой)")
		sz.set_meta("not_by_holder", rb)           # the holding hand's trigger / fingertip sits right over it (review)
	M3._takeapart(ID, rb, root, model, "ЗАК-2000")
	# sound: our own generator (clicks + alarms) and the overload recording on a player
	var pb: AudioStreamGeneratorPlayback = m.make_stream(rb, -3.0)
	var base: PackedFloat32Array = m.pcm_wave("res://sounds/mks_click.pcm", 0.75, PackedFloat32Array())
	if base.is_empty():
		base = m.plonk_wave()
	var click := derive_click(base, PITCH)
	var ols := []
	for path in ["res://sounds/rc_maxout.ogg", "res://sounds/mks_overload.ogg"]:
		var p := AudioStreamPlayer3D.new()
		var ost := AudioStreamOggVorbis.load_from_file(path)
		if ost != null:
			ost.loop = false
			p.stream = ost
		p.pitch_scale = OL_PITCH
		p.volume_db = 2.0
		p.unit_size = 3.0
		rb.add_child(p)
		ols.append(p)
	var leds := {}
	for k in ["L", "R"]:
		var ln := root.find_child("LED_" + k, true, false) as Node3D
		if ln != null:
			var lt = ln.find_child("LEDLight", true, false)
			if lt != null and m.QUEST:
				lt.queue_free()                    # Quest: the emission is enough, no per-LED light
				lt = null
			leds[k] = {"mat": ln.get_meta("mat"), "light": lt, "t": 0.0, "lit": false, "col": Color.BLACK}
	var s := {"id": ID, "body": rb, "root": root, "socket": root.find_child("ProbeSocket", true, false), "clip": clip, "model": model, "face": fv[0], "pb": pb, "wvar": click_variants(click),
		"beep": key_tick(m.MIX_RATE), "ols": ols, "shut_node": shn, "shut": true, "pin": root.find_child("PinDiode", true, false), "leds": leds,
		"buf_cap": int(m.MIX_RATE * (0.25 if m.QUEST else 0.12))}
	s["reset"] = func() -> void:
		_reset(s)
		P.unplug_all(true)
		set_shutter(s, false, true)
	P.unplug_all()
	st[ID] = s
	s["reset"].call()

func _face_vp(body: Node3D, px: Vector2i) -> Array:
	var vp := SubViewport.new()
	vp.size = px
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	body.add_child(vp)
	var face = Face.new()
	face.kind = "zach"
	face.size = Vector2(px)
	vp.add_child(face)
	var sh := Shader.new()
	sh.code = m.FACE_SHADER
	var mt := ShaderMaterial.new()
	mt.shader = sh
	mt.set_shader_parameter("tex", vp.get_texture())
	return [face, mt, vp]

func _reset(s: Dictionary) -> void:
	# spawns switched on, in ГАММА, sound on, backlight off, warmed up (a dark meter read as broken: the designer)
	s.merge({"on": true, "boot": 9.0, "mode": 0, "snd": true, "bl": false, "thr_i": THR_DEF, "mids": [], "t": 0.0,
		"ch": {"lo": _chan(m.BACKGROUND * S_LO), "ttc": _ttc_chan(m.BACKGROUND * S_LO), "n": _chan(0.0), "pr": _chan(0.0), "prt": _ttc_chan(0.0)},
		"pr_v": 0.0, "pr_over": false, "pr_force": true, "pr_n": 0.0, "pr_meas": 0.0, "pr_id": "", "pr_c": 0.0, "pr_ttc": false, "pr_dw": 0.0,
		"ttc_on": false, "ttc_dw": 0.0, "gamma": m.BACKGROUND, "neut": 0.0, "dose_g": 0.0, "dose_n": 0.0, "life": 0.0,
		"n_ndose": 0.0, "over": false, "n_over": false, "al": "", "lvl": 0.0, "ov_t": 0.0, "ov_i": 0, "sch": {},
		"tail": PackedFloat32Array(), "beep_pos": -1, "shown": "", "upd": 1.0, "clicks": 0, "rate_aud": 0.0,
		"led_q": PackedFloat32Array(), "led_force": {}, "fed_t": -9.0}, true)
	for k in (s.get("leds", {}) as Dictionary):
		_led_set(s["leds"][k], false, Color.BLACK)
	_over_sound(s, false, 0.0)

## One counting channel: est = averaged cps (as the meter sees it, before dead-time correction), the 1 s bucket
static func _chan(cps0: float) -> Dictionary:
	return {"est": cps0, "tau": 2.0, "bn": 0.0, "bt": 0.0, "nc": 0.0}

## The time-to-count channel: est = true cps worked out from the waits, k / sw = samples and summed waits this second
static func _ttc_chan(cps0: float) -> Dictionary:
	return {"est": cps0, "tau": 2.0, "k": 0.0, "sw": 0.0, "bt": 0.0, "kr": 0.0}

# ================================================================= the shutter
## closed: the steel filter plate over the window, no beta or alpha reaches the tube (the Radiascan's "metal filter"
## numbers: win 1000 mg/cm², beta and alpha 0); open: the plain DET (mesh only)
func set_shutter(s: Dictionary, closed: bool, instant := false) -> void:
	if bool(s.get("shut", false)) == closed and not instant:
		return
	s["shut"] = closed
	if m.meters.has(ID):
		if closed:
			m.meters[ID]["det_over"] = {"beta": 0.0, "alpha": 0.0, "soft": 0.0, "win": 1000.0}
		else:
			m.meters[ID].erase("det_over")
	var n = s.get("shut_node")
	if n != null and is_instance_valid(n):
		var y: float = MD.SHUT_CLOSED_Y if closed else MD.SHUT_OPEN_Y
		if instant:
			(n as Node3D).position.y = y
		else:
			var tw := (n as Node3D).create_tween()
			tw.tween_property(n, "position:y", y, 0.25).set_trans(Tween.TRANS_SINE)

func shutter(_arg = null) -> void:
	if st.has(ID):
		set_shutter(st[ID], not bool(st[ID]["shut"]))

# ================================================================= keys
func key(k: String) -> void:
	if not st.has(ID):
		return
	var s: Dictionary = st[ID]
	s["upd"] = 1.0
	if not s["on"]:
		# a fourth quick press right after the triple press does not turn it straight back on
		if k == "Mid" and float(s["t"]) - float(s.get("off_t", -9.0)) > 1.0:
			# a fresh start (no old reading or over-range), keeping dose, threshold, sound and the backlight
			var keep := {}
			for kk in ["dose_g", "dose_n", "life", "up", "thr_i", "snd", "bl", "t"]:
				keep[kk] = s[kk] if s.has(kk) else null
			_reset(s)
			for kk in keep:
				if keep[kk] != null:
					s[kk] = keep[kk]
			probe_changed()
			s["on"] = true
			s["boot"] = 0.0
		return
	if float(s["boot"]) < 1.5:
		return
	s["beep_pos"] = 0                                        # the key tick
	match k:
		"Left":
			# probe plugged: ЗОНД / ДОЗА / ПОРОГ (the meter's own tube is out); none: ГАММА / ДОЗА / ПОРОГ
			var skip := "gamma" if not P.plugged().is_empty() else "probe"
			s["mode"] = (int(s["mode"]) + 1) % MODES.size()
			if MODES[int(s["mode"])] == skip:
				s["mode"] = (int(s["mode"]) + 1) % MODES.size()
		"Mid":
			# off: the middle key three times within 1.5 s (held on the real kind of meter)
			var pr: Array = s["mids"]
			pr.append(float(s["t"]))
			while pr.size() > 0 and float(s["t"]) - float(pr[0]) > 1.5:
				pr.pop_front()
			if pr.size() >= 3:
				# just off: dose, threshold, sound and the probe channels stay (the first two presses' backlight
				# toggles cancel out)
				s["on"] = false
				s["mids"] = []
				s["off_t"] = float(s["t"])
				return
			s["bl"] = not s["bl"]
		"Right":
			match MODES[int(s["mode"])]:
				"dose":
					s["dose_g"] = 0.0
					s["dose_n"] = 0.0
					s["life"] = 0.0
				"thr":
					s["thr_i"] = (int(s["thr_i"]) + 1) % THR_STEPS.size()
				_:
					s["snd"] = not s["snd"]

## a probe went in or came out (zach2000_probes.gd): out while in ЗОНД, back to ГАММА; in, a fresh probe reading
func probe_changed() -> void:
	if not st.has(ID):
		return
	var s: Dictionary = st[ID]
	var pp: Dictionary = P.plugged()
	if pp.is_empty() and MODES[int(s["mode"])] == "probe":
		s["mode"] = 0
	elif not pp.is_empty() and MODES[int(s["mode"])] == "gamma":
		s["mode"] = MODES.find("probe")
	if pp.is_empty():
		# the meter's own tube back in: a fresh start at background
		var ch: Dictionary = s["ch"]
		_restart(ch["lo"], m.BACKGROUND * S_LO)
		ch["ttc"] = _ttc_chan(m.BACKGROUND * S_LO)
		s["ttc_on"] = false
		s["ttc_dw"] = 0.0
		s["gamma"] = m.BACKGROUND
		s["over"] = false
		s["over_lo"] = 0.0
	s["pr_force"] = true
	s["pr_id"] = String((pp.get("def", {}) as Dictionary).get("id", ""))
	_restart(s["ch"]["pr"], 0.0)
	s["ch"]["prt"] = _ttc_chan(0.0)
	s["pr_v"] = 0.0
	s["pr_c"] = 0.0
	s["pr_n"] = 0.0
	s["pr_meas"] = 0.0
	s["pr_ttc"] = false
	s["pr_dw"] = 0.0
	s["pr_over"] = false
	s["pr_over_lo"] = 0.0
	s["pr_gather"] = true
	s["upd"] = 1.0

# ================================================================= measuring
static func dtc(cps: float, tau: float) -> float:
	return cps / maxf(1.0 - cps * tau, 0.05)

## Count for dt at the expected measured rate; once a second fold the bucket into the running average. The averaging
## time grows at low rates (~80 counts, 1-25 s) and a 1 s bucket far off the average restarts it (a new source).
func _count(c: Dictionary, meas: float, dt: float) -> void:
	var k := float(m.poisson(meas * dt))
	c["bn"] = float(c["bn"]) + k
	c["nc"] = float(c.get("nc", 0.0)) + k                    # counts since the last restart
	c["bt"] = float(c["bt"]) + dt
	if float(c["bt"]) < 1.0:
		return
	var smp := float(c["bn"]) / float(c["bt"])
	var est := float(c["est"])
	var sig := sqrt(maxf(est, 0.5) / float(c["bt"]))
	if absf(smp - est) > 4.0 * sig + 1.0:
		est = smp
		c["tau"] = 1.0
	else:
		var tau := clampf(80.0 / maxf(est, 0.01), 1.0, 25.0)
		c["tau"] = minf(float(c["tau"]) + float(c["bt"]), tau)
		est = lerpf(est, smp, 1.0 - exp(-float(c["bt"]) / float(c["tau"])))
	c["est"] = est
	c["bn"] = 0.0
	c["bt"] = 0.0

## time-to-count samples per second at a true rate n: one per (hold + wait)
static func ttc_rate(n: float, hold := TTC_HOLD, delay := TTC_DELAY) -> float:
	return 1.0 / (hold + 1.0 / maxf(n, 1.0e-3) + delay)

## Time-to-count for dt at true rate n: k re-arms, each waiting Exp(1/n) + the avalanche delay; once a second the
## mean wait gives a rate sample 1 / (W - delay_cal), averaged like _count (to ~1600 samples, 1-25 s).
## hold / delay / cal default to the meter's own Бета-1-1; an external probe passes its own tube's.
func _ttc(c: Dictionary, n: float, dt: float, hold := TTC_HOLD, delay := TTC_DELAY, cal := TTC_DELAY_CAL) -> void:
	var k := float(m.poisson(ttc_rate(n, hold, delay) * dt))
	if k > 0.0:
		var mw := 1.0 / maxf(n, 1.0e-3)
		var sw := k * mw + (randfn(0.0, sqrt(k) * mw) if k > 20.0 else 0.0)
		if k <= 20.0:
			sw = 0.0
			for i in int(k):
				sw += -log(maxf(randf(), 1.0e-12)) * mw
		c["sw"] = float(c["sw"]) + maxf(sw, 0.0) + k * delay
		c["k"] = float(c["k"]) + k
	c["bt"] = float(c["bt"]) + dt
	if float(c["bt"]) < 1.0:
		return
	var kk := float(c["k"])
	c["kr"] = kk / float(c["bt"])
	var k_exp := ttc_rate(float(c["est"]), hold, delay) * float(c["bt"])
	if kk < 1.0 and k_exp > 5.0:
		c["est"] = 0.5 / float(c["bt"])                          # no count at all in a second: the field has gone
		c["tau"] = 1.0
	elif kk >= 1.0:
		var smp := 1.0 / maxf(float(c["sw"]) / kk - cal, 1.0e-8)
		var est := float(c["est"])
		# a new field: the sample is off by far more than its own scatter (each wait scatters 100 %), or far too few
		# re-arms came round for the rate believed
		if absf(smp / maxf(est, 1.0e-6) - 1.0) > 4.0 / sqrt(kk) + 0.1 or (k_exp > 5.0 and kk < 0.3 * k_exp):
			est = smp
			c["tau"] = 1.0
		else:
			var tau := clampf(1600.0 / maxf(kk / float(c["bt"]), 1.0), 1.0, 25.0)
			c["tau"] = minf(float(c["tau"]) + float(c["bt"]), tau)
			est = lerpf(est, smp, 1.0 - exp(-float(c["bt"]) / float(c["tau"])))
		c["est"] = est
	c["k"] = 0.0
	c["sw"] = 0.0
	c["bt"] = 0.0

## sect: independent sections averaged together (a multi-section tube: each its own channel, the same statistics)
static func _err_pct(c: Dictionary, sect := 1.0) -> int:
	var n := float(c["est"]) * float(c["tau"]) * 2.0
	if c.has("kr"):
		n = float(c["kr"]) * float(c["tau"]) * 2.0                 # time-to-count: the error goes with the samples
	return int(clampf(196.0 / sqrt(maxf(n * sect, 1.0)), 1.0, 99.0))

func update(s: Dictionary, md: Dictionary, dt: float) -> void:
	s["t"] = float(s["t"]) + dt
	var held: bool = m._meter_held(md) or bool(s.get("force_audio", false))
	var face := s["face"] as Control
	if not s["on"]:
		_over_sound(s, false, dt)
		_feed(s, 0.0, false, dt)
		_leds(s, 0, false, 0, false, dt)
		if float(s["upd"]) > 0.0:
			s["upd"] = 0.0
			s["shown"] = "off"
			face.call("set_data", {"on": false})
		return
	if float(s["boot"]) < 1.5:
		s["boot"] = float(s["boot"]) + dt
		_feed(s, 0.0, false, dt)
		_leds(s, 0, false, 0, false, dt)
		if s["shown"] != "boot":
			s["shown"] = "boot"
			face.call("set_data", {"on": true, "boot": true, "bl": s["bl"]})
		return
	var ch: Dictionary = s["ch"]
	var hidden: bool = bool(md.get("hidden", false))           # put away by the menu: no field queries
	# the designer, 2026-12-07: "when there's a probe connected, the [Бета-1-1] on the Zach 2000 can't read anything at all,
	# only the probe can read". Plugged: the meter's own tube is out (no counts, clicks, LED flashes, reading or dose)
	# and the main screen IS the probe (ЗОНД); unplugged, the tube starts afresh. The neutron PIN diode is a separate
	# detector and keeps reading either way.
	var pp: Dictionary = P.plugged()
	var plugged := not pp.is_empty()
	var mode: String = MODES[int(s["mode"])]
	if plugged and mode == "gamma":
		s["mode"] = MODES.find("probe")
		mode = "probe"
	elif not plugged and mode == "probe":
		s["mode"] = 0
		mode = "gamma"
	var g := 0.0
	var click_rate := 0.0
	if plugged:
		s["gamma"] = 0.0
		s["over"] = false
		s["over_lo"] = 0.0
		# the probe's own field query 10 times a second, on its own phase (+33 ms)
		click_rate = _probe_measure(s, pp, dt, _due(float(s["t"]), dt, 0.1, 0.033) and not hidden)
	else:
		# the Бета-1-1's own field query 10 times a second at phase 0 (main.gd's staggered round leaves it out:
		# "self_tick"), so a quick pass over a source is caught
		if _due(float(s["t"]), dt, 0.1, 0.0) and not hidden:
			m._tick_meters(0.1, ID)
			m.tick_last[m.own_copies.key(ID)] = Time.get_ticks_msec() / 1000.0
			s["in_n"] = int(s.get("in_n", 0)) + 1
		# gamma + whatever beta / alpha gets through the mesh: pulse counting with the meter's own dead-time
		# correction, and time-to-count (always worked out, so the changeover can compare)
		var meas_lo := float(md.get("meas", 0.0))
		var n_in := float(md.get("n_in", 0.0))
		_count(ch["lo"], meas_lo, dt)
		_ttc(ch["ttc"], n_in, dt)
		var lo_v := dtc(float(ch["lo"]["est"]), TAU_LO) / S_LO
		var tt_v := float(ch["ttc"]["est"]) / S_LO
		# changeover with hysteresis and a 4 s dwell
		s["ttc_dw"] = float(s["ttc_dw"]) + dt
		if not s["ttc_on"] and lo_v > SW_UP:
			s["ttc_on"] = true
			s["ttc_dw"] = 0.0
		elif s["ttc_on"] and tt_v < SW_DN and float(s["ttc_dw"]) > 4.0:
			s["ttc_on"] = false
			_restart(ch["lo"], meas_lo)
		g = tt_v if s["ttc_on"] else lo_v
		s["gamma"] = g
		s["over"] = _over_hyst(s, "over", g / G_MAX, dt)
		# in time-to-count the tube gives one pulse per re-arm: those are the clicks then
		click_rate = ttc_rate(n_in) if s["ttc_on"] else meas_lo
	# the neutron PIN diode at the top end, 5 times a second at phase +66 ms (gamma never reaches its threshold)
	if _due(float(s["t"]), dt, 0.2, 0.066) and not hidden:
		var pn = s["pin"]
		s["n_ndose"] = float(m.field_at((pn as Node3D).global_position, 1000.0)["ndose"]) if is_instance_valid(pn) else 0.0
	var nn := float(s["n_ndose"]) * S_N
	_count(ch["n"], nn / (1.0 + nn * TAU_N), dt)
	s["neut"] = dtc(float(ch["n"]["est"]), TAU_N) / S_N
	s["n_over"] = _over_hyst(s, "n_over", float(s["neut"]) / N_MAX, dt)
	var shown_v: float = float(s["pr_v"]) if plugged else g
	# dose (gamma and neutron kept apart; no gamma dose while the tube is out: a probe on a cable is not where you are)
	s["dose_g"] = float(s["dose_g"]) + minf(g, G_MAX) * dt / 3600.0
	s["dose_n"] = float(s["dose_n"]) + minf(float(s["neut"]), N_MAX) * dt / 3600.0
	s["life"] = float(s["life"]) + dt
	s["up"] = float(s.get("up", 0.0)) + dt                # battery use: not cleared by the dose reset
	# threshold indications (screen only, no sound); they clear 20 % below where they trip so the text doesn't flicker
	var thr: float = THR_STEPS[int(s["thr_i"])] * (0.8 if s["al"] == "rate" else 1.0)
	var n_thr: float = N_THR * (0.8 if s["al"] == "neut" else 1.0)
	var al := ""
	if s["n_over"] or (plugged and s["pr_over"]) or (not plugged and s["over"]):
		al = "over"
	elif float(s["neut"]) >= n_thr:
		al = "neut"
	elif shown_v >= thr:
		al = "rate"
	elif float(s["dose_g"]) + float(s["dose_n"]) >= DOSE_THR:
		al = "dose"
	s["al"] = al
	s["lvl"] = shown_v
	_over_sound(s, al == "over" and held, dt)
	var aud: bool = held and bool(s["snd"])                             # clicks keep going at over-range too
	s["aud"] = aud
	s["click_rate"] = click_rate
	_feed(s, click_rate, aud, dt)
	# LEDs: left with every α β γ count of the detector that is reading (from the clicks as they are heard, or the
	# counts when silent or when the audio is not being pulled), right with every neutron count
	var n_l := 0
	if aud and float(s["t"]) - float(s["fed_t"]) < 0.3:
		var lq: PackedFloat32Array = s["led_q"]
		while lq.size() > 0 and lq[0] <= float(s["t"]):
			lq.remove_at(0)
			n_l += 1
		s["led_q"] = lq
	else:
		s["led_q"] = PackedFloat32Array()
		n_l = m.poisson(click_rate * dt)
	var n_r: int = m.poisson(nn / (1.0 + nn * TAU_N) * dt)
	if click_rate > LED_FUSE:
		n_l = maxi(n_l, 1)                       # flashes this close run together: steadily lit, held or not
	if nn / (1.0 + nn * TAU_N) > LED_FUSE:
		n_r = maxi(n_r, 1)
	_leds(s, n_l, shown_v >= LED_RED_AT, n_r, dtc(float(ch["n"]["est"]), TAU_N) > N_LED_RED, dt)
	s["upd"] = float(s["upd"]) + dt
	if float(s["upd"]) < 0.5:
		return
	s["upd"] = 0.0
	var d := screen_data(s)
	var key := str(d)
	if key != String(s["shown"]):          # the viewport renders only when what it shows changed
		s["shown"] = key
		face.call("set_data", d)

## over-range with hysteresis: on above the limit (fr = reading / limit > 1), off only after OVER_DWELL s below
## OVER_CLR of it (the sound and the bar don't chatter on and off right at the limit)
static func _over_hyst(s: Dictionary, key: String, fr: float, dt: float) -> bool:
	var lo_k := key + "_lo"
	if fr > 1.0 or (bool(s.get(key, false)) and fr > OVER_CLR):
		s[lo_k] = 0.0
		return true
	if not bool(s.get(key, false)):
		return false
	s[lo_k] = float(s.get(lo_k, 0.0)) + dt
	return float(s[lo_k]) < OVER_DWELL

## a fixed-phase clock: true on the frame that passes phase + k x period (at most once a frame, no drift)
static func _due(t: float, dt: float, period: float, phase: float) -> bool:
	return floor((t - phase) / period) > floor((t - dt - phase) / period)

## cps = 0: a fresh start (a probe just plugged), the channel gathers PR_MIN_N counts before it shows anything;
## a non-zero seed (the time-to-count -> counting changeover) carries on at once
static func _restart(c: Dictionary, cps: float) -> void:
	c["est"] = cps
	c["nc"] = 0.0 if cps <= 0.0 else PR_MIN_N
	c["bn"] = 0.0
	c["bt"] = 0.0
	c["tau"] = 1.0

## The plugged probe (zach2000_probes.gd PROBES entry), 10 field queries a second. Sets pr_n (true cps at the tube),
## pr_meas (what the tube's dead time lets through), pr_c (the meter's true-rate estimate), pr_v (µSv/h) and pr_over;
## returns the click rate. A multi-section tube ("sect") is that many independent counters sharing the field: each
## section's rate is worked out on its own (dead time, time-to-count) and the sections are added up.
## ext "auto" is what the meter does with its own Бета-1-1: counting with dead-time correction while the tube is far
## from busy, time-to-count once the true rate x dead time passes 0.33 (the Бета-1-1's 1 mSv/h), back below 0.7 of
## that after a 4 s dwell. "ttc" = time-to-count always, "dtc" = counting only, "none" = raw counts.
func _probe_measure(s: Dictionary, pp: Dictionary, dt: float, due: bool) -> float:
	var ch: Dictionary = s["ch"]
	var pd: Dictionary = pp["def"]
	var dead := float(pd["dead"])
	var sens := float(pd["sens"])
	var sect := maxf(float(pd.get("sect", 1)), 1.0)
	var hold := float(pd.get("hold", TTC_HOLD))
	var dly := float(pd.get("delay", TTC_DELAY))
	var cal := float(pd.get("cal", TTC_DELAY_CAL))
	if due or bool(s.get("pr_force", false)):
		s["pr_force"] = false
		var pn: float = P.probe_n(pp)
		s["pr_n"] = pn
		var ns := pn / sect
		s["pr_meas"] = (ns * exp(-ns * dead) if bool(pd["para"]) else ns / (1.0 + ns * dead)) * sect
	var ext := String(pd["ext"])
	var pclick := float(s["pr_meas"])
	if ext == "auto" or ext == "dtc" or ext == "none":
		_count(ch["pr"], float(s["pr_meas"]), dt)
	if ext == "auto" or ext == "ttc":
		_ttc(ch["prt"], float(s["pr_n"]) / sect, dt, hold, dly, cal)
	var cv := float(ch["pr"]["est"]) if ext == "none" else dtc(float(ch["pr"]["est"]) / sect, dead) * sect
	var tv := float(ch["prt"]["est"]) * sect
	var on := ext == "ttc"
	if ext == "auto":
		s["pr_dw"] = float(s["pr_dw"]) + dt
		if not s["pr_ttc"] and cv / sect * dead > 0.33:
			s["pr_ttc"] = true
			s["pr_dw"] = 0.0
		elif s["pr_ttc"] and tv / sect * dead < 0.33 * 0.7 and float(s["pr_dw"]) > 4.0:
			s["pr_ttc"] = false
			_restart(ch["pr"], float(s["pr_meas"]))
		on = bool(s["pr_ttc"])
	if on:
		pclick = ttc_rate(float(s["pr_n"]) / sect, hold, dly) * sect      # one pulse per re-arm, per section
	# too few counts yet since plug-in for a reading (one count in a low-sensitivity probe is not a field): the LCD
	# shows "---" (НАБОР), not a confident 0
	s["pr_gather"] = not on and float(ch["pr"].get("nc", 0.0)) < PR_MIN_N
	if s["pr_gather"]:
		cv = 0.0
	s["pr_c"] = tv if on else cv
	s["pr_v"] = float(s["pr_c"]) / sens
	var fr := float(s["pr_v"]) / float(pd["max"])
	if float(pd.get("cmax", 0.0)) > 0.0:
		fr = maxf(fr, float(s["pr_c"]) / float(pd["cmax"]))
	s["pr_over"] = _over_hyst(s, "pr_over", fr, dt)
	return pclick

## [number, unit] for a count rate: имп/с, тыс. имп/с, млн имп/с
static func fmt_cps(c: float) -> String:
	c = maxf(c, 0.0)
	if c < 999.5:
		return "%s имп/с" % _num(c)
	if c < 999500.0:
		return "%s тыс. имп/с" % _num(c / 1000.0)
	return "%s млн имп/с" % _num(c / 1.0e6)

# ================================================================= screen
static func _num(v: float) -> String:
	if v < 9.995:
		return "%.2f" % v
	if v < 99.95:
		return "%.1f" % v
	if v < 9999.5:
		return "%d" % int(round(v))
	# five digits and up in groups of three with a space (Russian style): 10 000 000
	var t := "%d" % int(round(v))
	var out := ""
	while t.length() > 3:
		out = " " + t.right(3) + out
		t = t.left(t.length() - 3)
	return t + out

## Gamma is shown in roentgen (the designer, 2026-12-06: "change it from sieverts to roentgen scale"), with the game's
## field conversion 1 µSv/h = 100 µR/h (main.gd), so the top end 1 Sv/h = 100 Р/ч. Internally all stays µSv.
const UR_PER_USV := 100.0

## [number, unit] for a gamma dose rate given in µSv/h: мкР/ч -> мР/ч -> Р/ч
static func fmt_rate_r(usv: float) -> Array:
	var ur := maxf(usv, 0.0) * UR_PER_USV
	if ur < 999.5:
		return [_num(ur), "мкР/ч"]
	if ur < 999500.0:
		return [_num(ur / 1000.0), "мР/ч"]
	return [_num(ur / 1.0e6), "Р/ч"]

## [number, unit] for a gamma dose given in µSv: мкР -> мР -> Р
static func fmt_dose_r(usv: float) -> Array:
	var ur := maxf(usv, 0.0) * UR_PER_USV
	if ur < 999.5:
		return [_num(ur), "мкР"]
	if ur < 999500.0:
		return [_num(ur / 1000.0), "мР"]
	return [_num(ur / 1.0e6), "Р"]

## [number, unit] for a dose rate in µSv/h (the neutron channel stays in sieverts): мкЗв/ч -> мЗв/ч -> Зв/ч
static func fmt_rate(usv: float) -> Array:
	usv = maxf(usv, 0.0)
	if usv < 999.5:
		return [_num(usv), "мкЗв/ч"]
	if usv < 999500.0:
		return [_num(usv / 1000.0), "мЗв/ч"]
	return [_num(usv / 1.0e6), "Зв/ч"]

static func fmt_dose(usv: float) -> Array:
	if usv < 999.5:
		return ["%.3f" % usv if usv < 9.9995 else _num(usv), "мкЗв"]
	if usv < 999500.0:
		return [_num(usv / 1000.0), "мЗв"]
	return [_num(usv / 1.0e6), "Зв"]

func screen_data(s: Dictionary) -> Dictionary:
	var mode: String = MODES[int(s["mode"])]
	var ch: Dictionary = s["ch"]
	var d := {"on": true, "bl": s["bl"], "snd": s["snd"], "shut": bool(s.get("shut", false)), "batt": clampf(1.0 - float(s.get("up", 0.0)) / 36000.0, 0.05, 1.0), "over": false}
	var nf := fmt_rate(float(s["neut"]))
	var ntxt := ("> 2.00 Зв/ч" if s["n_over"] else "%s %s" % [nf[0], nf[1]])
	var gd := fmt_dose_r(float(s["dose_g"]))
	match mode:
		"gamma":
			d["mode"] = "ГАММА · ВСС" if s["ttc_on"] else "ГАММА · Бета-1-1"   # ВСС: время до счёта (time-to-count)
			if s["over"]:
				d["big"] = "> 100"
				d["unit"] = "Р/ч"
				d["over"] = true
			else:
				var f := fmt_rate_r(float(s["gamma"]))
				d["big"] = f[0]
				d["unit"] = f[1]
			# (the neutron dose rate is on the bottom-right corner, not repeated here: the designer, 2026-12-06)
			d["sub"] = [["ДОЗА", "%s %s" % [gd[0], gd[1]]], ["ПОГР.", "± %d %%" % _err_pct(ch["ttc"] if s["ttc_on"] else ch["lo"])]]
			d["keys"] = ["РЕЖИМ", "ПОДСВ.", "ЗВУК"]
		"probe":
			var pd: Dictionary = P.plugged().get("def", {}) if P != null else {}
			d["mode"] = "ЗОНД · " + String(pd.get("lcd", ""))
			if s["pr_over"] and not pd.is_empty():
				var mf := fmt_rate_r(float(pd["max"]))
				d["big"] = "> " + String(mf[0])
				d["unit"] = mf[1]
				d["over"] = true
			elif bool(s.get("pr_gather", false)):
				d["big"] = "---"                           # still gathering its first counts (НАБОР), not a 0
				d["unit"] = "НАБОР"
			else:
				var pf := fmt_rate_r(float(s["pr_v"]))
				d["big"] = pf[0]
				d["unit"] = pf[1]
			var ext := String(pd.get("ext", ""))
			var pc: Dictionary = ch["prt"] if ext == "ttc" or (ext == "auto" and s["pr_ttc"]) else ch["pr"]
			var cm := float(pd.get("cmax", 0.0))
			var ctxt := ("> " + fmt_cps(cm)) if cm > 0.0 and float(s["pr_c"]) > cm else fmt_cps(float(s["pr_c"]))
			# the probe's count rate and error (the meter's own Бета-1-1 is out while a probe is in; neutrons in the corner)
			d["sub"] = [["СЧЁТ", ctxt], ["ПОГР.", "---" if bool(s.get("pr_gather", false)) else "± %d %%" % _err_pct(pc, maxf(float(pd.get("sect", 1)), 1.0))]]
			d["keys"] = ["РЕЖИМ", "ПОДСВ.", "ЗВУК"]
		"dose":
			d["mode"] = "ДОЗА γ"
			d["big"] = gd[0]
			d["unit"] = gd[1]
			var ndd := fmt_dose(float(s["dose_n"]))
			var lt := int(s["life"])
			var gf := fmt_rate_r(float(s["gamma"]))
			var bg_line := ["ФОН γ", ("> 100 Р/ч" if s["over"] else "%s %s" % [gf[0], gf[1]])]
			var dpd: Dictionary = P.plugged().get("def", {}) if P != null else {}
			if not dpd.is_empty():                         # the tube is out: the probe's reading instead
				var zf := fmt_rate_r(float(s["pr_v"]))
				bg_line = ["ЗОНД", "---" if bool(s.get("pr_gather", false)) else (("> %s %s" % fmt_rate_r(float(dpd["max"]))) if s["pr_over"] else "%s %s" % [zf[0], zf[1]])]
			d["sub"] = [["ДОЗА n", "%s %s" % [ndd[0], ndd[1]]], ["ВРЕМЯ", "%02d:%02d:%02d" % [lt / 3600, (lt / 60) % 60, lt % 60]], bg_line]
			d["keys"] = ["РЕЖИМ", "ПОДСВ.", "СБРОС"]
		"thr":
			d["mode"] = "ПОРОГ γ"
			var tf := fmt_rate_r(float(THR_STEPS[int(s["thr_i"])]))
			d["big"] = tf[0]
			d["unit"] = tf[1]
			var nt := fmt_rate(N_THR)
			var dt2 := fmt_dose_r(DOSE_THR)
			d["sub"] = [["ПОРОГ n", "%s %s" % [nt[0], nt[1]]], ["ПОРОГ ДОЗЫ", "%s %s" % [dt2[0], dt2[1]]]]
			d["keys"] = ["РЕЖИМ", "ПОДСВ.", "ИЗМ."]
	# bottom right, small, in every mode: the neutron channel's count rate and dose rate
	var ncps := dtc(float(ch["n"]["est"]), TAU_N)
	d["ncorner"] = ["n %s имп/с" % ("%.1f" % ncps if ncps < 99.95 else "%d" % int(round(ncps))), ntxt]
	var al := String(s["al"])
	if al != "":
		d["alarm"] = true
		d["alarm_txt"] = {"over": "ПЕРЕГРУЗКА", "rate": "ПРЕВЫШЕН ПОРОГ", "neut": "НЕЙТРОНЫ!", "dose": "ПОРОГ ДОЗЫ"}[al]
	return d

# ================================================================= sound
## The approved MKS click made a little higher and sharper: the pre-roll before the transient trimmed, resampled
## by `pitch` (shorter and higher), the first 2 ms given a first-difference boost (a harder attack), peak 0.75.
static func derive_click(src: PackedFloat32Array, pitch: float, mix := 22050.0) -> PackedFloat32Array:
	var pk := 0.0
	for v in src:
		pk = maxf(pk, absf(v))
	var start := 0
	for i in src.size():
		if absf(src[i]) > pk * 0.2:
			start = maxi(i - int(mix * 0.0004), 0)
			break
	var n := int(float(src.size() - start) / pitch)
	var w := PackedFloat32Array()
	w.resize(n)
	for i in n:
		var x := start + i * pitch
		var i0 := int(x)
		var fr := x - i0
		var a := src[i0] if i0 < src.size() else 0.0
		var b := src[i0 + 1] if i0 + 1 < src.size() else 0.0
		w[i] = lerpf(a, b, fr)
	var sharp := PackedFloat32Array(w)
	var na := int(mix * 0.002)
	for i in range(1, mini(na, n)):
		var k := 1.6 * (1.0 - float(i) / na)
		sharp[i] = w[i] + k * (w[i] - w[i - 1])
	pk = 0.0
	for v in sharp:
		pk = maxf(pk, absf(v))
	if pk > 0.0:
		for i in n:
			sharp[i] *= 0.75 / pk
	# the recording is cut where the next click began: fade the last 1.5 ms so it never ends on a step
	var nf := mini(int(mix * 0.0015), n)
	for i in nf:
		sharp[n - 1 - i] *= float(i) / nf
	return sharp

## The first `sec` of a click with a short fade (the faster versions, so fast clicks never overlap into a hum)
static func shorten(w: PackedFloat32Array, sec: float, mix := 22050.0) -> PackedFloat32Array:
	var n := mini(int(mix * sec), w.size())
	var out := w.slice(0, n)
	var fade := mini(int(mix * 0.0015), n)
	for i in fade:
		out[n - 1 - i] *= float(i) / fade
	return out

## The MKS sound frame (s) at a count rate: 51 ms (the designer's recording) shortening a little with log(rate), so the
## throb quickens slightly as it climbs (~43 ms at 1e5 cps, 40 ms floor)
static func frame_len(rate: float) -> float:
	var up := maxf(log(maxf(rate, 1.0) / 100.0) / log(10.0), 0.0)
	return maxf(FRAME_T / (1.0 + 0.06 * up), FRAME_MIN)

## how far up the 100 µSv/h -> 20 mSv/h rise a reading is: 0 below 100 µSv/h, 1 at 20 mSv/h, log-smooth, capped
static func rise(usv: float) -> float:
	return clampf(log(maxf(usv, LVL_LO) / LVL_LO) / log(LVL_HI / LVL_LO), 0.0, LVL_CAP)

## audible clicks a second: one per frame that had a count (Poisson occupancy)
static func audible_rate(rate: float, usv := 0.0) -> float:
	var fl := frame_len(rate) / (1.0 + RISE_SPD * rise(usv))
	return (1.0 - exp(-maxf(rate, 0.0) * fl)) / fl

## a clip resampled by p (> 1: higher and shorter), linear interpolation
static func resample(w: PackedFloat32Array, p: float) -> PackedFloat32Array:
	var n := int(float(w.size()) / p)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var x := i * p
		var i0 := int(x)
		var a := w[i0] if i0 < w.size() else 0.0
		var b := w[i0 + 1] if i0 + 1 < w.size() else 0.0
		out[i] = lerpf(a, b, x - i0)
	return out

## N_VAR pitches of the click across the rise (0 .. LVL_CAP x RISE_PITCH), each [full, 32 ms]
static func click_variants(click: PackedFloat32Array) -> Array:
	var out := []
	for i in N_VAR:
		var c := resample(click, 1.0 + RISE_PITCH * LVL_CAP * float(i) / (N_VAR - 1)) if i > 0 else click
		out.append([c, shorten(c, 0.032)])
	return out

## The clicks in the next n samples, MKS-01SA1M style: a frame clock (frame_len) and at most one click in each frame
## that had a count (plus the faint pre-tick at the top of each swell). Loudness follows CONTOUR, its depth growing
## with how full the frames are: at low rates the few clicks are plain and random (most frames empty), at high rates
## every frame clicks and it throbs "du-go-du-go". Returns [PackedInt32Array onsets, PackedFloat32Array amplitudes];
## events past this buffer carry over in sch["pend"].
static func schedule(rate: float, n: int, sch: Dictionary, mix := 22050.0, spd := 1.0) -> Array:
	var ons := PackedInt32Array()
	var amps := PackedFloat32Array()
	var keep: Array = []
	for e in sch.get("pend", []):
		var at := int(e[0]) - n
		if int(e[0]) < n:
			ons.append(int(e[0]))
			amps.append(float(e[1]))
		else:
			keep.append([at, e[1]])
	sch["pend"] = keep
	if rate <= 1.0e-4:
		sch["nf"] = 0.0
		return [ons, amps]
	var fl := frame_len(rate) / spd
	var occ := 1.0 - exp(-rate * fl)
	var depth := 0.85 * occ * occ
	var nf := float(sch.get("nf", 0.0))
	var pre := int(0.0106 * mix)
	while nf < n:
		var ci := int(sch.get("ci", 0))
		sch["ci"] = (ci + 1) % CONTOUR.size()
		if randf() < occ:
			var a: float = (1.0 - depth * (1.0 - float(CONTOUR[ci]))) * randf_range(0.93, 1.0)
			var at := int(nf + randf_range(0.0, 0.0012) * mix)
			var evs := [[at + pre, a]]
			if depth > 0.3 and PRE_TICK.has(ci):
				evs.append([at, a * 0.12])
			elif depth > 0.3 and ci == DOUBLE:
				evs = [[at + pre - int(0.011 * mix), a * 0.75], [at + pre + int(0.0007 * mix), a]]
			evs.sort_custom(func(x, y): return int(x[0]) < int(y[0]))
			for e in evs:
				if int(e[0]) < n:
					ons.append(int(e[0]))
					amps.append(float(e[1]))
				else:
					(sch["pend"] as Array).append([int(e[0]) - n, e[1]])
		nf += fl * mix * randf_range(0.97, 1.03)
	sch["nf"] = nf - n
	return [ons, amps]

## Mix the next buffer: clicks (when `clicks`), the key tick, the tail of last buffer's clicks. s["lvl"] (µSv/h)
## sets the rise: the throb's speed and which pitch of the click.
func render(s: Dictionary, rate: float, clicks: bool, n: int) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(n)
	buf.fill(0.0)
	var old: PackedFloat32Array = s["tail"]
	var tail := PackedFloat32Array()
	for i in old.size():
		if i < n:
			buf[i] += old[i]
		else:
			if tail.size() < old.size() - n:
				tail.resize(old.size() - n)
			tail[i - n] += old[i]
	var ru := rise(float(s.get("lvl", 0.0)))
	var spd := 1.0 + RISE_SPD * ru
	var ev: Array = schedule(rate if clicks else 0.0, n, s["sch"], m.MIX_RATE if m != null else 22050.0, spd)
	var ons: PackedInt32Array = ev[0]
	var amps: PackedFloat32Array = ev[1]
	s["rate_aud"] = audible_rate(rate, float(s.get("lvl", 0.0))) if clicks else 0.0
	s["ons"] = ons
	# the click at this level's pitch: the full one while there is room in the frame, a 32 ms one when the frames get
	# short (the gap stays)
	var vars: Array = s["wvar"]
	var pair: Array = vars[clampi(int(round(ru / LVL_CAP * (vars.size() - 1))), 0, vars.size() - 1)]
	var wave: PackedFloat32Array = pair[0 if frame_len(rate) / spd > 0.046 else 1]
	var wl := wave.size()
	s["clicks"] = int(s["clicks"]) + ons.size()
	for ii in ons.size():
		var at := ons[ii]
		var a := amps[ii]
		for j in wl:
			var k := at + j
			if k < n:
				buf[k] += wave[j] * a
			else:
				if tail.size() <= k - n:
					tail.resize(k - n + 1)
				tail[k - n] += wave[j] * a
	# the key tick
	var bp := int(s["beep_pos"])
	if bp >= 0:
		var bw: PackedFloat32Array = s["beep"]
		var blen := bw.size()
		for i in n:
			if bp >= blen:
				bp = -1
				break
			buf[i] += bw[bp]
			bp += 1
		s["beep_pos"] = bp
	s["tail"] = tail
	return buf

func _feed(s: Dictionary, rate: float, clicks: bool, _dt: float) -> void:
	var pb: AudioStreamGeneratorPlayback = s["pb"]
	if pb == null:
		return
	if not clicks and int(s["beep_pos"]) < 0 and (s["tail"] as PackedFloat32Array).is_empty():
		s["sch"] = {}
		return
	var n := pb.get_frames_available()
	if n <= 0:
		return
	# the generator's ring is a power of two above buffer_length x mix rate: the most ever free is its real size
	s["buf_cap"] = maxi(int(s.get("buf_cap", 0)), n)
	var queued := maxi(int(s["buf_cap"]) - n, 0)
	n = mini(n, FEED_MAX)        # what is still waiting to play ahead of this buffer
	s["fed_t"] = float(s["t"])
	var buf := render(s, rate, clicks, n)
	# the LED flashes when each click is heard, not when it is written
	var q: PackedFloat32Array = s["led_q"]
	for at in (s.get("ons", PackedInt32Array()) as PackedInt32Array):
		q.append(float(s["t"]) + float(queued + at) / m.MIX_RATE)
	s["led_q"] = q
	var frames := PackedVector2Array()
	frames.resize(n)
	for i in n:
		var v := clampf(buf[i], -1.0, 1.0)
		frames[i] = Vector2(v, v)
	pb.push_buffer(frames)

## A piezo disc driven near resonance (~2-3.6 kHz): a sine through a soft clip (tanh, weak 5th harmonic so nothing
## aliases at 22 kHz), the drive frequency following f(t) (Hz) by phase accumulation, a 2 ms attack / 4 ms release per
## tone segment. segs = [[start s, length s, f0 Hz, f1 Hz], ...] (linear sweep f0 -> f1 inside a segment).
static func piezo(segs: Array, total: float, mix: float, amp := 0.30) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	w.resize(int(total * mix))
	w.fill(0.0)
	for sg in segs:
		var i0 := int(float(sg[0]) * mix)
		var nl := int(float(sg[1]) * mix)
		var ph := 0.0
		for i in nl:
			if i0 + i >= w.size():
				break
			var t := float(i) / mix
			var f: float = lerpf(float(sg[2]), float(sg[3]), float(i) / maxf(nl - 1, 1))
			ph += TAU * f / mix
			var env := minf(1.0, t / 0.002) * minf(1.0, (float(nl - i) / mix) / 0.004)
			w[i0 + i] += amp * env * tanh(1.8 * sin(ph)) / tanh(1.8)
	return w

## Over-range: the RadiaCode burst, a short gap, the MKS voice, a longer gap, again; stopped the moment it isn't over
func _over_sound(s: Dictionary, on: bool, dt: float) -> void:
	var ols: Array = s.get("ols", [])
	if not on:
		for p in ols:
			if is_instance_valid(p) and (p as AudioStreamPlayer3D).playing:
				(p as AudioStreamPlayer3D).stop()
		s["ov_t"] = 0.0
		s["ov_i"] = 0
		return
	s["ov_t"] = float(s["ov_t"]) - dt
	if float(s["ov_t"]) > 0.0 or ols.is_empty():
		return
	var i := int(s["ov_i"])
	var p: AudioStreamPlayer3D = ols[i]
	var ln := 1.5
	if is_instance_valid(p) and p.stream != null:
		p.play()
		ln = p.stream.get_length() / OL_PITCH
	s["ov_t"] = ln + float(OL_GAP[i])
	s["ov_i"] = (i + 1) % ols.size()

## the key tick: a 30 ms 2.8 kHz piezo blip
static func key_tick(mix: float) -> PackedFloat32Array:
	return piezo([[0.0, 0.03, 2800.0, 2800.0]], 0.03, mix, 0.22)

# ================================================================= LEDs
## light one LED: emission on its dome material and its tiny omni light; touched only when it changes
static func _led_set(L: Dictionary, lit: bool, col: Color) -> void:
	if bool(L["lit"]) == lit and (not lit or L["col"] == col):
		return
	L["lit"] = lit
	L["col"] = col
	var mt = L.get("mat")
	if mt is StandardMaterial3D:
		(mt as StandardMaterial3D).emission = col if lit else Color.BLACK
		(mt as StandardMaterial3D).emission_energy_multiplier = 3.0 if lit else 0.0
		(mt as StandardMaterial3D).albedo_color = col.lerp(Color(0.86, 0.87, 0.85), 0.35) if lit else Color(0.86, 0.87, 0.85)
	var lt = L.get("light")
	if lt is OmniLight3D and is_instance_valid(lt):
		(lt as OmniLight3D).visible = lit
		(lt as OmniLight3D).light_color = col
		(lt as OmniLight3D).light_energy = 0.06 if lit else 0.0

## n_l / n_r = counts this frame; each lights its LED for LED_ON (at high rates it stays lit, flickering)
func _leds(s: Dictionary, n_l: int, red_l: bool, n_r: int, red_r: bool, dt: float) -> void:
	var leds: Dictionary = s.get("leds", {})
	var force: Dictionary = s.get("led_force", {})
	for k in leds:
		var L: Dictionary = leds[k]
		if force.has(k):
			_led_set(L, true, force[k])
			continue
		var n := n_l if k == "L" else n_r
		L["t"] = LED_ON if n > 0 else maxf(float(L["t"]) - dt, 0.0)
		var red := red_l if k == "L" else red_r
		_led_set(L, float(L["t"]) > 0.0, MD.LED_RED if red else MD.LED_GREEN)
