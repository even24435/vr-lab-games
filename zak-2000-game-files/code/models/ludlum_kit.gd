extends RefCounted
## Shared builder for the Ludlum "portable" family: Model 3, Model 12, Model 14C, Model 2241-x and the Model 12-4 meter.
## They all use the same drawn-aluminium beige CAN (16.5 x 8.9 x 21.6 cm H x W x L incl. handle on every Ludlum spec
## sheet), the same cast front-panel casting, black crinkle PORT BEZEL (part 4363-188) round a 1 mA pivot-and-jewel
## movement, the same chrome draw latches at both ends (PORTABLE LATCH KIT), the same 2 x D-cell battery box under a
## quarter-turn thumbscrew lid, the same unimorph speaker in the left can wall and the same black crinkle handle bar.
## Only the panel layout (controls, legends, meter face) and the handle style differ, so the model files
## (ludlum12_4_model.gd, ludlum3_model.gd, ludlum14c_model.gd, ludlum2241_model.gd) describe their panel and call this.
##
## Frame used here ("panel-up"): millimetres, origin = centre of the can bottom, +y = out of the panel, -z = the meter
## end, +z = the battery-lid end, -x = the speaker side ("left" when you read the meter from the battery end).
## The model files rotate this for instruments that are shown standing.
##
## Measured from the Ludlum product photos (refs (notes), ludlum3, ludlum12_4, ludlum14c; scale from
## the 89 mm width): can 89 x 192 mm with ~10 mm corner radius, drawn bottom ~10 mm radius; can depth 82 mm (side
## views of the Model 3 / 12-4 lying flat, three photos agree within 5 mm: ESTIMATED from photos, no drawing), panel
## casting 4 mm; bezel 80 x 69 mm, 12 mm proud, window 64 x 38 mm; battery lid 82 x 45 mm, 6 mm proud; latches 28 mm wide.

const PX := 0.001      # mm -> m

const C_BEIGE := Color8(190, 146, 106)        # powder coat in the studio photos (#CDAA80)
const C_BEIGE_PANEL := Color8(198, 158, 118)  # the panel casting reads a touch lighter
const C_BEIGE_PLATE := Color8(206, 170, 132)  # printed faceplate / lid labels
const C_CRINKLE := Color(0.055, 0.055, 0.06)
const C_CHROME := Color(0.86, 0.86, 0.88)
const C_ALU := Color(0.74, 0.74, 0.74)
const C_INK := Color(0.07, 0.06, 0.05)
const C_PCB := Color(0.10, 0.36, 0.18)
const C_IC := Color(0.06, 0.06, 0.065)
const C_RUBBER := Color(0.14, 0.14, 0.15)
const C_BRASS := Color(0.78, 0.62, 0.30)

# can + panel dimensions (mm, panel-up frame)
const CAN_W := 89.0
const CAN_L := 192.0
const CAN_R := 10.0
const CAN_BOT_R := 10.0
const CAN_TOP := 82.0           # can rim
const PANEL_Y := 84.5           # top face of the panel casting
const BEZEL := Rect2(-40.0, -94.0, 80.0, 69.5)      # x, z, w, l on the panel
const BEZEL_H := 12.0
const WIN := Rect2(-32.0, -87.0, 64.0, 38.0)        # meter window (x, z)
const DIAL_DEPTH := 6.5         # dial below the bezel top
const LID := Rect2(-41.0, 40.0, 82.0, 45.5)         # battery lid footprint
const LID_H := 5.5

static var _mesh_cache := {}    # "<key>|<mat>" -> ArrayMesh (meshes only, never nodes)
static var _mat_cache := {}
static var _tex_cache := {}

var M := {}                     # materials by group name
var _font_serif: Font
var _font_sans: Font
var _font_serif_plain: Font

# ===================================================================== materials

func make_materials() -> void:
	if _mat_cache.is_empty():
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = 0.55
		paint.albedo_texture = _tex_powder()
		paint.normal_enabled = true
		paint.normal_texture = _tex_orange_peel()
		paint.normal_scale = 0.12
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mat_cache["paint"] = paint
		var cr := StandardMaterial3D.new()        # black crinkle (wrinkle) finish: bezel, handle bar
		cr.vertex_color_use_as_albedo = true
		cr.vertex_color_is_srgb = true
		cr.roughness = 0.5
		cr.metallic_specular = 0.6
		cr.normal_enabled = true
		cr.normal_texture = _tex_crinkle()
		cr.normal_scale = 0.7
		cr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mat_cache["crinkle"] = cr
		var me := StandardMaterial3D.new()
		me.vertex_color_use_as_albedo = true
		me.vertex_color_is_srgb = true
		me.metallic = 0.75
		me.roughness = 0.3
		_mat_cache["metal"] = me
		var mi := StandardMaterial3D.new()        # plastics, rubber, PCB, components (vertex colour)
		mi.vertex_color_use_as_albedo = true
		mi.vertex_color_is_srgb = true
		mi.roughness = 0.6
		_mat_cache["misc"] = mi
		var gl := StandardMaterial3D.new()
		gl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gl.albedo_color = Color(0.9, 0.93, 0.95, 0.035)
		gl.roughness = 0.04
		gl.metallic_specular = 0.9
		_mat_cache["glass"] = gl
	for k in _mat_cache:
		M[k] = _mat_cache[k]
	if _font_serif == null:
		var s := SystemFont.new()
		s.font_names = PackedStringArray(["Times New Roman", "Liberation Serif", "DejaVu Serif", "serif"])
		s.font_weight = 700
		_font_serif = s
		var s2 := SystemFont.new()
		s2.font_names = PackedStringArray(["Times New Roman", "Liberation Serif", "DejaVu Serif", "serif"])
		s2.font_weight = 400
		_font_serif_plain = s2
		var a := SystemFont.new()
		a.font_names = PackedStringArray(["Arial", "Helvetica", "Liberation Sans", "DejaVu Sans", "sans-serif"])
		a.font_weight = 400
		_font_sans = a

## A dial material with its own texture (one per meter face).
func dial_material(key: String, tex: Texture2D) -> StandardMaterial3D:
	var k := "dial_" + key
	if not _mat_cache.has(k):
		var d := StandardMaterial3D.new()
		d.albedo_texture = tex
		d.roughness = 0.8
		d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mat_cache[k] = d
	return _mat_cache[k]

func _tex_powder() -> Texture2D:
	if _tex_cache.has("powder"):
		return _tex_cache["powder"]
	var S := 128
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.seed = 31
	n.frequency = 0.05
	n.fractal_octaves = 3
	var a := n.get_seamless_image(S, S)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in S:
		for x in S:
			var v := a.get_pixel(x, y).r
			var m := lerpf(0.955, 1.0, smoothstep(0.25, 0.7, v)) * (1.0 - 0.02 * rng.randf())
			img.set_pixel(x, y, Color(m, m * 0.99, m * 0.97))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex_cache["powder"] = t
	return t

