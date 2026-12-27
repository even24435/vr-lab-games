extends "res://meters3_face.gd"
## Screens of the meters4 meters (the designer's picks 2026-12-04; (notes)), same glyph engines
## as screen_face.gd / meters3_face.gd. Kinds are added per meter below; anything else falls through to meters3.

func _draw() -> void:
	match kind:
		"fh40gx": _draw_fh40gx()
		"lud78": _draw_lud78()
		"at1125": _draw_at1125()
		"soeks": _draw_soeks()
		"st365": _draw_st365()
		_: super._draw()

# ================================================================= Thermo FH 40 G-X (the FH 40 G LCD, external probe)
## data: on, test (all segments), big, big_unit, audio, alarm, mode (14-seg text line), bl (backlight), bar (µSv/h)
func _draw_fh40gx() -> void:
	var sz := size
	var on: bool = data.get("on", true)
	_lcd_back(Color(0.72, 0.80, 0.66) if data.get("bl", false) else Color(0.69, 0.71, 0.68))
	XF.paint(self, "fh40gx", data)
	if not on:
		return
	var test: bool = data.get("test", false)
	var shadow := Vector2(sz.x * 0.007, sz.x * 0.009)
	var ink := Color(0.12, 0.12, 0.16, 0.94)
	var st := _lcd_style({"on": ink, "shadow": shadow})
	var big := "8.8.8.8" if test else String(data.get("big", ""))
	var over := big == "OL"
	# log bar: 20 segments, 0.1 (bottom) .. 100 (top) of the displayed unit
	var v := float(data.get("bar", 0.0))
	var fr := 1.0 if (over or test) else clampf((log(maxf(v, 0.01)) / log(10.0) + 1.0) / 3.0, 0.0, 1.0)
	var y0 := sz.y * 0.8
	var y1 := sz.y * 0.07
	for i in range(20):
		var y := y0 - (y0 - y1) * (i + 1) / 20.0
		ann_rect(Rect2(sz.x * 0.07, y + (y0 - y1) / 20.0 * 0.25, sz.x * 0.07, (y0 - y1) / 20.0 * 0.6), (i + 0.5) / 20.0 <= fr and (v > 0.0 or over or test), i)
	var labs := ["0.1", "1", "10", "100"]
	for d in range(4):
		var y := y0 - (y0 - y1) * d / 3.0
		ann_rect(Rect2(sz.x * 0.155, y - sz.y * 0.006, sz.x * 0.04, sz.y * 0.012), true, 40 + d)
		ann(Vector2(sz.x * 0.2, y + sz.y * 0.02), labs[d], sz.y * 0.05, true)
	var dh := sz.y * 0.16
	var ds := _lcd_style({"w": dh / 1.8, "h": dh, "t": 0.14, "gap": maxf(1.5, dh * 0.025), "slant": 0.1, "pitch": 1.3, "on": ink, "shadow": shadow})
	seg_text(" OL" if over else big, sz.x * 0.95, sz.y * 0.07, 4, ds)
	_st = st
	ann(Vector2(0, sz.y * 0.07 + dh + sz.y * 0.1), "µSv/h" if test else String(data.get("big_unit", "")), sz.y * 0.085, true, HORIZONTAL_ALIGNMENT_RIGHT, sz.x * 0.93)
	ann_speaker(Vector2(sz.x * 0.5, sz.y * 0.44), sz.y * 0.07, test or data.get("audio", true))
	ann(Vector2(sz.x * 0.4, sz.y * 0.66), "ext", sz.y * 0.05, true)          # the G-X only ever reads an external probe
	ann(Vector2(sz.x * 0.78, sz.y * 0.66), "γ", sz.y * 0.06, test)
	ann_battery(Rect2(sz.x * 0.76, sz.y * 0.44, sz.x * 0.12, sz.y * 0.045), 3)
	draw_rect(Rect2(sz.x * 0.04, sz.y * 0.84, sz.x * 0.92, sz.y * 0.135), Color(0, 0, 0, 0.035))
	var blink := int(Time.get_ticks_msec() / 300) % 2 == 0
	var msg := "ALARM" if data.get("alarm", false) and blink else String(data.get("mode", "")).to_upper()
	if test:
		msg = "88888888"
	var ch := sz.y * 0.1
	var ts := _lcd_style({"w": ch * 0.6, "h": ch, "t": 0.16, "gap": 1.2, "slant": 0.08, "pitch": 1.4, "on": ink, "shadow": shadow})
	ts["ghost"] = Color(0, 0.02, 0, 0.035)
	seg14_text(msg.substr(0, 8), sz.x * 0.07, sz.y * 0.855, 8, ts)

