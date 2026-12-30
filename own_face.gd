extends Control
# Faces for characters with plain skin where a face should be ("face": "blank" in pack.json): drawn from parts, or a picture.
# This is the screen where it is made, and it keeps the faces up to date. The drawing itself is in own_face.gdshaderinc.
#
# Each player's face is kept in user://faces.cfg. A pack can come with one: pack.json "look", from the COPY button.

const Pop = preload("res://pop.gd")
const PANEL := Color("1f5a37")
const SOFT := Color("a9d8b9")
const PICTURES := true

#            name        half width, half height, open, iris    tilt, lash, kind, brow gap
const EYES := [["BIG", [4.2, 5.0, 0.9, 1.0], [0.0, 0.75, 0.0]], ["ROUND", [3.7, 4.0, 1.1, 0.8], [0.0, 0.1, 1.0]], ["SHARP", [4.5, 3.5, 0.62, 1.0], [-0.16, 0.95, 0.0]],
	["SLEEPY", [4.2, 4.3, 0.3, 0.95], [0.05, 0.5, 0.0]], ["SOFT", [3.6, 3.3, 0.8, 0.95], [0.04, 0.35, 0.0]], ["GOOFY", [4.4, 5.2, 1.2, 0.5], [0.0, 0.0, 1.0]], ["DOTS", [1.35, 2.1, 1.0, 1.0], [0.0, 0.0, 2.0]]]
const IRIS := ["3a86ff", "3fa66b", "7a4a24", "8a94a6", "8e4dff", "e0982a", "e03a5c", "20b8c8"]
#            name      thickness, arch, seen, angle
const BROWS := [["NONE", [0.5, 1.0, 0.0, 0.0]], ["THIN", [0.38, 1.3, 1.0, 0.0]], ["SOFT", [0.6, 1.1, 1.0, -0.04]], ["THICK", [1.05, 0.9, 1.0, 0.0]], ["STRAIGHT", [0.75, 0.2, 1.0, 0.0]], ["BOLD", [0.95, 1.0, 1.0, 0.2]]]
const HAIR := ["17110f", "4a2c18", "8a5427", "d9a441", "b5451f", "9a9a9e", "ece6da", "3a62d8", "d84a9a"]
const NOSE := ["NONE", "TINY", "BUTTON", "SHADED"]
const MOUTH := ["SIMPLE", "LIPS", "SMIRK", "BUCK TEETH"]
const LIPS := ["c2464f", "e0567a", "a8242f", "d98a78", "7a2c5a", "e23b2e"]
const CHEEKS := ["NONE", "BLUSH", "FRECKLES", "BLUSH + FRECKLES", "EYE BLACK"]
const BEARD := ["NONE", "MUSTACHE", "GOATEE", "STUBBLE", "BIG MUSTACHE"]
const START := {"eyes": 1, "iris": 0, "brows": 3, "hair": 1, "nose": 2, "mouth": 0, "lips": 0, "cheeks": 0, "beard": 0, "size": 1.0, "up": 0.0, "apart": 0.0,
	"pic": 0, "px": 0.0, "py": 0.0, "ps": 1.2, "pt": 0.0, "pm": 0.8, "pe": 0.35}
#             key, words, choices (names) or colours
const ROWS := [["eyes", "EYES"], ["iris", "EYE COLOR"], ["brows", "BROWS"], ["hair", "BROW COLOR"], ["nose", "NOSE"], ["mouth", "MOUTH"], ["lips", "LIP COLOR"], ["cheeks", "CHEEKS"], ["beard", "BEARD"]]
const DIALS := [["size", "SIZE", 0.7, 1.35], ["up", "UP / DOWN", -5.0, 5.0], ["apart", "APART", -2.0, 2.5]]
const PIC_DIALS := [["ps", "SIZE", 0.5, 4.0], ["px", "LEFT / RIGHT", -0.8, 0.8], ["py", "UP / DOWN", -0.8, 0.8], ["pt", "TILT", -0.6, 0.6], ["pm", "MATCH SKIN", 0.0, 1.0], ["pe", "SOFT EDGE", 0.02, 0.9]]

var g
var open := false
var who := ""
var look := {}
var mats: Array = []
var shaders := {}
var pics := {}
var now := Vector2i.ZERO
var want := Vector2i.ZERO
var shut_t := -1.0
var note := ""
var dialog: FileDialog
var button: Button


# ---------------------------------------------------------------- the faces

