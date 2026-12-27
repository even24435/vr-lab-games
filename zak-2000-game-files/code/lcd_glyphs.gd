extends RefCounted
## Shared glyph generators for the instrument screens (screen_face.gd). Everything is built once and cached:
##   - a 5x7 dot-matrix font (5x8 cell with one descender row), the HD44780 / Adafruit-GFX style font that small
##     instrument LCDs and OLEDs really use; Latin, digits, the radiation symbols (µ α β γ Σ ± ° ²) and the Cyrillic
##     the Soviet / Ukrainian meters need. Cached per glyph as run-length rectangles on the device's own pixel grid.
##   - big bitmap digits: stroke outlines rasterised once onto the device's pixel grid at any height and weight
##     (the large readout fonts of the RadiaCode / RadEye / AlphaHound class of displays).
##   - 7-segment cells: mitred segment polygons with real inter-segment gaps and slant, cached per cell style.
##   - a small grain texture (mipmapped) for the uneven contrast of a real LCD.
## Geometry rather than a texture atlas: rectangles on the pixel grid and vector segments stay crisp at every
## distance (the face itself is a viewport texture, supersampled by main.gd's face shader).

# ---------------------------------------------------------------- 5x7 font: 7 rows (+ optional 8th descender row)
const F := {
	" ": ".....|.....|.....|.....|.....|.....|.....",
	"A": ".###.|#...#|#...#|#####|#...#|#...#|#...#", "B": "####.|#...#|#...#|####.|#...#|#...#|####.",
	"C": ".###.|#...#|#....|#....|#....|#...#|.###.", "D": "####.|#...#|#...#|#...#|#...#|#...#|####.",
	"E": "#####|#....|#....|####.|#....|#....|#####", "F": "#####|#....|#....|####.|#....|#....|#....",
	"G": ".###.|#...#|#....|#.###|#...#|#...#|.####", "H": "#...#|#...#|#...#|#####|#...#|#...#|#...#",
	"I": ".###.|..#..|..#..|..#..|..#..|..#..|.###.", "J": "..###|...#.|...#.|...#.|...#.|#..#.|.##..",
	"K": "#...#|#..#.|#.#..|##...|#.#..|#..#.|#...#", "L": "#....|#....|#....|#....|#....|#....|#####",
	"M": "#...#|##.##|#.#.#|#.#.#|#...#|#...#|#...#", "N": "#...#|#...#|##..#|#.#.#|#..##|#...#|#...#",
	"O": ".###.|#...#|#...#|#...#|#...#|#...#|.###.", "P": "####.|#...#|#...#|####.|#....|#....|#....",
	"Q": ".###.|#...#|#...#|#...#|#.#.#|#..#.|.##.#", "R": "####.|#...#|#...#|####.|#.#..|#..#.|#...#",
	"S": ".####|#....|#....|.###.|....#|....#|####.", "T": "#####|..#..|..#..|..#..|..#..|..#..|..#..",
	"U": "#...#|#...#|#...#|#...#|#...#|#...#|.###.", "V": "#...#|#...#|#...#|#...#|#...#|.#.#.|..#..",
	"W": "#...#|#...#|#...#|#.#.#|#.#.#|#.#.#|.#.#.", "X": "#...#|#...#|.#.#.|..#..|.#.#.|#...#|#...#",
	"Y": "#...#|#...#|.#.#.|..#..|..#..|..#..|..#..", "Z": "#####|....#|...#.|..#..|.#...|#....|#####",
	"a": ".....|.....|.###.|....#|.####|#...#|.####", "b": "#....|#....|#.##.|##..#|#...#|#...#|####.",
	"c": ".....|.....|.###.|#....|#....|#...#|.###.", "d": "....#|....#|.##.#|#..##|#...#|#...#|.####",
	"e": ".....|.....|.###.|#...#|#####|#....|.###.", "f": "..##.|.#..#|.#...|###..|.#...|.#...|.#...",
	"g": ".....|.....|.####|#...#|#...#|.####|....#|.###.", "h": "#....|#....|#.##.|##..#|#...#|#...#|#...#",
	"i": "..#..|.....|.##..|..#..|..#..|..#..|.###.", "j": "...#.|.....|..##.|...#.|...#.|...#.|#..#.|.##..",
	"k": "#....|#....|#..#.|#.#..|##...|#.#..|#..#.", "l": ".##..|..#..|..#..|..#..|..#..|..#..|.###.",
	"m": ".....|.....|##.#.|#.#.#|#.#.#|#.#.#|#.#.#", "n": ".....|.....|#.##.|##..#|#...#|#...#|#...#",
	"o": ".....|.....|.###.|#...#|#...#|#...#|.###.", "p": ".....|.....|####.|#...#|#...#|####.|#....|#....",
	"q": ".....|.....|.####|#...#|#...#|.####|....#|....#", "r": ".....|.....|#.##.|##..#|#....|#....|#....",
	"s": ".....|.....|.###.|#....|.###.|....#|####.", "t": ".#...|.#...|###..|.#...|.#...|.#..#|..##.",
	"u": ".....|.....|#...#|#...#|#...#|#..##|.##.#", "v": ".....|.....|#...#|#...#|#...#|.#.#.|..#..",
	"w": ".....|.....|#...#|#...#|#.#.#|#.#.#|.#.#.", "x": ".....|.....|#...#|.#.#.|..#..|.#.#.|#...#",
	"y": ".....|.....|#...#|#...#|#...#|.####|....#|.###.", "z": ".....|.....|#####|...#.|..#..|.#...|#####",
	"0": ".###.|#...#|#...#|#...#|#...#|#...#|.###.", "Ø": ".###.|#...#|#..##|#.#.#|##..#|#...#|.###.",
	"1": "..#..|.##..|..#..|..#..|..#..|..#..|.###.", "2": ".###.|#...#|....#|...#.|..#..|.#...|#####",
	"3": "#####|...#.|..#..|...#.|....#|#...#|.###.", "4": "...#.|..##.|.#.#.|#..#.|#####|...#.|...#.",
	"5": "#####|#....|####.|....#|....#|#...#|.###.", "6": "..##.|.#...|#....|####.|#...#|#...#|.###.",
	"7": "#####|....#|...#.|..#..|.#...|.#...|.#...", "8": ".###.|#...#|#...#|.###.|#...#|#...#|.###.",
	"9": ".###.|#...#|#...#|.####|....#|...#.|.##..",
	".": ".....|.....|.....|.....|.....|##...|##...", ",": ".....|.....|.....|.....|##...|.#...|#....",
	":": ".....|##...|##...|.....|##...|##...|.....", ";": ".....|##...|##...|.....|##...|.#...|#....",
	"-": ".....|.....|.....|####.|.....|.....|.....", "+": ".....|..#..|..#..|#####|..#..|..#..|.....",
	"/": "....#|....#|...#.|..#..|.#...|#....|#....", "%": "##...|##..#|...#.|..#..|.#...|#..##|...##",
	"(": "..#..|.#...|#....|#....|#....|.#...|..#..", ")": "#....|.#...|..#..|..#..|..#..|.#...|#....",
	"<": "...#.|..#..|.#...|#....|.#...|..#..|...#.", ">": "#....|.#...|..#..|...#.|..#..|.#...|#....",
	"=": ".....|.....|#####|.....|#####|.....|.....", "!": "#....|#....|#....|#....|#....|.....|#....",
	"?": ".###.|#...#|....#|...#.|..#..|.....|..#..", "_": ".....|.....|.....|.....|.....|.....|.....|#####",
	"^": "..#..|.#.#.|#...#|.....|.....|.....|.....", "*": ".....|..#..|#.#.#|.###.|#.#.#|..#..|.....",
	"|": "#....|#....|#....|#....|#....|#....|#....", "'": "#....|#....|.....|.....|.....|.....|.....",
	"[": "###..|#....|#....|#....|#....|#....|###..", "]": "###..|..#..|..#..|..#..|..#..|..#..|###..",
	"°": ".##..|#..#.|#..#.|.##..|.....|.....|.....", "·": ".....|.....|.....|#....|.....|.....|.....",
	"µ": ".....|.....|#...#|#...#|#...#|##..#|#.##.|#....", "α": ".....|.....|.##.#|#..#.|#..#.|#..#.|.##.#",
	"β": ".##..|#..#.|###..|#..#.|#...#|##..#|#.##.|#....", "γ": ".....|.....|#...#|.#.#.|.#.#.|..#..|..#..|..#..",
	"Σ": "#####|#....|.#...|..#..|.#...|#....|#####", "±": "..#..|..#..|#####|..#..|..#..|.....|#####",
	"²": "##...|..#..|.#...|###..|.....|.....|.....", "▲": ".....|.....|..#..|.###.|#####|.....|.....",
	"◁": "....#|...##|..###|.####|..###|...##|....#", "▷": "#....|##...|###..|####.|###..|##...|#....",
	"☼": "..#..|#.#.#|.###.|##.##|.###.|#.#.#|..#..",
	# Cyrillic (the letters the MKS-01SA1M / RadiaScan-701A screens use, plus the common ones)
	"А": ".###.|#...#|#...#|#####|#...#|#...#|#...#", "Б": "#####|#....|#....|####.|#...#|#...#|####.",
	"В": "####.|#...#|#...#|####.|#...#|#...#|####.", "Г": "#####|#....|#....|#....|#....|#....|#....",
	"Д": "..##.|.#.#.|.#.#.|.#.#.|.#.#.|#####|#...#", "Е": "#####|#....|#....|####.|#....|#....|#####",
	"З": ".###.|#...#|....#|..##.|....#|#...#|.###.", "И": "#...#|#...#|#..##|#.#.#|##..#|#...#|#...#",
	"К": "#...#|#..#.|#.#..|##...|#.#..|#..#.|#...#", "Л": "..###|.#..#|.#..#|.#..#|.#..#|.#..#|#...#",
	"М": "#...#|##.##|#.#.#|#.#.#|#...#|#...#|#...#", "Н": "#...#|#...#|#...#|#####|#...#|#...#|#...#",
	"О": ".###.|#...#|#...#|#...#|#...#|#...#|.###.", "П": "#####|#...#|#...#|#...#|#...#|#...#|#...#",
	"Р": "####.|#...#|#...#|####.|#....|#....|#....", "С": ".###.|#...#|#....|#....|#....|#...#|.###.",
	"Т": "#####|..#..|..#..|..#..|..#..|..#..|..#..", "У": "#...#|#...#|#...#|.####|....#|#...#|.###.",
	"Ф": "..#..|.###.|#.#.#|#.#.#|#.#.#|.###.|..#..", "Х": "#...#|#...#|.#.#.|..#..|.#.#.|#...#|#...#",
	"Ц": "#..#.|#..#.|#..#.|#..#.|#..#.|#####|....#", "Ч": "#...#|#...#|#...#|.####|....#|....#|....#",
	"Ш": "#.#.#|#.#.#|#.#.#|#.#.#|#.#.#|#.#.#|#####", "Ь": "#....|#....|#....|####.|#...#|#...#|####.",
	"Я": ".####|#...#|#...#|.####|..#.#|.#..#|#...#",
	"а": ".....|.....|.###.|....#|.####|#...#|.####", "б": "..###|.#...|#....|####.|#...#|#...#|.###.",
	"в": ".....|.....|####.|#...#|####.|#...#|####.", "г": ".....|.....|#####|#....|#....|#....|#....",
	"д": ".....|.....|..##.|.#.#.|.#.#.|#####|#...#", "е": ".....|.....|.###.|#...#|#####|#....|.###.",
	"з": ".....|.....|.###.|#...#|..##.|#...#|.###.", "и": ".....|.....|#...#|#..##|#.#.#|##..#|#...#",
	"к": ".....|.....|#..#.|#.#..|##...|#.#..|#..#.", "л": ".....|.....|..###|.#..#|.#..#|.#..#|#...#",
	"м": ".....|.....|#...#|##.##|#.#.#|#...#|#...#", "н": ".....|.....|#...#|#...#|#####|#...#|#...#",
	"о": ".....|.....|.###.|#...#|#...#|#...#|.###.", "п": ".....|.....|#####|#...#|#...#|#...#|#...#",
	"р": ".....|.....|####.|#...#|#...#|####.|#....|#....", "с": ".....|.....|.###.|#....|#....|#...#|.###.",
	"т": ".....|.....|#####|..#..|..#..|..#..|..#..", "у": ".....|.....|#...#|#...#|#...#|.####|....#|.###.",
	"ч": ".....|.....|#...#|#...#|.####|....#|....#", "ь": ".....|.....|#....|#....|####.|#...#|####.",
	"я": ".....|.....|.####|#...#|.####|.#..#|#...#",
}