# ================================================================= Ludlum Model 78 (backlit 4-digit LCD, EL panel)
## data: on, test (all segments), big ("123.4"), unit ("mR/hr" | "R/hr"), oflow, alert, alarm, overload, bl, batt,
## fw (power-on firmware text "P-02 39")
func _draw_lud78() -> void:
	var sz := size
	var on: bool = data.get("on", false)
	var bl: bool = data.get("bl", false) and on
	_lcd_back(Color(0.62, 0.78, 0.66) if bl else Color(0.62, 0.66, 0.60))
	XF.paint(self, "lud78", data)
	if not on:
		return
	var test: bool = data.get("test", false)
	var st := _lcd_style({"shadow": Vector2.ZERO if bl else Vector2(sz.y * 0.01, sz.y * 0.014)})
	var dh := sz.y * 0.46
	var ds := _lcd_style({"w": dh / 1.85, "h": dh, "t": 0.17, "gap": maxf(1.2, dh * 0.03), "slant": 0.08, "pitch": 1.3,
		"shadow": st["shadow"]})
	var big := "888.8" if test else String(data.get("big", ""))
	if data.has("fw"):
		big = String(data["fw"])
	seg_text(big, sz.x * 0.73, sz.y * 0.25, 4, ds)
	_st = st
	var fs := sz.y * 0.11
	var u := String(data.get("unit", "mR/hr"))
	ann(Vector2(sz.x * 0.77, sz.y * 0.34), "µR/hr", fs, test or u == "µR/hr")
	ann(Vector2(sz.x * 0.77, sz.y * 0.52), "mR/hr", fs, test or u == "mR/hr")
	ann(Vector2(sz.x * 0.77, sz.y * 0.70), "R/hr", fs, test or u == "R/hr")
	ann(Vector2(sz.x * 0.04, sz.y * 0.14), "OFLOW", fs, test or data.get("oflow", false))
	ann(Vector2(sz.x * 0.25, sz.y * 0.14), "ALERT", fs, test or data.get("alert", false))
	ann(Vector2(sz.x * 0.45, sz.y * 0.14), "ALARM", fs, test or data.get("alarm", false))
	ann(Vector2(sz.x * 0.04, sz.y * 0.95), "OVERLOAD", fs, test or data.get("overload", false))
	ann(Vector2(sz.x * 0.30, sz.y * 0.95), "COUNTING", fs, test)
	ann_battery(Rect2(Vector2(sz.x * 0.86, sz.y * 0.80), Vector2(sz.x * 0.09, sz.y * 0.12)), 3, test or data.get("batt", false))