func material_for(src: Material) -> Material:
	# the skin's own material, with a face drawn in before the light falls on it
	var s := src as ShaderMaterial
	if s == null:
		return null
	if not shaders.has(s.shader):
		var re := RegEx.create_from_string("\\bUV\\b")
		var code := re.sub(s.shader.code, "UV2", true)
		var at := code.find("vec3 base = ")
		at = code.find(";", at) + 1
		code = code.insert(at, "\n\tbase = own_face(base, UV);")
		var f := code.find("void vertex()")
		if f < 0:
			f = code.find("void fragment()")
		code = code.insert(f, "#include \"res://own_face.gdshaderinc\"\n\n")
		var sh := Shader.new()
		sh.code = code
		shaders[s.shader] = sh
	var m := ShaderMaterial.new()
	m.shader = shaders[s.shader]
	for u in s.shader.get_shader_uniform_list():
		var v: Variant = s.get_shader_parameter(u["name"])
		if v != null:
			m.set_shader_parameter(u["name"], v)
	mats = mats.filter(func(x: ShaderMaterial) -> bool: return x.get_reference_count() > 1)
	mats.append(m)
	if look.is_empty():
		pick(g.CHARS[g.char_index])
	_apply()
	return m


func pick(c: String) -> void:
	who = c
	look = START.duplicate()
	var ship: Variant = g.CHAR_INFO.get(c, {}).get("look", {})
	if ship is Dictionary:
		_take(ship)
	var cf := ConfigFile.new()
	if cf.load("user://faces.cfg") == OK and cf.has_section(c):
		var d := {}
		for k in cf.get_section_keys(c):
			d[k] = cf.get_value(c, k)
		_take(d)
	if not PICTURES or _picture() == null:
		look["pic"] = 0
	_apply()
	_refresh()


func _take(d: Dictionary) -> void:
	# only known things, and only numbers in range
	for k in START:
		if d.has(k) and (d[k] is float or d[k] is int):
			look[k] = clampi(int(d[k]), 0, _count(k) - 1) if START[k] is int else clampf(float(d[k]), -5.0, 5.0)


func _count(k: String) -> int:
	return {"eyes": EYES.size(), "iris": IRIS.size(), "brows": BROWS.size(), "hair": HAIR.size(), "nose": NOSE.size(), "mouth": MOUTH.size(), "lips": LIPS.size(),
		"cheeks": CHEEKS.size(), "beard": BEARD.size(), "pic": 2}[k]


func _save() -> void:
	var cf := ConfigFile.new()
	cf.load("user://faces.cfg")
	for k in look:
		cf.set_value(who, k, look[k])
	cf.save("user://faces.cfg")


func _apply() -> void:
	var e: Array = EYES[look["eyes"]]
	var b: Array = BROWS[look["brows"]][1]
	var v := {"of_eye": Vector4(e[1][0], e[1][1], e[1][2], e[1][3]), "of_eye2": Vector4(e[2][0], e[2][1], e[2][2], 0.0),
		"of_place": Vector4(6.9 + look["apart"], 0.4 + look["up"], -9.6 + look["up"] * 0.6, look["size"]), "of_iris": Color(IRIS[look["iris"]]), "of_hair": Color(HAIR[look["hair"]]),
		"of_lips": Color(LIPS[look["lips"]]), "of_brow": Vector4(b[0], b[1], b[2], b[3]), "of_nose": look["nose"], "of_mouth_style": look["mouth"], "of_cheeks": look["cheeks"], "of_beard": look["beard"]}
	if PICTURES:
		v["of_pic"] = float(look["pic"])
		if look["pic"] == 1:
			var p: Array = _picture()
			v["of_picture"] = p[0]
			v["of_tone"] = p[1]
			v["of_fit"] = Vector4(look["px"], look["py"], look["ps"], look["pt"])
			v["of_blend"] = Vector2(look["pm"], look["pe"])
	for m: ShaderMaterial in mats:
		for k in v:
			m.set_shader_parameter(k, v[k])


func move(eyes: int, mouth: int, shut: float, at: Vector2, clock: float, d: float) -> void:
	# moods change behind a blink
	want = Vector2i(eyes, mouth)
	if want != now and shut_t < 0.0:
		shut_t = 0.0
	if shut_t >= 0.0:
		shut_t += d / 0.16
		if shut_t >= 0.5:
			now = want
		shut = maxf(shut, sin(clampf(shut_t, 0.0, 1.0) * PI))
		if shut_t >= 1.0:
			shut_t = -1.0
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("of_mood", now)
		m.set_shader_parameter("of_shut", shut)
		m.set_shader_parameter("of_look", at)
		m.set_shader_parameter("of_clock", clock)


# ---------------------------------------------------------------- pictures

func _picture() -> Variant:
	# [texture, its usual skin colour] or null
	if not pics.has(who):
		pics[who] = null
		var at := "user://faces/%s.png" % who
		if FileAccess.file_exists(at):
			var im := Image.load_from_file(at)
			if im != null and not im.is_empty():
				im.convert(Image.FORMAT_RGBA8)
				pics[who] = [ImageTexture.create_from_image(im), _tone(im)]
	return pics[who]


