extends Node3D
## Suihku 3D:nä Paapelin mökin pesuhuoneessa: peli lisätään suihkun hanan solmun (mokki_interior.gd suihku_node, paikallinen +Z =
## hanasta suihkuun päin) lapseksi, joten vesi tulee oikeasta käsisuihkusta ja pelaaja seisoo oikealla paikalla. Pelaaja on
## oikea 3D-hahmo alasti (Cutscene.sauna_look).
##
## Pesu: viisi kohtaa (hiukset, kainalot, selkä, pallien alta, jalat). Valitse kohta [W/S] ja saippuoi pitämällä [E] pohjassa
## suihkun sivussa: suihkun alla saippua huuhtoutuu heti pois. [Välilyönti] astuu suihkun alle ja sivuun. Kohta on pesty,
## kun se on ollut kunnolla vaahdossa ja vaahto on huuhdeltu pois.
## Vesi: termostaatti [A/D]. Vanha termostaatti reagoi viiveellä, ja mökin pieni varaaja tyhjenee sitä nopeammin, mitä
## kuumempaa laskee: lopussa vesi kylmenee. Keittiön hana heittää lämpöä hetkeksi (Santtu varoittaa, jos on kuulolla).
## Keho: suihkun ulkopuolella pesuhuoneen viileys palelee, liian kuuma vesi polttaa ja kylmä hytisyttää.
## Kuulolla olevat huutelevat ohjeita (huutelu.gd, main.gd _huutelijat): Santtu muistuttaa tietenkin pallien alustoista.
## F / Esc lopettaa (hana kiinni).

const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Huutelu := preload("res://scripts/huutelu.gd")

signal finished(result: Dictionary)
signal comment(text: String)
signal huuto(nimi: String, teksti: String)

## Paikat suihkun solmun avaruudessa (+Z hanasta poispäin, +X lasiseinän puolelle, y lattiasta).
const SUUTIN := Vector3(0, 1.84, 0.135)  # käsisuihkun pää pidikkeessä (mokki_interior.gd _suihku)
const SUUNTA := Vector3(0, -0.41, 0.91)  # suuttimien suunta
const VIRTA_V := 1.5  # veden lähtönopeus (m/s)
const ALLA := Vector3(0.0, 0, 0.36)  # seisoma suihkun alla: vesi osuu päähän
const SIVUSSA := Vector3(-0.05, 0, 1.0)  # seisoma sivussa takaseinän puolella: vesi menee ohi
## Jalkoja ja pallien alustaa pestessä kumarrutaan pesuhuoneeseen päin: takaseinä on liian lähellä kumarrukselle, ja edestä
## näkyy, mitä käsi tekee (vaahtopilvi peittää haaran).
const ETU_KUMARA := Vector3(0.6, 0, 1.0)
const ETU := Vector3(-1.0, 0, 0.3)  # hahmon katse: takaseinää kohti hieman kameraan päin (kamera näkee kasvot ja oikean käden)
const SEINA_TAKA := -0.48  # takaseinän laatoitus (x), kameran ja hahmon raja
## Kohdat: nimi, luu, siirtymä luusta hahmon avaruudessa (lepoasento), vaahdon säteet, peilattu toiselle puolelle (x peilataan
## ja luun _l vaihtuu _r:ksi). Hahmon avaruus: etu -Z, oikea +X (kuten wc_game.gd).
const OSAT := [
	{"id": "hiukset", "nimi": "hiukset", "luu": "Head", "o": Vector3(0, 0.13, 0.01), "r": Vector3(0.085, 0.05, 0.1), "pari": false},
	{"id": "kainalot", "nimi": "kainalot", "luu": "spine_03", "o": Vector3(-0.175, 0.12, -0.01), "r": Vector3(0.03, 0.05, 0.045), "pari": true},
	{"id": "selka", "nimi": "selkä", "luu": "spine_03", "o": Vector3(0, 0.07, 0.1), "r": Vector3(0.11, 0.12, 0.025), "pari": false},
	{"id": "pallit", "nimi": "pallien alta", "luu": "pelvis", "o": Vector3(0, -0.1, -0.2), "r": Vector3(0.085, 0.1, 0.05), "pari": false},
	{"id": "jalat", "nimi": "jalat ja varpaat", "luu": "calf_l", "o": Vector3(0, -0.04, -0.04), "r": Vector3(0.05, 0.15, 0.05), "pari": true},
]
const SAIPPUA := 0.55  # vaahtoa sekunnissa [E] pohjassa
const HUUHTELU := 0.5  # vaahto lähtee suihkun alla sekunnissa
const PESTY_VAAHTO := 0.8  # vaahtoa vähintään ennen huuhtelua
const KYLMA_T := 9.0  # kylmän veden lämpö (°C)
const KUUMA_T := 62.0  # varaajan vesi täynnä
const HYVA := Vector2(35.5, 41.0)  # mukava lämpö
const VARAAJA_AIKA := 75.0  # täysi varaaja tyhjenee näin monessa sekunnissa täysin kuumalla
const VIIVE := 1.3  # termostaatin aikavakio (s)
const PIIKKI_VALI := Vector2(14.0, 22.0)  # keittiön hanan heitot
const PIIKKI_KESTO := 3.5

