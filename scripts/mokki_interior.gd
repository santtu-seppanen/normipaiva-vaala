extends Node3D
## Mökin sisätila (vuokrailmoituksen kuvien mukaan, noin 1,5x mitoitettuna pelattavuuden vuoksi): avokeittiö ja
## ruokailutila (pitkä pöytä penkkeineen, vuodesohvat, TV, kivitakka), makuuhuone violetteine kerrossänkyineen, kylpyhuone suihkuineen
## ja sisäsauna sekä Santun PA-laitteet (kaiuttimet jalustoilla, mikseri pöydän päässä, pääte lattialla). Erillinen tasku kuten kaupan sisätila: kuistin ovelta sisään (main.gd _enter_mokki), kävely
## player_walker.gd:llä ylhäältä kuvattuna, katto pois. Toiminnot ilmoitetaan acted-signaalilla (tilavaikutukset
## ja viestit main.gd:ssä), nukkuminen slept-signaalilla (päivä vaihtuu, uusi päivä alkaa mökiltä).
## Paikallinen -Z = kuistin puoli: keittiö ja ulko-ovi (vasen nurkka), +Z = tien puoli (makuuhuone, kamera).
## Sama suunta kuin mökin rungossa (mokki.gd _build_cottage).

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Koti := preload("res://scripts/mokkikoti.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Olohuone := preload("res://scripts/olohuone.gd")
const Pontto := preload("res://scripts/pontto.gd")
const Saunahuone := preload("res://scripts/saunahuone.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Saappaat := preload("res://scripts/kumisaappaat.gd")
const Kamat := preload("res://scripts/keikkakamat.gd")
const Johto := preload("res://scripts/pa_johto.gd")

const HALF := Vector2(7.0, 3.75)  # huoneiston puolikas (x, z); tien puoli z = HALF.y
## Kuistin puoleinen ulkoseinä: keittiö ja pesutilat on levennetty kuistille päin pelattavuuden vuoksi.
const BACK := -5.0
const WALL_H := 2.4
const LOW_WALL := 1.0  # kameran puoleisten väliseinien näkyvä korkeus
## Pohja on suorakaide, jonka vasemmasta kuistin puoleisesta nurkasta puuttuu lovi (NOTCH, ulkona; ulko-ovi loven seinässä).
## Keittiö on loven vieressä tuvan takaseinän (väliseinä TV:n takana) takana, aukko KITCHEN_GAP (x alku, x loppu).
const NOTCH := Rect2(-7.0, BACK, 1.6, -1.8 - BACK)
const KITCHEN := Rect2(-5.4, BACK, 6.4, -1.8 - BACK)
const KITCHEN_GAP := Vector2(-2.3, -1.2)
## Pesutilat (kuvien mukaan): keittiöstä oviaukko pitkään pesuhuoneeseen (WASH, kuistin puolella). Vasemmalla
## seinällä ovi kuistille ja ikkuna, oikealla saunan lasiovi, perällä suihku ja sen oikealla lasisen suihkuseinän
## takana pönttö istumasuunta suihkuun päin; pesuhuoneen perällä oikealla penkki pesuvateineen.
## Sauna (SAUNA) pesuhuoneen ja makuuhuoneen välissä: ovelta katsottuna lauteet vasemmalla ja perällä, kiuas oikealla
## perimmäisessä nurkassa.
const WASH := Rect2(1.0, BACK, 6.0, 2.4)
const SAUNA := Rect2(1.0, -2.6, 4.2, 2.0)
const WASH_DOOR := Vector2(-4.4, -3.4)  # keittiön ja pesuhuoneen oviaukko (z alku, z loppu) seinässä x = 1
const SAUNA_DOOR := Vector2(2.4, 3.3)  # saunan oviaukko (x alku, x loppu) seinässä z = -2.6
const SHOWER_Z := -3.7  # suihkuseinä (lasi) perällä
## Toimintopisteet: id -> [paikka, vihje].
const SPOTS := {
	"ovi": [Vector3(-6.3, 0, -1.1), "[E] Ulos kuistille"],
	"ovi2": [Vector3(2.0, 0, -4.3), "[E] Ulos kuistille (pesuhuoneen ovi)"],
	"kahvi": [Vector3(-2.8, 0, -3.7), "[E] Keitä suodatinkahvit"],
	"tiskit": [Vector3(-4.3, 0, -3.7), "[E] Tiskaa astiat"],
	"ronttonen": [Vector3(-1.98, 0, -3.7), "[E] Leivo rönttösiä (kaulinta, täyte, rypytys)"],
	"jaakaappi": [Vector3(0.4, 0, -3.7), "[E] Kurkkaa jääkaappiin"],
	"takka": [Vector3(-0.4, 0, -0.9), "[E] Sytytä takka"],
	"tv": [Vector3(-3.9, 0, -0.6), "[E] Katso telkkaria"],
	"sanky": [Vector3(4.9, 0, 1.2), "[E] Mene nukkumaan kerrossänkyyn (päivä päättyy)"],
	"suihku": [Vector3(5.4, 0, -4.4), "[E] Käy suihkussa"],
	"wc": [Vector3(5.5, 0, -2.75), "[E] Käy pöntöllä"],
	"sauna": [Vector3(2.85, 0, -1.7), "[E] Käy sisäsaunassa"],
	"pa": [Vector3(-0.9, 0, 1.55), "[E] Kytke Santun PA-laitteet"],
	"radio": [Vector3(0.0, 0, 0.4), "[E] Santun transistoriradio"],  # vihje main.gd:stä (radio_hint)
	"sokeri": [Vector3(-1.4, 0, -3.7), "[E] Ota sokeria Santun keittiön kaapista (Santtu suuttuu!)"],
	"sangot": [Vector3(5.55, 0, -1.6), ""],  # Paapelin viinisaavi pöntön takana olevalla seinällä: vihje main.gd:stä
	"vaatekaappi": [Vector3(2.0, 0, 0.4), "[E] Vaatekaappi: asut"],
	"saappaat": [Vector3(-6.1, 0, 0.93), ""],  # kumisaappaat punaisen uunin vieressä (vihje kumisaappaat.gd, vaihto main.gd)
}
## PA-kaiuttimet (jalustoilla sohvien päädyissä) ja tunnusmusiikin voimakkuus: taso 0..1 -> dB.
const PA_SPEAKERS := [Vector3(-4.95, 0, 3.2), Vector3(0.2, 0, 3.2)]
const PA_DB := -2.0
const SANTTU_IN_LINES := [
	"Suodatinkahvia on aina tarjolla. Se on ilmoituksen kohokohtia!",
	"Kerrossängyt on violetit. Tytär maalas, en kehdannu kieltää.",
	"Sisäsauna on sähköllä... ei kun puulla. Savusauna pihalla on se oikea.",
	"Takka vetää hyvin, kunhan muistaa avata pellin.",
	"Vesi ja sähkö on, mitä muuta ihminen tarvii?",
	"Viides vuosi vuokraisäntänä. Vieraskirja on vielä tyhjä, mutta täyttyy se.",
	"PA-kamat on vanhoilta keikoilta. Pääte päälle viimeisenä, muista se.",
]
const SANTTU_PA_LINES := [
	"Tää on se Normipäivän tunnari! Kova biisi.",
	"Kuuluu varmaan Likasen yli naapuriin asti.",
	"Vanhat keikkakamat toimii vieläkin!",
]

signal exited
signal slept
signal acted(kind: String)

var active := false
var exit_door := "ovi"  # kummasta ovesta viimeksi lähdettiin ulos (ovi / ovi2)
var walker: CharacterBody3D
var hint := ""
var spot := ""  # lähin toimintopiste
var _wine_liquid: Array[MeshInstance3D] = []
var _wine_cloth: Array[Node3D] = []
var _blubs: Array[Label3D] = []
var _blub_t := 0.0
var wine_stage := ""
var takka_on := false
var _enter_frame := -1

## Santtu on sisällä vain asialla (say tuo hänet): muuten hän puuhailee pihalla (santtu_puuhat.gd). Hän tulee
## ulko-ovelta lähimmälle seisomapaikalle (SANTTU_STANDS: reitti tuvan keskeltä SANTTU_HUB), juttelee ja palaa
## ulos, kun hetkeen ei ole asiaa (SANTTU_STAY) eikä minipeli ole käynnissä.
const SANTTU_DOOR := Vector3(-6.3, 0, -1.7)
const SANTTU_HUB := Vector3(-1.75, 0, -1.1)
const SANTTU_STANDS := {
	"keittio": [Vector3(-1.75, 0, -2.3), Vector3(-1.5, 0, -3.4)],
	"tupa": [Vector3(-2.2, 0, -0.5)],
	"pesu": [Vector3(-1.75, 0, -2.3), Vector3(-0.4, 0, -3.9), Vector3(2.0, 0, -3.9), Vector3(3.0, 0, -3.6)],
}
const SANTTU_WALK := 1.6
const SANTTU_STAY := 9.0
var santtu_in := false  # sisällä: tulossa, paikalla tai lähdössä
var _santtu: Node3D
var _santtu_body: StaticBody3D
var _santtu_path: Array = []
var _santtu_stand := ""
var _santtu_leaving := false
var _santtu_stay := 0.0
var _bubble: Label3D
var _bubble_t := 0.0
var _chat_t := 5.0
var _takka_fire: Node3D
var _tv_screen: MeshInstance3D
var _tv_valo: OmniLight3D
const TvKuva := preload("res://scripts/tv_kuva.gd")
const TV_RUUTU := Vector4(0, 0.294, 0.256, 0.202)  # mokkikoti.gd tv_ruutu: keskikohta ja puolikkaat
const TV_ISTUIN := Vector3(-3.5, 0.54, 3.12)  # vuodesohvan reuna telkkaria vastapäätä (mm_radio_game.gd SEAT: sama korkeus ja z)
## PA: päällä (onnistunut kytkentä), minipeli käynnissä (busy), kaiuttimien soittimet ja päällä näkyvät osat.
var pa_on := false
var busy := false
var suihku_node: Node3D  # suihkun hana (_suihku, paikallinen +Z hanasta poispäin): suihkupeli (suihku_game.gd) lisätään tämän lapseksi
var wc_node: Node3D  # pesuhuoneen pönttö (pontto.gd): vessapeli (wc_game.gd) lisätään tämän lapseksi
## Leivontapaikka (ronttonen_game.gd): työtason pinta ikkunan alla, leivinlaudan keskikohta. Peli lisätään tähän kohtaan.
const LEIVONTA := Vector3(-1.98, 0.92, -4.34)
## Lieden uuni: {"luukku": Node3D (sarana alareunassa, rotation.x 0 = kiinni, PI / 2 = auki vaakaan), "kahva": kahvan
## keskikohta luukun avaruudessa, "sisus": uunin sisätilan pohjan keskikohta, "koko": sisätilan leveys, korkeus, syvyys,
## "kannakkeet": [korkeus...] peltien kannakkeiden tasot}.
var uuni := {}
var radio_hint := ""  # main.gd: radion vihje (MM-finaali 1995, mm_radio_game.gd)
var radio: Node3D  # transistoriradio pöydän itäpäässä
var radio_ant: Node3D  # teleskooppiantennin nivel (kiertyy y-akselin ympäri)
var radio_dial: MeshInstance3D  # asteikon lasi (hehkuu, kun radio on päällä)
const RADIO_POS := Vector3(0.68, 0.8, 0.45)  # lipaston päällä takan vieressä (lipasto x 0,47..0,97, z 0..0,7, korkeus 0,8)
var _pa_players: Array[AudioStreamPlayer3D] = []
var pa := {}  # keikkakamat: PA_PAIKAT-avain -> solmu (keikkakamat.gd)
var pa_johdot := {}  # tulo -> johto (pa_johto.gd), kun kytketty
var pa_kytkennat := {}  # tulo -> lähtö
var pa_mikkijohto: Node3D
var pa_liuut := {}  # liukujen asennot pelin lopusta
var pa_potku := 0.0  # paukahdus: kartiot hyppäävät (pa_game.gd)
var pa_kierto := 0.0  # mikin kierto 0..1 (mittari ja kartiot, pa_game.gd)
var pa_nauha := false  # Walkmanin kelat pyörivät pelin ajan
var _pa_kiepit: Array[Node3D] = []
var _pa_virrat := [false, false]  # mikseri, pääte
var _pa_taso := 0.0
var _pa_kartio_z := 0.0
## Likaisia astioita tiskipöydällä (Santun homma: tiski_game.gd). 0 = tiskipöytä on siisti.
var dishes := 0
var _dish_pile: Node3D
var _ikkunat: Array = []  # ulkoikkunat ja lasiovi: maisema kellon mukaan (Koti.paivita_taivas)
var _boots: Node3D  # ovensuun kumisaappaat (piilossa, kun ne ovat pelaajan jalassa)


func _ready() -> void:
	_build_room()
	_build_wine_buckets()
	_build_kitchen_dining()
	_build_bedroom()
	Koti.yhdista(self, _viitteet())  # tuvan, keittiön ja makuuhuoneen osat; pesutilat rakennetaan vasta tämän jälkeen
	_build_bath_sauna()
	_build_pa()
	_build_radio()
	# Kumisaappaat kuramatolla päätyseinällä punaisen uunin (z -0,1..0,5) vieressä ikkunan puolella, kärjet tupaan (+X);
	# maton takareuna 1 cm seinän pinnasta (uunin takapinta x -HALF.x + 0,1), 5 cm rako uuniin (käyttäjän toive).
	_boots = Saappaat.build(self, Vector3(-HALF.x + 0.1 + 0.01 + 0.25, 0, 0.5 + 0.05 + 0.375), Vector3(1, 0, 0))  # oletusmatto (tilaa on)
	_santtu = Looks.make(self, Mokki.SANTTU_LOOK)
	_santtu.play("Idle", 0.0)
	_santtu_body = StaticBody3D.new()
	_santtu_body.add_child(B.capsule_shape(0.3, 1.8))
	_santtu.add_child(_santtu_body)
	_bubble = B.bubble(self, Vector3.ZERO, Color.WHITE, 0.7)
	_santtu_hide()
	Koti.paivita_taivas(_ikkunat, S.kello_min(self))
	_build_portal_view()
	walker = Walker.new()
	walker.position = SPOTS.ovi[0]
	walker.bounds = [Rect2(-HALF.x, BACK, HALF.x * 2.0, HALF.y - BACK)]  # ovien aukoista ei ulos
	add_child(walker)
	walker.visible = false  # pelaajan sisähahmo näkyy vain sisällä (ikkunoista ei saa näkyä toista pelaajaa)
	_yhdista(3.0)
	S.vain_lahelta(self)


## Skriptin muuttujissa olevat solmut (TV:n ruutu, keikkakamat, takan tuli, ikkunat ...): niitä ei yhdistetä muihin.
func _viitteet() -> Dictionary:
	var refs := {}
	for prop in get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			B._collect_refs(get(prop.name), refs, 2)
	return refs


## Tasaväriset staattiset osat (laatikot, sylinterit, pallot) lohkoittain muutamaksi erämeshiksi kuten
## B.merge_static maailmalle: vähemmän piirtokutsuja. Ikkunaseinien osat (oma näkyvyyskerros), muuttujissa olevat
## (TV:n ruutu, PA:n valot, astiapino, takan tuli, radio, kävelijä, Santtu), piilotettavat ja skriptilliset jäävät ennalleen.
func _yhdista(cell: float) -> void:
	var refs := _viitteet()
	var batches := {}
	var merged: Array[MeshInstance3D] = []
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if refs.has(mi) or mi.layers != 1 or mi.get_child_count() > 0 or not (mi.mesh is PrimitiveMesh) or not mi.visible:
			continue
		var m := mi.material_override as StandardMaterial3D
		if m == null or m.get_class() != "StandardMaterial3D" or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
				or m.emission_enabled or m.metallic != 0.0 or not is_equal_approx(m.roughness, 0.85) or m.albedo_texture != null \
				or m.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL or m.vertex_color_use_as_albedo or m.albedo_color.a < 1.0:
			continue
		var xf := mi.transform
		var a: Node = mi.get_parent()
		var ok := true
		while a != self:
			if a == null or refs.has(a) or a.get_script() != null or not (a is Node3D) or not (a as Node3D).visible:
				ok = false
				break
			xf = (a as Node3D).transform * xf
			a = a.get_parent()
		if not ok:
			continue
		var key := Vector3i(floori(xf.origin.x / cell), floori(xf.origin.z / cell), mi.cast_shadow)
		if not batches.has(key):
			batches[key] = B.Batch.new()
		(batches[key] as B.Batch).add(mi.mesh as PrimitiveMesh, xf, m.albedo_color)
		merged.append(mi)
	for key: Vector3i in batches:
		var out := MeshInstance3D.new()
		out.name = "Era_%d_%d" % [key.x, key.y]
		out.mesh = (batches[key] as B.Batch).commit()
		out.material_override = B.vcol_srgb_mat()
		out.cast_shadow = key.z as GeometryInstance3D.ShadowCastingSetting
		add_child(out)
	for mi in merged:
		mi.get_parent().remove_child(mi)
		mi.queue_free()


func enter(door := "ovi") -> void:
	active = true
	Koti.paivita_taivas(_ikkunat, S.kello_min(self))
	portal_extras.visible = false  # ylhäältä kuvattuna katto ja täyskorkeat väliseinät peittäisivät
	walker.visible = true
	_enter_frame = Engine.get_process_frames()  # sisään vienyt E ei saa samalla ruudulla viedä ulos
	if door == "ovi2":
		walker.position = SPOTS.ovi2[0] + Vector3(0, 0, 0.9)  # pesuhuoneeseen
		walker.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	else:
		walker.position = SPOTS.ovi[0] + Vector3(0, 0, 1.5)
		walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))  # katse tupaan (walkerin kääntö on yaw_to:n vastainen)
	walker.activate()
	_santtu_hide()


func leave() -> void:
	active = false
	portal_extras.visible = true
	_katto_lahelta = false
	walker.nouse()
	walker.visible = false
	walker.controls_enabled = false
	_santtu_hide()


# --- Näkymä ikkunoista (mokki_ikkunat.gd) ---------------------------------------------------

## Ulkoseinät, joiden ikkunoista sisään katsotaan: oma näkyvyyskerros kullekin, ettei seinä peitä näkymää sen
## omasta ikkunasta (ikkunan kamera jättää kerroksen pois; pelin muut kamerat näkevät seinän normaalisti).
const PORTAL_LAYERS := {"etu": 1 << 14, "pesu": 1 << 14, "taka": 1 << 15, "lovi": 1 << 16}
const ALUSTA_KERROS := 1 << 17  # huoneen tumma alusta: ikkunoiden kamerat jättävät sen pois
## Viitepisteet: ulkoseinän kohta tässä kehyksessä (lattia y 0), joka vastaa mökin rungon ikkunaseinän kohtaa
## (mokki.gd PORTAL_REFS). etu = keittiön ikkunat kuistin seinällä, pesu = pesuhuoneen ovi ja ikkunat, taka =
## makuuhuoneen ikkuna, lovi = lasiovi.
const PORTAL_REFS := {"etu": Vector3(-3.3, 0, BACK), "pesu": Vector3(2.0, 0, BACK), "taka": Vector3(4.0, 0, HALF.y),
	"lovi": Vector3(-6.3, 0, -1.8)}
## Ulkoa katsottaessa näkyvä katto ja täyskorkeat seinät (sisällä piilossa, ks. enter/leave).
var portal_extras: Node3D
var _katto_lahelta := false