func _normal_from_height(h: Image, strength: float) -> Image:
	var S := h.get_width()
	var out := Image.create(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			var dx := h.get_pixel((x + 1) % S, y).r - h.get_pixel((x - 1 + S) % S, y).r
			var dy := h.get_pixel(x, (y + 1) % S).r - h.get_pixel(x, (y - 1 + S) % S).r
			var nv := Vector3(-dx * strength, -dy * strength, 1.0).normalized()
			out.set_pixel(x, y, Color(nv.x * 0.5 + 0.5, nv.y * 0.5 + 0.5, nv.z * 0.5 + 0.5))
	out.generate_mipmaps()
	return out

func _tex_crinkle() -> Texture2D:
	if _tex_cache.has("crinkle"):
		return _tex_cache["crinkle"]
	var n := FastNoiseLite.new()
	n.seed = 77
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_DIV
	n.frequency = 0.16
	var h := n.get_seamless_image(256, 256)
	var t := ImageTexture.create_from_image(_normal_from_height(h, 5.0))
	_tex_cache["crinkle"] = t
	return t

func _tex_orange_peel() -> Texture2D:
	if _tex_cache.has("peel"):
		return _tex_cache["peel"]
	var n := FastNoiseLite.new()
	n.seed = 3
	n.frequency = 0.3
	var h := n.get_seamless_image(128, 128)
	var t := ImageTexture.create_from_image(_normal_from_height(h, 1.5))
	_tex_cache["peel"] = t
	return t

# ===================================================================== geometry groups (all in mm)

func g_new() -> Dictionary:
	var g := {}
	for k in ["paint", "crinkle", "metal", "misc", "glass"]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		g[k] = st
	g["_n"] = {}
	return g

## Builds a part once per key and caches its meshes (Mesh resources only). fn(g) fills the groups.
func part(node: Node3D, key: String, fn: Callable) -> void:
	var keys: Array = _mesh_cache.get(key + "|keys", [])
	if keys.is_empty():
		var g := g_new()
		fn.call(g)
		for k in ["paint", "crinkle", "metal", "misc", "glass"]:
			if not (g["_n"] as Dictionary).has(k):
				continue
			var st: SurfaceTool = g[k]
			var am := st.commit()
			_mesh_cache[key + "|" + k] = am
			keys.append(k)
		_mesh_cache[key + "|keys"] = keys
	for k in keys:
		var mi := MeshInstance3D.new()
		mi.name = key.get_slice("/", key.get_slice_count("/") - 1) + "_" + k
		mi.mesh = _mesh_cache[key + "|" + k]
		mi.material_override = M[k]
		node.add_child(mi)

func _put(g: Dictionary, k: String, p: Vector3, n: Vector3, c: Color) -> void:
	var st: SurfaceTool = g[k]
	(g["_n"] as Dictionary)[k] = true
	st.set_color(c)
	st.set_normal(n)
	var an := n.abs()
	var uv := Vector2(p.x, p.z) if an.y >= an.x and an.y >= an.z else (Vector2(p.x, p.y) if an.z >= an.x else Vector2(p.z, p.y))
	st.set_uv(uv * 0.02)
	st.add_vertex(p * PX)

func tri(g: Dictionary, k: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color) -> void:
	var fn := (b - a).cross(c - a)
	if fn.length_squared() < 1e-12:
		return
	if fn.dot(na + nb + nc) > 0.0:
		_put(g, k, a, na, col); _put(g, k, c, nc, col); _put(g, k, b, nb, col)
	else:
		_put(g, k, a, na, col); _put(g, k, b, nb, col); _put(g, k, c, nc, col)

func quad(g: Dictionary, k: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	tri(g, k, a, b, c, n, n, n, col)
	tri(g, k, a, c, d, n, n, n, col)

static func _same(a: PackedVector3Array, b: PackedVector3Array) -> bool:
	for j in a.size():
		if a[j].distance_squared_to(b[j]) > 1e-8:
			return false
	return true

## Rows of rings (all the same point count). Smooth normals across rows unless a row is repeated (hard edge).
## outward: the normal sign is chosen to point away from `center_hint` (a point inside the solid).
func grid(g: Dictionary, k: String, rows: Array, col: Color, xf: Transform3D, closed := true, flip := false) -> void:
	var R := rows.size()
	if R < 2:
		return
	var N := (rows[0] as PackedVector3Array).size()
	var norms := []
	for i in R:
		var row: PackedVector3Array = rows[i]
		var prev: PackedVector3Array = rows[maxi(i - 1, 0)]
		var next: PackedVector3Array = rows[mini(i + 1, R - 1)]
		var use_prev := i > 0 and not _same(row, prev)
		var use_next := i < R - 1 and not _same(row, next)
		var nr := PackedVector3Array()
		nr.resize(N)
		for j in N:
			var jp := (j + 1) % N if closed else mini(j + 1, N - 1)
			var jm := (j - 1 + N) % N if closed else maxi(j - 1, 0)
			var tr := row[jp] - row[jm]
			var a := prev[j] if use_prev else row[j]
			var b := next[j] if use_next else row[j]
			var n := (b - a).cross(tr)
			if n.length_squared() < 1e-12:
				n = Vector3.UP
			nr[j] = n.normalized() * (-1.0 if flip else 1.0)
		norms.append(nr)
	var bas := xf.basis
	for i in R - 1:
		var r0: PackedVector3Array = rows[i]
		var r1: PackedVector3Array = rows[i + 1]
		if _same(r0, r1):
			continue
		var n0: PackedVector3Array = norms[i]
		var n1: PackedVector3Array = norms[i + 1]
		var jmax := N if closed else N - 1
		for j in jmax:
			var q := (j + 1) % N
			tri(g, k, xf * r0[j], xf * r1[j], xf * r1[q], (bas * n0[j]).normalized(), (bas * n1[j]).normalized(), (bas * n1[q]).normalized(), col)
			tri(g, k, xf * r0[j], xf * r1[q], xf * r0[q], (bas * n0[j]).normalized(), (bas * n1[q]).normalized(), (bas * n0[q]).normalized(), col)

func cap(g: Dictionary, k: String, ring: PackedVector3Array, n: Vector3, col: Color, xf: Transform3D) -> void:
	var poly := PackedVector2Array()
	var ax := n.abs()
	for p in ring:
		if ax.y >= ax.x and ax.y >= ax.z:
			poly.append(Vector2(p.x, p.z))
		elif ax.z >= ax.x:
			poly.append(Vector2(p.x, p.y))
		else:
			poly.append(Vector2(p.z, p.y))
	var idx := Geometry2D.triangulate_polygon(poly)
	var wn := (xf.basis * n).normalized()
	for t in range(0, idx.size(), 3):
		tri(g, k, xf * ring[idx[t]], xf * ring[idx[t + 1]], xf * ring[idx[t + 2]], wn, wn, wn, col)

## Rounded rectangle ring in the x-z plane at height y (counter-clockwise seen from +y), 4 * (seg + 1) points.
func rr(w: float, l: float, r: float, y: float, cx := 0.0, cz := 0.0, seg := 4) -> PackedVector3Array:
	var hw := w * 0.5
	var hl := l * 0.5
	r = clampf(r, 0.05, minf(hw, hl) - 0.01)
	var out := PackedVector3Array()
	var cs := [Vector2(hw - r, hl - r), Vector2(-hw + r, hl - r), Vector2(-hw + r, -hl + r), Vector2(hw - r, -hl + r)]
	for q in 4:
		var c: Vector2 = cs[q]
		for i in seg + 1:
			var a := PI * 0.5 * (q + float(i) / seg)
			out.append(Vector3(cx + c.x + cos(a) * r, y, cz + c.y + sin(a) * r))
	return out

func circ(r: float, y: float, seg := 16, cx := 0.0, cz := 0.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in seg:
		var a := TAU * float(i) / seg
		out.append(Vector3(cx + cos(a) * r, y, cz + sin(a) * r))
	return out

## Rounded block: plan corner radius rp, fillet re on the top and bottom edges (0 = sharp), xf places it.
## c = centre of the bottom face.
func rbox(g: Dictionary, k: String, c: Vector3, size: Vector3, rp: float, re_top: float, re_bot: float, col: Color,
		xf := Transform3D.IDENTITY, seg := 4, fseg := 3, top_cap := true, bot_cap := true) -> void:
	var rows := []
	var y0 := c.y
	var y1 := c.y + size.y
	if re_bot > 0.01:
		for i in fseg + 1:
			var a := PI * 0.5 * float(i) / fseg
			var inset := re_bot * (1.0 - sin(a))
			rows.append(rr(size.x - 2.0 * inset, size.z - 2.0 * inset, rp - inset, y0 + re_bot * (1.0 - cos(a)), c.x, c.z, seg))
	else:
		rows.append(rr(size.x, size.z, rp, y0, c.x, c.z, seg))
		rows.append(rows[0])
	if re_top > 0.01:
		for i in fseg + 1:
			var a := PI * 0.5 * float(i) / fseg
			var inset := re_top * (1.0 - cos(a))
			rows.append(rr(size.x - 2.0 * inset, size.z - 2.0 * inset, rp - inset, y1 - re_top + re_top * sin(a), c.x, c.z, seg))
	else:
		rows.append(rr(size.x, size.z, rp, y1, c.x, c.z, seg))
		rows.append(rows[rows.size() - 1])
	grid(g, k, rows, col, xf, true, false)
	if bot_cap:
		cap(g, k, rows[0], Vector3.DOWN, col, xf)
	if top_cap:
		cap(g, k, rows[rows.size() - 1], Vector3.UP, col, xf)

## Lathe round local +y: prof = [Vector2(r, y), ...] from bottom to top; repeated point = hard edge.
func lathe(g: Dictionary, k: String, prof: Array, col: Color, xf: Transform3D, seg := 16) -> void:
	var rows := []
	for p in prof:
		var v: Vector2 = p
		rows.append(circ(maxf(v.x, 0.0005), v.y, seg))
	grid(g, k, rows, col, xf, true, false)

func cyl(g: Dictionary, k: String, r: float, h: float, col: Color, xf: Transform3D, seg := 16, caps := true) -> void:
	var prof := [Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, 0.0), Vector2(r, h), Vector2(r, h), Vector2(0.0, h)] if caps \
		else [Vector2(r, 0.0), Vector2(r, h)]
	lathe(g, k, prof, col, xf, seg)

func box(g: Dictionary, k: String, c: Vector3, s: Vector3, col: Color, xf := Transform3D.IDENTITY) -> void:
	var h := s * 0.5
	var P := [c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, h.y, -h.z),
			c + Vector3(-h.x, h.y, -h.z), c + Vector3(-h.x, -h.y, h.z), c + Vector3(h.x, -h.y, h.z),
			c + Vector3(h.x, h.y, h.z), c + Vector3(-h.x, h.y, h.z)]
	for i in 8:
		P[i] = xf * (P[i] as Vector3)
	var b := xf.basis
	quad(g, k, P[4], P[5], P[6], P[7], (b * Vector3.BACK).normalized(), col)
	quad(g, k, P[0], P[3], P[2], P[1], (b * Vector3.FORWARD).normalized(), col)
	quad(g, k, P[1], P[2], P[6], P[5], (b * Vector3.RIGHT).normalized(), col)
	quad(g, k, P[0], P[4], P[7], P[3], (b * Vector3.LEFT).normalized(), col)
	quad(g, k, P[3], P[7], P[6], P[2], (b * Vector3.UP).normalized(), col)
	quad(g, k, P[0], P[1], P[5], P[4], (b * Vector3.DOWN).normalized(), col)

## Flat plate from a 2D outline (x, z) extruded y0..y1 (concave outlines are fine).
func extrude(g: Dictionary, k: String, poly: PackedVector2Array, y0: float, y1: float, col: Color, xf := Transform3D.IDENTITY) -> void:
	var bot := PackedVector3Array()
	var top := PackedVector3Array()
	for p in poly:
		bot.append(Vector3(p.x, y0, p.y))
		top.append(Vector3(p.x, y1, p.y))
	var N := poly.size()
	var area := 0.0
	for i in N:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % N]
		area += a.x * b.y - b.x * a.y
	var bas := xf.basis
	for i in N:
		var j := (i + 1) % N
		var e := poly[j] - poly[i]
		var n := Vector3(e.y, 0, -e.x).normalized() * (1.0 if area > 0.0 else -1.0)
		quad(g, k, xf * bot[i], xf * bot[j], xf * top[j], xf * top[i], (bas * n).normalized(), col)
	cap(g, k, top, Vector3.UP, col, xf)
	cap(g, k, bot, Vector3.DOWN, col, xf)

## Round rod along a polyline (rough parallel-transport frames).
func tube(g: Dictionary, k: String, pts: Array, r: float, col: Color, xf := Transform3D.IDENTITY, seg := 8, caps := true) -> void:
	var rows := []
	var up := Vector3.UP
	for i in pts.size():
		var p: Vector3 = pts[i]
		var t: Vector3
		if i == 0:
			t = (pts[1] as Vector3) - p
		elif i == pts.size() - 1:
			t = p - (pts[i - 1] as Vector3)
		else:
			t = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3))
		t = t.normalized()
		if absf(t.dot(up)) > 0.95:
			up = Vector3.RIGHT if absf(t.dot(Vector3.RIGHT)) < 0.9 else Vector3.BACK
		var s := t.cross(up).normalized()
		var u := s.cross(t).normalized()
		up = u
		var ring := PackedVector3Array()
		for j in seg:
			var a := TAU * float(j) / seg
			ring.append(p + (s * cos(a) + u * sin(a)) * r)
		rows.append(ring)
	grid(g, k, rows, col, xf, true, false)
	if caps:
		var r0: PackedVector3Array = rows[0]
		var rl: PackedVector3Array = rows[rows.size() - 1]
		var c0: Vector3 = pts[0]
		var cl: Vector3 = pts[pts.size() - 1]
		var t0: Vector3 = ((pts[0] as Vector3) - (pts[1] as Vector3)).normalized()
		var tl: Vector3 = (cl - (pts[pts.size() - 2] as Vector3)).normalized()
		for j in seg:
			var q := (j + 1) % seg
			tri(g, k, xf * c0, xf * r0[j], xf * r0[q], (xf.basis * t0).normalized(), (xf.basis * t0).normalized(), (xf.basis * t0).normalized(), col)
			tri(g, k, xf * cl, xf * rl[j], xf * rl[q], (xf.basis * tl).normalized(), (xf.basis * tl).normalized(), (xf.basis * tl).normalized(), col)

