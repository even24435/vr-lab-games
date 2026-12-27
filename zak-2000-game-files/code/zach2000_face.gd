extends "res://meters5_face.gd"
## The Zach 2000's screen (zach2000.gd): a white reflective LCD with black print, all Russian (the designer's spec).
## kind "zach". data: on, boot, bl (backlight), mode (title line), big, unit, over (bool), sub (lines under the big
## number: [[label, value], ...]), keys (soft-key labels for the three keys), snd (clicks on), batt (0..1), alarm,
## ncorner ([neutron cps, neutron Sv/h], the bottom-right corner), shut (the filter shutter closed: "β ЗАКР.").
## The caller only calls set_data when the shown text changes, so the viewport renders once per change.

func _draw() -> void:
	if kind == "zach":
		_draw_zach()
	else:
		super._draw()

func _draw_zach() -> void:
	var sz := size
	var u := sz.x / 124.0                       # layout units (the 31 mm wide glass = 124 units, 4 per mm)
	var on: bool = data.get("on", false)
	var bl: bool = data.get("bl", false)
	# white LCD: a cool grey-white unlit, near paper-white with the backlight
	_lcd_back(Color(0.95, 0.965, 0.96) if (bl and on) else Color(0.83, 0.85, 0.83))
	XF.paint(self, "zach", data)
	if not on:
		return
	var ink := Color(0.05, 0.05, 0.06, 0.95)
	var faint := Color(0.05, 0.05, 0.06, 0.55)
	if data.get("boot", false):
		_sans(Vector2(0, 52 * u), "ЗАК-2000", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 19 * u, ink)
		_sans(Vector2(0, 68 * u), "ДОЗИМЕТР-РАДИОМЕТР", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 8 * u, ink)
		_sans(Vector2(0, 84 * u), "САМОКОНТРОЛЬ…", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 8 * u, faint)
		return
	# title line: mode on the left, sound and battery on the right; a rule under it
	_sans(Vector2(3 * u, 10 * u), String(data.get("mode", "")), HORIZONTAL_ALIGNMENT_LEFT, 84 * u, 8 * u, ink)
	var bx := Vector2(105 * u, 3 * u)
	draw_rect(Rect2(bx, Vector2(15 * u, 7 * u)), ink, false, maxf(1.0, 0.8 * u))
	draw_rect(Rect2(bx + Vector2(15 * u, 2 * u), Vector2(1.5 * u, 3 * u)), ink)
	var lv := clampf(float(data.get("batt", 1.0)), 0.0, 1.0)
	for i in int(ceil(lv * 3.0)):
		draw_rect(Rect2(bx + Vector2((1.3 + i * 4.6) * u, 1.3 * u), Vector2(3.6 * u, 4.4 * u)), ink)
	var sp := Vector2(92 * u, 3.5 * u)
	draw_colored_polygon(PackedVector2Array([sp + Vector2(0, 2) * u, sp + Vector2(2, 2) * u, sp + Vector2(5, 0) * u, sp + Vector2(5, 6) * u, sp + Vector2(2, 4) * u, sp + Vector2(0, 4) * u]), ink)
	if not data.get("snd", true):
		draw_line(sp + Vector2(6, 0.5) * u, sp + Vector2(10, 5.5) * u, ink, maxf(1.0, u))
		draw_line(sp + Vector2(10, 0.5) * u, sp + Vector2(6, 5.5) * u, ink, maxf(1.0, u))
	else:
		draw_arc(sp + Vector2(5, 3) * u, 3.0 * u, -0.9, 0.9, 6, ink, maxf(1.0, 0.7 * u))
	draw_line(Vector2(2 * u, 13 * u), Vector2(sz.x - 2 * u, 13 * u), faint, maxf(1.0, 0.6 * u))
	var paper := Color(0.95, 0.965, 0.96) if bl else Color(0.83, 0.85, 0.83)
	if data.get("alarm", false):
		draw_rect(Rect2(Vector2(2 * u, 15 * u), Vector2(sz.x - 4 * u, 9 * u)), ink)
		_sans(Vector2(0, 22.5 * u), String(data.get("alarm_txt", "ПОРОГ!")), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 7.5 * u, paper)
	# the main reading: big black digits in the middle, the unit under them on the right
	var big := String(data.get("big", ""))
	var fs := 34.0 if big.length() <= 5 else (28.0 if big.length() <= 7 else (20.0 if big.length() <= 10 else 17.0))
	_sans(Vector2(0, 58 * u), big, HORIZONTAL_ALIGNMENT_CENTER, sz.x, fs * u, ink)
	_sans(Vector2(0, 70 * u), String(data.get("unit", "")), HORIZONTAL_ALIGNMENT_RIGHT, sz.x - 6 * u, 9 * u, ink)
	# (over-range: just "> max" and the ПЕРЕГРУЗКА bar above; no second label here)
	# the lines under it: dose, error, a probe's count rate ...
	var y := 82.0
	for row in data.get("sub", []):
		_sans(Vector2(3 * u, y * u), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, 50 * u, 7.5 * u, ink)
		_sans(Vector2(0, y * u), String(row[1]), HORIZONTAL_ALIGNMENT_RIGHT, sz.x - 3 * u, 7.5 * u, ink)
		y += 9.5
	# bottom right corner, smaller: the neutron channel (count rate, then dose rate), in every mode
	var ky := sz.y - 11 * u
	var nc: Array = data.get("ncorner", [])
	if nc.size() == 2:
		_sans(Vector2(0, ky - 11.0 * u), String(nc[0]), HORIZONTAL_ALIGNMENT_RIGHT, sz.x - 3 * u, 8.5 * u, ink)
		_sans(Vector2(0, ky - 2.2 * u), String(nc[1]), HORIZONTAL_ALIGNMENT_RIGHT, sz.x - 3 * u, 8.5 * u, ink)
	# bottom left, its own spot: the filter shutter closed over the Бета-1-1 window (zach2000.gd set_shutter)
	if data.get("shut", false):
		_sans(Vector2(3 * u, ky - 2.2 * u), "β ЗАКР.", HORIZONTAL_ALIGNMENT_LEFT, 40 * u, 8.5 * u, ink)
	# soft-key bar: what the three keys do on this screen
	var keys: Array = data.get("keys", ["", "", ""])
	draw_line(Vector2(2 * u, ky), Vector2(sz.x - 2 * u, ky), faint, maxf(1.0, 0.6 * u))
	for i in 3:
		var x0 := (2.0 + i * 40.0) * u
		_sans(Vector2(x0, sz.y - 3 * u), String(keys[i]), HORIZONTAL_ALIGNMENT_CENTER, 40 * u, 7 * u, ink)
		if i > 0:
			draw_line(Vector2(x0, ky + 1.5 * u), Vector2(x0, sz.y - 1.5 * u), faint, maxf(1.0, 0.6 * u))
