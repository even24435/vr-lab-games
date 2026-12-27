extends RefCounted
## The Zach 2000's (ЗАК-2000) three extra plug-in probes (zach2000_probes.gd PROBES; research
## (notes) §17-19). Lathed and swept bodies on ludlum_kit.gd's geometry (millimetres,
## vertex-coloured moulded white plastic with an orange-peel normal), one draw per material per probe.
##
## Frame (all three, as the Ludlum 44-9 in ludlum3_model.gd): origin at the detector, the window toward -y, the handle
## out along +x (rising for the two with a tilted handle), lying window-down as spawned (mount = identity).
##  build_beta  White Бета-1-1 probe shaped like a Ludlum 44-9 (photos (notes)*.png; 44-9 is
##              27.2 x 6.9 x 4.6 cm, a Ø69 x 24 head on a Ø16 swan neck rising ~20°, a Ø29 grip): the head is scaled to
##              the Бета-1-1 (flange Ø44, so a Ø58 x 23 head; the 44-9's Ø69 would leave a 2" ring of dead plastic round
##              a 30 mm window); the swan neck rises ~24° and lays the grip at 8° up from the head, total length
##              ~270 mm as the 44-9. Woven stainless screen behind a bezel with three rim screws, as the 44-9's.
##              The grip is a moulded silicone sleeve a shade off the white with a fine matte texture and four
##              shallow finger grooves; a white end cap and a ribbed strain relief.
##  build_sbt   White СБТ-10А probe: the tube is a 88 x 68 x 38 mm brown box (pocketmagic photos sbt-10a_1/_2, ОДО.339.326
##              ТУ) with a ~74 x 56 mm mica window over ten parallel trough sections; the housing is a rounded white
##              box 104 x 84 x 46 with the window opening behind a woven steel grid in a moulded bezel, four bezel
##              screws, a tilted (25°) handle with finger grooves on the far end.
##  build_hr    High-range GM probe (ВД): a slim stainless detector tube Ø25 with a rounded nose (the miniature tube
##              inside its tungsten-alloy sleeve, not shown) on a white Ø28 handle, teletector style.

const KIT := preload("res://models/ludlum_kit.gd")
const ZM := preload("res://models/zach2000_model.gd")
const M3 := preload("res://models/m3_kit.gd")

const C_WHITE := Color(0.95, 0.95, 0.94)
const C_SIL := Color(0.94, 0.932, 0.91)          # the grip sleeve: only just off the white
const C_RELIEF := Color(0.88, 0.88, 0.86)
const C_STEEL := Color(0.80, 0.80, 0.82)
const C_INK := Color(0.22, 0.23, 0.25)

# ---- the Бета-1-1 probe (mm): head R 29, half-thickness 11.5; the grip axis from H0 at 8° up
const B_R := 29.0
const B_A := 8.0                                   # grip tilt (deg)
const B_H0 := Vector2(92.0, 14.0)                  # where the grip axis starts (end of the swan neck)
const BETA_GRIP := [Vector3(0.1574, 0.0232, 0.0), Vector3(-0.99027, -0.13917, 0.0), Vector3(-0.13917, 0.99027, 0.0)]
# ---- the СБТ-10А probe (mm): housing 104 x 46 x 84 (y -24..22), handle from (52, 8) at 25° up
const S_SIZE := Vector3(104.0, 46.0, 84.0)
const S_WIN := Vector2(76.0, 58.0)                 # window opening in the bezel (x, z)
const S_A := 25.0
const S_H0 := Vector2(52.0, 8.0)
const SBT_GRIP := [Vector3(0.10275, 0.03167, 0.0), Vector3(-0.90631, -0.42262, 0.0), Vector3(-0.42262, 0.90631, 0.0)]
# ---- the high-range probe (mm): steel head s -26..40 (R 12.5), handle 40..150 (R 14), relief to 166
const HR_GRIP := [Vector3(0.095, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0)]
# ---- the 44-2-style NaI probe (mm): front face at x = N_F (the crystal's middle at the origin, 3 mm behind the
# face), Ø51 body to s 186 (s from the face), the grip sleeve s 118..186 (the fist at s 165: held by the back end, so
# hanging end-down from the survey pole's gimbal little of it stands above the ring), end cap to 197.5, relief to 213.7
const N_R := 25.5
const N_F := -15.7
const NAI_GRIP := [Vector3(0.1493, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0)]
## the clip / the survey pole's ring take it right at the back (s 188: the sleeve's end and the end cap), so hanging
## window-down from the pole's gimbal only the cap's last 10 mm and the strain relief stand above the ring
const NAI_HANDLE := [Vector3(0.1723, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0)]

