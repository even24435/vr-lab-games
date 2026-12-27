extends "res://screen_face.gd"
## Screens of the meters3 meters (kept out of screen_face.gd; same glyph engines):
##   "gscout" -- Gamma-Scout reflective 4-digit LCD: unit, exposure-time captions, mode icons, log bar graph
##   "lud26"  -- Ludlum 26-1 backlit 3½-digit LCD with its annunciator row
##   "gr130"  -- Exploranium GR-130 128 x 128 STN graphics LCD (menu / survey chart / spectrum / dose)

func _draw() -> void:
	match kind:
		"gscout": _draw_gscout()
		"lud26": _draw_lud26()
		"gr130": _draw_gr130()
		_: super._draw()

# ================================================================= Gamma-Scout
## data: big (7-seg text, "" = blank), unit ("usv" | "urem" | ""), cap (0 >1a, 1 <1a, 2 <1m, -1 none), bar (µSv/h),
## icons: pulse, hash, clock, sigma, spk, tri (bools), blink_tri, colon
func _draw_gscout() -> void:
	var sz := size
	_lcd_back(Color(0.70, 0.73, 0.69))
	XF.paint(self, "gscout", data)
	var dh := sz.y * 0.47
	var st := _lcd_style({"w": dh / 1.75, "h": dh, "t": 0.19, "gap": maxf(1.2, dh * 0.03), "slant": 0.08, "pitch": 1.32,
		"shadow": Vector2(sz.y * 0.012, sz.y * 0.016), "dp_last": false})
	var right := sz.x * 0.74
	seg_text(String(data.get("big", "")), right, sz.y * 0.07, 4, st)
	if data.get("colon", false):
		var pitch: float = float(st["w"]) * float(st["pitch"])
		var cx := right - pitch * 2.0 - pitch * 0.12
		for yy in [0.2, 0.4]:
			ann_rect(Rect2(Vector2(cx, sz.y * yy), Vector2(dh * 0.07, dh * 0.07)), true, 60 + int(yy * 10))
	# unit, printed as a fraction (µSv over h), top right
	var unit := String(data.get("unit", "usv"))
	var ux := sz.x * 0.80
	ann(Vector2(ux, sz.y * 0.17), "µSv", sz.y * 0.13, unit == "usv", HORIZONTAL_ALIGNMENT_CENTER, sz.x * 0.17)
	ann(Vector2(ux, sz.y * 0.17), "µrem", sz.y * 0.13, unit == "urem", HORIZONTAL_ALIGNMENT_CENTER, sz.x * 0.17)
	ann_rect(Rect2(Vector2(ux, sz.y * 0.205), Vector2(sz.x * 0.17, maxf(1.5, sz.y * 0.012))), unit != "", 50)
	ann(Vector2(ux, sz.y * 0.33), "h", sz.y * 0.12, unit != "", HORIZONTAL_ALIGNMENT_CENTER, sz.x * 0.17)
	# exposure-time captions under the digits
	var cap := int(data.get("cap", -1))
	var cy := sz.y * 0.66
	ann(Vector2(sz.x * 0.36, cy), ">1a", sz.y * 0.1, cap == 0)
	ann(Vector2(sz.x * 0.47, cy), "<1a", sz.y * 0.1, cap == 1)
	ann(Vector2(sz.x * 0.58, cy), "<1m", sz.y * 0.1, cap == 2)
	# mode icons down the left edge
	var s := sz.y * 0.13
	var lx := sz.x * 0.025
	var ly := sz.y * 0.08
	_icon_pulse(Vector2(lx, ly), s, data.get("pulse", false))
	ann(Vector2(lx, ly + s * 2.1), "#", s * 1.1, data.get("hash", false))
	_icon_clock(Vector2(lx + s * 0.5, ly + s * 2.9), s * 0.5, data.get("clock", false))
	ann(Vector2(lx + s * 1.3, ly + s * 1.05), "Σ", s * 1.1, data.get("sigma", false))
	ann_speaker(Vector2(lx + s * 1.3, ly + s * 1.6), s * 0.9, data.get("spk", false))
	var tri_on: bool = data.get("tri", false) and not data.get("blink_tri", false)
	var tx := sz.x * 0.82
	var ty := sz.y * 0.47
	ann_poly(PackedVector2Array([Vector2(tx, ty + s), Vector2(tx + s * 0.55, ty), Vector2(tx + s * 1.1, ty + s)]), tri_on, 31)
	# logarithmic bar graph: 0.01 .. 100 µSv/h, 4 decades x 5 bars, and the printed scale under it
	var bar := float(data.get("bar", -1.0))
	var n_on := -1
	if bar > 0.0:
		n_on = clampi(int(floor((log(bar) / log(10.0) + 2.0) * 5.0)), 0, 20)
	var bx := sz.x * 0.08
	var bw := sz.x * 0.72
	var by := sz.y * 0.76
	for i in 20:
		var h := sz.y * (0.06 + 0.10 * float(i) / 19.0)
		ann_rect(Rect2(Vector2(bx + bw * float(i) / 20.0, by + sz.y * 0.16 - h), Vector2(bw / 20.0 * 0.55, h)), i <= n_on and n_on >= 0, 100 + i)
	var ink := Color(0.1, 0.11, 0.1, 0.75)
	var f := ThemeDB.fallback_font
	var fs := int(sz.y * 0.075)
	for k in [[0.25, "0.1"], [0.5, "1"], [0.75, "10"], [1.0, "100"]]:
		draw_string(f, Vector2(bx + bw * float(k[0]) - fs, sz.y * 0.985), String(k[1]), HORIZONTAL_ALIGNMENT_CENTER, fs * 2.0, fs, ink)
	draw_string(f, Vector2(bx + bw * 0.25 + fs * 1.1, sz.y * 0.985), "µSv/h", HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * 0.85), ink)

