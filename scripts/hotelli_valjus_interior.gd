extends Node3D
## Hotelli Valjus (Kauppakatu 20, Kajaani) sisältä: aula ja vuokrattu huone yhdessä näkymässä. Aula (-X): viininpunainen
## kokolattiamatto, tummanruskea puupaneeli, vastaanottotiski takaseinällä (vastaanottovirkailija, avainteline,
## soittokello, HOTELLI VALJUS -kyltti), nahkasohva ja ruukkukasvi, esiteteline ja sanomalehdet; ulko-ovi edessä.
## Huone (+X, väliseinän oviaukon takana): vihreä matto, parisänky tyynyineen, yöpöydät lamppuineen, kaappi,
## kirjoituspöytä puhelimineen, 90-luvun putkitelevisio ja ikkuna verhoineen. Sänkyyn pääsee vasta, kun huone on
## maksettu vastaanotolla (has_key).
## Kävely player_walker.gd:llä ylhäältä kuvattuna (kamera +Z:n puolelta). Paikallinen +Z = ulko-oven puoli (matala
## etuseinä), -Z = takaseinä (vastaanotto, sänky), -X = aula, +X = huone.
## main.gd: tila "in_valjus", vastaanotto -> keskustelu "valjus", sänky -> yö (päivä vaihtuu Kajaanissa), ovi -> ulos.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")

const HALF := Vector2(9.0, 5.5)
const WALL_H := 3.4
const SPLIT_X := 2.5  # väliseinä aulan ja huoneen välissä
const GAP := Vector2(0.9, 2.5)  # oviaukko väliseinässä (z-väli)
const SISA := Vector2(8.88, 5.38)  # seinien sisäpinnat
const VALI := 0.14  # väliseinän puolipaksuus (kummallakin puolella oma seinä)
const AULA_X := (SPLIT_X - VALI - SISA.x) / 2.0  # aulan ja huoneen keskikohdat ja puolileveydet
const AULA_W := (SPLIT_X - VALI + SISA.x) / 2.0
const HUONE_X := (SPLIT_X + VALI + SISA.x) / 2.0
const HUONE_W := (SISA.x - SPLIT_X - VALI) / 2.0
const AULA_IKKUNAT := [[-0.9, 1.6, 1.35, 0.95], [1.6, 1.6, 1.35, 0.95]]  # vasen seinä: [z, leveys, korkeus, alareuna]
const HUONE_IKKUNA := [-3.5, 1.6, 1.35, 0.95]  # oikea seinä
const AAMIAINEN_X := 0.9  # aamiaishuoneen ovi takaseinässä
const KYLPY_Z := 1.6  # kylpyhuoneen ovi oikeassa seinässä
const ETEEN := Vector3(0, 0, 1)
const VAS := Vector3(1, 0, 0)  # vasemman seinän esineiden etu
const OIK := Vector3(-1, 0, 0)
const WOOD := Color(0.32, 0.19, 0.1)
const BRASS := Color(0.85, 0.7, 0.3)
const VALJUS_BLUE := Color(0.12, 0.25, 0.62)  # hotelli VALJUS -kyltin sininen (Commons 1989)

var spot := ""
var has_key := false  # huone maksettu: sänkyyn saa mennä
var spots := {
	"ovi": [Vector3(-6.0, 0, 4.9), "[E] Ulos Kauppakadulle"],
	"vastaanotto": [Vector3(-4.0, 0, -3.3), "[E] Vastaanotto: huone yöksi"],
	"sanky": [Vector3(6.0, 0, -1.2), "[E] Sänky (huone pitää maksaa ensin vastaanotolla)"],
}
const AMBIENT := ["Aamiainen tarjoillaan kuudesta yhdeksään.", "Sauna lämpiää vain pyynnöstä.",
	"Avain tiskille, kun lähdette.", "Kuka tähän aikaan vielä soittaa?", "Huone kaksi-yksi-neljä, toinen kerros... eiku tuossa."]

signal exited(where: String)
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var built := false
var clerk: Node3D
var _enter_frame := -1
var _bubbles := {}
var _chat_t := 7.0
var _ikkunat: Array = []
var _kello: Node3D


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_lobby()
	_build_desk()
	_build_guest_room()
	S.yhdista(self)
	_build_people()
	walker = Walker.new()
	walker.alusta = "carpet"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]
	add_child(walker)


func enter() -> void:
	ensure_built()
	for who in _bubbles:
		_bubbles[who].text = ""
	S.paivita_taivas(_ikkunat, S.kello_min(self))
	S.aseta_kello(_kello, S.kello_min(self))
	active = true
	busy = false
	_enter_frame = Engine.get_process_frames()
	walker.position = (spots.ovi[0] as Vector3) + Vector3(0, 0, -1.0)
	walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	walker.activate()


## Aamu hotellissa: pelaaja herää huoneesta, sängyn vierestä (nukkumisen jälkeen avain palautuu).
func enter_room() -> void:
	enter()
	walker.position = (spots.sanky[0] as Vector3) + Vector3(-1.2, 0, 0.4)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, 0.3))


func leave() -> void:
	active = false
	if walker != null:
		walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(who: Node3D, text: String, t := 3.6) -> void:
	if not _bubbles.has(who):
		return
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)


func _process(delta: float) -> void:
	if not built:
		return
	spots.sanky[1] = "[E] Sänky: nuku (päivä päättyy)" if has_key else "[E] Sänky (huone pitää maksaa ensin vastaanotolla)"
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text == "":
			continue
		var left: float = b.get_meta("t") - delta
		b.set_meta("t", left)
		if left <= 0.0:
			b.text = ""
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	_chat_t -= delta
	if _chat_t <= 0.0:
		_chat_t = randf_range(12.0, 20.0)
		say(clerk, AMBIENT.pick_random())
	var p := walker.position
	var best := ""
	var bd := 1.6
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	spot = best
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit("ovi")
	else:
		acted.emit(best)


# --- Rakennus ---------------------------------------------------------------------

