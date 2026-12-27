extends RefCounted
# Exploranium GR-135 Plus (built live in the scratch viewer, copied here for the game) "The Identifier", modelled from the manual photos.
# Units: metres. x = width (102 mm), y = up (172 mm incl. handle), z = length (229 mm, +z = FRONT / detector end).
# Outline of a rounded rectangle as a closed CCW loop.
func outline(w: float, h: float, r_top: float, r_bot: float, seg := 10) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var hw := w * 0.5
	var hh := h * 0.5
	var corners := [
		[Vector2(hw - r_top, hh - r_top), r_top, 0.0],
		[Vector2(-hw + r_top, hh - r_top), r_top, PI * 0.5],
		[Vector2(-hw + r_bot, -hh + r_bot), r_bot, PI],
		[Vector2(hw - r_bot, -hh + r_bot), r_bot, PI * 1.5],
	]
	for c in corners:
		for i in seg + 1:
			var a: float = c[2] + PI * 0.5 * float(i) / seg
			pts.append(c[0] + Vector2(cos(a), sin(a)) * c[1])
	return pts

# z layers of a filleted slab, spaced by equal angle round each fillet so the shading is smooth
func _fillet_layers(d: float, f: float, steps := 7, mid := 0) -> Array:
	var out := []
	for i in steps + 1:              # back fillet: cap edge -> side
		var phi := PI * 0.5 * (1.0 - float(i) / steps)
		out.append([-d * 0.5 + f - f * sin(phi), f - f * cos(phi)])
	for i in range(1, mid):          # straight middle section (needed so the top chamfer has a shape)
		out.append([-d * 0.5 + f + (d - 2.0 * f) * float(i) / mid, 0.0])
	for i in steps + 1:              # front fillet: side -> cap edge
		var phi := PI * 0.5 * float(i) / steps
		out.append([d * 0.5 - f + f * sin(phi), f - f * cos(phi)])
	return out