static var _small := {}     # "ch|prop" -> [runs: Array[Rect2i] in dots, advance]
static var _big := {}       # "ch|h|s" -> [runs, advance]
static var _segs := {}      # style key -> Dictionary seg name -> PackedVector2Array (unslanted, cell origin)
static var _grain: ImageTexture

## [runs, advance] of one 5x7 glyph. prop: trim empty columns (proportional font), else 5 wide + 1 gap.
static func small(ch: String, prop: bool) -> Array:
	var key := ch + ("|p" if prop else "|m")
	if _small.has(key):
		return _small[key]
	var src: String = F.get(ch, F.get(ch.to_upper(), ".###.|#...#|....#|...#.|..#..|.....|..#.."))
	var rows := src.split("|")
	var x0 := 5
	var x1 := -1
	for r in rows:
		for x in range(5):
			if r[x] == "#":
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
	var runs: Array = []
	for y in range(rows.size()):
		var r: String = rows[y]
		var x := 0
		while x < 5:
			if r[x] == "#":
				var s := x
				while x < 5 and r[x] == "#":
					x += 1
				# proportional: start at the first inked column; monospace: centre the ink in the 5-dot cell
				var sh := (x0 if prop else x0 - (5 - (x1 - x0 + 1)) / 2) if x1 >= 0 else 0
				runs.append(Rect2i(s - sh, y, x - s, 1))
			else:
				x += 1
	var adv := 6
	if prop:
		adv = (x1 - x0 + 2) if x1 >= 0 else 3
	var out := [runs, adv]
	_small[key] = out
	return out