## Aula ja huone 214: kaksi huonetta vierekkäin (kummallakin omat seinät), välissä oviaukko. Etuseinä on matala (kamera).
func _build_room() -> void:
	var syv := SISA.y
	var oviaukko := [GAP.x + syv, GAP.y + syv, 0.0, 2.2]
	var aukko := func(q: Array) -> Array: return [q[0] + syv - q[1] / 2.0, q[0] + syv + q[1] / 2.0, q[3], q[3] + q[2]]
	var dx: float = spots.ovi[0].x
	# Aula: viininpunainen kokolattiamatto kultapilkuin, tumma puupaneeli ja kermanvalkoinen kuviotapetti.
	var aula := Node3D.new()
	aula.name = "Aula"
	aula.position.x = AULA_X
	add_child(aula)
	var ts := K.tapetti(Color(0.88, 0.82, 0.68), Color(0.8, 0.7, 0.5), Color(0.72, 0.58, 0.36), 1, 0.34, 0.12, 1.0, WOOD.lightened(0.05))
	ts.set_shader_parameter("paneeli_laji", 1)
	var ax := func(x: float) -> float: return x - AULA_X + AULA_W
	S.huone(aula, Vector2(AULA_W, syv), WALL_H, K.lattia(7, Color(0.37, 0.09, 0.14), Color(0.66, 0.48, 0.24), 0.42), ts, {
		"taka": [[ax.call(AAMIAINEN_X) - 0.5, ax.call(AAMIAINEN_X) + 0.5, 0.0, 2.1]],
		"vasen": AULA_IKKUNAT.map(aukko), "oikea": [oviaukko],
		"etu": [[ax.call(dx) - 1.0, ax.call(dx) + 1.0, 0.0, S.ETU_H]]}, WOOD.darkened(0.25))
	var vt := Vector2(-AULA_W, -syv)
	var ot := Vector2(AULA_W, -syv)
	var oe := Vector2(AULA_W, syv)
	var ve := Vector2(-AULA_W, syv)
	var lista_ikk := AULA_IKKUNAT.map(func(q: Array) -> Array: return [syv - q[0] - q[1] / 2.0 - 0.08, syv - q[0] + q[1] / 2.0 + 0.08])
	S.lista(aula, vt, ot, 0.98, 0.055, 0.03, WOOD.lightened(0.1), [[ax.call(AAMIAINEN_X) - 0.6, ax.call(AAMIAINEN_X) + 0.6]])
	S.lista(aula, ot, oe, 0.98, 0.055, 0.03, WOOD.lightened(0.1), [[oviaukko[0] - 0.1, oviaukko[1] + 0.1]])
	S.lista(aula, ve, vt, 0.98, 0.055, 0.03, WOOD.lightened(0.1), lista_ikk)
	for k in 3:
		S.lista(aula, [vt, ot, ve][k], [ot, oe, vt][k], WALL_H - 0.09, 0.09, 0.05, WOOD)
	# Huone 214: vihreä matto ja vaalea raitatapetti.
	var huone := Node3D.new()
	huone.name = "Huone 214"
	huone.position.x = HUONE_X
	add_child(huone)
	S.huone(huone, Vector2(HUONE_W, syv), WALL_H, K.lattia(7, Color(0.24, 0.35, 0.31), Color(0.42, 0.5, 0.4), 0.3),
		K.tapetti(Color(0.87, 0.85, 0.76), Color(0.74, 0.77, 0.66), Color(0.82, 0.68, 0.6), 1, 0.2, 0.1), {
		"vasen": [oviaukko],
		"oikea": [aukko.call(HUONE_IKKUNA), [KYLPY_Z + syv - 0.45, KYLPY_Z + syv + 0.45, 0.0, 2.05]]}, Color(0.9, 0.88, 0.82))
	for k in 3:
		var a: Vector2 = [Vector2(-HUONE_W, -syv), Vector2(HUONE_W, -syv), Vector2(-HUONE_W, syv)][k]
		var b: Vector2 = [Vector2(HUONE_W, -syv), Vector2(HUONE_W, syv), Vector2(-HUONE_W, -syv)][k]
		S.lista(huone, a, b, WALL_H - 0.06, 0.06, 0.04, Color(0.93, 0.92, 0.87))
	# Oviaukon karmit molempien seinien läpi, kynnys ja ovilehdet auki huoneen puolella.
	var gz := (GAP.x + GAP.y) / 2.0
	var gl := GAP.y - GAP.x
	for sz: float in [-1.0, 1.0]:
		S.puu(self, Vector3(0.33, 2.24, 0.05), Vector3(SPLIT_X, 1.12, gz + sz * (gl / 2.0 + 0.0)), WOOD)
		var lehti := Node3D.new()
		lehti.name = "Ovilehti"
		lehti.position = Vector3(SPLIT_X + VALI + 0.035, 0, gz + sz * (gl + gl / 2.0 + 0.09) / 2.0)
		add_child(lehti)
		S.puu(lehti, Vector3(0.042, 2.12, gl / 2.0 - 0.02), Vector3(0, 1.08, 0), WOOD.lightened(0.06))
		for y: float in [0.6, 1.52]:
			S.puu(lehti, Vector3(0.008, 0.72, gl / 2.0 - 0.22), Vector3(0.024, y, 0), WOOD.lightened(0.14))
		S.osa(lehti, B.cyl(0.028, 0.028, 0.05, 18), Vector3(0.045, 1.03, sz * (gl / 4.0 - 0.07)), Ravintola.messinki(), Vector3(0, 0, 90))
	S.puu(self, Vector3(0.33, 0.05, gl + 0.05), Vector3(SPLIT_X, 2.225, gz), WOOD)
	S.puu(self, Vector3(0.3, 0.016, gl), Vector3(SPLIT_X, 0.008, gz), WOOD.darkened(0.2))
	_opaste("HUONE 214  →", Vector3(SPLIT_X - VALI - 0.02, 2.52, gz), OIK, VALJUS_BLUE, 0.18, 28)
	_huonenumero("214", Vector3(SPLIT_X - VALI, 1.62, GAP.x - 0.24), OIK)
	_huonenumero("214", Vector3(SPLIT_X + VALI, 1.62, GAP.y + 1.0), VAS)
	# Ulko-ovi, ikkunat ja ovet.
	S.aseta(self, S.etuovi(2.0, WOOD.darkened(0.1), "ULOS"), Vector3(dx, 0, SISA.y), Vector3(0, 0, -1))
	for q: Array in AULA_IKKUNAT:
		_ikkuna(q, Vector3(-SISA.x, q[3], q[0]), VAS, Color(0.4, 0.1, 0.13))
	_ikkuna(HUONE_IKKUNA, Vector3(SISA.x, HUONE_IKKUNA[3], HUONE_IKKUNA[0]), OIK, Color(0.7, 0.42, 0.2))
	S.aseta(self, S.ovi(1.0, 2.1, 1, WOOD.lightened(0.1), WOOD, {"maalattu": false}), Vector3(AAMIAINEN_X, 0, -SISA.y))
	S.este(self, Vector3(1.1, 2.1, 0.14), Vector3(AAMIAINEN_X, 1.05, -SISA.y - 0.07))
	_opaste("AAMIAISHUONE", Vector3(AAMIAINEN_X, 2.42, -SISA.y + 0.02), ETEEN, VALJUS_BLUE, 0.16, 26)
	S.aseta(self, S.ovi(0.9, 2.05, 0, Color(0.88, 0.87, 0.82), Color(0.9, 0.89, 0.85), {"kyltti": "KYLPYHUONE", "kyltti_koko": 13}), Vector3(SISA.x, 0, KYLPY_Z), OIK)
	S.este(self, Vector3(0.14, 2.05, 1.0), Vector3(SISA.x + 0.07, 1.02, KYLPY_Z))
	S.aseta(self, S.sahko(1), Vector3(SISA.x, 1.1, KYLPY_Z + 0.68), OIK)
	# Valaistus: aulassa lämmin, huoneessa himmeämpi.
	for q: Array in [[Vector3(-5.6, 2.8, -0.6), 0.85, 9.0], [Vector3(-0.6, 2.8, 1.2), 0.6, 8.0], [Vector3(5.9, 2.7, 0.6), 0.6, 8.0]]:
		S.valo(self, q[0], Color(1.0, 0.88, 0.7), q[1], q[2]).light_specular = 0.2