var kit = KIT.new()
var K = M3.new()
var Z = ZM.new()
static var _mats := {}

# ================================================================= materials
func _sil_mat() -> StandardMaterial3D:
	if _mats.has("sil"):
		return _mats["sil"]
	# moulded silicone: matte, a fine irregular grain (a bead-blasted mould) for the slight texture
	var n := FastNoiseLite.new()
	n.seed = 11
	n.frequency = 0.22
	n.fractal_octaves = 2
	var h := n.get_seamless_image(128, 128)
	var nm := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var dx := h.get_pixel((x + 1) % 128, y).r - h.get_pixel((x + 127) % 128, y).r
			var dy := h.get_pixel(x, (y + 1) % 128).r - h.get_pixel(x, (y + 127) % 128).r
			var v := Vector3(-dx * 2.2, -dy * 2.2, 1.0).normalized()
			nm.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	nm.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.82
	m.metallic_specular = 0.3
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(nm)
	m.normal_scale = 0.55
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(330.0, 330.0, 330.0)          # one 128 px tile per 3 mm
	_mats["sil"] = m
	return m

## Moulded white plastic: clean (no powder mottling: that read as dirty beige on white), satin, a faint orange peel
func _white_mat() -> StandardMaterial3D:
	if _mats.has("white"):
		return _mats["white"]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.42
	m.normal_enabled = true
	m.normal_texture = kit._tex_orange_peel()
	m.normal_scale = 0.06
	_mats["white"] = m
	return m

## Woven stainless wire screen (plain weave: the wires go over and under), alpha-scissored; tiled with uv1_scale
func _weave_mat(key: String, tiles: Vector2) -> StandardMaterial3D:
	var k := "weave|%s" % key
	if _mats.has(k):
		return _mats[k]
	if not _mats.has("weave_tex"):
		var S := 128                                    # 4 x 4 cells of 32 px; wire 26 % of the pitch
		var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
		var cell := 32.0
		var w := cell * 0.26
		for y in S:
			for x in S:
				var fx := fmod(float(x) + 0.5, cell)
				var fy := fmod(float(y) + 0.5, cell)
				var on_v := absf(fx - cell * 0.5) < w * 0.5         # a wire along y
				var on_h := absf(fy - cell * 0.5) < w * 0.5         # a wire along x
				if not on_v and not on_h:
					img.set_pixel(x, y, Color(0.1, 0.1, 0.1, 0.0))
					continue
				var ix := int(float(x) / cell)
				var iy := int(float(y) / cell)
				# over / under: at a crossing the top wire alternates; each wire is round (bright crown, dark flanks)
				var v_top := (ix + iy) % 2 == 0
				var use_v := on_v and (not on_h or v_top)
				var d := absf(fx - cell * 0.5) / (w * 0.5) if use_v else absf(fy - cell * 0.5) / (w * 0.5)
				var along := fy if use_v else fx                       # dips where it goes under the cross wire
				var dip := 1.0 - 0.35 * exp(-pow((along - (0.0 if along < cell * 0.5 else cell)) / (cell * 0.22), 2.0))
				var b := (0.55 + 0.45 * sqrt(maxf(1.0 - d * d, 0.0))) * dip
				img.set_pixel(x, y, Color(0.82 * b, 0.82 * b, 0.84 * b, 1.0))
		img.generate_mipmaps()
		_mats["weave_tex"] = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _mats["weave_tex"]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.metallic = 0.85
	m.roughness = 0.32
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3(tiles.x, tiles.y, 1.0)
	_mats[k] = m
	return m

