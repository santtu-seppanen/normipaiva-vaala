extends Node
## Ympäristön taustaäänet väylällä "Ambience" (asetusten "Ympäristö"-säädin, vaimennus kuulokkeiden alla): linnut ja tuuli
## mökillä, kylä, kaupunki, ranta, yö ja sisätilojen humina. Paikka päätellään kamerasta (myös välikuvissa ja minipeleissä),
## joten tuntemattomassa lavastuksessa on hiljaista. Sama paikka soi kahtena eripituisena kerroksena, joiden voimakkuus
## vaeltaa hitaasti, jotta 20 s:n silmukka ei kuulu toistona. Lisäksi yksittäisiä lintuja ja ukkosta eri suunnista.

const Vaala := preload("res://scripts/vaala.gd")
const Kajaani := preload("res://scripts/kajaani.gd")

const HAIVE_DB := 18.0  # dB/s: paikan vaihtuessa vanha häipyy ja uusi nousee
const HILJAA := -60.0
const TASO_DB := 2.0  # kaikkien kerrosten korotus: luonto noin 14 dB puheen alla (mitattu äänityksestä mokkiaanet_nayte)
const TUTKI_S := 0.5
const NAYTTEET := [12.0, 30.0, 60.0]  # säteet, joilta maankäyttö luetaan kameran ympäriltä

## main.gd:n sisätilat: kenttä -> paikka (tasot()).
const SISATILAT := {
	"interior": "kauppa", "apteekki_int": "apteekki", "siitari_int": "baari", "taneli_int": "baari", "kbaari_int": "baari",
	"kirjasto_int": "kirjasto", "asema_int": "halli", "linja_int": "halli", "museo_int": "halli", "valjus_int": "halli",
	"urheilutalo_int": "halli", "mokki_int": "mokki_sisa", "kamppa_int": "asunto", "talo_int": "asunto",
}
## Retkien taskukohtaukset (retket.gd tunnus) -> paikka.
const RETKET := {
	"lampi": "ranta", "hanhikivi": "koski", "pyhakoski": "koski", "kajaani": "koski", "kalajoki": "meri", "manamansalo": "ranta",
	"kuhmo": "metsa", "hiidenportti": "metsa", "raate": "metsa", "varuskunta": "metsa",
}
## Yksittäiset äänet: [ääni, dB, paikat, tunnista, tuntiin, paino, vain veden lähellä].
const TAPAHTUMAT := [
	["kaki", 0.0, ["maaseutu", "metsa"], 4.0, 12.0, 2.0, false],
	["korppi", -2.0, ["maaseutu", "metsa"], 5.0, 21.0, 0.7, false],
	["lintu_kuikka", 0.0, ["maaseutu", "ranta"], 20.0, 6.0, 2.0, true],
	["kaakkuri", -2.0, ["maaseutu", "ranta"], 3.0, 9.0, 0.6, true],
	["lintu_lokki", -2.0, ["maaseutu", "ranta", "kyla", "meri"], 5.0, 22.0, 1.0, true],
	["lokit", -4.0, ["meri", "kyla", "kaupunki"], 6.0, 21.0, 1.0, true],
	["lintu_tiira", -4.0, ["maaseutu", "ranta", "meri"], 5.0, 21.0, 0.8, true],
	["sorsa", -4.0, ["maaseutu", "ranta", "kyla", "kaupunki"], 5.0, 22.0, 1.0, true],
	["peramoottori", -6.0, ["maaseutu", "ranta", "meri"], 9.0, 22.0, 0.5, true],  # vene menee kaukana järvellä (_vene)
]

const Loput := preload("res://scripts/loput.gd")
var game: Node  # main.gd
var _soi := {}  # ääni -> AudioStreamPlayer
var _kohde := {}  # ääni -> dB
var _tutki_t := 0.0
var _tapahtuma_t := 15.0
var _ukkonen_t := 8.0
var _aika := 0.0
## Viimeksi päätelty ympäristö (testit).
var tila := {"paikka": "", "vesi": INF, "metsa": 0.0, "rakennettu": 0.0, "sade": 0.0, "kello": 12.0,
	"vesi_a": 0.0}  # vesi_a = suunta lähimpään veteen