func _build_portal_view() -> void:
	# Ulkoseinät (ja niiden ovet, ikkunat ja listat) kerroksiinsa: ohut kappale seinän tasossa.
	var inv := global_transform.affine_inverse()
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var bb: AABB = (inv * m.global_transform) * m.get_aabb()
		if bb.size.z > 0.32:
			continue
		var cz := bb.get_center().z
		if absf(cz - BACK) < 0.22 and bb.end.x > NOTCH.end.x + 0.05:
			m.layers = PORTAL_LAYERS.etu
		elif absf(cz - HALF.y) < 0.22:
			m.layers = PORTAL_LAYERS.taka
		elif absf(cz - NOTCH.end.y) < 0.25 and bb.position.x < NOTCH.end.x - 0.05:
			m.layers = PORTAL_LAYERS.lovi
	portal_extras = Node3D.new()
	portal_extras.name = "IkkunaNakyma"
	add_child(portal_extras)
	_saunan_ylaosat()
	if wc_node != null:  # vessapelin kamera on huoneen sisällä silmien korkeudella: katto ja seinien yläosat näkyviin
		(wc_node.get_meta("wc") as Dictionary)["nayta"] = [portal_extras]
	var panel := PANEL
	var depth := HALF.y - BACK
	# Katto (varjostaa huoneen auringolta): vaalea paneelikatto, ja matalien seinien yläosat seinän korkeuteen.
	var roof := B.mesh(portal_extras, B.boxm(Vector3(HALF.x * 2.0 + 0.3, 0.12, depth + 0.3)), Vector3(0, WALL_H + 0.06, (HALF.y + BACK) / 2.0), panel.darkened(0.1))
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_pinta(roof, _paneeli(Color(0.96, 0.92, 0.82), 0.0))
	# Kattovalaisimet (vain ulkoa ikkunoista: sisällä yläkamera katsoisi niitä tyhjän päällä): oranssi 70-luvun kupu
	# ruokapöydän yllä, opaalilasinen pallo keittiössä ja kangaskupu makuuhuoneessa. Valo tulee huoneen valoista.
	for l: Array in [[Vector3(-3.0, 0, 1.55), 0], [Vector3(-2.6, 0, -3.4), 1], [Vector3(3.9, 0, 1.4), 2]]:
		var lc: Vector3 = l[0]
		var ly := 1.85 if int(l[1]) == 0 else 2.1
		K.putki(portal_extras, lc + Vector3(0, WALL_H, 0), lc + Vector3(0, ly + 0.08, 0), 0.005, B.mat(Color(0.12, 0.11, 0.1)), 6)
		match int(l[1]):
			0:
				_osa(B.cyl(0.05, 0.22, 0.17, 24), lc + Vector3(0, ly, 0), K.emali(Color(0.93, 0.52, 0.12)), Vector3.ZERO, portal_extras)
				_osa(B.sphere(0.04, 12), lc + Vector3(0, ly - 0.06, 0), K.hehku(Color(1.0, 0.86, 0.6), 2.0), Vector3.ZERO, portal_extras)
			1:
				_osa(B.cyl(0.03, 0.03, 0.04, 12), lc + Vector3(0, ly + 0.05, 0), K.emali(Color(0.9, 0.9, 0.88)), Vector3.ZERO, portal_extras)
				_osa(B.sphere(0.13, 18), lc + Vector3(0, ly - 0.1, 0), K.hehku(Color(1.0, 0.95, 0.85), 0.7), Vector3.ZERO, portal_extras)
			_:
				_osa(B.cyl(0.16, 0.18, 0.2, 24), lc + Vector3(0, ly - 0.05, 0), K.kangas(Color(0.95, 0.9, 0.78), 5), Vector3.ZERO, portal_extras)
				_osa(B.sphere(0.035, 10), lc + Vector3(0, ly - 0.1, 0), K.hehku(Color(1.0, 0.86, 0.6), 2.0), Vector3.ZERO, portal_extras)
	# Makuuhuoneen ikkuna tien puoleisen seinän yläosassa (rungon ikkuna x 2,7 -> sisätilan 4,0) verhoineen: näkyy
	# muista ikkunoista; makuuhuoneen ikkunanäkymä jättää sen pois kuten seinänkin.
	var bw := _ikkuna(Vector3(4.0, 1.4, HALF.y - WT), Vector3(0, 0, -1), 1.0, 1.1, Color(0.95, 0.95, 0.93), 0.14, portal_extras)
	var verho := K.kangas(Color(0.55, 0.4, 0.7), 4, Color(0.85, 0.75, 0.92), Color(0.35, 0.2, 0.45), 0.14)
	for s in [-1.0, 1.0]:
		_osa(B.boxm(Vector3(0.3, 1.4, 0.03)), Vector3(4.0 + s * 0.68, 1.4, HALF.y - WT - 0.035), verho, Vector3.ZERO, portal_extras)
	for m in bw.get_children() + portal_extras.get_children().slice(-2):
		(m as GeometryInstance3D).layers = PORTAL_LAYERS.taka
	# Rungon vasen keittiön ikkuna osuu sisätilassa kaappien kohtaan (x -4,5, jossa ei ole ikkunaa): sen edessä on suljettu verho, joka
	# peittää kaappien ja tason takaosat. Oikean ikkunan (x -2,1) alareunassa ikkunalauta tason takareunan edessä.
	var kv := Koti.suljettu_verho(1.24, 1.3)
	kv.position = Vector3(-4.5, 1.36, BACK + 0.035)
	portal_extras.add_child(kv)
	_box(Vector3(1.1, 0.13, 0.06), Vector3(-2.11, 0.865, BACK + 0.04), Color(0.93, 0.92, 0.88), Vector3.ZERO, portal_extras)
	var low := [[Vector2(1.0, -0.6), Vector2(HALF.x, -0.6), LOW_WALL, panel.darkened(0.05), 0],
		[Vector2(1.0, SAUNA.position.y), Vector2(SAUNA_DOOR.x, SAUNA.position.y), LOW_WALL, Color(0.3, 0.22, 0.15), 0],
		[Vector2(SAUNA_DOOR.y, SAUNA.position.y), Vector2(SAUNA.end.x, SAUNA.position.y), LOW_WALL, Color(0.3, 0.22, 0.15), 0],
		[Vector2(-HALF.x, HALF.y), Vector2(HALF.x, HALF.y), 0.5, panel, PORTAL_LAYERS.taka]]
	for w in low:
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		var y0: float = w[2]
		var c := (a + b) / 2.0
		var top := B.mesh(portal_extras, B.boxm(Vector3(maxf(absf(b.x - a.x), 0.15), WALL_H - y0, maxf(absf(b.y - a.y), 0.15))),
			Vector3(c.x, (WALL_H + y0) / 2.0, c.y), w[3])
		if int(w[4]) != 0:
			top.layers = int(w[4])
		var wc: Color = w[3]
		_pinta(top, _paneeli(wc, 0.0 if wc.r < 0.5 else 0.06))


# --- Santun käynnit sisällä ---------------------------------------------------------------

func _santtu_hide() -> void:
	santtu_in = false
	_santtu_leaving = false
	_santtu_stand = ""
	_santtu_path.clear()
	_santtu.visible = false
	_santtu_body.process_mode = Node.PROCESS_MODE_DISABLED  # ei törmäystä poissa ollessa
	_bubble.text = ""
	_bubble_t = 0.0


## Santtu sisälle seisomapaikalle where ("" = lähin pelaajaa). Jo sisällä: siirtyy tarvittaessa ja jää pidempään.
func santtu_come(where := "") -> void:
	if poissa_fn.is_valid() and poissa_fn.call():
		return
	_santtu_stay = SANTTU_STAY
	if where == "":
		var bd := INF
		for id in SANTTU_STANDS:
			var d: float = walker.position.distance_to(SANTTU_STANDS[id][-1])
			if d < bd:
				bd = d
				where = id
	if santtu_in and where == _santtu_stand and not _santtu_leaving:
		return
	var path: Array = []
	if not santtu_in:
		_santtu.position = SANTTU_DOOR
		_santtu.visible = true
		path.append(SANTTU_HUB)
	else:
		path.append(SANTTU_HUB)  # tuvan keskeltä uudelle paikalle (oviaukot ja väliseinät kierretään sitä kautta)
		if _santtu_stand != "" and _santtu_path.is_empty() and not _santtu_leaving:
			var back: Array = SANTTU_STANDS[_santtu_stand].duplicate()
			back.reverse()
			path = back.slice(1) + path
	path.append_array(SANTTU_STANDS[where])
	santtu_in = true
	_santtu_leaving = false
	_santtu_stand = where
	_santtu_walk(path)


func _santtu_walk(path: Array) -> void:
	_santtu_path = path
	_santtu_body.process_mode = Node.PROCESS_MODE_DISABLED  # kävellessä ei tönäise pelaajaa
	_santtu.play("Walk", 0.2)


func _santtu_leave() -> void:
	var path: Array = SANTTU_STANDS[_santtu_stand].duplicate()
	path.reverse()
	path = path.slice(1) + [SANTTU_HUB, SANTTU_DOOR]
	_santtu_leaving = true
	_santtu_walk(path)


func _santtu_tick(delta: float) -> void:
	if not santtu_in:
		return
	if not _santtu_path.is_empty():
		var to: Vector3 = _santtu_path[0]
		var d := to - _santtu.position
		d.y = 0.0
		var step := SANTTU_WALK * delta
		if d.length() <= step:
			_santtu.position = to
			_santtu_path.pop_front()
		else:
			_santtu.position += d.normalized() * step
		if d.length() > 0.01:
			_santtu.rotation.y = B.yaw_to(d)
		if _santtu_path.is_empty():
			if _santtu_leaving:
				_santtu_hide()
				return
			_santtu_body.process_mode = Node.PROCESS_MODE_INHERIT
			_santtu.play("Idle_Talking" if _bubble_t > 0.0 else "Idle", 0.3)
	else:
		var to_p := walker.position - _santtu.position
		to_p.y = 0.0
		if to_p.length() > 0.3:
			_santtu.rotation.y = lerp_angle(_santtu.rotation.y, B.yaw_to(to_p), minf(delta * 4.0, 1.0))
		if not busy and _bubble_t <= 0.0:
			_santtu_stay -= delta
			if _santtu_stay <= 0.0:
				_santtu_leave()
	_bubble.rest = _santtu.position + Vector3(0, 1.9, 0)
	_bubble.position = _bubble.rest


## Välianimaation ajaksi piiloon: kävelijä ja sisä-Santtu kuplineen.
func cutscene_nodes() -> Array:
	return [walker, _santtu, _bubble]


## Sisäsaunan asettelu välianimaatiolle (cutscene.gd SAUNA_SAVU:n avaimet, tämän solmun kehyksessä): istutaan
## peräseinän lauteella kasvot ovelle (-Z), kiuas vasemmalla, kiulu lattialla jalkojen vieressä. Huoneella ei ole
## kattoa eikä täyskorkeita seiniä (yläkamera), joten välianimaatio rakentaa ne (shell).
func sauna_layout() -> Dictionary:
	var hero := Vector3(3.0, 0.5, -1.23)
	return {
		"title": "SISÄSAUNA", "intro": "Mäntylauteet ja tikittävä kiuas. Lasiovesta kajastaa pesuhuoneen valo.",
		"hero": hero, "face": Vector3(0, 0, -1), "stones": Vector3(1.39, 0.85, -1.0), "over": Vector3(1.55, 1.08, -1.0),
		"kiulu": Vector3(2.4, 0.27, -1.55), "kiulu_prop": true, "rest_cup": Vector3(2.5, 0.45, -1.4),
		"ember": Vector3(1.4, 1.1, -1.0), "ember_shadow": false, "window": Vector3(2.85, 1.3, -2.45), "coals": null,
		"haze": Vector3(3.1, 2.0, -1.6), "haze_ext": Vector3(2.0, 0.15, 0.9),
		"shell": [SAUNA, 2.3, SAUNA_DOOR],
		"shots": [[Vector3(4.9, 1.7, -2.4), Vector3(4.8, 1.72, -2.35), Vector3(2.2, 0.9, -1.0), Vector3(2.3, 1.0, -1.0), 4.0],
			[Vector3(2.3, 1.35, -2.3), Vector3(2.25, 1.3, -2.25), Vector3(1.6, 0.95, -1.0), Vector3(1.6, 1.0, -0.95), 4.0],
			[Vector3(3.0, 1.5, -1.95), Vector3(3.0, 1.55, -1.85), Vector3(3.0, 1.55, -0.95), Vector3(3.0, 1.6, -0.95), 4.5],
			[Vector3(4.3, 1.5, -2.2), Vector3(4.8, 1.6, -2.45), Vector3(2.8, 1.0, -1.1), Vector3(3.0, 1.1, -1.0), 7.0]],
		"door": [Vector3(2.85, 0.03, -3.2), Vector3(2.85, 0.03, -2.3)], "stand": Vector3(3.45, 0.03, -1.8),
		"seat": Vector3(3.8, 0.5, -1.23), "bench_y": 0.93,  # peräseinän lauteen yläpinta (_build: y 0,9, paksuus 0,06)
		"santtu_shot": [Vector3(1.7, 1.6, -0.8), Vector3(1.75, 1.6, -0.85), Vector3(2.9, 1.0, -2.5), Vector3(3.3, 0.9, -1.6), 6.0],
	}


## Seisooko Santtu sisällä paikallaan (juttelu E:llä).
func santtu_here() -> bool:
	return santtu_in and not _santtu_leaving and _santtu_path.is_empty()


## Likaiset astiat tiskipöydälle (n kpl, 0 = siisti).
func set_dishes(n: int) -> void:
	dishes = n
	if _dish_pile != null:
		_dish_pile.visible = n > 0
		for i in _dish_pile.get_child_count():
			(_dish_pile.get_child(i) as Node3D).visible = i < n


## Paapelin viinisaavi pöntön takana olevan seinän keskellä: puinen saavi vanteineen, liina ja vesilukko.
## x 6,35: jalusta jää 0,18 m irti ulkoseinästä, ja saunan päätyseinän ja törmäyslaatikon väliin jää 0,7 m, joten kävelijä
## (säde 0,3) pääsee saavin viereen pisteeseen "sangot" (x 6,1:llä väli oli 0,45 m eikä saaville päässyt).
const WINE_VAT := Vector3(6.35, 0, -1.78)  # irti seinästä: matalan seinän takaa näkyy, että se on puinen saavi


func _build_wine_buckets() -> void:
	var c := WINE_VAT
	var parts := B.wine_vat(self, c)  # sama saavi kuin autotallissa
	_wine_liquid.append(parts[0])
	_wine_cloth.append(parts[1])
	for i in 3:
		var bl := B.guide(self, "blub", c + Vector3(0, 1.0, 0), 26, Color(0.9, 0.7, 0.85), true)
		bl.visible = false
		_blubs.append(bl)
	set_wine("")


func set_wine(stage: String) -> void:
	wine_stage = stage
	for l in _wine_liquid:
		l.visible = stage != ""
		(l.material_override as StandardMaterial3D).albedo_color = Color(0.45, 0.05, 0.2) if stage == "valmis" \
			else Color(0.35, 0.12, 0.25)
	for c in _wine_cloth:
		c.visible = stage == "kay"
	for bl in _blubs:
		bl.visible = false


## Santun poissaolo (main.gd arki.santtu_poissa): asioilla Vaalassa Santtu ei tule sisälle eikä huuda pihalta.
var poissa_fn := Callable()
## Tosi, kun keitetty kuppi viedään Santulle pihalle (main.gd): silloin Santtu ei tule sisälle kahville.
var kahvi_ulos_fn := Callable()


## Santun repliikki: come = Santtu tulee sisälle sanomaan sen, muuten huuto pihalta ulko-oven kohdalla.
func say(text: String, come := true) -> void:
	if poissa_fn.is_valid() and poissa_fn.call():
		return
	if come:
		santtu_come()
	_bubble_t = 3.2
	if not santtu_in:
		_bubble.text = "Santtu (pihalta): " + text
		_bubble.rest = SANTTU_DOOR + Vector3(0, 2.0, 0.4)
		_bubble.position = _bubble.rest
		return
	_bubble.text = "Santtu: " + text
	if _santtu_path.is_empty():
		_santtu.play("Idle_Talking", 0.3)


## Telkkari päälle, ja pelaaja istuu sohvalle katsomaan (V-755). Kamera istujan takaa viistosti: ruutu ja katsoja kuvassa.
## Noustessa telkkari sammuu.
func katso_tv() -> void:
	_tv_screen.material_override = TvKuva.materiaali(TvKuva.laji_ajasta(float(get_tree().current_scene.get("clock_min")) if get_tree().current_scene.get("clock_min") != null else 1080.0), TV_RUUTU)
	_tv_screen.visible = true
	_tv_valo.visible = true
	if not walker.nousi.is_connected(_tv_kiinni):
		walker.nousi.connect(_tv_kiinni)
	walker.istu(TV_ISTUIN, Vector3(0, 0, -1), [Vector3(-2.35, 1.75, 3.35), Vector3(-3.75, 0.85, 0.2)])


func _tv_kiinni() -> void:
	_tv_screen.visible = false
	_tv_valo.visible = false