## Transform helper: an object whose local +y points along `up` (unit), placed at p.
static func xf_at(p: Vector3, up := Vector3.UP, yaw := 0.0) -> Transform3D:
	var b := Basis()
	if up.distance_to(Vector3.UP) > 1e-4:
		var ax := Vector3.UP.cross(up)
		if ax.length() < 1e-5:
			b = Basis(Vector3.RIGHT, PI)
		else:
			b = Basis(ax.normalized(), Vector3.UP.angle_to(up))
	b = b * Basis(Vector3.UP, yaw)
	return Transform3D(b, p)

# ===================================================================== labels

## Printed text lying on a surface. p in mm (node space), facing `normal` (default +y), text up = `up`.
func label(parent: Node3D, text: String, p: Vector3, cap_mm: float, col := C_INK, serif := true, bold := true,
		normal := Vector3.UP, up := Vector3.FORWARD, nm := "") -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = (_font_serif if bold else _font_serif_plain) if serif else _font_sans
	l.font_size = 64
	l.pixel_size = cap_mm * PX / (64.0 * 0.68)
	l.modulate = col
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var z := normal.normalized()
	var y := (up - z * up.dot(z)).normalized()
	var x := y.cross(z)
	l.transform = Transform3D(Basis(x, y, z), p * PX)
	if nm != "":
		l.name = nm
	parent.add_child(l)
	return l

# ===================================================================== dial textures

## Draws an analog meter face. spec: {"w": mm, "h": mm, "px": pixels per mm, "pivot": Vector2 (mm, from the window
## bottom-centre, y up), "half_deg": half sweep, "arcs": [{"r": mm, "ticks": [[frac, len_mm, width_mm], ...],
## "line": width}], "boxes": [...]} -> Image (white paper, black ink). Text is added as Label3D by the caller.
func dial_image(spec: Dictionary) -> Image:
	var pxmm: float = spec.get("px", 8.0)
	var W := int(float(spec["w"]) * pxmm)
	var H := int(float(spec["h"]) * pxmm)
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	img.fill(Color(0.96, 0.955, 0.93))
	var piv: Vector2 = spec["pivot"]
	var hd: float = deg_to_rad(float(spec["half_deg"]))
	# the cut-out in the card through which the movement shows (dark), with the two card screws
	var notch: Vector2 = spec.get("notch", Vector2(13.0, 9.0))      # radius, centre height
	for y in H:
		for x in W:
			var mm := Vector2(x / pxmm - float(spec["w"]) * 0.5, (H - 1 - y) / pxmm)
			var d := (mm - Vector2(0, notch.y)).length()
			if (mm.y < notch.y and absf(mm.x) < notch.x) or d < notch.x:
				var dd := (mm - Vector2(0, -1.0)).length()
				var c := Color(0.08, 0.07, 0.06)
				if dd < 6.0 and dd > 3.6:
					c = Color(0.36, 0.20, 0.09)        # copper coil of the movement
				elif dd <= 3.6:
					c = Color(0.16, 0.15, 0.14)
				img.set_pixel(x, y, c)
	for s in spec.get("screws", []):
		_disc(img, _to_px(s, spec, pxmm), 1.2 * pxmm, Color(0.02, 0.02, 0.02))
	for a in spec["arcs"]:
		var r: float = a["r"]
		var lw: float = a.get("line", 0.28)
		if lw > 0.0:
			var f0: float = a.get("from", 0.0)
			var f1: float = a.get("to", 1.0)
			var steps := int(r * 2.0 * hd * pxmm * 2.0)
			for i in steps + 1:
				var f := lerpf(f0, f1, float(i) / steps)
				var ang := -hd + 2.0 * hd * f
				_stamp(img, _to_px(piv + Vector2(sin(ang), cos(ang)) * r, spec, pxmm), lw * pxmm * 0.5)
		for t in a.get("ticks", []):
			var ang2 := -hd + 2.0 * hd * float(t[0])
			var dirv := Vector2(sin(ang2), cos(ang2))
			var r0: float = r
			var r1: float = r + float(t[1])
			if float(t[1]) < 0.0:
				r0 = r + float(t[1]); r1 = r
			_line(img, _to_px(piv + dirv * r0, spec, pxmm), _to_px(piv + dirv * r1, spec, pxmm), float(t[2]) * pxmm * 0.5)
	for ln in spec.get("lines", []):
		_line(img, _to_px(ln[0], spec, pxmm), _to_px(ln[1], spec, pxmm), float(ln[2]) * pxmm * 0.5)
	img.generate_mipmaps()
	return img

func _to_px(mm: Vector2, spec: Dictionary, pxmm: float) -> Vector2:
	return Vector2((mm.x + float(spec["w"]) * 0.5) * pxmm, (float(spec["h"]) - mm.y) * pxmm)

func _stamp(img: Image, c: Vector2, rad: float, col := Color(0.05, 0.05, 0.05)) -> void:
	var r := rad + 1.0
	for y in range(int(c.y - r), int(c.y + r) + 1):
		for x in range(int(c.x - r), int(c.x + r) + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var cov := clampf(rad + 0.5 - d, 0.0, 1.0)
			if cov > 0.0:
				var o := img.get_pixel(x, y)
				var n := o.lerp(col, cov)
				if n.get_luminance() < o.get_luminance():
					img.set_pixel(x, y, n)

func _disc(img: Image, c: Vector2, rad: float, col: Color) -> void:
	for y in range(int(c.y - rad - 1), int(c.y + rad) + 2):
		for x in range(int(c.x - rad - 1), int(c.x + rad) + 2):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var cov := clampf(rad + 0.5 - Vector2(x + 0.5, y + 0.5).distance_to(c), 0.0, 1.0)
			if cov > 0.0:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(col, cov))

func _line(img: Image, a: Vector2, b: Vector2, rad: float) -> void:
	var n := int(a.distance_to(b) * 2.0) + 1
	for i in n + 1:
		_stamp(img, a.lerp(b, float(i) / n), rad)

## Point on a dial arc (window-local mm, y up from the window bottom).
static func dial_pt(pivot: Vector2, half_deg: float, frac: float, r: float) -> Vector2:
	var ang := deg_to_rad(-half_deg + 2.0 * half_deg * frac)
	return pivot + Vector2(sin(ang), cos(ang)) * r

# ===================================================================== the Ludlum portable can

## The drawn-aluminium can with its rim, speaker boss (left wall, 3 holes) and the unimorph inside it.
func build_can(root: Node3D) -> Node3D:
	var can := Node3D.new()
	can.name = "Can"
	root.add_child(can)
	part(can, "ludlum/can", func(g: Dictionary) -> void:
		# outer shell (open top), drawn bottom with a 10 mm radius; inner wall 2.3 mm (manual: 0.090 in. can)
		var rows := []
		for i in 5:
			var a := PI * 0.5 * float(i) / 4.0
			var inset := CAN_BOT_R * (1.0 - sin(a))
			rows.append(rr(CAN_W - 2.0 * inset, CAN_L - 2.0 * inset, CAN_R - inset, CAN_BOT_R * (1.0 - cos(a)), 0, 0, 4))
		rows.append(rr(CAN_W, CAN_L, CAN_R, CAN_TOP - 1.0, 0, 0, 4))
		rows.append(rr(CAN_W - 0.6, CAN_L - 0.6, CAN_R - 0.3, CAN_TOP, 0, 0, 4))        # rolled rim
		rows.append(rr(CAN_W - 4.6, CAN_L - 4.6, CAN_R - 2.3, CAN_TOP, 0, 0, 4))
		rows.append(rr(CAN_W - 4.6, CAN_L - 4.6, CAN_R - 2.3, 2.3 + 4.0, 0, 0, 4))       # inner wall (seen when open)
		grid(g, "paint", rows, C_BEIGE, Transform3D.IDENTITY, true, false)
		cap(g, "paint", rows[0], Vector3.DOWN, C_BEIGE.darkened(0.05), Transform3D.IDENTITY)
		cap(g, "misc", rr(CAN_W - 4.6, CAN_L - 4.6, CAN_R - 2.3, 2.4, 0, 0, 4), Vector3.UP, Color(0.62, 0.62, 0.6), Transform3D.IDENTITY)
		# speaker boss: a round dome pressed out of the left wall, 44 mm, 3 mm proud, three holes in a triangle
		var sp := Vector3(-CAN_W * 0.5, 34.0, -11.0)
		var bx := Transform3D(Basis(Vector3.BACK, PI * 0.5), sp)     # local +y -> world -x
		lathe(g, "paint", [Vector2(22.5, -0.2), Vector2(22.0, 0.9), Vector2(20.0, 2.4), Vector2(16.0, 3.0), Vector2(0.0, 3.2)], C_BEIGE, bx, 28)
		for h in [Vector2(0.0, 3.2), Vector2(-2.8, -1.6), Vector2(2.8, -1.6)]:
			cyl(g, "misc", 0.75, 0.2, Color(0.04, 0.04, 0.04), Transform3D(bx.basis, sp + bx.basis * Vector3(h.y, 3.15, h.x)), 8)
		# gasket on the rim (CAN GASKET 22-9773), black
		var gr := rr(CAN_W - 2.4, CAN_L - 2.4, CAN_R - 1.2, CAN_TOP + 0.6, 0, 0, 4)
		var gi := rr(CAN_W - 4.4, CAN_L - 4.4, CAN_R - 2.2, CAN_TOP + 0.6, 0, 0, 4)
		for j in gr.size():
			var q := (j + 1) % gr.size()
			quad(g, "misc", gr[j], gr[q], gi[q], gi[j], Vector3.UP, Color(0.05, 0.05, 0.05))
		# unimorph speaker (TEC-3526-PU) glued inside the boss + its 2-pin lead
		var ux := Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-CAN_W * 0.5 + 2.4, 34.0, -11.0))
		cyl(g, "metal", 17.5, 0.4, C_BRASS, ux, 24)
		cyl(g, "misc", 12.0, 0.5, Color(0.85, 0.85, 0.82), Transform3D(ux.basis, ux.origin + ux.basis * Vector3(0, 0.4, 0)), 20)
		tube(g, "misc", [Vector3(-CAN_W * 0.5 + 3.5, 34.0, -18.0), Vector3(-30.0, 55.0, -6.0), Vector3(-20.0, 70.0, -10.0)], 0.6, Color(0.7, 0.1, 0.08))
		tube(g, "misc", [Vector3(-CAN_W * 0.5 + 3.5, 32.0, -18.0), Vector3(-30.0, 53.0, -7.5), Vector3(-20.0, 68.0, -11.5)], 0.6, Color(0.05, 0.05, 0.05))
	)
	return can