## Ikkuna verhoineen ja pattereineen. q = [z, leveys, korkeus, alareuna].
func _ikkuna(q: Array, at: Vector3, etu: Vector3, verho: Color) -> void:
	var ik := S.ikkuna(q[1], q[2], 2, 1, Color(0.95, 0.94, 0.9), {"maisema": "katu"})
	S.aseta(self, ik, at, etu)
	_ikkunat.append(ik)
	S.aseta(self, S.verhot(q[1], q[2], K.kangas(verho, 5), 0.3, 0.34, Color(0.72, 0.55, 0.26)), at, etu)
	S.aseta(self, K.patteri(q[1] * 0.75), Vector3(at.x, 0, at.z), etu)


func _opaste(teksti: String, at: Vector3, etu: Vector3, pohja: Color, korkeus: float, koko: int, vari := Color.WHITE) -> void:
	var ky := B.sign_plate(self, teksti, pohja, vari, korkeus, koko, vari, "funkis", {"ruuvit": 0.0, "kuluma": 0.2})
	ky.position = at  # kyltti on jo huoneen lapsi
	ky.rotation.y = atan2(etu.x, etu.z)


## Messinkinen huoneen numero seinässä tai ovessa.
func _huonenumero(numero: String, at: Vector3, etu: Vector3) -> void:
	var n := Node3D.new()
	S.aseta(self, n, at, etu)
	S.laatikko(n, Vector3(0.2, 0.1, 0.008), Vector3(0, 0, 0.004), Ravintola.messinki())
	S.laatikko(n, Vector3(0.186, 0.086, 0.002), Vector3(0, 0, 0.0085), B.mat(Color(0.14, 0.1, 0.07)))
	S.teksti(n, numero, Vector3(0, 0, 0.011), 9, Color(0.96, 0.82, 0.42))


## Vastaanotto takaseinällä: puinen tiski kivikannella, soittokello, vieraskirja, puhelin, pääte ja esitteet; takana avaintaulu,
## alakaappi ja HOTELLI VALJUS -kyltti (sininen levy, kuten julkisivun kyltti kuvassa 1989).
func _build_desk() -> void:
	var tx := -4.0
	var tz := -3.9
	S.aseta(self, Ravintola.tiski(4.2, 0.8, 1.05, WOOD.lightened(0.04), WOOD, false), Vector3(tx, 0, tz))
	S.laatikko(self, Vector3(4.36, 0.022, 0.9), Vector3(tx, 1.116, tz + 0.02), K.emali(Color(0.83, 0.8, 0.74)))
	S.aseta(self, Ravintola.alakaappi(3.6, 0.86, 0.34, false, WOOD.lightened(0.04)), Vector3(tx, 0, -SISA.y))
	var y := 1.127
	var e := S.Era.new()
	# Soittokello
	var kello := Vector3(tx + 1.1, y, tz + 0.22)
	S.osa(self, B.cyl(0.05, 0.055, 0.015, 24), kello + Vector3(0, 0.0075, 0), Ravintola.musta(0.4))
	S.osa(self, B.sphere(0.045, 20), kello + Vector3(0, 0.022, 0), Ravintola.messinki()).scale.y = 0.72
	S.osa(self, B.cyl(0.006, 0.006, 0.02, 8), kello + Vector3(0, 0.06, 0), Ravintola.messinki())
	S.osa(self, B.cyl(0.011, 0.011, 0.005, 12), kello + Vector3(0, 0.07, 0), Ravintola.messinki())
	# Matkustajailmoitukset nahkakansiossa ja kynä jalustassa
	var kirja := Vector3(tx + 0.35, y, tz + 0.18)
	e.laatikko(Vector3(0.5, 0.014, 0.34), kirja + Vector3(0, 0.007, 0), Color(0.12, 0.16, 0.34))
	for sx: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.21, 0.004, 0.297), kirja + Vector3(sx * 0.118, 0.016, 0), Color(0.96, 0.95, 0.9))
		for i in 8:
			e.laatikko(Vector3(0.17 if i % 3 != 1 else 0.11, 0.0004, 0.004), kirja + Vector3(sx * 0.118 - (0.0 if i % 3 != 1 else 0.03), 0.0183, -0.11 + i * 0.03), Color(0.35, 0.37, 0.45))
	e.lierio(0.03, 0.034, 0.014, kirja + Vector3(0.33, 0.007, -0.06), Color(0.1, 0.1, 0.11), Vector3.ZERO, 18)
	e.lierio(0.0045, 0.0035, 0.15, kirja + Vector3(0.345, 0.082, -0.06), Color(0.82, 0.66, 0.3), Vector3(0, 0, -14), 8)
	# Luottokorttien höylä ja kuitit
	var hoyla := Vector3(tx - 0.55, y, tz + 0.1)
	e.laatikko(Vector3(0.14, 0.02, 0.27), hoyla + Vector3(0, 0.01, 0), Color(0.55, 0.56, 0.58))
	e.laatikko(Vector3(0.1, 0.004, 0.2), hoyla + Vector3(0, 0.022, 0.01), Color(0.95, 0.94, 0.9))
	e.laatikko(Vector3(0.15, 0.03, 0.05), hoyla + Vector3(0, 0.034, -0.08), Color(0.12, 0.12, 0.13))
	# Kukkamaljakko
	var ma := Vector3(tx - 1.85, y, tz + 0.05)
	e.lierio(0.035, 0.055, 0.2, ma + Vector3(0, 0.1, 0), Color(0.16, 0.26, 0.55), Vector3.ZERO, 18)
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		var k := ma + Vector3(cos(a) * (0.05 + 0.035 * (i % 3)), 0.36 + 0.045 * ((i * 2) % 3), sin(a) * (0.05 + 0.035 * (i % 3)))
		B.tube(self, ma + Vector3(cos(a) * 0.02, 0.19, sin(a) * 0.02), k, 0.0035, Color(0.22, 0.42, 0.18))
		e.pallo(0.032, k, [Color(0.93, 0.9, 0.84), Color(0.85, 0.3, 0.35), Color(0.95, 0.75, 0.3)][i % 3], Vector3(1, 0.72, 1))
		e.pallo(0.012, k + Vector3(0, 0.019, 0), Color(0.75, 0.55, 0.15))
	S.aseta(self, K.puhelin(Color(0.8, 0.77, 0.68)), Vector3(tx - 1.15, y, tz - 0.08), Vector3(0, 0, -1))
	S.aseta(self, S.paate(Color(1.0, 0.7, 0.25)), Vector3(tx + 1.65, y, tz - 0.05), Vector3(0, 0, -1))
	# Esitteet pöytätelineessä asiakkaan puolella
	for i in 3:
		var p := Vector3(tx - 0.95 - i * 0.13 + 0.1, y, tz + 0.3)
		e.laatikko(Vector3(0.11, 0.2, 0.012), p + Vector3(0, 0.105, 0), [Color(0.2, 0.42, 0.66), Color(0.86, 0.72, 0.24), Color(0.3, 0.52, 0.32)][i], Vector3(-14, 0, 0))
		e.laatikko(Vector3(0.09, 0.05, 0.002), p + Vector3(0, 0.15, -0.0045), Color(0.96, 0.95, 0.9), Vector3(-14, 0, 0))
		e.laatikko(Vector3(0.118, 0.06, 0.05), p + Vector3(0, 0.03, -0.004), Color(0.7, 0.74, 0.78))
	_avaintaulu(e, Vector3(tx, 1.9, -SISA.y))
	e.valmis(self, "Vastaanoton tavarat")
	_opaste("HOTELLI VALJUS", Vector3(tx, 3.0, -SISA.y + 0.03), ETEEN, VALJUS_BLUE, 0.4, 64)
	_opaste("VASTAANOTTO · RECEPTION", Vector3(tx, 2.62, -SISA.y + 0.03), ETEEN, Color(0.97, 0.97, 0.94), 0.16, 25, VALJUS_BLUE)
	_kello = S.kello(0.2, S.kello_min(self), Color(0.72, 0.55, 0.26))
	S.aseta(self, _kello, Vector3(-1.3, 2.45, -SISA.y))