func _process(delta: float) -> void:
	_bubble_t -= delta
	if _bubble_t <= 0.0 and _bubble.text != "":
		_bubble.text = ""
		if santtu_here():
			_santtu.play("Idle", 0.3)
	_santtu_tick(delta)
	if _tv_screen != null and _tv_screen.visible:
		_tv_valo.light_energy = TvKuva.hehku(Time.get_ticks_msec() / 1000.0)
	if active and portal_extras != null:  # katto näkyviin, kun istujan lähikamera on laskeutunut huoneeseen (V-755)
		var kam := get_viewport().get_camera_3d()
		if walker.istuu and kam != null and to_local(kam.global_position).y < WALL_H - 0.05:
			portal_extras.visible = true
			_katto_lahelta = true
		elif _katto_lahelta:
			portal_extras.visible = false
			_katto_lahelta = false
	if active and not pa.is_empty():
		_pa_elo(delta)
	if wine_stage == "kay":
		_blub_t -= delta
		if _blub_t <= 0.0:
			_blub_t = randf_range(1.4, 2.8)
			for bl in _blubs:
				if not bl.visible:
					bl.visible = true
					bl.position = WINE_VAT + Vector3(randf_range(-0.15, 0.15), 1.05, 0)
					bl.modulate.a = 1.0
					break
		for bl in _blubs:
			if bl.visible:
				bl.position.y += delta * 0.4
				bl.modulate.a -= delta * 0.6
				if bl.modulate.a <= 0.0:
					bl.visible = false
	_boots.visible = Saappaat.at_mat("mokki")
	if not active or busy:
		hint = ""
		spot = ""
		return
	_chat_t -= delta
	if _chat_t <= 0.0:
		_chat_t = randf_range(12.0, 20.0)
		if santtu_here():  # sisällä vain asialla: juttelee, kun on jo tuvassa
			say((SANTTU_PA_LINES if pa_on and randf() < 0.5 else S.ilman_iltakahvia(SANTTU_IN_LINES, S.kello_min(self))).pick_random())
	var p := walker.position
	var best := ""
	var bd := 1.3
	for id in SPOTS:
		var d := Vector2(p.x - SPOTS[id][0].x, p.z - SPOTS[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	if santtu_here() and Vector2(p.x - _santtu.position.x, p.z - _santtu.position.z).length() < 1.4:
		best = "santtu"
	hint = ""
	spot = best
	if best == "":
		return
	hint = "[E] Jutskaa Santun kanssa" if best == "santtu" else SPOTS[best][1]
	if best == "saappaat":
		hint = Saappaat.hint("mokki")
	if best == "pa" and pa_on:
		hint = "[E] Sammuta PA (pääte ensin pois)"
	if best == "takka" and takka_on:
		hint = "Takka lämmittää mukavasti."
		return
	if best == "radio" and radio_hint != "":
		hint = radio_hint
	if best == "tiskit":
		if dishes <= 0:
			hint = "Tiskipöytä on siisti."
			return
		hint = "[E] Tiskaa astiat (%d likaista)" % dishes
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	match best:
		"ovi", "ovi2":
			exit_door = best
			exited.emit()
		"sanky":
			slept.emit()
		"santtu":
			say(S.ilman_iltakahvia(SANTTU_IN_LINES, S.kello_min(self)).pick_random())
		"takka":
			takka_on = true
			_takka_fire.visible = true
			Sfx.play("tulitikku", -2.0)
			acted.emit("takka")
		"tv":
			katso_tv()
			acted.emit("tv")
		"kahvi":
			# Kuppi viedään Santulle kannolle (prologi, kahvihomma): Santtu ei tule sisälle tarjoamaan (main.gd puhuu).
			if not (kahvi_ulos_fn.is_valid() and kahvi_ulos_fn.call()):
				say("Suodatinkahvia! Ota mukiin, lisää löytyy.")
			acted.emit("kahvi")
		_:
			acted.emit(best)


# --- Rakennus ---------------------------------------------------------------------

## Santun transistoriradio pöydän itäpäässä: musta muovikotelo, hopeinen kaiutinritilä reikineen, asteikon lasi
## meripihkan värisenä, kaksi nuppia, kantokahva ja kromattu teleskooppiantenni vasemmassa yläkulmassa (sohvan puolella) (nivel radio_ant,
## kiertyy pystyakselin ympäri, kallistus 35°). Radion oma etupuoli on -Z; lipastolla se on käännetty tupaan päin (-X).
func _build_radio() -> void:
	radio = Node3D.new()
	radio.position = RADIO_POS
	radio.rotation.y = PI / 2.0  # paikallinen -Z -> maailman -X (tupaan)
	add_child(radio)
	var body := Color(0.13, 0.13, 0.14)
	var chrome := Color(0.82, 0.83, 0.86)
	B.mesh(radio, B.boxm(Vector3(0.36, 0.2, 0.11)), Vector3(0, 0.1, 0), body)
	B.mesh(radio, B.boxm(Vector3(0.37, 0.012, 0.115)), Vector3(0, 0.197, 0), body.lightened(0.15))  # yläreunan kiilto
	B.mesh(radio, B.boxm(Vector3(0.34, 0.01, 0.1)), Vector3(0, 0.003, 0), Color(0.05, 0.05, 0.05))  # jalka
	# Kaiutinritilä (vasen puoli): hopeinen levy ja reikärivit.
	B.mesh(radio, B.boxm(Vector3(0.16, 0.15, 0.004)), Vector3(-0.08, 0.095, -0.056), chrome.darkened(0.15))
	for i in 7:
		for j in 6:
			B.mesh(radio, B.cyl(0.005, 0.005, 0.003, 6), Vector3(-0.145 + i * 0.022, 0.04 + j * 0.022, -0.059), Color(0.08, 0.08, 0.09), Vector3(90, 0, 0))
	# Asteikko ja nuput (oikea puoli).
	radio_dial = B.mesh(radio, B.boxm(Vector3(0.14, 0.05, 0.004)), Vector3(0.09, 0.14, -0.056), Color(0.85, 0.6, 0.2))
	radio_dial.material_override = B.unshaded(Color(0.55, 0.4, 0.15))
	for k in 5:
		B.mesh(radio, B.boxm(Vector3(0.002, 0.03, 0.002)), Vector3(0.035 + k * 0.027, 0.14, -0.059), Color(0.15, 0.1, 0.05))
	for kx in [0.05, 0.13]:
		B.mesh(radio, B.cyl(0.018, 0.018, 0.02, 12), Vector3(kx, 0.06, -0.062), chrome, Vector3(90, 0, 0))
		B.mesh(radio, B.boxm(Vector3(0.003, 0.02, 0.004)), Vector3(kx, 0.066, -0.073), Color(0.1, 0.1, 0.1))
	# Kantokahva.
	for hx in [-0.15, 0.15]:
		B.mesh(radio, B.boxm(Vector3(0.015, 0.05, 0.02)), Vector3(hx, 0.22, 0), chrome)
	B.mesh(radio, B.boxm(Vector3(0.32, 0.015, 0.022)), Vector3(0, 0.245, 0), chrome)
	# Teleskooppiantenni: nivel vasemmassa yläkulmassa, neljä sisäkkäistä kromiputkea.
	radio_ant = Node3D.new()
	radio_ant.position = Vector3(-0.165, 0.2, 0.03)
	radio.add_child(radio_ant)
	B.mesh(radio_ant, B.sphere(0.012, 8), Vector3.ZERO, chrome)
	var tilt := Node3D.new()
	tilt.rotation.z = deg_to_rad(35.0)  # kallistus ulospäin (-X), kierto radio_ant.rotation.y
	radio_ant.add_child(tilt)
	for k in 4:
		var r := 0.006 - k * 0.0012
		B.mesh(tilt, B.cyl(r, r, 0.16, 6), Vector3(0, 0.08 + k * 0.15, 0), chrome.lightened(k * 0.03))
	B.mesh(tilt, B.sphere(0.006, 6), Vector3(0, 0.62, 0), chrome)


## Seinä (törmäyksellä) paikallisesta pisteestä a pisteeseen b (akselinsuuntainen), korkeus h.
func _wall(a: Vector2, b: Vector2, h: float, col: Color, collide_h := WALL_H) -> MeshInstance3D:
	return B.wall(self, a, b, h, col, collide_h, 0.15)


## Seinä, jossa on aukko ikkunalle tai ovelle: törmäys kuten _wall (umpinainen, ulos kuljetaan toimintopisteestä), näkyvä seinä paloina
## aukon ympärillä. u0..u1 = aukko seinän suunnassa (x tai z), y0..y1 = korkeus.
func _wall_aukko(a: Vector2, b: Vector2, mat: ShaderMaterial, u0: float, u1: float, y0: float, y1: float) -> void:
	var x_suunta := absf(b.x - a.x) > absf(b.y - a.y)
	var alku := minf(a.x, b.x) if x_suunta else minf(a.y, b.y)
	var loppu := maxf(a.x, b.x) if x_suunta else maxf(a.y, b.y)
	for q: Array in [[alku, u0, 0.0, WALL_H], [u1, loppu, 0.0, WALL_H], [u0, u1, y1, WALL_H], [u0, u1, 0.0, y0]]:
		var u: float = (float(q[0]) + float(q[1])) / 2.0
		var lev: float = float(q[1]) - float(q[0])
		var h: float = float(q[3]) - float(q[2])
		if h < 0.01 or lev < 0.01:
			continue
		var y: float = (float(q[2]) + float(q[3])) / 2.0
		_pinta(_box(Vector3(lev, h, 0.15) if x_suunta else Vector3(0.15, h, lev), Vector3(u, y, a.y) if x_suunta else Vector3(a.x, y, u), Color.WHITE), mat)
	var k := (alku + loppu) / 2.0
	_col(Vector3(loppu - alku, WALL_H, 0.15) if x_suunta else Vector3(0.15, WALL_H, loppu - alku),
		Vector3(k, WALL_H / 2.0, a.y) if x_suunta else Vector3(a.x, WALL_H / 2.0, k))


## Maalattu jalkalista (ja kattolista) seinän sisäpintaa pitkin pisteestä a pisteeseen b, n = sisänormaali.
func _listat(a: Vector2, b: Vector2, n: Vector2, katto := true) -> void:
	var c := (a + b) / 2.0
	var pit := a.distance_to(b)
	for q: Array in [[0.035, 0.07, 0.014], [WALL_H - 0.022, 0.044, 0.024]]:
		if float(q[0]) > 1.0 and not katto:
			continue
		var p := c + n * float(q[2]) / 2.0
		_box(Vector3(pit, q[1], q[2]) if absf(n.y) > 0.5 else Vector3(q[2], q[1], pit), Vector3(p.x, q[0], p.y), Color(0.95, 0.94, 0.9))


## Kiinteä huonekalu (laatikko törmäyksellä).
func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


# --- Rakennusapurit ---------------------------------------------------------------

const WT := 0.075  # seinän puolipaksuus (_wall: 0,15): sisäpinta on seinälinjasta tämän verran
const PANEL := Color(0.9, 0.89, 0.83)  # vaaleat paneeliseinät kuten kuvissa
const PINE := Color(0.72, 0.52, 0.3)  # vaalea mänty (pöytä, penkki, vuodesohvat)
const COUNTER := Color(0.66, 0.48, 0.3)  # keittiön työtaso (sama kuin tiski_game.gd)
const KAAPPI := Color(0.94, 0.93, 0.89)  # keittiön kaappien ovet
const RUNKO := Color(0.78, 0.77, 0.73)  # kaappien runko: ovien raot näkyvät tummempina
const VETIN := Color(0.5, 0.33, 0.18)  # puiset vetimet


## Osa omalla materiaalilla (puu, kangas, emali, kromi).
func _osa(m: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO, p: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	(self if p == null else p).add_child(mi)
	return mi


## Puupala: syyt pisimmän sivun suuntaan (kuten kalusteet.gd _puu).
func _puu(size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO, p: Node3D = null) -> MeshInstance3D:
	var ax := 0
	if size.y >= size.x and size.y >= size.z:
		ax = 1
	elif size.z >= size.x:
		ax = 2
	return _osa(B.boxm(size), pos, K.puu(c, ax), rot, p)


## Tasavärinen laatikko (yhdistetään lopuksi erämeshiksi, _yhdista).
func _box(size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO, p: Node3D = null) -> MeshInstance3D:
	return B.mesh(self if p == null else p, B.boxm(size), pos, c, rot)


## Törmäyslaatikko ilman näkyvää osaa (kalusteet koostuvat osista).
func _col(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.add_child(B.box_shape(size))
	add_child(body)


## Pinnan kuvio huoneen koordinaateissa (seinä-, laatta- ja lattiavarjostimen ofs = palan paikka).
func _pinta(mi: MeshInstance3D, mat: ShaderMaterial) -> MeshInstance3D:
	var m := mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("ofs", mi.position)
	mi.material_override = m
	return mi


## Kaluste paikalleen: sen paikallinen +Z (etu) osoittaa suuntaan etu.
func _aseta(n: Node3D, pos: Vector3, etu: Vector3, p: Node3D = null) -> Node3D:
	n.position = pos
	n.rotation.y = atan2(etu.x, etu.z)
	(self if p == null else p).add_child(n)
	return n


## Ikkuna seinän sisäpinnassa: c = keskikohta pinnassa, n = sisänormaali (huoneeseen), w x h = karmin mitat. Lasissa
## piha (taivas ja vihreä), karmi, pysty- ja vaakapuite ja halutessa ikkunalauta (syvyys lauta). Ulkoseinän ikkunan
## osat ovat ohuita seinän tasossa, joten _build_portal_view vie ne seinän kerrokseen (ikkunanäkymä ei näe niitä).
func _ikkuna(c: Vector3, n: Vector3, w: float, h: float, karmi: Color, lauta := 0.0, p: Node3D = null) -> Node3D:
	var r := _aseta(Node3D.new(), c, n, p)
	var gw := w - 0.12
	var gh := h - 0.12
	_box(Vector3(gw, gh * 0.55, 0.01), Vector3(0, gh * 0.225, 0.006), Color(0.66, 0.78, 0.86), Vector3.ZERO, r)  # taivas
	_box(Vector3(gw, gh * 0.45, 0.01), Vector3(0, -gh * 0.275, 0.006), Color(0.4, 0.55, 0.34), Vector3.ZERO, r)  # piha
	for s in [-1.0, 1.0]:
		_box(Vector3(w, 0.06, 0.05), Vector3(0, s * (h - 0.06) / 2.0, 0.025), karmi, Vector3.ZERO, r)
		_box(Vector3(0.06, h - 0.12, 0.05), Vector3(s * (w - 0.06) / 2.0, 0, 0.025), karmi, Vector3.ZERO, r)
	_box(Vector3(0.04, gh, 0.035), Vector3(0, 0, 0.02), karmi, Vector3.ZERO, r)
	_box(Vector3(gw, 0.035, 0.03), Vector3(0, gh * 0.18, 0.02), karmi, Vector3.ZERO, r)
	if lauta > 0.0:
		_box(Vector3(w + 0.1, 0.03, lauta), Vector3(0, -h / 2.0 - 0.015, lauta / 2.0), karmi, Vector3.ZERO, r)
	return r


## Ovi seinän sisäpinnassa (c = oven alareunan keskikohta pinnassa, n = sisänormaali): karmi, ovilehti ja lasiaukko
## (lasi = [leveys, korkeus], [0, 0] = umpiovi peileineen), kahva puolella kahva (+1 = paikallinen +X).
func _ovi(c: Vector3, n: Vector3, lehti: Color, lasi: Vector2, kahva: float, karmi := Color(0.95, 0.95, 0.93)) -> Node3D:
	var r := _aseta(Node3D.new(), c, n)
	var w := 0.95
	var h := 2.05
	for s in [-1.0, 1.0]:
		_box(Vector3(0.07, h, 0.05), Vector3(s * (w / 2.0 + 0.035), h / 2.0, 0.02), karmi, Vector3.ZERO, r)
	_box(Vector3(w + 0.14, 0.07, 0.05), Vector3(0, h + 0.035, 0.02), karmi, Vector3.ZERO, r)
	_box(Vector3(w, h, 0.03), Vector3(0, h / 2.0, 0.012), lehti, Vector3.ZERO, r)
	if lasi.x > 0.0:
		var gy := h - 0.15 - lasi.y / 2.0
		_box(Vector3(lasi.x, lasi.y * 0.55, 0.01), Vector3(0, gy + lasi.y * 0.225, 0.03), Color(0.66, 0.78, 0.86), Vector3.ZERO, r)
		_box(Vector3(lasi.x, lasi.y * 0.45, 0.01), Vector3(0, gy - lasi.y * 0.275, 0.03), Color(0.4, 0.55, 0.34), Vector3.ZERO, r)
		for s in [-1.0, 1.0]:  # lasilistat
			_box(Vector3(lasi.x + 0.06, 0.03, 0.02), Vector3(0, gy + s * (lasi.y / 2.0 + 0.015), 0.033), lehti.darkened(0.08), Vector3.ZERO, r)
			_box(Vector3(0.03, lasi.y, 0.02), Vector3(s * (lasi.x / 2.0 + 0.015), gy, 0.033), lehti.darkened(0.08), Vector3.ZERO, r)
	else:
		for py in [0.55, 1.45]:  # peilit
			_box(Vector3(w - 0.3, 0.7, 0.012), Vector3(0, py, 0.032), lehti.darkened(0.06), Vector3.ZERO, r)
	var hx := kahva * (w / 2.0 - 0.08)
	_osa(B.boxm(Vector3(0.04, 0.16, 0.012)), Vector3(hx, 1.0, 0.033), K.kromi(), Vector3.ZERO, r)
	_osa(B.boxm(Vector3(0.12, 0.018, 0.02)), Vector3(hx - kahva * 0.05, 1.03, 0.058), K.kromi(), Vector3.ZERO, r)
	_osa(B.boxm(Vector3(0.018, 0.018, 0.03)), Vector3(hx, 1.03, 0.045), K.kromi(), Vector3.ZERO, r)
	return r


## Oviaukon vuorilistat seinässä x = wx (aukko z0..z1, korkeus 2,05) molemmin puolin ja seinäpala aukon yläpuolelle.
func _aukko_x(wx: float, z0: float, z1: float, mat: ShaderMaterial) -> void:
	_pinta(_box(Vector3(0.15, WALL_H - 2.05, z1 - z0), Vector3(wx, (WALL_H + 2.05) / 2.0, (z0 + z1) / 2.0), Color.WHITE), mat)
	for s in [-1.0, 1.0]:
		var fx: float = wx + s * (WT + 0.006)
		for z in [z0 - 0.035, z1 + 0.035]:
			_box(Vector3(0.012, 2.12, 0.07), Vector3(fx, 1.06, z), Color(0.95, 0.94, 0.9))
		_box(Vector3(0.012, 0.07, z1 - z0 + 0.14), Vector3(fx, 2.085, (z0 + z1) / 2.0), Color(0.95, 0.94, 0.9))


## Seinän sisäpinnan paneeli (9 cm pystypaneeli, matalat urat; TAPETTI_SHADER paneeli koko korkeudelta).
func _paneeli(c: Color, likaa := 0.06) -> ShaderMaterial:
	return K.tapetti(c, Color.BLACK, Color.BLACK, 5, 0.3, likaa, 9.0, c)


func _build_room() -> void:
	# Harmaaksi maalattu, kulunut lautalattia (laudat pituussuunnassa).
	# Tumma alusta huoneen ympärillä: vain sisäkameralle. Ikkunan kamera on rinteen alta katsottaessa lattiaa alempana, ja alusta
	# peittäisi siltä koko näkymän (mustat ikkunat).
	var alusta := B.mesh(self, B.boxm(Vector3(80, 0.2, 80)), Vector3(0, -0.2, 0), Color(0.12, 0.12, 0.14))
	alusta.layers = ALUSTA_KERROS
	var depth := HALF.y - BACK
	var mid_z := (HALF.y + BACK) / 2.0
	_pinta(_box(Vector3(HALF.x * 2.0, 0.1, depth), Vector3(0, -0.05, mid_z), Color.WHITE),
		K.lattia(2, Color(0.5, 0.52, 0.53), Color(0.56, 0.44, 0.31), 0.14))
	# Lovi (ulkotilaa) vasemmassa nurkassa kuistin puolella: kuistin harmaantunut lankkukansi lattialautojen päällä.
	_pinta(_box(Vector3(NOTCH.size.x + 0.1, 0.02, NOTCH.size.y + 0.1), Vector3(NOTCH.get_center().x - 0.05, 0.02, NOTCH.get_center().y - 0.05),
		Color.WHITE), K.lattia(2, Color(0.42, 0.39, 0.35), Color(0.34, 0.31, 0.27), 0.12))
	# Ulkoseinät: takaseinä (keittiön perä), loven kaksi seinää ja päädyt täyskorkeat, etuseinä matala kameran
	# vuoksi (törmäys täyskorkea). Seinissä vaaleat pystypaneelit (yläreuna ylhäältä katsottuna tumma leikkaus).
	var pm := _paneeli(PANEL)
	var ki := Vector3(-2.11, 0.99, 0.0)  # keittiön ikkuna: keskikohta x, aukon alareuna (0,88 x 0,86)
	_wall_aukko(Vector2(NOTCH.end.x, BACK), Vector2(HALF.x, BACK), pm, ki.x - 0.44, ki.x + 0.44, ki.y, ki.y + 0.86)
	_wall_aukko(Vector2(-HALF.x, NOTCH.end.y), Vector2(NOTCH.end.x, NOTCH.end.y), pm, SPOTS.ovi[0].x - 0.5, SPOTS.ovi[0].x + 0.5, 0.0, 2.1)
	_pinta(_wall(Vector2(NOTCH.end.x, BACK), Vector2(NOTCH.end.x, NOTCH.end.y), WALL_H, PANEL), pm)
	_wall_aukko(Vector2(-HALF.x, NOTCH.end.y), Vector2(-HALF.x, HALF.y), pm, 2.2 - 0.65, 2.2 + 0.65, 0.9, 2.0)
	_pinta(_wall(Vector2(HALF.x, BACK), Vector2(HALF.x, HALF.y), WALL_H, PANEL), pm)
	_pinta(_wall(Vector2(-HALF.x, HALF.y), Vector2(HALF.x, HALF.y), 0.5, PANEL), pm)
	# Valkoinen lasiovi ulos loven seinässä (tuvan vasen takanurkka), päätyseinällä ikkuna verhoineen ja kukkineen.
	var lo := _aseta(Koti.lasiovi(1.0, 2.1), Vector3(SPOTS.ovi[0].x, 0, NOTCH.end.y + WT), Vector3(0, 0, 1))
	var ti := _aseta(S.ikkuna(1.3, 1.1, 2, 1, Color(0.95, 0.95, 0.93), {"lauta": false}), Vector3(-HALF.x + WT, 0.9, 2.2), Vector3(1, 0, 0))
	S.puu(ti, Vector3(1.24, 0.028, 0.17), Vector3(0, -0.014, 0.075), Color(0.86, 0.83, 0.76))
	_aseta(K.kasvi(true), Vector3(-HALF.x + WT + 0.09, 0.9, 1.9), Vector3(1, 0, 0))
	var verho := K.kangas(Color(0.86, 0.6, 0.22), 4, Color(0.95, 0.85, 0.55), Color(0.62, 0.28, 0.12), 0.16)
	_aseta(S.verhot(1.5, 1.1, verho, 0.16, 0.3, Color(0.62, 0.46, 0.28)), Vector3(-HALF.x + WT, 0.9, 2.2), Vector3(1, 0, 0))
	# Keittiön ikkuna takaseinässä rungon keittiön ikkunan kohdalla (mokki.gd: x -0,6 -> sisätilan -2,1): punaiset
	# puitteet, alareuna työtason yläpuolella, ruutukappaverho yläkaappien välissä.
	var kn := _aseta(S.ikkuna(0.88, 0.86, 2, 1, Color(0.55, 0.12, 0.14), {"lauta": false}), Vector3(ki.x, ki.y, BACK + WT), Vector3(0, 0, 1))
	var kappa := _aseta(Koti.kappaverho(0.96, 0.24, K.kangas(Color(0.95, 0.94, 0.9), 2, Color(0.8, 0.16, 0.14), Color.WHITE, 0.05)),
		Vector3(ki.x, 1.99, BACK + WT), Vector3(0, 0, 1))
	kappa.name = "Ruutukappa"
	_ikkunat = [lo, ti, kn]
	for i: Node3D in _ikkunat:
		S.yhdista(i)
	# Väliseinät oikealla: pesuhuone kuistin puolella, sauna sen ja makuuhuoneen välissä, makuuhuone tien puolella.
	var wall2 := PANEL.darkened(0.05)
	var pm2 := _paneeli(wall2)
	_pinta(_wall(Vector2(1.0, BACK), Vector2(1.0, WASH_DOOR.x), WALL_H, wall2), pm2)
	_pinta(_wall(Vector2(1.0, WASH_DOOR.y), Vector2(1.0, 1.55), WALL_H, wall2), pm2)
	_pinta(_wall(Vector2(1.0, 2.65), Vector2(1.0, HALF.y), WALL_H, wall2), pm2)
	_aukko_x(1.0, WASH_DOOR.x, WASH_DOOR.y, pm2)
	_aukko_x(1.0, 1.55, 2.65, pm2)
	# Kameran suuntaiset (x-akselin) väliseinät matalina kuten etuseinä: ylhäältä vinosti kuvattaessa ne
	# eivät peitä takana olevia huoneita (pesuhuone, sauna); törmäys on täyskorkea.
	_pinta(_wall(Vector2(1.0, -0.6), Vector2(HALF.x, -0.6), LOW_WALL, wall2, WALL_H), pm2)
	var dark := Color(0.3, 0.22, 0.15)
	var pmd := _paneeli(dark, 0.0)
	_pinta(_wall(Vector2(1.0, SAUNA.position.y), Vector2(SAUNA_DOOR.x, SAUNA.position.y), LOW_WALL, dark, WALL_H), pmd)
	_pinta(_wall(Vector2(SAUNA_DOOR.y, SAUNA.position.y), Vector2(SAUNA.end.x, SAUNA.position.y), LOW_WALL, dark, WALL_H), pmd)
	_pinta(_wall(Vector2(SAUNA.end.x, SAUNA.position.y), Vector2(SAUNA.end.x, -0.6), WALL_H, dark), pmd)
	# Keittiön ja tuvan väliseinä (TV:n takana) ja aukko pylvään kohdalla (palkki aukon yläpuolella).
	_pinta(_wall(Vector2(NOTCH.end.x, KITCHEN.end.y), Vector2(KITCHEN_GAP.x, KITCHEN.end.y), WALL_H, wall2), pm2)
	_pinta(_wall(Vector2(KITCHEN_GAP.y, KITCHEN.end.y), Vector2(KITCHEN.end.x, KITCHEN.end.y), WALL_H, wall2), pm2)
	_pinta(_box(Vector3(KITCHEN_GAP.y - KITCHEN_GAP.x, 0.3, 0.15), Vector3((KITCHEN_GAP.x + KITCHEN_GAP.y) / 2.0, WALL_H - 0.15,
		KITCHEN.end.y), Color.WHITE), pm2)
	# Jalka- ja kattolistat, katkaisijat ja pistorasiat, seinävalaisimet.
	_listat(Vector2(-5.72, NOTCH.end.y + WT), Vector2(KITCHEN_GAP.x, NOTCH.end.y + WT), Vector2(0, 1))
	_listat(Vector2(KITCHEN_GAP.y + 0.075, NOTCH.end.y + WT), Vector2(1.0 - WT, NOTCH.end.y + WT), Vector2(0, 1))
	_listat(Vector2(-HALF.x + WT, NOTCH.end.y + WT), Vector2(-HALF.x + WT, HALF.y - WT), Vector2(1, 0))
	_listat(Vector2(NOTCH.end.x + WT, BACK + 0.88), Vector2(NOTCH.end.x + WT, NOTCH.end.y - WT), Vector2(1, 0))
	_listat(Vector2(1.0 - WT, NOTCH.end.y + WT), Vector2(1.0 - WT, 1.48), Vector2(-1, 0))
	_listat(Vector2(1.0 - WT, 2.72), Vector2(1.0 - WT, HALF.y - WT), Vector2(-1, 0))
	_listat(Vector2(1.0 + WT, -0.6 + WT), Vector2(1.0 + WT, 1.48), Vector2(1, 0))
	_listat(Vector2(1.0 + WT, 2.72), Vector2(1.0 + WT, HALF.y - WT), Vector2(1, 0))
	_listat(Vector2(HALF.x - WT, -0.6 + WT), Vector2(HALF.x - WT, HALF.y - WT), Vector2(-1, 0))
	_listat(Vector2(1.0 + WT, -0.6 + WT), Vector2(HALF.x - WT, -0.6 + WT), Vector2(0, 1), false)
	for q: Array in [[1, Vector3(-5.56, 1.1, NOTCH.end.y + WT), Vector3(0, 0, 1)], [0, Vector3(-2.72, 0.32, NOTCH.end.y + WT), Vector3(0, 0, 1)],
			[1, Vector3(1.0 - WT, 1.1, 2.8), Vector3(-1, 0, 0)], [1, Vector3(1.0 + WT, 1.1, 2.8), Vector3(1, 0, 0)], [0, Vector3(3.3, 0.32, -0.6 + WT), Vector3(0, 0, 1)]]:
		S.yhdista(_aseta(S.sahko(q[0]), q[1], q[2]))
	_aseta(K.seinalamppu(1), Vector3(-0.9, 1.72, NOTCH.end.y + WT), Vector3(0, 0, 1))
	_aseta(K.seinalamppu(1), Vector3(NOTCH.end.x + WT, 1.95, -3.25), Vector3(1, 0, 0))
	for l in [Vector3(-3.5, 2.3, 0.0), Vector3(-2.0, 2.3, -3.4), Vector3(4.0, 2.3, -3.8), Vector3(3.0, 2.3, -1.6),
			Vector3(4.0, 2.3, 1.5)]:
		var light := OmniLight3D.new()
		light.position = l
		light.omni_range = 9.0
		light.light_energy = 0.4
		add_child(light)


## Keittiö (kuva 1) loven vieressä tuvan takana: valkoiset kaapit takaseinällä jääkaappiin asti, puinen työtaso,
## laatoitettu välitila, tiskiallas ja sen yläpuolella astiankuivauskaappi (kuten tiski_game.gd), liesi
## liesituulettimineen, kahvinkeitin, mikro ja leipälaatikko; aukon reunassa valkoinen pylväs, jääkaappipakastin perällä.
func _build_kitchen() -> void:
	var zw := BACK + WT  # takaseinän sisäpinta
	var zf := BACK + 0.85  # alakaappien ovien etupinta (tason etureuna 3 cm edempänä)
	var x0 := NOTCH.end.x + WT
	var x1 := -0.03  # jääkaapin vieressä
	var lw := x1 - x0
	var cx := (x0 + x1) / 2.0
	var stove := Vector2(-3.7, -3.1)
	var sink_x: float = SPOTS.tiskit[0].x
	_col(Vector3(lw, 0.92, zf - zw), Vector3(cx, 0.46, (zw + zf) / 2.0))
	_box(Vector3(lw, 0.1, zf - zw - 0.06), Vector3(cx, 0.05, (zw + zf - 0.06) / 2.0), Color(0.22, 0.21, 0.2))  # sokkeli
	# Tiskikaapin puoli syvennettyine altaineen, lieden toisella puolella umpinainen runko (uunin sisätila jää ontoksi).
	add_child(Koti.tiskikaappi(x0, stove.x, sink_x, zw, zf, COUNTER))
	_box(Vector3(x1 - stove.y, 0.78, zf - zw - 0.02), Vector3((stove.y + x1) / 2.0, 0.49, (zw + zf - 0.02) / 2.0), RUNKO)
	_puu(Vector3(x1 - stove.y, 0.04, zf - zw + 0.03), Vector3((stove.y + x1) / 2.0, 0.9, (zw + zf + 0.03) / 2.0), COUNTER)
	# Alakaappien ovet ja laatikostot [x alku, x loppu, laji: 0 ovi, 1 laatikosto, 2 kapea vetokaappi].
	add_child(Koti.alakaapit([[x0, -4.75, 0], [-4.75, -4.3, 0], [-4.3, -3.85, 0], [-3.85, stove.x, 2], [stove.y, -2.6, 1],
			[-2.6, -2.05, 0], [-2.05, -1.5, 0], [-1.5, -1.0, 1], [-1.0, -0.515, 0], [-0.515, x1, 0]], zf))
	# Laatoitettu välitila (valkoiset 10 cm laatat) ikkunan molemmin puolin.
	var laatta := K.tapetti(Color(0.66, 0.64, 0.6), Color(0.88, 0.86, 0.8), Color(0.95, 0.94, 0.9), 4, 0.1, 0.03)
	for seg: Vector2 in [Vector2(x0, -2.615), Vector2(-1.605, x1)]:
		_pinta(_box(Vector3(seg.y - seg.x, 0.58, 0.012), Vector3((seg.x + seg.y) / 2.0, 1.21, zw + 0.006), Color.WHITE), laatta)
	_build_upper_cabinets(zw, x0, x1)
	_build_stove(zw, zf, (stove.x + stove.y) / 2.0)
	_puu(Vector3(0.36, 0.28, 0.02), Vector3(x0 + 0.3, 1.06, zw + 0.05), Color(0.75, 0.58, 0.36), Vector3(-12, 0, 0))  # leikkuulauta
	_dish_pile = Node3D.new()
	_dish_pile.position = Vector3(sink_x - 0.46, 0.937, BACK + 0.5)  # altaan vasemmalla kuten tiskipelissä
	add_child(_dish_pile)
	for k in 6:
		var lautanen := B.mesh(_dish_pile, Koti.lautasverkko(0.13), Vector3(randf_range(-0.02, 0.02), k * 0.021, randf_range(-0.02, 0.02)),
			Color(0.93, 0.91, 0.87) if k % 2 == 0 else Color(0.82, 0.72, 0.58), Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0)))
		lautanen.material_override = Koti.vari(Color(0.93, 0.91, 0.87) if k % 2 == 0 else Color(0.82, 0.72, 0.58), 0.25)
	_dish_pile.visible = false
	# Kahvinkeitin, kahvipurkki ja mukit; ikkunan alla kukkia, leipälaatikko ja mikro jääkaapin vieressä.
	_aseta(K.kahvinkeitin(), Vector3(SPOTS.kahvi[0].x, 0.92, zw + 0.22), Vector3(0, 0, 1))
	_osa(B.cyl(0.06, 0.06, 0.15, 16), Vector3(SPOTS.kahvi[0].x - 0.25, 0.995, zw + 0.16), K.emali(Color(0.78, 0.13, 0.1)))
	_box(Vector3(0.09, 0.005, 0.09), Vector3(SPOTS.kahvi[0].x - 0.25, 1.072, zw + 0.16), Color(0.85, 0.75, 0.3))
	# Mukit takarivissä keittimen vieressä: tason etuosa on vapaa leivonnalle (ronttonen_game.gd: lauta, pelti, kulho).
	for m: Array in [[Vector3(SPOTS.kahvi[0].x + 0.24, 0.92, zw + 0.17), Color(0.95, 0.94, 0.9)],
			[Vector3(SPOTS.kahvi[0].x + 0.37, 0.92, zw + 0.24), Color(0.75, 0.2, 0.15)]]:
		_aseta(Koti.muki(m[1], 25.0), m[0], Vector3(0, 0, 1))
	_aseta(K.kasvi(true), Vector3(-2.25, 0.92, zw + 0.26), Vector3(0, 0, 1))
	_aseta(K.kasvi(false), Vector3(-1.8, 0.92, zw + 0.26), Vector3(0, 0, 1))
	_aseta(Koti.leipalaatikko(), Vector3(-1.25, 0.92, zw + 0.2), Vector3(0, 0, 1))
	S.yhdista(_aseta(Koti.mikro(), Vector3(-0.55, 0.92, zw + 0.27), Vector3(0, 0, 1)))
	# Vasen seinä (loven seinän sisäpuoli): mukihylly, pyyhekoukut ja seinäkalenteri.
	var vs := NOTCH.end.x + WT
	_aseta(Koti.mukihylly(), Vector3(vs, 1.56, -3.68), Vector3(1, 0, 0))
	_aseta(Koti.pyyhkeet(), Vector3(vs, 1.5, -2.86), Vector3(1, 0, 0))
	_aseta(Koti.kalenteri(), Vector3(vs, 1.6, -2.25), Vector3(1, 0, 0))
	# Valkoinen pylväs keittiön aukon reunassa.
	B.mesh(self, B.boxm(Vector3(0.15, WALL_H, 0.15)), Vector3(KITCHEN_GAP.y, WALL_H / 2.0, KITCHEN.end.y), Color(0.93, 0.92, 0.88))
	_build_fridge(zw)
	_aseta(K.rasymatto(Vector2(2.0, 0.7), Color(0.62, 0.22, 0.18), Color(0.25, 0.4, 0.6), Color(0.85, 0.8, 0.65)),
		Vector3(-3.7, 0, BACK + 1.35), Vector3(0, 0, 1))


## Yläkaapit 1,5..2,2 m: astiankuivauskaappi altaan yllä (pohjaton, ritilöillä lautaset ja kupit), muut umpinaisia.
func _build_upper_cabinets(zw: float, x0: float, x1: float) -> void:
	var ud := 0.33
	var y := 1.85
	var kaapit := [[x0, -4.7, 1], [-4.7, -3.9, 2], [-3.9, -2.62, 2], [-1.6, x1, 3]]  # [x alku, x loppu, ovia]
	for u: Array in kaapit:
		var a: float = u[0]
		var b: float = u[1]
		var c := (a + b) / 2.0
		if a == -4.7:
			_box(Vector3(b - a, 0.7, 0.012), Vector3(c, y, zw + 0.006), RUNKO)
			for s in [-1.0, 1.0]:
				_box(Vector3(0.018, 0.7, ud), Vector3(c + s * ((b - a) / 2.0 - 0.009), y, zw + ud / 2.0), RUNKO)
			_box(Vector3(b - a, 0.018, ud), Vector3(c, y + 0.341, zw + ud / 2.0), RUNKO)
			for ry in [1.52, 1.8]:
				for k in 6:
					_box(Vector3(b - a - 0.04, 0.008, 0.008), Vector3(c, ry, zw + 0.04 + k * 0.05), Color(0.86, 0.86, 0.86))
			for k in 8:
				B.mesh(self, B.cyl(0.11, 0.11, 0.012, 16), Vector3(a + 0.09 + k * 0.085, 1.635, zw + 0.17),
					Color(0.95, 0.95, 0.92) if k % 3 != 1 else Color(0.9, 0.86, 0.95), Vector3(0, 0, 90))
			for k in 4:
				B.mesh(self, B.cyl(0.032, 0.04, 0.085, 12), Vector3(a + 0.14 + k * 0.17, 1.85, zw + 0.12 + (k % 2) * 0.1),
					[Color(0.85, 0.3, 0.2), Color(0.95, 0.94, 0.9), Color(0.3, 0.45, 0.7), Color(0.95, 0.94, 0.9)][k])
		else:
			_box(Vector3(b - a, 0.7, ud), Vector3(c, y, zw + ud / 2.0), RUNKO)
	var ryhmat := [[x0, -2.62], [-1.6, x1]]  # yhtenäiset kaappirivit ikkunan molemmin puolin
	add_child(Koti.ylakaapit(kaapit, ryhmat, 1.5, 2.2, zw, ud))
	var paalla := Node3D.new()
	paalla.name = "KaappienPaalla"
	add_child(paalla)
	Koti.kaapin_paalliset(paalla, x0 + 0.05, -2.7, 2.208, zw + 0.17, 0)
	Koti.kaapin_paalliset(paalla, -1.5, x1 - 0.1, 2.208, zw + 0.17, 1)


## Liesi (valkoinen emali) tason välissä: neljä keittolevyä ja kattila, säätimet etupaneelissa, uunin luukku
## ikkunoineen ja kromikahvoineen, laatikko; liesituuletin yläkaappien alla.
func _build_stove(zw: float, zf: float, sc: float) -> void:
	var em := K.emali(Color(0.95, 0.94, 0.91))
	# Runko paloista, jotta uunilla on sisätila (y 0,25..0,75): ylä- ja alaosa umpinaisia, välissä sivut ja takaseinä.
	var syv := zf - zw
	var zc := (zw + zf) / 2.0
	_osa(B.boxm(Vector3(0.6, 0.17, syv)), Vector3(sc, 0.835, zc), em)
	_osa(B.boxm(Vector3(0.6, 0.23, syv)), Vector3(sc, 0.135, zc), em)
	for s in [-1.0, 1.0]:
		_osa(B.boxm(Vector3(0.04, 0.5, syv)), Vector3(sc + s * 0.28, 0.5, zc), em)
	_osa(B.boxm(Vector3(0.52, 0.5, 0.04)), Vector3(sc, 0.5, zw + 0.02), em)
	var us := Vector3(0.5, 0.46, 0.5)  # uunin sisätila: leveys, korkeus, syvyys (luukun takana)
	var uz := zf - 0.01 - us.z / 2.0
	# Sisäpinta mattamusta (tumma pilkkuemali): kiiltävä emali heijastaisi taivaan ja syvennys näyttäisi tasaiselta levyltä.
	var tumma := StandardMaterial3D.new()
	tumma.albedo_color = Color(0.045, 0.042, 0.04)
	tumma.roughness = 1.0
	tumma.metallic_specular = 0.05
	_osa(B.boxm(Vector3(us.x + 0.02, 0.01, us.z)), Vector3(sc, 0.265, uz), tumma)
	_osa(B.boxm(Vector3(us.x + 0.02, 0.01, us.z)), Vector3(sc, 0.745, uz), tumma)
	_osa(B.boxm(Vector3(us.x + 0.02, us.y + 0.03, 0.01)), Vector3(sc, 0.505, uz - us.z / 2.0), tumma)
	var kannakkeet: Array = [0.36, 0.47, 0.58]
	for s in [-1.0, 1.0]:
		_osa(B.boxm(Vector3(0.01, us.y + 0.03, us.z)), Vector3(sc + s * (us.x / 2.0 + 0.005), 0.505, uz), tumma)
		for ky: float in kannakkeet:  # peltien kannakkeet sivuseinissä
			_osa(B.boxm(Vector3(0.012, 0.008, us.z - 0.04)), Vector3(sc + s * (us.x / 2.0 - 0.006), ky - 0.004, uz), K.rosteri(Color(0.45, 0.45, 0.46)))
	var teras := K.rosteri(Color(0.5, 0.5, 0.51))
	for k in 2:  # vastukset: ylä- ja alalämpö
		for j in 3:
			_osa(B.boxm(Vector3(us.x - 0.08, 0.008, 0.012)), Vector3(sc, 0.285 + k * 0.44, uz - 0.14 + j * 0.14), teras)
	# Ritilä alimmilla kannakkeilla: kehys ja poikkilangat.
	var ry: float = kannakkeet[0] + 0.004
	for s in [-1.0, 1.0]:
		_osa(B.boxm(Vector3(us.x - 0.02, 0.005, 0.005)), Vector3(sc, ry, uz + s * (us.z / 2.0 - 0.03)), teras)
		_osa(B.boxm(Vector3(0.005, 0.005, us.z - 0.06)), Vector3(sc + s * (us.x / 2.0 - 0.012), ry, uz), teras)
	for k in 11:
		_osa(B.boxm(Vector3(0.003, 0.003, us.z - 0.06)), Vector3(sc - 0.2 + k * 0.04, ry, uz), teras)

	for k in 4:
		var px := sc + (-0.14 if k % 2 == 0 else 0.14)
		var pz := zw + 0.22 + (0.0 if k < 2 else 0.3)
		var r := 0.085 if k % 3 == 0 else 0.07
		B.mesh(self, B.cyl(r + 0.012, r + 0.012, 0.008, 18), Vector3(px, 0.924, pz), Color(0.62, 0.62, 0.62))
		B.mesh(self, B.cyl(r, r, 0.014, 18), Vector3(px, 0.927, pz), Color(0.1, 0.1, 0.1))
	_box(Vector3(0.56, 0.09, 0.01), Vector3(sc, 0.835, zf + 0.004), Color(0.25, 0.25, 0.26))
	for k in 5:
		B.mesh(self, B.cyl(0.02, 0.022, 0.025, 12), Vector3(sc - 0.2 + k * 0.1, 0.835, zf + 0.02), Color(0.92, 0.92, 0.9), Vector3(90, 0, 0))
	# Luukku saranalla alareunassa (uuni.luukku): emalilevy, lasi-ikkuna ja kromikahva.
	var luukku := Node3D.new()
	luukku.name = "UuninLuukku"
	luukku.position = Vector3(sc, 0.25, zf + 0.008)
	add_child(luukku)
	_osa(B.boxm(Vector3(0.54, 0.5, 0.02)), Vector3(0, 0.25, 0), em, Vector3.ZERO, luukku)
	_box(Vector3(0.36, 0.22, 0.004), Vector3(0, 0.27, 0.012), Color(0.1, 0.09, 0.08), Vector3.ZERO, luukku)
	_box(Vector3(0.5, 0.46, 0.004), Vector3(0, 0.25, -0.012), Color(0.16, 0.15, 0.14), Vector3.ZERO, luukku)  # sisäpinta
	K.putki(luukku, Vector3(-0.22, 0.46, 0.042), Vector3(0.22, 0.46, 0.042), 0.011, K.kromi())
	for s in [-1.0, 1.0]:
		K.putki(luukku, Vector3(s * 0.2, 0.46, 0.01), Vector3(s * 0.2, 0.46, 0.042), 0.008, K.kromi())
	uuni = {"luukku": luukku, "kahva": Vector3(0, 0.46, 0.042), "kahva_r": 0.011, "sisus": Vector3(sc, 0.27, uz), "koko": us,
		"kannakkeet": kannakkeet}
	_osa(B.boxm(Vector3(0.54, 0.13, 0.02)), Vector3(sc, 0.145, zf + 0.008), em)
	_box(Vector3(0.2, 0.02, 0.02), Vector3(sc, 0.18, zf + 0.025), Color(0.7, 0.7, 0.7))
	# Kattila takalevyllä.
	var kp := Vector3(sc - 0.14, 0.932, zw + 0.52)
	_osa(B.cyl(0.11, 0.1, 0.13, 20), kp + Vector3(0, 0.065, 0), K.rosteri())
	_osa(B.cyl(0.112, 0.112, 0.008, 20), kp + Vector3(0, 0.134, 0), K.rosteri(Color(0.78, 0.79, 0.8)))
	_box(Vector3(0.03, 0.02, 0.03), kp + Vector3(0, 0.148, 0), Color(0.1, 0.1, 0.1))
	for s in [-1.0, 1.0]:
		_box(Vector3(0.05, 0.015, 0.03), kp + Vector3(s * 0.13, 0.11, 0), Color(0.1, 0.1, 0.1))
	S.yhdista(_aseta(Koti.liesikupu(), Vector3(sc, 1.38, zw), Vector3(0, 0, 1)))


## Jääkaappipakastin (80-luvun valkoinen): pakastinosa ylhäällä, kahvat ovien vasemmassa reunassa, magneetteja ja
## kauppalista pakastimen ovessa. Törmäys entisen kokoinen (pelaajan reitit ennallaan).
func _build_fridge(zw: float) -> void:
	_col(Vector3(0.8, 1.9, 0.75), Vector3(0.4, 0.95, BACK + 0.45))
	var fe := K.emali(Color(0.95, 0.94, 0.9))
	_osa(B.boxm(Vector3(0.74, 1.78, 0.66)), Vector3(0.4, 0.95, zw + 0.33), fe)
	_box(Vector3(0.7, 0.06, 0.6), Vector3(0.4, 0.03, zw + 0.31), Color(0.15, 0.15, 0.15))
	for k in 3:
		_box(Vector3(0.6, 0.006, 0.005), Vector3(0.4, 0.015 + k * 0.014, zw + 0.613), Color(0.05, 0.05, 0.05))
	var df := zw + 0.675
	var de := K.emali(Color(0.97, 0.96, 0.93))
	_osa(B.boxm(Vector3(0.73, 1.12, 0.03)), Vector3(0.4, 0.62, df), de)
	_osa(B.boxm(Vector3(0.73, 0.635, 0.03)), Vector3(0.4, 1.515, df), de)
	_box(Vector3(0.735, 0.012, 0.02), Vector3(0.4, 1.188, df - 0.005), Color(0.35, 0.33, 0.3))
	for hy: Vector2 in [Vector2(0.95, 0.32), Vector2(1.32, 0.2)]:
		_box(Vector3(0.025, hy.y, 0.03), Vector3(0.08, hy.x, df + 0.03), Color(0.78, 0.77, 0.73))
	_box(Vector3(0.12, 0.16, 0.002), Vector3(0.5, 1.55, df + 0.016), Color(0.97, 0.96, 0.9))  # kauppalista
	for k in 4:
		_box(Vector3(0.08 - k * 0.012, 0.005, 0.001), Vector3(0.49, 1.6 - k * 0.03, df + 0.0175), Color(0.15, 0.2, 0.5))
	for m: Array in [[Vector3(0.5, 1.635, df + 0.02), Color(0.85, 0.15, 0.12)], [Vector3(0.3, 1.4, df + 0.02), Color(0.2, 0.5, 0.85)],
			[Vector3(0.62, 1.3, df + 0.02), Color(0.95, 0.8, 0.15)]]:
		B.mesh(self, B.cyl(0.018, 0.018, 0.012, 10), m[0], m[1], Vector3(90, 0, 0))


func _build_kitchen_dining() -> void:
	_build_kitchen()
	# Pitkä mäntypöytä (kansi, vaipat, jalat) kuvioidulla matolla: penkki vuodesohvien puolella räsypehmusteineen ja
	# kolme pinnatuolia toisella puolella; pöydällä kaitaliina, kynttilänjalka, termos, kupit ja sanomalehti.
	var mt := K.kangas(Color(0.62, 0.6, 0.55), 4, Color(0.72, 0.7, 0.64), Color(0.5, 0.42, 0.36), 0.34)
	_osa(B.boxm(Vector3(4.2, 0.01, 2.8)), Vector3(-3.0, 0.005, 1.4), mt)
	for s in [-1.0, 1.0]:
		_osa(B.boxm(Vector3(0.06, 0.004, 2.7)), Vector3(-3.0 + s * 2.13, 0.002, 1.4), K.pitsi(Color(0.85, 0.83, 0.76), 0.014))
	var tc := Vector3(-3.0, 0, 1.55)
	_col(Vector3(3.2, 0.75, 0.9), tc + Vector3(0, 0.375, 0))
	_puu(Vector3(3.2, 0.05, 0.9), tc + Vector3(0, 0.725, 0), PINE)
	for s in [-1.0, 1.0]:
		_puu(Vector3(2.9, 0.1, 0.025), tc + Vector3(0, 0.65, s * 0.36), PINE.darkened(0.08))
		_puu(Vector3(0.025, 0.1, 0.7), tc + Vector3(s * 1.46, 0.65, 0), PINE.darkened(0.08))
		for t in [-1.0, 1.0]:
			_puu(Vector3(0.07, 0.7, 0.07), tc + Vector3(s * 1.5, 0.35, t * 0.36), PINE.darkened(0.05))
	_osa(B.boxm(Vector3(2.0, 0.003, 0.36)), Vector3(-3.55, 0.7515, 1.55),
		K.kangas(Color(0.93, 0.9, 0.82), 1, Color(0.88, 0.84, 0.74), Color(0.75, 0.25, 0.18), 0.045))
	# Kahvipöytä katettuna: kupit, kynttilänjalka, sokerikko, pullalautanen ja termos.
	add_child(Koti.kattaus([[Vector3(-4.0, 0.75, 1.22), 70.0], [Vector3(-3.0, 0.75, 1.22), 200.0], [Vector3(-2.85, 0.75, 1.88), -40.0]],
		Vector3(-3.55, 0.753, 1.55), Vector3(-3.95, 0.753, 1.5), Vector3(-2.68, 0.753, 1.5), Vector3(-3.17, 0.753, 1.58)))
	var lehti := Node3D.new()  # sanomalehti
	lehti.position = Vector3(-4.35, 0.7535, 1.78)
	lehti.rotation.y = deg_to_rad(14.0)
	add_child(lehti)
	_box(Vector3(0.3, 0.004, 0.42), Vector3.ZERO, Color(0.9, 0.89, 0.85), Vector3.ZERO, lehti)
	_box(Vector3(0.26, 0.001, 0.05), Vector3(0, 0.0025, -0.16), Color(0.2, 0.2, 0.22), Vector3.ZERO, lehti)
	for k in 6:
		_box(Vector3(0.11, 0.001, 0.008), Vector3(-0.07 + (k % 2) * 0.14, 0.0025, -0.09 + (k / 2) * 0.03), Color(0.45, 0.45, 0.47),
			Vector3.ZERO, lehti)
	_box(Vector3(0.12, 0.001, 0.09), Vector3(0.06, 0.0025, 0.08), Color(0.55, 0.5, 0.45), Vector3.ZERO, lehti)  # kuva
	var bz := 2.3
	_col(Vector3(2.8, 0.45, 0.35), Vector3(-3.0, 0.225, bz))
	_puu(Vector3(2.8, 0.05, 0.35), Vector3(-3.0, 0.425, bz), PINE)
	for s in [-1.0, 1.0]:
		_puu(Vector3(0.05, 0.4, 0.3), Vector3(-3.0 + s * 1.15, 0.2, bz), PINE.darkened(0.06))
	_puu(Vector3(2.25, 0.07, 0.03), Vector3(-3.0, 0.16, bz), PINE.darkened(0.06))
	_osa(B.boxm(Vector3(2.5, 0.02, 0.3)), Vector3(-3.0, 0.46, bz),
		K.kangas(Color(0.62, 0.22, 0.18), 3, Color(0.25, 0.4, 0.6), Color(0.85, 0.8, 0.65), 0.06))
	for cx in [-4.0, -3.0, -2.0]:
		_aseta(K.tuoli(Color(0.8, 0.55, 0.25), false), Vector3(cx, 0, 0.75), Vector3(0, 0, 1))
	_build_sofas()
	_build_oven_tv()
	_build_takka()


## Kaksi vuodesohvaa peräkkäin tien puoleisella seinällä (mäntyrunko, patja, selkätyynyt, koristetyynyt ja viltti),
## musta nahkanojatuoli nurkassa ja jalkalamppu sen vieressä. Istuimen korkeus 0,54 (mm_radio_game.gd SEAT).
func _build_sofas() -> void:
	var sofa_z := HALF.y - 0.5
	var patja := K.kangas(Color(0.42, 0.47, 0.54), 0, Color(0.62, 0.66, 0.72), Color(0.3, 0.32, 0.4))
	for bx: float in [-1.3, -3.5]:
		_col(Vector3(2.0, 0.42, 0.85), Vector3(bx, 0.21, sofa_z))
		_aseta(Koti.vuodesohva(patja, HALF.y - WT - sofa_z), Vector3(bx, 0, sofa_z), Vector3(0, 0, -1))
	var tyyny := K.kangas(Color(0.85, 0.55, 0.2), 4, Color(0.95, 0.85, 0.6), Color(0.55, 0.25, 0.12), 0.12)
	for t: Array in [[Vector3(-4.25, 0.72, 3.36), 12.0], [Vector3(-2.72, 0.72, 3.36), -10.0], [Vector3(-2.05, 0.72, 3.36), 8.0]]:
		_osa(S.pehmuste(Vector3(0.42, 0.38, 0.13), 0.06, 0.012), t[0], tyyny, Vector3(18, t[1], 0)).set_meta("pehmea", true)
	# Viltti sohvan päässä: keskellä istutaan (katso_tv).
	var viltti := _aseta(Koti.viltti(K.kangas(Color(0.75, 0.15, 0.12), 2, Color(0.95, 0.94, 0.9), Color.BLACK, 0.08)), Vector3(-4.2, 0.54, 3.05), Vector3(0, 0, -1))
	viltti.rotation.y += deg_to_rad(6.0)
	var nt := Vector3(-6.3, 0, HALF.y - 0.6)
	_col(Vector3(0.7, 0.5, 0.7), nt + Vector3(0, 0.25, 0))
	_aseta(Ravintola.nahkasohva(0.8, 1, Color(0.1, 0.095, 0.095), false), Vector3(nt.x, 0, HALF.y - WT - 0.01), Vector3(0, 0, -1))
	Olohuone._jalkalamppu(self, Vector3(-5.72, 0, HALF.y - 0.3))


## Punainen kaakeliuuni päätyseinällä ikkunan ja lasioven välissä, TV-taso videoineen ja kuvaputki-TV, CD-hylly,
## maisemataulu TV:n yllä, seinäkello, ryijy ja naulakko ovensuussa.
func _build_oven_tv() -> void:
	var uc := Vector3(-HALF.x + 0.4, 0, 0.2)
	_col(Vector3(0.6, 2.3, 0.6), uc + Vector3(0, 1.15, 0))
	_aseta(Koti.kaakeliuuni(2.32), uc, Vector3(1, 0, 0))
	# TV-taso (musta laminaatti, avohyllyt): videonauhuri ja VHS-kasetit hyllyillä, päällä 90-luvun kuvaputki-TV
	# pitsiliinoineen ja huoneantenneineen. Kuvaruutu syttyy katsottaessa (_tv_screen).
	var tvx := -3.9
	var tz := KITCHEN.end.y + 0.3
	var musta := Color(0.13, 0.13, 0.14)
	_col(Vector3(1.2, 0.5, 0.5), Vector3(tvx, 0.25, tz))
	for y in [0.045, 0.27, 0.485]:
		_box(Vector3(1.2, 0.03, 0.5), Vector3(tvx, y, tz), musta)
	for s in [-1.0, 1.0]:
		_box(Vector3(0.03, 0.47, 0.5), Vector3(tvx + s * 0.585, 0.25, tz), musta)
	_box(Vector3(1.17, 0.44, 0.01), Vector3(tvx, 0.26, tz - 0.245), musta.darkened(0.3))
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			B.mesh(self, B.cyl(0.02, 0.02, 0.03, 8), Vector3(tvx + s * 0.55, 0.015, tz + t * 0.2), Color(0.3, 0.3, 0.3))
	_box(Vector3(0.43, 0.085, 0.3), Vector3(tvx - 0.22, 0.3275, tz + 0.04), Color(0.09, 0.09, 0.1))  # video
	_box(Vector3(0.2, 0.03, 0.004), Vector3(tvx - 0.27, 0.335, tz + 0.192), Color(0.03, 0.03, 0.035))
	_osa(B.boxm(Vector3(0.07, 0.016, 0.003)), Vector3(tvx - 0.08, 0.34, tz + 0.192), K.hehku(Color(0.3, 0.95, 0.5), 1.2))
	for k in 4:
		_box(Vector3(0.018, 0.01, 0.006), Vector3(tvx - 0.13 + k * 0.025, 0.31, tz + 0.193), Color(0.55, 0.55, 0.57))
	var vhs := [Color(0.08, 0.08, 0.08), Color(0.88, 0.86, 0.8), Color(0.15, 0.22, 0.55), Color(0.6, 0.1, 0.1), Color(0.08, 0.08, 0.08)]
	for k in 5:
		_box(Vector3(0.026, 0.19, 0.105), Vector3(tvx + 0.15 + k * 0.03, 0.155, tz + 0.12), vhs[k])
	for k in 3:
		_box(Vector3(0.19, 0.025, 0.105), Vector3(tvx - 0.3, 0.073 + k * 0.026, tz + 0.12), vhs[(k + 2) % 5], Vector3(0, k * 7.0, 0))
	var tv := _aseta(S.televisio(Color(0.15, 0.15, 0.16)), Vector3(tvx, 0.5, tz + 0.2), Vector3(0, 0, 1))
	tv.scale = Vector3(1.13, 1.13, 0.93)
	_tv_screen = Koti.tv_ruutu(tv)
	_tv_screen.visible = false
	_tv_valo = OmniLight3D.new()
	_tv_valo.light_color = Color(0.62, 0.75, 1.0)
	_tv_valo.omni_range = 3.6
	_tv_valo.position = Vector3(tvx, 0.9, tz + 0.7)
	_tv_valo.visible = false
	add_child(_tv_valo)
	var ty := 0.5 + 0.53 * 1.13  # TV:n päällinen: pitsiliina ja huoneantenni
	_osa(B.boxm(Vector3(0.44, 0.003, 0.105)), Vector3(tvx, ty + 0.003, tz + 0.143), K.pitsi(Color(0.97, 0.96, 0.9), 0.035))
	_osa(B.cyl(0.03, 0.055, 0.035, 18), Vector3(tvx + 0.05, ty + 0.021, tz + 0.143), Koti.vari(Color(0.1, 0.1, 0.1), 0.4))
	for s in [-1.0, 1.0]:
		K.putki(self, Vector3(tvx + 0.05 + s * 0.012, ty + 0.03, tz + 0.143), Vector3(tvx + 0.05 + s * 0.24, ty + 0.36, tz + 0.08), 0.003, K.kromi())
		_osa(B.sphere(0.007, 8), Vector3(tvx + 0.05 + s * 0.24, ty + 0.36, tz + 0.08), K.kromi())
	# CD-hylly: kahdeksan hyllyväliä täynnä levyjä (selkämykset kirjavina).
	var cdx := -5.0
	var cdz := KITCHEN.end.y + 0.2
	var hc := Color(0.45, 0.3, 0.18)
	_col(Vector3(0.3, 1.4, 0.25), Vector3(cdx, 0.7, cdz))
	for s in [-1.0, 1.0]:
		_puu(Vector3(0.02, 1.4, 0.25), Vector3(cdx + s * 0.14, 0.7, cdz), hc)
	_box(Vector3(0.28, 1.4, 0.01), Vector3(cdx, 0.7, cdz - 0.12), hc.darkened(0.2))
	for k in 9:
		_box(Vector3(0.26, 0.012, 0.24), Vector3(cdx, 0.03 + k * 0.168, cdz), hc)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1995
	var cds := [Color(0.85, 0.15, 0.12), Color(0.1, 0.1, 0.1), Color(0.95, 0.94, 0.9), Color(0.2, 0.35, 0.7), Color(0.95, 0.75, 0.1),
		Color(0.2, 0.55, 0.3), Color(0.6, 0.3, 0.6), Color(0.85, 0.5, 0.15), Color(0.55, 0.55, 0.58)]
	for k in 8:
		var x := cdx - 0.125
		var n := rng.randi_range(14, 21)
		for i in n:
			_box(Vector3(0.0095, 0.14, 0.124), Vector3(x + 0.005, 0.036 + k * 0.168 + 0.07, cdz + 0.05), cds[rng.randi() % cds.size()])
			x += 0.0105
	# Maisemataulu TV:n yllä ja seinäkello aukon toisella puolella.
	_aseta(K.juliste("", Color(0.9, 0.88, 0.8), Color.BLACK, 3, Vector2(0.72, 0.46)), Vector3(tvx, 1.68, KITCHEN.end.y + WT),
		Vector3(0, 0, 1))
	_aseta(Olohuone._lautaset(), Vector3(-4.98, 1.8, KITCHEN.end.y + WT), Vector3(0, 0, 1))
	var kello := Vector3(-0.4, 1.85, KITCHEN.end.y + WT)
	_puu(Vector3(0.3, 0.3, 0.035), kello + Vector3(0, 0, 0.018), Color(0.5, 0.32, 0.16))
	B.mesh(self, B.cyl(0.125, 0.125, 0.004, 24), kello + Vector3(0, 0, 0.037), Color(0.96, 0.95, 0.9), Vector3(90, 0, 0))
	for k in 12:
		var a := k * TAU / 12.0
		_box(Vector3(0.006, 0.018 if k % 3 == 0 else 0.01, 0.002), kello + Vector3(sin(a) * 0.105, cos(a) * 0.105, 0.04),
			Color(0.1, 0.1, 0.1), Vector3(0, 0, -rad_to_deg(a)))
	_box(Vector3(0.008, 0.075, 0.002), kello + Vector3(0.026, 0.026, 0.042), Color(0.1, 0.1, 0.1), Vector3(0, 0, -45))
	_box(Vector3(0.006, 0.1, 0.002), kello + Vector3(-0.04, -0.03, 0.043), Color(0.1, 0.1, 0.1), Vector3(0, 0, 127))
	# Ryijy päätyseinällä uunin ja ikkunan välissä (saappaiden yläpuolella) ja naulakko ovensuussa.
	_aseta(Olohuone._ryijy(Vector2(0.66, 0.88)), Vector3(-HALF.x + WT, 1.55, 0.93), Vector3(1, 0, 0))
	_aseta(K.naulakko(4, Color(0.24, 0.3, 0.42)), Vector3(-HALF.x + WT, 1.78, -1.05), Vector3(1, 0, 0))
	_aseta(Koti.olkihattu(), Vector3(-HALF.x + WT + 0.165, 2.01, -1.22), Vector3(1, 0, 0))
	_aseta(Koti.lippis(Color(0.16, 0.24, 0.42)), Vector3(-HALF.x + WT + 0.11, 2.01, -0.87), Vector3(1, 0, 0.15))
	for q: Array in [[Color(0.86, 0.85, 0.82), Color(0.5, 0.34, 0.2), -1.5], [Color(0.28, 0.17, 0.1), Color(0.12, 0.1, 0.09), -1.17]]:  # kengät seinän vieressä
		_aseta(Koti.kengat(q[0], q[1]), Vector3(-HALF.x + WT + 0.13, 0, q[2]), Vector3(0, 0, 1))
	_osa(B.boxm(Vector3(0.74, 0.012, 0.5)), Vector3(SPOTS.ovi[0].x, 0.006, NOTCH.end.y + 0.42),
		K.kangas(Color(0.4, 0.3, 0.2), 0, Color(0.55, 0.45, 0.3), Color(0.25, 0.18, 0.12)))  # ovimatto


## Kivitakka (kuva 2) väliseinällä keskellä mökkiä: luonnonkivet, valurautainen luukku lasi-ikkunoineen, kivinen
## kansi kynttilänjalkoineen ja rapattu hormi kattoon; vieressä halkokori koivuhalkoineen ja takkasetti. Lipasto
## laatikoineen ja sisäikkuna takan vieressä (makuuhuoneen oviaukko oikealla).
func _build_takka() -> void:
	var tk := Vector3(0.72, 0, -0.9)
	_col(Vector3(0.5, 1.3, 1.2), tk + Vector3(0, 0.65, 0))
	_aseta(Koti.takka(WALL_H), Vector3(tk.x + 0.25, 0, tk.z), Vector3(-1, 0, 0))
	# Kipinäpelti luukun edessä: ohut teräslevy, jonka päällä voi seistä (30 mm:n kivilaattaan jalkaterä upposi).
	_osa(B.boxm(Vector3(0.52, 0.005, 1.3)), Vector3(0.21, 0.0035, tk.z), K.rosteri(Color(0.3, 0.3, 0.31)))
	for s in [-1.0, 1.0]:
		_aseta(Koti.kynttilanjalka(), Vector3(tk.x - 0.12, 1.36, tk.z + s * 0.42), Vector3(-1, 0, 0))
	_takka_fire = Node3D.new()
	_takka_fire.position = Vector3(0.43, 0.5, -0.9)
	add_child(_takka_fire)
	_aseta(Koti.tuli(), Vector3(0.23, -0.185, 0), Vector3(-1, 0, 0), _takka_fire)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.55, 0.2)
	fl.omni_range = 4.0
	fl.position = Vector3(-0.4, 0.3, 0)
	_takka_fire.add_child(fl)
	_takka_fire.visible = false
	# Halkokori (punottu) koivuhalkoineen takan ja lipaston välissä, takkasetti takan toisella puolella.
	_aseta(Koti.halkokori(), Vector3(0.7, 0, -0.15), Vector3(0, 0, 1))
	var ts := Vector3(0.28, 0, -1.58)
	B.mesh(self, B.cyl(0.1, 0.11, 0.02, 14), ts + Vector3(0, 0.01, 0), Color(0.1, 0.1, 0.1))
	K.putki(self, ts + Vector3(0, 0.02, 0), ts + Vector3(0, 0.72, 0), 0.008, B.mat(Color(0.1, 0.1, 0.1)))
	B.mesh(self, B.cyl(0.05, 0.05, 0.01, 12), ts + Vector3(0, 0.62, 0), Color(0.1, 0.1, 0.1))
	for k in 3:
		var a := k * TAU / 3.0
		var o := Vector3(cos(a), 0, sin(a)) * 0.045
		K.putki(self, ts + o + Vector3(0, 0.62, 0), ts + o * 1.3 + Vector3(0, 0.08, 0), 0.005, B.mat(Color(0.12, 0.12, 0.12)))
		B.mesh(self, B.sphere(0.014, 8), ts + o + Vector3(0, 0.64, 0), Color(0.72, 0.56, 0.26))
	# Lipasto: runko, kansi, kolme laatikkoa vetimineen (etu -X, radio päällä, RADIO_POS).
	var lp := Vector3(0.72, 0, 0.35)
	_col(Vector3(0.5, 0.8, 0.7), lp + Vector3(0, 0.4, 0))
	_puu(Vector3(0.48, 0.71, 0.68), lp + Vector3(0.01, 0.415, 0), PINE.darkened(0.12))
	_box(Vector3(0.44, 0.06, 0.62), lp + Vector3(0.02, 0.03, 0), Color(0.3, 0.2, 0.12))
	_puu(Vector3(0.52, 0.03, 0.72), lp + Vector3(0, 0.785, 0), PINE.darkened(0.04))
	for k in 3:
		var dy := 0.17 + k * 0.205
		_puu(Vector3(0.02, 0.19, 0.64), lp + Vector3(-0.24, dy, 0), PINE)
		for s in [-1.0, 1.0]:
			B.mesh(self, B.sphere(0.016, 8), lp + Vector3(-0.258, dy, s * 0.16), Color(0.35, 0.22, 0.12))
	# Sisäikkuna valkoisine puitteineen.
	S.yhdista(_aseta(Koti.sisaikkuna(0.86, 0.66), Vector3(1.0 - WT, 1.45, 1.0), Vector3(-1, 0, 0)))


## Kerrossänky (Koti.kerrossanky) paikalleen törmäyksineen (paikallinen X = pituus 2,0, Z = syvyys 0,85; etu = +Z tai -Z, etu-kerroin).
func _bunk(pos: Vector3, rot: float, etu: float, peitot: Array) -> void:
	var n := Koti.kerrossanky(etu, peitot)
	n.position = pos
	n.rotation.y = rot
	add_child(n)
	var body := StaticBody3D.new()
	body.add_child(B.box_shape(Vector3(2.0, 1.8, 0.9), Vector3(0, 0.9, 0)))
	n.add_child(body)


func _build_bedroom() -> void:
	# Kaksi violettia kerrossänkyä L-muodossa perimmäisessä nurkassa (väliseinä ja päätyseinä, kuva 3): ensimmäisen
	# etupuoli +Z, toisen (käännetty 90°) huoneeseen päin -X eli paikallinen -Z.
	_bunk(Vector3(5.3, 0, -0.1), 0.0, 1.0, [K.kangas(Color(0.25, 0.42, 0.68), 2, Color(0.92, 0.92, 0.94), Color.BLACK, 0.12),
		K.kangas(Color(0.9, 0.6, 0.25), 4, Color(0.98, 0.88, 0.6), Color(0.7, 0.3, 0.15), 0.14)])
	_bunk(Vector3(HALF.x - 0.5, 0, 1.9), PI / 2.0, -1.0, [K.kangas(Color(0.35, 0.58, 0.4), 1, Color(0.88, 0.92, 0.85), Color(0.2, 0.4, 0.25), 0.08),
		K.kangas(Color(0.62, 0.45, 0.75), 4, Color(0.92, 0.85, 0.95), Color(0.4, 0.22, 0.5), 0.14)])
	_aseta(K.seinalamppu(0), Vector3(4.55, 0.9, -0.6 + WT), Vector3(0, 0, 1))  # alapedin lukuvalo
	# Jakkaraportaat sängyn edessä (korkeampi askelma sänkyyn päin).
	var jp := Vector3(4.8, 0, 0.65)
	var jc := Color(0.7, 0.55, 0.35)
	for s in [-1.0, 1.0]:
		_puu(Vector3(0.03, 0.3, 0.35), jp + Vector3(s * 0.185, 0.15, 0), jc.darkened(0.08))
		_puu(Vector3(0.03, 0.3, 0.175), jp + Vector3(s * 0.185, 0.45, -0.0875), jc.darkened(0.08))
	_puu(Vector3(0.4, 0.03, 0.175), jp + Vector3(0, 0.285, 0.0875), jc)
	_puu(Vector3(0.4, 0.03, 0.18), jp + Vector3(0, 0.585, -0.0875), jc)
	_box(Vector3(0.34, 0.28, 0.015), jp + Vector3(0, 0.44, 0.0), jc.darkened(0.15))
	# Valkoinen pöytä ikkunan alla: kasettiradio, pöytävalaisin ja kirja; oranssi pinnatuoli.
	var pt := Vector3(4.3, 0, HALF.y - 0.4)
	_col(Vector3(1.3, 0.7, 0.6), pt + Vector3(0, 0.35, 0))
	var valk := K.emali(Color(0.94, 0.93, 0.89))
	_osa(B.boxm(Vector3(1.3, 0.03, 0.6)), pt + Vector3(0, 0.685, 0), valk)
	_osa(B.boxm(Vector3(1.2, 0.1, 0.5)), pt + Vector3(0, 0.62, 0), valk)
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			_osa(B.boxm(Vector3(0.045, 0.67, 0.045)), pt + Vector3(s * 0.6, 0.335, t * 0.25), valk)
	_box(Vector3(0.1, 0.018, 0.02), pt + Vector3(0, 0.62, -0.26), Color(0.6, 0.6, 0.58))  # laatikon vedin
	S.yhdista(_aseta(Koti.kasettiradio(), pt + Vector3(0.4, 0.7, 0.05), Vector3(0, 0, -1)))
	_aseta(Koti.poytavalaisin(), pt + Vector3(-0.48, 0.7, 0.08), Vector3(0, 0, -1))
	_box(Vector3(0.16, 0.03, 0.23), pt + Vector3(-0.08, 0.715, -0.05), Color(0.62, 0.12, 0.1), Vector3(0, 18, 0))  # kirja
	_box(Vector3(0.15, 0.024, 0.22), pt + Vector3(-0.08, 0.716, -0.05), Color(0.95, 0.94, 0.88), Vector3(0, 18, 0))
	_aseta(K.tuoli(Color(0.88, 0.52, 0.14), false), Vector3(4.0, 0, 2.75), Vector3(0, 0, 1))
	_aseta(K.rasymatto(Vector2(1.6, 0.7), Color(0.6, 0.3, 0.55), Color(0.35, 0.45, 0.65), Color(0.9, 0.85, 0.7)),
		Vector3(4.6, 0, 1.45), Vector3(0, 0, 1))
	_aseta(K.juliste("", Color(0.9, 0.88, 0.8), Color.BLACK, 3, Vector2(0.45, 0.34)), Vector3(1.0 + WT, 1.5, 3.2), Vector3(1, 0, 0))
	# Vaatekaappi väliseinää vasten oven vieressä: mäntyovet peileineen, nupit, kruunulista ja lippis.
	var pine := Color(0.78, 0.58, 0.34)
	var wd := Vector3(1.32, 0, 0.4)
	_col(Vector3(0.55, 1.9, 1.1), wd + Vector3(0, 0.95, 0))
	_puu(Vector3(0.53, 1.82, 1.1), wd + Vector3(-0.01, 0.96, 0), pine.darkened(0.06))
	_box(Vector3(0.5, 0.06, 1.04), wd + Vector3(-0.02, 0.03, 0), pine.darkened(0.4))
	_puu(Vector3(0.58, 0.05, 1.16), wd + Vector3(0, 1.895, 0), pine.darkened(0.12))
	for dz in [-0.27, 0.27]:
		var dc := Vector3(1.6, 0, 0.4 + dz)
		_puu(Vector3(0.02, 1.72, 0.52), dc + Vector3(0, 0.96, 0), pine.lightened(0.08))
		for py in [0.55, 1.35]:
			for s in [-1.0, 1.0]:
				_box(Vector3(0.008, 0.03, 0.38), dc + Vector3(0.013, py + s * 0.3, 0), pine.darkened(0.15))
				_box(Vector3(0.008, 0.6, 0.03), dc + Vector3(0.013, py, s * 0.175), pine.darkened(0.15))
		B.mesh(self, B.sphere(0.02, 8), Vector3(1.625, 1.0, 0.4 + dz * 0.15), Color(0.3, 0.25, 0.2))
	_aseta(Koti.lippis(), Vector3(1.36, 1.921, 0.42), Vector3(1, 0, 0.4))


func _build_bath_sauna() -> void:
	var floor_tile := Color(0.55, 0.3, 0.18)
	var pine := Color(0.72, 0.52, 0.3)
	# Pesuhuone: ruskea klinkkerilattia, valkoinen laatoitus seinillä, mäntypaneelikatto (katto pois kameran vuoksi).
	_pinta(_box(Vector3(WASH.size.x, 0.02, WASH.size.y), Vector3(WASH.get_center().x, 0.02, WASH.get_center().y), Color.WHITE),
		K.lattia(0, floor_tile, floor_tile.darkened(0.12), 0.2))
	var laatta := K.tapetti(Color(0.7, 0.7, 0.68), Color(0.93, 0.93, 0.91), Color(0.96, 0.96, 0.94), 4, 0.15, 0.04)
	_pinta(_box(Vector3(WASH.size.x, WALL_H, 0.03), Vector3(WASH.get_center().x, WALL_H / 2.0, BACK + 0.09), Color.WHITE), laatta)
	_pinta(_box(Vector3(0.03, WALL_H, WASH.size.y), Vector3(HALF.x - 0.09, WALL_H / 2.0, WASH.get_center().y), Color.WHITE), laatta)
	for zz: Vector2 in [Vector2(BACK + 0.105, WASH_DOOR.x), Vector2(WASH_DOOR.y, SAUNA.position.y)]:
		_pinta(_box(Vector3(0.03, WALL_H, zz.y - zz.x), Vector3(1.0 + 0.09, WALL_H / 2.0, (zz.x + zz.y) / 2.0), Color.WHITE), laatta)
	for xx: Vector2 in [Vector2(1.105, SAUNA_DOOR.x), Vector2(SAUNA_DOOR.y, SAUNA.end.x - WT)]:
		_pinta(_box(Vector3(xx.y - xx.x, LOW_WALL, 0.03), Vector3((xx.x + xx.y) / 2.0, LOW_WALL / 2.0, SAUNA.position.y - 0.09),
			Color.WHITE), laatta)
	# Kuistin puoleisella seinällä puinen ovi ikkunoineen kuistille ja ikkunat rungon ikkunoiden kohdalla (mokki.gd:
	# ovesta 0,95 m oikealle pieni ja x 3,7 -> sisätilan 4,4 iso huurrelasi-ikkuna); niiden välissä pesuallas peileineen.
	var tw := BACK + 0.105  # laatoituksen pinta
	_ovi(Vector3(SPOTS.ovi2[0].x, 0, tw), Vector3(0, 0, 1), Color(0.7, 0.5, 0.3), Vector2(0.5, 0.55), 1.0, Color(0.62, 0.44, 0.26))
	_ikkuna(Vector3(2.95, 1.62, tw), Vector3(0, 0, 1), 0.62, 0.5, Color(0.55, 0.32, 0.2), 0.1)
	var iso := _ikkuna(Vector3(4.4, 1.36, tw), Vector3(0, 0, 1), 0.95, 1.05, Color(0.95, 0.95, 0.93), 0.12)
	_box(Vector3(0.83, 0.93, 0.006), Vector3(0, 0, 0.013), Color(0.86, 0.9, 0.9), Vector3.ZERO, iso)  # huurrelasi
	_aseta(K.pesuallas(), Vector3(3.58, 0, tw), Vector3(0, 0, 1))
	# Perällä suihku: termostaattihana, liukutanko käsisuihkuineen ja metalliletku (_suihku), lattiakaivo, hylly pulloineen;
	# oikealla lasinen suihkuseinä. Laattasokkeli ja kulmalistat: _pesuhuoneen_listat.
	var sx := HALF.x - 0.12
	var sz := (BACK + SHOWER_Z) / 2.0
	suihku_node = _aseta(_suihku(), Vector3(HALF.x - 0.105, 0, sz), Vector3(-1, 0, 0))
	Saunahuone.lattiakaivo(self, Vector3(HALF.x - 0.6, 0.031, sz))
	_pesuhuoneen_listat(floor_tile)
	# Pullohylly nurkassa (22,5 cm): sekoittajan puolelle jää tilaa selkäharjan koukulle ja kädelle (suihku_game.gd HARJA_KOUKKU).
	_osa(B.boxm(Vector3(0.12, 0.012, 0.225)), Vector3(sx - 0.06, 1.15, sz - 0.4325), K.kromi())
	for b: Array in [[0.0, Color(0.2, 0.45, 0.8), 0.18], [0.07, Color(0.95, 0.85, 0.2), 0.15], [-0.07, Color(0.9, 0.35, 0.5), 0.2]]:
		_osa(B.cyl(0.026, 0.03, b[2], 12), Vector3(sx - 0.06, 1.156 + b[2] / 2.0, sz - 0.4325 + b[0]), K.emali(b[1]))
	var glass := B.mesh(self, B.boxm(Vector3(1.1, 2.0, 0.03)), Vector3(HALF.x - 0.6, 1.0, SHOWER_Z), Color.WHITE)
	glass.name = "Suihkulasi"
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.8, 0.9, 0.95, 0.35)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.material_override = gm
	var lasin_lista := _osa(B.boxm(Vector3(0.025, 2.0, 0.04)), Vector3(HALF.x - 1.14, 1.0, SHOWER_Z), K.kromi())
	var gb := StaticBody3D.new()
	gb.position = Vector3(HALF.x - 0.6, 0, SHOWER_Z)
	gb.add_child(B.box_shape(Vector3(1.1, WALL_H, 0.05), Vector3(0, WALL_H / 2.0, 0)))
	add_child(gb)
	_osa(B.boxm(Vector3(0.7, 0.008, 0.45)), Vector3(5.35, 0.034, -4.15), K.kangas(Color(0.25, 0.45, 0.7), 1, Color(0.9, 0.92, 0.95),
		Color(0.2, 0.35, 0.6), 0.06))  # kylpymatto
	# Pönttö suihkuseinän takana, istumasuunta suihkuun päin (-Z): IDO-mallinen lattiapönttö (pontto.gd), paperiteline
	# seinällä polven kohdalla, vessaharja ja poljinroskis; peili ja pyyhkeet. Minipeli (wc_game.gd) lisätään wc_node:n
	# lapseksi ja lukee mitat sen metasta "wc".
	var wc := Pontto.tee_kalustettu(0.445)  # sisäseinän pinta: HALF.x - 0.105
	wc.position = Vector3(HALF.x - 0.55, 0, SHOWER_Z + 0.9)  # pois päin suihkusta, tilaa saaville takana
	wc.rotation.y = PI  # mallin etupuoli (+Z) suihkuun päin
	add_child(wc)
	wc_node = wc
	# Vessapelin kamera: istuessa edestä suihkun puolelta (lasi ja sen lista piiloon pelin ajaksi), seistessä sivulta
	# pesuhuoneen puolelta saunan seinälinjan etupuolelta.
	(wc.get_meta("wc") as Dictionary).merge({"edessa": [glass, lasin_lista], "kamera_z": 1.9, "kamera_taka": 0.3}, true)
	_puu(Vector3(0.015, 0.66, 0.56), Vector3(HALF.x - 0.1125, 1.5, SHOWER_Z + 0.95), Color(0.45, 0.3, 0.18))
	_osa(B.boxm(Vector3(0.01, 0.6, 0.5)), Vector3(HALF.x - 0.125, 1.5, SHOWER_Z + 0.95), K.peili())
	# Saunan oven vieressä puupenkki pesuvateineen; pyyhkeet koukuissa saunan päätyseinällä pöntön takana.
	var bench_x := SAUNA_DOOR.y + 0.9
	var bp := Vector3(bench_x, 0, SAUNA.position.y - 0.3)
	_col(Vector3(1.0, 0.45, 0.45), bp + Vector3(0, 0.225, 0))
	_penkki(bp, pine)
	_osa(B.cyl(0.2, 0.16, 0.14, 16), bp + Vector3(-0.2, 0.52, 0), K.emali(Color(0.85, 0.12, 0.12)))
	_osa(B.cyl(0.18, 0.14, 0.12, 16), bp + Vector3(0.25, 0.51, 0), K.emali(Color(0.92, 0.92, 0.9)))
	_osa(B.cyl(0.17, 0.17, 0.004, 16), bp + Vector3(-0.2, 0.575, 0), K.lasi(Color(0.75, 0.85, 0.9), 0.6))
	var pk := _aseta(K.naulakko(3), Vector3(SAUNA.end.x + WT, 1.62, -1.95), Vector3(1, 0, 0))
	pk.name = "Pyyhenaulakko"
	var pyyhe := [K.kangas(Color(0.35, 0.45, 0.7), 1, Color(0.9, 0.9, 0.88), Color(0.3, 0.4, 0.65), 0.08),
		K.kangas(Color(0.9, 0.9, 0.88), 5), K.kangas(Color(0.3, 0.55, 0.75), 1, Color(0.95, 0.95, 0.92), Color(0.25, 0.5, 0.7), 0.1)]
	for k in 3:
		_osa(B.boxm(Vector3(0.035, 0.62, 0.26)), Vector3(SAUNA.end.x + WT + 0.1, 1.28, -1.95 + 0.16 - k * 0.16), pyyhe[k],
			Vector3(0, 0, -6))
	# Saunan oviaukon karmi (aukko auki, ei ovilehteä).
	for x: float in [SAUNA_DOOR.x, SAUNA_DOOR.y]:
		Saunahuone.lauta(self, Vector3(0.08, LOW_WALL, 0.08), Vector3(x, LOW_WALL / 2.0, SAUNA.position.y), pine, x * 3.0)
	_build_sauna()