## Chrome over-centre draw latch on an end wall: base plate on the can, lever hinged on the base, wire loop over
## the keeper on the panel casting. Returns the lever node (rotate about its local x to open: OPEN_ROT).
func build_latch(root: Node3D, nm: String, end_sign: float) -> Node3D:
	var base := Node3D.new()
	base.name = nm + "_Base"
	base.position = Vector3(0, 66.0, end_sign * CAN_L * 0.5) * PX
	base.rotation.y = 0.0 if end_sign > 0 else PI
	root.add_child(base)
	part(base, "ludlum/latch_base", func(g: Dictionary) -> void:
		# local +z = out of the end wall
		box(g, "metal", Vector3(0, 0, 0.6), Vector3(28.0, 14.0, 1.2), C_CHROME)
		for sx: float in [-11.0, 11.0]:
			cyl(g, "metal", 1.6, 0.8, C_CHROME.darkened(0.1), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx, -3.0, 1.2)), 8)
		for sx: float in [-12.5, 12.5]:                         # hinge knuckles
			box(g, "metal", Vector3(sx, 5.5, 3.0), Vector3(3.0, 4.0, 4.5), C_CHROME)
		# keeper on the panel casting edge (the casting overhangs the rim here)
		box(g, "metal", Vector3(0, 19.5, 1.5), Vector3(22.0, 4.0, 3.0), C_CHROME)
		box(g, "metal", Vector3(0, 21.2, 3.6), Vector3(20.0, 1.2, 2.2), C_CHROME)
	)
	var lever := Node3D.new()
	lever.name = nm
	lever.position = Vector3(0, 5.5, 3.0) * PX
	base.add_child(lever)
	part(lever, "ludlum/latch_lever", func(g: Dictionary) -> void:
		# lever plate (pointing up, closed), rolled edges, wire loop hooked over the keeper
		box(g, "metal", Vector3(0, 6.5, 2.2), Vector3(24.0, 13.0, 1.0), C_CHROME)
		for sx: float in [-11.6, 11.6]:
			box(g, "metal", Vector3(sx, 6.5, 1.2), Vector3(1.0, 13.0, 2.6), C_CHROME)
		tube(g, "metal", [Vector3(-12.5, 0, 0), Vector3(12.5, 0, 0)], 1.5, C_CHROME, Transform3D.IDENTITY, 8)
		tube(g, "metal", [Vector3(-9.0, 4.0, 1.4), Vector3(-9.0, 15.0, 0.6), Vector3(-8.0, 16.6, -0.6), Vector3(8.0, 16.6, -0.6),
			Vector3(9.0, 15.0, 0.6), Vector3(9.0, 4.0, 1.4)], 0.8, C_CHROME, Transform3D.IDENTITY, 6)
		box(g, "metal", Vector3(0, 12.4, 2.9), Vector3(10.0, 2.0, 1.2), C_CHROME.darkened(0.08))      # thumb tab
	)
	return lever

## Panel casting: the plate the whole instrument hangs from, with its control-plate area and keeper bosses.
func build_panel_casting(g: Dictionary, plate_rect: Rect2) -> void:
	rbox(g, "paint", Vector3(0, CAN_TOP + 0.6, 0), Vector3(CAN_W - 0.4, PANEL_Y - CAN_TOP - 0.6, CAN_L - 0.4), CAN_R - 0.2, 1.6, 0.0, C_BEIGE_PANEL,
		Transform3D.IDENTITY, 5, 3, true, true)
	# the printed faceplate (label) round the controls: a 0.3 mm plate with rounded corners
	var c := plate_rect.get_center()
	rbox(g, "paint", Vector3(c.x, PANEL_Y, c.y), Vector3(plate_rect.size.x, 0.3, plate_rect.size.y), 4.0, 0.15, 0.0, C_BEIGE_PLATE)
	# skirt under the casting that fits inside the can (seen when the chassis is out)
	rbox(g, "paint", Vector3(0, CAN_TOP - 8.0, 0), Vector3(CAN_W - 5.4, 8.6, CAN_L - 5.4), CAN_R - 2.7, 0.0, 0.0, C_BEIGE_PANEL.darkened(0.08),
		Transform3D.IDENTITY, 5, 3, false, true)

## Black crinkle meter bezel with window, glass, four chrome corner screws and the zero-adjust screw.
func build_bezel(g: Dictionary, win := WIN, win_r := 2.5) -> void:
	var bc := BEZEL.get_center()
	var y0 := PANEL_Y
	var y1 := PANEL_Y + BEZEL_H
	var wc := win.get_center()
	var outer_b := rr(BEZEL.size.x, BEZEL.size.y, 5.0, y0, bc.x, bc.y, 4)
	var outer_t := rr(BEZEL.size.x - 2.0, BEZEL.size.y - 2.0, 4.0, y1 - 1.2, bc.x, bc.y, 4)
	var outer_t2 := rr(BEZEL.size.x - 3.6, BEZEL.size.y - 3.6, 3.2, y1, bc.x, bc.y, 4)
	grid(g, "crinkle", [outer_b, outer_t, outer_t2], C_CRINKLE, Transform3D.IDENTITY, true, false)
	# top face = annulus between the outer top ring and the window ring (same point count)
	var win_t := rr(win.size.x, win.size.y, win_r, y1, wc.x, wc.y, 4)
	_annulus(g, "crinkle", outer_t2, win_t, Vector3.UP, C_CRINKLE)
	var yd := y1 - DIAL_DEPTH
	var win_b := rr(win.size.x, win.size.y, win_r, yd, wc.x, wc.y, 4)
	grid(g, "misc", [win_t, win_b], Color(0.08, 0.08, 0.08), Transform3D.IDENTITY, true, false)
	# glass
	cap(g, "glass", rr(win.size.x, win.size.y, win_r, y1 - 1.0, wc.x, wc.y, 4), Vector3.UP, Color.WHITE, Transform3D.IDENTITY)
	# screws: four chrome slotted pan heads near the corners, a small black zero-adjust screw under the window
	for p in [Vector2(-35.2, -89.6), Vector2(35.2, -89.6), Vector2(-35.2, -29.3), Vector2(35.2, -29.3)]:
		screw_head(g, Vector3(p.x, y1, p.y), 3.4, 1.6, C_CHROME, 0.5 + p.x * 0.03)
	screw_head(g, Vector3(0.0, y1, -35.0), 2.3, 1.0, Color(0.03, 0.03, 0.03), 1.2, "misc")

func _annulus(g: Dictionary, k: String, outer: PackedVector3Array, inner: PackedVector3Array, n: Vector3, col: Color) -> void:
	var N := outer.size()
	for j in N:
		var q := (j + 1) % N
		quad(g, k, outer[j], outer[q], inner[q], inner[j], n, col)

## Slotted pan-head screw sitting on a surface at p (+y up).
func screw_head(g: Dictionary, p: Vector3, r: float, h: float, col: Color, yaw := 0.0, k := "metal", up := Vector3.UP) -> void:
	var xf := xf_at(p, up, yaw)
	lathe(g, k, [Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, h * 0.45), Vector2(r * 0.8, h * 0.9), Vector2(r * 0.45, h), Vector2(0.0, h)], col, xf, 10)
	box(g, "misc", Vector3(0, h + 0.02, 0), Vector3(r * 1.9, 0.12, r * 0.28), Color(0.02, 0.02, 0.02), xf)

## Toggle switch (bat-handle lever) node: rotate about local x; +ve tips the lever toward -z (meter end).
func toggle(parent: Node3D, nm: String, p: Vector3, up_pos: bool) -> Node3D:
	var base := Node3D.new()
	base.name = nm + "_Bushing"
	base.position = p * PX
	parent.add_child(base)
	part(base, "ludlum/toggle_bush", func(g: Dictionary) -> void:
		lathe(g, "metal", [Vector2(4.4, 0.0), Vector2(4.4, 1.2), Vector2(4.4, 1.2), Vector2(3.0, 1.2)], C_CHROME, Transform3D.IDENTITY, 6)   # hex nut
		lathe(g, "metal", [Vector2(2.9, 1.2), Vector2(2.9, 4.0), Vector2(2.9, 4.0), Vector2(1.6, 4.0)], C_CHROME.darkened(0.1), Transform3D.IDENTITY, 12)
	)
	var lev := Node3D.new()
	lev.name = nm
	lev.position = Vector3(0, 3.4, 0) * PX
	lev.rotation.x = deg_to_rad(-22.0 if up_pos else 22.0)
	base.add_child(lev)
	part(lev, "ludlum/toggle_lever", func(g: Dictionary) -> void:
		lathe(g, "metal", [Vector2(1.6, 0.0), Vector2(1.2, 2.0), Vector2(1.05, 9.0), Vector2(1.5, 10.0), Vector2(1.5, 10.6), Vector2(0.0, 11.0)], C_CHROME, Transform3D.IDENTITY, 10)
	)
	return lev

