extends "res://meters4_face.gd"
## Screens of the meters5 meters (old Soviet batch 2, (notes)):
##   "rksb" -- РКСБ-104 reflective 4-digit LCD (no backlight): "÷" overflow in the first digit, "V" low battery in the last
##   "dkp"  -- the view through a ДКП-50А's eyepiece: the lit scale 0-50 Р with the quartz fibre's shadow on it

func _draw() -> void:
	match kind:
		"rksb": _draw_rksb()
		"dkp": _draw_dkp()
		_: super._draw()

# ================================================================= РКСБ-104
## data: on, num (4-char string, "" = blank), over (÷ in the first cell), low_batt ("V" in the last cell), all (segment test)
func _draw_rksb() -> void:
	var sz := size
	_lcd_back(Color(0.66, 0.68, 0.62))
	XF.paint(self, "rksb", data)
	if not data.get("on", false):
		return
	var dh := sz.y * 0.72
	var st := _lcd_style({"w": dh / 1.75, "h": dh, "t": 0.17, "gap": maxf(1.2, dh * 0.03), "slant": 0.06, "pitch": 1.42,
		"shadow": Vector2(sz.x * 0.006, sz.y * 0.012), "on": Color(0.07, 0.08, 0.07, 0.93), "dp": false})
	var num := String(data.get("num", ""))
	if data.get("all", false):
		num = "8888"
	var cells := num
	if data.get("over", false) and cells.length() == 4:
		cells = " " + cells.substr(1)
	if data.get("low_batt", false) and cells.length() == 4:
		cells = cells.substr(0, 3) + " "
	seg_text(cells, sz.x * 0.95, sz.y * 0.13, 4, st)
	var pitch: float = float(st["w"]) * float(st["pitch"])
	var x0: float = sz.x * 0.95 - pitch * 4.0 + (pitch - float(st["w"]))
	var ink: Color = st["on"]
	if data.get("over", false):
		# "÷": a bar with a dot above and below, in the first cell (паспорт §5.4.1 г)
		var c := Vector2(x0 + float(st["w"]) * 0.5, sz.y * 0.13 + dh * 0.5)
		draw_rect(Rect2(c - Vector2(float(st["w"]) * 0.4, dh * 0.045), Vector2(float(st["w"]) * 0.8, dh * 0.09)), ink)
		draw_circle(c - Vector2(0, dh * 0.24), dh * 0.065, ink)
		draw_circle(c + Vector2(0, dh * 0.24), dh * 0.065, ink)
	if data.get("low_batt", false):
		var o := Vector2(x0 + pitch * 3.0, sz.y * 0.13)
		var w: float = st["w"]
		var t := w * 0.17
		draw_line(o + Vector2(w * 0.05, 0), o + Vector2(w * 0.5, dh), ink, t)
		draw_line(o + Vector2(w * 0.95, 0), o + Vector2(w * 0.5, dh), ink, t)

# ================================================================= ДКП-50А through the eyepiece
## data: r (fibre reading in Р; < 0 or > 50 = off the scale, fibre not seen), lit (light at the far end: 0..1)
func _draw_dkp() -> void:
	var sz := size
	var c := sz * 0.5
	var rad := minf(sz.x, sz.y) * 0.48
	# (transparent outside the round stop: the room shows round it, as with one eye at the eyepiece)
	var lit := clampf(float(data.get("lit", 1.0)), 0.0, 1.0)
	# the round field of view: the scale lit from behind (warm, a touch of vignetting)
	var bg := Color(0.93, 0.90, 0.80).lerp(Color(0.10, 0.10, 0.09), 1.0 - lit)
	for i in 12:
		var f := 1.0 - i / 12.0
		draw_circle(c, rad * f, bg.darkened(0.25 * (1.0 - f) * (1.0 - f) + (0.0 if i else 0.25)))
	draw_circle(c, rad * 0.93, bg)
	var ink := Color(0.10, 0.10, 0.12, 0.9 * lit + 0.05)
	# scale: horizontal, 0 at the left, 50 at the right, 2 Р per division, long marks every 10 (russianwarrior.com)
	var x0 := c.x - rad * 0.72
	var x1 := c.x + rad * 0.72
	var y := c.y + rad * 0.05
	draw_line(Vector2(x0, y), Vector2(x1, y), ink, maxf(1.0, rad * 0.01))
	for d in 26:
		var x := lerpf(x0, x1, d / 25.0)
		var big := d % 5 == 0
		draw_line(Vector2(x, y), Vector2(x, y - rad * (0.16 if big else 0.08)), ink, maxf(1.0, rad * (0.012 if big else 0.008)))
		if big:
			_sans(Vector2(x - rad * 0.12, y + rad * 0.17), str(d * 2), HORIZONTAL_ALIGNMENT_CENTER, rad * 0.24, rad * 0.11, ink)
	_sans(Vector2(c.x - rad * 0.3, y - rad * 0.32), "Р", HORIZONTAL_ALIGNMENT_CENTER, rad * 0.6, rad * 0.13, ink)
	_sans(Vector2(c.x - rad * 0.5, y + rad * 0.42), "ДКП-50-А", HORIZONTAL_ALIGNMENT_CENTER, rad * 1.0, rad * 0.09, ink)
	# the fibre: a thin dark vertical line (its image moves along the scale as the chamber discharges)
	var r := float(data.get("r", 0.0))
	if r >= -1.5 and r <= 51.5:
		var fx := lerpf(x0, x1, r / 50.0)
		draw_line(Vector2(fx, c.y - rad * 0.62), Vector2(fx, c.y + rad * 0.55), Color(0.05, 0.05, 0.06, 0.95 * lit + 0.05), maxf(1.5, rad * 0.018))
	# outside the round stop: black
	var ring := PackedVector2Array()
	for i in 49:
		var a := TAU * i / 48.0
		ring.append(c + Vector2(cos(a), sin(a)) * rad * 0.99)
	draw_polyline(ring, Color(0, 0, 0), rad * 0.06)