## Sisäsauna (Saunahuone-kirjaston osat): ikääntynyt kuusipaneeli seinien sisäpinnoilla (matalat seinät LOW_WALL, täyskorkeat
## WALL_H), kiukaan takana kivilaatoitus, laattalattia ja lattiakaivo; lauteet rimoista: alalaude ja ylälaude perällä (x = SAUNA.end.x)
## umpinaisin etulaudoin ja peräseinän laude (z = -0,6), joka liittyy ylälauteeseen samassa tasossa; puukiuas savupiippuineen,
## kiulu ja kauha, mittarit ja valaisin. Törmäykset ennallaan (_col samoilla mitoilla kuin ennen), ja lauteiden pinnat ja paikat ovat
## sauna_layoutin (välianimaatio) mukaiset: peräseinän laude y 0,93 (bench_y), ylälauteen pinta samassa tasossa.
func _build_sauna() -> void:
	var x0 := SAUNA.position.x + WT  # seinien sisäpinnat
	var x1 := SAUNA.end.x - WT
	var z0 := SAUNA.position.y + WT
	var z1 := -0.6 - WT
	var t := 0.012
	var kuuma := SAUNA_KUUMA
	var seina := _sauna_paneeli()
	var kivi := _sauna_kivi()
	var kx := SAUNA_KIVI.x  # kivilaatoitus kiukaan takana: x-seinällä z kz…z1 ja peräseinällä x x0…kx
	var kz := SAUNA_KIVI.y
	var kh := SAUNA_KIVI.z
	S.pinta(self, Vector3(t, WALL_H, kz - z0), Vector3(x0 + t / 2.0, WALL_H / 2.0, (z0 + kz) / 2.0), seina)
	S.pinta(self, Vector3(t, WALL_H - kh, z1 - kz), Vector3(x0 + t / 2.0, (WALL_H + kh) / 2.0, (kz + z1) / 2.0), seina)
	S.pinta(self, Vector3(0.02, kh, z1 - kz), Vector3(x0 + 0.01, kh / 2.0, (kz + z1) / 2.0), kivi)
	S.pinta(self, Vector3(kx - x0, LOW_WALL, 0.02), Vector3((x0 + kx) / 2.0, LOW_WALL / 2.0, z1 - 0.01), kivi)
	S.pinta(self, Vector3(x1 - kx, LOW_WALL, t), Vector3((kx + x1) / 2.0, LOW_WALL / 2.0, z1 - t / 2.0), seina)
	S.pinta(self, Vector3(t, WALL_H, z1 - z0), Vector3(x1 - t / 2.0, WALL_H / 2.0, (z0 + z1) / 2.0), seina)
	for xx: Vector2 in [Vector2(x0, SAUNA_DOOR.x - 0.04), Vector2(SAUNA_DOOR.y + 0.04, x1)]:
		S.pinta(self, Vector3(xx.y - xx.x, LOW_WALL, t), Vector3((xx.x + xx.y) / 2.0, LOW_WALL / 2.0, z0 + t / 2.0), seina)
	# Kivilaatoituksen reunalistat.
	var lista := Saunahuone.KUUSI.darkened(0.2)
	Saunahuone.lauta(self, Vector3(0.025, kh, 0.03), Vector3(x0 + 0.0125, kh / 2.0, kz - 0.015), lista, 1.0)
	Saunahuone.lauta(self, Vector3(0.03, 0.025, z1 - kz + 0.03), Vector3(x0 + 0.015, kh + 0.0125, (kz + z1) / 2.0 - 0.015), lista, 2.0)
	Saunahuone.lauta(self, Vector3(0.03, LOW_WALL, 0.025), Vector3(kx + 0.015, LOW_WALL / 2.0, z1 - 0.0125), lista, 3.0)
	# Lattia: harmaa laatta (ennen tasainen betoni samassa korkeudessa), märkä kaivon ympäriltä.
	var laatta := Saunahuone.laatta(Color(0.52, 0.5, 0.46), Color(0.3, 0.29, 0.27), 0.15, Vector4(3.2, 0.03, -2.15, 0.6))
	S.pinta(self, Vector3(SAUNA.size.x, 0.02, SAUNA.size.y), Vector3(SAUNA.get_center().x, 0.02, SAUNA.get_center().y), laatta)
	Saunahuone.lattiakaivo(self, Vector3(3.2, 0.031, -2.15))
	# Lauteet: törmäys entisillä mitoilla, näkyvä osa rimoista.
	var lx := SAUNA.end.x - 0.55
	_col(Vector3(1.0, 0.45, SAUNA.size.y - 0.1), Vector3(lx - 0.15, 0.225, SAUNA.get_center().y + 0.05))  # alalaude
	_col(Vector3(0.7, 0.9, SAUNA.size.y - 0.1), Vector3(SAUNA.end.x - 0.35, 0.45, SAUNA.get_center().y + 0.05))  # ylälaude
	var lz0 := SAUNA.position.y + 0.1  # lauteiden pää oven puolella
	var ya := 0.45  # alalauteen pinta
	var yy := 0.93  # ylälauteen ja peräseinän lauteen pinta (sauna_layout bench_y)
	var ax0 := lx - 0.65  # alalauteen etureuna (4,0)
	var yx0 := lx - 0.05  # ylälauteen etureuna (4,5)
	var px0 := SAUNA.end.x - 2.45  # peräseinän lauteen pää (2,75)
	var pz := -1.175  # peräseinän lauteen etureuna
	var runko := Saunahuone.RUNKO
	_rimat(Vector2(ax0, yx0), Vector2(lz0, z1), ya, 2)
	_rimat(Vector2(yx0, x1), Vector2(lz0, pz), yy, 2)
	_rimat(Vector2(px0, x1), Vector2(pz, z1), yy, 0)
	# Umpinaiset etulaudat (pystypaneeli) ja reunalaudat rimojen alla.
	var etu := Saunahuone.paneeli(1, {"v1": Color(0.7, 0.53, 0.33), "v2": Color(0.45, 0.29, 0.14), "kuuma": kuuma})
	S.pinta(self, Vector3(0.02, ya - 0.065, z1 - lz0), Vector3(ax0 + 0.01, (ya - 0.035 + 0.03) / 2.0, (lz0 + z1) / 2.0), etu)
	S.pinta(self, Vector3(0.02, yy - 0.035 - ya, z1 - lz0), Vector3(yx0 + 0.01, (yy - 0.035 + ya) / 2.0, (lz0 + z1) / 2.0), etu)
	Saunahuone.lauta(self, Vector3(0.03, 0.07, z1 - lz0), Vector3(ax0 + 0.015, ya - 0.07, (lz0 + z1) / 2.0), runko, 4.0)
	Saunahuone.lauta(self, Vector3(0.03, 0.07, pz - lz0), Vector3(yx0 + 0.015, yy - 0.07, (lz0 + pz) / 2.0), runko, 5.0)
	Saunahuone.lauta(self, Vector3(yx0 - px0, 0.07, 0.03), Vector3((px0 + yx0) / 2.0, yy - 0.07, pz + 0.015), runko, 6.0)
	# Päädyt oven puolella: lauteiden profiili umpeen.
	S.pinta(self, Vector3(yx0 - ax0, ya - 0.03, 0.02), Vector3((ax0 + yx0) / 2.0, (ya + 0.03) / 2.0, lz0 + 0.01), etu)
	S.pinta(self, Vector3(x1 - yx0, yy - 0.03, 0.02), Vector3((yx0 + x1) / 2.0, (yy + 0.03) / 2.0, lz0 + 0.01), etu)
	# Peräseinän lauteen tuet: umpinainen pääty kohdassa x 2,75, keskijalka istujien välissä (x 3,4) ja seinäkannake.
	S.pinta(self, Vector3(0.02, yy - 0.065, z1 - pz), Vector3(px0 + 0.01, (yy - 0.035 + 0.03) / 2.0, (pz + z1) / 2.0), etu)
	Saunahuone.lauta(self, Vector3(0.05, yy - 0.135, 0.05), Vector3(3.4, (yy - 0.105 + 0.03) / 2.0, -0.95), runko, 7.0)
	Saunahuone.lauta(self, Vector3(yx0 - px0, 0.06, 0.03), Vector3((px0 + yx0) / 2.0, yy - 0.065, z1 - 0.015), runko, 8.0)
	Saunahuone.lauta(self, Vector3(0.045, 0.06, z1 - pz - 0.06), Vector3(3.4, yy - 0.065, (pz + z1) / 2.0), runko, 9.0)
	# Puukiuas (törmäys entisillä mitoilla), kiulu ja kauha ylälauteella, mittarit ja valaisin perällä kiukaasta kaukana.
	_col(Vector3(0.6, 0.75, 0.55), Vector3(1.4, 0.375, -1.0))
	_aseta(Saunahuone.puukiuas(Vector3(0.6, 0.72, 0.55), Vector3(-0.2, 2.2, -0.15), 0.86), Vector3(1.4, 0.03, -1.0), Vector3(1, 0, 0))
	_aseta(Saunahuone.kiulu(0.12, 0.1, 0.19), Vector3(x1 - 0.32, yy, -0.9), Vector3(-1, 0, 0.3))
	var kauha := Muoto.new()
	var kp := Vector3(x1 - 0.72, yy + 0.002, -0.95)
	kauha.sorvi(kp, Vector3.UP, [Vector2(0, 0), Vector2(0.036, 0), Vector2(0.044, 0.012), Vector2(0.046, 0.05), Vector2(0.04, 0.05),
		Vector2(0.038, 0.014), Vector2(0, 0.014)], K.puu(Color(0.62, 0.42, 0.22), 1), 18)
	kauha.putki([kp + Vector3(0, 0.035, -0.045), kp + Vector3(0, 0.05, -0.2), kp + Vector3(0, 0.03, -0.38)], 0.011,
		K.puu(Color(0.58, 0.38, 0.2), 2), 8, 4)
	kauha.solmu(self, "Kauha")
	_aseta(Saunahuone.mittaripari(78.0, 22.0), Vector3(x1 - t, 1.5, -1.7), Vector3(-1, 0, 0))
	_aseta(Saunahuone.valaisin(true, 1.4), Vector3(x1 - t, 1.85, -2.25), Vector3(-1, 0, 0))