# ---------------------------------------------------------------- big digits: stroke paths in a 6 x 10 box
const BIG := {
	"0": [[[1, 0], [5, 0], [6, 1], [6, 9], [5, 10], [1, 10], [0, 9], [0, 1], [1, 0]]],
	"1": [[[1.2, 2.2], [3.6, 0], [3.6, 10]]],
	"2": [[[0, 1.6], [1.2, 0], [4.8, 0], [6, 1.2], [6, 3.8], [5, 5], [1, 5], [0, 6.2], [0, 10], [6, 10]]],
	"3": [[[0, 1], [1, 0], [5, 0], [6, 1], [6, 4], [5, 5], [2, 5]], [[5, 5], [6, 6], [6, 9], [5, 10], [1, 10], [0, 9]]],
	"4": [[[4.6, 10], [4.6, 0], [0, 6.8], [6, 6.8]]],
	"5": [[[6, 0], [0, 0], [0, 5], [5, 5], [6, 6], [6, 9], [5, 10], [1, 10], [0, 9]]],
	"6": [[[5.6, 0], [2.2, 0], [0, 2.2], [0, 9], [1, 10], [5, 10], [6, 9], [6, 6], [5, 5], [0, 5]]],
	"7": [[[0, 0], [6, 0], [6, 1.6], [2.4, 10]]],
	"8": [[[1, 0], [5, 0], [6, 1], [6, 4], [5, 5], [1, 5], [0, 4], [0, 1], [1, 0]],
		[[1, 5], [5, 5], [6, 6], [6, 9], [5, 10], [1, 10], [0, 9], [0, 6], [1, 5]]],
	"9": [[[0.4, 10], [3.8, 10], [6, 7.8], [6, 1], [5, 0], [1, 0], [0, 1], [0, 4], [1, 5], [6, 5]]],
	"-": [[[1, 5.2], [5, 5.2]]],
}

