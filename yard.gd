extends RefCounted
# Skeeter's back yard: three turf lanes running up to the barn, between a cornfield and the old truck.

const EDGE := 4.2          # where the ranch fence stands


static func planks(col: Color, board := 0.16, flat_way := 0.0, worn := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://planks.gdshader")
	m.set_shader_parameter("base", col)
	m.set_shader_parameter("board", board)
	m.set_shader_parameter("flat_way", flat_way)
	m.set_shader_parameter("worn", worn)
	return m


static func build(g: Node3D) -> void:
	var st: Dictionary = g.ST
	_sky(g, st)
	_lights(g, st)
	_barn(g, st)
	_fences(g, st)
	_string_lights(g, st)
	_porch(g, st)
	_corn(g, st)
	_grass(g, st)
	_truck(g, Vector3(6.9, 0, -4.6), 0.35)
	_big_tree(g, Vector3(9.2, 0, -12.5), 1.25, 3)
	_big_tree(g, Vector3(-9.8, 0, 9.5), 1.1, 8)
	_big_tree(g, Vector3(13.5, 0, 2.0), 1.4, 5)
	_windmill(g, Vector3(12.5, 0, -24.0), st)
	_silo(g, Vector3(-7.6, 0, -23.5), st)
	_hay(g, st)
	_arcade_shed(g, st)
	_sunflowers(g)
	_chickens(g)
	_motes(g, st)
	g._ball_rack(2.8, 2.35)


static func _part(g: Node3D, mesh: Mesh, mat: Material, at: Vector3, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.rotation = rot
	(parent if parent != null else g).add_child(m)
	return m


static func _cyl(top: float, bottom: float, h: float, sides := 24) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


static func _ball(r: float, h := -1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 if h < 0.0 else h
	s.radial_segments = 24
	s.rings = 12
	return s


static func _beam(g: Node3D, a: Vector3, b: Vector3, w: float, d: float, mat: Material, parent: Node3D = null) -> void:
	# a board from a to b, flat side facing z
	var m: MeshInstance3D = g._round((a + b) * 0.5, Vector3(a.distance_to(b), w, d), minf(w, d) * 0.2, mat, parent)
	var x := (b - a).normalized()
	var z := Vector3(0, 0, 1) if absf(x.z) < 0.7 else Vector3(1, 0, 0)
	var y := z.cross(x).normalized()
	m.basis = Basis(x, y, x.cross(y))


# ---------------------------------------------------------------- sky, ground, light

static func _sky(g: Node3D, st: Dictionary) -> void:
	var sp := SphereMesh.new()
	sp.radius = 95.0
	sp.height = 190.0
	var dm := ShaderMaterial.new()
	dm.shader = load("res://yard_sky.gdshader")
	var k := {"sky_top": st["sky"][0], "sky_mid": st["sky"][1], "sky_low": st["sky"][2], "hill": st["sky"][3], "sun_col": st["sky"][4], "stars": st["stars"], "cloud": st["cloud"], "field": st["field"]}
	for q in k:
		dm.set_shader_parameter(q, k[q])
	var dome := _part(g, sp, dm, Vector3(0, -1.0, -8))
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pl := PlaneMesh.new()
	pl.size = Vector2(190, 190)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://ground.gdshader")
	gm.set_shader_parameter("field", st["field"])
	gm.set_shader_parameter("dirt", (st["wood"] as Color).lerp(Color(0.62, 0.45, 0.28), 0.4))
	var ground := _part(g, pl, gm, Vector3(0, -0.1, -8))
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.zen_far.append_array([dome, ground])


static func _spot(g: Node3D, from: Vector3, to: Vector3, reach: float, ang: float, e: float, col: Color, shadow := false) -> void:
	var s := SpotLight3D.new()
	s.look_at_from_position(from, to)
	s.spot_range = reach
	s.spot_angle = ang
	s.light_energy = e
	s.light_color = col
	s.light_specular = 0.15
	s.light_size = 0.3
	s.shadow_enabled = shadow
	s.shadow_blur = 2.0
	g.add_child(s)


static func _omni(g: Node3D, at: Vector3, reach: float, e: float, col: Color) -> void:
	var o := OmniLight3D.new()
	o.position = at
	o.omni_range = reach
	o.light_energy = e
	o.light_color = col
	o.light_specular = 0.1
	g.add_child(o)


static func _lights(g: Node3D, st: Dictionary) -> void:
	# one sun or moon for everything, so the whole yard throws its shadows the same way
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -34, 0)
	sun.light_energy = st["sun"]
	sun.light_color = st["sun_col"]
	sun.light_specular = 0.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.3
	sun.shadow_opacity = 0.95
	sun.directional_shadow_max_distance = 42.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	g.add_child(sun)
	var warm := Color(1.0, 0.93, 0.84)
	# the bowler: a shadowed key, a rim from the lane side and a soft face fill; then the pins
	_spot(g, Vector3(1.4, 3.9, 4.8), Vector3(-0.5, 0.7, 1.6), 10.0, 44.0, 0.9, warm, true)
	_spot(g, Vector3(-2.0, 2.6, -2.8), Vector3(-0.5, 1.0, 1.8), 9.0, 32.0, 1.2, (st["sun_col"] as Color).lerp(Color(1, 1, 1), 0.3))
	_spot(g, Vector3(0.9, 2.2, -3.0), Vector3(-0.5, 1.1, 1.8), 9.0, 30.0, 1.3, warm)
	_spot(g, Vector3(0, 2.4, -16.6), Vector3(0, 0, -18.8), 7.0, 32.0, 0.8, warm, true)
	for i in range(-g.N_SIDE, g.N_SIDE + 1):
		_omni(g, Vector3(i * g.PITCH, 0.62, -18.2), 2.6, 0.5, Color(1.0, 0.85, 0.62))


# ---------------------------------------------------------------- the barn

static func _barn(g: Node3D, st: Dictionary) -> void:
	var z0: float = g.DECK_END + 1.0
	var red := planks(st["barn"], 0.24, 0.0, 0.32)
	var trim: StandardMaterial3D = g._mat(st["trim"], 0.9)
	var roof := planks(st["roof"], 0.32, 0.0, 0.0)
	var dark: StandardMaterial3D = g._mat(Color(0.05, 0.03, 0.02), 1.0)
	var w := 5.0
	# the front wall is one outline standing over the lanes; built along x and turned to face them
	var holder := Node3D.new()
	holder.position = Vector3(0, 0, z0)
	holder.rotation.y = PI * 0.5
	g.add_child(holder)
	var prof := PackedVector2Array([Vector2(-w, 0.72), Vector2(-w, 4.7), Vector2(-w * 0.72, 6.7), Vector2(0, 8.1), Vector2(w * 0.72, 6.7), Vector2(w, 4.7), Vector2(w, 0.72)])
	g._extrude(prof, -0.07, 0.07, red, holder)
	for sd in [-1.0, 1.0]:
		var inner: float = g.HALL_W - 0.95
		g._round(Vector3(sd * (w + inner) * 0.5, 0.36, z0), Vector3(w - inner, 0.74, 0.14), 0.02, red)
		# side walls and the two slopes of the roof, hanging out over the front
		g._round(Vector3(sd * w, 2.35, z0 - 4.5), Vector3(0.14, 4.7, 9.0), 0.03, red)
		for q in [[Vector2(w + 0.28, 4.35), Vector2(w * 0.72, 6.82)], [Vector2(w * 0.72, 6.82), Vector2(0.0, 8.26)]]:
			var a := Vector3(sd * q[0].x, q[0].y, 0)
			var b := Vector3(sd * q[1].x, q[1].y, 0)
			var slab: MeshInstance3D = g._round((a + b) * 0.5 + Vector3(0, 0, z0 - 4.2), Vector3(a.distance_to(b) + 0.1, 0.13, 9.4), 0.04, roof)
			slab.rotation.z = atan2(b.y - a.y, b.x - a.x)
			_beam(g, a + Vector3(0, -0.12, z0 + 0.44), b + Vector3(0, -0.12, z0 + 0.44), 0.2, 0.08, trim)
		# white corner boards
		g._round(Vector3(sd * (w - 0.1), 2.35, z0 + 0.1), Vector3(0.2, 4.7, 0.07), 0.02, trim)
	# open doorway trim, and white cross-braced panels above each lane
	var fz := z0 + 0.1
	g._round(Vector3(0, 0.8, fz), Vector3(w * 2.0, 0.17, 0.08), 0.02, trim)
	g._round(Vector3(0, 2.42, fz), Vector3(w * 2.0, 0.14, 0.08), 0.02, trim)
	g._round(Vector3(0, 4.45, fz), Vector3(w * 2.0, 0.16, 0.08), 0.02, trim)
	for i in range(-g.N_SIDE, g.N_SIDE + 1):
		var x: float = i * g.PITCH
		for sd in [-1.0, 1.0]:
			_beam(g, Vector3(x - sd * 0.84, 0.88, fz - 0.01), Vector3(x + sd * 0.84, 2.36, fz - 0.01), 0.12, 0.05, trim)
		# the lane number on a cut log
		_part(g, _cyl(0.3, 0.3, 0.09, 32), planks(st["wood"], 3.0), Vector3(x, 1.62, fz + 0.04), Vector3(PI * 0.5, 0, 0))
		_part(g, _cyl(0.26, 0.26, 0.1, 32), g._mat((st["wood"] as Color).lightened(0.42), 0.9), Vector3(x, 1.62, fz + 0.045), Vector3(PI * 0.5, 0, 0))
		var num := Label3D.new()
		num.text = str(i + g.N_SIDE + 1)
		num.font = g.font_neon
		num.font_size = 128
		num.pixel_size = 0.0029
		num.modulate = Color(0.3, 0.14, 0.07)
		num.outline_size = 0
		num.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		num.position = Vector3(x, 1.62, fz + 0.105)
		g.add_child(num)
		# rough posts and a warm glowing string round every pin deck
		var hw: float = g.LANE_W * 0.5 + 0.09
		var ap: Array = []
		for q in 13:
			var t := PI * q / 12.0
			ap.append(Vector3(x + cos(t) * hw, 0.7 - sin(t) * 0.1, z0 + 0.2))
		g._tube(ap, 0.012, dark)
		for q in range(1, 12):
			_part(g, _ball(0.032), g._glow(Color(1.0, 0.76, 0.4), 1.0 + float(st["lamp"]) * 0.4), (ap[q] as Vector3) + Vector3(0, -0.035, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(-g.N_SIDE - 1, g.N_SIDE + 1):
		g._round(Vector3((i + 0.5) * g.PITCH, 0.5, z0 + 0.12), Vector3(0.15, 0.7, 0.12), 0.03, trim)
	# the hay loft: a white-framed door with a cross on it, a hoist beam, two little lights
	g._round(Vector3(0, 5.62, z0 + 0.09), Vector3(1.7, 1.6, 0.05), 0.02, planks((st["barn"] as Color).darkened(0.25), 0.2, 0.0, 0.2))
	for q in [[Vector3(-0.85, 4.85, 0), Vector3(-0.85, 6.4, 0)], [Vector3(0.85, 4.85, 0), Vector3(0.85, 6.4, 0)], [Vector3(-0.92, 6.4, 0), Vector3(0.92, 6.4, 0)], [Vector3(-0.92, 4.85, 0), Vector3(0.92, 4.85, 0)], [Vector3(-0.8, 4.9, 0), Vector3(0.8, 6.35, 0)], [Vector3(0.8, 4.9, 0), Vector3(-0.8, 6.35, 0)]]:
		_beam(g, q[0] + Vector3(0, 0, z0 + 0.14), q[1] + Vector3(0, 0, z0 + 0.14), 0.13, 0.05, trim)
	g._round(Vector3(0, 7.15, z0 + 0.7), Vector3(0.18, 0.2, 1.6), 0.03, planks(st["wood"], 0.4))
	g._build_sign(Vector3(0, 3.42, z0 + 0.2))
	for sd in [-1.0, 1.0]:
		# gooseneck lamps leaning over the sign
		var neck: Array = []
		for i in 9:
			var t := i / 8.0
			neck.append(Vector3(sd * 2.0, 4.5 + sin(t * PI) * 0.26, z0 + 0.1 + t * 0.75))
		g._tube(neck, 0.022, g._mat(Color(0.12, 0.1, 0.09), 0.7))
		_part(g, _cyl(0.05, 0.2, 0.17), g._mat(Color(0.14, 0.32, 0.22), 0.7), Vector3(sd * 2.0, 4.44, z0 + 0.86))
		_part(g, _ball(0.075), g._glow(Color(1.0, 0.85, 0.55), 1.2 + float(st["lamp"]) * 0.6), Vector3(sd * 2.0, 4.36, z0 + 0.86))
		_spot(g, Vector3(sd * 2.0, 4.34, z0 + 0.95), Vector3(sd * 1.4, 3.2, z0 + 0.1), 3.5, 62.0, 0.5 + float(st["lamp"]) * 0.6, Color(1.0, 0.84, 0.6))
	# inside: dark, with a warm lamp far at the back
	g._box(Vector3(0, 2.0, z0 - 2.0), Vector3(w * 2.0, 4.0, 0.1), dark, false)


# ---------------------------------------------------------------- the yard's edges

static func _fences(g: Node3D, st: Dictionary) -> void:
	var wood := planks(st["wood"], 0.5, 1.0, 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for sd in [-1.0, 1.0]:
		var last := []
		for i in 11:
			var z := 6.9 - i * 2.4
			var x: float = sd * (EDGE + rng.randf_range(-0.03, 0.03))
			var h := rng.randf_range(1.12, 1.24)
			var p := _part(g, _cyl(0.085, 0.1, h, 14), wood, Vector3(x, h * 0.5 - 0.06, z), Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03)))
			p.scale.y = 1.0
			_part(g, _ball(0.088, 0.08), wood, Vector3(x, h - 0.06, z))
			var ys := [0.42 + rng.randf_range(-0.04, 0.04), 0.82 + rng.randf_range(-0.04, 0.04)]
			if i > 0:
				for q in 2:
					g._tube([Vector3(last[0], last[2][q], last[1] + 0.1), Vector3((last[0] + x) * 0.5, (float(last[2][q]) + ys[q]) * 0.5 - 0.015, (last[1] + z) * 0.5), Vector3(x, ys[q], z - 0.1)], 0.052, wood)
			last = [x, z, ys]
		# billboards along the fence: they cycle through the pictures, like in any league
		for z in ([-3.0, -8.4, -13.8] if sd < 0.0 else [-1.4, -6.8, -12.2]):
			for q in [-0.62, 0.62]:
				_part(g, _cyl(0.07, 0.08, 3.3, 12), wood, Vector3(sd * (EDGE - 0.02), 1.6, z + q))
			g._round(Vector3(sd * (EDGE - 0.1), 2.1, z), Vector3(0.07, 2.2, 1.72), 0.02, planks(st["wood"], 0.2, 1.0, 0.3))
			var fr: Node3D = g._make_frame(Vector2(1.45, 1.93), g._all_pictures(), 9.0, z * -0.7 + (0.0 if sd < 0 else 4.0), st["b"])
			fr.position = Vector3(sd * (EDGE - 0.17), 2.1, z)
			fr.rotation.y = -sd * PI * 0.5
			g.add_child(fr)
			_spot(g, Vector3(sd * (EDGE - 1.5), 3.8, z), Vector3(sd * EDGE, 2.0, z), 4.5, 40.0, 0.2 + float(st["lamp"]) * 0.3, Color(1.0, 0.86, 0.64))


static func _string_lights(g: Node3D, st: Dictionary) -> void:
	# strings of bulbs swooping from pole to pole across the lanes
	var wood := planks(st["wood"], 0.5, 0.0, 0.4)
	var wire: StandardMaterial3D = g._mat(Color(0.07, 0.06, 0.05), 0.9)
	var tops: Array = []
	for i in 6:
		var z := 5.6 - i * 4.3
		for sd in [-1.0, 1.0]:
			_part(g, _cyl(0.06, 0.085, 4.6, 12), wood, Vector3(sd * (EDGE + 0.12), 2.2, z))
		tops.append([Vector3(-EDGE - 0.12, 4.42, z), Vector3(EDGE + 0.12, 4.42, z)])
	var runs: Array = []
	for i in tops.size():
		runs.append([tops[i][0], tops[i][1], 0.62])
		if i > 0:
			runs.append([tops[i - 1][i % 2], tops[i][1 - i % 2], 0.7])
			for e in 2:
				runs.append([tops[i - 1][e], tops[i][e], 0.4])
	var glass: Array = [_ball(0.052, 0.13), _cyl(0.02, 0.024, 0.05, 8)]
	# the ones that cross over in front of the skee-ball board are kept apart, so they can come down for that game
	for group in 2:
		var holder := Node3D.new()
		g.add_child(holder)
		var bulbs: Array = []
		for r in runs:
			var a: Vector3 = r[0]
			var b: Vector3 = r[1]
			var across: bool = absf(a.x - b.x) > 1.0 and minf(a.z, b.z) < -5.0 and maxf(a.z, b.z) > -12.0
			if across != (group == 1):
				continue
			var pts: Array = []
			var n := int(a.distance_to(b) / 0.42)
			for k in n + 1:
				var t := float(k) / n
				var p: Vector3 = a.lerp(b, t) - Vector3(0, float(r[2]) * 4.0 * t * (1.0 - t), 0)
				pts.append(p)
				if k > 0 and k < n:
					bulbs.append(p)
			g._tube_on(pts, 0.009, wire, holder)
		for part in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = glass[part]
			mm.instance_count = bulbs.size()
			for i in bulbs.size():
				mm.set_instance_transform(i, Transform3D(Basis(), (bulbs[i] as Vector3) - Vector3(0, 0.1 if part == 0 else 0.025, 0)))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = g._glow(Color(1.0, 0.74, 0.36), 0.7 + float(st["lamp"]) * 0.75) if part == 0 else wire
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mi)
		if group == 1:
			g.skee.in_front.append(holder)
	for i in 6:
		for x in [-2.1, 2.1]:
			_omni(g, Vector3(x, 3.5, 5.0 - i * 4.3), 6.5, float(st["lamp"]) * 0.3, Color(1.0, 0.76, 0.46))


static func _porch(g: Node3D, st: Dictionary) -> void:
	# the back of the house, behind the run-up: siding, a screen door, lit windows, a tin roof and the old couch
	var siding := planks(Color(0.74, 0.72, 0.62) * lerpf(0.62, 1.0, float(st["sun"])), 0.19, 1.0, 0.25)
	var trim: StandardMaterial3D = g._mat(st["trim"], 0.9)
	var wood := planks(st["wood"], 0.16, 0.0, 0.3)
	var zb := 9.2
	g._box(Vector3(0, 1.75, zb), Vector3(10.5, 3.7, 0.2), siding, false)
	g._box(Vector3(0, -0.03, 8.4), Vector3(10.5, 0.14, 1.7), planks(st["wood"], 0.16, 0.0), false)
	var roof: MeshInstance3D = g._box(Vector3(0, 3.62, 8.3), Vector3(11.0, 0.08, 2.5), planks(st["roof"], 0.22, 0.0, 0.3), false)
	roof.rotation.x = 0.2
	var over: MeshInstance3D = g._box(Vector3(0, 4.9, 10.9), Vector3(11.0, 0.1, 3.6), planks((st["roof"] as Color).darkened(0.1), 0.22), false)
	over.rotation.x = -0.6
	_beam(g, Vector3(-5.4, 3.3, 7.15), Vector3(5.4, 3.3, 7.15), 0.18, 0.1, trim)
	for x in [-5.1, -2.6, 2.6, 5.1]:
		g._round(Vector3(x, 1.62, 7.2), Vector3(0.14, 3.3, 0.14), 0.02, trim)
	var win: StandardMaterial3D = g._glow(Color(1.0, 0.74, 0.38), 0.35 + float(st["lamp"]) * 0.35)
	for x in [-3.55, 3.55]:
		g._box(Vector3(x, 1.95, zb - 0.11), Vector3(1.3, 1.25, 0.04), win, false)
		for q in [[Vector3(x, 2.62, 0), Vector3(1.56, 0.13, 0.08)], [Vector3(x, 1.28, 0), Vector3(1.62, 0.13, 0.12)], [Vector3(x - 0.7, 1.95, 0), Vector3(0.13, 1.4, 0.08)], [Vector3(x + 0.7, 1.95, 0), Vector3(0.13, 1.4, 0.08)], [Vector3(x, 1.95, 0), Vector3(0.05, 1.3, 0.06)], [Vector3(x, 1.95, 0), Vector3(1.3, 0.05, 0.06)]]:
			g._round(q[0] + Vector3(0, 0, zb - 0.13), q[1], 0.02, trim)
		for q in [-0.98, 0.98]:
			g._round(Vector3(x + q, 1.95, zb - 0.12), Vector3(0.36, 1.45, 0.05), 0.01, planks(Color(0.16, 0.34, 0.26), 0.12, 1.0, 0.2))
	# screen door, slightly crooked
	var door := Node3D.new()
	door.position = Vector3(1.55, 1.05, zb - 0.13)
	door.rotation.z = 0.012
	g.add_child(door)
	g._round(Vector3.ZERO, Vector3(1.0, 2.1, 0.06), 0.02, planks(Color(0.52, 0.2, 0.12), 0.14, 0.0, 0.3), door)
	g._round(Vector3(0, 0.35, -0.02), Vector3(0.74, 1.05, 0.05), 0.01, g._mat(Color(0.12, 0.13, 0.13), 0.9), door)
	g._round(Vector3(0, 0.3, -0.05), Vector3(0.78, 0.06, 0.03), 0.01, g._mat(st["trim"], 0.9), door)
	_part(g, _ball(0.04), g._mat(Color(0.85, 0.62, 0.25), 0.4, 0.8), Vector3(0.4, -0.05, -0.07), Vector3.ZERO, door)
	# the couch that never made it back inside, and its table
	var plaid: StandardMaterial3D = g._mat(st["seat"], 0.95)
	var plaid2: StandardMaterial3D = g._mat((st["seat"] as Color).lerp(Color(0.85, 0.6, 0.3), 0.35), 0.95)
	var cx := -0.75
	g._round(Vector3(cx, 0.24, 8.35), Vector3(2.1, 0.34, 0.8), 0.1, plaid)
	g._round(Vector3(cx, 0.66, 8.72), Vector3(2.1, 0.86, 0.26), 0.12, plaid)
	for q in [-0.5, 0.5]:
		var cu: MeshInstance3D = g._round(Vector3(cx + q, 0.47, 8.28), Vector3(0.94, 0.22, 0.7), 0.1, plaid2)
		cu.rotation = Vector3(0, 0, q * 0.07)
		g._round(Vector3(cx + q, 0.78, 8.56), Vector3(0.9, 0.54, 0.2), 0.1, plaid2).rotation.x = 0.14
	for q in [-1.06, 1.06]:
		g._round(Vector3(cx + q, 0.45, 8.38), Vector3(0.24, 0.6, 0.84), 0.11, plaid)
	_barrel(g, Vector3(-3.0, 0.04, 8.2), 0.95, st)
	_part(g, _ball(0.16, 0.3), g._mat(Color(0.82, 0.62, 0.3), 0.8), Vector3(-3.02, 1.12, 8.2))   # a jug
	_part(g, _cyl(0.04, 0.05, 0.16, 12), g._mat(Color(0.5, 0.3, 0.16), 0.8), Vector3(-3.02, 1.3, 8.2))
	# horseshoe over the door, a porch lamp, and a banjo on the wall
	var shoe: Array = []
	for i in 15:
		var a := lerpf(-0.55, PI + 0.55, i / 14.0)
		shoe.append(Vector3(1.55 + cos(a) * 0.15, 2.5 - sin(a) * 0.17, zb - 0.14))
	g._tube(shoe, 0.026, g._mat(Color(0.5, 0.46, 0.44), 0.5, 0.6))
	var bj := Vector3(-0.8, 2.1, zb - 0.16)
	_part(g, _cyl(0.27, 0.27, 0.09, 32), g._mat(Color(0.5, 0.25, 0.1), 0.7), bj, Vector3(PI * 0.5, 0, 0))
	_part(g, _cyl(0.23, 0.23, 0.1, 32), g._mat(Color(0.95, 0.91, 0.8), 0.8), bj + Vector3(0, 0, -0.005), Vector3(PI * 0.5, 0, 0))
	_beam(g, bj + Vector3(0.18, 0.18, -0.05), bj + Vector3(0.68, 0.66, -0.05), 0.065, 0.045, g._mat(Color(0.34, 0.17, 0.08), 0.7))
	g._round(bj + Vector3(0.74, 0.72, -0.05), Vector3(0.12, 0.17, 0.05), 0.02, g._mat(Color(0.34, 0.17, 0.08), 0.7)).rotation.z = -0.78
	_part(g, _cyl(0.06, 0.13, 0.1), g._mat(Color(0.12, 0.1, 0.09), 0.7), Vector3(0.75, 2.86, zb - 0.3))
	_part(g, _ball(0.07), g._glow(Color(1.0, 0.82, 0.5), 1.0 + float(st["lamp"]) * 0.7), Vector3(0.75, 2.78, zb - 0.3))
	for x in [-2.6, 0.8, 3.4]:
		_omni(g, Vector3(x, 2.5, 7.9), 4.2, 0.35 + float(st["lamp"]) * 0.3, Color(1.0, 0.8, 0.54))


static func _barrel(g: Node3D, at: Vector3, h: float, st: Dictionary) -> void:
	var wood := planks((st["wood"] as Color).darkened(0.1), 0.1)
	_part(g, _cyl(0.3, 0.34, h * 0.5), wood, at + Vector3(0, h * 0.75, 0))
	_part(g, _cyl(0.34, 0.3, h * 0.5), wood, at + Vector3(0, h * 0.25, 0))
	for y in [0.12, 0.38, 0.62, 0.88]:
		_part(g, _cyl(0.325 if y in [0.12, 0.88] else 0.345, 0.325 if y in [0.12, 0.88] else 0.345, 0.05), g._mat(Color(0.25, 0.23, 0.23), 0.6, 0.5), at + Vector3(0, h * y, 0))


static func _arcade_shed(g: Node3D, st: Dictionary) -> void:
	# a lean-to keeps the rain off the arcade machines
	var x: float = -(g.HALL_W - 0.4)
	g.arcade.build_trio(x)
	var wood := planks(st["wood"], 0.4, 0.0, 0.4)
	for z in [0.05, 3.55]:
		_part(g, _cyl(0.06, 0.07, 2.9, 12), wood, Vector3(x - 0.62, 1.45, z))
		_part(g, _cyl(0.06, 0.07, 2.6, 12), wood, Vector3(x + 0.52, 1.3, z))
	var r: MeshInstance3D = g._box(Vector3(x - 0.02, 2.78, 1.8), Vector3(1.75, 0.06, 4.1), planks(st["roof"], 0.2, 1.0, 0.35), false)
	r.rotation.z = -0.22
	g._box(Vector3(x - 0.66, 1.45, 1.8), Vector3(0.06, 2.9, 3.6), planks(st["wood"], 0.22, 0.0, 0.5), false)


# ---------------------------------------------------------------- growing things

static func _leaf(sf: SurfaceTool, from: Vector3, out: Vector3, ln: float, w: float, rise: float, drop: float, col: Color, tip: Color, n := 5) -> void:
	# an arching blade: from its foot, out and up, then over
	var side := out.cross(Vector3.UP).normalized() * w
	var prev: Array = []
	for i in n + 1:
		var t := float(i) / n
		var c := from + out * ln * t + Vector3(0, rise * t - drop * t * t, 0)
		var ww := side * sin(PI * minf(0.12 + t * 0.88, 1.0))
		var row := [c - ww, c + ww]
		if i > 0:
			var cc := col.lerp(tip, t)
			for v in [prev[0], row[0], row[1], prev[0], row[1], prev[1]]:
				sf.set_color(cc)
				sf.set_normal((Vector3.UP + out * 0.4).normalized())
				sf.add_vertex(v)
		prev = row


static func _sway(bend: float, fill := 0.1) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://sway.gdshader")
	m.set_shader_parameter("bend", bend)
	m.set_shader_parameter("fill", fill)
	return m


static func _scatter(g: Node3D, mesh: Mesh, spots: Array, mat: Material, shadow := false) -> void:
	# spots: [position, turn, size]; split into blocks so what is behind the camera isn't drawn
	var blocks := {}
	for s in spots:
		var key := Vector2i(int(floor(s[0].x / 6.0)), int(floor(s[0].z / 6.0)))
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(s)
	for b in blocks:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = blocks[b].size()
		for i in blocks[b].size():
			var s: Array = blocks[b][i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, s[1]).scaled(Vector3.ONE * float(s[2])), s[0]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)


static func _corn(g: Node3D, st: Dictionary) -> void:
	var green: Color = st["corn"]
	var gold := green.lerp(Color(0.92, 0.74, 0.34) * lerpf(0.5, 1.0, float(st["sun"])), 0.65)
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := PI * k / 3.0
		var o := Vector3(cos(a), 0, sin(a)) * 0.022
		for v in [-o, o, o * 0.5 + Vector3(0, 2.1, 0), -o, o * 0.5 + Vector3(0, 2.1, 0), -o * 0.5 + Vector3(0, 2.1, 0)]:
			sf.set_color(green.darkened(0.18))
			sf.set_normal(Vector3(-sin(a), 0.3, cos(a)))
			sf.add_vertex(v)
	for k in 9:
		var a := k * 2.4
		var y := 0.25 + k * 0.2
		_leaf(sf, Vector3(0, y, 0), Vector3(cos(a), 0, sin(a)), 0.62 - k * 0.025, 0.05, 0.5, 0.72, green.darkened(0.28 - k * 0.03), green.lightened(0.1))
	for k in 7:
		var a := TAU * k / 7.0
		_leaf(sf, Vector3(0, 2.05, 0), Vector3(cos(a), 0, sin(a)), 0.13, 0.014, 0.36, 0.12, gold, gold.lightened(0.2), 3)
	for k in 2:
		# an ear in its husk
		var a := 1.1 + k * 2.6
		var at := Vector3(cos(a), 0, sin(a)) * 0.05 + Vector3(0, 0.95 + k * 0.22, 0)
		_leaf(sf, at, Vector3(cos(a), 0, sin(a)), 0.12, 0.045, 0.3, 0.02, gold, gold.lightened(0.15), 4)
	var mesh := sf.commit()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var spots: Array = []
	for row in 15:
		for i in 74:
			var x := -5.35 - row * 0.62 + rng.randf_range(-0.08, 0.08)
			var z := 6.2 - i * 0.4 + rng.randf_range(-0.1, 0.1)
			if Vector2(x + 7.6, z + 23.5).length() < 2.6 or (x > -6.0 and z > 5.0) or Vector2(x + 9.8, z - 9.5).length() < 3.0:
				continue
			spots.append([Vector3(x, -0.1, z), rng.randf() * TAU, rng.randf_range(0.86, 1.14)])
	_scatter(g, mesh, spots, _sway(0.02, 0.06), true)


static func _grass(g: Node3D, st: Dictionary) -> void:
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var f: Color = st["field"]
	for k in 8:
		var a := TAU * k / 8.0 + 0.4 * sin(k * 3.1)
		_leaf(sf, Vector3(cos(a), 0, sin(a)) * 0.03, Vector3(cos(a), 0, sin(a)), 0.1 + 0.05 * (k % 3), 0.012, 0.26, 0.1, f.darkened(0.22), f.lightened(0.2), 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var spots: Array = []
	for i in 2600:
		var sd := -1.0 if i % 2 == 0 else 1.0
		var far := rng.randf()
		var x := sd * (EDGE + 0.0 + (far * far) * (1.2 if sd < 0.0 else 8.0))
		var z := rng.randf_range(-19.0, 7.0)
		if sd > 0.0 and absf(x - 7.0 - sin(z * 0.25) * 0.8) < 1.3:
			continue
		spots.append([Vector3(x, -0.1, z), rng.randf() * TAU, rng.randf_range(0.7, 1.5)])
	_scatter(g, sf.commit(), spots, _sway(0.12, 0.05))


static func _sunflowers(g: Node3D) -> void:
	var night := float(g.ST["stars"])
	var dim := lerpf(1.0, 0.5, night)
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := Color(0.28, 0.5, 0.18) * dim
	for k in 3:
		var a := PI * k / 3.0
		var o := Vector3(cos(a), 0, sin(a)) * 0.02
		for v in [-o, o, o + Vector3(0, 1.5, 0), -o, o + Vector3(0, 1.5, 0), -o + Vector3(0, 1.5, 0)]:
			sf.set_color(green)
			sf.set_normal(Vector3(-sin(a), 0.3, cos(a)))
			sf.add_vertex(v)
	for k in 6:
		var a := k * 2.2
		_leaf(sf, Vector3(0, 0.3 + k * 0.17, 0), Vector3(cos(a), 0, sin(a)), 0.32, 0.1, 0.16, 0.28, green, green.lightened(0.15), 4)
	# the head looks out over the lanes and a little up
	var face := Basis(Vector3(0, 0, 1).cross(Vector3(0, 0.35, 1).normalized()).normalized(), -0.34)
	var mid := Vector3(0, 1.52, 0.05)
	for ring in 2:
		for k in 15:
			var a := TAU * (k + ring * 0.5) / 15.0
			var b := a + 0.2
			var c := a - 0.2
			var y := (Color(1.0, 0.72, 0.1) if ring == 0 else Color(1.0, 0.82, 0.2)) * dim
			var q := [Vector3(cos(c) * 0.1, sin(c) * 0.1, ring * 0.012), Vector3(cos(a) * (0.27 - ring * 0.03), sin(a) * (0.27 - ring * 0.03), 0.03), Vector3(cos(b) * 0.1, sin(b) * 0.1, ring * 0.012)]
			for v in q:
				sf.set_color(y)
				sf.set_normal(Vector3(0, 0.3, 1).normalized())
				sf.add_vertex(mid + face * v)
	for k in 18:
		var a := TAU * k / 18.0
		var b := TAU * (k + 1) / 18.0
		for v in [[Vector3(0, 0, 0.06), 0.0], [Vector3(cos(a), sin(a), 0) * 0.125 + Vector3(0, 0, 0.025), 1.0], [Vector3(cos(b), sin(b), 0) * 0.125 + Vector3(0, 0, 0.025), 1.0]]:
			sf.set_color((Color(0.42, 0.24, 0.1) if v[1] < 0.5 else Color(0.22, 0.12, 0.06)) * dim)
			sf.set_normal(Vector3(0, 0.3, 1).normalized())
			sf.add_vertex(mid + face * v[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var spots: Array = []
	for i in 34:
		var z := 4.6 - i * 0.68 + rng.randf_range(-0.15, 0.15)
		if z > -7.6 and z < -1.8:
			continue
		spots.append([Vector3(EDGE + rng.randf_range(0.4, 1.05), -0.1, z), -PI * 0.5 + rng.randf_range(-0.1, 0.9), rng.randf_range(0.95, 1.3)])
	_scatter(g, sf.commit(), spots, _sway(0.03, 0.12), true)


static func _big_tree(g: Node3D, at: Vector3, h: float, seed_n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var night := float(g.ST["stars"])
	var bark := planks(Color(0.32, 0.22, 0.16) * lerpf(1.0, 0.6, night), 0.09, 0.0, 0.0)
	var green := (Color(0.3, 0.46, 0.16) if g.ST["name"] == "Backyard Sunset" else Color(0.24, 0.5, 0.18)).lerp(Color(0.07, 0.16, 0.13), night * 0.75)
	var trunk: Array = []
	for i in 8:
		var t := i / 7.0
		trunk.append(at + Vector3(sin(t * 3.0 + seed_n) * 0.16, t * 2.6 - 0.2, cos(t * 2.0) * 0.1) * h)
	g._tube(trunk, 0.24 * h, bark)
	for k in 6:
		var a := TAU * k / 6.0
		g._tube([at + Vector3(cos(a) * 0.62, -0.18, sin(a) * 0.62) * h, at + Vector3(cos(a) * 0.3, 0.06, sin(a) * 0.3) * h, at + Vector3(cos(a) * 0.1, 0.6, sin(a) * 0.1) * h], 0.1 * h, bark)
	var puffs: Array = []
	for b in 8:
		var a := TAU * b / 8.0 + rng.randf() * 0.5
		var from: Vector3 = trunk[5 + b % 3]
		var to := from + Vector3(cos(a) * rng.randf_range(0.9, 1.7), rng.randf_range(0.3, 1.5), sin(a) * rng.randf_range(0.9, 1.7)) * h
		g._tube([from, from.lerp(to, 0.5) + Vector3(0, 0.15 * h, 0), to], 0.09 * h, bark)
		for k in 9:
			puffs.append([to + Vector3(rng.randfn(0, 0.5), rng.randfn(0.25, 0.32), rng.randfn(0, 0.5)) * h, rng.randf_range(0.34, 0.62) * h])
	for k in 14:
		puffs.append([(trunk[7] as Vector3) + Vector3(rng.randfn(0, 0.8), rng.randf_range(0.5, 1.7), rng.randfn(0, 0.8)) * h, rng.randf_range(0.5, 0.75) * h])
	# bumpy leaf balls, lighter towards the top
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 18
	sm.rings = 10
	var arr := sm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] *= 1.0 + 0.09 * sin(v[i].x * 9.0) * sin(v[i].y * 8.0 + 1.0) * sin(v[i].z * 9.0 + 2.0) + 0.05 * sin(v[i].x * 17.0 + v[i].z * 15.0)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = am
	mm.instance_count = puffs.size()
	for i in puffs.size():
		var up: float = clampf(((puffs[i][0] as Vector3).y - at.y) / h / 4.6, 0.0, 1.0)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, 0.86, 1) * float(puffs[i][1])), puffs[i][0]))
		mm.set_instance_color(i, green.darkened(0.3 * (1.0 - up)).lightened(0.16 * up * rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat: StandardMaterial3D = g._mat(Color(1, 1, 1), 1.0)
	mat.vertex_color_use_as_albedo = true
	mi.material_override = mat
	g.add_child(mi)
	if seed_n == 3:
		# tire swing
		var limb := at + Vector3(-1.9, 3.1, 1.0) * h
		g._tube([trunk[6], (trunk[6] as Vector3).lerp(limb, 0.5) + Vector3(0, 0.3, 0), limb], 0.1 * h, bark)
		var tm := TorusMesh.new()
		tm.inner_radius = 0.2
		tm.outer_radius = 0.42
		_part(g, tm, g._mat(Color(0.09, 0.085, 0.09), 0.9), Vector3(limb.x, 0.75, limb.z), Vector3(PI * 0.5, 0.5, 0))
		g._tube([limb, Vector3(limb.x, 1.15, limb.z)], 0.018, g._mat(Color(0.72, 0.58, 0.36), 0.9))


# ---------------------------------------------------------------- farm things

static func _truck(g: Node3D, at: Vector3, turn: float) -> void:
	# the old pickup: one coat of paint, a good deal of rust, one wheel gone
	var n := Node3D.new()
	n.position = at + Vector3(0, -0.1, 0)
	n.rotation = Vector3(0, turn, 0.02)
	g.add_child(n)
	var night := lerpf(1.0, 0.6, float(g.ST["stars"]))
	var paint := planks(Color(0.26, 0.5, 0.5) * night, 9.0, 0.0, 0.55)
	var rust: StandardMaterial3D = g._mat(Color(0.5, 0.25, 0.12) * night, 0.95)
	var chrome: StandardMaterial3D = g._mat(Color(0.78, 0.76, 0.72) * night, 0.4, 0.5)
	var glass: StandardMaterial3D = g._mat(Color(0.42, 0.58, 0.62) * night, 0.3)
	var rubber: StandardMaterial3D = g._mat(Color(0.09, 0.085, 0.09), 0.95)
	g._round(Vector3(0, 0.62, -1.5), Vector3(1.5, 0.62, 1.5), 0.2, paint, n)            # hood
	g._round(Vector3(0, 0.86, -1.45), Vector3(1.1, 0.36, 1.5), 0.17, paint, n)
	g._round(Vector3(0, 0.68, -0.2), Vector3(1.66, 0.7, 1.3), 0.14, paint, n)           # cab
	g._round(Vector3(0, 1.32, -0.12), Vector3(1.46, 0.78, 1.12), 0.24, paint, n)
	g._round(Vector3(0, 1.32, -0.12), Vector3(1.5, 0.42, 0.74), 0.1, glass, n)
	g._round(Vector3(0, 1.32, -0.12), Vector3(1.16, 0.44, 1.17), 0.1, glass, n)
	for q in [[Vector3(-0.8, 0.8, 1.4), Vector3(0.09, 0.5, 1.9)], [Vector3(0.8, 0.8, 1.4), Vector3(0.09, 0.5, 1.9)], [Vector3(0, 0.8, 2.34), Vector3(1.66, 0.5, 0.09)], [Vector3(0, 0.8, 0.48), Vector3(1.66, 0.5, 0.09)]]:
		g._round(q[0], q[1], 0.03, paint, n)
	g._round(Vector3(0, 0.58, 1.4), Vector3(1.6, 0.1, 1.9), 0.03, planks(g.ST["wood"], 0.16), n)
	for sd in [-1.0, 1.0]:
		for z in [-1.45, 1.5]:
			_part(g, _ball(0.5, 0.86), paint, Vector3(sd * 0.76, 0.56, z), Vector3.ZERO, n).scale = Vector3(0.42, 0.95, 1.0)
			if sd < 0.0 and z > 0.0:
				g._round(Vector3(sd * 0.8, 0.14, z), Vector3(0.42, 0.26, 0.42), 0.04, g._mat(Color(0.55, 0.52, 0.5) * night, 0.95), n)
				continue
			_part(g, _cyl(0.36, 0.36, 0.24, 28), rubber, Vector3(sd * 0.82, 0.36, z), Vector3(0, 0, PI * 0.5), n)
			_part(g, _cyl(0.19, 0.19, 0.26, 24), rust if z > 0.0 else chrome, Vector3(sd * 0.82, 0.36, z), Vector3(0, 0, PI * 0.5), n)
		_part(g, _cyl(0.15, 0.13, 0.16), chrome, Vector3(sd * 0.55, 0.74, -2.22), Vector3(PI * 0.5, 0, 0), n)
		_part(g, _ball(0.12), g._glow(Color(1.0, 0.9, 0.66), 0.4 + float(g.ST["lamp"]) * 0.4), Vector3(sd * 0.55, 0.74, -2.27), Vector3.ZERO, n)
	for k in 5:
		g._round(Vector3(0, 0.5 + k * 0.085, -2.25), Vector3(0.7, 0.035, 0.06), 0.015, chrome, n)
	g._round(Vector3(0, 0.34, -2.32), Vector3(1.7, 0.15, 0.12), 0.05, chrome, n)
	# hay in the bed
	var straw := planks(Color(0.86, 0.68, 0.32) * night, 0.035, 1.0)
	g._round(Vector3(-0.3, 0.9, 1.1), Vector3(0.85, 0.42, 0.6), 0.06, straw, n)
	g._round(Vector3(0.2, 0.9, 1.85), Vector3(0.95, 0.42, 0.55), 0.06, straw, n).rotation.y = 0.2


static func _hay(g: Node3D, st: Dictionary) -> void:
	var night := lerpf(1.0, 0.55, float(st["stars"]))
	var straw := planks(Color(0.88, 0.7, 0.34) * night, 0.03, 1.0)
	var twine: StandardMaterial3D = g._mat(Color(0.6, 0.3, 0.14) * night, 0.9)
	for q in [[Vector3(3.55, 0.17, 4.6), 0.1], [Vector3(3.6, 0.17, 5.55), -0.15], [Vector3(3.55, 0.57, 5.05), 0.35], [Vector3(-3.55, 0.17, 5.3), -0.2], [Vector3(-5.0, 0.12, 7.6), 0.5], [Vector3(5.0, 0.12, 7.9), 1.2]]:
		var n := Node3D.new()
		n.position = q[0]
		n.rotation.y = q[1]
		g.add_child(n)
		g._round(Vector3.ZERO, Vector3(0.5, 0.4, 0.88), 0.05, straw, n)
		for z in [-0.22, 0.22]:
			g._round(Vector3(0, 0, z), Vector3(0.515, 0.415, 0.025), 0.01, twine, n)
	# round bales out in the field
	for q in [[Vector3(10.5, 0.62, -18.0), 0.4], [Vector3(15.5, 0.62, -11.0), 1.3], [Vector3(18.0, 0.62, -22.0), 0.9], [Vector3(7.6, 0.62, -16.2), 2.0]]:
		_part(g, _cyl(0.74, 0.74, 1.25, 36), straw, q[0], Vector3(0, q[1], PI * 0.5))
	_barrel(g, Vector3(3.65, 0, 0.55), 0.9, st)


static func _windmill(g: Node3D, at: Vector3, st: Dictionary) -> void:
	var steel: StandardMaterial3D = g._mat((st["roof"] as Color).lightened(0.2), 0.7)
	var h := 8.5
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		var b := a + PI * 0.5
		g._tube([at + Vector3(cos(a) * 1.3, -0.1, sin(a) * 1.3), at + Vector3(cos(a) * 0.16, h, sin(a) * 0.16)], 0.05, steel)
		for k in 5:
			var t0 := k / 5.0
			var t1 := (k + 1) / 5.0
			var r0 := lerpf(1.3, 0.16, t0)
			var r1 := lerpf(1.3, 0.16, t1)
			g._tube([at + Vector3(cos(a) * r0, h * t0, sin(a) * r0), at + Vector3(cos(b) * r1, h * t1, sin(b) * r1)], 0.022, steel)
			g._tube([at + Vector3(cos(a) * r1, h * t1, sin(a) * r1), at + Vector3(cos(b) * r1, h * t1, sin(b) * r1)], 0.022, steel)
	# the wheel turns about its own axle: the holder is tipped so that "up" points at the lanes
	var hub := Node3D.new()
	hub.position = at + Vector3(0, h + 0.1, 0.4)
	hub.rotation = Vector3(PI * 0.5, 0, 0)
	g.add_child(hub)
	var wheel := Node3D.new()
	hub.add_child(wheel)
	g.spinners.append(wheel)
	for k in 16:
		var a := TAU * k / 16.0
		var bl: MeshInstance3D = g._round(Vector3(cos(a), 0, sin(a)) * 1.05, Vector3(1.0, 0.03, 0.27), 0.012, g._mat(st["trim"] if k % 4 else st["barn"], 0.8), wheel)
		bl.rotation = Vector3(0.45, 0, 0)
		bl.basis = Basis(Vector3.UP, -a) * bl.basis
	_part(g, _cyl(0.16, 0.16, 0.2), steel, Vector3.ZERO, Vector3.ZERO, wheel)
	g._round(at + Vector3(0, h + 0.1, -1.1), Vector3(0.04, 0.75, 1.1), 0.015, g._mat(st["barn"], 0.8))
	g._tube([at + Vector3(0, h + 0.1, 0.4), at + Vector3(0, h + 0.1, -1.1)], 0.04, steel)


static func _silo(g: Node3D, at: Vector3, st: Dictionary) -> void:
	var body := planks((st["trim"] as Color).darkened(0.16), 0.55, 1.0, 0.1)
	_part(g, _cyl(1.55, 1.55, 9.0, 40), body, at + Vector3(0, 4.4, 0))
	_part(g, _ball(1.62, 3.0), g._mat((st["roof"] as Color).lightened(0.08), 0.8), at + Vector3(0, 8.85, 0))
	for y in [0.6, 2.4, 4.2, 6.0, 7.8]:
		_part(g, _cyl(1.6, 1.6, 0.1, 40), g._mat(st["roof"], 0.8), at + Vector3(0, y, 0))


static func _chickens(g: Node3D) -> void:
	var night := lerpf(1.0, 0.6, float(g.ST["stars"]))
	for q in [[Vector3(4.75, -0.1, -1.0), 0.6, 0], [Vector3(5.2, -0.1, -8.6), 2.4, 1], [Vector3(3.45, 0.11, -4.4), -1.9, 2], [Vector3(-3.5, 0.11, -11.4), 1.2, 0], [Vector3(5.3, -0.1, 3.4), -2.4, 1]]:
		var n := Node3D.new()
		n.position = q[0]
		n.rotation.y = q[1]
		g.add_child(n)
		var fe: StandardMaterial3D = g._mat([Color(0.96, 0.92, 0.84), Color(0.66, 0.34, 0.16), Color(0.3, 0.22, 0.2)][q[2]] * night, 0.95)
		var red: StandardMaterial3D = g._mat(Color(0.86, 0.16, 0.12) * night, 0.8)
		var ye: StandardMaterial3D = g._mat(Color(0.96, 0.66, 0.16) * night, 0.8)
		var low := 0.0 if q[2] != 1 else 1.0          # the brown one is pecking
		_part(g, _ball(0.135, 0.25), fe, Vector3(0, 0.23, 0), Vector3(-0.15, 0, 0), n).scale = Vector3(0.85, 1.0, 1.25)
		var neck := Vector3(0, 0.36, 0.12).lerp(Vector3(0, 0.2, 0.21), low)
		var hd := Vector3(0, 0.46, 0.15).lerp(Vector3(0, 0.09, 0.28), low)
		_part(g, _ball(0.07, 0.2), fe, neck, Vector3(0.3 + low * 1.9, 0, 0), n)
		_part(g, _ball(0.058), fe, hd, Vector3.ZERO, n)
		_part(g, _cyl(0.0, 0.022, 0.06, 10), ye, hd + Vector3(0, -0.005, 0.075).lerp(Vector3(0, -0.06, 0.04), low), Vector3(PI * 0.5 + low, 0, 0), n)
		for k in 3:
			_part(g, _ball(0.022), red, hd + Vector3(0, 0.06, 0.03 - k * 0.03).lerp(Vector3(0, 0.02 - k * 0.0, 0.05 + 0.01 * k), low * 0.3), Vector3.ZERO, n)
		_part(g, _ball(0.018, 0.05), red, hd + Vector3(0, -0.05, 0.05), Vector3.ZERO, n)
		for sd in [-1.0, 1.0]:
			_part(g, _ball(0.009), g._mat(Color(0.03, 0.03, 0.03), 0.3), hd + Vector3(sd * 0.05, 0.012, 0.022), Vector3.ZERO, n)
			_part(g, _ball(0.09, 0.15), fe, Vector3(sd * 0.105, 0.24, -0.02), Vector3(-0.3, 0, 0), n).scale = Vector3(0.35, 0.9, 1.2)
			g._tube_on([Vector3(sd * 0.045, 0.14, 0.0), Vector3(sd * 0.05, 0.01, 0.01), Vector3(sd * 0.055, 0.008, 0.07)], 0.009, ye, n)
		for k in 4:
			_part(g, _ball(0.05, 0.2), fe, Vector3((k - 1.5) * 0.03, 0.34, -0.16), Vector3(-0.7, 0, (k - 1.5) * -0.15), n).scale = Vector3(0.35, 1.0, 0.8)


static func _motes(g: Node3D, st: Dictionary) -> void:
	# seeds drifting through the light by day, fireflies after dark
	var night := float(st["stars"]) > 0.5
	var p := GPUParticles3D.new()
	p.amount = 90 if night else 130
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector3(0, 1.6, -6)
	p.visibility_aabb = AABB(Vector3(-14, -4, -20), Vector3(28, 9, 40))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(8.5, 1.6, 14)
	pm.direction = Vector3(1, 0.2, 0.1)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.25
	pm.gravity = Vector3(0.01, 0.0 if night else -0.01, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 2.0
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.12, 0.3, 0.42, 0.6, 0.72, 0.88, 1.0]) if night else PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	var on := Color(1.0, 0.95, 0.4, 1.0) if night else Color(1.0, 0.96, 0.84, 0.55)
	var off := Color(on.r, on.g, on.b, 0.0)
	gr.colors = PackedColorArray([off, on, off, off, on, off, on, off]) if night else PackedColorArray([off, on, on, off])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * (0.035 if night else 0.018)
	p.draw_pass_1 = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var dot := GradientTexture2D.new()
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.width = 32
	dot.height = 32
	var dg := Gradient.new()
	dg.set_color(0, Color(1, 1, 1, 1))
	dg.set_color(1, Color(1, 1, 1, 0))
	dot.gradient = dg
	m.albedo_texture = dot
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(2.0, 2.0, 2.0) if night else Color(1, 1, 1)
	p.material_override = m
	g.add_child(p)
	g.zen_far.append(p)