## Huudot: tilanne -> [[puhuja ("" = kuka tahansa kuulolla oleva), repliikki]]. Santtu tietää, mitä mökin suihkussa unohtuu.
const HUUDOT := {
	"alku": [["helena", "Muista pestä kunnolla! Ja pallien alta kans."], ["helena", "Ootko siellä kauan? Muista sitte kaikki paikat!"], ["santtu", "Muista pestä pallien alta!"], ["santtu", "Ja pallien alta sitte! Muista pestä pallien alta!"],
		["", "Muista pestä pallien alta! Siellä se haju asuu."]],
	"lotraus": [["", "Varaaja on pieni, älä lotraa lämpimällä!"], ["santtu", "Lämmin vesi loppuu, jos sää lotraat!"]],
	"pallit": [["helena", "Pallien alta! Santtu käski muistuttaa."], ["helena", "No pesitkö sieltä pallien alta?"], ["santtu", "Pallien alta! Mää kuulen kyllä, jos et pese."], ["santtu", "Nostat vähän ja saippuaa alle. Pallien alta!"],
		["santtu", "Muistiko pestä pallien alta? Ei se ite lähe."], ["", "Muista ne pallien alustat!"]],
	"kainalot": [["helena", "Kainalot kans, mää nukun siinä vieressä!"], ["santtu", "Kainalot kans! Pelkkä vesi ei auta."], ["", "Kainaloihin saippuaa, ei vaan vettä!"]],
	"jalat": [["helena", "Varpaanvälit! Ja kuivaa lattia sen jäläkeen."], ["santtu", "Varpaanvälit! Äiti aina sano, että varpaanvälit."], ["", "Jalat kans, ne on koko päivän kengissä!"]],
	"selka": [["helena", "Selkä! Kurota hartian yli."], ["santtu", "Selkä! Kurota, kyllä sää yletät."], ["", "Selkä jää aina pesemättä. Kurota!"]],
	"hiukset": [["helena", "Ota mun samppoota, se vihree pullo. Vähän!"], ["santtu", "Tukka kans. Se haisee vielä eilisiltä."], ["", "Tukka pestään ensimmäisenä!"]],
	"saippua_vedessa": [["helena", "Sivuun saippuoimaan! Kampaajana mää tiiän nää."], ["", "Ei se saippua tartu suihkun alla. Astu sivuun!"], ["santtu", "Sivuun saippuoimaan, huuhtelet vasta sitten!"]],
	"kuuma": [["helena", "Mitä sää huuat? Käännä kylmempää!"], ["", "Älä keitä ittees! Kylmää sekaan!"], ["santtu", "Kuuluu tänne asti, että polttaa. Käännä viileemmälle!"]],
	"kylma": [["helena", "Lämpimämmälle! Mää en lämmitä sua sen jäläkeen."], ["", "Ähkii ku uimarannalla toukokuussa. Lämpöä!"], ["santtu", "Kylmä suihku karaisee! Mut käännä vähän lämpimämmälle."]],
	"loppumassa": [["santtu", "Varaaja loppuu! Pidä kiirettä!"], ["", "Lämmin vesi loppuu kohta!"]],
	"loppui": [["santtu", "No nyt se loppu. Karaisevaa!"], ["", "Kylmää tulee. Nopeesti loppuun!"]],
	"piikki": [["helena", "Mää lasken kahvivettä, kohta se kuumenee!"], ["santtu", "Mää lasken keittiössä kahvivettä, kohta suihku kuumenee!"], ["santtu", "Varo, avaan keittiön hanan!"]],
	"piikki_ohi": [["helena", "Anteeks! Se olin mää, tiskasin."], ["", "Joku laski vettä! Varo kuumaa!"]],
	"odotus": [["helena", "Nukahitko sää sinne?"], ["santtu", "Ootko nukahtanu sinne? Vesi maksaa!"], ["", "Pese, älä vaan seiso!"]],
	"hyva": [["helena", "Tuoksuu hyvältä tänne asti! Kahvi on valmista."], ["santtu", "No nyt tuoksuu ihmiseltä!"], ["", "Puhdasta tuli. Kuulu hyvältä."]],
	"pallit_jai": [["helena", "Pallien alta jäi. Takasin!"], ["santtu", "Pallien alta jäi! Mää haistan sen tänne asti."], ["", "Pallien alta jäi pesemättä, tiiän kyllä."]],
}
const LINES := {
	"alku": ["No niin, vettä niskaan.", "Suihkuun. Kunhan lämmin riittää."],
	"kuuma": ["AU! Kuumaa!", "Polttaa!", "Ai saakeli, kuumaa!"],
	"kylma": ["Brrr!", "Hyi, kylmää!", "Huh huh huh!"],
	"pesty": ["%s puhtaat.", "%s pesty."],
	"valmis": ["Kaikki pesty. Hana kiinni.", "Puhdas kuin pulmunen."],
}

var huutelijat: Array = []
var player_look: Dictionary = {}
var nayta: Array = []  # solmut, jotka pelin kamera tarvitsee näkyviin (mökin portal_extras: täyskorkeat seinät)
var drunk := 0.0
var kerrostalo := false  # Kajaanin kämpässä ei ole pientä varaajaa: lämmin vesi ei lopu
var autopilot := false  # testit: peli pelaa itsensä
var autopilot_unohda := ""  # testit: tämä kohta jää pesemättä
var testi_ohjaus := false  # testit: tila asetetaan suoraan (_valittu, _hankaa, _alla_kohde), syötettä ei lueta

var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _fade: ColorRect
var _piv: Node3D
var _ch: Node3D
var _naytetyt: Array = []
var _huutelu := Huutelu.new()
var _phase := "alku"
var _t := 0.0
var _peli_t := 0.0
var _ended := false
var _done := false
var _say := ""
var _say_t := 0.0
# Vesi ja lämpö
var _saato := 0.55  # termostaatin asento 0 (kylmä) .. 1 (kuuma)
var _vesi_t := 20.0  # suihkusta tulevan veden lämpö nyt
var _varaaja := 1.0
var _piikki := 0.0  # keittiön hanan heitto (°C), vaimenee
var _piikki_t := 0.0  # seuraavaan heittoon
var _piikki_varoitus := -1.0  # varoitettu heitto tulee tämän ajan päästä
var _keho := 0.5  # tuntuma 0 (jäässä) .. 0.5 hyvä .. 1 (palaa)
var _poltto := 0.0  # sekunteja liian kuumassa
var _vilu := 0.0  # sekunteja liian kylmässä
var _loppumassa_sanottu := false
var _loppui_sanottu := false
# Pesu
var _valittu := 0
var _vaahto: Array[float] = []
var _max_vaahto: Array[float] = []
var _pesty: Array[bool] = []
var _alla := 0.0  # 0 sivussa .. 1 suihkun alla (pehmeä siirtymä)
var _alla_kohde := 1.0
var _hankaa := false
var _hankaa_t := 0.0
var _maisk_t := 0.0
var _jouten := 0.0
var _muistutus_t := 12.0
var _saippua_vedessa_t := 0.0
var _saippua_huomautettu := false
var _sanottu_kuuma := 0.0
var _sanottu_kylma := 0.0
# Grafiikka
var _vaahdot: Array = []  # kohta -> [Node3D, ...] (parikohdilla kaksi)
var _virta: CPUParticles3D
var _roiske: CPUParticles3D
var _valuva: CPUParticles3D
var _hoyry: CPUParticles3D
var _kuplat: CPUParticles3D
var _virta_mat: StandardMaterial3D
var _aani: AudioStreamPlayer3D
var _ap_t := 0.0  # autopilotin vaiheen aika
var _ap_vaihe := 0
var _yaw := atan2(-ETU.x, -ETU.z)
var _lotraus_t := 0.0