## [runs, advance] of a big glyph `h` pixels tall with stroke `s` pixels, or [] when it has no big form.
static func big(ch: String, h: int, s: int) -> Array:
	var key := "%s|%d|%d" % [ch, h, s]
	if _big.has(key):
		return _big[key]
	var out: Array = []
	if ch == "." or ch == "," or ch == ":":
		var runs: Array = []
		var d := maxi(s, 1)
		if ch == ":":
			runs.append(Rect2i(0, int(h * 0.28), d, d))
			runs.append(Rect2i(0, int(h * 0.72) - d, d, d))
		else:
			runs.append(Rect2i(0, h - d, d, d))
			if ch == ",":
				runs.append(Rect2i(maxi(d - 1, 0), h, 1, maxi(1, d / 2 + 1)))
		out = [runs, d + maxi(1, s / 2 + 1)]
	elif BIG.has(ch):
		var w := maxi(int(round(h * 0.58)), s * 3)
		var sx := (w - s) / 6.0
		var sy := (h - s) / 10.0
		var off := Vector2(s * 0.5, s * 0.5)
		var segs: Array = []
		for path in BIG[ch]:
			for i in range(path.size() - 1):
				segs.append([Vector2(path[i][0] * sx, path[i][1] * sy) + off, Vector2(path[i + 1][0] * sx, path[i + 1][1] * sy) + off])
		var r2 := (s * 0.5) * (s * 0.5) + 0.15
		var runs: Array = []
		for y in range(h):
			var x := 0
			var start := -1
			while x <= w:
				var lit := false
				if x < w:
					var p := Vector2(x + 0.5, y + 0.5)
					for sg in segs:
						var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, sg[0], sg[1])
						if p.distance_squared_to(q) <= r2:
							lit = true
							break
				if lit and start < 0:
					start = x
				elif not lit and start >= 0:
					runs.append(Rect2i(start, y, x - start, 1))
					start = -1
				x += 1
		out = [runs, w + maxi(2, int(round(s * 0.9)))]
	_big[key] = out
	return out