const SAUNA_KUUMA := Vector4(1.4, 0.75, -1.0, 0.9)  # kiukaan paikka ja säde: paneeli tummunut kuumassa
const SAUNA_KIVI := Vector3(1.95, -1.55, 1.7)  # kivilaatoitus: peräseinällä x-raja, x-seinällä z-raja, korkeus


func _sauna_paneeli() -> ShaderMaterial:
	return Saunahuone.paneeli(1, {"v1": Color(0.66, 0.5, 0.32), "v2": Color(0.42, 0.27, 0.13), "kuuma": SAUNA_KUUMA, "oksia": 0.45})


func _sauna_kivi() -> ShaderMaterial:
	return Saunahuone.laatta(Color(0.46, 0.44, 0.41), Color(0.26, 0.25, 0.24), 0.2)


## Saunan matalien seinien (peräseinä z = -0,6 ja oviseinä z = SAUNA.position.y) yläosat saunan puolella portal_extrasiin: ne näkyvät
## silloin kuin seinien täyskorkeat yläosat (välianimaatio, vessapelin kamera), joten sauna on niissäkin paneloitu kattoon asti.
func _saunan_ylaosat() -> void:
	var x0 := SAUNA.position.x + WT
	var x1 := SAUNA.end.x - WT
	var z0 := SAUNA.position.y + WT
	var z1 := -0.6 - WT
	var t := 0.012
	var h := WALL_H - LOW_WALL
	var seina := _sauna_paneeli()
	var kx := SAUNA_KIVI.x
	var kh := SAUNA_KIVI.z
	S.pinta(portal_extras, Vector3(kx - x0, kh - LOW_WALL, 0.02), Vector3((x0 + kx) / 2.0, (LOW_WALL + kh) / 2.0, z1 - 0.01), _sauna_kivi())
	S.pinta(portal_extras, Vector3(kx - x0, WALL_H - kh, t), Vector3((x0 + kx) / 2.0, (WALL_H + kh) / 2.0, z1 - t / 2.0), seina)
	S.pinta(portal_extras, Vector3(x1 - kx, h, t), Vector3((kx + x1) / 2.0, LOW_WALL + h / 2.0, z1 - t / 2.0), seina)
	Saunahuone.lauta(portal_extras, Vector3(0.03, kh - LOW_WALL, 0.025), Vector3(kx + 0.015, (LOW_WALL + kh) / 2.0, z1 - 0.0125),
		Saunahuone.KUUSI.darkened(0.2), 3.5)
	Saunahuone.lauta(portal_extras, Vector3(kx - x0, 0.025, 0.03), Vector3((x0 + kx) / 2.0, kh + 0.0125, z1 - 0.015),
		Saunahuone.KUUSI.darkened(0.2), 2.5)
	for xx: Vector2 in [Vector2(x0, SAUNA_DOOR.x - 0.04), Vector2(SAUNA_DOOR.y + 0.04, x1)]:
		S.pinta(portal_extras, Vector3(xx.y - xx.x, h, t), Vector3((xx.x + xx.y) / 2.0, LOW_WALL + h / 2.0, z0 + t / 2.0), seina)


