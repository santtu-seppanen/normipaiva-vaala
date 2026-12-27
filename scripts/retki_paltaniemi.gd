extends Node3D
## Paltaniemen kuvakirkko (retket.gd "paltaniemi"): taskukohtaus kuten retki_hanhikivi.gd. Kävely player_walker.gd:llä.
## Kirkon sisus: penkkirivit, alttari, saarnastuoli ja maalaukset. Alttarin luona E lainaa suntion kiikarin ja etsintä alkaa samassa salissa
## (kuvakirkko_game.gd, main.gd käynnistää). Suntio kertoo kirkosta. Maalaukset ovat kirkon omat (Emanuel Granberg, kuvakirkon_holvi.gd).
## Kävelyn kamera katsoo ylhäältä, joten sali on leikattu auki: holvin maalaukset näkyvät silloin seinille laskettuina (_leikattu). Sisältä
## katsottaessa (sisalta(true)) tilalle vaihtuvat oikea holvi, alttariseinä ja oviseinä (_aito).
## Sisustuksen osat: kirkkosali.gd. Esikuva (vain malliksi): sisäkuvat Visit Kajaanin kuvakirkkosivulla. Valkoiset halkeilleet hirret,
## okranvärinen porrastettu kattolista, harmaa roiskemaalattu seinän alaosa, kaari-ikkunat, siniharmaat kuluneet penkit valkoisin
## päätypylväin, punainen kalanruotomatto, alttari valkoisen kaiteen takana, punareunaiset köynnösobeliskit ja sinivihreä saarnastuoli.
## Paikallinen -Z = alttari ja maalaukset (takaseinä), +Z = ovi ja kamera. Penkit katsovat -Z:aan: -Z = penkin etupuoli, selkänoja +Z:ssa.
## Hahmon etu = -Z (basis * -Z); suntio katsoo +Z:aan (kävijöitä kohti).

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kirkko := preload("res://scripts/kirkkosali.gd")
const Holvi := preload("res://scripts/kuvakirkon_holvi.gd")

const HALF := Vector2(8.0, 6.0)
const SEAT := 0.46  # istuinlaudan yläpinta
const TILT := -25.0  # maalausseinän kallistus kameraa kohti
const PEW_L := 4.0  # penkin pituus (x)
const PEW_ROWS := [-1.6, 0.2, 2.0]  # penkkien z (istuimen keskilinja)

signal exited
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var spot := ""
var legenda: RefCounted
var spots := {
	"ovi": [Vector3(6.8, 0, 4.8), "[E] Ulos: taksille takaisin lähtöpaikkaan"],
	"suntio": [Vector3(-3.6, 0, -3.2), "[E] Juttele suntion kanssa"],
	"maalaukset": [Vector3(0.0, 0, -3.2), "[E] Lainaa kiikaria ja katso maalauksia"],
}
var _enter_frame := -1
var _huone: Node3D
var _leikattu: Node3D  # vain ylhäältä katsottuna: kallistettu maalausseinä, seinille lasketut maalaukset ja kyltit
var _aito: Node3D  # vain sisältä katsottuna: holvi, alttariseinä ja oviseinä (rakennetaan ensimmäisellä kerralla)
var _ikkunat: Array = []
var _aidot_ikkunat: Array = []  # sisältä katsotun kirkon ikkunat (sisalta)
var _taivas_t := 0.0
const TAIVAS_VALI := 5.0  # s: ikkunoiden taivas seuraa kelloa myös vierailun aikana (V-823)
var _verger: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
const BUBBLE_AT := Vector3(-7.2, 0.4, -2.0)  # maailmassa suntion vasemmalla lattialla: ei maalauksen eikä saapumisviestin (ruudun keskellä) päällä
const BUBBLE_FAR := 4.5  # kupla sulkeutuu, kun pelaaja kävelee tätä kauemmas suntiosta
const VERGER_LINES := ["Tämä on kuvakirkko: seinät ja katto on maalattu täyteen. Emanuel Granbergin työtä 1770-luvun lopulta, sanotaan.",
	"Katossa on norsut ja riikinkukot. Tekijä tuskin oli nähnyt norsua, ja sen kyllä huomaa.",
	"Esitteessä on kuusi yksityiskohtaa. Lainaa kiikaria, tuolta alhaalta ei muuten näe."]