# ---------------------------------------------------------------- 7-segment cells
## Mitred LCD segments of a w x h cell with stroke t, each shrunk by gap/2 so neighbours stand apart.
## Returns {"a".."g": PackedVector2Array} (unslanted; the caller slants and places them).
static func seg7(w: float, h: float, t: float, gap: float) -> Dictionary:
	var key := "%.2f|%.2f|%.2f|%.2f" % [w, h, t, gap]
	if _segs.has(key):
		return _segs[key]
	var m := h * 0.5
	var raw := {
		"a": [Vector2(0, 0), Vector2(w, 0), Vector2(w - t, t), Vector2(t, t)],
		"b": [Vector2(w, 0), Vector2(w, m), Vector2(w - t * 0.5, m), Vector2(w - t, m - t * 0.5), Vector2(w - t, t)],
		"c": [Vector2(w, m), Vector2(w, h), Vector2(w - t, h - t), Vector2(w - t, m + t * 0.5), Vector2(w - t * 0.5, m)],
		"d": [Vector2(t, h - t), Vector2(w - t, h - t), Vector2(w, h), Vector2(0, h)],
		"e": [Vector2(0, m), Vector2(t * 0.5, m), Vector2(t, m + t * 0.5), Vector2(t, h - t), Vector2(0, h)],
		"f": [Vector2(0, 0), Vector2(t, t), Vector2(t, m - t * 0.5), Vector2(t * 0.5, m), Vector2(0, m)],
		"g": [Vector2(t * 0.5, m), Vector2(t, m - t * 0.5), Vector2(w - t, m - t * 0.5), Vector2(w - t * 0.5, m),
			Vector2(w - t, m + t * 0.5), Vector2(t, m + t * 0.5)],
	}
	var out := {}
	for k in raw:
		out[k] = _inset(PackedVector2Array(raw[k]), gap * 0.5)
	_segs[key] = out
	return out