## The СБТ-10А window: dark mica over ten parallel trough sections (the cathode channels show through as ribs, the
## anode wire down each), thin-film colours at an angle
func _sbt_mica_mat() -> ShaderMaterial:
	if _mats.has("sbtmica"):
		return _mats["sbtmica"]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float sec = UV.y * 10.0;
	float f = fract(sec);
	float trough = sin(f * 3.14159);                   // each section a half-round channel
	float rib = 1.0 - smoothstep(0.0, 0.06, min(f, 1.0 - f));
	float wire = 1.0 - smoothstep(0.0, 0.025, abs(f - 0.5));
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float film = UV.x * 0.8 + fr * 2.4 + f * 0.3;
	vec3 rainbow = 0.5 + 0.5 * cos(6.2832 * (film + vec3(0.0, 0.33, 0.67)));
	vec3 base = mix(vec3(0.20, 0.13, 0.10), vec3(0.42, 0.30, 0.24), trough * 0.7);
	vec3 col = base + rainbow * (0.05 + 0.16 * fr);
	col = mix(col, vec3(0.62, 0.58, 0.52), rib * 0.8);
	col = mix(col, vec3(0.70, 0.70, 0.68), wire * 0.5);
	ALBEDO = col;
	METALLIC = 0.3;
	ROUGHNESS = 0.18;
	SPECULAR = 0.8;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_mats["sbtmica"] = m
	return m

# ================================================================= helpers
func _g() -> Dictionary:
	kit.make_materials()
	var g: Dictionary = kit.g_new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	g["sil"] = st
	return g

## one MeshInstance per material group used
func _commit(node: Node3D, g: Dictionary, nm: String) -> void:
	for k in ["paint", "metal", "misc", "sil"]:
		if not (g["_n"] as Dictionary).has(k):
			continue
		var mi := MeshInstance3D.new()
		mi.name = nm + "_" + k
		mi.mesh = (g[k] as SurfaceTool).commit()
		mi.material_override = _sil_mat() if k == "sil" else (_white_mat() if k == "paint" else kit.M[k])
		node.add_child(mi)

## lathe axis: local +y of the profile along `dir` (in the x-y plane), starting at o (mm)
static func _axis(o: Vector2, deg: float) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, deg_to_rad(deg - 90.0)), Vector3(o.x, o.y, 0.0))

static func _dir(deg: float) -> Vector3:
	return Vector3(cos(deg_to_rad(deg)), sin(deg_to_rad(deg)), 0.0)

## a small domed screw head standing out of a face along `n`
func _screw(g: Dictionary, p: Vector3, n: Vector3) -> void:
	var b := Basis()
	if n.distance_to(Vector3.UP) > 1e-3:
		var ax := Vector3.UP.cross(n)
		b = Basis(ax.normalized(), Vector3.UP.angle_to(n)) if ax.length() > 1e-4 else Basis(Vector3.RIGHT, PI)
	kit.lathe(g, "metal", [Vector2(1.7, -0.1), Vector2(1.65, 0.45), Vector2(1.2, 0.85), Vector2(0.0, 0.95)], C_STEEL, Transform3D(b, p), 12)
	kit.box(g, "misc", p + n * 0.9, Vector3(2.4, 0.25, 0.45) if absf(n.y) > 0.5 else Vector3(0.25, 2.4, 0.45), Color(0.15, 0.15, 0.16))

