extends RefCounted
## Kolmiomittauksen iltakivojen yhteiset palat (lettukisa, karaoke; räsytuppi tekee samat omassa tiedostossaan):
## naisen olohuone (rasvanappi_hall.gd, valot päällä) talon yläpuolelle omalle näkyvyyskerrokselle, hahmo istumaan
## jakkaralle (bar_game.gd _seat -malli), seisova hahmo ja puhekupla käyttöliittymään puhujan pään kohdalle.

const Hall := preload("res://scripts/rasvanappi_hall.gd")
const Rasva := preload("res://scripts/rasvanappi_game.gd")
const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")

const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Keikka := preload("res://scripts/keikkakamat.gd")

const WOOD := Color(0.55, 0.38, 0.22)


## Hallin näkyvyyskerros solmulle ja lapsille (kuten rasvanappi_hall.gd _set_layers; toimii myös saunalle ja pihalle).
static func set_layers(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = Hall.LAYER
	if n is Light3D:
		(n as Light3D).light_cull_mask = Hall.LAYER
	for c in n.get_children():
		set_layers(c)


## Olohuone ankkurin yläpuolelle (250 m): halli on top_level, joten kameran ja esineiden paikat annetaan hallin
## omissa koordinaateissa (transform, ei global_transform).
static func hall(anchor: Node3D, style: Dictionary, sun: DirectionalLight3D) -> Node3D:
	var h := Hall.new()
	h.room = Rasva.ROOM
	h.door_y = Rasva.DOOR_Y
	h.style = style if not style.is_empty() else {"olohuone": true}
	anchor.get_parent().add_child(h)
	h.top_level = true
	h.global_transform = Transform3D(Basis(), anchor.global_position + Vector3(0, 250, 0))
	h.build(Rasva.OBST, [], {}, sun)
	return h


static func camera(h: Node3D) -> Camera3D:
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.cull_mask = Hall.LAYER
	cam.environment = h._env
	h.add_child(cam)
	return cam


## Hahmo istumaan: lantio kohtaan seat (hallin koordinaatit, lattiataso y = 0), kasvot suuntaan face (-Z on hahmon
## etu, bar_game.gd _seat). lift nostaa hahmoa, jotta Sitting_Idle-jalkaterät eivät mene lattiaan. Palauttaa hahmon.
static func seat(h: Node3D, look: Dictionary, at: Vector3, face: Vector3, lift := 0.08) -> Node3D:
	var c := Looks.make(h, look)
	c.rotation.y = atan2(-face.x, -face.z)
	c.play("Sitting_Idle", 0.0)
	c.anim.advance(0.01)
	var pel: Vector3 = c.basis * c.bone_position("pelvis")
	c.position = Vector3(at.x - pel.x, lift, at.z - pel.z)
	set_layers(c)
	return c


## Jakkara istuvan hahmon alle: kansi pakaroiden kohdalla (lantion luu noin 10 cm istuinpinnan yllä), mitattu hahmosta.
static func stool(h: Node3D, c: Node3D, at: Vector3) -> void:
	var sh: float = h.to_local(c.to_global(c.bone_position("pelvis"))).y - 0.1
	jakkara(h, at, sh)


## Iltakisojen valot: kattolamppu (set_lit) ja pelin oma pöytälamppu (null = ei ole). OpenGL:llä (selain) varjostava kattolamppu näkyy
## kirkkaampana (rasvanappi_hall.gd VARJOVALO_GL), joten molemmat himmennetään, jotta liina ja huopa eivät pala puhki. gl = lampun voima silloin.
static func iltavalot(h: Node3D, lamp: OmniLight3D = null, gl := 0.0) -> void:
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return
	h.set_lit(0.72)
	if lamp:
		lamp.light_energy = gl


## Naisen keittiön jakkara (kalusteet.gd) istuinkorkeudelle sh.
static func jakkara(h: Node3D, at: Vector3, sh: float) -> Node3D:
	var j := K.jakkara(WOOD.lightened(0.1), false)
	j.position = Vector3(at.x, 0, at.z)
	j.scale.y = sh / K.JK_KORKEUS
	h.add_child(j)
	set_layers(j)
	return j


## Karaokelaitteet: televisio pyörillä kulkevassa tv-tasossa, hyllyllä karaokesoitin ja kasetit. Juuri lattialla, etu +Z. Kuvaruutu on
## sininen (Label3D sen eteen kohtaan RUUTU).
const VAUNU_Y := 0.50  # tason kansi
const RUUTU := Vector3(0, 0.793, 0.060)


static func karaoketelevisio() -> Node3D:
	var n := Node3D.new()
	n.name = "Karaoketelevisio"
	var puu := Color(0.24, 0.15, 0.10)
	S.puu(n, Vector3(0.74, 0.022, 0.46), Vector3(0, VAUNU_Y - 0.011, -0.19), puu)
	S.puu(n, Vector3(0.70, 0.018, 0.44), Vector3(0, 0.27, -0.19), puu)
	S.puu(n, Vector3(0.74, 0.022, 0.46), Vector3(0, 0.081, -0.19), puu)
	S.puu(n, Vector3(0.70, 0.40, 0.008), Vector3(0, 0.29, -0.405), puu.darkened(0.2))
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.02, 0.41, 0.45), Vector3(sx * 0.36, 0.285, -0.19), puu)
		for z: float in [-0.36, -0.01]:  # kalustepyörät haarukoineen
			S.laatikko(n, Vector3(0.026, 0.022, 0.034), Vector3(sx * 0.31, 0.060, z), K.rosteri())
			S.osa(n, B.cyl(0.024, 0.024, 0.018, 18), Vector3(sx * 0.31, 0.024, z), K.emali(Color(0.05, 0.05, 0.055)), Vector3(0, 0, 90))
	var tv := S.televisio()
	tv.position = Vector3(0, VAUNU_Y, 0.03)
	n.add_child(tv)
	(tv.get_node("Kuvaruutu") as Node3D).visible = false  # tilalla päällä oleva sininen ruutu
	var kuva := Muoto.new()  # kupera kuvaruutu: pyöristetty suorakaide, joka täyttää kehyksen aukon
	var renkaat: Array = []
	for i in 8:
		var k := 1.0 - i / 7.2
		renkaat.append(Muoto.soikio(Vector3(0, VAUNU_Y + 0.293, 0.034 + 0.021 * (1.0 - k * k)), Vector3(0.262 * k, 0, 0), Vector3(0, 0.208 * k, 0), 48, lerpf(2.6, 9.0, k)))
	kuva.loft(renkaat, K.hehku(Color(0.05, 0.14, 0.62), 0.9), true, 60.0)
	kuva.solmu(n, "Kuva")
	var e := S.Era.new()
	var musta := Color(0.06, 0.06, 0.065)
	# Karaokesoitin (kasettipesä, näyttö, säätimet ja mikrofoniliitäntä) keskihyllyllä ja kasetit alahyllyllä.
	e.laatikko(Vector3(0.43, 0.10, 0.30), Vector3(-0.08, 0.331, -0.17), musta)
	e.laatikko(Vector3(0.43, 0.014, 0.004), Vector3(-0.08, 0.374, -0.019), Color(0.5, 0.5, 0.53))
	e.laatikko(Vector3(0.19, 0.036, 0.004), Vector3(-0.17, 0.344, -0.019), Color(0.02, 0.02, 0.022))
	e.laatikko(Vector3(0.10, 0.022, 0.004), Vector3(0.0, 0.346, -0.019), Color(0.10, 0.62, 0.50))
	for i in 5:
		e.lierio(0.009, 0.010, 0.012, Vector3(-0.25 + i * 0.034, 0.302, -0.014), Color(0.72, 0.72, 0.75), Vector3(90, 0, 0), 14)
	for i in 2:
		e.lierio(0.008, 0.008, 0.006, Vector3(0.05 + i * 0.03, 0.302, -0.018), Color(0.62, 0.60, 0.55), Vector3(90, 0, 0), 14)
	var kannet := [Color(0.75, 0.15, 0.2), Color(0.9, 0.75, 0.2), Color(0.2, 0.35, 0.7), Color(0.85, 0.85, 0.82), Color(0.2, 0.5, 0.3), Color(0.55, 0.25, 0.55)]
	for i in 9:  # videokasetit selät eteenpäin
		var x := -0.30 + i * 0.030
		e.laatikko(Vector3(0.027, 0.14 if i % 4 else 0.13, 0.11), Vector3(x, 0.092 + (0.07 if i % 4 else 0.065), -0.05), musta)
		e.laatikko(Vector3(0.022, 0.10, 0.002), Vector3(x, 0.165, 0.006), kannet[i % kannet.size()])
	e.valmis(n, "Laitteet")
	return n


