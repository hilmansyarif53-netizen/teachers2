extends Node3D
## Simulator Guru SMA 3D (versi inti): jalan ke ruangan, kerjakan tugas, raih promosi.

const SAVE := "user://simpan.json"
const TITIK := {
	"Kelas": [Vector3(-7, 0, -5), Color.ROYAL_BLUE, "Mengajar", -20, 120, 2],
	"Ruang Guru": [Vector3(7, 0, -5), Color.ORANGE, "Istirahat", 45, 0, 0],
	"Laboratorium": [Vector3(-7, 0, 5), Color.MEDIUM_SEA_GREEN, "Praktikum", -30, 180, 3],
	"Kantor Kepsek": [Vector3(7, 0, 5), Color.MEDIUM_PURPLE, "Rapat", -15, 80, 6],
}
const JABATAN := ["Guru", "Wakasek", "Kepala Sekolah"]

var s := {"xp": 0, "rep": 40, "energi": 100, "jab": 0, "jp": 1, "hari": 1}
var pemain := Node3D.new()
var kamera := Camera3D.new()
var tujuan = null
var status := Label.new()
var pesan := Label.new()
var tombol := Button.new()
var dekat := ""

func _ready() -> void:
	_muat()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.75, 0.95)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	add_child(env)
	var matahari := DirectionalLight3D.new()
	matahari.rotation_degrees = Vector3(-55, 30, 0)
	add_child(matahari)
	_kotak(self, Vector3(24, 0.2, 18), Vector3(0, -0.1, 0), Color(0.45, 0.65, 0.4))
	for nama in TITIK:
		var p: Vector3 = TITIK[nama][0]
		var w: Color = TITIK[nama][1]
		_kotak(self, Vector3(4, 2.4, 0.3), p + Vector3(0, 1.2, -1.8), w)
		_kotak(self, Vector3(3, 0.05, 3), p + Vector3(0, 0.03, 0), w.lightened(0.4))
		var l := Label3D.new()
		l.text = nama
		l.font_size = 96
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = p + Vector3(0, 3, -1.5)
		add_child(l)
	add_child(pemain)
	_kotak(pemain, Vector3(0.6, 1.1, 0.4), Vector3(0, 0.75, 0), Color.WHITE)
	_kotak(pemain, Vector3(0.45, 0.45, 0.45), Vector3(0, 1.55, 0), Color(0.85, 0.65, 0.5))
	add_child(kamera)
	kamera.position = Vector3(0, 13, 13)
	kamera.rotation_degrees.x = -45
	_buat_ui()
	_segarkan("WASD/panah atau klik/ketuk lantai. Tekan E atau tombol di dekat ruangan.")

func _kotak(induk: Node, ukuran: Vector3, pos: Vector3, warna: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = ukuran
	var mat := StandardMaterial3D.new()
	mat.albedo_color = warna
	b.material = mat
	m.mesh = b
	m.position = pos
	induk.add_child(m)

func _buat_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var v := VBoxContainer.new()
	v.position = Vector2(12, 8)
	ui.add_child(v)
	for l in [status, pesan]:
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 6)
		v.add_child(l)
	var ulang := Button.new()
	ulang.text = "Mulai ulang"
	ulang.focus_mode = Control.FOCUS_NONE
	ulang.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ulang.pressed.connect(_ulang)
	v.add_child(ulang)
	ui.add_child(tombol)
	tombol.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tombol.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tombol.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tombol.offset_bottom = -24
	tombol.custom_minimum_size = Vector2(220, 56)
	tombol.focus_mode = Control.FOCUS_NONE
	tombol.pressed.connect(aksi)
	tombol.hide()

func _process(delta: float) -> void:
	var arah := Vector3(
		float(_tekan(KEY_D, KEY_RIGHT)) - float(_tekan(KEY_A, KEY_LEFT)), 0,
		float(_tekan(KEY_S, KEY_DOWN)) - float(_tekan(KEY_W, KEY_UP)))
	if arah != Vector3.ZERO:
		tujuan = null
		pemain.position += arah.normalized() * 7.0 * delta
	elif tujuan != null:
		pemain.position = pemain.position.move_toward(tujuan, 7.0 * delta)
	pemain.position.x = clampf(pemain.position.x, -11.5, 11.5)
	pemain.position.z = clampf(pemain.position.z, -8.5, 8.5)
	dekat = ""
	for nama in TITIK:
		if pemain.position.distance_to(TITIK[nama][0]) < 2.2:
			dekat = nama
	tombol.visible = dekat != ""
	if dekat != "":
		tombol.text = "%s (E)" % TITIK[dekat][2]

func _tekan(a: Key, b: Key) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E:
		aksi()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var kena = Plane(Vector3.UP, 0).intersects_ray(
			kamera.project_ray_origin(e.position), kamera.project_ray_normal(e.position))
		if kena != null:
			tujuan = kena

func aksi() -> void:
	if dekat == "":
		return
	var t: Array = TITIK[dekat]
	if s.energi + t[3] < 0:
		_segarkan("Energi habis. Istirahat di Ruang Guru.")
		return
	s.energi = mini(100, s.energi + t[3])
	s.xp += t[4]
	s.rep = mini(100, s.rep + t[5])
	s.jp += 1
	if s.jp > 8:
		s.jp = 1
		s.hari += 1
	var info := "%s selesai." % t[2]
	if s.jab == 0 and s.xp >= 1000 and s.rep >= 60:
		s.jab = 1
		info = "SK Promosi: Anda kini Wakasek!"
	elif s.jab == 1 and s.xp >= 3000 and s.rep >= 70:
		s.jab = 2
		info = "SK Promosi: Anda kini Kepala Sekolah! TAMAT, boleh lanjut bermain."
	_simpan()
	_segarkan(info)

func _segarkan(info: String) -> void:
	status.text = "%s | Hari %d JP %d | XP %d | Reputasi %d | Energi %d" % [
		JABATAN[s.jab], s.hari, s.jp, s.xp, s.rep, s.energi]
	pesan.text = info

func _simpan() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(s))

func _muat() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if d is Dictionary:
		for k in s:
			s[k] = int(d.get(k, s[k]))
		s.jab = clampi(s.jab, 0, 2)

func _ulang() -> void:
	DirAccess.remove_absolute(SAVE)
	get_tree().reload_current_scene()