func _icon_pulse(p: Vector2, s: float, lit: bool) -> void:
	var t := maxf(1.5, s * 0.12)
	ann_rect(Rect2(p + Vector2(0, s - t), Vector2(s * 0.35, t)), lit, 40)
	ann_rect(Rect2(p + Vector2(s * 0.3, 0), Vector2(t, s)), lit, 41)
	ann_rect(Rect2(p + Vector2(s * 0.3, 0), Vector2(s * 0.5, t)), lit, 42)
	ann_rect(Rect2(p + Vector2(s * 0.75, 0), Vector2(t, s)), lit, 43)
	ann_rect(Rect2(p + Vector2(s * 0.75, s - t), Vector2(s * 0.35, t)), lit, 44)

func _icon_clock(c: Vector2, r: float, lit: bool) -> void:
	var col := _seg_col(lit, 95, 1, c)
	draw_arc(c, r, 0.0, TAU, 20, col, maxf(1.5, r * 0.2))
	draw_line(c, c + Vector2(0, -r * 0.7), col, maxf(1.5, r * 0.18))
	draw_line(c, c + Vector2(r * 0.5, 0), col, maxf(1.5, r * 0.18))

# ================================================================= Ludlum 26-1
## data: on, all (lamp test), big (text for 3½ digits), k1 (k before cpm/cps), k2, unit ("cpm" "cps" "dpm" "Bq" "mR/h"
## "µSv/h" ""), max, alarm, batt, colon
func _draw_lud26() -> void:
	var sz := size
	var lit: bool = data.get("on", false)
	_lcd_back(Color(0.66, 0.74, 0.62) if lit else Color(0.60, 0.64, 0.58))
	XF.paint(self, "lud26", data)
	var all: bool = data.get("all", false)
	var dh := sz.y * 0.56
	var st := _lcd_style({"w": dh / 1.8, "h": dh, "t": 0.18, "gap": maxf(1.2, dh * 0.03), "slant": 0.08, "pitch": 1.34,
		"shadow": Vector2.ZERO, "half_first": true, "on": Color(0.06, 0.07, 0.06, 0.94)})
	var big := "1.8.8.8" if all else String(data.get("big", ""))
	if data.get("blink", false):
		big = ""
	seg_text(big if lit else "", sz.x * 0.93, sz.y * 0.07, 4, st)
	if data.get("colon", false) or all:
		var pitch: float = float(st["w"]) * float(st["pitch"])
		var cx := sz.x * 0.93 - pitch * 2.0 - pitch * 0.14
		for yy in [0.24, 0.46]:
			ann_rect(Rect2(Vector2(cx, sz.y * yy), Vector2(dh * 0.07, dh * 0.07)), lit, 60 + int(yy * 10))
	# annunciator row along the bottom (manual figure 2.1): battery, MAX, ALARM, k cpm/cps, k dpm/Bq, mR/h µSv/h
	var y := sz.y * 0.80
	var fs := sz.y * 0.13
	var u := String(data.get("unit", ""))
	ann_battery(Rect2(Vector2(sz.x * 0.03, y - fs * 0.75), Vector2(fs * 0.9, fs * 0.6)), 3, lit and (all or data.get("batt", false)))
	ann(Vector2(sz.x * 0.10, y), "MAX", fs, lit and (all or data.get("max", false)))
	ann(Vector2(sz.x * 0.24, y), "ALARM", fs, lit and (all or data.get("alarm", false)))
	ann(Vector2(sz.x * 0.45, y + fs * 0.25), "k", fs * 1.4, lit and (all or data.get("k1", false)))
	ann(Vector2(sz.x * 0.51, y - fs * 0.35), "cpm", fs * 0.75, lit and (all or u == "cpm"))
	ann(Vector2(sz.x * 0.51, y + fs * 0.45), "cps", fs * 0.75, lit and (all or u == "cps"))
	ann(Vector2(sz.x * 0.63, y + fs * 0.25), "k", fs * 1.4, lit and (all or data.get("k2", false)))
	ann(Vector2(sz.x * 0.69, y - fs * 0.35), "dpm", fs * 0.75, lit and (all or u == "dpm"))
	ann(Vector2(sz.x * 0.69, y + fs * 0.45), "Bq", fs * 0.75, lit and (all or u == "Bq"))
	ann(Vector2(sz.x * 0.82, y - fs * 0.35), "mR/h", fs * 0.75, lit and (all or u == "mR/h"))
	ann(Vector2(sz.x * 0.82, y + fs * 0.45), "µSv/h", fs * 0.75, lit and (all or u == "µSv/h"))
	ann(Vector2(sz.x * 0.82, y + fs * 0.45), "", fs * 0.75, false)
	if u == "c" or u == "mR" or u == "µSv":
		ann(Vector2(sz.x * 0.82, y - fs * 0.35), u, fs * 0.75, lit)