func _process(delta: float) -> void:
	if Loput.puuttuu():  # selain: äänet ovat vielä matkalla, ja karttojen vaiheiden välissä piirretään ruutuja
		return
	_aika += delta
	_tutki_t -= delta
	if _tutki_t <= 0.0:
		_tutki_t = TUTKI_S
		_tutki()
		_kohde = tasot(tila)
	for a: String in _kohde:
		if not _soi.has(a):
			var p := AudioStreamPlayer.new()
			p.bus = "Ambience"
			p.stream = Sfx.stream(a)
			p.volume_db = HILJAA
			add_child(p)
			p.play(randf() * maxf(p.stream.get_length() - 1.0, 0.0))
			_soi[a] = p
	var k := 0
	for a: String in _soi.keys():
		k += 1
		var p: AudioStreamPlayer = _soi[a]
		var db: float = _kohde.get(a, HILJAA)
		if db > HILJAA:
			db += TASO_DB + 2.5 * sin(_aika * TAU / (37.0 + 11.0 * (hash(a) % 5)) + float(hash(a) % 7))  # hidas vaellus
		p.volume_db = move_toward(p.volume_db, db, HAIVE_DB * delta)
		if p.volume_db <= HILJAA + 0.5 and not _kohde.has(a):
			p.queue_free()
			_soi.erase(a)
	_tapahtumat(delta)


## Mikä paikka kameran ympärillä on ja millaista maata lähellä.
func _tutki() -> void:
	var cam := get_viewport().get_camera_3d()
	tila.paikka = ""
	tila.vesi = INF
	tila.metsa = 0.0
	tila.rakennettu = 0.0
	tila.kello = fposmod(float(game.clock_min), 1440.0) / 60.0
	tila.sade = 0.0
	if cam == null:
		return
	var gp := cam.global_position
	var mk: Node3D = game.mokki
	var kaisua: Node = mk.get("kaisua") if mk != null else null
	var sade: float = kaisua.rain_amount if kaisua != null else 0.0
	for f: String in SISATILAT:
		var n: Variant = game.get(f)
		if _lahella(n, gp, 40.0):
			tila.paikka = SISATILAT[f]
			if f == "mokki_int":
				tila.sade = sade
			return
	if _lahella(game.get("retki_int"), gp, 600.0):
		tila.paikka = RETKET.get(String(game.get("_retki_id")) if String(game.get("_retki_id")) != "" else "varuskunta", "")
		return
	var kaj: Node3D = game.get("kajaani")
	if kaj != null and _maa(kaj, gp, Kajaani.WATER, Kajaani.FOREST, []):
		tila.paikka = "kaupunki"
		return
	var mt: Node = game.get("mopo_trip")
	var kartta: Node3D = mt.world if mt != null else null
	if kartta != null and _maa(kartta, gp, Vaala.WATER, Vaala.FOREST, [Vaala.YARD, Vaala.ROAD]):
		tila.paikka = "kyla" if mt.alue == "vaala" else "maaseutu"
		tila.sade = sade


func _lahella(n: Variant, gp: Vector3, r: float) -> bool:
	return n is Node3D and is_instance_valid(n) and (n as Node3D).is_inside_tree() and (n as Node3D).visible \
		and (n as Node3D).global_position.distance_to(gp) < r


