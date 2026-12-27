extends RefCounted
## Shared geometry for the meters3 models (Gamma-Scout, Ludlum 26-1, GR-130): hollow moulded shells (a filleted
## floor + straight walls with a rim, so a case half taken off is open inside, not a solid block), rounded slabs
## (gr135_model.gd's round_slab), labels and simple parts. Units: metres unless a name says mm.

var G = preload("res://gr135_model.gd").new()          # round_slab / poly_slab / add / cyl / box / mat
var _fonts := {}

var _mats := {}
## one material per colour / roughness / metal (so merge() folds every part of that finish into one draw)
func mat(c: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [c.to_html(), rough, metal]
	if not _mats.has(key):
		_mats[key] = G.mat(c, rough, metal)
	return _mats[key]

func add(root: Node3D, mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	return G.add(root, mesh, m, pos, rot, scl)

func box(sz: Vector3) -> BoxMesh:
	return G.box(sz)

func cyl(r_top: float, r_bot: float, h: float, segs := 24) -> CylinderMesh:
	return G.cyl(r_top, r_bot, h, segs)

## Outline points (mm) -> metres
func mm_poly(pts: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for v in pts:
		p.append(Vector2(float(v[0]), float(v[1])) * 0.001)
	return p

## Ring of the same point count as `poly`, moved inward by d (vertex normals, mitre-limited)
func inset(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var n := poly.size()
	var ccw := not Geometry2D.is_polygon_clockwise(poly)
	var out := PackedVector2Array()
	for i in n:
		var e0 := (poly[i] - poly[(i - 1 + n) % n]).normalized()
		var e1 := (poly[(i + 1) % n] - poly[i]).normalized()
		var n0 := Vector2(e0.y, -e0.x)
		var n1 := Vector2(e1.y, -e1.x)
		if not ccw:
			n0 = -n0
			n1 = -n1
		var vn := (n0 + n1).normalized()
		out.append(poly[i] - vn * d / maxf(0.5, vn.dot(n0)))
	return out

## Hollow case half: floor slab (filleted outside) of thickness `floor_t` from z=0 outward to -sign... Built in local z:
## the outside face at z = 0 (facing -z), walls rising to z = depth (the parting line), open toward +z.
## wall = wall thickness. Returns one ArrayMesh.
func tray(poly: PackedVector2Array, depth: float, wall: float, floor_t: float, fillet: float, n_pts := 64) -> ArrayMesh:
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	var slab: ArrayMesh = G.round_slab(poly, floor_t + fillet, fillet, n_pts)
	# round_slab is centred on z: shift so its outer face sits at z = 0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in slab.get_surface_count():
		st.append_from(slab, s, Transform3D(Basis.IDENTITY, Vector3(0, 0, (floor_t + fillet) * 0.5)))
	var z0 := floor_t + fillet * 0.5
	var inner := inset(poly, wall)
	var n := poly.size()
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	walls.set_smooth_group(0)
	for i in n:
		var k := (i + 1) % n
		var a := poly[i]
		var b := poly[k]
		var ai := inner[i]
		var bi := inner[k]
		# outer wall (faces out)
		_q(walls, Vector3(a.x, a.y, z0 - 0.0005), Vector3(b.x, b.y, z0 - 0.0005), Vector3(b.x, b.y, depth), Vector3(a.x, a.y, depth))
		# rim
		_q(walls, Vector3(a.x, a.y, depth), Vector3(b.x, b.y, depth), Vector3(bi.x, bi.y, depth), Vector3(ai.x, ai.y, depth))
		# inner wall (faces in)
		_q(walls, Vector3(ai.x, ai.y, depth), Vector3(bi.x, bi.y, depth), Vector3(bi.x, bi.y, z0), Vector3(ai.x, ai.y, z0))
	walls.generate_normals()
	var wm := walls.commit()
	for s in wm.get_surface_count():
		st.append_from(wm, s, Transform3D.IDENTITY)
	return st.commit()

func _q(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)
	st.add_vertex(a); st.add_vertex(d); st.add_vertex(c)

## Flat filled polygon (both sides) at z
func plate(poly: PackedVector2Array, thick: float, fillet := 0.0003) -> ArrayMesh:
	return G.poly_slab(poly, thick, fillet)

## Flat text in a node's x-y plane, reading along +x, facing +z
func text(parent: Node3D, s: String, pos: Vector3, h_mm: float, c: Color, bold := false, rot := Vector3.ZERO, font := "Arial") -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font_size = 64
	l.pixel_size = h_mm * 0.001 / (64 * 0.72)
	l.modulate = c
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	var key := font + ("b" if bold else "")
	if not _fonts.has(key):
		var f := SystemFont.new()
		f.font_names = PackedStringArray([font, "Arial", "Liberation Sans", "DejaVu Sans"])
		f.font_weight = 800 if bold else 400
		_fonts[key] = f
	l.font = _fonts[key]
	l.position = pos
	l.rotation = rot
	parent.add_child(l)
	return l

## Phillips pan-head screw node (head along local +y, as screwdriver.gd expects: +y = out of the head)
func screw(parent: Node3D, nm: String, pos: Vector3, rot: Vector3, r := 0.0016, m: Material = null) -> Node3D:
	var sn := Node3D.new()
	sn.name = nm
	sn.position = pos
	sn.rotation = rot
	parent.add_child(sn)
	var steel: Material = m if m else mat(Color(0.72, 0.72, 0.74), 0.35, 0.85)
	add(sn, cyl(r * 0.85, r, r * 0.9, 16), steel, Vector3(0, r * 0.45, 0))
	var dk := mat(Color(0.12, 0.12, 0.13), 0.6)
	add(sn, box(Vector3(r * 1.3, 0.0003, r * 0.3)), dk, Vector3(0, r * 0.92, 0))
	add(sn, box(Vector3(r * 0.3, 0.0003, r * 1.3)), dk, Vector3(0, r * 0.92, 0))
	add(sn, cyl(r * 0.45, r * 0.45, 0.004, 8), steel, Vector3(0, -0.002, 0))     # shank (inside the case)
	return sn

## Remember rest poses (screwdriver / viewer convention)
func rest(root: Node3D, names: Array) -> void:
	for nm in names:
		var nd := root.find_child(nm, true, false) as Node3D
		if nd:
			nd.set_meta("rest_pos", nd.position)
			nd.set_meta("rest_rot", nd.rotation)

## Merge plain static meshes under n by material (Label3Ds and named nodes are left alone, named Node3Ds are merged
## inside). Every surface is reduced to position + normal so primitive meshes and SurfaceTool meshes (different
## vertex formats) can share one surface.
func merge(n: Node3D) -> void:
	var groups := {}
	var drop := []
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override and String(c.name).begins_with("@") and (c as MeshInstance3D).visible:
			var mi := c as MeshInstance3D
			var key := mi.material_override
			if not groups.has(key):
				groups[key] = [PackedVector3Array(), PackedVector3Array()]
			var g: Array = groups[key]
			var xf := mi.transform
			var nb := xf.basis.inverse().transposed()
			for s in mi.mesh.get_surface_count():
				if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
					continue
				var a := mi.mesh.surface_get_arrays(s)
				var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var ns = a[Mesh.ARRAY_NORMAL]
				var idx = a[Mesh.ARRAY_INDEX]
				var order := PackedInt32Array()
				if idx != null and (idx as PackedInt32Array).size() > 0:
					order = idx
				else:
					order.resize(vs.size())
					for i in vs.size():
						order[i] = i
				var pv: PackedVector3Array = g[0]          # packed arrays are values: append to a local, store it back
				var pn: PackedVector3Array = g[1]
				var nn: PackedVector3Array = ns if ns != null else PackedVector3Array()
				for i in order:
					pv.append(xf * vs[i])
					pn.append((nb * (nn[i] if nn.size() > i else Vector3.UP)).normalized())
				g[0] = pv
				g[1] = pn
			drop.append(mi)
		elif c is Node3D and not (c is MeshInstance3D) and not (c is Label3D):
			merge(c)
	for mi in drop:
		n.remove_child(mi)
		mi.free()
	for key in groups:
		var g: Array = groups[key]
		if (g[0] as PackedVector3Array).is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = g[0]
		arr[Mesh.ARRAY_NORMAL] = g[1]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var out := MeshInstance3D.new()
		out.mesh = am
		out.material_override = key
		n.add_child(out)

## Round perforated screen (stainless, hex holes) as one textured disc quad (alpha-scissored round edge): one draw,
## two triangles, instead of hundreds of hole meshes. r = radius (m), pitch / hole in mm.
func perforated_disc(parent: Node3D, r: float, pitch_mm: float, hole_mm: float, pos: Vector3, rot: Vector3, steel: Color, dark: Color) -> MeshInstance3D:
	var S := 256
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var mm_px := float(S) / (r * 2000.0)
	for y in S:
		for x in S:
			var p := Vector2(x + 0.5 - S * 0.5, y + 0.5 - S * 0.5) / mm_px            # mm from the centre
			if p.length() > r * 1000.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var row := roundi(p.y / (pitch_mm * 0.866))
			var cx := (p.x - (pitch_mm * 0.5 if row % 2 != 0 else 0.0)) / pitch_mm
			var d := Vector2((cx - round(cx)) * pitch_mm, p.y - row * pitch_mm * 0.866)
			img.set_pixel(x, y, dark if d.length() < hole_mm * 0.5 else steel)
	var tex := ImageTexture.create_from_image(img)
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = tex
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mt.alpha_scissor_threshold = 0.5
	mt.metallic = 0.8
	mt.roughness = 0.35
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(r * 2.0, r * 2.0)
	var mi := add(parent, q, mt, pos, rot)
	mi.name = "ScreenMesh"
	return mi