var _line := 0


func _ready() -> void:
	_build()
	walker = Walker.new()
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF.x + 0.6, -HALF.y + 2.2, HALF.x * 2.0 - 1.2, HALF.y * 2.0 - 2.6)]
	add_child(walker)


func enter() -> void:
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(-2.6, 0, -0.9)  # kyltti (5.9, 5.3) jää hahmon viereen, ei eteen
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, -1))
	walker.visible = true
	_paivita_taivas()
	sisalta(true)  # holvi ja maalaukset valmiiksi saapumisen pimeässä: pelin avaukseen jää vain käsien teko (n. 0,2 s)
	sisalta(false)
	walker.activate()


## Ikkunoiden taivas pelin kellon mukaan (main.gd clock_min).
func _paivita_taivas() -> void:
	_taivas_t = TAIVAS_VALI
	var kello: Variant = get_parent().get("clock_min")
	if kello != null:
		S.paivita_taivas(_ikkunat, kello)
		S.paivita_taivas(_aidot_ikkunat, kello)


func leave() -> void:
	active = false
	walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(text: String, t := 3.6) -> void:
	_bubble.text = text
	_bubble_t = t
	_verger.play("Idle_Talking", 0.2)


## Kirkko sisältä katsottuna: leikatut osat pois ja holvi, alttariseinä ja oviseinä esiin. false = takaisin kävelynäkymään.
func sisalta(paalla: bool) -> void:
	if paalla and _aito == null:
		_aito = Node3D.new()
		_aito.name = "Aito"
		add_child(_aito)
		var uudet := Holvi.rakenna(_aito)
		S.yhdista(_aito)
		_aidot_ikkunat = uudet
		_paivita_taivas()
	_leikattu.visible = not paalla
	if _aito != null:
		_aito.visible = paalla


## Seuraava suntion repliikki kierrossa.
func next_line() -> String:
	_line = (_line + 1) % VERGER_LINES.size()
	return VERGER_LINES[_line]


func _process(delta: float) -> void:
	_taivas_t -= delta
	if active and _taivas_t <= 0.0:
		_paivita_taivas()
	_bubble_t -= delta
	if _bubble.text != "" and (_bubble_t <= 0.0 or (active and walker.position.distance_to(_verger.position) > BUBBLE_FAR)):
		_bubble.text = ""
		_verger.play("Idle", 0.3)
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.8
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = ""
	spot = best
	if best == "":
		return
	hint = spots[best][1]
	if best == "maalaukset" and legenda != null:
		hint = "[E] Lainaa kiikaria ja katso maalauksia (löydetty %d/%d)" % [legenda.found.size(), legenda.TOTAL]
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


# --- Rakennus -------------------------------------------------------------------------------