func _tone(im: Image) -> Color:
	# the middle half of the brightnesses in the middle of the picture: skin, without eyes, hair or shine
	var all: Array = []
	for i in 40:
		for j in 40:
			var u := Vector2(i + 0.5, j + 0.5) / 40.0
			if ((u - Vector2(0.5, 0.5)) * Vector2(2.6, 2.0)).length() < 1.0:
				var c := im.get_pixel(int(u.x * im.get_width()), int(u.y * im.get_height()))
				if c.a > 0.5:
					all.append(c)
	if all.size() < 8:
		return Color(0.8, 0.6, 0.5)
	all.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	var sum := Vector3.ZERO
	var part := all.slice(int(all.size() * 0.35), int(all.size() * 0.85))
	for c: Color in part:
		sum += Vector3(c.r, c.g, c.b)
	sum /= part.size()
	return Color(sum.x, sum.y, sum.z)


func take_picture(path: String) -> void:
	var im := Image.load_from_file(path)
	if im == null or im.is_empty():
		note = "That picture could not be opened. Try a .png or .jpg"
		_refresh()
		return
	im.convert(Image.FORMAT_RGBA8)
	# the middle square, at a size that suits the painted look
	var side := mini(im.get_width(), im.get_height())
	im = im.get_region(Rect2i((im.get_width() - side) / 2, (im.get_height() - side) / 2, side, side))
	im.resize(460, 460, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute("user://faces")
	im.save_png("user://faces/%s.png" % who)
	pics.erase(who)
	look["pic"] = 1 if _picture() != null else 0
	for k in ["px", "py", "ps", "pt", "pm", "pe"]:
		look[k] = START[k]
	note = "Move the sliders until it sits right"
	_changed()
	_build_rows()


# ---------------------------------------------------------------- the screen

func build(root: Control) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	root.add_child(self)
	button = g._btn("FACE", 23, Pop.PINK)
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -304
	button.offset_right = -36
	button.offset_top = -388
	button.offset_bottom = -334
	button.visible = false
	button.pressed.connect(start)
	g.card_ui.add_child(button)
	if PICTURES:
		dialog = FileDialog.new()
		dialog.access = FileDialog.ACCESS_FILESYSTEM
		dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		dialog.use_native_dialog = true
		dialog.title = "Choose a picture of a face"
		dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Pictures"])
		dialog.size = Vector2i(900, 600)
		dialog.file_selected.connect(take_picture)
		add_child(dialog)


func start() -> void:
	if g.state != g.State.CARD or g.gallery_open or g.pose_busy:
		return
	open = true
	visible = true
	note = ""
	g.card_drag = false
	g.card_ui.visible = false
	_build_rows()
	g._menu_focus()
	g._hints()


func close() -> void:
	_save()
	open = false
	visible = false
	g.card_ui.visible = true
	g.led.play([["happy", 1.6], ["wink", 1.2]])
	g._menu_focus()
	g._hints()


func input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _changed() -> void:
	_apply()
	_save()
	_refresh()


func _refresh() -> void:
	queue_redraw()
	for b in find_children("*", "Swatch", true, false):
		b.queue_redraw()


func _add(t: String, fs: int, col: Color, r: Rect2, act: Callable) -> void:
	var b: Button = g._btn(t, fs, col)
	b.position = r.position
	b.size = r.size
	b.pressed.connect(act)
	add_child(b)


func _step(k: String, by: int) -> void:
	look[k] = posmod(int(look[k]) + by, _count(k))
	g._sfx("knock", -18.0, 1.3)
	_changed()


func _build_rows() -> void:
	for c in get_children():
		if c != dialog:
			remove_child(c)
			c.queue_free()
	var y := 150.0
	if look["pic"] == 0:
		for r in ROWS:
			var k: String = r[0]
			var cols: Array = {"iris": IRIS, "hair": HAIR, "lips": LIPS}.get(k, [])
			if cols.is_empty():
				_add("◀", 22, Pop.PURPLE, Rect2(262, y, 52, 44), _step.bind(k, -1))
				_add("▶", 22, Pop.PURPLE, Rect2(650, y, 52, 44), _step.bind(k, 1))
			else:
				for i in cols.size():
					var s := Swatch.new()
					s.col = Color(cols[i])
					s.on = func() -> bool: return look[k] == i
					s.position = Vector2(262 + i * 49, y)
					s.size = Vector2(45, 44)
					s.pressed.connect(func() -> void:
						look[k] = i
						_changed())
					add_child(s)
			y += 51.0
	else:
		y += 6.0
	for d in (DIALS if look["pic"] == 0 else PIC_DIALS):
		_slider(d, y)
		y += 47.0 if look["pic"] == 0 else 58.0
	y = 770.0
	_add("RANDOM" if look["pic"] == 0 else "NEW PICTURE", 17, Pop.PURPLE, Rect2(66, y - 4, 152, 52), _random if look["pic"] == 0 else _ask)
	_add("TRY MOODS", 19, Pop.PURPLE, Rect2(228, y - 4, 152, 52), func() -> void: g.led.play([["happy", 1.3], ["love", 1.3], ["stars", 1.3], ["watch", 1.2], ["focus", 1.2], ["sad", 1.6], ["dizzy", 1.6], ["wink", 1.2]]))
	if PICTURES:
		_add("USE A PICTURE" if look["pic"] == 0 else "DRAWN FACE", 17, Pop.PURPLE, Rect2(390, y - 4, 152, 52), _swap)
	else:
		_add("START OVER", 19, Pop.PURPLE, Rect2(390, y - 4, 152, 52), func() -> void:
			look = START.duplicate()
			_changed()
			_build_rows())
	_add("COPY", 19, Pop.PURPLE, Rect2(552, y - 4, 150, 52), func() -> void:
		var out := {}
		for r in ROWS + DIALS:
			out[r[0]] = look[r[0]]
		DisplayServer.clipboard_set("\"look\": " + JSON.stringify(out))
		note = "Copied. Paste it into pack.json to ship this face"
		_refresh())
	_add("DONE", 32, Pop.PINK, Rect2(66, y + 54, 636, 62), close)
	_refresh()


func _ask() -> void:
	dialog.popup_centered()


func _swap() -> void:
	if look["pic"] == 1:
		look["pic"] = 0
	elif _picture() != null:
		look["pic"] = 1
	else:
		_ask()
		return
	note = ""
	_changed()
	_build_rows()


func _random() -> void:
	for r in ROWS:
		look[r[0]] = randi() % _count(r[0])
	if randf() < 0.6:
		look["beard"] = 0
	look["size"] = randf_range(0.88, 1.15)
	look["apart"] = randf_range(-0.8, 1.0)
	look["up"] = randf_range(-1.0, 1.0)
	g._sfx("knock", -14.0, 1.2)
	_changed()
	_build_rows()


func _slider(d: Array, y: float) -> void:
	var sl := HSlider.new()
	sl.min_value = d[2]
	sl.max_value = d[3]
	sl.step = 0.01
	sl.value = look[d[0]]
	sl.position = Vector2(262, y + 5)
	sl.size = Vector2(440, 34)
	sl.focus_mode = Control.FOCUS_NONE
	for st in [["slider", Pop.INK], ["grabber_area", Pop.AMBER], ["grabber_area_highlight", Pop.YELLOW]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = st[1]
		sb.set_corner_radius_all(8)
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		sl.add_theme_stylebox_override(st[0], sb)
	var key: String = d[0]
	sl.value_changed.connect(func(v: float) -> void:
		look[key] = v
		_apply())
	sl.drag_ended.connect(func(_c: bool) -> void: _save())
	add_child(sl)


func _draw() -> void:
	Pop.box(self, Rect2(36, 36, 696, 852), 30, PANEL, Color.WHITE, 6, 8)
	Pop.text(self, "MAKE A FACE", Vector2(66, 104), 50, Pop.YELLOW, 0.22, 1)
	Pop.text(self, g._disp(who), Vector2(702 - Pop.width(g._disp(who), 28), 100), 28, Color.WHITE, 0.24, 1)
	if note != "":
		Pop.text(self, note, Vector2(66, 136), 20, SOFT, 0.0, 1)
	var y := 150.0
	if look["pic"] == 0:
		var names := {"eyes": EYES.map(func(e: Array) -> String: return e[0]), "brows": BROWS.map(func(e: Array) -> String: return e[0]), "nose": NOSE, "mouth": MOUTH, "cheeks": CHEEKS, "beard": BEARD}
		for r in ROWS:
			Pop.text(self, r[1], Vector2(66, y + 31), 25, Color.WHITE, 0.22, 1)
			if names.has(r[0]):
				Pop.text(self, names[r[0]][look[r[0]]], Vector2(482, y + 32), 27, Pop.YELLOW, 0.24)
			y += 51.0
		for d in DIALS:
			Pop.text(self, d[1], Vector2(66, y + 31), 25, Color.WHITE, 0.22, 1)
			y += 47.0
	else:
		y += 6.0
		for d in PIC_DIALS:
			Pop.text(self, d[1], Vector2(66, y + 31), 25, Color.WHITE, 0.22, 1)
			y += 58.0


class Swatch extends Button:
	const Pop = preload("res://pop.gd")
	var col := Color.WHITE
	var on: Callable

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		var hot := is_hovered() or has_focus()
		Pop.box(self, Rect2(Vector2(2, 2), size - Vector2(4, 4)), 14, col, Color.WHITE if on.call() else (Pop.YELLOW if hot else Pop.INK), 5 if on.call() or hot else 3, 0)