## Rimalaude: rimat noin 9 cm, raot 1 cm, pinta korkeudella y alueella x (a.x…a.y) ja z (b.x…b.y); akseli = rimojen suunta (0 x, 2 z).
func _rimat(a: Vector2, b: Vector2, y: float, akseli: int) -> void:
	var leveys := (b.y - b.x) if akseli == 0 else (a.y - a.x)
	var n := maxi(int((leveys + 0.01) / 0.1), 1)
	var rima := (leveys - 0.01 * (n - 1)) / n
	for i in n:
		var u := (b.x if akseli == 0 else a.x) + rima / 2.0 + i * (rima + 0.01)
		var koko := Vector3(a.y - a.x, 0.035, rima) if akseli == 0 else Vector3(rima, 0.035, b.y - b.x)
		var pos := Vector3((a.x + a.y) / 2.0, y - 0.0175, u) if akseli == 0 else Vector3(u, y - 0.0175, (b.x + b.y) / 2.0)
		Saunahuone.lauta(self, koko, pos, Saunahuone.HAAPA, u * 13.0 + y, Vector3.ZERO, Saunahuone.HAAPA_SYY)


## Suihku seinässä (juuri seinän pinnassa lattian tasolla, +Z ulos seinästä, x seinän suuntaan): termostaattihana epäkeskoliittimineen ja
## nuppeineen, liukutanko pidikkeineen, käsisuihku pidikkeessä ja metalliletku lenkillä hanasta kahvaan.
func _suihku() -> Node3D:
	var n := Node3D.new()
	n.name = "Suihku"
	var m := Muoto.new()
	var kr := K.kromi()
	var valko := K.emali(Color(0.9, 0.9, 0.88))
	var hy := 0.95
	for s: float in [-1.0, 1.0]:  # epäkeskot ja peitelaipat
		m.sorvi(Vector3(s * 0.075, hy, 0), Vector3(0, 0, 1), [Vector2(0, 0), Vector2(0.032, 0), Vector2(0.03, 0.008), Vector2(0.014, 0.014),
			Vector2(0, 0.014)], kr, 20)
		m.tanko(Vector3(s * 0.075, hy, 0.01), Vector3(s * 0.075, hy, 0.055), 0.011, kr)
	m.tanko(Vector3(-0.13, hy, 0.065), Vector3(0.13, hy, 0.065), 0.028, kr, -1.0, 20)  # runko
	for s: float in [-1.0, 1.0]:  # nupit
		m.sorvi(Vector3(s * 0.13, hy, 0.065), Vector3(s, 0, 0), [Vector2(0, 0), Vector2(0.03, 0), Vector2(0.032, 0.006), Vector2(0.032, 0.036),
			Vector2(0.026, 0.044), Vector2(0, 0.045)], kr, 20)
	m.tanko(Vector3(0, hy - 0.02, 0.065), Vector3(0, hy - 0.055, 0.065), 0.012, kr)  # letkun liitin
	# Liukutanko seinäkannakkeineen ja pidike.
	for y: float in [1.15, 1.95]:
		m.sorvi(Vector3(0, y, 0), Vector3(0, 0, 1), [Vector2(0, 0), Vector2(0.025, 0), Vector2(0.022, 0.01), Vector2(0.012, 0.018),
			Vector2(0, 0.018)], kr, 16)
		m.tanko(Vector3(0, y, 0.01), Vector3(0, y, 0.045), 0.01, kr)
	m.tanko(Vector3(0, 1.12, 0.045), Vector3(0, 1.98, 0.045), 0.011, kr, -1.0, 14)
	var py := 1.72
	m.tanko(Vector3(0, py - 0.025, 0.045), Vector3(0, py + 0.025, 0.045), 0.017, valko, -1.0, 14)
	m.tanko(Vector3(0, py, 0.06), Vector3(0, py, 0.085), 0.012, valko, -1.0, 10)
	# Käsisuihku: kahva pidikkeessä kallellaan, pää suuttimet alaviistoon.
	var ka := Vector3(0, py - 0.1, 0.075)
	var ky := Vector3(0, py + 0.09, 0.115)
	m.tanko(ka, ky, 0.014, kr, 0.018, 14)
	var suunta := Vector3(0, -0.45, 1).normalized()
	var paa := ky + (ky - ka).normalized() * 0.03
	m.sorvi(paa - suunta * 0.018, suunta, [Vector2(0, 0), Vector2(0.03, 0), Vector2(0.05, 0.012), Vector2(0.052, 0.022), Vector2(0.048, 0.03),
		Vector2(0, 0.03)], kr, 24)
	m.sorvi(paa + suunta * 0.0125, suunta, [Vector2(0, 0), Vector2(0.044, 0), Vector2(0.044, 0.002), Vector2(0, 0.002)],
		K.emali(Color(0.75, 0.76, 0.76)), 24)
	# Metalliletku: hanasta alas lenkille ja ylös kahvan päähän.
	m.putki([Vector3(0, hy - 0.055, 0.065), Vector3(0.0, hy - 0.15, 0.075), Vector3(0.03, 0.6, 0.11), Vector3(0.09, 0.47, 0.14),
		Vector3(0.14, 0.55, 0.13), Vector3(0.11, 0.85, 0.11), Vector3(0.05, 1.25, 0.09), Vector3(0, ka.y - 0.08, 0.078), ka], 0.0075, kr, 8, 6)
	m.solmu(n, "Hana")
	return n