## Avaintaulu: lokerot 201–208, 209–216 ja 301–308, numero, koukku ja avain painavassa messinkiperässä. Huoneen 214 avain puuttuu,
## kunnes se palautetaan (vuokrattava huone); osassa lokeroista postia.
func _avaintaulu(e: S.Era, at: Vector3) -> void:
	var w := 2.5
	var h := 1.02
	var c := WOOD.lightened(0.02)
	S.puu(self, Vector3(w, h, 0.024), at + Vector3(0, 0, 0.012), c.darkened(0.2))
	for i in 9:
		S.puu(self, Vector3(0.02, h, 0.1), at + Vector3(-w / 2.0 + i * w / 8.0, 0, 0.05), c)
	for i in 4:
		S.puu(self, Vector3(w + 0.03, 0.022, 0.11), at + Vector3(0, -h / 2.0 + i * h / 3.0, 0.055), c)
	for r in 3:
		for s in 8:
			var numero: int = [201, 209, 301][r] + s
			var p := at + Vector3(-w / 2.0 + (s + 0.5) * w / 8.0, h / 2.0 - (r + 0.5) * h / 3.0, 0.025)
			e.laatikko(Vector3(0.09, 0.04, 0.003), p + Vector3(0, 0.12, 0.001), Ravintola.MESSINKI)
			S.teksti(self, str(numero), p + Vector3(0, 0.12, 0.004), 5, Color(0.1, 0.07, 0.04))
			e.lierio(0.004, 0.004, 0.03, p + Vector3(0, 0.07, 0.013), Ravintola.MESSINKI, Vector3(90, 0, 0), 8)
			if numero != 214 and (r * 8 + s) % 7 != 5:
				e.laatikko(Vector3(0.026, 0.02, 0.003), p + Vector3(0, 0.054, 0.02), Color(0.75, 0.76, 0.78))
				e.laatikko(Vector3(0.01, 0.065, 0.003), p + Vector3(0, 0.02, 0.02), Color(0.75, 0.76, 0.78))
				var vino := 7.0 - float((r * 5 + s * 3) % 14)
				e.lierio(0.016, 0.022, 0.075, p + Vector3(0.012 + vino * 0.0006, -0.05, 0.024), Ravintola.MESSINKI.darkened(0.08), Vector3(0, 0, vino), 14)
				e.pallo(0.0225, p + Vector3(0.012 + vino * 0.001, -0.087, 0.024), Ravintola.MESSINKI.darkened(0.12), Vector3(1, 0.55, 1))
			if (r * 8 + s) % 6 == 2:
				e.laatikko(Vector3(0.2, 0.12, 0.002), p + Vector3(0.0, -0.09, 0.05), Color(0.96, 0.95, 0.9), Vector3(-10, 0, 4))
				e.laatikko(Vector3(0.026, 0.03, 0.001), p + Vector3(0.07, -0.06, 0.0475), Color(0.7, 0.25, 0.2), Vector3(-10, 0, 4))