## Laulumikki jalustalla (keikkakamat.gd) laulajan edessä: mikki kohti laulajaa (-Z), johto lattiaa pitkin kohtaan perille
## (jalustan kehyksessä, hallin suunnat). h = mikin korkeus.
static func mikki(h: float, perille: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Mikkiteline"
	var m := Keikka.mikki(h)
	m.rotation.y = PI
	n.add_child(m)
	var a: Vector3 = m.transform * (m.get_meta("portit").xlr as Transform3D).origin
	var j := Muoto.new()
	j.putki([a, a + Vector3(0.0, -0.05, 0.045), Vector3(0.028, h * 0.78, 0.035), Vector3(-0.022, h * 0.45, 0.026), Vector3(0.024, h * 0.18, 0.026), Vector3(0.0, 0.05, 0.10),
		Vector3(-0.08, 0.006, 0.17), Vector3(-0.30, 0.005, 0.06), perille * 0.45 + Vector3(-0.10, 0.005, 0.06), perille * 0.8 + Vector3(0.05, 0.005, 0.10), perille],
		0.0034, K.emali(Color(0.04, 0.04, 0.045)), 7, 6)
	j.solmu(n, "Johto")
	return n


## Seisova hahmo kohdassa at kasvot suuntaan face.
static func stand(h: Node3D, look: Dictionary, at: Vector3, face: Vector3, anim := "Idle") -> Node3D:
	var c := Looks.make(h, look)
	c.rotation.y = atan2(-face.x, -face.z)
	c.position = at
	c.play(anim, 0.0)
	set_layers(c)
	return c


## Puhekupla käyttöliittymään: laatikko puhujan pään yläpuolelle (projisoitu), ruudun sisään ja ylhäältä top_min:n
## alle; nokka osoittaa puhujan päähän.
static func bubble(ui: Control, cam: Camera3D, c: Node3D, text: String, top_min := 64.0, bottom_room := 200.0) -> void:
	Ilmeet.sano_hahmo(c, text)  # päähahmon suu liikkuu, kun sen kupla vaihtuu (ilmeet.gd)
	if text == "" or c == null or cam == null:
		return
	var vs := ui.size
	var font := ThemeDB.fallback_font
	var head := cam.unproject_position(c.to_global(c.bone_position("Head")) + Vector3(0, 0.12, 0))
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var w := minf(tw + 28.0, 360.0)
	var lines := clampi(ceili(tw * 1.08 / (w - 28.0)), 1, 3)
	var bh := 22.0 * lines + 18.0
	var r := Rect2(head.x - w / 2.0, head.y - bh - 34.0, w, bh)
	r.position.x = clampf(r.position.x, 10.0, vs.x - w - 10.0)
	r.position.y = clampf(r.position.y, top_min, vs.y - bh - bottom_room)
	var tail := head if head.y > r.end.y + 8.0 else Vector2(head.x, r.end.y + 24.0)
	MG.bubble(ui, r, tail, "", 18)
	ui.draw_multiline_string(font, r.position + Vector2(14, 27), text, HORIZONTAL_ALIGNMENT_CENTER, w - 28.0, 18, lines,
		Color(0.1, 0.08, 0.06))


## Kerronta- tai tilannelaatikko.
static func box(ui: Control, r: Rect2, col := Color(0.05, 0.04, 0.03, 0.8)) -> void:
	ui.draw_rect(r, col)
	ui.draw_rect(r, Color(1, 1, 1, 0.25), false, 1.0)


## Hahmon pään nyökkäys (syönti, laulu, hengitys): kaula eteen kulmalla a (rad).
static func nod(c: Node3D, a: float) -> void:
	c.set_override("neck_01", Vector3.RIGHT, a)
