extends Node3D
## Kaisuan torjunnasta läpi päässeet rakkareiden lennokit Vaalan keskustan yllä (main.gd _lennokit_vaalassa_tick): lentävät
## suoria linjoja K-Marketin ja torin yli matalalla, ja jokaisella ylilennolla putoaa jauhopussi, joka pölähtää valkoiseksi.
## Pussi tähdätään pelaajan lähelle, kun hän on keskustassa; osuma pölyttää (osuma: stressi). K-Marketin mummot kommentoivat.
## Solmu on vaala.gd:n lapsi (Vaalan paikallinen kehys).

signal viesti(teksti: String)
signal osuma

const Malli := preload("res://scripts/lennokki_malli.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const V := preload("res://scripts/vehicles.gd")
const B := preload("res://scripts/build.gd")

const KORKEUS := 31.0  # m keskustan maasta (puiden ja kattojen yllä)
const NOPEUS := 25.0
const PUOLIKAS := 260.0  # m: linja keskustan yli
const KESKUSTA_R := 170.0  # m: pussit tähdätään pelaajaan tätä lähempänä
const KOKO := 1.8
const OSUMA_R := 1.7
const HUUDOT := ["Taas ne rakkarit!", "Jauhoja! Mun uuelle takille!", "Kuka näitä vahtii?!", "Eikö Kaisualla ossata ampua?", "Hyi olkoon! Mokomat!"]

var maara := 1
var kohde: Node3D
var pusseja := 0
var _koneet: Array = []  # [solmu, linjan osuus -1…1, suunta, sivu, pudottanut]
var _pussit: Array = []  # [solmu, nopeus]
var _kerrottu := false
var _huuto := 0
var _kupla: Label3D
var _kupla_t := 0.0


func _keskus() -> Vector3:
	var vl := get_parent() as Node3D
	return vl.mummot.position if vl.get("mummot") != null else vl.siitari_door


func _ready() -> void:
	for i in maara:
		var m := Malli.luo(self, i + 1)
		(m.root as Node3D).scale = Vector3.ONE * KOKO
		var a: AudioStreamPlayer3D = Sfx.loop_on(m.root, "leikkuri", 4.0)
		a.pitch_scale = 1.45 + i * 0.12
		a.unit_size = 24.0
		a.max_distance = 420.0
		_koneet.append([m.root, -PUOLIKAS - i * 70.0, i * 1.1, 0.0, false])
		_uusi_linja(_koneet[i])
	_kupla = B.bubble(self, _keskus() + Vector3(0, 2.4, 0), Color.WHITE, 0.9)


## Uusi suora linja: eri suunnasta joka kerta, keskustan tai siellä olevan pelaajan yli.
func _uusi_linja(k: Array) -> void:
	k[2] = float(k[2]) + 2.2
	k[4] = false
	var c := _keskus()
	var p := c + Vector3(randf_range(-18, 18), 0, randf_range(-18, 18))
	if kohde != null and is_instance_valid(kohde):
		var l := (get_parent() as Node3D).to_local(kohde.global_position)
		if Vector2(l.x - c.x, l.z - c.z).length() < KESKUSTA_R:
			p = l + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	k[3] = p


func _process(delta: float) -> void:
	var c := _keskus()
	var vl := get_parent() as Node3D
	_kupla_t -= delta
	if _kupla_t <= 0.0:
		_kupla.text = ""
	for k: Array in _koneet:
		k[1] = float(k[1]) + NOPEUS * delta
		if k[1] > PUOLIKAS:
			k[1] = -PUOLIKAS
			_uusi_linja(k)
		var d := Vector3.FORWARD.rotated(Vector3.UP, k[2])
		var p: Vector3 = k[3] + d * float(k[1])
		p.y = c.y + KORKEUS
		var n: Node3D = k[0]
		n.position = p
		n.basis = Basis.looking_at(d, Vector3.UP).scaled(Vector3.ONE * KOKO)
		# Pussi irti niin, että se putoaa linjan keskelle (vapaa pudotus, vauhti koneesta).
		var aika := sqrt(2.0 * KORKEUS / 9.8)
		if not k[4] and k[1] > -NOPEUS * aika:
			k[4] = true
			_pudota(p - Vector3(0, 0.6, 0), d * NOPEUS)
			if not _kerrottu and kohde != null and vl.to_local(kohde.global_position).distance_to(c) < KESKUSTA_R:
				_kerrottu = true
				viesti.emit("Rakkareiden lennokit pörrää Vaalan yllä ja viskoo jauhopusseja. Kaisualla ne ois saanu alas.")
	for i in range(_pussit.size() - 1, -1, -1):
		var q: Array = _pussit[i]
		var n: Node3D = q[0]
		q[1] += Vector3.DOWN * 9.8 * delta
		n.position += q[1] * delta
		n.rotate_x(delta * 5.0)
		var maa: float = vl.h(n.position.x, n.position.z)
		if n.position.y <= maa + 0.15:
			_polahdys(Vector3(n.position.x, maa, n.position.z))
			n.queue_free()
			_pussit.remove_at(i)


func _pudota(p: Vector3, v: Vector3) -> void:
	pusseja += 1
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var paperi := V._mat("jauhopussi", Color(0.86, 0.8, 0.68), 0.0, 0.95)
	V.part(n, B.boxm(Vector3(0.26, 0.4, 0.18)), Vector3.ZERO, paperi)
	V.part(n, B.boxm(Vector3(0.2, 0.06, 0.1)), Vector3(0, 0.23, 0), paperi)
	V.part(n, B.boxm(Vector3(0.265, 0.13, 0.185)), Vector3(0, 0.02, 0), V._mat("jauhopussi_raita", Color(0.15, 0.3, 0.6), 0.0, 0.9))
	_pussit.append([n, v])


func _polahdys(p: Vector3) -> void:
	Roiskeet.polly3d(self, p + Vector3(0, 0.3, 0), Color(0.97, 0.96, 0.93, 0.75), 46, 4.5, 0.9, false, -0.6, 2.4)
	Roiskeet.palat3d(self, p + Vector3(0, 0.2, 0), Color(0.86, 0.8, 0.68), 10, 3.0, Vector3(0.09, 0.01, 0.07))
	var j := Roiskeet.tahra(Color(0.95, 0.94, 0.9, 0.85))
	add_child(j)
	j.position = p + Vector3(0, 0.03, 0)
	j.rotation.x = -PI / 2.0
	j.scale = Vector3.ONE * 2.6
	get_tree().create_timer(40.0).timeout.connect(j.queue_free)
	Sfx.play_at((get_parent() as Node3D).to_global(p), "body_fall", 2.0, 1.2)
	if kohde != null and is_instance_valid(kohde):
		var l := (get_parent() as Node3D).to_local(kohde.global_position)
		if Vector2(l.x - p.x, l.z - p.z).length() < OSUMA_R:
			osuma.emit()
			viesti.emit("Jauhopussi! Oot valkonen ku munkki.")
	var c := _keskus()
	if Vector2(p.x - c.x, p.z - c.z).length() < 60.0 and _kupla_t <= -4.0:
		_kupla.text = HUUDOT[_huuto % HUUDOT.size()]
		_huuto += 1
		_kupla_t = 3.0