## Aula: nahkasohva ja -tuoli sohvapöydän ääressä, jalkalamppu, kasvit, esitteet, taulut, naulakko, puhelin ja matkatavarakärry.
func _build_lobby() -> void:
	var nahka := Color(0.3, 0.15, 0.09)
	# Matto oleskeluryhmän alla: tummansininen reunus ja viininpunainen ruutukeskus.
	var mk := Vector3(-5.75, 0.0, -0.35)
	S.laatikko(self, Vector3(3.7, 0.012, 2.7), mk + Vector3(0, 0.006, 0), K.kangas(Color(0.12, 0.15, 0.28), 0, Color(0.2, 0.22, 0.36), Color(0.08, 0.1, 0.2), 0.03))
	S.laatikko(self, Vector3(3.4, 0.012, 2.4), mk + Vector3(0, 0.008, 0), K.kangas(Color(0.74, 0.62, 0.42), 5))
	S.laatikko(self, Vector3(3.3, 0.012, 2.3), mk + Vector3(0, 0.01, 0), K.kangas(Color(0.5, 0.16, 0.16), 4, Color(0.8, 0.66, 0.42), Color(0.16, 0.2, 0.36), 0.32))
	for s: float in [-1.0, 1.0]:  # hapsut
		S.laatikko(self, Vector3(0.07, 0.004, 2.66), mk + Vector3(s * 1.88, 0.003, 0), K.kangas(Color(0.8, 0.74, 0.6), 1, Color(0.5, 0.42, 0.32), Color(0.6, 0.55, 0.42), 0.02))
	S.aseta(self, Ravintola.nahkasohva(2.45, 3, nahka), Vector3(-6.2, 0.014, 1.08), Vector3(0, 0, -1))
	S.aseta(self, Ravintola.nahkasohva(0.98, 1, nahka), Vector3(-3.55, 0.0, -0.5), OIK)
	S.aseta(self, Ravintola.sohvapoyta(Vector2(1.15, 0.62), WOOD), Vector3(-6.2, 0.014, -0.7))
	var py := 0.476
	S.aseta(self, S.lehtipino(5, 6), Vector3(-6.5, py, -0.72))
	var e := S.Era.new()
	Ravintola.tuhkakuppi(e, Vector3(-6.02, py, -0.84), 12)
	Ravintola.kahvikuppi(e, Vector3(-5.82, py, -0.55), 30.0)
	S.aseta(self, S.varjostinlamppu(1.55, 0.21), Vector3(-7.85, 0, 1.0))
	S.valo(self, Vector3(-7.7, 1.5, 0.8), Color(1.0, 0.82, 0.55), 0.35, 3.0).light_specular = 0.1
	# Kasvit
	S.aseta(self, S.lattiakasvi(0, 1.75, 21, Color(0.62, 0.36, 0.24)), Vector3(1.75, 0, 4.7))
	S.aseta(self, S.lattiakasvi(1, 1.6, 22, Color(0.86, 0.84, 0.78)), Vector3(-0.35, 0, -4.95))
	# Vasen seinä: esitteet, lamppu, naulakko ja sateenvarjoteline.
	S.aseta(self, S.esiteteline(3, 4, 11), Vector3(-SISA.x, 1.45, -2.75), VAS)
	S.aseta(self, K.naulakko(5, Color(0.42, 0.36, 0.28), WOOD), Vector3(-SISA.x, 1.72, 3.55), VAS)
	for z: float in [-3.45, 0.35, 2.75]:
		S.aseta(self, K.seinalamppu(1), Vector3(-SISA.x, 1.95, z), VAS)
	var st := Vector3(-8.55, 0, 4.55)
	S.osa(self, B.cyl(0.13, 0.11, 0.5, 24), st + Vector3(0, 0.25, 0), Ravintola.messinki())
	S.osa(self, B.cyl(0.118, 0.118, 0.004, 24), st + Vector3(0, 0.499, 0), B.mat(Color(0.05, 0.04, 0.03)))
	for q: Array in [[Color(0.08, 0.08, 0.1), Vector3(-0.04, 0, 0.03), 5.0], [Color(0.42, 0.1, 0.12), Vector3(0.05, 0, -0.02), -7.0]]:
		e.lierio(0.03, 0.012, 0.55, st + q[1] + Vector3(0, 0.52, 0), q[0], Vector3(q[2], 0, q[2]), 10)
		e.lierio(0.009, 0.009, 0.14, st + q[1] * 1.3 + Vector3(0, 0.85, 0), Color(0.36, 0.2, 0.1), Vector3(q[2], 0, q[2]), 10)
		e.lierio(0.012, 0.012, 0.07, st + q[1] * 1.45 + Vector3(0.028, 0.92, 0), Color(0.36, 0.2, 0.1), Vector3(q[2], 0, 80), 10)
	# Takaseinä: maisemataulu, vanha kuva ja sammutin.
	S.aseta(self, Ravintola.taulu(0, Vector2(1.35, 0.85), Color(0.55, 0.4, 0.16)), Vector3(-7.5, 1.95, -SISA.y))
	S.aseta(self, S.sammutin(), Vector3(-0.35 + 2.35, 0.55, -SISA.y))
	# Väliseinä: kolikkopuhelin, puhelinhylly, taulut ja lamput.
	var vx := SPLIT_X - VALI
	S.aseta(self, S.kolikkopuhelin(Color(0.2, 0.32, 0.6)), Vector3(vx, 1.45, -0.55), OIK)
	S.aseta(self, Ravintola.taulu(2, Vector2(0.95, 0.65), Color(0.45, 0.3, 0.14)), Vector3(vx, 1.8, -2.4), OIK)
	S.aseta(self, Ravintola.taulu(3, Vector2(0.75, 0.52), Color(0.45, 0.3, 0.14)), Vector3(vx, 1.85, 3.6), OIK)
	for z: float in [-1.45, -3.35, 4.4]:
		S.aseta(self, K.seinalamppu(1), Vector3(vx, 1.95, z), OIK)
	# Senkki taulun alla: kahvitarjotin ja lehdet.
	var senkki := Vector3(vx, 0, -2.4)
	S.aseta(self, Ravintola.alakaappi(1.5, 0.8, 0.4, false, WOOD.lightened(0.04)), senkki, OIK)
	S.aseta(self, K.kahvinkeitin(), senkki + Vector3(-0.2, 0.8, -0.5), OIK)
	e.laatikko(Vector3(0.3, 0.012, 0.44), senkki + Vector3(-0.21, 0.808, 0.0), Color(0.55, 0.42, 0.2))
	for i in 4:
		var kp := senkki + Vector3(-0.28 + 0.14 * (i % 2), 0.814, -0.11 + 0.2 * floorf(i / 2.0))
		e.lierio(0.04, 0.03, 0.065, kp + Vector3(0, 0.033, 0), Color(0.95, 0.94, 0.9), Vector3.ZERO, 16)
	S.aseta(self, S.lehtipino(4, 9), senkki + Vector3(-0.21, 0.8, 0.5), OIK)
	e.valmis(self, "Aulan tavarat")
	_matkatavarakarry(Vector3(-8.05, 0, -4.55))
	S.aseta(self, S.matkalaukku(Vector3(0.6, 0.42, 0.18), Color(0.45, 0.26, 0.14), 1), Vector3(-1.45, 0, -3.35), Vector3(0.2, 0, 1).normalized())
	S.aseta(self, S.poistumiskyltti(), Vector3(-SISA.x, 2.75, 4.4), VAS)