func _ready() -> void:
	add_to_group("esc_lopettaa")
	for i in OSAT.size():
		_vaahto.append(0.0)
		_max_vaahto.append(0.0)
		_pesty.append(false)
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 52.0
	_cam.near = 0.05
	add_child(_cam)
	_cam.current = true
	for n: Node3D in nayta:
		if is_instance_valid(n) and not n.visible:
			n.visible = true
			_naytetyt.append(n)
	var valo := OmniLight3D.new()  # lämmin täytevalo kasvoille: pesuhuoneen valo on sinertävä
	valo.position = Vector3(-0.2, 2.05, 1.3)
	valo.omni_range = 3.0
	valo.light_energy = 0.75
	valo.light_color = Color(1.0, 0.9, 0.76)
	add_child(valo)
	_piv = Node3D.new()
	add_child(_piv)
	var look: Dictionary = (player_look if not player_look.is_empty() else Looks.player()).duplicate(true)
	_ch = Looks.make(_piv, Cutscene.sauna_look(look))
	_piv.position = ALLA
	_piv.rotation.y = atan2(-ETU.x, -ETU.z)
	_ch.play("Idle", 0.0)
	_rakenna_vaahdot()
	_rakenna_vesi()
	_build_hud()
	_huutelu.rivit = HUUDOT
	_huutelu.huudettu.connect(func(nimi: String, rivi: String) -> void: huuto.emit(nimi, rivi))
	_piikki_t = randf_range(PIIKKI_VALI.x, PIIKKI_VALI.y)
	_vesi_t = _sekoitus()
	_rajaa()
	Sfx.play("hana_auki", -4.0)
	_aani = Sfx.loop_on(self, "hana_vesi", -5.0)
	_aani.position = SUUTIN
	_sano(LINES.alku.pick_random(), 2.4)


# --- Rakentaminen -------------------------------------------------------------------------------------------------------

## Vaahtopilvet: jokaisella kohdalla kuplarypäs luussa (parikohdilla myös peilattu toinen puoli). Kuplat eri kokoisia ja
## hieman eri sävyisiä, rypäs kasvaa vaahdon mukana. Pallien alustan vaahto peittää samalla haaran.
func _rakenna_vaahdot() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.97, 0.97, 0.95)
	mat.roughness = 0.35
	mat.rim_enabled = true
	mat.rim = 0.4
	var mat2 := mat.duplicate() as StandardMaterial3D
	mat2.albedo_color = Color(0.9, 0.93, 0.96)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for o: Dictionary in OSAT:
		var lista: Array = []
		for puoli: float in ([1.0, -1.0] if o.pari else [1.0]):
			var n := Node3D.new()
			n.name = "Vaahto_%s" % o.id
			var r: Vector3 = o.r
			for k in 26:
				var s := MeshInstance3D.new()
				var sm := SphereMesh.new()
				var sade := rng.randf_range(0.011, 0.026)
				sm.radius = sade
				sm.height = sade * 2.0
				sm.radial_segments = 10
				sm.rings = 5
				s.mesh = sm
				s.material_override = mat if k % 3 else mat2
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
				if d.length() > 1.0:
					d = d.normalized()
				s.position = Vector3(d.x * r.x, d.y * r.y, d.z * r.z)
				s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(s)
			if o.id == "pallit":  # etuosaan isoja kuplia: pilvi on umpinainen eikä rengas
				for k in 9:
					var s := MeshInstance3D.new()
					var sm := SphereMesh.new()
					sm.radius = rng.randf_range(0.028, 0.04)
					sm.height = sm.radius * 2.0
					sm.radial_segments = 12
					sm.rings = 6
					s.mesh = sm
					s.material_override = mat if k % 3 else mat2
					s.position = Vector3(rng.randf_range(-0.045, 0.045), rng.randf_range(-0.045, 0.045), -r.z - rng.randf_range(0.0, 0.03))
					s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					n.add_child(s)
			var luu: String = o.luu
			var off: Vector3 = o.o
			if puoli < 0.0:
				luu = luu.replace("_l", "_r")
				off.x = -off.x
			n.set_meta("pehmea", true)  # vaahto saa olla iholla ja sen sisässä
			_ch.attach(luu, n, off)
			n.scale = Vector3.ONE * 0.001
			n.visible = false
			lista.append(n)
		_vaahdot.append(lista)