## Round rubber-booted pushbutton (HV / RESET / BAT style): node moves -y when pressed.
func pushbutton(parent: Node3D, nm: String, p: Vector3, col := C_RUBBER) -> Node3D:
	var b := Node3D.new()
	b.name = nm
	b.position = p * PX
	parent.add_child(b)
	part(b, "ludlum/button_" + str(col.to_html()), func(g: Dictionary) -> void:
		lathe(g, "metal", [Vector2(4.8, 0.0), Vector2(4.8, 1.0), Vector2(4.8, 1.0), Vector2(3.9, 1.0)], C_CHROME.darkened(0.25), Transform3D.IDENTITY, 6)   # hex panel nut
		lathe(g, "misc", [Vector2(3.9, 1.0), Vector2(4.0, 3.0), Vector2(3.6, 5.2), Vector2(2.6, 6.4), Vector2(0.0, 6.8)], col, Transform3D.IDENTITY, 14)
	)
	return b

## Series "C" connector (looks like a big BNC): hex flange nut, knurled barrel, white insulator, centre pin.
func connector_c(g: Dictionary, p: Vector3, up := Vector3.UP) -> void:
	var xf := xf_at(p, up)
	lathe(g, "metal", [Vector2(7.6, 0.0), Vector2(7.6, 2.0), Vector2(7.6, 2.0), Vector2(5.4, 2.0)], C_CHROME, xf, 6)
	lathe(g, "metal", [Vector2(5.4, 2.0), Vector2(5.4, 9.5), Vector2(5.0, 10.0), Vector2(5.0, 10.0), Vector2(3.6, 10.0), Vector2(3.6, 6.0)], C_CHROME, xf, 18)
	for s: float in [-1.0, 1.0]:      # the two bayonet studs
		cyl(g, "metal", 0.8, 1.6, C_CHROME, Transform3D(Basis(Vector3.BACK, PI * 0.5 * s), p + (xf.basis * Vector3(5.2 * s, 7.5, 0))), 6)
	cyl(g, "misc", 3.6, 5.0, Color(0.92, 0.91, 0.86), Transform3D(xf.basis, p + xf.basis * Vector3(0, 4.4, 0)), 14)
	cyl(g, "metal", 0.55, 2.0, C_BRASS, Transform3D(xf.basis, p + xf.basis * Vector3(0, 8.4, 0)), 6)

## Range knob: black pointer skirt + spun aluminium cap. Node rotates about local y (panel normal).
func range_knob(parent: Node3D, nm: String, p: Vector3) -> Node3D:
	var k := Node3D.new()
	k.name = nm
	k.position = p * PX
	parent.add_child(k)
	part(k, "ludlum/knob", func(g: Dictionary) -> void:
		lathe(g, "misc", [Vector2(10.0, 0.0), Vector2(10.0, 5.0), Vector2(9.6, 5.6), Vector2(9.6, 5.6), Vector2(8.6, 5.6)], Color(0.05, 0.05, 0.05), Transform3D.IDENTITY, 18)
		# the pointer (wedge) toward local -z
		var poly := PackedVector2Array([Vector2(-6.0, -4.0), Vector2(-3.0, -15.5), Vector2(3.0, -15.5), Vector2(6.0, -4.0)])
		extrude(g, "misc", poly, 0.0, 9.0, Color(0.05, 0.05, 0.05))
		lathe(g, "metal", [Vector2(8.5, 5.6), Vector2(8.5, 13.0), Vector2(8.2, 13.6), Vector2(8.2, 13.6), Vector2(0.0, 13.6)], C_ALU, Transform3D.IDENTITY, 20)
		for i in 3:     # turned rings on the spun cap
			lathe(g, "misc", [Vector2(2.0 + i * 2.2, 13.62), Vector2(2.5 + i * 2.2, 13.62)], Color(0.6, 0.6, 0.6), Transform3D.IDENTITY, 20)
	)
	return k

## Recessed calibration pot behind a hole in the faceplate (small brass slot visible).
func cal_pot(g: Dictionary, p: Vector3) -> void:
	cyl(g, "misc", 1.6, 0.35, Color(0.02, 0.02, 0.02), xf_at(p), 10)
	box(g, "metal", p + Vector3(0, 0.36, 0), Vector3(2.0, 0.1, 0.4), C_BRASS)

func warn_triangle(g: Dictionary, c: Vector3, side: float) -> void:
	var h := side * 0.866
	var pts := [Vector2(0, -h * 0.62), Vector2(side * 0.5, h * 0.38), Vector2(-side * 0.5, h * 0.38)]
	var wi := 0.45
	for i in 3:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % 3]
		var d := (b - a)
		var n := Vector2(-d.y, d.x).normalized() * wi * 0.5
		quad(g, "misc", Vector3(c.x + a.x + n.x, c.y, c.z + a.y + n.y), Vector3(c.x + b.x + n.x, c.y, c.z + b.y + n.y),
			Vector3(c.x + b.x - n.x, c.y, c.z + b.y - n.y), Vector3(c.x + a.x - n.x, c.y, c.z + a.y - n.y), Vector3.UP, C_INK)

## Printed line (thin black stripe) on the panel.
func ink_line(g: Dictionary, a: Vector3, b: Vector3, w: float) -> void:
	var d := (b - a)
	var n := Vector3(-d.z, 0, d.x).normalized() * w * 0.5
	quad(g, "misc", a + n, b + n, b - n, a - n, Vector3.UP, C_INK)

func ink_rect(g: Dictionary, r: Rect2, y: float, w: float) -> void:
	var p := [Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)]
	for i in 4:
		ink_line(g, p[i], p[(i + 1) % 4], w)

## The square "LM" Ludlum logo box (outline + the LM monogram strokes), size s mm, at c on the panel.
func lm_logo(g: Dictionary, c: Vector3, s: float) -> void:
	var h := s * 0.5
	ink_rect(g, Rect2(c.x - h, c.z - h * 0.8, s, s * 0.8), c.y, s * 0.09)
	var t := s * 0.1
	var y := c.y
	# "L" and "M" drawn as the logo's thick strokes (a square bracket with an M inside)
	ink_line(g, Vector3(c.x - h * 0.62, y, c.z - h * 0.5), Vector3(c.x - h * 0.62, y, c.z + h * 0.5), t)
	ink_line(g, Vector3(c.x - h * 0.62, y, c.z + h * 0.5), Vector3(c.x + h * 0.62, y, c.z + h * 0.5), t)
	ink_line(g, Vector3(c.x + h * 0.62, y, c.z + h * 0.5), Vector3(c.x + h * 0.62, y, c.z - h * 0.5), t)
	ink_line(g, Vector3(c.x - h * 0.3, y, c.z + h * 0.3), Vector3(c.x - h * 0.3, y, c.z - h * 0.42), t * 0.8)
	ink_line(g, Vector3(c.x - h * 0.3, y, c.z - h * 0.42), Vector3(c.x, y, c.z + h * 0.05), t * 0.8)
	ink_line(g, Vector3(c.x, y, c.z + h * 0.05), Vector3(c.x + h * 0.3, y, c.z - h * 0.42), t * 0.8)
	ink_line(g, Vector3(c.x + h * 0.3, y, c.z - h * 0.42), Vector3(c.x + h * 0.3, y, c.z + h * 0.3), t * 0.8)

## Battery lid (raised box) with its quarter-turn chrome thumbscrew. Returns the hinge node "BatteryLid" (hinge along x
## at the lid's can-end edge; rotation.x = BATTERY_LID_OPEN_DEG opens it); its child "LidBody" holds the meshes (in the
## chassis frame) and "Thumbscrew". Underneath: the gasket and the two copper contact springs (UT Austin guide photos).
const BATTERY_LID_OPEN_DEG := 115.0
func battery_lid(parent: Node3D, key: String, fill: Callable) -> Node3D:
	var lid := Node3D.new()
	lid.name = "BatteryLid"
	lid.position = Vector3(0, PANEL_Y, LID.end.y - 1.0) * PX
	parent.add_child(lid)
	var body := Node3D.new()
	body.name = "LidBody"
	body.position = -lid.position
	lid.add_child(body)
	part(body, "ludlum/lid_" + key, func(g: Dictionary) -> void:
		var c := LID.get_center()
		rbox(g, "paint", Vector3(c.x, PANEL_Y, c.y), Vector3(LID.size.x, LID_H, LID.size.y), 4.5, 1.6, 0.0, C_BEIGE_PANEL)
		rbox(g, "paint", Vector3(c.x, PANEL_Y + LID_H, c.y + 1.5), Vector3(LID.size.x - 6.0, 0.25, LID.size.y - 9.0), 3.0, 0.1, 0.0, C_BEIGE_PLATE)
		var gk := rr(76.0, 40.0, 14.0, PANEL_Y - 0.05, c.x, c.y, 5)
		var gi := rr(72.0, 36.0, 12.0, PANEL_Y - 0.05, c.x, c.y, 5)
		_annulus(g, "misc", gk, gi, Vector3.DOWN, Color(0.05, 0.05, 0.05))
		for sx: float in [-17.6, 17.6]:
			cyl(g, "metal", 9.0, 1.2, Color(0.72, 0.42, 0.25), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(sx, PANEL_Y - 0.1, c.y)), 16)
		box(g, "metal", Vector3(0, PANEL_Y - 0.5, c.y), Vector3(30.0, 0.8, 5.0), Color(0.72, 0.42, 0.25))
		for sx: float in [-24.0, -12.0, 12.0, 24.0]:      # hinge knuckles at the can-end edge
			cyl(g, "metal", 1.6, 9.0, C_CHROME.darkened(0.2), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(sx + 4.5, PANEL_Y - 1.8, LID.end.y - 1.0)), 8)
		fill.call(g)
	)
	var ts := Node3D.new()
	ts.name = "Thumbscrew"
	ts.position = Vector3(0.0, PANEL_Y + LID_H, LID.position.y + 4.6) * PX
	body.add_child(ts)
	part(ts, "ludlum/thumbscrew", func(g: Dictionary) -> void:
		lathe(g, "metal", [Vector2(0.0, 0.0), Vector2(5.0, 0.0), Vector2(5.0, 3.8), Vector2(4.4, 4.6), Vector2(0.0, 4.8)], C_CHROME, Transform3D.IDENTITY, 20)
		box(g, "misc", Vector3(0, 4.82, 0), Vector3(8.6, 0.15, 1.1), Color(0.03, 0.03, 0.03))
	)
	return lid