## Hotellin matkatavarakärry: messinkikaaret, matolla päällystetty alusta, vaatetanko ja kaksi laukkua.
func _matkatavarakarry(at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Matkatavarakarry"
	S.aseta(self, n, at)
	var mes := Ravintola.messinki()
	var w := 0.95
	var d := 0.55
	S.laatikko(n, Vector3(w, 0.05, d), Vector3(0, 0.19, 0), K.puu(WOOD, 0))
	S.laatikko(n, Vector3(w - 0.03, 0.012, d - 0.03), Vector3(0, 0.22, 0), K.kangas(Color(0.45, 0.08, 0.12), 5))
	for sz: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(w + 0.02, 0.055, 0.012), Vector3(0, 0.19, sz * d / 2.0), mes)
		S.laatikko(n, Vector3(0.012, 0.055, d + 0.02), Vector3(sz * w / 2.0, 0.19, 0), mes)
		for sx: float in [-1.0, 1.0]:
			S.osa(n, B.cyl(0.065, 0.065, 0.03, 24), Vector3(sx * (w / 2.0 - 0.09), 0.067, sz * (d / 2.0 - 0.07)), Ravintola.musta(0.5), Vector3(90, 0, 0))
			S.osa(n, B.cyl(0.03, 0.03, 0.034, 18), Vector3(sx * (w / 2.0 - 0.09), 0.067, sz * (d / 2.0 - 0.07)), K.kromi(), Vector3(90, 0, 0))
			S.laatikko(n, Vector3(0.03, 0.07, 0.045), Vector3(sx * (w / 2.0 - 0.09), 0.14, sz * (d / 2.0 - 0.07)), K.kromi())
	for sx: float in [-1.0, 1.0]:  # päätykaaret
		var pts: Array = [Vector3(sx * (w / 2.0 - 0.03), 0.21, -d / 2.0 + 0.03)]
		for k in 9:
			var a := PI * k / 8.0
			pts.append(Vector3(sx * (w / 2.0 - 0.03), 1.45 + sin(a) * 0.22, -cos(a) * (d / 2.0 - 0.03)))
		pts.append(Vector3(sx * (w / 2.0 - 0.03), 0.21, d / 2.0 - 0.03))
		K.putkiketju(n, pts, 0.016, mes, 12)
	K.putki(n, Vector3(-w / 2.0 + 0.03, 1.67, 0), Vector3(w / 2.0 - 0.03, 1.67, 0), 0.014, mes, 12)
	S.aseta(n, S.matkalaukku(Vector3(0.64, 0.46, 0.2), Color(0.16, 0.2, 0.32), 0, false), Vector3(-0.06, 0.226, 0.1))
	S.aseta(n, S.matkalaukku(Vector3(0.54, 0.38, 0.17), Color(0.36, 0.1, 0.12), 0, false), Vector3(0.05, 0.226, -0.12))
	S.este(n, Vector3(w, 1.6, d), Vector3(0, 0.8, 0))


## Huone 214: parivuode yöpöytineen, vaatekaappi, televisio, kirjoituspöytä peileineen ja nojatuoli lampun alla.
func _build_guest_room() -> void:
	_vuode(Vector3(6.0, 0, -SISA.y))
	_vaatekaappi(Vector3(3.36, 0, -SISA.y))
	var e := S.Era.new()
	# Televisio tasolla väliseinää vasten, vieressä minibaari.
	var tv := Vector3(SPLIT_X + VALI, 0, -1.35)
	S.aseta(self, Ravintola.alakaappi(1.0, 0.62, 0.46, false, WOOD.lightened(0.06)), tv, VAS)
	S.aseta(self, S.televisio(), tv + Vector3(0.27 + 0.16, 0.62, 0.0), Vector3(1, 0, 0.0))
	e.laatikko(Vector3(0.055, 0.02, 0.19), tv + Vector3(0.4, 0.63, 0.42), Color(0.09, 0.09, 0.1), Vector3(0, 12, 0))
	# Kirjoituspöytä oikealla seinällä: peili, lamppu, hotellin kansio, vesikannu ja lasit.
	var kp := Vector3(SISA.x, 0, -0.85)
	S.este(self, Vector3(0.55, 0.76, 1.3), kp + Vector3(-0.275, 0.38, 0))
	S.puu(self, Vector3(0.55, 0.035, 1.3), kp + Vector3(-0.275, 0.745, 0), WOOD.lightened(0.08), Vector3.ZERO, 0.35)
	for sz: float in [-1.0, 1.0]:
		S.puu(self, Vector3(0.5, 0.73, 0.04), kp + Vector3(-0.26, 0.365, sz * 0.62), WOOD.lightened(0.04))
	S.puu(self, Vector3(0.025, 0.12, 1.2), kp + Vector3(-0.5, 0.665, 0), WOOD.lightened(0.04))
	for sz: float in [-1.0, 1.0]:
		S.osa(self, B.sphere(0.014, 12), kp + Vector3(-0.52, 0.665, sz * 0.3), Ravintola.messinki())
	S.laatikko(self, Vector3(0.012, 0.95, 0.72), kp + Vector3(-0.01, 1.5, 0), K.peili())
	for sz: float in [-1.0, 1.0]:
		S.puu(self, Vector3(0.03, 1.03, 0.05), kp + Vector3(-0.015, 1.5, sz * 0.375), WOOD)
		S.puu(self, Vector3(0.03, 0.05, 0.8), kp + Vector3(-0.015, 1.5 + sz * 0.49, 0), WOOD)
	var yla := 0.7625
	S.aseta(self, S.varjostinlamppu(0.44, 0.13), kp + Vector3(-0.2, yla, -0.48), OIK)
	e.laatikko(Vector3(0.31, 0.02, 0.23), kp + Vector3(-0.3, yla + 0.01, 0.02), VALJUS_BLUE.darkened(0.15), Vector3(0, 4, 0))
	e.laatikko(Vector3(0.1, 0.001, 0.14), kp + Vector3(-0.32, yla + 0.0207, 0.02), Color(0.92, 0.86, 0.62), Vector3(0, 4, 0))
	e.laatikko(Vector3(0.15, 0.006, 0.1), kp + Vector3(-0.38, yla + 0.003, 0.26), Color(0.97, 0.97, 0.95), Vector3(0, -8, 0))
	e.lierio(0.004, 0.003, 0.14, kp + Vector3(-0.38, yla + 0.01, 0.27), Color(0.12, 0.2, 0.5), Vector3(90, 40, 0), 8)
	e.valmis(self, "Huoneen tavarat")
	var lasi := K.lasi(Color(0.8, 0.88, 0.9), 0.35)
	S.osa(self, B.cyl(0.05, 0.06, 0.2, 24), kp + Vector3(-0.17, yla + 0.1, 0.44), lasi)
	for z: float in [0.31, 0.54]:
		S.osa(self, B.cyl(0.034, 0.028, 0.1, 20), kp + Vector3(-0.24, yla + 0.05, z), lasi)
	S.aseta(self, K.tuoli(WOOD.lightened(0.1)), kp + Vector3(-0.85, 0, 0.0), VAS)
	# Lukunurkka: nojatuoli, pikkupöytä ja jalkalamppu; naulakko ovien vieressä.
	S.aseta(self, Ravintola.nahkasohva(0.95, 1, Color(0.24, 0.33, 0.27)), Vector3(8.2, 0, 4.35), Vector3(-0.8, 0, -0.6).normalized())
	S.aseta(self, K.poyta(Vector2(0.55, 0.5), 1, WOOD.lightened(0.1)), Vector3(6.75, 0, 4.75))
	S.aseta(self, K.kasvi(true), Vector3(6.75, 0.76, 4.75))
	S.aseta(self, S.varjostinlamppu(1.5, 0.19), Vector3(8.55, 0, 3.05))
	S.aseta(self, K.naulakko(3, Color(0, 0, 0, 0), WOOD.lightened(0.1)), Vector3(SPLIT_X + VALI, 1.72, 4.35), VAS)
	S.aseta(self, Ravintola.taulu(0, Vector2(1.0, 0.65), Color(0.55, 0.42, 0.2)), Vector3(6.0, 2.05, -SISA.y))
	S.aseta(self, S.poistumiskyltti("ULOS"), Vector3(SPLIT_X + VALI, 2.52, (GAP.x + GAP.y) / 2.0), VAS)