## Vesi: käsisuihkun suihku hiukkasina (pitkät pisarat lentoradan suuntaan), roiske lattialle, hahmon pinnalta valuva vesi,
## höyry kuumalla ja saippuakuplat hangatessa.
func _rakenna_vesi() -> void:
	_virta_mat = StandardMaterial3D.new()
	_virta_mat.albedo_color = Color(0.82, 0.9, 1.0, 0.55)
	_virta_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_virta_mat.roughness = 0.05
	_virta_mat.metallic_specular = 0.9
	_virta_mat.emission_enabled = true
	_virta_mat.emission = Color(0.35, 0.42, 0.5)
	_virta_mat.emission_energy_multiplier = 0.4
	_virta_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var pisara := CylinderMesh.new()
	pisara.top_radius = 0.0035
	pisara.bottom_radius = 0.0035
	pisara.height = 0.07
	pisara.radial_segments = 4
	pisara.rings = 1
	pisara.material = _virta_mat
	_virta = _hiukkaset(pisara, 360, 0.55)
	_virta.position = SUUTIN + SUUNTA * 0.02
	_virta.direction = SUUNTA
	_virta.spread = 9.0
	_virta.initial_velocity_min = VIRTA_V * 0.9
	_virta.initial_velocity_max = VIRTA_V * 1.1
	_virta.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_virta.emission_sphere_radius = 0.03
	_virta.particle_flag_align_y = true
	var tippa := SphereMesh.new()
	tippa.radius = 0.006
	tippa.height = 0.012
	tippa.radial_segments = 6
	tippa.rings = 3
	tippa.material = _virta_mat
	_roiske = _hiukkaset(tippa, 90, 0.35)
	_roiske.direction = Vector3.UP
	_roiske.spread = 55.0
	_roiske.initial_velocity_min = 0.6
	_roiske.initial_velocity_max = 1.3
	_roiske.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_roiske.emission_sphere_radius = 0.08
	_valuva = _hiukkaset(pisara, 160, 0.42)
	_valuva.direction = Vector3.DOWN
	_valuva.spread = 10.0
	_valuva.initial_velocity_min = 0.3
	_valuva.initial_velocity_max = 0.7
	_valuva.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_valuva.emission_ring_axis = Vector3.UP
	_valuva.emission_ring_radius = 0.17
	_valuva.emission_ring_inner_radius = 0.1
	_valuva.emission_ring_height = 0.05
	_valuva.particle_flag_align_y = true
	# Höyry: pehmeäreunaiset hattarat (säteittäinen liukuväri) aina kameraan päin.
	var pilvi := QuadMesh.new()
	pilvi.size = Vector2(0.22, 0.22)
	# Kuva tehdään heti (GradientTexture2D valmistuu taustalla ja on ensimmäiset ruudut musta).
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			img.set_pixel(x, y, Color(1, 1, 1, 0.22 * clampf(1.0 - d, 0.0, 1.0) ** 1.5))
	var tex := ImageTexture.create_from_image(img)
	var hm := StandardMaterial3D.new()
	hm.albedo_texture = tex
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	hm.vertex_color_use_as_albedo = true
	pilvi.material = hm
	_hoyry = _hiukkaset(pilvi, 40, 2.6)
	_hoyry.direction = Vector3.UP
	_hoyry.spread = 30.0
	_hoyry.initial_velocity_min = 0.12
	_hoyry.initial_velocity_max = 0.3
	_hoyry.gravity = Vector3(0, 0.05, 0)
	_hoyry.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_hoyry.emission_box_extents = Vector3(0.25, 0.25, 0.25)
	_hoyry.position = Vector3(0, 1.45, 0.5)
	_hoyry.scale_amount_min = 0.8
	_hoyry.scale_amount_max = 2.2
	_hoyry.emitting = false
	var hiipuu := Gradient.new()  # hattara syttyy ja hälvenee
	hiipuu.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	hiipuu.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_hoyry.color_ramp = hiipuu
	var kupla := SphereMesh.new()
	kupla.radius = 0.008
	kupla.height = 0.016
	kupla.radial_segments = 8
	kupla.rings = 4
	var km := StandardMaterial3D.new()
	km.albedo_color = Color(0.95, 0.97, 1.0, 0.7)
	km.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	km.rim_enabled = true
	km.rim = 1.0
	km.roughness = 0.1
	kupla.material = km
	_kuplat = _hiukkaset(kupla, 30, 0.8)
	_kuplat.direction = Vector3.UP
	_kuplat.spread = 70.0
	_kuplat.initial_velocity_min = 0.15
	_kuplat.initial_velocity_max = 0.45
	_kuplat.gravity = Vector3(0, -0.4, 0)
	_kuplat.emitting = false