## Two D cells standing upright side by side (opposite directions, manual 2-2) in the sealed figure-8 battery tube
## under the lid (UT Austin EHS "Guide to Ludlum 3 Meters" photos: peanut-shaped tube, gasket, copper contacts).
## Cells are separate nodes Battery_1 / Battery_2 (they can be lifted out once the lid is open).
func battery_box(chassis: Node3D) -> void:
	var c := LID.get_center()
	part(chassis, "ludlum/battube", func(g: Dictionary) -> void:
		for sx: float in [-17.6, 17.6]:
			cyl(g, "metal", 18.6, PANEL_Y - 14.0, Color(0.68, 0.68, 0.66), Transform3D(Basis.IDENTITY, Vector3(sx, 14.0, c.y)), 16, false)
			cyl(g, "metal", 18.6, 1.0, Color(0.6, 0.6, 0.58), Transform3D(Basis.IDENTITY, Vector3(sx, 13.0, c.y)), 16, true)
			cyl(g, "metal", 6.0, 2.0, C_BRASS, Transform3D(Basis.IDENTITY, Vector3(sx, 14.0, c.y)), 12)       # bottom contact
		# opening in the panel round the tube (dark gap between tube and lid seat)
		var ring := rr(LID.size.x - 4.0, LID.size.y - 4.0, 4.0, PANEL_Y + 0.02, c.x, c.y, 4)
		cap(g, "misc", ring, Vector3.UP, Color(0.09, 0.09, 0.09), Transform3D.IDENTITY)
	)
	for i in 2:
		var b := Node3D.new()
		b.name = "Battery_%d" % (i + 1)
		b.position = Vector3(-17.6 if i == 0 else 17.6, 16.0, c.y) * PX
		chassis.add_child(b)
		var up := i == 0
		part(b, "ludlum/dcell_" + str(up), func(g: Dictionary) -> void:
			var xf := Transform3D(Basis.IDENTITY if up else Basis(Vector3.RIGHT, PI), Vector3(0, 30.75, 0))
			lathe(g, "misc", [Vector2(0.0, -30.75), Vector2(16.5, -30.75), Vector2(17.1, -30.0), Vector2(17.1, 24.0)], Color(0.10, 0.10, 0.11), xf, 14)
			lathe(g, "misc", [Vector2(17.1, 24.0), Vector2(17.1, 30.0), Vector2(16.4, 30.75), Vector2(5.0, 30.75), Vector2(5.0, 32.2), Vector2(0.0, 32.2)], Color(0.92, 0.55, 0.12), xf, 14)
		)

## Meter movement behind the bezel (cylinder can + terminals) and its stand-offs.
func movement(g: Dictionary) -> void:
	var wc := WIN.get_center()
	var xf := Transform3D(Basis.IDENTITY, Vector3(wc.x, PANEL_Y - 30.0, wc.y + 4.0))
	lathe(g, "misc", [Vector2(0.0, 0.0), Vector2(24.0, 0.0), Vector2(25.0, 1.0), Vector2(25.0, 30.0)], Color(0.12, 0.12, 0.12), xf, 24)
	for sx: float in [-8.0, 8.0]:
		cyl(g, "metal", 2.2, 6.0, C_BRASS, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(wc.x + sx, PANEL_Y - 30.0, wc.y + 4.0)), 6)

## Generic PCB with parts: board rect (x0, z0, w, l) at height y (component side down = -y), parts list
## [[x, z, sx, sz, h, col], ...]; flip = parts on the +y side.
func pcb(g: Dictionary, rect: Rect2, y: float, parts: Array, flip := false, col := C_PCB) -> void:
	var c := rect.get_center()
	box(g, "misc", Vector3(c.x, y, c.y), Vector3(rect.size.x, 1.6, rect.size.y), col)
	var s := 1.0 if flip else -1.0
	for p in parts:
		var h: float = p[4]
		box(g, "misc", Vector3(p[0], y + s * (0.8 + h * 0.5), p[1]), Vector3(p[2], h, p[3]), p[5])
	# a few tracks (lighter green) and solder fillets so it reads as a board, not a slab
	var rng := RandomNumberGenerator.new()
	rng.seed = int(rect.position.x * 13.0 + rect.size.y)
	var ty := y - s * 0.81
	for i in 14:
		var a := Vector3(rng.randf_range(rect.position.x + 2, rect.end.x - 2), ty, rng.randf_range(rect.position.y + 2, rect.end.y - 2))
		var b := a + (Vector3(rng.randf_range(-20, 20), 0, 0) if i % 2 == 0 else Vector3(0, 0, rng.randf_range(-20, 20)))
		b.x = clampf(b.x, rect.position.x + 1, rect.end.x - 1)
		b.z = clampf(b.z, rect.position.y + 1, rect.end.y - 1)
		var d := (b - a)
		if d.length() < 1.0:
			continue
		var n := Vector3(-d.z, 0, d.x).normalized() * 0.5
		var nn := Vector3(0, -s, 0)
		quad(g, "misc", a + n, b + n, b - n, a - n, nn, col.lightened(0.25))

## Ribbon of wires between two points (sagging).
func wire(g: Dictionary, a: Vector3, b: Vector3, sag: float, r: float, col: Color) -> void:
	var pts := []
	for i in 5:
		var t := float(i) / 4.0
		pts.append(a.lerp(b, t) + Vector3(0, -sag * 4.0 * t * (1.0 - t), 0))
	tube(g, "misc", pts, r, col, Transform3D.IDENTITY, 4)

# ===================================================================== handles

## Model 3 / 12-4 bail handle: black crinkle channel bar on a black steel wire bail pivoting on the can end walls.
## Node "Handle" rotates about its local z (the pivot axis along the can length). bar_h = bar centre above the pivot.
func bail_handle(root: Node3D, pivot_y: float, bar_len: float, arm_h: float) -> Node3D:
	var h := Node3D.new()
	h.name = "Handle"
	h.position = Vector3(0, pivot_y, 0) * PX
	root.add_child(h)
	part(h, "ludlum/bail_%d_%d" % [int(bar_len), int(arm_h)], func(g: Dictionary) -> void:
		var hl := bar_len * 0.5
		var ez := CAN_L * 0.5 + 7.5        # rod runs outside the latch
		for s: float in [-1.0, 1.0]:
			# pivot boss on the end wall + the rod: out from the pivot, up past the latch, in to the bar end
			cyl(g, "misc", 4.0, 3.5, Color(0.05, 0.05, 0.05), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s), Vector3(0, 0, s * CAN_L * 0.5)), 12)
			for sx: float in [-1.0, 1.0]:
				tube(g, "misc", [Vector3(sx * 9.0, 0, s * (CAN_L * 0.5 + 2.5)), Vector3(sx * 9.0, 0, s * ez), Vector3(sx * 9.0, arm_h * 0.55, s * ez),
					Vector3(sx * 9.0, arm_h - 10.0, s * (hl + 4.0)), Vector3(sx * 9.0, arm_h - 2.0, s * (hl - 2.0))], 2.4, Color(0.04, 0.04, 0.045), Transform3D.IDENTITY, 8)
			cyl(g, "metal", 2.6, 1.4, C_CHROME.darkened(0.3), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s), Vector3(0, 0, s * (CAN_L * 0.5 + 3.5))), 10)
		# the bar: an inverted-U crinkle channel 26 wide x 24 tall with a groove down the top
		var prof := [Vector2(-13.0, -12.0), Vector2(-13.0, 6.0), Vector2(-11.0, 11.0), Vector2(-5.0, 12.0), Vector2(-2.5, 9.5),
			Vector2(2.5, 9.5), Vector2(5.0, 12.0), Vector2(11.0, 11.0), Vector2(13.0, 6.0), Vector2(13.0, -12.0),
			Vector2(10.5, -12.0), Vector2(10.5, 7.0), Vector2(-10.5, 7.0), Vector2(-10.5, -12.0)]
		var rows := []
		for z: float in [-hl, -hl, hl, hl]:
			var ring := PackedVector3Array()
			for p in prof:
				ring.append(Vector3(p.x, arm_h + p.y, z))
			rows.append(ring)
		grid(g, "crinkle", [rows[1], rows[2]], C_CRINKLE, Transform3D.IDENTITY, true, false)
		for e: Array in [[rows[0], Vector3.FORWARD], [rows[3], Vector3.BACK]]:
			var poly := PackedVector2Array()
			for p in prof:
				poly.append(p)
			var idx := Geometry2D.triangulate_polygon(poly)
			var rr0: PackedVector3Array = e[0]
			for t in range(0, idx.size(), 3):
				var en: Vector3 = e[1]
				tri(g, "crinkle", rr0[idx[t]], rr0[idx[t + 1]], rr0[idx[t + 2]], en, en, en, C_CRINKLE)
	)
	return h

# ===================================================================== generic meter face + needle

const NEEDLE_PIVOT := Vector2(0.0, -10.9)    # mm below the window bottom-centre: same 1 mA movement in every bezel
const NEEDLE_HALF_DEG := 39.4

## Display quad (64 x 38 mm window) with the face texture drawn from `spec` (see dial_image), printed `texts`
## ([text, Vector2 dial-mm, cap mm, rot_deg]) as Label3D, and NeedleMount/Needle (rotation.z, 0 = scale zero,
## negative = up scale). Panel-up frame.
func meter_dial(ch: Node3D, key: String, spec: Dictionary, texts: Array) -> void:
	var tk := "dial_" + key
	if not _tex_cache.has(tk):
		_tex_cache[tk] = ImageTexture.create_from_image(dial_image(spec))
	var mat := dial_material(key, _tex_cache[tk])
	var yd := PANEL_Y + BEZEL_H - DIAL_DEPTH + 0.05
	var w := WIN
	var d := MeshInstance3D.new()
	d.name = "Display"
	var qk := "ludlum/dialquad"
	if not _mesh_cache.has(qk):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v := [Vector3(w.position.x, yd, w.position.y), Vector3(w.end.x, yd, w.position.y), Vector3(w.end.x, yd, w.end.y), Vector3(w.position.x, yd, w.end.y)]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[i])
			st.add_vertex((v[i] as Vector3) * PX)
		_mesh_cache[qk] = st.commit()
	d.mesh = _mesh_cache[qk]
	d.material_override = mat
	ch.add_child(d)
	var zb := w.end.y
	var ly := yd + 0.12
	for t in texts:
		var rot: float = deg_to_rad(float(t[3]))
		var p: Vector2 = t[1]
		label(ch, t[0], Vector3(p.x, ly, zb - p.y), t[2], Color(0, 0, 0), false, false, Vector3.UP, Vector3(sin(rot), 0, -cos(rot)))
	var piv: Vector2 = spec["pivot"]
	var hd: float = spec["half_deg"]
	var nm := Node3D.new()
	nm.name = "NeedleMount"
	nm.position = Vector3(piv.x, yd + 1.2, zb - piv.y) * PX
	nm.rotation.x = -PI * 0.5
	ch.add_child(nm)
	var nd := Node3D.new()
	nd.name = "Needle"
	nm.add_child(nd)
	var rest := Node3D.new()
	rest.name = "NeedleRest"
	rest.rotation.z = deg_to_rad(hd)
	nd.add_child(rest)
	part(rest, "ludlum/needle", func(g: Dictionary) -> void:
		var col := Color(0.03, 0.03, 0.03)
		quad(g, "misc", Vector3(-0.55, 6.0, 0), Vector3(0.55, 6.0, 0), Vector3(0.14, 38.0, 0), Vector3(-0.14, 38.0, 0), Vector3.BACK, col)
		quad(g, "misc", Vector3(-1.5, -4.0, -0.1), Vector3(1.5, -4.0, -0.1), Vector3(0.55, 6.0, -0.1), Vector3(-0.55, 6.0, -0.1), Vector3.BACK, col)
	)