# ================================================================= Atomtex AT1125 (portrait segment LCD, backlight)
## data: on, bl, big (4 digits), unit, sub (sub-mode digit), t (the measuring-cycle "T"), err ("± 3%"), spk, bar (0..1),
## mark ("" | "!" search | "K" | "M"), msg (big text instead of a number: "F1", "OFF"), alarm (flash)
func _draw_at1125() -> void:
	var sz := size
	var on: bool = data.get("on", false)
	_lcd_back(Color(0.74, 0.84, 0.70) if (on and data.get("bl", false)) else Color(0.70, 0.73, 0.68))
	XF.paint(self, "at1125", data)
	if not on:
		return
	var st := _lcd_style({"shadow": Vector2(sz.x * 0.008, sz.x * 0.011)})
	var dh := sz.y * 0.22
	var ds := _lcd_style({"w": dh / 1.75, "h": dh, "t": 0.17, "gap": maxf(1.2, dh * 0.03), "slant": 0.07, "pitch": 1.3, "shadow": st["shadow"]})
	var big := String(data.get("msg", data.get("big", "")))
	if data.get("alarm", false) and int(Time.get_ticks_msec() / 400) % 2 == 0:
		big = ""
	seg_text(big, sz.x * 0.95, sz.y * 0.06, 4, ds)
	_st = st
	var fs := sz.y * 0.075
	ann(Vector2(0, sz.y * 0.46), String(data.get("unit", "")), sz.y * 0.10, String(data.get("unit", "")) != "", HORIZONTAL_ALIGNMENT_RIGHT, sz.x * 0.80)
	var mk := String(data.get("mark", ""))
	ann(Vector2(sz.x * 0.20, sz.y * 0.20), "!", sz.y * 0.13, mk == "!")
	ann(Vector2(sz.x * 0.20, sz.y * 0.36), "K", sz.y * 0.09, mk == "K")
	ann(Vector2(sz.x * 0.20, sz.y * 0.50), "M", sz.y * 0.09, mk == "M")
	# the left column bar (relative level) and the battery at the bottom left
	var bar := float(data.get("bar", 0.0))
	for i in 12:
		var y := sz.y * (0.80 - 0.055 * i)
		ann_rect(Rect2(Vector2(sz.x * 0.05, y), Vector2(sz.x * 0.06, sz.y * 0.035)), bar * 12.0 > i + 0.5, 100 + i)
	ann_battery(Rect2(Vector2(sz.x * 0.04, sz.y * 0.87), Vector2(sz.x * 0.11, sz.y * 0.06)), 3)
	# bottom row: speaker, sub-mode digit, the blinking T, the statistical error
	ann_speaker(Vector2(sz.x * 0.22, sz.y * 0.86), sz.y * 0.07, data.get("spk", true))
	ann(Vector2(sz.x * 0.36, sz.y * 0.93), String(data.get("sub", "")), fs * 1.1, String(data.get("sub", "")) != "")
	ann(Vector2(sz.x * 0.48, sz.y * 0.93), "T", fs * 1.1, data.get("t", false))
	ann(Vector2(0, sz.y * 0.93), String(data.get("err", "")), fs * 1.1, String(data.get("err", "")) != "", HORIZONTAL_ALIGNMENT_RIGHT, sz.x * 0.95)