# Rounded slab. back_bevel = how far the top edge drops at the back face (the Terra-P's sloped top).
# hole = a rectangle cut out of the back face.
func slab(w: float, h: float, d: float, r_top: float, r_bot: float, fillet: float, back_bevel := 0.0, hole := Rect2()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var layers := []
	for L in _fillet_layers(d, minf(fillet, d * 0.49), 7, 16 if back_bevel > 0.0 else 0):
		var z: float = L[0]
		var inset: float = L[1]
		var t := (z + d * 0.5) / d          # 0 = back, 1 = front
		var bev := 0.0
		if back_bevel > 0.0:
			# flat top for the front 11.5 mm (t > 0.56), then a straight chamfer down the back
			var u := clampf((0.56 - t) / 0.56, 0.0, 1.0)
			var b := 0.25                   # straight chamfer with soft blends
			var g := u * u / (2.0 * b) if u < b else u - b * 0.5
			bev = back_bevel * g / (1.0 - b * 0.5)
		var ring := outline(w - inset * 2.0, h - inset * 2.0 - bev, maxf(r_top - inset, 0.0008), maxf(r_bot - inset, 0.0008))
		var pts := PackedVector3Array()
		for p in ring:
			pts.append(Vector3(p.x, p.y - bev * 0.5, z))
		layers.append(pts)
	var nl := layers.size() - 1
	var n: int = layers[0].size()
	for li in nl:
		var a: PackedVector3Array = layers[li]
		var bb: PackedVector3Array = layers[li + 1]
		if absf(a[0].z - bb[0].z) < 1e-7 and a[0].distance_to(bb[0]) < 1e-7:
			continue
		for j in n:
			var k := (j + 1) % n
			st.add_vertex(a[j]); st.add_vertex(bb[j]); st.add_vertex(bb[k])
			st.add_vertex(a[j]); st.add_vertex(bb[k]); st.add_vertex(a[k])
	st.generate_normals()
	var mesh := st.commit()
	var cs := SurfaceTool.new()
	cs.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cap(cs, layers[nl], Rect2(), true)
	_cap(cs, layers[0], hole, false)
	return cs.commit(mesh)

func _cap(cs: SurfaceTool, ring: PackedVector3Array, hole: Rect2, front: bool) -> void:
	var z := ring[0].z
	var poly := PackedVector2Array()
	for p in ring:
		poly.append(Vector2(p.x, p.y))
	var pieces := []
	if hole.size == Vector2.ZERO:
		pieces.append(poly)
	else:
		var x0 := hole.position.x; var x1 := hole.end.x; var y0 := hole.position.y; var y1 := hole.end.y
		var big := 1.0
		for r in [Rect2(-big, -big, x0 + big, 2 * big), Rect2(x1, -big, big, 2 * big), Rect2(x0, y1, x1 - x0, big), Rect2(x0, -big, x1 - x0, y0 + big)]:
			var rp := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
			for part in Geometry2D.intersect_polygons(poly, rp):
				pieces.append(part)
	var nrm := Vector3.BACK if front else Vector3.FORWARD
	for part in pieces:
		var idx := Geometry2D.triangulate_polygon(part)
		var ccw := not Geometry2D.is_polygon_clockwise(part)
		var flip := ccw == front           # Godot front faces are clockwise
		for t in range(0, idx.size(), 3):
			var ids := [idx[t], idx[t + 2], idx[t + 1]] if flip else [idx[t], idx[t + 1], idx[t + 2]]
			for q in ids:
				cs.set_normal(nrm)
				cs.add_vertex(Vector3(part[q].x, part[q].y, z))

# Extrude any 2D polygon along z with rounded edges (vertices pushed in along their own normals).
func poly_slab(poly: PackedVector2Array, d: float, fillet: float) -> ArrayMesh:
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	var n := poly.size()
	var vn := PackedVector2Array()
	for i in n:
		var e0 := (poly[i] - poly[(i - 1 + n) % n]).normalized()
		var e1 := (poly[(i + 1) % n] - poly[i]).normalized()
		var n0 := Vector2(e0.y, -e0.x)
		var n1 := Vector2(e1.y, -e1.x)
		vn.append((n0 + n1).normalized() / maxf(0.35, (n0 + n1).normalized().dot(n0)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var layers := []
	for L in _fillet_layers(d, minf(fillet, d * 0.49), 5):
		var pts := PackedVector3Array()
		for i in n:
			var p: Vector2 = poly[i] - vn[i] * float(L[1])
			pts.append(Vector3(p.x, p.y, L[0]))
		layers.append(pts)
	for li in layers.size() - 1:
		var a: PackedVector3Array = layers[li]
		var b: PackedVector3Array = layers[li + 1]
		for j in n:
			var k := (j + 1) % n
			st.add_vertex(a[j]); st.add_vertex(b[j]); st.add_vertex(b[k])
			st.add_vertex(a[j]); st.add_vertex(b[k]); st.add_vertex(a[k])
	st.generate_normals()
	var mesh := st.commit()
	var cs := SurfaceTool.new()
	cs.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cap(cs, layers[layers.size() - 1], Rect2(), true)
	_cap(cs, layers[0], Rect2(), false)
	return cs.commit(mesh)

func mat(c: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func add(root: Node3D, mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	root.add_child(mi)
	return mi

func box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b

func cyl(r_top: float, r_bot: float, h: float, segs := 28) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	return c

# hairline rectangle outline (seams, frames). Centre (x, y) in metres, z plane.
func frame(root: Node3D, cx: float, cy: float, w: float, h: float, line: float, z: float, m: Material) -> void:
	add(root, box(Vector3(w, line, 0.0002)), m, Vector3(cx, cy + h * 0.5, z))
	add(root, box(Vector3(w, line, 0.0002)), m, Vector3(cx, cy - h * 0.5, z))
	add(root, box(Vector3(line, h, 0.0002)), m, Vector3(cx - w * 0.5, cy, z))
	add(root, box(Vector3(line, h, 0.0002)), m, Vector3(cx + w * 0.5, cy, z))

const L := 0.236          # overall length (z)
const WD := 0.118         # overall width (x), boot included
const HT := 0.172         # overall height (y), handle included
const BOOT := Color(0.98, 0.68, 0.05)

# y from mm above the base, z from mm forward of the rear end
func Y(mm: float) -> float:
	return mm * 0.001 - HT * 0.5
func Z(mm: float) -> float:
	return mm * 0.001 - L * 0.5

# rounded slab whose outline lies in the z-y plane (side profile), extruded across x
func side_slab(root: Node3D, pts_mm: Array, thick: float, x: float, m: Material, fillet := 0.0015) -> MeshInstance3D:
	var poly := PackedVector2Array()
	for p in pts_mm:
		poly.append(Vector2(Z(p[0]), Y(p[1])))
	var mi := add(root, poly_slab(poly, thick, fillet), m, Vector3(x, 0, 0), Vector3(0, -PI * 0.5, 0))
	# poly_slab builds in x-y; rotating -90 deg about y maps local x -> world z
	return mi

# flat text lying on the top panel, reading from the rear (top of the letters toward the front)
func top_txt(root: Node3D, s: String, x_mm: float, z_mm: float, y: float, h_mm: float, c: Color, bold := false, font := "Arial") -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font_size = 96
	l.pixel_size = h_mm * 0.001 / (96 * 0.72)
	l.modulate = c
	l.outline_size = 0
	l.double_sided = false
	l.shaded = false
	var f := SystemFont.new()
	f.font_names = PackedStringArray([font])
	f.font_weight = 800 if bold else 400
	l.font = f
	l.position = Vector3(x_mm * 0.001, y + 0.00006, Z(z_mm))
	l.rotation = Vector3(-PI * 0.5, PI, 0)
	root.add_child(l)
	return l

# flat polygon in the x-z plane at height y (points in mm: [x, z-from-rear])
func top_poly(root: Node3D, pts_mm: Array, y: float, thick: float, m: Material, fillet := 0.0006) -> MeshInstance3D:
	var poly := PackedVector2Array()
	for p in pts_mm:
		poly.append(Vector2(p[0] * 0.001, -Z(p[1])))
	return add(root, poly_slab(poly, thick, fillet), m, Vector3(0, y + thick * 0.5, 0), Vector3(-PI * 0.5, 0, 0))

const TOP_Y_MM := 117.0      # top surface of the black panel

# live = in the game: no viewer-only screen (main.gd puts a ScreenFace on LCDMount) and static parts merged
func build(live := false) -> Node3D:
	var root := Node3D.new()
	var alu := mat(Color(0.80, 0.81, 0.82), 0.40, 0.7)
	var boot := mat(BOOT, 0.62)
	var blk := mat(Color(0.05, 0.05, 0.055), 0.55)
	var rub := mat(Color(0.035, 0.035, 0.038), 0.85)
	# --- aluminium lower case: 218 x 92, from 5 mm up to 104 mm
	var body := add(root, slab(0.104, 0.225, 0.099, 0.006, 0.006, 0.002), alu, Vector3(0, Y(5.0 + 49.5), Z(118.0)), Vector3(PI * 0.5, 0, 0))
	body.name = "Body"
	# --- black ABS top panel (104 -> 117 mm)
	add(root, slab(0.107, 0.228, 0.013, 0.008, 0.008, 0.005), blk, Vector3(0, Y(104.0 + 6.5), Z(118.0)), Vector3(PI * 0.5, 0, 0))
	_boot(root, boot)
	_handle(root, rub)
	_label(root, live)
	_grille(root)
	_rear(root)
	if live:
		merge(root)
	return root

func _boot(parent: Node3D, boot: Material) -> void:
	# separate node so the boot can be pulled off (in game: E on it; in the viewer: B)
	var root := Node3D.new()
	root.name = "Boot"
	parent.add_child(root)
	add(root, slab(WD, L, 0.006, 0.010, 0.010, 0.0025), boot, Vector3(0, Y(3.0), 0), Vector3(PI * 0.5, 0, 0))
	# side walls: high at both ends (almost to the top panel), scooped low along the middle
	var prof := [[0, 0], [236, 0], [236, 95], [231, 98], [223, 95], [215, 74], [207, 52], [199, 45], [44, 45], [36, 52], [28, 74], [20, 95], [12, 98], [4, 97], [0, 94]]
	for sx in [-1.0, 1.0]:
		side_slab(root, prof, 0.006, sx * (WD * 0.5 - 0.003), boot)
	# front end wall: full width, dipping in the middle
	var fw := PackedVector2Array()
	for p in [[-59, 0], [59, 0], [59, 95], [53, 98], [46, 93], [36, 70], [-36, 70], [-46, 93], [-53, 98], [-59, 95]]:
		fw.append(Vector2(p[0] * 0.001, Y(p[1])))
	add(root, poly_slab(fw, 0.006, 0.0015), boot, Vector3(0, 0, L * 0.5 - 0.003))
	# rear end: an open frame round the battery door (bottom strip + corner posts)
	add(root, box(Vector3(WD, 0.016, 0.006)), boot, Vector3(0, Y(8.0), -L * 0.5 + 0.003))
	for sx in [-1.0, 1.0]:
		add(root, box(Vector3(0.008, 0.092, 0.006)), boot, Vector3(sx * (WD * 0.5 - 0.004), Y(46.0), -L * 0.5 + 0.003))

## Box colliders [size, centre] in the model's frame: the case, and the D-grip as its bar and two legs round the
## finger slot (z 36-106 mm, from the panel top at 117 up to 149 mm: the profile in _handle) - so a hand closes
## round the bar, not round one brick over the whole handle.
func colliders() -> Array:
	return [[Vector3(0.118, 0.117, 0.236), Vector3(0, Y(58.5), 0)],
		[Vector3(0.034, 0.027, 0.123), Vector3(0.004, Y(162.5), Z(79.5))],      # grip bar over the slot, y 149-176
		[Vector3(0.034, 0.032, 0.018), Vector3(0.004, Y(133.0), Z(27.0))],      # rear leg, z 18-36
		[Vector3(0.034, 0.032, 0.030), Vector3(0.004, Y(133.0), Z(121.0))]]     # front leg, z 106-136

func _handle(root: Node3D, rub: Material) -> void:
	# moulded rubber D-grip on the rear half: chunky rear leg, front leg behind the speaker,
	# grip bar over a finger slot, and a rounded nose that carries the joystick
	# side profile traced as smooth arcs: rounded rear-top, slanted front under the joystick nose,
	# and a finger slot with round top corners that flares into the panel at both legs
	var hp := []
	hp.append([18, 101])                               # rear foot (sunk into the panel so the rounded edge hides)
	_arc(hp, Vector2(35, 159), 17, 180, 90)            # rear-top corner
	_arc(hp, Vector2(128, 164), 13, 90, -15)           # nose, over the joystick
	hp.append([120, 101])                              # front foot
	hp.append([106, 101])
	hp.append([106, 125])                              # front leg, inner face
	_arc(hp, Vector2(94, 137), 12, 0, 90)              # slot, front-top
	_arc(hp, Vector2(48, 137), 12, 90, 180)            # slot, rear-top
	hp.append([36, 125])
	hp.append([36, 101])
	var poly := PackedVector2Array()
	for p in hp:
		poly.append(Vector2(Z(p[0]), Y(p[1])))
	add(root, round_slab(poly, 0.034, 0.011), rub, Vector3(0.004, 0, 0), Vector3(0, -PI * 0.5, 0)).name = "Handle"
	# joystick: rubber boot + knob, with the direction ring round it
	add(root, cyl(0.0085, 0.0095, 0.002), mat(Color(0.75, 0.75, 0.72), 0.5), Vector3(0.004, Y(176.4), Z(130.0)), Vector3(-0.18, 0, 0))
	add(root, cyl(0.0042, 0.0058, 0.010), rub, Vector3(0.004, Y(181.0), Z(130.6)), Vector3(-0.18, 0, 0))
	add(root, SphereMesh.new(), rub, Vector3(0.004, Y(186.0), Z(131.4)), Vector3.ZERO, Vector3.ONE * 0.0095)

# Extrude a 2D outline with properly rounded edges: every fillet layer is a true inward offset
# (round joins) of the outline, resampled to the same point count, so tight corners never fold.
func round_slab(poly: PackedVector2Array, d: float, fillet: float, n := 220) -> ArrayMesh:
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	var anchor := poly[0]
	var layers := []
	for L in _fillet_layers(d, minf(fillet, d * 0.49), 7):
		var ring := poly
		if L[1] > 1e-6:
			var best := PackedVector2Array()
			for o in Geometry2D.offset_polygon(poly, -float(L[1]), Geometry2D.JOIN_ROUND):
				if o.size() > best.size():
					best = o
			ring = best
		if Geometry2D.is_polygon_clockwise(ring):
			ring.reverse()
		# start at the point nearest the anchor, then resample evenly by length
		var k0 := 0
		for i in ring.size():
			if ring[i].distance_to(anchor) < ring[k0].distance_to(anchor):
				k0 = i
		var rot := PackedVector2Array()
		for i in ring.size():
			rot.append(ring[(k0 + i) % ring.size()])
		var total := 0.0
		for i in rot.size():
			total += rot[i].distance_to(rot[(i + 1) % rot.size()])
		var out := PackedVector3Array()
		var seg := 0
		var acc := 0.0
		for j in n:
			var target := total * j / n
			while acc + rot[seg].distance_to(rot[(seg + 1) % rot.size()]) < target and seg < rot.size() - 1:
				acc += rot[seg].distance_to(rot[(seg + 1) % rot.size()])
				seg += 1
			var a := rot[seg]
			var b := rot[(seg + 1) % rot.size()]
			var sl := a.distance_to(b)
			var p := a.lerp(b, clampf((target - acc) / maxf(sl, 1e-9), 0.0, 1.0))
			out.append(Vector3(p.x, p.y, L[0]))
		layers.append(out)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for li in layers.size() - 1:
		var a: PackedVector3Array = layers[li]
		var b: PackedVector3Array = layers[li + 1]
		if a[0].distance_to(b[0]) < 1e-7:
			continue
		for j in n:
			var k := (j + 1) % n
			st.add_vertex(a[j]); st.add_vertex(b[j]); st.add_vertex(b[k])
			st.add_vertex(a[j]); st.add_vertex(b[k]); st.add_vertex(a[k])
	st.generate_normals()
	var mesh := st.commit()
	var cs := SurfaceTool.new()
	cs.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cap(cs, layers[layers.size() - 1], Rect2(), true)
	_cap(cs, layers[0], Rect2(), false)
	return cs.commit(mesh)

# append an arc (centre and radius in mm, angles in degrees, in the z-y side plane) to a point list
func _arc(pts: Array, c: Vector2, r: float, a0: float, a1: float, steps := 8) -> void:
	for i in steps + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / steps))
		pts.append([c.x + cos(a) * r, c.y + sin(a) * r])

func _label(root: Node3D, live := false) -> void:
	var y := Y(TOP_Y_MM)
	var cream := mat(Color(0.93, 0.92, 0.86), 0.5)
	# cream label: 84 mm wide, from just in front of the speaker to the front edge
	var lab := outline(0.094, 0.093, 0.007, 0.007, 6)
	var pts := []
	for p in lab:
		pts.append([p.x * 1000.0, 180.0 + p.y * 1000.0])
	top_poly(root, pts, y, 0.0008, cream)
	# LCD: dark rounded bezel, then the glass with the yellow-green backlight (BACKLITE on)
	var bez := []
	for p in outline(0.068, 0.058, 0.004, 0.004, 5):
		bez.append([p.x * 1000.0, 175.0 + p.y * 1000.0])
	top_poly(root, bez, y + 0.0008, 0.0005, mat(Color(0.10, 0.10, 0.11), 0.6), 0.0002)
	if live:
		var mount := Node3D.new()
		mount.name = "LCDMount"
		mount.position = Vector3(0, y + 0.00135, Z(175.0))
		mount.rotation = Vector3(-PI * 0.5, PI, 0)
		root.add_child(mount)
	else:
		# the live screen: a SubViewport drawn by gr_screen.gd, shown on a quad under the glass
		var vp := SubViewport.new()
		vp.size = Vector2i(360, 300)
		vp.transparent_bg = false
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		root.add_child(vp)
		var face: Control = load("res://gr_screen.gd").new()
		face.size = Vector2(360, 300)
		vp.add_child(face)
		var hist := []
		for i in 126:          # demo trace: a source swept past a few seconds ago
			hist.append(129.0 + 520.0 * exp(-pow((i - 22.0) / 5.0, 2.0)) + 60.0 * exp(-pow((i - 40.0) / 12.0, 2.0)) + randf() * 25.0)
		face.set_data({"cps": "129", "vs": "1K", "vmax": 1000.0, "hist": hist, "dose": "9.6", "dunit": "uR/h", "bar": 0.05, "limit": "2000.0"})
		var lcd := StandardMaterial3D.new()
		lcd.albedo_texture = vp.get_texture()
		lcd.roughness = 0.7
		lcd.metallic_specular = 0.15
		lcd.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED          # screen text takes no light or glare (the designer)
		lcd.emission_enabled = true          # yellow-green backlight
		lcd.emission_texture = vp.get_texture()
		lcd.emission = Color(1, 1, 1)
		lcd.emission_energy_multiplier = 0.16
		var q := QuadMesh.new()
		q.size = Vector2(0.060, 0.050)
		var scr := add(root, q, lcd, Vector3(0, y + 0.00135, Z(175.0)), Vector3(-PI * 0.5, PI, 0))
		scr.name = "LCD"
	var ink := Color(0.08, 0.08, 0.10)
	top_txt(root, "GR-135 Plus", -15.0, 219.5, y + 0.0008, 4.0, ink, true)
	top_txt(root, "THE IDENTIFIER", 0.0, 211.5, y + 0.0008, 6.0, ink, true)
	top_txt(root, "SAIC", -22.0, 138.5, y + 0.0008, 5.0, Color(0.10, 0.35, 0.75), true, "Arial Black")
	top_txt(root, "Exploranium", 8.0, 138.5, y + 0.0008, 4.0, ink)

func _grille(root: Node3D) -> void:
	var y := Y(TOP_Y_MM)
	var c := Vector3(-0.028, y, Z(123.0))
	add(root, cyl(0.0090, 0.0090, 0.0008, 40), mat(Color(0.25, 0.25, 0.26), 0.6), c + Vector3(0, 0.0004, 0))
	var mesh := mat(Color(0.72, 0.72, 0.74), 0.35, 0.8)
	add(root, cyl(0.0083, 0.0083, 0.0006, 40), mesh, c + Vector3(0, 0.0009, 0))
	var hole := mat(Color(0.03, 0.03, 0.03), 0.9)
	var dot := cyl(0.00065, 0.00065, 0.0002, 8)
	for i in range(-7, 8):
		for j in range(-7, 8):
			var p := Vector2(i * 0.0015 + (0.00075 if j % 2 != 0 else 0.0), j * 0.0013)
			if p.length() < 0.0076:
				add(root, dot, hole, c + Vector3(p.x, 0.0013, p.y))

# rear end: grey gasketed battery door (1/4-turn slotted fastener) and the I/O column beside it
func _rear(root: Node3D) -> void:
	var rz := Z(5.5) - 0.0004
	var door := mat(Color(0.70, 0.70, 0.68), 0.55)
	var dk := mat(Color(0.06, 0.06, 0.06), 0.7)
	var ni := mat(Color(0.75, 0.74, 0.70), 0.3, 0.9)
	var face := Vector3(PI * 0.5, 0, 0)
	add(root, slab(0.074, 0.080, 0.0022, 0.004, 0.004, 0.0008), door, Vector3(0.010, Y(56.0), rz - 0.0011))
	# quarter-turn fastener with its screwdriver slot
	add(root, cyl(0.0065, 0.0065, 0.0016, 28), ni, Vector3(0.010, Y(56.0), rz - 0.0028), face)
	add(root, box(Vector3(0.0085, 0.0011, 0.0006)), dk, Vector3(0.010, Y(56.0), rz - 0.0036), Vector3(0, 0, 0.5))
	# I/O column: COM jack, A/M switch slot, 12 VDC jack; audio jack with a rubber cap at the bottom
	var cx := -0.037
	for j in [[84.0, "COM"], [52.0, "12VDC"]]:
		add(root, cyl(0.0042, 0.0042, 0.0015, 24), ni, Vector3(cx, Y(j[0]), rz - 0.0007), face)
		add(root, cyl(0.0024, 0.0024, 0.0004, 20), dk, Vector3(cx, Y(j[0]), rz - 0.0015), face)
		var t := Label3D.new()
		t.text = j[1]
		t.font_size = 64
		t.pixel_size = 0.0028 / (64 * 0.72)
		t.modulate = Color(0.1, 0.1, 0.1)
		t.shaded = false
		t.double_sided = false
		t.position = Vector3(cx, Y(j[0] - 9.0), rz - 0.0002)
		t.rotation = Vector3(0, PI, 0)
		root.add_child(t)
	add(root, box(Vector3(0.0035, 0.010, 0.0008)), dk, Vector3(cx, Y(68.0), rz - 0.0003))
	add(root, cyl(0.0052, 0.0052, 0.0040, 24), mat(Color(0.05, 0.05, 0.05), 0.85), Vector3(cx, Y(22.0), rz - 0.0020), face)

func merge(n: Node3D) -> void:
	var groups := {}
	var drop := []
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override and String(c.name).begins_with("@"):
			var mi := c as MeshInstance3D
			var m := mi.material_override
			if not groups.has(m):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[m] = st
			var st2: SurfaceTool = groups[m]
			for s in mi.mesh.get_surface_count():
				st2.append_from(mi.mesh, s, mi.transform)
			drop.append(mi)
		elif c is Node3D and not (c is MeshInstance3D) and not (c is Label3D):
			merge(c)
	for mi in drop:
		n.remove_child(mi)
		mi.free()
	for m in groups:
		var out := MeshInstance3D.new()
		out.mesh = (groups[m] as SurfaceTool).commit()
		out.material_override = m
		n.add_child(out)