## Arc label helper: [text, pos, cap, rot] for a value at fraction f on radius r.
static func arc_text(t: String, f: float, r: float, cap: float, piv := NEEDLE_PIVOT, hd := NEEDLE_HALF_DEG, extra_rot := 0.0) -> Array:
	return [t, dial_pt(piv, hd, f, r), cap, -hd + 2.0 * hd * f + extra_rot]

## Tick list helper: n intervals over [f0, f1], every `big` one long.
static func ticks(n: int, big: int, long_mm: float, short_mm: float, f0 := 0.0, f1 := 1.0, mid := -1) -> Array:
	var out := []
	for i in n + 1:
		var f := lerpf(f0, f1, float(i) / n)
		var isbig := i % big == 0
		var ismid := mid > 0 and i % mid == 0 and not isbig
		out.append([f, long_mm if isbig else (lerpf(short_mm, long_mm, 0.5) if ismid else short_mm), 0.34 if isbig else 0.24])
	return out

# ===================================================================== Model 3-style strap handle with probe clip

## Black flat-steel strap frame (PORTABLE HANDLE W/SCREWS 4363-139 / PORTHANDLE FOR CLIP 4363-203): front post
## screwed to the panel between the bezel and the controls, top run, rear leg down the lid-end wall; the crinkle bar
## on top and (with_clip) the chrome probe clip on the bar. Node "Handle" (fixed). Returns it; "ProbeSeat" marker
## on the clip (probe-local frame: window -y, handle +x along the bar toward +z).
func strap_handle(root: Node3D, with_clip: bool) -> Node3D:
	var h := Node3D.new()
	h.name = "Handle"
	root.add_child(h)
	var top_y := PANEL_Y + 52.0
	part(h, "ludlum/strap_" + str(with_clip), func(g: Dictionary) -> void:
		var blk := Color(0.04, 0.04, 0.045)
		var zf := -21.0
		var ze := CAN_L * 0.5 + 4.5
		# front post: a folded bracket with a foot screwed to the panel
		box(g, "crinkle", Vector3(0, PANEL_Y + 0.8, zf), Vector3(20.0, 1.6, 9.0), blk)
		box(g, "crinkle", Vector3(0, (PANEL_Y + top_y) * 0.5, zf + 3.5), Vector3(16.0, top_y - PANEL_Y, 3.0), blk)
		for sx in [-6.5, 6.5]:
			screw_head(g, Vector3(sx, PANEL_Y + 1.6, zf - 1.5), 1.8, 0.9, Color(0.05, 0.05, 0.05), 0.3, "misc")
		# top run
		box(g, "crinkle", Vector3(0, top_y - 1.5, (zf + ze) * 0.5 + 1.75), Vector3(16.0, 3.0, ze - zf - 3.5), blk)
		# rear leg down the end wall to a screw at y 50
		box(g, "crinkle", Vector3(0, (top_y + 46.0) * 0.5, ze), Vector3(16.0, top_y - 46.0, 3.0), blk)
		screw_head(g, Vector3(0, 52.0, ze + 1.5), 2.6, 1.4, Color(0.05, 0.05, 0.05), 0.0, "misc", Vector3.BACK)
		# crinkle grip bar on the run (inverted-U channel, as the 12-4 bail bar)
		var prof := [Vector2(-13.0, -12.0), Vector2(-13.0, 6.0), Vector2(-11.0, 11.0), Vector2(-5.0, 12.0), Vector2(-2.5, 9.5),
			Vector2(2.5, 9.5), Vector2(5.0, 12.0), Vector2(11.0, 11.0), Vector2(13.0, 6.0), Vector2(13.0, -12.0),
			Vector2(10.5, -12.0), Vector2(10.5, 7.0), Vector2(-10.5, 7.0), Vector2(-10.5, -12.0)]
		var z0 := -12.0
		var z1 := 92.0
		var ring0 := PackedVector3Array()
		var ring1 := PackedVector3Array()
		for p in prof:
			ring0.append(Vector3(p.x, top_y + 12.0 + p.y, z0))
			ring1.append(Vector3(p.x, top_y + 12.0 + p.y, z1))
		grid(g, "crinkle", [ring0, ring1], C_CRINKLE, Transform3D.IDENTITY, true, false)
		var poly := PackedVector2Array()
		for p in prof:
			poly.append(p)
		var idx := Geometry2D.triangulate_polygon(poly)
		for t in range(0, idx.size(), 3):
			tri(g, "crinkle", ring0[idx[t]], ring0[idx[t + 1]], ring0[idx[t + 2]], Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, C_CRINKLE)
			tri(g, "crinkle", ring1[idx[t]], ring1[idx[t + 1]], ring1[idx[t + 2]], Vector3.BACK, Vector3.BACK, Vector3.BACK, C_CRINKLE)
		if with_clip:
			# chrome clip: a tall flat spring plate standing on the bar along its length (m3-rt-view-w-clip,
			# m3-w-m44-9-text), its top edge rolled over toward the probe grip that rests on the bar beside it
			var cy := top_y + 24.0
			box(g, "metal", Vector3(15.6, cy + 9.0, 40.0), Vector3(1.2, 22.0, 88.0), C_CHROME)
			box(g, "metal", Vector3(12.6, cy + 19.6, 40.0), Vector3(6.0, 1.2, 88.0), C_CHROME)
			box(g, "metal", Vector3(14.0, cy - 0.4, 40.0), Vector3(4.0, 2.0, 70.0), C_CHROME.darkened(0.15))
			for z: float in [18.0, 62.0]:
				screw_head(g, Vector3(16.2, cy + 3.0, z), 1.8, 0.9, C_CHROME.darkened(0.2), 0.7, "metal", Vector3.RIGHT)
	)
	if with_clip:
		var seat := Marker3D.new()
		seat.name = "ProbeSeat"
		seat.position = Vector3(0, top_y + 24.0 + 14.0, 40.0) * PX
		h.add_child(seat)
	return h

# ===================================================================== standing (upright) variants

## Model 12 / 14C / 2241 product photos show them standing on the lid end, panel to the front. Body node = the
## panel-up build rotated so the panel faces +z and the meter end points up; origin = centre of the footprint.
const UPRIGHT_OFFSET := Vector3(0.0, 0.106, -0.045)
const UPRIGHT_BASIS := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))   # Rx(+90): y -> +z, -z -> +y

func upright(root: Node3D) -> Node3D:
	var body := Node3D.new()
	body.name = "Body"
	body.transform = Transform3D(UPRIGHT_BASIS, UPRIGHT_OFFSET)
	root.add_child(body)
	return body

static func upright_boxes(boxes: Array) -> Array:
	var out := []
	for b in boxes:
		var s: Vector3 = b[0]
		var c: Vector3 = b[1]
		out.append([Vector3(s.x, s.z, s.y), UPRIGHT_BASIS * c + UPRIGHT_OFFSET])
	return out

## The panel-up colliders every can shares (can, bezel, lid, latch ends).
static func can_boxes() -> Array:
	return [
		[Vector3(0.089, 0.0845, 0.192), Vector3(0, 0.04225, 0)],
		[Vector3(0.080, 0.012, 0.0695), Vector3(0, 0.0905, -0.0593)],
		[Vector3(0.082, 0.0055, 0.0455), Vector3(0, 0.0873, 0.0628)],
		[Vector3(0.030, 0.030, 0.012), Vector3(0, 0.060, -0.1015)],
		[Vector3(0.030, 0.030, 0.012), Vector3(0, 0.060, 0.1015)],
	]

## Three-scale Ludlum face (CPM outer, mR/hr middle, mR/hr X100 ONLY inner, BAT TEST), like 202-608 / 202-330.
func face_3scale(ch: Node3D, key: String, cpm_k: float) -> void:
	var piv := NEEDLE_PIVOT
	var hd := NEEDLE_HALF_DEG
	var n_cpm := int(round(cpm_k / 0.2))
	var spec := {
		"w": 64.0, "h": 38.0, "px": 8.0, "pivot": piv, "half_deg": hd, "notch": Vector2(10.0, -3.0),
		"screws": [Vector2(-16.0, 2.4), Vector2(16.0, 2.4)],
		"arcs": [
			{"r": 36.4, "line": 0.3, "ticks": ticks(n_cpm, 5, 3.2, 1.9, 0.0, 1.0)},
			{"r": 30.2, "line": 0.3, "ticks": ticks(20, 5, 2.8, 1.7)},
			{"r": 24.4, "line": 0.3, "from": 0.0, "to": 0.6, "ticks": ticks(20, 5, 2.4, 1.5, 0.0, 0.6)},
			{"r": 20.8, "line": 0.28, "from": 0.64, "to": 0.9, "ticks": [[0.64, 1.3, 0.28]]},
		],
		"lines": [
			[dial_pt(piv, hd, 0.9, 20.8), dial_pt(piv, hd, 0.9, 17.4), 0.3],
			[dial_pt(piv, hd, 0.9, 17.4), dial_pt(piv, hd, 0.875, 18.3), 0.3],
			[dial_pt(piv, hd, 0.9, 17.4), dial_pt(piv, hd, 0.915, 18.6), 0.3],
		],
	}
	var texts := [["0", dial_pt(piv, hd, 0.0, 41.3), 2.3, -hd]]
	var k := 1
	while k <= int(cpm_k):
		texts.append(arc_text("%dK" % k, k / cpm_k, 41.3, 2.3))
		k += 1
	for i in 5:
		texts.append(arc_text(["0", "0.5", "1.0", "1.5", "2.0"][i], i * 0.25, 34.6, 2.2))
	for i in 5:
		texts.append(arc_text(["0", "0.5", "1", "1.5", "2"][i], i * 0.15, 28.6, 2.0))
	texts.append(arc_text("X100", 0.715, 27.6, 1.8))
	texts.append(arc_text("ONLY", 0.72, 25.2, 1.8))
	texts.append(arc_text("CPM", -0.075, 39.0, 2.0, piv, hd, -6.0))
	texts.append(arc_text("mR/hr", -0.11, 31.6, 1.9, piv, hd, -8.0))
	texts.append(arc_text("mR/hr", -0.14, 25.0, 1.9, piv, hd, -8.0))
	texts.append(arc_text("BAT TEST", 0.78, 18.8, 1.8))
	texts.append([key, Vector2(22.0, -2.0), 1.4, 0.0])
	meter_dial(ch, key, spec, texts)

