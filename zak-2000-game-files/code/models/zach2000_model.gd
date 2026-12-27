extends RefCounted
## Zach 2000 (ЗАК-2000): the designer's own dream meter (research
## (notes)). The body copies the SOEKS 01M Prime (105 x 43 x 18 mm, manual table 1;
## photos (notes)): the same thin slab with the strongly rounded top end, the screen window
## (37 x 47 mm, its top 5 mm under the top end) and the three-key cluster with the middle key lower. the designer's changes:
## ALL white, the middle key elongated (a 16.5 x 10 mm stadium) with the side keys pushed out to +-16.5 mm to follow it, a
## white LCD with black print, and exactly two detectors: a Бета-1-1 mica end-window tube behind a moulded plastic mesh
## on the back, and a neutron PIN diode at the very top end behind a small window marked "n". The bottom end keeps a
## socket for external probes (none is attached; the pancake probe model below is for the separate probe item).
## DEVIATIONS (the designer, 2026-12-06: "make it thinner", then "make it wider and taller but still the rectangular shape,
## and I like the thinness"): 115 x 52 x 14 mm (SOEKS 105 x 43 x 18); the window, keys, tongue and corners scaled with
## it (~1.1x). At 52 mm the Бета-1-1 fits at its real datasheet size (flange Ø44, cup Ø34, mica ~Ø30) with 2.6 mm
## clearance inside the 1.4 mm wall. 14 mm works because the tube cup and the two AAA cells pass through cut-outs in the
## board: back wall + mesh 1.8, tube 8 (its datasheet height), LCD module 2.6, front wall / window recess 1.6.
## Two bicolour 3 mm LEDs in milky domes sit in the window recess either side of the logo above the LCD: left = every
## α β γ count (green < 100 µSv/h, red from 100), right = every neutron count (green <= 1 cps, red above).
## Frame (meters3/4 style): x = width, y = length (+y = top end), z = thickness (+z = face). Origin at the centre.
## Probe frame: head centre at the origin, window toward -z, handle along +x (mounted with the window down).

const W := 0.052
const L := 0.115
const T := 0.014
const SIZE := Vector3(W, L, T)
const Z_FRONT := 0.007
const Z_BACK := -0.007
const Z_SEAM := -0.001
const R_TOP := 0.012                     # front-view corner radius, top end (SOEKS photo 11 mm, scaled)
const R_BOT := 0.005
const WIN_C := Vector2(0.0, 0.027)       # screen window: SOEKS 37 x 47 (top 5 mm under the top end) scaled to 42 x 50
const WIN_SIZE := Vector2(0.042, 0.050)
const WIN_R := 0.0035
const WIN_DEPTH := 0.0014
const DISPLAY_SIZE := Vector2(0.0341, 0.0374)
const DISPLAY_PX := Vector2i(248, 272)
const DISPLAY_POS := Vector3(0.0, 0.0226, Z_FRONT - WIN_DEPTH + 0.0005)
const KEYS := {"Left": Vector3(-0.0165, -0.0105, Z_FRONT), "Mid": Vector3(0.0, -0.0165, Z_FRONT), "Right": Vector3(0.0165, -0.0105, Z_FRONT)}
const MID_KEY := Vector2(0.0165, 0.010)  # the elongated middle key (stadium), w x h
const SIDE_KEY_R := 0.0040
const GRILLE_C := Vector2(0.0, 0.024)    # back: the moulded mesh over the Бета-1-1 window
const GRILLE_R := 0.0155
const TUBE_Z := Z_BACK + 0.0018          # the tube's mica window, just under the mesh
const TUBE_FLANGE_R := 0.022             # Бета-1-1 at datasheet size: flange Ø44, cup Ø34, window ~Ø30
const TUBE_CUP_R := 0.017
const MICA_R := 0.0152
const LEDS := {"L": Vector2(-0.0140, 0.0474), "R": Vector2(0.0140, 0.0474)}   # in the recess, either side of the logo
const LED_R := 0.0015                    # 3 mm LED
## Radiascan-701-style filter shutter on the back (research §14): a plate sliding along the long axis in two side rails,
## closed over the Бета-1-1 window (γ: the metal filter plate inside stops betas and alphas), slid toward the bottom
## end to open (the mesh bare: α β γ). It covers the rating label when open, as the Radiascan's cover does.
const SHUT_SIZE := Vector2(0.040, 0.038)
const SHUT_CLOSED_Y := 0.024             # = GRILLE_C.y
const SHUT_OPEN_Y := -0.016              # 40 mm toward the bottom end: the mesh fully bare
const SHUT_Z := Z_BACK - 0.0009          # its inner face (it rides 0.9 mm off the back, over the mesh collar and door)
const LED_GREEN := Color(0.15, 1.0, 0.25)
const LED_RED := Color(1.0, 0.08, 0.04)
const PROBE_R := 0.031                   # pancake probe head (2" class tube in a 62 mm head)
const PROBE_T := 0.016
const PROBE_SIZE := Vector3(0.150, 0.024, 0.062)
const C_WHITE := Color(0.94, 0.94, 0.925)
const C_INK := Color(0.30, 0.31, 0.33)

var K = preload("res://models/m3_kit.gd").new()
static var _mica_sh: Shader
static var _grille_tex := {}

# ================================================================= outlines
var _ol: Array = []

## The body outline (CCW, metres) with its outward normals: [[Vector2 p, Vector2 n], ...]
func outline() -> Array:
	if not _ol.is_empty():
		return _ol
	_ol = rrect_ol(Vector2.ZERO, Vector2(W, L), R_BOT, R_TOP)
	return _ol

## A rounded rectangle outline: bottom corners r_b, top corners r_t, CCW from the bottom-right corner
static func rrect_ol(c: Vector2, sz: Vector2, r_b: float, r_t: float) -> Array:
	var out: Array = []
	var hw := sz.x * 0.5
	var hl := sz.y * 0.5
	var corners := [[c + Vector2(hw - r_b, -hl + r_b), r_b, -90.0], [c + Vector2(hw - r_t, hl - r_t), r_t, 0.0],
		[c + Vector2(-hw + r_t, hl - r_t), r_t, 90.0], [c + Vector2(-hw + r_b, -hl + r_b), r_b, 180.0]]
	for ci in 4:
		var cc: Vector2 = corners[ci][0]
		var r: float = corners[ci][1]
		var a0: float = corners[ci][2]
		var steps := 8 if r < 0.004 else (10 if r < 0.008 else 16)
		for i in steps + 1:
			var a := deg_to_rad(a0 + 90.0 * i / steps)
			var n := Vector2(cos(a), sin(a))
			out.append([cc + n * r, n])
		var en := Vector2(cos(deg_to_rad(a0 + 90.0)), sin(deg_to_rad(a0 + 90.0)))
		var p0: Vector2 = cc + en * r
		var nc: Array = corners[(ci + 1) % 4]
		var na := deg_to_rad(float(nc[2]))
		var p1: Vector2 = (nc[0] as Vector2) + Vector2(cos(na), sin(na)) * float(nc[1])
		var seg := int(ceil(p0.distance_to(p1) / 0.003))
		for k in range(1, seg):
			out.append([p0.lerp(p1, float(k) / seg), en])
	return out

static func circle_ol(c: Vector2, r: float, n: int) -> Array:
	var out: Array = []
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		out.append([c + d * r, d])
	return out