## Maankäyttö pisteen ympäriltä kartan ruudukosta; epätosi, jos piste on kartan ulkopuolella.
func _maa(kartta: Node3D, gp: Vector3, vesi: int, metsa: int, rakennettu: Array) -> bool:
	if not kartta.is_inside_tree() or not kartta.visible or int(kartta._nx) <= 0:
		return false
	var p := kartta.to_local(gp)
	if not Rect2(kartta._x0, kartta._z0, kartta._nx * kartta._cell, kartta._nz * kartta._cell).has_point(Vector2(p.x, p.z)):
		return false
	var n := 0
	var m := 0
	var r := 0
	if kartta.code_at(p.x, p.z) == vesi:
		tila.vesi = 0.0
	for s: float in NAYTTEET:
		for i in 8:
			var a := TAU * i / 8.0 + s
			var c: int = kartta.code_at(p.x + cos(a) * s, p.z + sin(a) * s)
			n += 1
			if c == vesi:
				if s < float(tila.vesi):
					tila.vesi_a = a
				tila.vesi = minf(tila.vesi, s)
			elif c == metsa:
				m += 1
			elif c in rakennettu:
				r += 1
	tila.metsa = float(m) / n
	tila.rakennettu = float(r) / n
	return true


## Yön osuus 0..1: hämärä klo 22.30–23.30, aamu klo 3.30–4.30 (Vaalan kesäyö on lyhyt).
static func yo(kello: float) -> float:
	return smoothstep(22.5, 23.5, kello) if kello > 12.0 else 1.0 - smoothstep(3.5, 4.5, kello)


static func _db(x: float) -> float:
	return linear_to_db(clampf(x, 0.001, 1.0))


## Kerrokset ja tasot (dB) ympäristölle t (tila). Puhdas funktio: testataan ilman peliä (tools/testit/aanet.gd).
static func tasot(t: Dictionary) -> Dictionary:
	var out := {}
	var y := yo(t.kello)
	var lisaa := func(a: String, db: float) -> void:
		if db > -45.0:
			out[a] = maxf(db, out.get(a, HILJAA))
	var luonto := func(db: float, metsa: float) -> void:
		db -= 8.0 * float(t.sade)  # linnut hiljenevät sateella
		lisaa.call("tausta_kesailta_1", db + _db(1.0 - y))  # sama kesäinen linnunlaulu aamusta iltaan
		lisaa.call("tausta_kesailta_2", db - 3.0 + _db(1.0 - y))
		lisaa.call("tausta_yo_1", db + _db(y))
		lisaa.call("tausta_yo_2", db - 4.0 + _db(y))
		if metsa > 0.15:
			lisaa.call("tausta_metsa", db - 2.0 + _db(metsa))
	var ranta := func(db: float) -> void:
		lisaa.call("tausta_ranta_1", db)
		lisaa.call("tausta_ranta_2", db - 3.0)
	match String(t.paikka):
		"maaseutu":
			luonto.call(-12.0, t.metsa)
			if t.vesi < 100.0:
				ranta.call(-10.0 - 0.3 * float(t.vesi))
		"metsa":
			luonto.call(-14.0, 1.0)
		"ranta":
			luonto.call(-13.0, 0.3)
			ranta.call(-12.0)
		"meri":
			luonto.call(-20.0, 0.0)
			ranta.call(-7.0)
		"koski":
			luonto.call(-16.0, 0.0)
			lisaa.call("tausta_koski", -11.0)
		"kyla":
			var r: float = clampf(float(t.rakennettu) * 2.0, 0.0, 1.0)
			luonto.call(-14.0 - 3.0 * r, t.metsa)
			lisaa.call("tausta_kyla", -13.0 + _db(r) - 8.0 * y)
			if t.vesi < 100.0:
				ranta.call(-14.0 - 0.3 * float(t.vesi))
		"kaupunki":
			lisaa.call("tausta_kaupunki", -12.0 - 9.0 * y)
			lisaa.call("tausta_kyla", -18.0 - 6.0 * y)
			luonto.call(-22.0 + 8.0 * float(t.metsa), t.metsa)
		"kauppa":
			lisaa.call("tausta_kauppa", -10.0)
		"apteekki":
			lisaa.call("tausta_kauppa", -18.0)
		"baari":
			lisaa.call("tausta_baari", -13.0)
		"kirjasto":
			lisaa.call("tausta_kirjasto", -12.0)
		"halli":
			lisaa.call("tausta_kirjasto", -15.0)
		"asunto":
			lisaa.call("jaakaappi", -16.0)
		"mokki_sisa":
			lisaa.call("jaakaappi", -18.0)
			luonto.call(-26.0, 0.0)  # seinän läpi
			if t.sade > 0.02:
				lisaa.call("sade", -8.0 + _db(t.sade))  # peltikaton rummutus
	return out