## Standard lid print: two LM logos, model + subtitle, address, WEEE bin, CE.
func lid_print(ch: Node3D, key: String, model_txt: String, sub_txt: String) -> Node3D:
	var lid: Node3D = battery_lid(ch, key, func(g: Dictionary) -> void:
		var ly := PANEL_Y + LID_H + 0.27
		lm_logo(g, Vector3(-28.0, ly, 56.0), 9.0)
		lm_logo(g, Vector3(28.0, ly, 56.0), 9.0)
		ink_rect(g, Rect2(-31.0, 75.5, 3.6, 4.4), ly, 0.3)
		ink_line(g, Vector3(-32.4, ly, 74.6), Vector3(-26.0, ly, 81.2), 0.3)
		ink_line(g, Vector3(-26.0, ly, 74.6), Vector3(-32.4, ly, 81.2), 0.3)
		ink_line(g, Vector3(-32.0, ly, 82.4), Vector3(-26.4, ly, 82.4), 0.8)
	)
	var body := lid.get_node("LidBody") as Node3D
	var ly2 := PANEL_Y + LID_H + 0.3
	for t in [[model_txt, 55.6, 3.6], [sub_txt, 60.0, 2.1], ["LUDLUM MEASUREMENTS INC.", 67.4, 2.5], ["SWEETWATER, TEXAS", 71.6, 2.5]]:
		label(body, t[0], Vector3(0.0, ly2, t[1]), t[2], C_INK, true, true)
	label(body, "CE", Vector3(29.0, ly2, 79.0), 3.4, C_INK, false, false)
	return lid

## Cable plug on a panel connector + CableStart marker at its tail.
func panel_plug(ch: Node3D, p: Vector3) -> void:
	var plug := Node3D.new()
	plug.name = "CablePlug"
	plug.position = (p + Vector3(0, 9.0, 0)) * PX
	ch.add_child(plug)
	part(plug, "ludlum/plug", func(g: Dictionary) -> void:
		lathe(g, "metal", [Vector2(6.4, 0.0), Vector2(6.4, 11.0), Vector2(5.8, 12.0), Vector2(5.8, 12.0), Vector2(4.6, 12.0)], C_CHROME, Transform3D.IDENTITY, 18)
		lathe(g, "misc", [Vector2(4.6, 12.0), Vector2(4.6, 20.0), Vector2(3.4, 30.0), Vector2(2.9, 31.0), Vector2(0.0, 31.0)], Color(0.04, 0.04, 0.04), Transform3D.IDENTITY, 14)
	)
	var cs := Marker3D.new()
	cs.name = "CableStart"
	cs.position = (p + Vector3(0, 40.0, 0)) * PX
	ch.add_child(cs)

## Generic inside (movement, main board, HV ladder, switch wafer, wiring) for the counting ratemeters. ESTIMATED.
func generic_inside(ch: Node3D, key: String, knob: Vector3, conn: Vector3) -> void:
	battery_box(ch)
	part(ch, "ludlum/inside_" + key, func(g: Dictionary) -> void:
		movement(g)
		var ic := C_IC
		var parts := [
			[-8.0, -20.0, 8.7, 4.0, 1.6, ic], [6.0, -20.0, 8.7, 4.0, 1.6, ic], [-8.0, -6.0, 5.0, 4.0, 1.6, ic], [8.0, 4.0, 5.0, 4.0, 1.6, ic],
			[22.0, -26.0, 10.0, 10.0, 8.0, Color(0.1, 0.1, 0.1)],
			[-24.0, 10.0, 6.3, 6.3, 7.5, Color(0.72, 0.72, 0.74)], [24.0, 14.0, 6.3, 6.3, 7.5, Color(0.72, 0.72, 0.74)],
			[30.0, -6.0, 2.6, 10.0, 6.0, Color(0.95, 0.95, 0.92)], [30.0, 8.0, 2.6, 7.0, 6.0, Color(0.95, 0.95, 0.92)],
		]
		for i in 9:
			parts.append([-24.0 + i * 3.2, 22.0, 2.0, 1.25, 1.2, Color(0.62, 0.52, 0.38)])
		var rng := RandomNumberGenerator.new()
		rng.seed = key.hash()
		for i in 14:
			parts.append([rng.randf_range(-30, 28), rng.randf_range(-34, 26), 2.0, 1.25, 0.5, Color(0.08, 0.08, 0.08) if i % 3 else Color(0.62, 0.52, 0.38)])
		pcb(g, Rect2(-36.0, -40.0, 72.0, 70.0), 36.0, parts, true)
		for c in [Vector2(-31.0, -35.0), Vector2(-31.0, 25.0), Vector2(31.0, -35.0), Vector2(31.0, 25.0)]:
			cyl(g, "metal", 2.4, PANEL_Y - 36.8, C_BRASS, xf_at(Vector3(c.x, 36.8, c.y)), 6, false)
		cyl(g, "misc", 11.5, 22.0, Color(0.85, 0.83, 0.76), xf_at(Vector3(knob.x, PANEL_Y - 26.0, knob.z)), 16)
		cyl(g, "metal", 5.0, 14.0, C_CHROME, xf_at(Vector3(conn.x, PANEL_Y - 14.0, conn.z)), 12)
		wire(g, Vector3(conn.x, PANEL_Y - 14.0, conn.z), Vector3(30.0, 38.0, -20.0), 4.0, 1.4, Color(0.06, 0.06, 0.06))
		wire(g, Vector3(-17.6, 20.0, 44.0), Vector3(-20.0, 38.0, 26.0), 3.0, 0.7, Color(0.75, 0.1, 0.08))
		wire(g, Vector3(17.6, 20.0, 44.0), Vector3(20.0, 38.0, 26.0), 3.0, 0.7, Color(0.05, 0.05, 0.05))
		wire(g, Vector3(-8.0, PANEL_Y - 30.0, -55.0), Vector3(-10.0, 38.0, -36.0), 3.0, 0.6, Color(0.75, 0.1, 0.08))
		wire(g, Vector3(8.0, PANEL_Y - 30.0, -55.0), Vector3(10.0, 38.0, -36.0), 3.0, 0.6, Color(0.05, 0.05, 0.05))
	)

## Speaker / AUD icon, battery icon, warning triangles with their symbols at the standard places.
func std_icons(g: Dictionary, tri_x: float, tri_z0: float, tri_z1: float, bat_icon: Vector2) -> void:
	var y := PANEL_Y + 0.32
	warn_triangle(g, Vector3(tri_x, y, tri_z0), 8.0)
	warn_triangle(g, Vector3(tri_x, y, tri_z1), 8.0)
	ink_line(g, Vector3(tri_x + 0.7, y, tri_z0 - 1.8), Vector3(tri_x - 0.8, y, tri_z0 + 0.4), 0.55)
	ink_line(g, Vector3(tri_x - 0.8, y, tri_z0 + 0.4), Vector3(tri_x + 0.8, y, tri_z0 + 0.4), 0.55)
	ink_line(g, Vector3(tri_x + 0.8, y, tri_z0 + 0.4), Vector3(tri_x - 0.6, y, tri_z0 + 2.4), 0.55)
	ink_line(g, Vector3(tri_x, y, tri_z1 - 2.0), Vector3(tri_x, y, tri_z1 + 0.4), 0.7)
	box(g, "misc", Vector3(tri_x, y, tri_z1 + 1.4), Vector3(0.7, 0.02, 0.7), C_INK)
	if bat_icon.x > -900.0:
		ink_rect(g, Rect2(bat_icon.x, bat_icon.y, 2.4, 3.4), y, 0.3)
		box(g, "misc", Vector3(bat_icon.x + 1.2, y, bat_icon.y - 0.3), Vector3(1.0, 0.02, 0.5), C_INK)
	ink_rect(g, Rect2(-38.6, -11.0, 1.4, 1.8), y, 0.3)
	ink_line(g, Vector3(-37.2, y, -11.0), Vector3(-35.8, y, -12.2), 0.3)
	ink_line(g, Vector3(-37.2, y, -9.2), Vector3(-35.8, y, -8.0), 0.3)
	ink_line(g, Vector3(-35.8, y, -12.2), Vector3(-35.8, y, -8.0), 0.3)


# ===================================================================== interior grouping

## Name of the node that holds every interior mesh (boards, battery tube, movement, wiring): hide it while the
## chassis is closed (about 2.5-3k triangles), show it when opening() runs.
const INSIDE_NODE := "Inside"

## Moves the interior meshes ("inside_*", "battube_*") of a chassis under a new "Inside" node.
static func collect_inside(ch: Node3D) -> Node3D:
	var ins := Node3D.new()
	ins.name = INSIDE_NODE
	ch.add_child(ins)
	for c in ch.get_children():
		if c == ins:
			continue
		var nm := String(c.name)
		if c is MeshInstance3D and (nm.begins_with("inside_") or nm.begins_with("battube_")):
			ch.remove_child(c)
			ins.add_child(c)
	return ins