# ================================================================= SOEKS 01M Prime (colour TFT 128 x 160, drawn at 2x)
## data: screen ("off" | "splash" | "menu" | "meas" | "search" | "dose" | "settings" | "saves" | "about"), clock, date,
## bg (status-bar value text), hist (120 floats, µSv/h), spk, chg, plus per screen: items / sel, val, unit, band (0 / 1 / 2),
## wait (0..1 while the first 30 s run), cal (%), flash (the particle sun), msg, arrow (-1 / 0 / 1), secs, lines
func _draw_soeks() -> void:
	var sz := size
	var u := sz.x / 128.0
	var scr := String(data.get("screen", "off"))
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.02, 0.03))
	if scr == "off":
		return
	var W := Color(0.97, 0.97, 0.97)
	if scr == "splash":
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.14, 0.25, 0.72))
		XF.paint(self, "soeks", data)
		_sans(Vector2(0, 80 * u), "SOEKS", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 22 * u, W)
		_sans(Vector2(0, 100 * u), "01M Prime", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 11 * u, W)
		return
	var band := int(data.get("band", 0))
	var bgc: Color = [Color(0.44, 0.69, 0.18), Color(0.90, 0.66, 0.10), Color(0.82, 0.16, 0.12)][band]
	if scr in ["menu", "settings", "saves", "about"]:
		bgc = Color(0.16, 0.17, 0.19)
	draw_rect(Rect2(0, 14 * u, sz.x, sz.y - 14 * u), bgc)
	XF.paint(self, "soeks", data)
	# status bar: time over date, the current background in a green box, the 120 s mini graph, battery, speaker
	draw_rect(Rect2(0, 0, sz.x, 14 * u), Color(0.02, 0.02, 0.02))
	_sans(Vector2(1 * u, 6 * u), String(data.get("clock", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 6 * u, W)
	_sans(Vector2(1 * u, 12.5 * u), String(data.get("date", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 6 * u, W)
	draw_rect(Rect2(34 * u, 2 * u, 26 * u, 10 * u), Color(0.25, 0.65, 0.20))
	draw_rect(Rect2(34 * u, 2 * u, 26 * u, 10 * u), W, false, maxf(1.0, u * 0.6))
	_sans(Vector2(34 * u, 10.5 * u), String(data.get("bg", "")), HORIZONTAL_ALIGNMENT_CENTER, 26 * u, 8 * u, W)
	var hist: Array = data.get("hist", [])
	var hmax := 0.3
	for v in hist:
		hmax = maxf(hmax, float(v))
	for i in hist.size():
		var h := clampf(float(hist[i]) / hmax, 0.0, 1.0) * 10.0 * u
		draw_rect(Rect2((63 + i * 0.4) * u, 12.5 * u - h, maxf(0.4 * u, 1.0), h), Color(0.4, 0.85, 0.3))
	draw_rect(Rect2(112 * u, 3 * u, 6 * u, 9 * u), Color(0.3, 0.85, 0.3) if not data.get("chg", false) else Color(0.9, 0.9, 0.3))
	if data.get("spk", true):
		draw_colored_polygon(PackedVector2Array([Vector2(120, 6) * u, Vector2(122, 6) * u, Vector2(125, 3) * u, Vector2(125, 11) * u, Vector2(122, 8) * u, Vector2(120, 8) * u]), W)
	match scr:
		"menu", "settings", "saves":
			var items: Array = data.get("items", [])
			var sel := int(data.get("sel", 0))
			for i in items.size():
				var y := (16 + i * 19) * u
				var c0 := Color(0.62, 0.64, 0.68) if i == sel else Color(0.36, 0.38, 0.42)
				draw_rect(Rect2(2 * u, y, sz.x - 4 * u, 17 * u), c0)
				draw_rect(Rect2(2 * u, y, sz.x - 4 * u, 6 * u), c0.lightened(0.12))
				_sans(Vector2(6 * u, y + 12 * u), String(items[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8.5 * u, W)
			_soeks_keys(["▼", "ВЫБОР", "▲"] if scr != "saves" else ["▼", "НАЗАД", "▲"], u)
		"about":
			var ls: PackedStringArray = String(data.get("msg", "")).split("\n")
			for i in ls.size():
				_sans(Vector2(0, (40 + i * 14) * u), ls[i], HORIZONTAL_ALIGNMENT_CENTER, sz.x, 8.5 * u, W)
			_soeks_keys(["", "НАЗАД", ""], u)
		"meas", "search":
			_sans(Vector2(0, 25 * u), "РАДИАЦИОННЫЙ ФОН", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 8.5 * u, W)
			var wt := float(data.get("wait", -1.0))
			if scr == "meas" and wt >= 0.0:
				_sans(Vector2(0, 62 * u), "ПОДОЖДИТЕ", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 11 * u, W)
				var nd := int(Time.get_ticks_msec() / 400) % 4
				_sans(Vector2(0, 80 * u), ".".repeat(nd + 1), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 16 * u, W)
			else:
				_sans(Vector2(0, 68 * u), String(data.get("val", "")), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 34 * u, W)
				_sans(Vector2(0, 82 * u), String(data.get("unit", "")), HORIZONTAL_ALIGNMENT_RIGHT, sz.x - 6 * u, 8 * u, W)
			if scr == "meas":
				# the particle "sun": flashes with each GM pulse
				var sc := Vector2(14, 98) * u
				var sun := Color(0.98, 0.88, 0.15) if data.get("flash", false) else Color(0.75, 0.68, 0.2)
				draw_circle(sc, 3.2 * u, sun)
				for i in 8:
					var a := TAU * i / 8.0
					draw_circle(sc + Vector2(cos(a), sin(a)) * 6.0 * u, 1.3 * u, sun)
				_sans(Vector2(26 * u, 101 * u), ["В НОРМЕ", "ПОВЫШЕННЫЙ", "ОПАСНЫЙ"][band], HORIZONTAL_ALIGNMENT_LEFT, -1, 8.5 * u, W)
				_sans(Vector2(4 * u, 116 * u), "КАЛИБРОВКА: %d%%" % int(data.get("cal", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8.5 * u, W)
				if String(data.get("msg", "")) != "":
					draw_rect(Rect2(10 * u, 52 * u, 108 * u, 24 * u), Color(0.1, 0.1, 0.12, 0.92))
					_sans(Vector2(0, 68 * u), String(data["msg"]), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 9 * u, W)
				_soeks_keys(["НАЗАД", "СБРОС", "СОХР."], u)
			else:
				var ar := int(data.get("arrow", 0))
				if ar != 0:
					var x0 := 8 * u
					var yc := 55 * u
					draw_colored_polygon(PackedVector2Array([Vector2(x0, yc - ar * 10 * u), Vector2(x0 - 5 * u, yc), Vector2(x0 + 5 * u, yc)]), W)
					draw_rect(Rect2(x0 - 1.5 * u, yc if ar > 0 else yc - 1 * u, 3 * u, 10 * u * (1 if ar > 0 else -1)), W)
				_sans(Vector2(4 * u, 82 * u), "%dсек" % int(data.get("secs", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8 * u, W)
				var hh := 30.0 * u
				draw_rect(Rect2(2 * u, 92 * u, sz.x - 4 * u, hh), Color(0, 0, 0, 0.25))
				for i in hist.size():
					var h := clampf(float(hist[i]) / hmax, 0.0, 1.0) * hh
					draw_rect(Rect2((2 + i * 1.03) * u, 92 * u + hh - h, maxf(0.8 * u, 1.0), h), W)
				_soeks_keys(["НАЗАД", "СБРОС", ""], u)
		"dose":
			var ls: Array = data.get("lines", [])
			for i in ls.size():
				_sans(Vector2(0, (28 + i * 14) * u), String(ls[i]), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 8.5 * u if i % 2 == 0 else 11 * u, W)
			_soeks_keys(["НАЗАД", "СБРОС", ""], u)

func _soeks_keys(labels: Array, u: float) -> void:
	var y := size.y - 15 * u
	for i in 3:
		var r := Rect2((i * 42.67 + 0.5) * u, y, 41.6 * u, 15 * u)
		draw_rect(r, Color(0.42, 0.43, 0.46))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 5 * u)), Color(0.55, 0.56, 0.60))
		_sans(Vector2(r.position.x, y + 11 * u), String(labels[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8 * u, Color(0.97, 0.97, 0.97))

# ================================================================= Spectrum Techniques ST365A (6-digit red LED)
## data: on, big (up to 6 characters, right-aligned), dim (true = the HV / settings readouts blink while being set)
func _draw_st365() -> void:
	var sz := size
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.10, 0.015, 0.015))
	var cw := sz.x / 6.0
	for i in 6:
		draw_rect(Rect2(i * cw + 2, 2, cw - 4, sz.y - 4), Color(0.32, 0.05, 0.05))      # the six red filter cells
	if not data.get("on", false):
		return
	var dh := sz.y * 0.72
	var st := _lcd_style({"w": dh / 1.75, "h": dh, "t": 0.13, "gap": maxf(1.5, dh * 0.04), "slant": 0.05, "pitch": cw / (dh / 1.75),
		"on": Color(1.0, 0.33, 0.30, 1.0), "ghost": Color(1.0, 0.2, 0.2, 0.05), "shadow": Vector2.ZERO})
	seg_text(String(data.get("big", "")), sz.x - cw * 0.2, sz.y * 0.14, 6, st)