# ================================================================= Exploranium GR-130 miniSPEC
## 128 x 128 dot STN graphics LCD. data: screen ("menu" | "survey" | "analysis" | "result" | "dose" | "boot" | "msg"),
## backlight, time, plus per screen: menu items / sel, cps + chart (60 samples) + range, spectrum (128 bins) + LT / CT,
## lines (result text), dose / unit / acc, msg
func _draw_gr130() -> void:
	var sz := size
	var lit: bool = data.get("backlight", false)
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.66, 0.74, 0.60) if lit else Color(0.70, 0.72, 0.64))
	var ink := Color(0.10, 0.12, 0.16)          # blue-black STN pixels
	var u := sz.x / 128.0
	_grid(u)
	var txt := func(s: String, x: float, y: float, h := 7.0, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		_pstr(Vector2(x * u, y * u), s, al, w * u if w > 0.0 else -1.0, h * u, ink)
	var scr := String(data.get("screen", "menu"))
	XF.paint(self, "gr130", data, ink)
	if scr == "boot":
		txt.call("EXPLORANIUM", 0, 30, 7, 128, HORIZONTAL_ALIGNMENT_CENTER)
		txt.call("GR-130 miniSPEC", 0, 44, 7, 128, HORIZONTAL_ALIGNMENT_CENTER)
		txt.call("SOFTWARE 5V15", 0, 62, 7, 128, HORIZONTAL_ALIGNMENT_CENTER)
		txt.call(String(data.get("time", "")), 0, 80, 7, 128, HORIZONTAL_ALIGNMENT_CENTER)
		return
	# top line: screen title left, clock right
	txt.call(String(data.get("title", "")), 1, 8, 7)
	txt.call(String(data.get("time", "")), 0, 8, 7, 127, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(0, 10 * u, sz.x, u), ink)
	match scr:
		"menu":
			var items: Array = data.get("items", [])
			var sel := int(data.get("sel", 0))
			for i in items.size():
				var yy := 22.0 + i * 13.0
				if i == sel:
					draw_rect(Rect2(2 * u, (yy - 9.0) * u, 124 * u, 11 * u), ink)
					_pstr(Vector2(6 * u, yy * u), String(items[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7 * u, Color(0.66, 0.74, 0.60) if lit else Color(0.70, 0.72, 0.64))
				else:
					txt.call(String(items[i]), 6, yy, 7)
		"survey":
			txt.call(String(data.get("state", "MEAS")), 1, 22, 7)
			var cps := String(data.get("cps", "0"))
			txt.call(cps, 0, 40, 14, 110, HORIZONTAL_ALIGNMENT_RIGHT)
			txt.call("cps", 0, 40, 7, 127, HORIZONTAL_ALIGNMENT_RIGHT)
			if data.get("alarm", false):
				draw_rect(Rect2(1 * u, 26 * u, 40 * u, 11 * u), ink)
				_pstr(Vector2(3 * u, 35 * u), "ALARM", HORIZONTAL_ALIGNMENT_LEFT, -1, 7 * u, Color(0.66, 0.74, 0.60))
			# chart recorder: last 60 samples, newest right, full scale = range
			var ch: Array = data.get("chart", [])
			var rng := float(data.get("range", 100.0))
			var x0 := 6.0
			var y0 := 122.0
			var hh := 70.0
			draw_rect(Rect2(x0 * u, (y0 - hh) * u, 120 * u, hh * u), ink, false, u)
			txt.call(str(int(rng)), x0 + 1, y0 - hh + 8, 5)
			for i in ch.size():
				var v := clampf(float(ch[i]) / rng, 0.0, 1.0)
				var x := x0 + 120.0 - (ch.size() - i) * 2.0
				if x < x0:
					continue
				draw_rect(Rect2(x * u, (y0 - v * hh) * u, 2 * u, v * hh * u), ink)
		"analysis":
			txt.call("ANALYSIS  LIVE", 1, 20, 6)
			txt.call("LT %3ds  ST %3ds" % [int(data.get("lt", 0)), int(data.get("st", 0))], 1, 29, 6)
			var spec: PackedFloat32Array = data.get("spec", PackedFloat32Array())
			var mx := 1.0
			for v in spec:
				mx = maxf(mx, v)
			var x0 := 0.0
			var y0 := 124.0
			var hh := 86.0
			draw_rect(Rect2(0, (y0 - hh) * u, 128 * u, hh * u), ink, false, u)
			for i in mini(spec.size(), 128):
				var v := clampf(log(1.0 + spec[i]) / log(1.0 + mx), 0.0, 1.0)
				draw_rect(Rect2((x0 + i) * u, (y0 - v * hh) * u, u, v * hh * u), ink)
			txt.call("0-3.0MeV  LOG", 0, y0 - hh + 8, 5, 126, HORIZONTAL_ALIGNMENT_RIGHT)
		"result":
			var lines: Array = data.get("lines", [])
			for i in lines.size():
				txt.call(String(lines[i]), 2, 24.0 + i * 11.0, 7)
		"dose":
			txt.call("MEAS NaI", 1, 22, 7)
			if data.get("over", false):
				txt.call("OVERLOAD", 0, 58, 14, 128, HORIZONTAL_ALIGNMENT_CENTER)
			else:
				txt.call(String(data.get("dose", "0.0")), 0, 58, 14, 100, HORIZONTAL_ALIGNMENT_RIGHT)
				txt.call(String(data.get("dunit", "uR/h")), 0, 58, 7, 127, HORIZONTAL_ALIGNMENT_RIGHT)
			txt.call("ACC " + String(data.get("acc", "0.0")), 1, 84, 7)
			if data.get("alarm", false):
				txt.call("ALARM", 1, 100, 7)
		"msg":
			var ls: PackedStringArray = String(data.get("msg", "")).split("\n")
			for i in ls.size():
				txt.call(ls[i], 0, 50.0 + i * 12.0, 7, 128, HORIZONTAL_ALIGNMENT_CENTER)