## Pesuhuoneen laattasokkeli (klinkkeri 10 cm) laatoitettujen seinien alareunassa ovien kohdalta katkaistuna, ja matalan laattaseinän
## yläreunan alumiininen kulmalista.
func _pesuhuoneen_listat(floor_tile: Color) -> void:
	var sok := Saunahuone.laatta(floor_tile, floor_tile.darkened(0.35), 0.1)
	var t := 0.008
	var tw := BACK + 0.105
	var ox: float = SPOTS.ovi2[0].x
	for xx: Vector2 in [Vector2(1.105, ox - 0.52), Vector2(ox + 0.52, HALF.x - 0.105)]:
		S.pinta(self, Vector3(xx.y - xx.x, 0.1, t), Vector3((xx.x + xx.y) / 2.0, 0.08, tw + t / 2.0), sok)
	var sz := SAUNA.position.y - 0.105
	S.pinta(self, Vector3(t, 0.1, sz - tw), Vector3(HALF.x - 0.105 - t / 2.0, 0.08, (tw + sz) / 2.0), sok)
	for zz: Vector2 in [Vector2(tw, WASH_DOOR.x), Vector2(WASH_DOOR.y, sz)]:
		S.pinta(self, Vector3(t, 0.1, zz.y - zz.x), Vector3(1.105 + t / 2.0, 0.08, (zz.x + zz.y) / 2.0), sok)
	for xx: Vector2 in [Vector2(1.105, SAUNA_DOOR.x - 0.04), Vector2(SAUNA_DOOR.y + 0.04, SAUNA.end.x - WT)]:
		S.pinta(self, Vector3(xx.y - xx.x, 0.1, t), Vector3((xx.x + xx.y) / 2.0, 0.08, sz - t / 2.0), sok)
		_osa(B.boxm(Vector3(xx.y - xx.x, 0.008, 0.045)), Vector3((xx.x + xx.y) / 2.0, LOW_WALL + 0.004, SAUNA.position.y - 0.09), K.rosteri())