## Yksittäinen lintu jostain suunnasta, ja sateella ukkonen kaukaa.
func _tapahtumat(delta: float) -> void:
	if tila.sade > 0.6 and tila.paikka in ["maaseutu", "kyla", "mokki_sisa"]:
		_ukkonen_t -= delta
		if _ukkonen_t <= 0.0:
			_ukkonen_t = randf_range(70.0, 160.0)
			_suunnasta("ukkonen", -4.0 if tila.paikka != "mokki_sisa" else -12.0, 20.0, 40.0)
	_tapahtuma_t -= delta
	if _tapahtuma_t > 0.0:
		return
	_tapahtuma_t = randf_range(18.0, 50.0)
	var e := arvo(tila, randf())
	if e.is_empty():
		return
	if e[0] == "peramoottori":
		_vene(e[1])
	else:
		_suunnasta(e[0], e[1], 30.0, 90.0)


## Arvottu tapahtuma ympäristöön t (u = 0..1), tai tyhjä.
static func arvo(t: Dictionary, u: float) -> Array:
	if t.sade > 0.3:
		return []
	var ok := []
	var summa := 0.0
	for e: Array in TAPAHTUMAT:
		var tunnissa: bool = t.kello >= e[3] and t.kello < e[4] if e[3] < e[4] else t.kello >= e[3] or t.kello < e[4]
		if t.paikka in e[2] and tunnissa and (not e[6] or t.vesi < 100.0 or t.paikka in ["ranta", "meri"]):
			ok.append(e)
			summa += float(e[5])
	u *= summa
	for e: Array in ok:
		u -= float(e[5])
		if u <= 0.0:
			return e
	return []


func _suunnasta(aani: String, db: float, lahin: float, kaukaisin: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var a := randf() * TAU
	var r := randf_range(lahin, kaukaisin)
	var p: AudioStreamPlayer3D = Sfx.soitin3d(Sfx.stream(aani), db, randf_range(0.97, 1.03))
	p.bus = "Ambience"
	p.unit_size = 25.0
	p.max_distance = 400.0
	add_child(p)
	p.global_position = cam.global_position + Vector3(cos(a) * r, randf_range(4.0, 14.0), sin(a) * r)
	p.finished.connect(p.queue_free)
	p.play()


## Perämoottorivene kulkee VENE_S sekuntia järvellä ohi: silmukka häivytetään sisään ja ulos ja lähde liikkuu.
const VENE_S := 45.0
func _vene(db: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var ulos := Vector3(cos(tila.vesi_a), 0, sin(tila.vesi_a))
	var sivu := ulos.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	var alku := cam.global_position + ulos * randf_range(110.0, 180.0)
	var p: AudioStreamPlayer3D = Sfx.soitin3d(Sfx.stream("peramoottori"), HILJAA, randf_range(0.92, 1.05))
	p.bus = "Ambience"
	p.unit_size = 25.0
	p.max_distance = 500.0
	add_child(p)
	p.global_position = alku - sivu * 160.0
	p.play()
	var tw := p.create_tween()
	tw.tween_property(p, "global_position", alku + sivu * 160.0, VENE_S)
	tw.parallel().tween_property(p, "volume_db", db, VENE_S * 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(p, "volume_db", HILJAA, VENE_S * 0.3).set_delay(VENE_S * 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(p.queue_free)