## Näkymätön törmäyslaatikko.
func _solid(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.add_child(B.box_shape(size))
	add_child(body)


## Kirkkopenkki (kirkkosali.gd kuvakirkon_penkki) ja sen törmäys. -Z = penkin etupuoli, selkänoja +Z:ssa.
func _pew(at: Vector3, k: Kirkko.Kooste, kirjat: S.Era) -> void:
	Kirkko.kuvakirkon_penkki(_huone, k, kirjat, at, PEW_L, SEAT, hash(at))
	var sb := StaticBody3D.new()
	add_child(sb)
	sb.add_child(B.box_shape(Vector3(PEW_L, 1.0, 0.55), at + Vector3(0, 0.5, 0.1)))


func _build() -> void:
	var ulko := B.mesh(self, B.boxm(Vector3(140, 0.2, 80)), Vector3(0, -0.4, 0), Color.BLACK)  # tasainen tumma ympärys: ei huoneen varjoa
	ulko.material_override = B.unshaded(Color(0.2, 0.185, 0.165))
	_huone = Node3D.new()
	_huone.name = "Huone"
	add_child(_huone)
	_leikattu = Node3D.new()
	_leikattu.name = "Leikattu"
	add_child(_leikattu)
	var h := 4.0
	_ikkunat = Kirkko.kuvakirkon_kuori(_huone, HALF, h, _leikattu)
	_solid(Vector3(HALF.x * 2.0, h, 0.3), Vector3(0, h / 2.0, -HALF.y))
	for sx: float in [-1.0, 1.0]:
		_solid(Vector3(0.3, h, HALF.y * 2.0), Vector3(sx * HALF.x, h / 2.0, 0))
	# Kattoa ja etuseinää ei näytetä (kamera), mutta ne varjostavat: aurinko tulee sisään vain ikkunoista.
	for q: Array in [[Vector3(HALF.x * 2.0 + 0.4, 0.05, 13.4), Vector3(0, h + 0.05, -0.3)], [Vector3(HALF.x * 2.0 + 0.4, h + 0.07, 0.05), Vector3(0, h / 2.0 + 0.035, HALF.y + 0.33)]]:
		S.laatikko(_huone, q[0], q[1], B.mat(Color.BLACK)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# Matala etuseinän jalka lattian reunassa
	S.pinta(_leikattu, Vector3(HALF.x * 2.0 + 0.3, 0.3, 0.2), Vector3(0, 0.15, HALF.y + 0.1), Kirkko.hirsipinta(0, false))
	# Alttariseinä laudoituksessa, joka kallistuu kameraa kohti: alttaritaulu keskellä ja holvin maalaukset sen sivuilla ja sivuseinillä
	# ikkunoiden väleissä (oikeassa paikassaan holvissa ne näkyvät vain sisältä, sisalta()).
	var mz := -HALF.y + 0.28
	Kirkko.maalausseina(_leikattu, Vector3(0, 2.35, mz), TILT, 5.9)
	var kallio := Node3D.new()
	kallio.position = Vector3(0, 2.35, mz)
	kallio.rotation_degrees.x = TILT  # yläreuna taakse, kuva katsoo ylöspäin kameraa kohti
	_leikattu.add_child(kallio)
	var ehtoollinen := Holvi.alttaritaulu()
	ehtoollinen.position.z = 0.02
	kallio.add_child(ehtoollinen)
	for q: Array in [["paratiisi", -4.52], ["kukko", 4.52]]:
		var m := Holvi.taulu(q[0], 2.5)
		m.position = Vector3(q[1], 0.12, -0.006)
		kallio.add_child(m)
	for q: Array in [["lankeemus", -1.0, -1.0], ["karkotus", -1.0, 2.75], ["vedenpaisumus", 1.0, -0.85], ["pensas", 1.0, 2.68]]:
		S.aseta(_leikattu, Holvi.taulu(q[0], 1.9), Vector3(q[1] * (HALF.x - 0.154), 2.3, q[2]), Vector3(-q[1], 0, 0))
	# Alttari kaiteineen, kuoriaidan obeliskit ja köynnösharjaiset siivet
	Kirkko.kuvakirkon_alttari(_huone, Vector3(0, 0, -HALF.y + 0.8))
	_solid(Vector3(2.0, 0.9, 0.7), Vector3(0, 0.45, -HALF.y + 0.8))
	var k := Kirkko.Kooste.new()
	var veistos := Muoto.new()
	for sx: float in [-1.0, 1.0]:
		Kirkko.obeliski(k, veistos, Vector3(sx * 1.62, 0, -4.62), 0.45, 1.0)
		Kirkko.kuoriaita(k, veistos, 1.83 if sx > 0.0 else -2.85, 2.85 if sx > 0.0 else -1.83, -4.62, 0.58)
	veistos.solmu(_huone, "Kuoriaita")
	# Saarnastuoli oikealla seinällä
	var pul := Vector3(HALF.x - 0.9, 0, -2.8)
	var st := Kirkko.saarnastuoli(0.75)
	st.position = pul
	_huone.add_child(st)
	_solid(Vector3(1.0, 1.1, 1.0), pul + Vector3(0, 1.55, 0))
	# Penkit: kaksi sarjaa, kolme riviä.
	var kirjat := S.Era.new()
	for z: float in PEW_ROWS:
		_pew(Vector3(-3.9, 0, z), k, kirjat)
		_pew(Vector3(3.9, 0, z), k, kirjat)
	kirjat.valmis(_huone, "Virsikirjat")
	k.valmis(_huone, "Puuosat")
	S.aseta(_huone, Kirkko.lankkuovi(), Vector3(HALF.x - 0.15, 0, 4.8), Vector3(-1, 0, 0))
	# Kynttilälampetit seinillä ja niiden valo
	for q: Array in [[-1.0, -2.12], [-1.0, 0.12], [-1.0, 3.72], [1.0, 0.12], [1.0, 1.82], [1.0, 3.8]]:
		S.aseta(_huone, Kirkko.rautalampetti(), Vector3(q[0] * (HALF.x - 0.15 - (0.07 if q[1] > 3.75 else 0.0)), 1.72, q[1]), Vector3(-q[0], 0, 0))
	S.yhdista(_huone)
	S.yhdista(_leikattu)
	# Kyltti takaseinällä ja oven infokyltti (iso fontti, kallistettu kameraa kohti).
	var title := B.sign_plate(_leikattu, "PALTANIEMEN KUVAKIRKKO", Color(0.2, 0.14, 0.09), Color(0.97, 0.9, 0.7), 0.3, 60, Color(0.78, 0.6, 0.2), "antiikva", {"laji": Kyltit.PUU, "yksi": true})
	# Kyltti seisoo kattolistan päällä (yläpinta y h - 0,02, etureuna z -6,2) seinän kallistuksessa: maalauksen kehyksen ja listan
	# väliin jää vain 22 cm, joten seinän pinnassa se peittäisi arkkimaalauksen yläreunan.
	title.rotation_degrees.x = TILT
	title.position = Vector3(0, h - 0.02, -HALF.y - 0.23) + title.basis.y * float(title.get_meta("height")) / 2.0
	var info := B.sign_plate(_leikattu, "KUVAKIRKKO\nEtsi 6 yksityiskohtaa\nKiikari suntiolta", Color(0.2, 0.14, 0.09), Color(0.97, 0.9, 0.7), 0.36, 64, Color(0.78, 0.6, 0.2), "antiikva", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	info.position = Vector3(minf(5.9, HALF.x - 0.35 - float(info.get_meta("width")) / 2.0), 1.5, 5.2)  # irti sivuseinästä
	info.rotation_degrees.x = -35.0
	Kyltit.jaloille(info)
	# Suntio (katsoo +Z:aan) ja kasvit ovensuussa.
	_verger = Looks.make(self, {"shirt": Color(0.22, 0.22, 0.3), "pants": Color(0.2, 0.2, 0.24),
		"shoes": Color(0.12, 0.1, 0.08), "shoe": "nauhakenka", "hair": "Hair_Buzzed", "old": true, "hair_color": Color(0.7, 0.7, 0.72), "height": 1.74})
	_verger.position = Vector3(-3.6, 0, -4.4)
	_verger.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_verger.play("Idle", 0.0)
	_bubble = B.bubble(self, BUBBLE_AT, Color.WHITE, 0.9)
	# Valo: päivänvalo ikkunoista huoneeseen ja kynttilöiden lämmin sävy maalausseinälle.
	for q: Array in [[Vector3(-4.2, 3.3, 1.8), 1.9, 9.0], [Vector3(4.2, 3.3, 1.8), 1.9, 9.0], [Vector3(-2.7, 3.3, -2.6), 1.6, 7.5], [Vector3(2.7, 3.3, -2.6), 1.6, 7.5],
			[Vector3(5.0, 3.8, 7.2), 1.6, 5.5]]:  # viimeinen ovensuun infokyltille, joka katsoo kameraan päin
		var lamp := OmniLight3D.new()
		lamp.position = q[0]
		lamp.light_color = Color(1.0, 0.91, 0.76)
		lamp.light_energy = q[1]
		lamp.omni_range = q[2]
		lamp.light_specular = 0.2
		add_child(lamp)