## Pesupenkki: neljä rimaa, päätykehykset (jalat, yläpuu ja alajuoksu) ja pitkittäinen tukipuu. bp = penkin keskikohta lattialla.
func _penkki(bp: Vector3, pine: Color) -> void:
	for k in 4:
		Saunahuone.lauta(self, Vector3(1.0, 0.032, 0.095), bp + Vector3(0, 0.432, -0.165 + k * 0.11), pine, k * 3.0 + 1.0)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.17, 0.17]:
			Saunahuone.lauta(self, Vector3(0.045, 0.356, 0.045), bp + Vector3(s * 0.4, 0.03 + 0.178, z), pine.darkened(0.1), s + z * 7.0)
		Saunahuone.lauta(self, Vector3(0.05, 0.06, 0.42), bp + Vector3(s * 0.4, 0.386, 0), pine.darkened(0.1), s * 3.0)
		Saunahuone.lauta(self, Vector3(0.035, 0.04, 0.34), bp + Vector3(s * 0.4, 0.13, 0), pine.darkened(0.1), s * 5.0)
	Saunahuone.lauta(self, Vector3(0.76, 0.05, 0.03), bp + Vector3(0, 0.14, 0), pine.darkened(0.1), 9.0)


# --- PA-laitteet -------------------------------------------------------------------

## Santun keikkakamat (keikkakamat.gd): paikka ja suunta. Mikserin soittaja on pöydän pohjoispuolella (katse +Z), päätteen ja
## kaiuttimien liittimet näkyvät pa_game.gd:n asemista. Avaimet kuten pa_johto.gd PORTS.
const PA_PAIKAT := {
	"mix": [Vector3(-1.74, 0.75, 1.52), PI],
	"puh": [Vector3(-2.2, 0.75, 1.55), PI],
	"amp": [Vector3(-1.1, 0.0105, 2.4), PI],  # osin maton päällä
	"jj": [Vector3(-0.5, 0, 1.95), 0.0],
	"mic": [Vector3(-0.15, 0, 2.45), 0.0],
	"spk_r": [PA_SPEAKERS[0], PI],
	"spk_l": [PA_SPEAKERS[1], PI],
}
const PA_RASIA := Vector3(0.925, 0.28, 2.86)  # pistorasia makuuhuoneen seinässä oviaukon vieressä
## Mikin johdon vapaa pää pöydän kulmalla, kun sitä ei ole kytketty (johto lähtee +X:ään pöydän reunan yli).
const PA_MIKKI_VAPAA := Transform3D(Basis(Vector3(0, 1, 0), 2.61799) * Basis(Vector3(1, 0, 0), -0.261799), Vector3(-1.56, 0.7632, 1.27))


func _build_pa() -> void:
	for id: String in PA_PAIKAT:
		var n: Node3D = Kamat.tiivista({"mix": Kamat.mikseri, "puh": Kamat.walkman, "amp": Kamat.paate, "jj": Kamat.jatkojohto, "mic": Kamat.mikki,
			"spk_l": Kamat.kaiutin, "spk_r": Kamat.kaiutin}[id].call())
		n.set_meta("liikkuu", true)
		n.position = PA_PAIKAT[id][0]
		n.rotation.y = PA_PAIKAT[id][1]
		add_child(n)
		pa[id] = n
	for l: Array in [[Kamat.kuulokkeet(), Vector3(-2.74, 0.752, 1.3), 0.35], [Kamat.lappu(), Vector3(-2.27, 0.7505, 1.235), 3.05]]:
		var n: Node3D = Kamat.tiivista(l[0])
		n.position = l[1]
		n.rotation.y = l[2]
		add_child(n)
	S.este(self, Vector3(0.56, 0.45, 0.46), PA_PAIKAT.amp[0] + Vector3(0, 0.225, 0))
	for id: String in ["spk_l", "spk_r", "mic"]:
		S.este(self, Vector3(0.22, 1.9, 0.22) if id != "mic" else Vector3(0.12, 1.4, 0.12), PA_PAIKAT[id][0] + Vector3(0, 0.95 if id != "mic" else 0.7, 0))
	for sp: Vector3 in PA_SPEAKERS:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Music"
		p.stream = Sfx.music_stream()
		p.position = sp + Vector3(0, 1.5, 0)
		p.unit_size = 8.0
		p.max_distance = 60.0
		add_child(p)
		_pa_players.append(p)
	_pa_kartio_z = (pa.spk_l.get_meta("kartio") as Node3D).position.z
	# Jatkojohdon johto pistorasiaan seinällä.
	var rasia: Node3D = Kamat.tiivista(Kamat.seinarasia())
	rasia.position = PA_RASIA
	rasia.rotation.y = -PI / 2.0
	add_child(rasia)
	var tulppa: Node3D = Kamat.tiivista(Kamat.pistoke("schuko"))
	tulppa.transform = rasia.transform * (rasia.get_meta("portit").a as Transform3D)
	add_child(tulppa)
	var alku: Vector3 = (pa.jj as Node3D).transform * (pa.jj.get_meta("johto") as Vector3)
	var loppu: Vector3 = tulppa.transform * Vector3(0, 0, 0.056)
	var am := ArrayMesh.new()
	Kamat.johtoverkko(am, Johto._nayte(PackedVector3Array([alku - Vector3(0.012, 0, 0), alku, alku + Vector3(0.06, -0.005, 0.004), Vector3(0.02, 0.006, 2.0), Vector3(0.42, 0.006, 2.2),
		Vector3(0.74, 0.006, 2.5), Vector3(0.835, 0.012, 2.78), Vector3(0.828, 0.1, 2.85), loppu + Vector3(-0.025, -0.02, 0), loppu, loppu + Vector3(0.012, 0, 0)]), 0.0), 0.0042, 8)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = Kamat.aine(Kamat.VALKO, 0.55)
	add_child(mi)
	# Johtokiepit päätteen kannella: häviävät sitä mukaa kun johdot ovat käytössä (_pa_kiepit_paivita).
	var kansi: Vector3 = PA_PAIKAT.amp[0] + Vector3(0, Kamat.RAKKI.y + 0.001, 0)
	for l: Array in [["xlr", -0.14, 0.0, 0.11], ["xlr", -0.14, 0.05, 0.11], ["speakon", 0.14, 0.0, -0.1], ["speakon", 0.14, 0.055, -0.1], ["virta", 0.14, 0.0, 0.11],
			["virta", 0.14, 0.055, 0.11], ["jakki", -0.14, 0.0, -0.1]]:
		var n: Node3D = Kamat.tiivista(Kamat.kieppi(l[0], _pa_kiepit.size() + 3))
		n.set_meta("laji", l[0])
		n.set_meta("liikkuu", true)
		n.position = kansi + Vector3(l[1], l[2], l[3])
		add_child(n)
		_pa_kiepit.append(n)
	# Mikin johto on aina kiinni mikissä; toinen pää on vapaana pöydällä tai mikserissä.
	pa_mikkijohto = Johto.new()
	add_child(pa_mikkijohto)
	pa_mikkijohto.alusta("mic_out", "")
	pa_mikkijohto.kytke(pa, 0, "mic_out")
	pa_mikki_vapaaksi(true)


## Mikin johdon pää takaisin pöydälle.
func pa_mikki_vapaaksi(heti := false) -> void:
	pa_mikkijohto.paat[1] = ""
	pa_mikkijohto.pistokkeet[1].transform = PA_MIKKI_VAPAA
	var h: Array = pa_mikkijohto.hanta(1)
	pa_mikkijohto.reitita(pa, {"solmu": "k_mix", "pisteet": [Vector3(-1.37, 0.7, 1.176), Vector3(-1.39, 0.774, 1.156), Vector3(-1.45, 0.766, 1.135), h[0] + h[1] * 0.035]})
	if heti:
		pa_mikkijohto.heti()


## Johtokiepit päätteen kannella: näkyvissä ne, jotka eivät ole käytössä.
func pa_kiepit_paivita(kadessa := "") -> void:
	var kaytossa := {}
	for tulo: String in pa_johdot:
		if pa_johdot[tulo] != pa_mikkijohto:
			kaytossa[pa_johdot[tulo].laji] = int(kaytossa.get(pa_johdot[tulo].laji, 0)) + 1
	if kadessa != "":
		kaytossa[kadessa] = int(kaytossa.get(kadessa, 0)) + 1
	for i in range(_pa_kiepit.size() - 1, -1, -1):  # pinon päällimmäinen ensin
		var laji: String = _pa_kiepit[i].get_meta("laji")
		_pa_kiepit[i].visible = int(kaytossa.get(laji, 0)) <= 0
		kaytossa[laji] = int(kaytossa.get(laji, 0)) - 1


## Kaikki johdot pois (PA sammutettu tai kytkentä epäonnistui).
func pa_tyhjenna() -> void:
	for tulo: String in pa_johdot:
		if pa_johdot[tulo] != pa_mikkijohto:
			pa_johdot[tulo].queue_free()
	pa_johdot.clear()
	pa_kytkennat.clear()
	if pa_mikkijohto.paat[1] != "":
		pa_mikki_vapaaksi(true)
	pa_kiepit_paivita()


## Valmis kytkentä paikoilleen (tallennuksen jatko): samat johdot kuin pelin jälkeen.
func _pa_valmiiksi() -> void:
	for tulo: String in Johto.VALMIS:
		var lahto: String = Johto.VALMIS[tulo]
		var j: Node3D = pa_mikkijohto
		if lahto != "mic_out":
			j = Johto.new()
			add_child(j)
			j.alusta(lahto, tulo)
			j.kytke(pa, 0, lahto)
		j.kytke(pa, 1, tulo)
		j.reitita(pa)
		j.heti()
		pa_johdot[tulo] = j
		pa_kytkennat[tulo] = lahto
	pa_kiepit_paivita()


## Laitteiden näyttö: liu'ut {"ch1".."ch6", "master"}, kytkimet ja valot. mix, amp = virta päällä.
func pa_nayta(liuut: Dictionary, mix: bool, amp: bool) -> void:
	var l: Array = pa.mix.get_meta("liuut")
	for i in l.size():
		Kamat.aseta_liuku(l[i], float(liuut.get("ch%d" % (i + 1) if i < l.size() - 1 else "master", 0.0)))
	Kamat.aseta_kytkin(pa.mix.get_meta("kytkin"), 1.0 if mix else 0.0, mix)
	Kamat.aseta_kytkin(pa.amp.get_meta("kytkin"), 1.0 if amp else 0.0, amp)
	pa_valot(mix, amp, _pa_taso)


## Mittarit ja merkkivalot (joka ruutu, kun PA on päällä). taso 0..1 = musiikin huippu.
func pa_valot(mix: bool, amp: bool, taso: float) -> void:
	_pa_virrat = [mix, amp]
	var m: Array = pa.mix.get_meta("mittarit")
	for i in m.size():
		(m[i] as ShaderMaterial).set_shader_parameter("virta", 1.0 if mix else 0.0)
		(m[i] as ShaderMaterial).set_shader_parameter("taso", taso * (1.0 - 0.06 * i) if mix else 0.0)
	var le: Dictionary = pa.amp.get_meta("ledit")
	(le.virta as StandardMaterial3D).emission_energy_multiplier = 1.8 if amp else 0.0
	(le.sig as StandardMaterial3D).emission_energy_multiplier = 1.8 if amp and taso > 0.05 else 0.0
	(le.clip as StandardMaterial3D).emission_energy_multiplier = 2.2 if amp and taso > 0.9 else 0.0


## Kaiuttimien kartiot, tuuletin, kelat ja mittari elävät musiikin mukana.
func _pa_elo(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var soi := _pa_players[0].playing
	var isku := pow(maxf(sin(t * TAU * 2.0), 0.0), 3.0)
	for id: String in ["spk_l", "spk_r"]:
		(pa[id].get_meta("kartio") as Node3D).position.z = _pa_kartio_z + (0.012 * isku * _pa_taso if soi else 0.0) + pa_potku * 0.02
	pa_potku = move_toward(pa_potku, 0.0, delta * 5.0)
	if _pa_virrat[1]:
		(pa.amp.get_meta("tuuletin") as Node3D).rotation.z -= delta * 14.0
	if soi or pa_nauha:
		for k: Node3D in pa.puh.get_meta("kelat"):
			k.rotation.y += delta * 2.2
	if _pa_virrat[0]:
		var huippu := maxf(_pa_taso * (0.86 + 0.1 * isku + 0.04 * sin(t * 23.0)) if soi else 0.0, pa_kierto)
		pa_valot(true, _pa_virrat[1], huippu)


## Tunnusmusiikin voimakkuus kaiuttimissa (0 = hiljaa). Soittimet käynnistyvät yhtä aikaa, jotta ne pysyvät tahdissa.
func set_pa_level(v: float) -> void:
	_pa_taso = v
	for p in _pa_players:
		if p.stream == null:
			continue
		if v <= 0.01:
			p.stop()
			continue
		p.volume_db = PA_DB + linear_to_db(v)
		if not p.playing:
			p.play()


## Onnistuneen kytkennän jälkeen PA jää päälle (taso minipelin lopusta), sammutus hiljentää.
func set_pa(on: bool, v := 0.0) -> void:
	pa_on = on
	set_pa_level(v if on else 0.0)
	if on:
		if pa_johdot.is_empty():
			_pa_valmiiksi()
		var l := sqrt(clampf(v, 0.0, 1.0) / 1.25)  # taso = nauhan liuku x MASTER x 1,25 (pa_game.gd)
		pa_nayta(pa_liuut if not pa_liuut.is_empty() else {"ch2": l, "master": l}, true, true)
	else:
		pa_liuut = {}
		pa_tyhjenna()
		pa_nayta({}, false, false)