## ribbed strain relief from radius r0 down to the cable (Ø4.2), s0..s0+len along the axis
static func _relief(r0: float, s0: float, ln: float) -> Array:
	var prof := []
	var n := 9
	for i in n + 1:
		var t := float(i) / n
		var r := lerpf(r0, 2.6, pow(t, 0.8))
		prof.append(Vector2(r, s0 + t * ln))
		if i < n:
			prof.append(Vector2(r - 0.35, s0 + (t + 0.5 / n) * ln))         # ring grooves
	prof.append(Vector2(2.1, s0 + ln + 0.2))
	return prof

## a flat round disc facing -y (UVs 0..1 across it), r in mm
func _disc(parent: Node3D, r_mm: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	return K.add(parent, ZM.uv_disc(r_mm * 0.001), mat, pos, Vector3(PI * 0.5, 0, 0))

func _marker(parent: Node3D, nm: String, p: Vector3, b := Basis()) -> Marker3D:
	var mk := Marker3D.new()
	mk.name = nm
	mk.position = p
	mk.basis = b
	parent.add_child(mk)
	return mk

func _label(parent: Node3D, s: String, p_mm: Vector3, h_mm: float, bold := false, rot := Vector3(-PI * 0.5, 0, 0)) -> void:
	K.text(parent, s, p_mm * 0.001, h_mm, C_INK, bold, rot)

# ================================================================= Бета-1-1 probe (44-9 shape)
func beta_colliders() -> Array:
	var gd := _dir(B_A)
	var o := Vector3(B_H0.x, B_H0.y, 0)
	var ab := Basis(Vector3.BACK, deg_to_rad(B_A - 90.0))
	return [
		["cyl", 0.029, 0.024, Vector3(0, -0.0005, 0), Basis()],                                        # head (+ rim screws)
		[Vector3(0.072, 0.018, 0.016), Vector3(0.058, 0.0065, 0.0), Basis(Vector3.BACK, deg_to_rad(11.6))],   # swan neck
		["cyl", 0.0144, 0.145, (o + gd * 66.5) * 0.001, ab],                                          # grip + end cap (s -6..139)
		["cyl", 0.0063, 0.021, (o + gd * 149.5) * 0.001, ab],                                         # strain relief
	]

func build_beta() -> Node3D:
	var root := Node3D.new()
	root.name = "Zach2000ProbeBeta"
	var g := _g()
	var hz := 11.5
	# head: the bezel's inner wall at the window, the front face, the rim with the parting groove, the domed back
	kit.lathe(g, "paint", [Vector2(17.6, -9.4), Vector2(17.6, -10.8), Vector2(18.6, -hz), Vector2(25.8, -hz), Vector2(27.9, -10.9),
		Vector2(28.8, -9.6), Vector2(B_R, -8.0), Vector2(B_R, -1.6), Vector2(28.55, -1.2), Vector2(28.55, -0.8), Vector2(B_R, -0.4),
		Vector2(B_R, 8.4), Vector2(28.5, 10.2), Vector2(27.0, 11.2), Vector2(24.0, hz), Vector2(0.0, hz)], C_WHITE, Transform3D.IDENTITY, 56)
	# behind the screen: the dark floor round the tube and the Бета-1-1's steel flange ring
	kit.lathe(g, "misc", [Vector2(15.4, -8.4), Vector2(17.6, -8.4)], Color(0.12, 0.12, 0.13), Transform3D.IDENTITY, 48)
	kit.lathe(g, "metal", [Vector2(14.6, -8.6), Vector2(15.6, -8.6), Vector2(15.6, -8.6), Vector2(15.6, -8.2)], Color(0.32, 0.32, 0.33), Transform3D.IDENTITY, 48)
	# three rim screws in the bezel face (as the 44-9's)
	for i in 3:
		var a := deg_to_rad(90.0 + 120.0 * i)
		_screw(g, Vector3(cos(a) * 23.0, -hz, sin(a) * 23.0), Vector3.DOWN)
	# swan neck: out of the rim along +x, rising (~24° at its steepest) and laying over to the grip's 8°
	var gd := _dir(B_A)
	var e := Vector3(B_H0.x, B_H0.y, 0)
	var c0 := Vector3(22.0, 0.0, 0)
	var c1 := Vector3(48.0, 0.0, 0)
	var c2 := e - gd * 20.0
	var pts := []
	for i in 15:
		var t := float(i) / 14.0
		var u := 1.0 - t
		pts.append(c0 * u * u * u + c1 * 3.0 * u * u * t + c2 * 3.0 * u * t * t + e * t * t * t)
	kit.tube(g, "paint", pts, 7.6, C_WHITE, Transform3D.IDENTITY, 20, false)
	# the grip: white collar where the neck widens, the silicone sleeve with four shallow finger grooves, the white
	# end cap, the ribbed strain relief
	var ax := _axis(B_H0, B_A)
	kit.lathe(g, "paint", [Vector2(7.6, -6.0), Vector2(8.6, -2.0), Vector2(10.6, 3.0), Vector2(12.3, 8.0), Vector2(12.7, 12.0), Vector2(12.7, 13.5)], C_WHITE, ax, 28)
	var sp := [Vector2(12.6, 12.6), Vector2(13.5, 13.4), Vector2(14.05, 15.0)]
	var s := 16.0
	while s <= 116.0:
		var r := 14.15 + 0.15 * sin((s - 16.0) / 100.0 * PI)
		for c in [36.0, 58.0, 80.0, 102.0]:
			r -= 0.75 * exp(-pow((s - c) / 5.0, 2.0))
		sp.append(Vector2(r, s))
		s += 2.0
	sp.append_array([Vector2(13.7, 118.6), Vector2(13.1, 120.0), Vector2(12.6, 120.6)])
	kit.lathe(g, "sil", sp, C_SIL, ax, 32)
	kit.lathe(g, "paint", [Vector2(12.6, 120.4), Vector2(12.8, 121.0), Vector2(12.8, 132.0), Vector2(12.2, 135.5), Vector2(10.6, 138.0), Vector2(6.2, 139.2)], C_WHITE, ax, 28)
	kit.lathe(g, "misc", _relief(6.2, 139.2, 20.0), C_RELIEF, ax, 16)
	_commit(root, g, "beta")
	# the woven stainless screen (the 44-9's, 1.6 mm pitch) and the Бета-1-1's rainbow mica under it
	var scr := _disc(root, 17.6, _weave_mat("beta", Vector2(35.2 / 6.4, 35.2 / 6.4)), Vector3(0, -0.0100, 0))
	scr.name = "Screen"
	var mica := _disc(root, 14.8, Z.mica_mat(7.0), Vector3(0, -0.0087, 0))
	mica.name = "MicaWindow"
	# print on the back (+y)
	_label(root, "ЗОНД  α β γ", Vector3(0, hz + 0.12, -6.0), 3.4, true)
	_label(root, "Бета-1-1", Vector3(0, hz + 0.12, 0.5), 2.6)
	_label(root, "ЗАК-2000  № 0017", Vector3(0, hz + 0.12, 6.0), 2.0)
	_marker(root, "Sensor", Vector3(0, -0.006, 0))
	var hx := Node3D.new()
	hx.name = "HandleAxis"
	hx.position = Vector3(B_H0.x, B_H0.y, 0) * 0.001
	hx.rotation = Vector3(0, 0, deg_to_rad(B_A))
	root.add_child(hx)
	_marker(hx, "CableEnd", Vector3(0.1592, 0, 0))
	return root

# ================================================================= СБТ-10А probe
func sbt_colliders() -> Array:
	var gd := _dir(S_A)
	var o := Vector3(S_H0.x, S_H0.y, 0)
	var ab := Basis(Vector3.BACK, deg_to_rad(S_A - 90.0))
	return [
		[Vector3(0.104, 0.047, 0.084), Vector3(0, -0.0015, 0)],                                       # housing + bezel screws
		["cyl", 0.0138, 0.1176, (o + gd * 51.0) * 0.001, ab],                                         # handle (s -7.8..109.8)
		["cyl", 0.0063, 0.0172, (o + gd * 118.6) * 0.001, ab],                                        # strain relief
	]

func build_sbt() -> Node3D:
	var root := Node3D.new()
	root.name = "Zach2000ProbeSBT"
	var g := _g()
	# the housing (its bottom cap sits above the tube's window, hidden)
	kit.rbox(g, "paint", Vector3(0, -22.0, 0), Vector3(S_SIZE.x, 44.0, S_SIZE.z), 10.0, 7.0, 1.5, C_WHITE, Transform3D.IDENTITY, 6, 3)
	# the window bezel: the opening's wall, the bottom face, the outer wall up into the housing
	var yb := -24.0
	var yt := -21.6
	var inn_t: PackedVector3Array = kit.rr(S_WIN.x, S_WIN.y, 4.0, yt, 0, 0, 6)
	var inn_b: PackedVector3Array = kit.rr(S_WIN.x, S_WIN.y, 4.0, yb, 0, 0, 6)
	var inn_c: PackedVector3Array = kit.rr(S_WIN.x + 1.6, S_WIN.y + 1.6, 4.8, yb - 0.0, 0, 0, 6)
	var out_b: PackedVector3Array = kit.rr(S_SIZE.x - 4.0, S_SIZE.z - 4.0, 8.5, yb, 0, 0, 6)
	var out_c: PackedVector3Array = kit.rr(S_SIZE.x - 3.0, S_SIZE.z - 3.0, 9.0, yb + 0.8, 0, 0, 6)
	var out_t: PackedVector3Array = kit.rr(S_SIZE.x - 3.0, S_SIZE.z - 3.0, 9.0, yt + 0.4, 0, 0, 6)
	kit.grid(g, "paint", [inn_t, inn_b, inn_b, inn_c, out_b, out_c, out_t], C_WHITE.darkened(0.01), Transform3D.IDENTITY)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_screw(g, Vector3(sx * 45.0, yb, sz * 35.0), Vector3.DOWN)
	# the handle: a flared boss out of the far end, finger grooves, end cap, strain relief
	var ax := _axis(S_H0, S_A)
	var hp := [Vector2(9.0, -8.0), Vector2(10.5, -2.0), Vector2(12.6, 4.0), Vector2(13.6, 10.0)]
	var s := 12.0
	while s <= 98.0:
		var r := 13.8
		for c in [30.0, 50.0, 70.0, 90.0]:
			r -= 0.8 * exp(-pow((s - c) / 4.5, 2.0))
		hp.append(Vector2(r, s))
		s += 2.0
	hp.append_array([Vector2(13.6, 102.0), Vector2(12.6, 106.5), Vector2(10.0, 109.5), Vector2(6.2, 110.6)])
	kit.lathe(g, "paint", hp, C_WHITE, ax, 28)
	kit.lathe(g, "misc", _relief(6.2, 110.6, 16.0), C_RELIEF, ax, 16)
	_commit(root, g, "sbt")
	# the tube's window (ten trough sections under the mica) and the steel grid over it
	var q := QuadMesh.new()
	q.size = Vector2(S_WIN.x - 2.0, S_WIN.y - 2.0) * 0.001
	var mi := K.add(root, q, _sbt_mica_mat(), Vector3(0, -0.0222, 0), Vector3(PI * 0.5, 0, 0))
	mi.name = "MicaWindow"
	var q2 := QuadMesh.new()
	q2.size = Vector2(S_WIN.x, S_WIN.y) * 0.001
	var gr := K.add(root, q2, _weave_mat("sbt", Vector2(S_WIN.x / 8.0, S_WIN.y / 8.0)), Vector3(0, -0.0231, 0), Vector3(PI * 0.5, 0, 0))
	gr.name = "Grid"
	# print on top
	_label(root, "ЗОНД  α β γ", Vector3(-6.0, 22.15, -14.0), 4.2, true)
	_label(root, "СБТ-10А  ·  10 секций", Vector3(-6.0, 22.15, -3.0), 3.0)
	_label(root, "до 50 Р/ч  ·  10 млн имп/с", Vector3(-6.0, 22.15, 6.0), 2.6)
	_label(root, "ЗАК-2000  № 0031", Vector3(-6.0, 22.15, 15.0), 2.4)
	_marker(root, "Sensor", Vector3(0, -0.019, 0))
	var hx := Node3D.new()
	hx.name = "HandleAxis"
	hx.position = Vector3(S_H0.x, S_H0.y, 0) * 0.001
	hx.rotation = Vector3(0, 0, deg_to_rad(S_A))
	root.add_child(hx)
	_marker(hx, "CableEnd", Vector3(0.1264, 0, 0))
	return root

# ================================================================= high-range probe
func hr_colliders() -> Array:
	var b := Basis(Vector3.BACK, -PI * 0.5)
	return [
		["cyl", 0.0126, 0.066, Vector3(0.007, 0, 0), b],
		["cyl", 0.0141, 0.127, Vector3(0.1035, 0, 0), b],
	]

func build_hr() -> Node3D:
	var root := Node3D.new()
	root.name = "Zach2000ProbeHR"
	var g := _g()
	var ax := _axis(Vector2.ZERO, 0.0)
	# the stainless detector tube: rounded nose, two turned grooves, into the handle
	kit.lathe(g, "metal", [Vector2(0.0, -26.0), Vector2(4.5, -25.6), Vector2(8.2, -24.2), Vector2(10.8, -21.8), Vector2(12.2, -18.5),
		Vector2(12.5, -15.0), Vector2(12.5, -8.6), Vector2(12.1, -8.0), Vector2(12.5, -7.4), Vector2(12.5, 29.4), Vector2(12.1, 30.0),
		Vector2(12.5, 30.6), Vector2(12.5, 41.0)], C_STEEL, ax, 36)
	# a red ring: the high-range mark
	kit.lathe(g, "misc", [Vector2(12.62, 33.0), Vector2(12.62, 37.0)], Color(0.70, 0.08, 0.06), ax, 36)
	# the white handle: a shoulder over the tube, finger grooves, end cap, strain relief
	var hp := [Vector2(11.6, 39.0), Vector2(13.2, 40.6), Vector2(14.0, 43.5)]
	var s := 46.0
	while s <= 138.0:
		var r := 14.0
		for c in [84.0, 102.0, 120.0, 138.0]:
			r -= 0.7 * exp(-pow((s - c) / 4.5, 2.0))
		hp.append(Vector2(r, s))
		s += 2.0
	hp.append_array([Vector2(14.0, 141.0), Vector2(13.4, 146.0), Vector2(11.6, 149.0), Vector2(6.6, 150.4)])
	kit.lathe(g, "paint", hp, C_WHITE, ax, 28)
	kit.lathe(g, "misc", _relief(6.6, 150.4, 16.0), C_RELIEF, ax, 16)
	_commit(root, g, "hr")
	_label(root, "ЗОНД ВД  γ", Vector3(61.0, 14.25, -2.6), 3.2, true)
	_label(root, "1 … 10 000 000 Р/ч", Vector3(61.0, 14.25, 2.4), 2.4)
	_label(root, "ЗАК-2000  № 0005", Vector3(61.0, -14.25, 0.0), 2.2, false, Vector3(PI * 0.5, 0, 0))
	_marker(root, "Sensor", Vector3.ZERO)
	_marker(root, "CableEnd", Vector3(0.1664, 0, 0))
	return root

# ================================================================= 44-2-style NaI(Tl) probe
## The Ludlum 44-2's form (Ø51 x 210 mm, 1 x 1" NaI(Tl) in the front cap, the cap seam ~17 % back, research
## (notes) §1) in the Zach family's moulded white: a silicone grip sleeve with finger grooves on
## the rear half, a white end cap and the ribbed strain relief of the Zach probe cable. The window is the front end
## face (-x): window_dir on the root (the survey pole hangs it end-down).
func nai_colliders() -> Array:
	var b := Basis(Vector3.BACK, -PI * 0.5)
	return [
		["cyl", 0.0259, 0.1975, Vector3((N_F + 98.75) * 0.001, 0, 0), b],          # body + sleeve + end cap (s 0..197.5)
		["cyl", 0.0063, 0.0162, Vector3((N_F + 205.6) * 0.001, 0, 0), b],          # strain relief
	]

func build_nai() -> Node3D:
	var root := Node3D.new()
	root.name = "Zach2000ProbeNaI"
	var g := _g()
	var ax := _axis(Vector2(N_F, 0.0), 0.0)
	var r := N_R
	# the front cap (the crystal's can inside): a flat face rounded at its edge, a fine turned ring 6 mm in; the cap seam
	kit.lathe(g, "paint", [Vector2(0.0, 0.25), Vector2(r - 8.0, 0.25), Vector2(r - 7.6, 0.0), Vector2(r - 2.0, 0.0), Vector2(r - 0.6, 0.6), Vector2(r, 2.0),
		Vector2(r, 33.4), Vector2(r - 0.5, 34.0), Vector2(r, 34.6), Vector2(r, 116.6), Vector2(r - 0.4, 117.4), Vector2(r - 0.4, 118.0)], C_WHITE, ax, 44)
	# the silicone grip sleeve: a lip at each end, four shallow finger grooves round where the fist goes
	var sp := [Vector2(r - 0.4, 117.6), Vector2(r + 0.2, 118.4), Vector2(r + 0.4, 120.0)]
	var s := 122.0
	while s <= 182.0:
		var rr := r + 0.4
		for c in [140.0, 153.0, 166.0, 179.0]:
			rr -= 0.7 * exp(-pow((s - c) / 4.0, 2.0))
		sp.append(Vector2(rr, s))
		s += 2.0
	sp.append_array([Vector2(r + 0.2, 184.4), Vector2(r - 0.4, 185.6)])
	kit.lathe(g, "sil", sp, C_SIL, ax, 40)
	# the white end cap down to the strain relief, then the relief itself
	kit.lathe(g, "paint", [Vector2(r - 0.4, 185.4), Vector2(r, 186.2), Vector2(r, 189.5), Vector2(r - 1.4, 193.6), Vector2(r - 5.0, 196.4),
		Vector2(12.0, 197.3), Vector2(6.2, 197.5)], C_WHITE, ax, 44)
	kit.lathe(g, "misc", _relief(6.2, 197.5, 16.0), C_RELIEF, ax, 16)
	# two small screws holding the front cap (as the Ludlum's rear screw, here at the seam)
	for a in [PI * 0.62, PI * 1.38]:
		_screw(g, Vector3(N_F + 40.0, cos(a) * r, sin(a) * r), Vector3(0, cos(a), sin(a)))
	_commit(root, g, "nai")
	# print: along the top, and a γ on the face
	_label(root, "ЗОНД  γ   NaI(Tl) 25×25", Vector3(N_F + 70.0, r + 0.12, -2.2), 3.0, true)
	_label(root, "20 кэВ … 1,5 МэВ   до 50 мР/ч", Vector3(N_F + 70.0, r + 0.12, 2.4), 2.2)
	_label(root, "ЗАК-2000  № 0042", Vector3(N_F + 70.0, -r - 0.12, 0.0), 2.2, false, Vector3(PI * 0.5, 0, 0))
	_label(root, "γ", Vector3(N_F - 0.3, 0.0, 0.0), 9.0, true, Vector3(0, -PI * 0.5, 0))
	_marker(root, "Sensor", Vector3.ZERO)
	_marker(root, "CableEnd", Vector3((N_F + 213.7) * 0.001, 0, 0))
	root.set_meta("window_dir", Vector3.LEFT)
	return root