## Shrinks a convex polygon by d on every edge (mitred corners).
static func _inset(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var n := p.size()
	var area := 0.0
	for i in range(n):
		area += p[i].cross(p[(i + 1) % n])
	var sgn := 1.0 if area > 0.0 else -1.0
	var lines: Array = []
	for i in range(n):
		var a := p[i]
		var b := p[(i + 1) % n]
		var dir := (b - a).normalized()
		var nrm := Vector2(-dir.y, dir.x) * sgn          # inward normal
		lines.append([a + nrm * d, dir])
	var out := PackedVector2Array()
	for i in range(n):
		var l0: Array = lines[(i - 1 + n) % n]
		var l1: Array = lines[i]
		var hit = Geometry2D.line_intersects_line(l0[0], l0[1], l1[0], l1[1])
		out.append(hit if hit != null else (l1[0] as Vector2))
	return out

const SEG7 := {
	"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc",
	"8": "abcdefg", "9": "abcfgd", "-": "g", " ": "", "_": "d", "O": "abcdef", "L": "def", "E": "adefg", "r": "eg",
	"H": "bcefg", "P": "abefg", "n": "ceg", "b": "cdefg", "t": "defg", "F": "aefg", "S": "afgcd", "h": "cefg",
	"o": "cdeg", "u": "cde", "d": "bcdeg", "C": "adef", "A": "abcefg", "c": "deg", "i": "c", "U": "bcdef", "y": "bcdfg",
	"J": "bcde", "G": "acdef", "q": "abcfg", "°": "abfg",
}

## 14-segment alphanumeric cell (FH 40's text line): the 7-segment outline with the middle bar split (g | G), the
## centre verticals i / l and the four diagonals h j (top) k m (bottom).
static func seg14(w: float, h: float, t: float, gap: float) -> Dictionary:
	var key := "14|%.2f|%.2f|%.2f|%.2f" % [w, h, t, gap]
	if _segs.has(key):
		return _segs[key]
	var base := seg7(w, h, t, 0.0)
	var m := h * 0.5
	var c := w * 0.5
	var raw := {}
	for k in ["a", "b", "c", "d", "e", "f"]:
		raw[k] = base[k]
	raw["g"] = PackedVector2Array([Vector2(t * 0.5, m), Vector2(t, m - t * 0.5), Vector2(c - t * 0.5, m - t * 0.5), Vector2(c, m),
		Vector2(c - t * 0.5, m + t * 0.5), Vector2(t, m + t * 0.5)])
	raw["G"] = PackedVector2Array([Vector2(c, m), Vector2(c + t * 0.5, m - t * 0.5), Vector2(w - t, m - t * 0.5), Vector2(w - t * 0.5, m),
		Vector2(w - t, m + t * 0.5), Vector2(c + t * 0.5, m + t * 0.5)])
	raw["i"] = PackedVector2Array([Vector2(c - t * 0.5, t), Vector2(c + t * 0.5, t), Vector2(c + t * 0.5, m - t * 0.5), Vector2(c, m), Vector2(c - t * 0.5, m - t * 0.5)])
	raw["l"] = PackedVector2Array([Vector2(c, m), Vector2(c + t * 0.5, m + t * 0.5), Vector2(c + t * 0.5, h - t), Vector2(c - t * 0.5, h - t), Vector2(c - t * 0.5, m + t * 0.5)])
	var dg := func(p0: Vector2, p1: Vector2) -> PackedVector2Array:
		var d := (p1 - p0).normalized()
		var n := Vector2(-d.y, d.x) * t * 0.42
		return PackedVector2Array([p0 + n, p1 + n, p1 - n, p0 - n])
	raw["h"] = dg.call(Vector2(t * 1.5, t * 1.5), Vector2(c - t * 0.9, m - t * 0.9))
	raw["j"] = dg.call(Vector2(w - t * 1.5, t * 1.5), Vector2(c + t * 0.9, m - t * 0.9))
	raw["k"] = dg.call(Vector2(c - t * 0.9, m + t * 0.9), Vector2(t * 1.5, h - t * 1.5))
	raw["m"] = dg.call(Vector2(c + t * 0.9, m + t * 0.9), Vector2(w - t * 1.5, h - t * 1.5))
	var out := {}
	for k in raw:
		out[k] = _inset(raw[k], gap * 0.5)
	_segs[key] = out
	return out

const SEG14 := {
	" ": "", "-": "gG", "0": "abcdefjk", "1": "bcj", "2": "abgGed", "3": "abcdG", "4": "fgGbc", "5": "afgGcd", "6": "afedcgG",
	"7": "abc", "8": "abcdefgG", "9": "abcdfgG", "A": "abcefgG", "B": "abcdGil", "C": "adef", "D": "abcdil", "E": "adefg",
	"F": "aefg", "G": "acdefG", "H": "bcefgG", "I": "adil", "J": "bcde", "K": "efgjm", "L": "def", "M": "bcefhj",
	"N": "bcefhm", "O": "abcdef", "P": "abefgG", "Q": "abcdefm", "R": "abefgGm", "S": "afgGcd", "T": "ail", "U": "bcdef",
	"V": "efkj", "W": "bcefkm", "X": "hjkm", "Y": "hjl", "Z": "adjk", "/": "jk", "+": "gGil", "*": "gGhijklm",
}

# ---------------------------------------------------------------- LCD grain
## 64 x 64 smooth value noise in the alpha channel (mipmapped), stretched over a face for uneven contrast.
static func grain() -> ImageTexture:
	if _grain != null:
		return _grain
	var n := 64
	var rng := RandomNumberGenerator.new()
	rng.seed = 7351
	var g := 9
	var lat := PackedFloat32Array()
	for i in range(g * g):
		lat.append(rng.randf())
	var img := Image.create(n, n, false, Image.FORMAT_LA8)
	for y in range(n):
		for x in range(n):
			var fx := float(x) / n * (g - 1)
			var fy := float(y) / n * (g - 1)
			var ix := int(fx)
			var iy := int(fy)
			var tx := smoothstep(0.0, 1.0, fx - ix)
			var ty := smoothstep(0.0, 1.0, fy - iy)
			var v := lerpf(lerpf(lat[iy * g + ix], lat[iy * g + ix + 1], tx), lerpf(lat[(iy + 1) * g + ix], lat[(iy + 1) * g + ix + 1], tx), ty)
			v = clampf(v * 0.85 + rng.randf() * 0.15, 0.0, 1.0)      # a little fine speckle on the smooth mottling
			img.set_pixel(x, y, Color(0, 0, 0, v))
	img.generate_mipmaps()
	_grain = ImageTexture.create_from_image(img)
	return _grain

## Deterministic 0..1 hash (no per-frame randomness: the faces redraw twice a second and must not shimmer).
static func hash01(a: int, b: int) -> float:
	var v := sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453
	return v - floor(v)

# ---------------------------------------------------------------- CPU-rastered LCDs (Image + ImageTexture on a quad)
## The ДРГ-01Т1, Сосна and Victoreen 450B models write their LCD into an Image instead of a viewport. The same segment
## polygons as above are rasterised ONCE per model type, 4x4 supersampled and box-filtered (the mipmap chain), into
## small RGBA stamps. A "panel" (plain Dictionary, see panel_new) keeps the glass base image (tint, mottling, rim, every
## ghost segment and printed mark baked in) plus one stamp per lit-able segment, so a redraw is only
## copy_from(base) + blend_rect of the lit stamps + mipmaps (cheap enough for the Quest's CPU).

## 7-segment cell `o` (top-left of the unslanted cell) placed and slanted like screen_face.seg_text:
## {"a".."g": PackedVector2Array} in image pixels. slant = dx per dy (tops lean right).
static func seg7_at(o: Vector2, w: float, h: float, t: float, gap: float, slant: float) -> Dictionary:
	var segs := seg7(w, h, t, gap)
	var out := {}
	for s in segs:
		var pts := PackedVector2Array()
		for p in segs[s]:
			pts.append(Vector2(o.x + p.x + (h - p.y) * slant, o.y + p.y))
		out[s] = pts
	return out

## Thick line a-b as convex pieces (quad + octagonal caps), for stroke-font text on a CPU panel.
static func stroke_polys(a: Vector2, b: Vector2, wd: float) -> Array:
	var out: Array = []
	var r := wd * 0.5
	var d := b - a
	if d.length() > 0.001:
		var n := Vector2(-d.y, d.x).normalized() * r
		out.append(PackedVector2Array([a + n, b + n, b - n, a - n]))
	for c in [a, b]:
		var oc := PackedVector2Array()
		for k in range(8):
			oc.append((c as Vector2) + Vector2.from_angle(TAU * (k + 0.5) / 8.0) * r)
		out.append(oc)
	return out

## Coverage of the union of CONVEX polygons (image pixel coords): [PackedByteArray (one 0-255 byte per pixel), Rect2i].
## ss (power of two) x ss samples per pixel, averaged by the box-filtered mipmap chain.
static func coverage(polys: Array, ss := 4) -> Array:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in polys:
		for v in p:
			lo = lo.min(v)
			hi = hi.max(v)
	var r := Rect2i(Vector2i(floori(lo.x) - 1, floori(lo.y) - 1), Vector2i.ONE)
	r.size = Vector2i(ceili(hi.x) + 1, ceili(hi.y) + 1) - r.position
	var hw := r.size.x * ss
	var hh := r.size.y * ss
	var img := Image.create(hw, hh, false, Image.FORMAT_L8)
	var org := Vector2(r.position)
	for p in polys:
		var q := PackedVector2Array()
		var y_lo := INF
		var y_hi := -INF
		for v in p:
			var hv := ((v as Vector2) - org) * ss
			q.append(hv)
			y_lo = minf(y_lo, hv.y)
			y_hi = maxf(y_hi, hv.y)
		var n := q.size()
		for y in range(maxi(int(floor(y_lo)), 0), mini(int(ceil(y_hi)) + 1, hh)):
			var yc := y + 0.5
			var xa := INF
			var xb := -INF
			for i in range(n):
				var a := q[i]
				var b := q[(i + 1) % n]
				if (a.y <= yc and b.y > yc) or (b.y <= yc and a.y > yc):
					var x := a.x + (yc - a.y) / (b.y - a.y) * (b.x - a.x)
					xa = minf(xa, x)
					xb = maxf(xb, x)
			var ia := clampi(int(round(xa)), 0, hw) if xb > xa else 0
			var ib := clampi(int(round(xb)), 0, hw) if xb > xa else 0
			if ib > ia:
				img.fill_rect(Rect2i(ia, y, ib - ia, 1), Color.WHITE)
	img.generate_mipmaps()
	var lv := int(round(log(float(ss)) / log(2.0)))
	var off := img.get_mipmap_offset(lv)
	return [img.get_data().slice(off, off + r.size.x * r.size.y), r]

## RGBA8 stamp of a coverage in colour col (alpha = coverage x col.a).
static func tint(cov: Array, col: Color) -> Image:
	var d: PackedByteArray = cov[0]
	var r: Rect2i = cov[1]
	var out := PackedByteArray()
	out.resize(d.size() * 4)
	var cr := col.r8
	var cg := col.g8
	var cb := col.b8
	var ca := clampf(col.a, 0.0, 1.0)
	for i in range(d.size()):
		out[i * 4] = cr
		out[i * 4 + 1] = cg
		out[i * 4 + 2] = cb
		out[i * 4 + 3] = int(d[i] * ca)
	return Image.create_from_data(r.size.x, r.size.y, false, Image.FORMAT_RGBA8, out)

## Glass of a reflective LCD as an RGBA8 image: flat tint, the slow mottling of the grain texture, a faint light falloff
## and a darker rim under the bezel; fog (rgba) lightens/tints the edges of an old fogged LCD (a = strength).
static func glass(w: int, h: int, bg: Color, mottle := 0.05, rim := 0.12, fog := Color(0, 0, 0, 0), seed := 0) -> Image:
	var lw := 128
	var lh := maxi(8, int(round(128.0 * h / w)))
	var gi := grain().get_image()
	gi.clear_mipmaps()
	gi.convert(Image.FORMAT_RGBA8)
	if seed % 2 == 1:
		gi.flip_x()
	if (seed / 2) % 2 == 1:
		gi.flip_y()
	gi.resize(lw, lh, Image.INTERPOLATE_CUBIC)
	var lo := Image.create(lw, lh, false, Image.FORMAT_RGBA8)
	var rw := 0.035 * lh
	for y in range(lh):
		for x in range(lw):
			var v: float = clampf(gi.get_pixel(x, y).a, 0.0, 1.0)
			var c := bg.darkened(mottle * (v - 0.5) * 2.0) if v >= 0.5 else bg.lightened(mottle * (0.5 - v) * 2.0)
			c = c.lightened(0.03 * (1.0 - float(x) / lw) * (1.0 - float(y) / lh)).darkened(0.03 * float(x) / lw * float(y) / lh)
			var e := minf(minf(x + 0.5, lw - x - 0.5), minf(y + 0.5, lh - y - 0.5))
			if fog.a > 0.0:
				var f := clampf(1.0 - e / (lh * 0.22), 0.0, 1.0)
				c = c.lerp(Color(fog.r, fog.g, fog.b), fog.a * f * f)
			if e < rw * 3.0:
				c = c.darkened(rim * clampf(1.0 - e / (rw * 3.0), 0.0, 1.0))
			c.a = 1.0
			lo.set_pixel(x, y, c)
	lo.resize(w, h, Image.INTERPOLATE_CUBIC)
	return lo

## New panel: glass base + ink colours. shadow = offset (px) of the lit segments' faint shadow on the reflector.
static func panel_new(w: int, h: int, bg: Color, on: Color, ghost: Color, shadow := Vector2i(1, 2), shadow_a := 0.10,
		mottle := 0.05, fog := Color(0, 0, 0, 0), seed := 0) -> Dictionary:
	return {"w": w, "h": h, "base": glass(w, h, bg, mottle, 0.12, fog, seed), "on": on, "ghost": ghost,
		"shadow": shadow, "shadow_a": shadow_a, "items": {}}

## Adds the switchable segment `key` (convex polygons): its lit stamp (+ shadow), and its faint ghost baked into the
## base when ghost is true (only where the real glass has a segment). ink overrides the panel's lit colour.
static func panel_add(pn: Dictionary, key: String, polys: Array, ghost := true, ink := Color(0, 0, 0, 0)) -> void:
	var cov := coverage(polys)
	var r: Rect2i = cov[1]
	var hk := key.hash()
	var at := float(r.position.x + r.size.x * 0.5) / float(pn["w"])
	var on: Color = pn["on"] if ink.a <= 0.0 else ink
	on.a *= (0.92 + 0.08 * hash01(hk, 3)) * (1.0 - 0.07 * at)          # a touch of unevenness per segment + across the glass
	var sh: Image = null
	if (pn["shadow"] as Vector2i) != Vector2i.ZERO:
		sh = tint(cov, Color(0, 0, 0, float(pn["shadow_a"]) * on.a))
	if ghost:
		var g: Color = pn["ghost"]
		g.a *= 0.7 + 0.6 * hash01(hk, 11)
		var gi := tint(cov, g)
		(pn["base"] as Image).blend_rect(gi, Rect2i(Vector2i.ZERO, r.size), r.position)
	pn["items"][key] = [tint(cov, on), sh, r.position]

## Permanent print / permanently lit marks straight into the base.
static func panel_print(pn: Dictionary, polys: Array, col: Color) -> void:
	var cov := coverage(polys)
	var r: Rect2i = cov[1]
	(pn["base"] as Image).blend_rect(tint(cov, col), Rect2i(Vector2i.ZERO, r.size), r.position)

## Writes base + the lit keys into img (RGBA8, panel size) and rebuilds its mipmaps (crisp up close, no shimmer far off).
static func panel_render(pn: Dictionary, img: Image, lit: Array) -> void:
	img.copy_from(pn["base"])
	var items: Dictionary = pn["items"]
	var so: Vector2i = pn["shadow"]
	for k in lit:
		var it = items.get(k)
		if it != null and it[1] != null:
			var s: Image = it[1]
			img.blend_rect(s, Rect2i(Vector2i.ZERO, s.get_size()), (it[2] as Vector2i) + so)
	for k in lit:
		var it = items.get(k)
		if it != null:
			var s: Image = it[0]
			img.blend_rect(s, Rect2i(Vector2i.ZERO, s.get_size()), it[2])
	img.generate_mipmaps()