func _hiukkaset(mesh: Mesh, maara: int, elinaika: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.fixed_fps = 60  # latauksen pitkä ensimmäinen ruutu ei pursota kaikkia pisaroita samaan kohtaan
	p.amount = maara
	p.lifetime = elinaika
	p.randomness = 0.3
	p.gravity = Vector3(0, -9.8, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


# --- Kamera -------------------------------------------------------------------------------------------------------------

## Rajaus laskemalla: pesuhuoneen puolelta suihkun avoimesta sivusta (+Z) hieman ylhäältä. Kokeillaan paikkoja ja valitaan
## se, jossa hahmon päälaki on ruudun yläosassa, jalkaterät alaosassa ja hahmo hieman oikealla (vasemmalla on kohtalista).
## Paikka ei mene takaseinän taakse (SEINA_TAKA) eikä suihkun lasin linjan yli (x 0,65).
func _rajaa() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var kohde := Vector3((ALLA.x + SIVUSSA.x) / 2.0, 0.95, (ALLA.z + SIVUSSA.z) / 2.0)
	var paras := INF
	var paras_p := Vector3(0.3, 1.6, 2.2)
	for xi in 9:
		for yi in 5:
			for zi in 7:
				var p := Vector3(lerpf(SEINA_TAKA + 0.1, 0.6, xi / 8.0), lerpf(1.35, 1.85, yi / 4.0), lerpf(1.5, 2.6, zi / 6.0))
				_cam.position = p
				_cam.look_at(to_global(kohde), Vector3.UP)
				var virhe := 0.0
				var paa := _cam.unproject_position(to_global(ALLA + Vector3(0, 1.86, 0))) / size
				var jalka := _cam.unproject_position(to_global(SIVUSSA + Vector3(0, 0.0, 0))) / size
				var jalka2 := _cam.unproject_position(to_global(ALLA)) / size
				virhe += (paa.y - 0.1) ** 2 * 4.0 + (maxf(jalka.y, jalka2.y) - 0.93) ** 2 * 4.0
				virhe += ((paa.x + jalka.x) / 2.0 - 0.58) ** 2 * 2.0
				virhe += absf(p.x - 0.45) * 0.05  # vinosti lasin puolelta: sivuaskel näkyy
				if virhe < paras:
					paras = virhe
					paras_p = p
	_cam.position = paras_p
	_cam.look_at(to_global(kohde), Vector3.UP)


# --- Käyttöliittymä -----------------------------------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_fade)


func _sano(s: String, t := 2.4) -> void:
	_say = s
	_say_t = t
	comment.emit(s)


func _huuda(laji: String, tod := 1.0, tarkea := false) -> bool:
	_huutelu.huutelijat = huutelijat
	return _huutelu.huuda(laji, tod, tarkea)


const PANEELI := Rect2(16, 14, 280, 330)  # vasemman reunan tilalaatikko (px, 720p)
func _huuto_esteet(s: Vector2) -> Array:
	var esteet: Array = [PANEELI.grow(6)]
	if is_instance_valid(_ch):
		var luut: Array = []
		for b: String in ["Head", "upperarm_l", "upperarm_r", "hand_l", "hand_r", "pelvis", "calf_l", "calf_r", "foot_l", "foot_r"]:
			luut.append(_ch.to_global(_ch.bone_position(b)))
		esteet.append(Huutelu.este(_cam, luut, 40.0, s))
	return esteet


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var vaalea := Color(1, 0.97, 0.9)
	if _phase == "pesu":
		var r := PANEELI
		if kerrostalo:
			r.size.y -= 42
		MG.box(ci, r, Color(0.08, 0.07, 0.06, 0.82), 8)
		ci.draw_string(f, r.position + Vector2(14, 28), "SUIHKU", HORIZONTAL_ALIGNMENT_LEFT, 200, 18, vaalea)
		# Veden lämpö: asteikko 10..60 °C, mukava alue vihreänä, nykyinen lämpö ja termostaatin asento.
		var y := r.position.y + 44
		var bar := Rect2(r.position.x + 14, y, r.size.x - 28, 16)
		ci.draw_rect(bar, Color(0.2, 0.35, 0.75))
		var kuuma_x := bar.size.x * 0.55
		ci.draw_rect(Rect2(bar.position.x + kuuma_x, bar.position.y, bar.size.x - kuuma_x, bar.size.y), Color(0.85, 0.25, 0.15))
		var a := _ast_x(bar, HYVA.x)
		var b := _ast_x(bar, HYVA.y)
		ci.draw_rect(Rect2(a, bar.position.y, b - a, bar.size.y), Color(0.3, 0.78, 0.35))
		var vx := _ast_x(bar, _vesi_t)
		ci.draw_rect(Rect2(vx - 3, bar.position.y - 4, 6, bar.size.y + 8), Color(1, 1, 1))
		ci.draw_string(f, Vector2(bar.position.x, y + 36), "vesi %d °C" % roundi(_vesi_t), HORIZONTAL_ALIGNMENT_LEFT, 140, 16,
			Color(1.0, 0.55, 0.45) if _vesi_t > HYVA.y else Color(0.55, 0.75, 1.0) if _vesi_t < HYVA.x else Color(0.6, 0.92, 0.6))
		var sx := bar.position.x + bar.size.x * _saato  # termostaatin nuppi
		ci.draw_colored_polygon(PackedVector2Array([Vector2(sx, y + 20), Vector2(sx - 6, y + 28), Vector2(sx + 6, y + 28)]), Color(0.85, 0.85, 0.85))
		ci.draw_string(f, Vector2(bar.position.x + 140, y + 36), "säätö", HORIZONTAL_ALIGNMENT_LEFT, 120, 14, Color(0.75, 0.75, 0.72))
		# Varaaja
		y += 50
		var vr := Rect2(r.position.x + 14, y, r.size.x - 28, 12)
		if kerrostalo:
			y -= 42
		else:
			ci.draw_rect(vr, Color(0.18, 0.18, 0.2))
			ci.draw_rect(Rect2(vr.position, Vector2(vr.size.x * _varaaja, vr.size.y)), Color(0.95, 0.55, 0.2).lerp(Color(0.35, 0.5, 0.85), 1.0 - _varaaja))
			ci.draw_string(f, Vector2(vr.position.x, y + 28), "lämmintä vettä %d %%" % roundi(_varaaja * 100.0), HORIZONTAL_ALIGNMENT_LEFT, 240, 15, vaalea)
		# Kohdat: valittu korostettuna, vaahto palkkina, pesty merkattuna.
		y += 42
		for i in OSAT.size():
			var rivi := Rect2(r.position.x + 10, y + i * 30, r.size.x - 20, 26)
			if i == _valittu:
				MG.box(ci, rivi, Color(0.95, 0.85, 0.45, 0.25), 5, 0, Color(0.95, 0.85, 0.45), 2)
			var nimi: String = OSAT[i].nimi
			var c := Color(0.55, 0.92, 0.55) if _pesty[i] else vaalea
			ci.draw_string(f, rivi.position + Vector2(8, 19), ("✓ " if _pesty[i] else "   ") + nimi, HORIZONTAL_ALIGNMENT_LEFT, 170, 16, c)
			var pr := Rect2(rivi.position.x + 178, rivi.position.y + 8, 76, 10)
			ci.draw_rect(pr, Color(0.2, 0.2, 0.2))
			ci.draw_rect(Rect2(pr.position, Vector2(pr.size.x * _vaahto[i], pr.size.y)), Color(0.95, 0.95, 0.98))
			ci.draw_rect(Rect2(pr.position.x + pr.size.x * PESTY_VAAHTO - 1, pr.position.y - 2, 2, pr.size.y + 4), Color(0.9, 0.75, 0.3))
		# Keho: palelu .. polte
		y += OSAT.size() * 30 + 8
		var kr := Rect2(r.position.x + 14, y, r.size.x - 28, 10)
		ci.draw_rect(kr, Color(0.25, 0.45, 0.85))
		ci.draw_rect(Rect2(kr.position.x + kr.size.x * 0.3, kr.position.y, kr.size.x * 0.4, kr.size.y), Color(0.3, 0.75, 0.35))
		ci.draw_rect(Rect2(kr.position.x + kr.size.x * 0.7, kr.position.y, kr.size.x * 0.3, kr.size.y), Color(0.85, 0.3, 0.2))
		var kx := kr.position.x + kr.size.x * _keho
		ci.draw_rect(Rect2(kx - 2, kr.position.y - 3, 4, kr.size.y + 6), Color.WHITE)
		ci.draw_string(f, Vector2(kr.position.x, y + 26), "olo", HORIZONTAL_ALIGNMENT_LEFT, 100, 14, Color(0.75, 0.75, 0.72))
	if _say_t > 0.0:
		var w := 520.0
		var x := (s.x - w) / 2.0 + 120.0
		MG.box(ci, Rect2(x, 14, w, 50), Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, Vector2(x, 46), _say, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.2, 0.14, 0.08))
	if _huutelu.nakyy():
		_huutelu.piirra(ci, _cam, _huuto_esteet(s), _phase)


func _ast_x(bar: Rect2, t: float) -> float:
	return bar.position.x + bar.size.x * clampf((t - 10.0) / 50.0, 0.0, 1.0)


# --- Peli ---------------------------------------------------------------------------------------------------------------

func _vaihe(p: String) -> void:
	_phase = p
	_t = 0.0


func _process(delta: float) -> void:
	if _ended:
		return
	_t += delta
	_say_t = maxf(0.0, _say_t - delta)
	_huutelu.askel(delta)
	_hud_c.queue_redraw()
	if _phase != "loppu" and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		_lopetus()
		return
	match _phase:
		"alku":
			# Musta ruutu ensimmäisen sekunnin yli: uusien materiaalien ensimmäiset ruudut (vesi) piirtyvät tummina.
			_fade.color.a = clampf(1.0 - (_t - 0.9) / 0.35, 0.0, 1.0)
			_vesi(delta)
			_asento(delta)
			if _t > 1.3:
				_fade.color.a = 0.0
				_vaihe("pesu")
				_huuda("alku")
		"pesu":
			_peli_t += delta
			_ohjaus(delta)
			_vesi(delta)
			_pesu(delta)
			_asento(delta)
			_huudot(delta)
			if _pesty.count(true) == OSAT.size() and _alla > 0.9 and _t > 0.5 and not testi_ohjaus:
				_done = true
				_sano(LINES.valmis.pick_random(), 2.0)
				_lopetus()
		"loppu":
			_loppu(delta)


func _ohjaus(delta: float) -> void:
	_keys.set_text("%s kohta   %s pidä: saippuoi   %s suihkun alle / sivuun   %s lämpö   %s lopeta" % [Settings.pair("forward", "back"),
		Settings.cap("interact"), Settings.cap("brake"), Settings.pair("left", "right"), Settings.cap("mount")])
	if autopilot:
		_autopilot(delta)
		return
	if testi_ohjaus:
		return
	if Input.is_action_just_pressed("forward"):
		_valittu = (_valittu + OSAT.size() - 1) % OSAT.size()
	if Input.is_action_just_pressed("back"):
		_valittu = (_valittu + 1) % OSAT.size()
	if Input.is_action_just_pressed("brake"):
		_alla_kohde = 0.0 if _alla_kohde > 0.5 else 1.0
	_saato = clampf(_saato + Input.get_axis("left", "right") * 0.35 * delta, 0.0, 1.0)
	_hankaa = Input.is_action_pressed("interact")


## Testien botti: pesee kohdat järjestyksessä (sivuun, saippuoi, suihkun alle, huuhtele) ja pitää lämmön mukavana.
func _autopilot(delta: float) -> void:
	_ap_t += delta
	var tavoite := 38.5
	_saato = clampf(_saato + clampf((tavoite - _vesi_t) * 0.02, -0.3, 0.3) * delta * 3.0, 0.0, 1.0)
	var kesken: Array = []
	for i in OSAT.size():
		if not _pesty[i] and OSAT[i].id != autopilot_unohda:
			kesken.append(i)
	if kesken.is_empty():
		_hankaa = false
		_alla_kohde = 1.0
		if _ap_t > 2.0:
			_lopetus()
		return
	match _ap_vaihe:
		0:  # sivuun ja saippuoi kaksi kohtaa
			_alla_kohde = 0.0
			_valittu = kesken[0] if _max_vaahto[kesken[0]] < PESTY_VAAHTO + 0.05 else kesken[mini(1, kesken.size() - 1)]
			_hankaa = _alla < 0.1
			var valmiit := true
			for i: int in kesken.slice(0, 2):
				if _max_vaahto[i] < PESTY_VAAHTO + 0.05:
					valmiit = false
			if valmiit:
				_ap_vaihe = 1
				_ap_t = 0.0
		1:  # huuhtelu
			_hankaa = false
			_alla_kohde = 1.0
			if _ap_t > 2.6:
				_ap_vaihe = 0
				_ap_t = 0.0


## Veden lämpö: termostaatin sekoitus seuraa asentoa viiveellä, varaaja tyhjenee kuuman osuuden mukaan ja kylmenee lopussa,
## ja keittiön hanan heitto lisää hetkeksi lämpöä (kylmän veden paine laskee).
func _sekoitus() -> float:
	var kuuma := lerpf(KYLMA_T + 4.0, KUUMA_T, clampf(_varaaja / 0.18, 0.0, 1.0))
	return lerpf(KYLMA_T, kuuma, _saato)


func _vesi(delta: float) -> void:
	if not kerrostalo:
		_varaaja = maxf(_varaaja - _saato * delta / VARAAJA_AIKA, 0.0)
	if _phase == "pesu":
		_piikki_t -= delta
		if _piikki_varoitus < 0.0 and _piikki_t <= 2.5:
			_piikki_varoitus = 2.5
			if not _huuda("piikki", 1.0, true):
				_piikki_varoitus = 0.4  # kukaan ei varoita: heitto tulee yllättäen
		if _piikki_varoitus >= 0.0:
			_piikki_varoitus -= delta
			if _piikki_varoitus < 0.0:
				_piikki = randf_range(9.0, 14.0)
				_piikki_t = randf_range(PIIKKI_VALI.x, PIIKKI_VALI.y)
				_piikki_varoitus = -1.0
	_piikki = maxf(_piikki - _piikki * delta / PIIKKI_KESTO * 2.0, 0.0)
	var tavoite := _sekoitus() + _piikki * clampf(_varaaja * 3.0, 0.0, 1.0)
	_vesi_t += (tavoite - _vesi_t) * (1.0 - exp(-delta / VIIVE))
	# Hiukkaset: suihkun alla seisovan päähän osuvat pisarat loppuvat päähän, valuva vesi kehon pinnalta.
	var paa: Vector3 = to_local(_ch.to_global(_ch.bone_position("Head")))
	var aika_paahan := clampf((paa.z - SUUTIN.z) / (VIRTA_V * SUUNTA.z), 0.05, 0.6)
	_virta.lifetime = lerpf(0.55, aika_paahan + 0.03, smoothstep(0.4, 0.9, _alla))
	_roiske.position = Vector3(0, 0.02, lerpf(1.05, paa.z + 0.05, smoothstep(0.4, 0.9, _alla)))
	_roiske.emitting = true
	_valuva.position = Vector3(paa.x, lerpf(1.45, paa.y - 0.1, 0.5), paa.z)
	_valuva.emitting = _alla > 0.6
	var kuuma := clampf((_vesi_t - 38.0) / 12.0, 0.0, 1.0)
	_hoyry.emitting = kuuma > 0.15
	_virta_mat.albedo_color = Color(0.82, 0.9, 1.0, 0.55).lerp(Color(0.95, 0.9, 0.88, 0.5), kuuma)
	if _aani != null:
		_aani.pitch_scale = lerpf(1.0, 0.85, _alla)


## Pesu: valittua kohtaa hangataan [E]:llä. Sivussa vaahto kasvaa, suihkun alla saippua huuhtoutuu heti. Suihkun alla
## kaikki vaahto lähtee, ja kunnolla vaahdossa ollut kohta merkitään pestyksi, kun vaahto on poissa.
func _pesu(delta: float) -> void:
	_alla += (_alla_kohde - _alla) * (1.0 - exp(-delta * 5.0))
	var vedessa := _alla > 0.5
	if _hankaa:
		_jouten = 0.0
		_hankaa_t += delta
		_maisk_t -= delta
		if not vedessa:
			_vaahto[_valittu] = minf(_vaahto[_valittu] + SAIPPUA * delta, 1.0)
			_max_vaahto[_valittu] = maxf(_max_vaahto[_valittu], _vaahto[_valittu])
			if _maisk_t <= 0.0:
				Sfx.play("rasva_maisk", -14.0, randf_range(1.3, 1.6))
				_maisk_t = randf_range(0.35, 0.55)
		else:
			_saippua_vedessa_t += delta
			if _saippua_vedessa_t > 1.0 and not _saippua_huomautettu:
				_saippua_huomautettu = _huuda("saippua_vedessa", 1.0, true)
				if not _saippua_huomautettu:
					_sano("Saippua huuhtoutuu heti. Sivuun saippuoimaan!", 2.2)
					_saippua_huomautettu = true
	else:
		_hankaa_t = 0.0
		_jouten += delta if not vedessa else delta * 0.5
	_kuplat.emitting = _hankaa and not vedessa
	if _hankaa:
		_kuplat.position = to_local(_ch.to_global(_ch.bone_position("hand_r")))
	for i in OSAT.size():
		if vedessa:
			_vaahto[i] = maxf(_vaahto[i] - HUUHTELU * delta * _alla, 0.0)
			if _max_vaahto[i] >= PESTY_VAAHTO and _vaahto[i] <= 0.02 and not _pesty[i]:
				_pesty[i] = true
				Sfx.palaute("onnistuminen", -10.0)
				var nimi: String = OSAT[i].nimi
				_sano(LINES.pesty.pick_random() % nimi.capitalize(), 1.8)
		for n: Node3D in _vaahdot[i]:
			var v := _vaahto[i]
			n.visible = v > 0.02
			n.scale = Vector3.ONE * lerpf(0.75 if OSAT[i].id == "pallit" else 0.35, 1.15, v)  # pallien vaahto peittää heti
	# Keho: sivussa viilenee pesuhuoneessa, suihkun alla seuraa veden lämpöä.
	var tunto := clampf(0.5 + (_vesi_t - 38.25) / 14.0, 0.0, 1.0)
	var kohde := lerpf(0.34, tunto, _alla)
	_keho += (kohde - _keho) * (1.0 - exp(-delta / (0.5 if _alla > 0.5 else 4.0)))
	if _keho > 0.72:
		_poltto += delta
	elif _keho < 0.26:
		_vilu += delta


## Huudot ja omat repliikit tilanteen mukaan: polte ja vilu, varaajan loppuminen, unohtuneet kohdat ja pallit.
func _huudot(delta: float) -> void:
	_sanottu_kuuma -= delta
	_sanottu_kylma -= delta
	if _keho > 0.75 and _sanottu_kuuma <= 0.0:
		_sanottu_kuuma = 4.0
		_sano(LINES.kuuma.pick_random(), 1.6)
		_huuda("kuuma", 0.8, true)
		Sfx.play("roiske", -10.0, 1.3)
	elif _keho < 0.24 and _sanottu_kylma <= 0.0 and _alla > 0.5:
		_sanottu_kylma = 5.0
		_sano(LINES.kylma.pick_random(), 1.6)
		_huuda("kylma", 0.8)
	_lotraus_t = _lotraus_t + delta if _saato > 0.75 else 0.0
	if _lotraus_t > 4.0:
		_lotraus_t = -20.0
		_huuda("lotraus")
	if _varaaja < 0.25 and not _loppumassa_sanottu:
		_loppumassa_sanottu = _huuda("loppumassa", 1.0, true) or true
	if _varaaja <= 0.0 and not _loppui_sanottu:
		_loppui_sanottu = true
		_huuda("loppui", 1.0, true)
	_muistutus_t -= delta
	if _muistutus_t <= 0.0:
		_muistutus_t = randf_range(7.0, 11.0)
		var pallit := _indeksi("pallit")
		if not _pesty[pallit] and _max_vaahto[pallit] < PESTY_VAAHTO:
			_huuda("pallit")
		else:
			for i in OSAT.size():
				if not _pesty[i] and _max_vaahto[i] < PESTY_VAAHTO:
					_huuda(OSAT[i].id, 0.8)
					break
	if _jouten > 8.0:
		_jouten = 0.0
		_huuda("odotus", 0.8)


func _indeksi(id: String) -> int:
	for i in OSAT.size():
		if OSAT[i].id == id:
			return i
	return -1


# --- Hahmo --------------------------------------------------------------------------------------------------------------

## Asento: seisoma suihkun alla tai sivussa (askel pehmeästi), käsi hankaa valittua kohtaa (IK), kuumassa nytkähdys ja
## kylmässä hytinä, ilme tuntuman mukaan.
func _asento(delta: float) -> void:
	var p := SIVUSSA.lerp(ALLA, _alla)
	var askel := sin(_alla * PI) * 0.03  # askeleen keinahdus
	var hytina := 0.0
	if _keho < 0.26:
		hytina = sin(_t * 55.0) * 0.006 * (0.26 - _keho) / 0.26 * 4.0
	var nytky := 0.0
	if _keho > 0.75:
		nytky = absf(sin(_t * 9.0)) * 0.03
	_piv.position = p + Vector3(hytina, askel + nytky, 0)
	var kumara: bool = _hankaa and _phase == "pesu" and OSAT[_valittu].id in ["jalat", "pallit"]
	var e := ETU_KUMARA if kumara else ETU
	_yaw = lerp_angle(_yaw, atan2(-e.x, -e.z), 1.0 - exp(-delta * 4.0))
	_piv.rotation.y = _yaw + sin(_t * 1.3) * 0.04
	if _ch.get("ilmeet") != null:
		var ilme := "neutraali"
		if _keho > 0.72:
			ilme = "tuska"
		elif _keho < 0.26:
			ilme = "kauhu" if _alla > 0.5 else "surullinen"
		elif _hankaa and OSAT[_valittu].id == "pallit":
			ilme = "epaluulo"
		elif _alla > 0.6 and absf(_keho - 0.5) < 0.12:
			ilme = "helpotus"
		_ch.ilmeet.aseta(ilme)
	_kadet()


## Kädet: hangatessa oikea käsi valittuun kohtaan pienellä pyörivällä liikkeellä (kainaloissa ja jaloissa vuorotellen kumpikin
## puoli, toinen käsi ylhäällä tai polvella), hiuksissa molemmat kädet päässä. Muuten kädet sivuilla (animaatio).
func _kadet() -> void:
	ik_kohteet.clear()
	if not _hankaa or _phase != "pesu":
		_ch.clear_ik_chain("arm_r")
		_ch.clear_ik_chain("arm_l")
		_ch.clear_overrides()
		return
	var o: Dictionary = OSAT[_valittu]
	var pyor := Vector3(cos(_hankaa_t * 13.0), sin(_hankaa_t * 13.0), 0) * 0.025
	var puoli := 1.0
	if o.pari:
		puoli = 1.0 if fmod(_hankaa_t, 2.4) < 1.2 else -1.0
	var luu: String = o.luu
	var off: Vector3 = o.o
	if puoli < 0.0:
		luu = luu.replace("_l", "_r")
		off.x = -off.x
	_ch.clear_overrides()
	if o.id == "jalat":  # kumarrus: selkä eteen (-Z), jotta käsi ylettää pohkeeseen
		_ch.set_override("spine_01", Vector3.RIGHT, -0.38)
		_ch.set_override("spine_02", Vector3.RIGHT, -0.25)
	elif o.id == "pallit":  # pieni etukumara: olkapää laskee, ja kyynärpää saa taipua (olkapään raja rinnan edessä alhaalla)
		_ch.set_override("spine_01", Vector3.RIGHT, -0.18)
		_ch.set_override("spine_02", Vector3.RIGHT, -0.1)
	var kohta: Vector3 = _ch.bone_position(luu) + off
	var s := -puoli  # kohdan puoli x:nä: vasen -X, oikea +X
	match o.id:
		"hiukset":
			_kasi("r", kohta + Vector3(0.1, -0.02, 0) + pyor, kohta + Vector3(0.45, -0.15, -0.1))
			_kasi("l", kohta + Vector3(-0.1, -0.02, 0) - pyor, kohta + Vector3(-0.45, -0.15, -0.1))
		"selka":
			# Oikea käsi selän taakse alhaalta: kyynärpää sivulle ja taakse.
			_kasi("r", kohta + Vector3(0.03, -0.06, 0.03) + pyor, kohta + Vector3(0.4, -0.2, 0.3))
			_ch.clear_ik_chain("arm_l")
		"kainalot":
			# Vastakkainen käsi rinnan yli kainaloon, kainalon puolen käsi ylös pään päälle.
			var hankaava := "r" if s < 0.0 else "l"
			var ylos := "l" if s < 0.0 else "r"
			_kasi(hankaava, kohta + Vector3(s * 0.01, -0.03, -0.13) + pyor,
				kohta + Vector3(-s * 0.1, -0.4, -0.5))
			var paa: Vector3 = _ch.bone_position("Head")
			_kasi(ylos, paa + Vector3(s * 0.04, 0.2, 0.02),
				paa + Vector3(s * 0.5, 0.0, 0.0))
		"pallit":
			# Ranne haaran edessä, sormet alas pallien alle.
			# Vasen käsi (oikean käden Idle-asennosta IK jää vajaaksi): kyynärpää ulos sivulle, olkavarsi alas ja ulos ja
			# kyynärvarsi sisään. Suora käsi rinnan edestä haaraan ylittäisi olkapään rajan.
			_kasi("l", kohta + Vector3(-0.08, 0.08, 0.02) + pyor * 0.6, kohta + Vector3(-0.55, 0.2, 0.17))
			_ch.clear_ik_chain("arm_r")
		"jalat":
			var hankaava := "l" if s < 0.0 else "r"
			_kasi(hankaava, kohta + Vector3(s * 0.03, 0.14 if s < 0.0 else 0.24, -0.09) + pyor,
				kohta + Vector3(s * 0.4, 0.5, -0.2))
			_ch.clear_ik_chain("arm_" + ("r" if hankaava == "l" else "l"))


## Käsi kohteeseen IK:lla (hahmon avaruus) ja kohde talteen testin mittausta varten.
var ik_kohteet := {}
func _kasi(lr: String, kohde: Vector3, pole: Vector3) -> void:
	_ch.set_ik("arm_" + lr, "upperarm_" + lr, "lowerarm_" + lr, "hand_" + lr, kohde, pole)
	ik_kohteet[lr] = kohde


# --- Loppu --------------------------------------------------------------------------------------------------------------

func _lopetus() -> void:
	if _phase == "loppu":
		return
	_vaihe("loppu")
	_keys.set_text("")
	_hankaa = false
	_kadet()
	_virta.emitting = false
	_roiske.emitting = false
	_valuva.emitting = false
	_kuplat.emitting = false
	if _aani != null:
		_aani.stop()
	Sfx.play("hana_kiinni", -4.0)
	var pallit := _indeksi("pallit")
	if _pesty.count(true) == OSAT.size():
		_huuda("hyva", 1.0, true)
	elif not _pesty[pallit] and _peli_t > 3.0:
		_huuda("pallit_jai", 1.0, true)


func _loppu(delta: float) -> void:
	_asento(delta)
	_alla += (1.0 - _alla) * (1.0 - exp(-delta * 3.0))
	for i in OSAT.size():  # viimeiset vaahdot valuvat pois
		_vaahto[i] = maxf(_vaahto[i] - delta * 0.8, 0.0)
		for n: Node3D in _vaahdot[i]:
			n.visible = _vaahto[i] > 0.02
			n.scale = Vector3.ONE * lerpf(0.35, 1.15, _vaahto[i])
	if _t > 1.6:
		_fade.color.a = clampf((_t - 1.6) / 0.4, 0.0, 1.0)
	if _t > 2.1:
		_valmis()


func tulos() -> Dictionary:
	var osat := {}
	for i in OSAT.size():
		osat[OSAT[i].id] = _pesty[i]
	return {"done": _done or _pesty.count(true) > 0, "pesty": _pesty.count(true), "kaikki": _pesty.count(true) == OSAT.size(),
		"osat": osat, "pallit": _pesty[_indeksi("pallit")], "poltto": _poltto, "vilu": _vilu, "lammin_loppui": _varaaja <= 0.0,
		"puhtaus": float(_pesty.count(true)) / OSAT.size(), "aika": _peli_t}


func _valmis() -> void:
	if _ended:
		return
	_ended = true
	for n: Node3D in _naytetyt:
		if is_instance_valid(n):
			n.visible = false
	_naytetyt.clear()
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	var r := tulos()
	if r.done:
		Sfx.palaute("onnistuminen" if r.kaikki else "virhe", -4.0)
	finished.emit(r)
	queue_free()