## Hotellivuode (juuri seinässä pään puolella, jalkopää +Z): pehmustettu päätylevy yöpöytien yli, helma, lakana, peitto, tyynyt,
## pyyhkeet, yöpöydät lamppuineen, kelloradio ja puhelin sekä laukkupenkki jalkopäässä.
func _vuode(at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Vuode"
	S.aseta(self, n, at)
	var kangas := K.kangas(Color(0.42, 0.16, 0.18), 5)
	S.puu(n, Vector3(3.3, 0.72, 0.04), Vector3(0, 0.76, 0.02), WOOD)
	for i in 3:  # pehmustetut kentät sängyn kohdalla
		S.osa(n, S.pehmuste(Vector3(0.58, 0.5, 0.07), 0.03), Vector3((i - 1) * 0.6, 0.82, 0.06), kangas)
	S.puu(n, Vector3(3.36, 0.035, 0.07), Vector3(0, 1.135, 0.035), WOOD.lightened(0.08))
	var lev := 1.7
	var pit := 2.05
	var z0 := 0.1
	S.laatikko(n, Vector3(lev - 0.06, 0.3, pit - 0.04), Vector3(0, 0.17, z0 + pit / 2.0), K.kangas(Color(0.5, 0.42, 0.32), 5))
	S.osa(n, S.pehmuste(Vector3(lev, 0.2, pit), 0.05), Vector3(0, 0.4, z0 + pit / 2.0), K.kangas(Color(0.93, 0.92, 0.88), 5))
	# Peitto valuu kyljille; käänne ja kuvioitu päiväpeite jalkopäässä.
	S.osa(n, S.pehmuste(Vector3(lev + 0.07, 0.17, 1.42), 0.06, 0.012), Vector3(0, 0.468, z0 + 1.35), K.kangas(Color(0.96, 0.95, 0.92), 5))
	S.osa(n, S.pehmuste(Vector3(lev + 0.085, 0.05, 0.3), 0.024), Vector3(0, 0.556, z0 + 0.72), K.kangas(Color(0.98, 0.97, 0.94), 1, Color(0.74, 0.78, 0.86), Color(0.86, 0.88, 0.92), 0.05))
	S.osa(n, S.pehmuste(Vector3(lev + 0.11, 0.24, 0.72), 0.05, 0.012), Vector3(0, 0.45, z0 + 1.71), K.kangas(Color(0.5, 0.2, 0.2), 4, Color(0.85, 0.7, 0.45), Color(0.26, 0.32, 0.26), 0.2))
	for sx: float in [-1.0, 1.0]:
		var ty := S.osa(n, S.pehmuste(Vector3(0.68, 0.17, 0.46), 0.08, 0.04), Vector3(sx * 0.41, 0.6, z0 + 0.3), K.kangas(Color(0.97, 0.97, 0.95), 5), Vector3(24, 0, 0))
		ty.set_meta("pehmea", true)
		# Pyyhkeet taiteltuina ja suklaa tyynyllä
		S.osa(n, S.pehmuste(Vector3(0.36, 0.045, 0.24), 0.02), Vector3(sx * 0.4, 0.6, z0 + 1.62), K.kangas(Color(0.93, 0.93, 0.9), 0, Color(0.85, 0.85, 0.82), Color.WHITE, 0.012))
		S.osa(n, S.pehmuste(Vector3(0.24, 0.035, 0.16), 0.016), Vector3(sx * 0.4, 0.638, z0 + 1.62), K.kangas(Color(0.55, 0.64, 0.76), 0, Color(0.5, 0.58, 0.7), Color(0.6, 0.68, 0.8), 0.012))
		# Yöpöytä
		var yx := sx * 1.26
		S.puu(n, Vector3(0.46, 0.44, 0.38), Vector3(yx, 0.28, 0.24), WOOD.lightened(0.04))
		S.puu(n, Vector3(0.5, 0.026, 0.42), Vector3(yx, 0.513, 0.25), WOOD.lightened(0.08), Vector3.ZERO, 0.35)
		for yy: float in [0.17, 0.38]:
			S.puu(n, Vector3(0.41, 0.17, 0.016), Vector3(yx, yy, 0.435), WOOD.lightened(0.1))
			S.osa(n, B.sphere(0.014, 12), Vector3(yx, yy, 0.452), Ravintola.messinki())
		S.este(n, Vector3(0.5, 0.52, 0.42), Vector3(yx, 0.26, 0.24))
		S.aseta(n, S.varjostinlamppu(0.42, 0.13), Vector3(yx + sx * 0.06, 0.526, 0.16))
	var e := S.Era.new()
	for sx: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.035, 0.008, 0.035), Vector3(sx * 0.41, 0.742, z0 + 0.4), Color(0.72, 0.56, 0.2), Vector3(24, 20, 0))
	# Kelloradio: punaiset numerot
	e.laatikko(Vector3(0.2, 0.06, 0.13), Vector3(-1.2, 0.556, 0.33), Color(0.1, 0.1, 0.11))
	e.laatikko(Vector3(0.1, 0.036, 0.002), Vector3(-1.225, 0.557, 0.3955), Color(0.03, 0.01, 0.01))
	e.valmis(n, "Vuoteen pikkutavarat")
	S.teksti(n, "22:14", Vector3(-1.225, 0.557, 0.398), 7, Color(1.0, 0.16, 0.1), "naytto")
	S.aseta(n, K.puhelin(Color(0.8, 0.77, 0.68)), Vector3(1.2, 0.526, 0.33))
	S.este(n, Vector3(lev, 0.6, pit + 0.1), Vector3(0, 0.3, (pit + 0.1) / 2.0))
	# Laukkupenkki: puurunko ja satulavyöt
	var bz := z0 + pit + 0.27
	for sz: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.9, 0.05, 0.035), Vector3(0, 0.43, bz + sz * 0.18), WOOD.lightened(0.1))
		for sx: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.04, 0.42, 0.035), Vector3(sx * 0.42, 0.21, bz + sz * 0.18), WOOD.lightened(0.1))
	for i in 5:
		S.laatikko(n, Vector3(0.06, 0.006, 0.36), Vector3((i - 2) * 0.19, 0.457, bz), K.kangas(Color(0.4, 0.14, 0.15), 1, Color(0.72, 0.58, 0.34), Color(0.3, 0.1, 0.12), 0.03))
	S.este(n, Vector3(0.95, 0.46, 0.4), Vector3(0, 0.23, bz))
	S.valo(self, at + Vector3(0, 1.5, 0.8), Color(1.0, 0.82, 0.55), 0.45, 4.0).light_specular = 0.1