## A stadium (pill) w x h, CCW
static func stadium_ol(c: Vector2, w: float, h: float, n_cap := 12) -> Array:
	var out: Array = []
	var r := h * 0.5
	var dx := w * 0.5 - r
	for side in 2:
		var cc := c + Vector2(dx if side == 0 else -dx, 0.0)
		var a0 := -90.0 if side == 0 else 90.0
		for i in n_cap + 1:
			var a := deg_to_rad(a0 + 180.0 * i / n_cap)
			var d := Vector2(cos(a), sin(a))
			out.append([cc + d * r, d])
	return out

static func _pts(ol: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for e in ol:
		p.append(e[0])
	return p

# ================================================================= mesh builders
## One triangle; the winding is fixed from the wanted outward normals (Godot: clockwise = front)
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		st.set_normal(na); st.add_vertex(a)
		st.set_normal(nc); st.add_vertex(c)
		st.set_normal(nb); st.add_vertex(b)
	else:
		st.set_normal(na); st.add_vertex(a)
		st.set_normal(nb); st.add_vertex(b)
		st.set_normal(nc); st.add_vertex(c)

static func _strip(st: SurfaceTool, a: PackedVector3Array, an: PackedVector3Array, b: PackedVector3Array, bn: PackedVector3Array) -> void:
	var n := a.size()
	for j in n:
		var k := (j + 1) % n
		_tri(st, a[j], a[k], b[k], an[j], an[k], bn[k])
		_tri(st, a[j], b[k], b[j], an[j], bn[k], bn[j])

## points of ring r ordered by angle round c, closed (first repeated at the end with +TAU)
static func _by_angle(r: PackedVector3Array, c: Vector2) -> Array:
	var n := r.size()
	var k0 := 0
	var best := INF
	for i in n:
		var a := atan2(r[i].y - c.y, r[i].x - c.x)
		if a < best:
			best = a
			k0 = i
	var pts := PackedVector3Array()
	var ang := PackedFloat32Array()
	var prev := -INF
	for i in n + 1:
		var p := r[(k0 + i) % n]
		var a := atan2(p.y - c.y, p.x - c.x)
		while a < prev - 0.5:
			a += TAU
		if i == n:
			a = ang[0] + TAU
		pts.append(p)
		ang.append(a)
		prev = a
	return [pts, ang]

## Flat ring face between an outer and an inner closed ring (both star-shaped round c), normal nz
static func _zip(st: SurfaceTool, outer: PackedVector3Array, inner: PackedVector3Array, c: Vector2, nz: Vector3) -> void:
	var A := _by_angle(outer, c)
	var B := _by_angle(inner, c)
	var pa: PackedVector3Array = A[0]
	var aa: PackedFloat32Array = A[1]
	var pb: PackedVector3Array = B[0]
	var ab: PackedFloat32Array = B[1]
	var i := 0
	var j := 0
	var na := pa.size() - 1
	var nb := pb.size() - 1
	while i < na or j < nb:
		if j >= nb or (i < na and aa[i + 1] <= ab[j + 1]):
			_tri(st, pa[i], pa[i + 1], pb[j], nz, nz, nz)
			i += 1
		else:
			_tri(st, pa[i], pb[j + 1], pb[j], nz, nz, nz)
			j += 1

## Flat cap (fan from c) over a closed ring
static func _fan(st: SurfaceTool, ring: PackedVector3Array, c: Vector3, nz: Vector3) -> void:
	for j in ring.size():
		_tri(st, c, ring[j], ring[(j + 1) % ring.size()], nz, nz, nz)

## One moulded case half: a side wall from the parting line to a rounded edge (radius r_side, growing to r_top
## toward the top end), the flat face, optionally cut by a window (hole outline, CCW round hole_c) whose wall goes
## hole_d deep with a small round-over, and a rim at the parting line (wall thickness). The face is toward +z if
## z_face > z_seam. Exact normals.
func shell(ol: Array, z_seam: float, z_face: float, r_side: float, r_top: float, hole: Array, hole_c: Vector2, hole_d: float, top_y := INF) -> ArrayMesh:
	var sg := signf(z_face - z_seam)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ty := top_y if top_y < INF else L * 0.5
	var rings: Array = []
	var r0 := PackedVector3Array()
	var n0 := PackedVector3Array()
	for e in ol:
		var p: Vector2 = e[0]
		var nn: Vector2 = e[1]
		r0.append(Vector3(p.x, p.y, z_seam))
		n0.append(Vector3(nn.x, nn.y, 0.0))
	rings.append([r0, n0])
	var KS := 7
	for k in KS + 1:
		var phi := PI * 0.5 * k / KS
		var rp := PackedVector3Array()
		var rn := PackedVector3Array()
		for e in ol:
			var p: Vector2 = e[0]
			var nn: Vector2 = e[1]
			var r := lerpf(r_side, r_top, smoothstep(ty - 0.022, ty - 0.004, p.y))
			var q: Vector2 = p - nn * r + nn * r * cos(phi)
			rp.append(Vector3(q.x, q.y, z_face - sg * r + sg * r * sin(phi)))
			rn.append(Vector3(nn.x * cos(phi), nn.y * cos(phi), sg * sin(phi)).normalized())
		rings.append([rp, rn])
	for k in rings.size() - 1:
		_strip(st, rings[k][0], rings[k][1], rings[k + 1][0], rings[k + 1][1])
	var face: PackedVector3Array = rings[rings.size() - 1][0]
	var nz := Vector3(0, 0, sg)
	if hole.is_empty():
		var cc := Vector3.ZERO
		for p in face:
			cc += p
		cc /= face.size()
		_fan(st, face, cc, nz)
	else:
		var bev := 0.0004
		var hb := PackedVector3Array()
		var h1 := PackedVector3Array()
		var h2 := PackedVector3Array()
		var nb := PackedVector3Array()
		var n1 := PackedVector3Array()
		var n2 := PackedVector3Array()
		for e in hole:
			var p: Vector2 = e[0]
			var nn: Vector2 = e[1]
			hb.append(Vector3(p.x + nn.x * bev, p.y + nn.y * bev, z_face))
			h1.append(Vector3(p.x, p.y, z_face - sg * bev))
			h2.append(Vector3(p.x, p.y, z_face - sg * hole_d))
			nb.append(nz)
			n1.append((Vector3(-nn.x, -nn.y, 0.0) + nz).normalized())
			n2.append(Vector3(-nn.x, -nn.y, 0.0))
		_zip(st, face, hb, hole_c, nz)
		_strip(st, hb, nb, h1, n1)
		_strip(st, h1, n1, h2, n2)
	# rim at the parting line (the wall's thickness, seen when the halves come apart)
	var ri := PackedVector3Array()
	var rnn := PackedVector3Array()
	var rim_n := PackedVector3Array()
	for j in ol.size():
		var p: Vector2 = ol[j][0]
		var nn: Vector2 = ol[j][1]
		ri.append(Vector3(p.x - nn.x * 0.0014, p.y - nn.y * 0.0014, z_seam))
		rnn.append(Vector3(0, 0, -sg))
		rim_n.append(Vector3(0, 0, -sg))
	_strip(st, r0, rim_n, ri, rnn)
	return st.commit()

## Flat ring (annulus) between two outlines, extruded h up from z0: top, outer and inner walls (key collars)
func collar(outer: Array, inner: Array, c: Vector2, z0: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ot := PackedVector3Array()
	var ob := PackedVector3Array()
	var it := PackedVector3Array()
	var ib := PackedVector3Array()
	var on := PackedVector3Array()
	var inn := PackedVector3Array()
	var otn := PackedVector3Array()
	var itn := PackedVector3Array()
	for e in outer:
		var p: Vector2 = e[0]
		var nn: Vector2 = e[1]
		ot.append(Vector3(p.x - nn.x * 0.0002, p.y - nn.y * 0.0002, z0 + h))
		ob.append(Vector3(p.x, p.y, z0))
		on.append(Vector3(nn.x, nn.y, 0.0))
		otn.append(Vector3(nn.x * 0.6, nn.y * 0.6, 0.8))
	for e in inner:
		var p: Vector2 = e[0]
		var nn: Vector2 = e[1]
		it.append(Vector3(p.x + nn.x * 0.0002, p.y + nn.y * 0.0002, z0 + h))
		ib.append(Vector3(p.x, p.y, z0 - 0.0006))
		inn.append(Vector3(-nn.x, -nn.y, 0.0))
		itn.append(Vector3(-nn.x * 0.6, -nn.y * 0.6, 0.8))
	_zip(st, ot, it, c, Vector3(0, 0, 1))
	_strip(st, ob, on, ot, otn)
	_strip(st, it, itn, ib, inn)
	return st.commit()

## Flat disc (triangle fan) with UVs 0..1 across it, facing +z (the mica windows)
static func uv_disc(r: float, n := 48) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		for v in [Vector2.ZERO, Vector2(cos(a1), sin(a1)), Vector2(cos(a0), sin(a0))]:
			st.set_normal(Vector3(0, 0, 1))
			st.set_uv(Vector2(0.5 + v.x * 0.5, 0.5 - v.y * 0.5))
			st.add_vertex(Vector3(v.x * r, v.y * r, 0.0))
	return st.commit()

## The mica window look: dark mica with thin-film rainbow colours that shift with the viewing angle, the anode's
## concentric turns showing through (Бета-1-1 photo, consensus-group). Cheap: no texture, no screen reads.
func mica_mat(turns := 7.0) -> ShaderMaterial:
	if _mica_sh == null:
		_mica_sh = Shader.new()
		_mica_sh.code = """
shader_type spatial;
render_mode cull_back;
uniform float turns = 7.0;
void fragment() {
	vec2 c = UV - vec2(0.5);
	float r = length(c) * 2.0;
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float film = r * 1.3 + fr * 2.6 + c.x * 0.9 - c.y * 0.5;
	vec3 rainbow = mix(vec3(0.45, 0.42, 0.36), 0.5 + 0.5 * cos(6.2832 * (film + vec3(0.0, 0.33, 0.67))), 0.55);
	vec3 base = vec3(0.06, 0.05, 0.04);
	float wire = 1.0 - smoothstep(0.0, 0.05, abs(fract(r * turns + 0.5) - 0.5));
	wire *= step(r, 0.9) * step(0.12, r);
	ALBEDO = mix(base + rainbow * (0.10 + 0.24 * fr), vec3(0.42, 0.40, 0.36), wire * 0.7);
	METALLIC = 0.35;
	ROUGHNESS = 0.16;
	SPECULAR = 0.8;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _mica_sh
	m.set_shader_parameter("turns", turns)
	return m

## Moulded white plastic mesh: a hex grid of holes (alpha-scissor) on a round disc, one draw
func grille_mat(r: float, pitch_mm: float, hole_mm: float) -> StandardMaterial3D:
	var key := "%.4f|%.2f|%.2f" % [r, pitch_mm, hole_mm]
	if _grille_tex.has(key):
		return _grille_tex[key]
	var S := 256
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var mm_px := float(S) / (r * 2000.0)
	for y in S:
		for x in S:
			var p := Vector2(x + 0.5 - S * 0.5, y + 0.5 - S * 0.5) / mm_px
			if p.length() > r * 1000.0 - 0.6:
				img.set_pixel(x, y, Color(C_WHITE.r, C_WHITE.g, C_WHITE.b, 1.0 if p.length() <= r * 1000.0 else 0.0))
				continue
			var row := roundi(p.y / (pitch_mm * 0.866))
			var cx := (p.x - (pitch_mm * 0.5 if row % 2 != 0 else 0.0)) / pitch_mm
			var d := Vector2((cx - round(cx)) * pitch_mm, p.y - row * pitch_mm * 0.866)
			var dl := d.length()
			if dl < hole_mm * 0.5:
				img.set_pixel(x, y, Color(C_WHITE.r * 0.82, C_WHITE.g * 0.82, C_WHITE.b * 0.82, 0.0))   # white RGB: no dark mip fringes
			else:
				# the bars are moulded round: a touch darker at the hole edge
				var sh := clampf((dl - hole_mm * 0.5) / 0.25, 0.0, 1.0)
				var cl := C_WHITE.darkened(0.18 * (1.0 - sh))
				img.set_pixel(x, y, Color(cl.r, cl.g, cl.b, 1.0))
	img.generate_mipmaps()
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = ImageTexture.create_from_image(img)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mt.alpha_scissor_threshold = 0.3                        # holes close up at far mips rather than the bars vanishing
	mt.roughness = 0.5
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	_grille_tex[key] = mt
	return mt

# ================================================================= the meter
func colliders() -> Array:
	return [
		[Vector3(W, L - 0.010, T), Vector3(0, -0.005, 0)],
		[Vector3(W - 0.012, 0.006, T - 0.002), Vector3(0, L * 0.5 - 0.007, 0)],
		[Vector3(W - 0.028, 0.004, T - 0.006), Vector3(0, L * 0.5 - 0.002, 0)],
		[Vector3(0.046, 0.0185, 0.0012), Vector3(0, -0.0141, Z_FRONT + 0.0006)],     # the key cluster stands 0.6 mm proud
		[Vector3(0.0446, 0.082, 0.0026), Vector3(0, 0.0045, Z_BACK - 0.0013)],       # the shutter rails + shutter (either end)
		# the probe socket's steel collar (Ø6.8 x 2.2 mm, centred on its mesh: 1.7 mm proud of the end): a square of the
		# same area, so neither the corners nor the flats are more than ~0.6 mm off the round
		[Vector3(0.0060, 0.0022, 0.0060), Vector3(0.0135, -L * 0.5 - 0.0006, 0)],
		# the probe clip on the left edge (strap, neck and the empty ring, sprung in); 3 mm thinner each side than the
		# case, so it never touches before the shutter rails (2.6 mm proud on the back) or the keys: the meter lies on
		# its back or face without rolling onto it (the ring's rim past that is small and open)
		[Vector3(-clip_ring_x(CLIP_REST_R) + CLIP_REST_R + CLIP_T - W * 0.5, CLIP_W, minf(2.0 * (CLIP_REST_R + CLIP_T), T - 0.006)),
			Vector3((-W * 0.5 + clip_ring_x(CLIP_REST_R) - CLIP_REST_R - CLIP_T) * 0.5, CLIP_Y, 0)],
	]

func screws() -> Array:
	var a := []
	for i in 4:
		a.append({"node": "Screw_%d" % (i + 1), "turns": 4.0, "travel": 0.004})
	return a

## The battery door snaps off (no screw), then the four corner screws and the back shell with the mesh. The
## Бета-1-1 stays clamped in the front half under the board (as the RadiaScan's does in its teardown).
func opening() -> Array:
	return [
		{"node": "BatteryDoor", "pos": Vector3(0.055, -0.01, -0.006), "rot": Vector3(0, 0, 0.3), "seconds": 0.5, "screws": []},
		{"node": "BackShell", "pos": Vector3(0, 0, -0.022), "rot": Vector3.ZERO, "seconds": 0.5},
		{"node": "BackShell", "pos": Vector3(-0.06, 0, -0.004), "rot": Vector3.ZERO, "seconds": 0.7},
	]

func sources() -> Array:
	return []

func build() -> Node3D:
	var root := Node3D.new()
	root.name = "Zach2000"
	var white := K.mat(C_WHITE, 0.42)
	white.cull_mode = BaseMaterial3D.CULL_DISABLED          # the halves are thin shells: their insides show when opened
	var core := Node3D.new()
	core.name = "Core"
	root.add_child(core)
	var ol := outline()
	var win := rrect_ol(WIN_C, WIN_SIZE, WIN_R, WIN_R)
	K.add(core, shell(ol, Z_SEAM + 0.0002, Z_FRONT, 0.0025, 0.0048, win, WIN_C, WIN_DEPTH + 0.0003), white, Vector3.ZERO)
	# the parting line: a dark groove a little inside the outline, between the two halves
	var g0 := PackedVector3Array()
	var g1 := PackedVector3Array()
	var gn := PackedVector3Array()
	for e in ol:
		var p: Vector2 = e[0]
		var nn: Vector2 = e[1]
		g0.append(Vector3(p.x - nn.x * 0.0003, p.y - nn.y * 0.0003, Z_SEAM - 0.0004))
		g1.append(Vector3(p.x - nn.x * 0.0003, p.y - nn.y * 0.0003, Z_SEAM + 0.0004))
		gn.append(Vector3(nn.x, nn.y, 0.0))
	var gst := SurfaceTool.new()
	gst.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strip(gst, g0, gn, g1, gn)
	K.add(core, gst.commit(), K.mat(Color(0.32, 0.32, 0.33), 0.7), Vector3.ZERO)
	_face(core)
	_tube(core)
	_inside(core)
	var back := Node3D.new()
	back.name = "BackShell"
	root.add_child(back)
	K.add(back, shell(ol, Z_SEAM - 0.0002, Z_BACK, 0.003, 0.0048, circle_ol(GRILLE_C, GRILLE_R, 48), GRILLE_C, 0.0016), white, Vector3.ZERO)
	_back(back)
	for nm in ["Sensor", "PinDiode"]:
		var mk := Marker3D.new()
		mk.name = nm
		mk.position = {"Sensor": Vector3(GRILLE_C.x, GRILLE_C.y, TUBE_Z), "PinDiode": Vector3(0.0, L * 0.5 - 0.0025, 0.0)}[nm]
		core.add_child(mk)
	var sock := Marker3D.new()
	sock.name = "ProbeSocket"
	sock.position = Vector3(0.0135, -L * 0.5 - 0.004, 0.0)
	core.add_child(sock)
	K.rest(root, ["Core", "BackShell", "BatteryDoor", "Screw_1", "Screw_2", "Screw_3", "Screw_4", "Key_Left", "Key_Mid", "Key_Right"])
	K.merge(core)
	K.merge(back)
	return root

func _face(core: Node3D) -> void:
	var zf := Z_FRONT
	var zw := Z_FRONT - WIN_DEPTH
	var white := K.mat(C_WHITE, 0.42)
	# the recess floor round the LCD: pale grey gloss, the LCD module's dark frame, the LCD glass (the live face goes
	# on top of the Display quad), the model name printed above it as on the SOEKS's bezel
	K.add(core, K.plate(_pts(rrect_ol(WIN_C, WIN_SIZE + Vector2(0.0006, 0.0006), WIN_R, WIN_R)), 0.0004, 0.0001), K.mat(Color(0.80, 0.81, 0.80), 0.3), Vector3(0, 0, zw - 0.0002))
	K.add(core, K.plate(_pts(rrect_ol(Vector2(DISPLAY_POS.x, DISPLAY_POS.y), DISPLAY_SIZE + Vector2(0.0024, 0.0024), 0.0008, 0.0008)), 0.0003, 0.0001), K.mat(Color(0.20, 0.21, 0.22), 0.4), Vector3(0, 0, zw + 0.0001))
	var q := QuadMesh.new()
	q.size = DISPLAY_SIZE
	var disp := K.add(core, q, K.mat(Color(0.82, 0.84, 0.80), 0.3), DISPLAY_POS)
	disp.name = "Display"
	K.text(core, "ЗАК-2000", Vector3(0, WIN_C.y + WIN_SIZE.y * 0.5 - 0.0040, zw + 0.0003), 2.5, Color(0.30, 0.31, 0.33), true)
	_leds(core, zw)
	# keys: each sits down in a raised collar (a recess), a dark gap round it; the middle one is the elongated stadium
	for k in KEYS:
		var p: Vector3 = KEYS[k]
		var c2 := Vector2(p.x, p.y)
		var o_ol: Array
		var i_ol: Array
		var key_ol: Array
		if k == "Mid":
			o_ol = stadium_ol(c2, MID_KEY.x + 0.0034, MID_KEY.y + 0.0034)
			i_ol = stadium_ol(c2, MID_KEY.x + 0.0008, MID_KEY.y + 0.0008)
			key_ol = stadium_ol(c2 - c2, MID_KEY.x, MID_KEY.y)
		else:
			o_ol = circle_ol(c2, SIDE_KEY_R + 0.0015, 40)
			i_ol = circle_ol(c2, SIDE_KEY_R + 0.0004, 40)
			key_ol = circle_ol(Vector2.ZERO, SIDE_KEY_R, 40)
		K.add(core, collar(o_ol, i_ol, c2, zf - 0.0001, 0.0013), white, Vector3.ZERO)
		K.add(core, K.plate(_pts(i_ol), 0.0003, 0.0001), K.mat(Color(0.42, 0.42, 0.43), 0.7), Vector3(0, 0, zf + 0.0001))
		var kn := Node3D.new()
		kn.name = "Key_" + k
		kn.position = Vector3(p.x, p.y, zf)
		core.add_child(kn)
		K.add(kn, K.plate(_pts(key_ol), 0.0010, 0.0004), K.mat(Color(0.965, 0.965, 0.955), 0.32), Vector3(0, 0, 0.0004))
	# printed key names (Russian), the raised tongue under the middle key with the embossed trefoil and the name
	K.text(core, "РЕЖИМ", Vector3(KEYS["Left"].x, KEYS["Left"].y + 0.0081, zf + 0.0001), 1.4, C_INK.lightened(0.15), false)
	K.text(core, "ЗВУК", Vector3(KEYS["Right"].x, KEYS["Right"].y + 0.0081, zf + 0.0001), 1.4, C_INK.lightened(0.15), false)
	K.text(core, "ВКЛ · ПОДСВ.", Vector3(0, KEYS["Mid"].y + 0.0083, zf + 0.0001), 1.3, C_INK.lightened(0.15), false)
	var tongue := rrect_ol(Vector2(0, -0.0400), Vector2(0.015, 0.029), 0.002, 0.004)
	K.add(core, K.plate(_pts(tongue), 0.0007, 0.0003), K.mat(C_WHITE.darkened(0.025), 0.42), Vector3(0, 0, zf))
	# embossed trefoil as real geometry (no font glyph: Quest has no symbol font)
	var tref_m := K.mat(C_WHITE.darkened(0.07), 0.45)
	K.add(core, K.plate(_pts(circle_ol(Vector2(0, -0.0370), 0.0008, 16)), 0.0003, 0.0001), tref_m, Vector3(0, 0, zf + 0.0007))
	for bi in 3:
		var a0 := deg_to_rad(30.0 + 120.0 * bi) - PI / 6.0
		var sec := PackedVector2Array()
		for j in 9:
			sec.append(Vector2(0, -0.0370) + Vector2.from_angle(a0 + PI / 3.0 * j / 8.0) * 0.0042)
		for j in 9:
			sec.append(Vector2(0, -0.0370) + Vector2.from_angle(a0 + PI / 3.0 * (8 - j) / 8.0) * 0.0013)
		K.add(core, K.plate(sec, 0.0003, 0.0001), tref_m, Vector3(0, 0, zf + 0.0007))
	K.text(core, "ЗАК-2000", Vector3(0, -0.0505, zf + 0.0008), 1.5, Color(0.76, 0.76, 0.75), true)
	# top end, centred: the neutron PIN diode's window (a dark thin-plastic window in a moulded frame) marked "n"
	var top_rot := Vector3(-PI * 0.5, 0, 0)                  # plate / text +z -> +y (the top end face)
	K.add(core, K.plate(_pts(rrect_ol(Vector2.ZERO, Vector2(0.0074, 0.0036), 0.0008, 0.0008)), 0.0003, 0.0001), K.mat(C_WHITE.darkened(0.05), 0.4), Vector3(0, L * 0.5 - 0.0002, 0.0), top_rot)
	K.add(core, K.plate(_pts(rrect_ol(Vector2.ZERO, Vector2(0.0058, 0.0022), 0.0006, 0.0006)), 0.0004, 0.0001), K.mat(Color(0.10, 0.10, 0.11), 0.25), Vector3(0, L * 0.5 - 0.0002, 0.0), top_rot)
	K.text(core, "n", Vector3(0.0062, L * 0.5 + 0.00015, 0.0), 2.2, C_INK, true, top_rot)
	# bottom end: the probe socket (round, threaded collar) and the mini-USB
	var steel := K.mat(Color(0.72, 0.72, 0.74), 0.3, 0.85)
	K.add(core, K.cyl(0.0034, 0.0034, 0.0022, 20), steel, Vector3(0.0135, -L * 0.5 - 0.0006, 0.0))
	K.add(core, K.cyl(0.0021, 0.0021, 0.0024, 16), K.mat(Color(0.08, 0.08, 0.09), 0.6), Vector3(0.0135, -L * 0.5 - 0.0008, 0.0))
	K.add(core, K.box(Vector3(0.0075, 0.0006, 0.0028)), steel, Vector3(-0.011, -L * 0.5 + 0.0001, -0.001))
	K.add(core, K.box(Vector3(0.0062, 0.0007, 0.0016)), K.mat(Color(0.05, 0.05, 0.05), 0.6), Vector3(-0.011, -L * 0.5, -0.001))
	K.text(core, "ЗОНД", Vector3(0.0135, -0.0525, zf + 0.0001), 1.2, C_INK.lightened(0.15), true)

## The Бета-1-1 (consensus-group drawing): Ø44 steel flange, Ø34 x 8 mm cup, ~Ø30 (7-8 cm²) mica window toward the
## back mesh; it stays visible through the mesh, so it is not under "Inside"
func _tube(core: Node3D) -> void:
	var tb := Node3D.new()
	tb.name = "Tube"
	tb.position = Vector3(GRILLE_C.x, GRILLE_C.y, TUBE_Z)
	core.add_child(tb)
	var steel := K.mat(Color(0.30, 0.30, 0.31), 0.35, 0.8)
	K.add(tb, K.cyl(TUBE_FLANGE_R, TUBE_FLANGE_R, 0.0008, 40), steel, Vector3(0, 0, 0.0006), Vector3(PI * 0.5, 0, 0))
	K.add(tb, K.cyl(TUBE_CUP_R, TUBE_CUP_R - 0.0005, 0.0072, 36), K.mat(Color(0.62, 0.60, 0.56), 0.35, 0.8), Vector3(0, 0, 0.0044), Vector3(PI * 0.5, 0, 0))
	K.add(tb, K.cyl(MICA_R + 0.0006, MICA_R + 0.0006, 0.0004, 36), K.mat(Color(0.14, 0.14, 0.15), 0.4, 0.6), Vector3(0, 0, 0.0001), Vector3(PI * 0.5, 0, 0))
	var mica := K.add(tb, uv_disc(MICA_R), mica_mat(7.0), Vector3(0, 0, -0.0004), Vector3(0, PI, 0))
	mica.name = "MicaWindow"
	# the yellow label on the cup's back (seen with the board out) and the anode lead
	K.text(tb, "Бета-1-1  № 011701", Vector3(0, 0, 0.0082), 1.6, Color(0.1, 0.1, 0.1), true)
	K.add(tb, K.cyl(0.0006, 0.0006, 0.004, 8), K.mat(Color(0.75, 0.75, 0.77), 0.3, 0.9), Vector3(0.0, -TUBE_CUP_R - 0.0016, 0.0050), Vector3.ZERO)   # anode lead bent up to the board

func _back(back: Node3D) -> void:
	var zb := Z_BACK
	var white := K.mat(C_WHITE, 0.42)
	_shutter(back)
	# the moulded plastic mesh over the Бета-1-1 window (1.6 mm holes, 2.2 mm hex pitch) with its raised ring
	var gm := grille_mat(GRILLE_R + 0.0002, 2.2, 1.6)
	var q := QuadMesh.new()
	q.size = Vector2((GRILLE_R + 0.0002) * 2.0, (GRILLE_R + 0.0002) * 2.0)
	var g := K.add(back, q, gm, Vector3(GRILLE_C.x, GRILLE_C.y, zb + 0.0009), Vector3(0, PI, 0))
	g.name = "Grille"
	K.add(back, collar(circle_ol(GRILLE_C, GRILLE_R + 0.0018, 48), circle_ol(GRILLE_C, GRILLE_R, 48), GRILLE_C, 0.0, 0.0006), white, Vector3(0, 0, zb), Vector3(0, PI, 0), Vector3(1, 1, 1))
	K.text(back, "Бета-1-1  α β γ", Vector3(GRILLE_C.x, SHUT_CLOSED_Y + SHUT_SIZE.y * 0.5 + 0.0024, zb - 0.0001), 1.6, C_INK, true, Vector3(0, PI, 0))
	# the battery door (2 x AAA) with its seam and grip ridges, the spec label, four corner screws
	var door := Node3D.new()
	door.name = "BatteryDoor"
	back.get_parent().add_child(door)
	var dol := rrect_ol(Vector2(0, -0.030), Vector2(0.028, 0.046), 0.002, 0.002)
	K.add(back, K.plate(_pts(rrect_ol(Vector2(0, -0.030), Vector2(0.0285, 0.0465), 0.0022, 0.0022)), 0.0003, 0.0001), K.mat(Color(0.55, 0.55, 0.56), 0.7), Vector3(0, 0, zb - 0.00005))
	K.add(door, K.plate(_pts(dol), 0.0006, 0.0002), K.mat(C_WHITE.darkened(0.015), 0.42), Vector3(0, 0, zb - 0.0002))
	for i in 5:
		K.add(door, K.box(Vector3(0.010, 0.0007, 0.0005)), K.mat(C_WHITE.darkened(0.06), 0.45), Vector3(0, -0.0495 + i * 0.0016, zb - 0.0006))
	K.text(door, "ЗАК-2000", Vector3(0, -0.0110, zb - 0.0006), 2.4, C_INK, true, Vector3(0, PI, 0))
	K.text(door, "ДОЗИМЕТР-РАДИОМЕТР", Vector3(0, -0.0150, zb - 0.0006), 1.5, C_INK, true, Vector3(0, PI, 0))
	K.text(door, "γ: 10 мкР/ч … 100 Р/ч", Vector3(0, -0.0195, zb - 0.0006), 1.3, C_INK, false, Vector3(0, PI, 0))
	K.text(door, "n: 0,01 мкЗв/ч … 2 Зв/ч", Vector3(0, -0.0228, zb - 0.0006), 1.3, C_INK, false, Vector3(0, PI, 0))
	K.text(door, "Бета-1-1 · ПИН ¹⁰B", Vector3(0, -0.0261, zb - 0.0006), 1.15, C_INK, false, Vector3(0, PI, 0))
	K.text(door, "2×AAA  № 000001  2026", Vector3(0, -0.0294, zb - 0.0006), 1.15, C_INK, false, Vector3(0, PI, 0))
	K.text(door, "СДЕЛАНО В РОССИИ", Vector3(0, -0.0330, zb - 0.0006), 1.2, C_INK, false, Vector3(0, PI, 0))
	for i in 4:
		var p := Vector2((-0.018 if i % 2 == 0 else 0.018) if i < 2 else (-0.0205 if i % 2 == 0 else 0.0205), 0.048 if i < 2 else -0.0505)
		K.add(back, K.cyl(0.0024, 0.0024, 0.0004, 20), K.mat(C_WHITE.darkened(0.08), 0.5), Vector3(p.x, p.y, zb - 0.0001), Vector3(PI * 0.5, 0, 0))
		K.screw(back, "Screw_%d" % (i + 1), Vector3(p.x, p.y, zb + 0.0004), Vector3(-PI * 0.5, 0, 0), 0.0012)

## The filter shutter, Radiascan style: two moulded side rails with lips, and the plate between them: a 1.4 mm white
## plastic slide (a touch greyer than the case) with a 0.3 mm steel filter plate moulded in over the window, an
## embossed ring with "γ" over it, grip ribs at its bottom edge, "β ОТКР." / "γ ЗАКР." arrows printed beside the rail,
## and a detent bump at each end of the travel. Node "Shutter" moves along y (zach2000.gd).
func _shutter(back: Node3D) -> void:
	var zb := Z_BACK
	var case_m := K.mat(C_WHITE.darkened(0.02), 0.42)
	var rx := SHUT_SIZE.x * 0.5 + 0.0012
	var y0 := SHUT_OPEN_Y - SHUT_SIZE.y * 0.5 - 0.001
	var y1 := SHUT_CLOSED_Y + SHUT_SIZE.y * 0.5 + 0.0015
	for sx in [-1.0, 1.0]:
		# rail: a rounded bar standing off the back, with a lip over the plate's edge
		var bar := rrect_ol(Vector2(sx * rx, (y0 + y1) * 0.5), Vector2(0.0014, y1 - y0), 0.0006, 0.0006)
		K.add(back, K.plate(_pts(bar), 0.0024, 0.0003), case_m, Vector3(0, 0, zb + 0.0001), Vector3(0, PI, 0))
		var lip := rrect_ol(Vector2(sx * (rx - 0.0009), (y0 + y1) * 0.5), Vector2(0.0024, y1 - y0), 0.0005, 0.0005)
		K.add(back, K.plate(_pts(lip), 0.0004, 0.0001), case_m, Vector3(0, 0, zb - 0.0023 + 0.0001), Vector3(0, PI, 0))
		# detent bumps on the rail's inner face at both ends of the travel
		for yy in [SHUT_CLOSED_Y - SHUT_SIZE.y * 0.5 - 0.0008, SHUT_OPEN_Y + SHUT_SIZE.y * 0.5 + 0.0008]:
			K.add(back, K.cyl(0.0005, 0.0005, 0.0008, 10), case_m, Vector3(sx * (rx - 0.0009), yy, zb - 0.0015), Vector3(0, 0, PI * 0.5))
	# the printed travel marks beside the right rail (seen from behind the right rail is at -x)
	K.text(back, "γ ЗАКР.", Vector3(-rx - 0.0028, SHUT_CLOSED_Y, zb - 0.0001), 1.2, C_INK, true, Vector3(0, PI, PI * 0.5))
	K.text(back, "β ОТКР.", Vector3(-rx - 0.0028, SHUT_OPEN_Y + 0.004, zb - 0.0001), 1.2, C_INK, true, Vector3(0, PI, PI * 0.5))
	var sh := Node3D.new()
	sh.name = "Shutter"
	sh.position = Vector3(0, SHUT_CLOSED_Y, 0)
	back.add_child(sh)
	var sm := K.mat(C_WHITE.darkened(0.05), 0.40)
	var plate := rrect_ol(Vector2.ZERO, SHUT_SIZE, 0.0025, 0.0025)
	K.add(sh, K.plate(_pts(plate), 0.0013, 0.0004), sm, Vector3(0, 0, SHUT_Z), Vector3(0, PI, 0))
	# the steel filter plate moulded in on the inside (seen through the mesh when closed: dark)
	K.add(sh, K.plate(_pts(circle_ol(Vector2.ZERO, GRILLE_R + 0.0006, 40)), 0.0003, 0.0001), K.mat(Color(0.22, 0.22, 0.24), 0.4, 0.7), Vector3(0, 0, SHUT_Z + 0.0003), Vector3(0, PI, 0))
	# embossed ring and the γ over the window
	var ring_m := K.mat(C_WHITE.darkened(0.13), 0.45)
	K.add(sh, collar(circle_ol(Vector2(0, 0.002), 0.0108, 40), circle_ol(Vector2(0, 0.002), 0.0100, 40), Vector2.ZERO, 0.0, 0.0003), ring_m, Vector3(0, 0, SHUT_Z - 0.0013), Vector3(0, PI, 0))
	K.text(sh, "γ", Vector3(0, 0.0025, SHUT_Z - 0.0014), 8.0, C_WHITE.darkened(0.16), true, Vector3(0, PI, 0))
	# grip ribs along the bottom edge (the end you push toward the bottom to open)
	for i in 4:
		K.add(sh, K.box(Vector3(0.020, 0.0007, 0.0005)), ring_m, Vector3(0, -SHUT_SIZE.y * 0.5 + 0.0018 + i * 0.0014, SHUT_Z - 0.0015))

## Under the back: the board with the SBM-21 high-range tube, the PIN diode under its boron converter, the HV
## converter, MCU, speaker, the cells. Hidden until the case is opened. At 14 mm the Бета-1-1 cup passes through a
## round cut-out in the board (slit to its lower edge) and the AAA cells sit below the board's end, not under it.
func _inside(core: Node3D) -> void:
	var ins := Node3D.new()
	ins.name = "Inside"
	core.add_child(ins)
	var green := K.mat(Color(0.05, 0.32, 0.18), 0.45)
	var black := K.mat(Color(0.06, 0.06, 0.07), 0.45)
	# board: y -0.004 .. 0.053, the tube's hole with a 1.2 mm slit down to the bottom edge (one simple polygon)
	var hw := W * 0.5 - 0.0022
	var cr := TUBE_CUP_R + 0.0006
	var board := PackedVector2Array([Vector2(0.0006, -0.004), Vector2(hw, -0.004), Vector2(hw, 0.044), Vector2(hw - 0.008, 0.053),
		Vector2(-hw + 0.008, 0.053), Vector2(-hw, 0.044), Vector2(-hw, -0.004), Vector2(-0.0006, -0.004)])
	var a0 := -PI * 0.5 - asin(0.0006 / cr)
	var a1 := -PI * 0.5 + asin(0.0006 / cr) - TAU
	var hole := PackedVector2Array()
	for i in 41:
		var a := lerpf(a0, a1, float(i) / 40.0)
		hole.append(GRILLE_C + Vector2(cos(a), sin(a)) * cr)
	var poly := PackedVector2Array(board)               # CCW outline, then up the slit's left side, round the hole clockwise
	poly.append_array(hole)
	K.add(ins, K.plate(poly, 0.0012, 0.0001), green, Vector3(0, 0, 0.0016))
	# the neutron PIN diode at the very top end, standing on edge behind its window: ceramic package, the grey ¹⁰B
	# converter layer on the face toward the top, a small daughter board and its flex down to the main board
	K.add(ins, K.box(Vector3(0.0070, 0.0016, 0.0050)), black, Vector3(0.0, L * 0.5 - 0.0034, 0.0))                     # PIN diode package
	K.add(ins, K.box(Vector3(0.0056, 0.0004, 0.0038)), K.mat(Color(0.35, 0.33, 0.30), 0.6), Vector3(0.0, L * 0.5 - 0.0024, 0.0))   # ¹⁰B converter
	K.add(ins, K.box(Vector3(0.0120, 0.0008, 0.0080)), green, Vector3(0.0, L * 0.5 - 0.0046, -0.0005))                 # daughter board
	K.add(ins, K.box(Vector3(0.0060, 0.0030, 0.0002)), K.mat(Color(0.75, 0.45, 0.10), 0.5), Vector3(0.0, L * 0.5 - 0.0064, 0.0015))   # flex
	K.text(ins, "ПИН ¹⁰B", Vector3(0.0, L * 0.5 - 0.0040, -0.0047), 1.2, Color(0.85, 0.85, 0.85), false, Vector3(0, PI, 0))
	K.add(ins, K.box(Vector3(0.007, 0.007, 0.004)), K.mat(Color(0.25, 0.25, 0.27), 0.5), Vector3(-0.0170, 0.0005, -0.0004))   # HV transformer
	K.add(ins, K.box(Vector3(0.006, 0.006, 0.0010)), black, Vector3(0.0, -0.0015, 0.0011))                                   # MCU
	K.add(ins, K.cyl(0.0055, 0.0055, 0.0018, 18), black, Vector3(0.0185, 0.0440, 0.0007), Vector3(PI * 0.5, 0, 0))          # speaker (top corner)
	K.add(ins, K.box(Vector3(0.023, 0.045, 0.0016)), black, Vector3(0.0, -0.0310, -0.0050))                                   # cell holder
	for i in 2:
		K.add(ins, K.cyl(0.00525, 0.00525, 0.044, 14), K.mat(Color(0.85, 0.85, 0.86) if i == 0 else Color(0.15, 0.4, 0.75), 0.35), Vector3(-0.0055 + i * 0.011, -0.0310, -0.0005))

## The two count LEDs: a 3 mm bicolour LED in a milky dome, seated in a moulded collar in the recess floor. The dome
## has its own material (named node, not merged) so zach2000.gd can light it; a tiny omni light sits just above it.
func _leds(core: Node3D, zw: float) -> void:
	for k in LEDS:
		var c2: Vector2 = LEDS[k]
		K.add(core, collar(circle_ol(c2, LED_R + 0.0008, 28), circle_ol(c2, LED_R + 0.0001, 28), c2, zw, 0.0005), K.mat(C_WHITE.darkened(0.04), 0.4), Vector3.ZERO)
		var ln := Node3D.new()
		ln.name = "LED_" + k
		ln.position = Vector3(c2.x, c2.y, zw)
		core.add_child(ln)
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color(0.86, 0.87, 0.85)
		lm.roughness = 0.12
		lm.emission_enabled = true
		lm.emission = Color.BLACK
		lm.emission_energy_multiplier = 0.0
		lm.rim_enabled = false
		var body := MeshInstance3D.new()
		body.name = "LEDBody"
		body.mesh = K.cyl(LED_R, LED_R, 0.0006, 20)
		body.material_override = lm
		body.position = Vector3(0, 0, 0.0003)
		body.rotation = Vector3(PI * 0.5, 0, 0)
		ln.add_child(body)
		var dome := SphereMesh.new()
		dome.radius = LED_R
		dome.height = LED_R
		dome.is_hemisphere = true
		dome.radial_segments = 20
		dome.rings = 6
		var dm := MeshInstance3D.new()
		dm.name = "LEDDome"
		dm.mesh = dome
		dm.material_override = lm
		dm.position = Vector3(0, 0, 0.0006)
		dm.rotation = Vector3(PI * 0.5, 0, 0)
		dm.scale = Vector3(1, 0.8, 1)
		ln.add_child(dm)
		var om := OmniLight3D.new()
		om.name = "LEDLight"
		om.position = Vector3(0, 0, 0.0035)
		om.omni_range = 0.03
		om.light_energy = 0.0
		om.shadow_enabled = false
		om.light_specular = 0.3
		om.visible = false
		ln.add_child(om)
		ln.set_meta("mat", lm)

# ================================================================= the pancake probe
func probe_colliders() -> Array:
	var r := PROBE_R
	return [
		# the round head as an octagon-ish union: two long bars and a square, every corner on or inside the rim
		[Vector3(r * 1.9, r * 0.62, PROBE_T), Vector3.ZERO],
		[Vector3(r * 0.62, r * 1.9, PROBE_T), Vector3.ZERO],
		[Vector3(r * 1.41, r * 1.41, PROBE_T), Vector3.ZERO],
		[Vector3(0.086, 0.022, 0.022), Vector3(r + 0.045, 0, 0.002)],
	]

func build_probe() -> Node3D:
	var root := Node3D.new()
	root.name = "Zach2000Probe"
	var white := K.mat(C_WHITE, 0.42)
	var core := Node3D.new()
	core.name = "ProbeCore"
	root.add_child(core)
	var ol := circle_ol(Vector2.ZERO, PROBE_R, 64)
	var ht := PROBE_T * 0.5
	# two moulded halves: the back (toward +z) plain, the front (-z) open over the pancake window behind its mesh
	K.add(core, shell(ol, -0.0002, ht, 0.004, 0.004, [], Vector2.ZERO, 0.0, 9.0), white, Vector3.ZERO)
	var wr := PROBE_R - 0.0045
	K.add(core, shell(ol, -0.0006, -ht, 0.0035, 0.0035, circle_ol(Vector2.ZERO, wr, 64), Vector2.ZERO, 0.0018, 9.0), white, Vector3.ZERO)
	var g0 := PackedVector3Array()
	var g1 := PackedVector3Array()
	var gn := PackedVector3Array()
	for e in ol:
		var p: Vector2 = e[0]
		var nn: Vector2 = e[1]
		g0.append(Vector3(p.x - nn.x * 0.0003, p.y - nn.y * 0.0003, -0.0008))
		g1.append(Vector3(p.x - nn.x * 0.0003, p.y - nn.y * 0.0003, 0.0))
		gn.append(Vector3(nn.x, nn.y, 0.0))
	var gst := SurfaceTool.new()
	gst.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strip(gst, g0, gn, g1, gn)
	K.add(core, gst.commit(), K.mat(Color(0.32, 0.32, 0.33), 0.7), Vector3.ZERO)
	# the moulded mesh (bigger holes, the window behind it a 2" mica pancake with its own rainbow)
	var q := QuadMesh.new()
	q.size = Vector2(wr * 2.0, wr * 2.0)
	var gm := K.add(core, q, grille_mat(wr, 3.0, 2.3), Vector3(0, 0, -ht + 0.0009), Vector3(0, PI, 0))
	gm.name = "ProbeGrille"
	var tube := K.add(core, uv_disc(wr - 0.0006), mica_mat(10.0), Vector3(0, 0, -ht + 0.0024), Vector3(0, PI, 0))
	tube.name = "PancakeMica"
	K.add(core, K.cyl(wr, wr, 0.004, 40), K.mat(Color(0.25, 0.25, 0.26), 0.4, 0.7), Vector3(0, 0, -ht + 0.0046), Vector3(PI * 0.5, 0, 0))
	# the neck and the handle (soft, with grip grooves), the cable's strain relief at its end
	var hx0 := PROBE_R - 0.002
	K.add(core, K.cyl(0.0105, 0.0085, 0.014, 24), white, Vector3(hx0 + 0.007, 0, 0.002), Vector3(0, 0, PI * 0.5))
	K.add(core, K.cyl(0.011, 0.0105, 0.072, 28), white, Vector3(hx0 + 0.050, 0, 0.002), Vector3(0, 0, PI * 0.5))
	for i in 6:
		K.add(core, K.cyl(0.01104, 0.01104, 0.0009, 28), K.mat(C_WHITE.darkened(0.12), 0.55), Vector3(hx0 + 0.030 + i * 0.006, 0, 0.002), Vector3(0, 0, PI * 0.5))
	var cap := SphereMesh.new()
	cap.radius = 0.0105
	cap.height = 0.012
	K.add(core, cap, white, Vector3(hx0 + 0.086, 0, 0.002))
	K.add(core, K.cyl(0.0035, 0.0055, 0.012, 16), K.mat(Color(0.80, 0.80, 0.80), 0.6), Vector3(hx0 + 0.096, 0, 0.002), Vector3(0, 0, PI * 0.5))
	K.text(core, "ЗОНД α β γ", Vector3(0, 0.004, ht + 0.0001), 2.4, C_INK, true)
	K.text(core, "ЗАК-2000  БДЗБ-2", Vector3(0, -0.004, ht + 0.0001), 1.8, C_INK, false)
	var sn := Marker3D.new()
	sn.name = "Sensor"
	sn.position = Vector3(0, 0, -ht + 0.004)
	core.add_child(sn)
	var ce := Marker3D.new()
	ce.name = "CableEnd"
	ce.position = Vector3(hx0 + 0.102, 0, 0.002)
	core.add_child(ce)
	K.merge(core)
	return root

# ================================================================= probe clip on the case
## A stainless spring clip screwed to the case's left edge (-x), as Ludlum's detector clips hold a probe by its handle
## on the meter (research: (notes) "Case probe clip"). A base strap with two screws on the
## flat of the side wall, high up (above the survey pole sleeve's rails, which run to y = +12 mm), a short neck out to
## a C-shaped spring ring with flared lips, open away from the case. The ring's axis runs along the case (y); a probe
## snaps in by its handle, head toward the bottom end, window facing out, the case's face, back, keys, windows,
## shutter and socket left bare. Clip frame = the model frame.
const CLIP_Y := 0.031                    # ring / strap centre along the case
const CLIP_GAP := 0.0045                 # case side -> ring outside (the neck)
const CLIP_T := 0.0011                   # spring steel
const CLIP_W := 0.010                    # ring width along y
const CLIP_REST_R := 0.0115              # an empty ring springs in to this

## The clip's nodes under `root` (the meter's model root): {"node", "ring"}
func build_clip(root: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "ProbeClip"
	root.add_child(n)
	var steel := K.mat(Color(0.78, 0.79, 0.80), 0.28, 0.9)
	# the strap: a rounded plate on the side wall, two pan-head screws into the case
	var strap := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		var c := Vector2(0.0, 0.0085 if sin(a) >= 0.0 else -0.0085)
		strap.append(c + Vector2(cos(a), sin(a)) * 0.0036)        # stadium 7.2 x 24.2 mm (z x y)
	var sm := K.add(n, K.plate(strap, 0.0009, 0.0003), steel, Vector3(-W * 0.5 - 0.00035, CLIP_Y, 0.0))
	sm.rotation = Vector3(0.0, -PI * 0.5, 0.0)                    # plate x -> z, plate y -> y, thickness along x
	for sy in [-1.0, 1.0]:
		K.screw(n, "ClipScrew", Vector3(-W * 0.5 - 0.0008, CLIP_Y + 0.0085 * sy, 0.0), Vector3(0, 0, PI * 0.5), 0.0012, steel)
	var ring := Node3D.new()
	ring.name = "ClipRing"
	n.add_child(ring)
	var out := {"node": n, "ring": ring, "steel": steel, "r": -1.0, "arm": -1.0}
	fit_clip(out, CLIP_REST_R, 0.0)
	return out

## Opens the ring to a handle of radius r (0 = empty: springs to CLIP_REST_R) on a neck `extra` m longer than CLIP_GAP.
func fit_clip(d: Dictionary, r: float, extra: float) -> void:
	r = CLIP_REST_R if r <= 0.0 else r + 0.0003
	if absf(float(d["r"]) - r) < 1e-5 and absf(float(d["arm"]) - extra) < 1e-5:
		return
	d["r"] = r
	d["arm"] = extra
	var ring: Node3D = d["ring"]
	for c in ring.get_children():
		ring.remove_child(c)
		c.queue_free()
	var cx := clip_ring_x(r, extra)
	var ro := r + CLIP_T
	# the C: from the neck round the far side to two lips flared outward (open toward -x, 2 x 52° off the axis)
	var c_pts := PackedVector2Array()
	var a_end := deg_to_rad(128.0)
	var n := 28
	for k in n + 1:
		var a := -a_end + 2.0 * a_end * k / n
		c_pts.append(Vector2(cos(a), sin(a)) * ro)
	c_pts.append(Vector2(cos(a_end + 0.22), sin(a_end + 0.22)) * (ro + 0.0022))      # flared lip
	c_pts.append(Vector2(cos(a_end + 0.26), sin(a_end + 0.26)) * (ro + 0.0018))
	c_pts.append(Vector2(cos(a_end + 0.08), sin(a_end + 0.08)) * (r + 0.0002))
	for k in range(n, -1, -1):
		var a := -a_end + 2.0 * a_end * k / n
		c_pts.append(Vector2(cos(a), sin(a)) * r)
	c_pts.append(Vector2(cos(-a_end - 0.08), sin(-a_end - 0.08)) * (r + 0.0002))
	c_pts.append(Vector2(cos(-a_end - 0.26), sin(-a_end - 0.26)) * (ro + 0.0018))
	c_pts.append(Vector2(cos(-a_end - 0.22), sin(-a_end - 0.22)) * (ro + 0.0022))
	var neck := PackedVector2Array([Vector2(ro - 0.0006, -0.0028), Vector2(-W * 0.5 - 0.0008 - cx, -0.0028),
		Vector2(-W * 0.5 - 0.0008 - cx, 0.0028), Vector2(ro - 0.0006, 0.0028)])
	var shape := c_pts
	var merged := Geometry2D.merge_polygons(c_pts, neck)
	for p in merged:
		if not Geometry2D.is_polygon_clockwise(p) and p.size() > shape.size() - 1:
			shape = p
	var mi := K.add(ring, K.plate(shape, CLIP_W, 0.00035), d["steel"], Vector3(cx, CLIP_Y, 0.0))
	mi.rotation = Vector3(PI * 0.5, 0.0, 0.0)                     # plate (x, y) -> model (x, -z), width along y
	# a rolled bead along the neck where it leaves the strap
	var bead := K.add(ring, K.cyl(0.0012, 0.0012, 0.0056, 10), d["steel"], Vector3(-W * 0.5 - 0.0012, CLIP_Y, 0.0))
	bead.rotation = Vector3(PI * 0.5, 0.0, 0.0)

## The ring's centre x (model frame) for a handle of radius r on a neck `extra` m longer than CLIP_GAP.
static func clip_ring_x(r: float, extra := 0.0) -> float:
	return -W * 0.5 - CLIP_GAP - extra - r - CLIP_T