## Vaatekaappi seinää vasten: vasemmalla avosyvennys tankoineen, henkareineen ja varapeittoineen, oikealla peiliovi.
func _vaatekaappi(at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Vaatekaappi"
	S.aseta(self, n, at)
	var c := WOOD.lightened(0.06)
	var w := 1.3
	var h := 2.15
	var d := 0.6
	S.puu(n, Vector3(w, h, 0.02), Vector3(0, h / 2.0, 0.01), c.darkened(0.25))
	for x: float in [-w / 2.0 + 0.0125, 0.0, w / 2.0 - 0.0125]:
		S.puu(n, Vector3(0.025, h, d), Vector3(x, h / 2.0, d / 2.0), c)
	for y: float in [0.05, h - 0.0125]:
		S.puu(n, Vector3(w, 0.1 if y < 0.1 else 0.025, d), Vector3(0, y, d / 2.0), c)
	S.puu(n, Vector3(w / 2.0 - 0.03, 0.022, d - 0.04), Vector3(-w / 4.0, 1.78, d / 2.0), c)
	K.putki(n, Vector3(-w / 2.0 + 0.02, 1.68, d * 0.48), Vector3(-0.01, 1.68, d * 0.48), 0.012, K.kromi(), 12)
	for i in 5:  # henkarit
		var x := -w / 2.0 + 0.12 + i * 0.1 + (0.02 if i % 2 == 0 else 0.0)
		var hp := Vector3(x, 1.6, d * 0.48)
		K.putkiketju(n, [hp + Vector3(0, 0.0, 0), hp + Vector3(0, 0.05, 0), hp + Vector3(0, 0.085, 0.012)], 0.0025, K.kromi(), 6)
		for sz: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.012, 0.022, 0.23), hp + Vector3(0, -0.035, sz * 0.1), Color(0.62, 0.42, 0.24), Vector3(sz * 18.0, 0, 0))
		K.putki(n, hp + Vector3(0, -0.066, -0.195), hp + Vector3(0, -0.066, 0.195), 0.005, K.puu(Color(0.62, 0.42, 0.24), 2), 8)
	S.osa(n, S.pehmuste(Vector3(0.5, 0.13, 0.4), 0.05, 0.02), Vector3(-w / 4.0, 1.86, d / 2.0), K.kangas(Color(0.5, 0.58, 0.68), 2, Color(0.9, 0.9, 0.86), Color(0.36, 0.42, 0.52), 0.08))
	# Tossut ja pyykkipussi pohjalla
	for sx: float in [-1.0, 1.0]:
		S.osa(n, S.pehmuste(Vector3(0.09, 0.05, 0.25), 0.024), Vector3(-w / 4.0 + sx * 0.06, 0.126, d * 0.55), K.kangas(Color(0.93, 0.92, 0.88), 5))
	S.puu(n, Vector3(w / 2.0 - 0.02, h - 0.13, 0.022), Vector3(w / 4.0, h / 2.0 + 0.045, d - 0.011), c)
	S.laatikko(n, Vector3(w / 2.0 - 0.16, h - 0.4, 0.006), Vector3(w / 4.0, h / 2.0 + 0.05, d + 0.002), K.peili())
	S.osa(n, B.sphere(0.018, 14), Vector3(0.06, 1.05, d + 0.014), Ravintola.messinki())
	S.este(n, Vector3(w, h, d), Vector3(0, h / 2.0, d / 2.0))


func _build_people() -> void:
	clerk = Looks.make(self, {"shirt": Color(0.96, 0.96, 0.94), "pants": Color(0.12, 0.14, 0.24), "shoes": Color(0.08, 0.08, 0.08),
		"hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.28, 0.2), "height": 1.78})
	clerk.position = Vector3(-4.0, 0, -4.68)
	clerk.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	clerk.play("Idle", 0.0)
	_bubbles[clerk] = B.bubble(clerk, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
