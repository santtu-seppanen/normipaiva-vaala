extends Node3D
## Realistinen hahmo: Quaternius Universal Base Characters (CC0) + Universal Animation Library (CC0).
## Vaatteet väritetään shaderilla luuston painojen perusteella, hiukset liitetään samaan luustoon.
## Kasvot -Z-suuntaan. Animaatiota edistetään käsin, jotta luiden ohitukset (polkeminen, potku,
## kumara) voidaan lisätä animaation päälle samassa ruudussa.

const Taustarakennus := preload("res://scripts/taustarakennus.gd")
const MODELS := {
	"male": ["res://assets/characters/Superhero_Male_FullBody.gltf", "res://assets/characters/T_Superhero_Male_Light.png"],
	"female": ["res://assets/characters/Superhero_Female_FullBody.gltf", "res://assets/characters/T_Superhero_Female_Light.png"],
}
const ANIM_FILE := "res://assets/characters/UAL1_Standard.glb"
const HAIR_DIR := "res://assets/characters/hair/"
const SHADER := "res://shaders/character.gdshader"
const HAIR_SHADER := "res://shaders/hair.gdshader"
const REST_HEIGHT := 1.8
## Kengänpohjan alin piste mallin origon alapuolella (mallin mittakaavassa, mitattu paistetusta verkosta Pose.limb_points
## animaation alimmasta kohdasta). Malli nostetaan tämän verran, ettei jalkaterä uppoa maahan. "" = seisominen ja muut
## jaloilla tehtävät (Idle, Walk, Dance, Interact, Fixing_Kneeling); avain on animaation nimen alku. Istuessa, ajaessa ja
## uidessa ei nostoa: ne on sovitettu istuimeen ja veteen sellaisenaan (kiinteät paikat ja Pose.sit).
const SOLE := {
	"male": {"": 0.054, "Jog": 0.029, "Sprint": 0.025, "Crouch": 0.013, "Sitting": 0.0, "Driving": 0.0, "Swim": 0.0},
	"female": {"": 0.046, "Jog": 0.0096, "Sprint": 0.0086, "Crouch": 0.020, "Sitting": 0.0, "Driving": 0.0, "Swim": 0.0},
}
const DEFAULT_MUSCLE := -0.85  # pohjamalli on superhero: tavallisilla ihmisillä lihakset pienemmiksi
const Lukko := preload("res://scripts/lukko.gd")
const MeshBundle := preload("res://scripts/mesh_bundle.gd")
const Elastic := preload("res://scripts/elastic.gd")
const Shoes := preload("res://scripts/shoes.gd")
const Anatomia := preload("res://scripts/anatomia.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const MpfbParta := preload("res://scripts/mpfb_parta.gd")
const PentinAsu := preload("res://scripts/pentin_asu.gd")
const Otsatukka := preload("res://scripts/otsatukka.gd")
const MpfbKaulus := preload("res://scripts/mpfb_kaulus.gd")
const Toppatakki := preload("res://scripts/toppatakki.gd")
const KangasLepo := preload("res://scripts/kangas_lepo.gd")
const Mekko := preload("res://scripts/mekko.gd")
const Sandaali := preload("res://scripts/sandaali.gd")
const Asu := preload("res://scripts/asu.gd")
const Perusvaate := preload("res://scripts/perusvaate.gd")
const Niitit := preload("res://scripts/niitit.gd")
const Meikki := preload("res://scripts/meikki.gd")
const Varpaankynnet := preload("res://scripts/varpaankynnet.gd")
const Sukka := preload("res://scripts/sukka.gd")
const Nilkka := preload("res://scripts/nilkka.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Lapimenot := preload("res://scripts/lapimenot.gd")
const Liiketyyli := preload("res://scripts/liiketyyli.gd")
const Vanhuus := preload("res://scripts/vanhuus.gd")
const ClothFit := preload("res://scripts/cloth_fit.gd")
const Tupsut := preload("res://scripts/tupsut.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")
const Kampaus := preload("res://scripts/kampaus.gd")
const Heilunta := preload("res://scripts/heilunta.gd")
const Polviasento := preload("res://scripts/polviasento.gd")
const MPFB_HAIR_SHADER := "res://shaders/mpfb_hair.gdshader"
const MPFB_RIPSI_SHADER := "res://shaders/mpfb_ripset.gdshader"  # ripset ja kulmakarvat
const MPFB_CLOTH_SHADER := "res://shaders/mpfb_cloth.gdshader"
const MPFB_SKIN_SHADER := "res://shaders/mpfb_skin.gdshader"
const PAITA_MASKI := "res://assets/characters/mpfb/tex/paita_peitto.png"
const PAITA_PEITTO := 0.02  # m: olkapään iho sisään paidan alla (mpfb_skin.gdshader peitto_olka)
const PRESS_MAX := 6  # kontaktilaatikoita enintään (varjostimen press_xf0..5)

static var _lib: AnimationLibrary
static var _meshes := {}
static var _jig_geo := {}  # MPFB-tyyppi -> rintojen hyllyntäalue (_mpfb_bust_geo)
static var _jig_meshes := {}  # "tyyppi|verkko" -> heikko viittaus verkkoon, jossa on hyllyntäpainot (_mpfb_jiggle_mesh)

var skeleton: Skeleton3D
var anim: AnimationPlayer
var model: Node3D
var _mpfb_kind := ""
var _sole := {}  # SOLE tämän mallin taulukko
var _scale := 1.0
var body_mat: ShaderMaterial
var born_frame := 0  # setup-kutsun ruutu: paistaminen onnistuu vasta myöhemmin (Contact.profile)
var anat_mi: MeshInstance3D = null  # Anatomia-lisäverkko (kynnet ym.) tai null
var anat_on := false  # anatomiamoduulit käytössä (Anatomia.enabled: aikuismallit, look.anat = false ohittaa)
var profile_key := ""  # kontaktimallin välimuistiavain (malli, pituus, vartalo), Contact.profile
var body_mi: MeshInstance3D  # vartalon verkko (kontaktien painuma)
var body_shape := {}  # belly, bulk, bust (Elastic.sink)
var press_boxes: Array = []  # [[Transform3D verkko -> laatikko, puolikoko], ...] verkon avaruudessa (Elastic.press)
var hair_mats: Array = []  # hiusten ShaderMaterialit (hair.gdshader): samat painumalaatikot kuin vartalolla
var hair_mis: Array = []  # hiusverkot (meta "hair_press"; Pose.limb_points)
var kampaus := ""  # MPFB-tukan tyyli (kampaus.gd): lookin oma tai naisille valittu; "" = hiusmallin oma muoto
var shoe_type := "paljas"  # Shoes.TYPES-avain
var shoe_mi: MeshInstance3D  # kenkäverkko (meta "kenka"), null paljain jaloin
var shoe_sole := 0.0  # kengän pohja jalkapohjan alla (m, hahmon mittakaavassa; Pose.FOOT_H:n lisä)
var _shoe_lift := 0.0  # sama mallin mittakaavassa (_lift_sole)

var _overrides := {}  # luu -> [akseli hahmon avaruudessa, kulma]
var _ik := {}  # nimi -> [luu a, luu b, luu c, kohde, polvi/kyynärpää-suunta, loppuluun lisäkierto] (hahmon avaruudessa)
## Saranaketjut (tanssikeho.gd): IK kiertää ylemmän luun (reisi, olkavarsi) oman akselinsa ympäri niin, että polvi tai
## kyynärpää taipuu saranansa suuntaan (ei sivutaivutusta). Ilman tätä ylemmän luun kierto tulee animaatiosta (esim.
## epäsymmetrinen Idle), ja mutka polen tasossa on sille sivuttainen. Ketjun nimi -> paino 0..1 (true = 1): välipainolla
## kierto osittain (sulava siirtymä, esim. kaarmetanssi.gd selän taakse kurottaessa).
var ik_sarana := {}
var _open := {}  # "_l"/"_r" -> sormien suoristuksen paino 0..1 (set_open_hand)
var _thumb_flat := {}  # "_l"/"_r" -> true: peukalon kärki kämmenen tasoon (set_open_hand thumb_flat)
var _grip := {}  # "_l"/"_r" -> [{luu: Quaternion}, esineen akseli käden luun avaruudessa, pysty-paino, pysty-max] (Ote.hold)
## true: nivelrajat pois (Nivelet): raajat saavat olla miten vain, kun hahmo jää jonkin alle, putoaa tai menee
## muusiksi. Tavallisesti false: ohitukset, IK ja otteet rajataan ihmisen liikelaajuuksiin (docs/nivelet.md).
var vapaat_nivelet := false
var lapimenot := true  # kehon omat läpimenot korjataan (Lapimenot, docs/lapimenot.md)
var lapimeno_korjaukset := 0
var nivel_korjaukset := 0  # viimeisen asennon rajattujen luiden määrä (testit)
var _override_base := {}  # luu-indeksi -> animaation kierto ennen ohitusta (Nivelet.rajaa_kohti)
## Lantion (pelvis-luun) siirto hahmon avaruudessa animaation päälle (tanssikeho.gd: polvien jousto, painonsiirto,
## kyykky). Jalat pysyvät lattiassa vain, jos jalkaketjuilla on IK; muuten koko vartalo siirtyy jalkoineen.
var lantio_siirto := Vector3.ZERO
var _lantio_oli := false
## Liiketyyli (set_tyyli, docs/liiketyyli.md): hahmon tapa kävellä ja seistä, laskettuna animaation päälle ennen
## ohituksia ja IK:ta. Tyhjä = ei tyyliä (asento tulee suoraan animaatiosta).
var tyyli := {}
var _current := ""
var _sway_x := Vector3.ZERO  # hiusten heilahdus (maailma, m), jousi Elastic.spring_step
var _sway_v := Vector3.ZERO
var _sway_p := Vector3.ZERO  # hiusmassan keskipiste maailmassa edellisellä ruudulla
var _sway_pv := Vector3.ZERO
var _sway_valid := false
var _sway_zero := true  # hair_sway-uniformi on jo nolla
var _sway_local := Vector3.ZERO  # hiusmassan keskipiste Head-luun avaruudessa
var _head_bone := -1
var _jig := []  # hyllyntä (Elastic.JIGGLE): [osa, luu, piste luun avaruudessa, jousen arvot (Elastic.jiggle_params), x, v, edell. paikka, edell. nopeus, puoli (+1 vasen, -1 oikea, 0 yksi jousi)]
var _jig_valid := false
var _jig_zero := true  # jiggle_*-uniformit ovat jo nolla
var jig_mats: Array = []  # MPFB: vaatteiden materiaalit, jotka saavat samat jiggle_*-uniformit kuin iho (_set_jiggle)
var jig_u := {}  # osa -> viimeksi asetettu jiggle_*-uniformi (verkon = luurangon avaruus; tupsut.gd skin_point)
var jig_taso := Vector4(1.0, 0.0, 0.0, 0.0)  # taso rintojen välissä / JIG_SAUMA (verkon avaruus, _set_jiggle_taso)
var _jig_taso := []  # [luu, keskipiste ja vasemmalle osoittava normaali luun avaruudessa, luurangosta verkon avaruuteen]
var heilunta: RefCounted = null  # pitkän MPFB-tukan heilunta (heilunta.gd); null = lyhyt tukka tai vanha malli
var tupsut: Node3D = null  # nännilaput ja tupsut (tupsut.gd, look.tupsut), MPFB-naishahmot
var ilmeet: Node = null  # päähahmon kasvot (ilmeet.gd, look.kuka): ilmeet, räpytys ja puhuva suu; null muilla
var _top_mi: MeshInstance3D = null  # MPFB: näkyvä yläosa (set_top_visible)
var _hihat := false  # MPFB: yläosa on hihallinen paita, joka peittää olkapäät (_paita_peitto)


## look: model, shirt, pants, shoes, skin, hair (tiedoston nimi ilman päätettä tai ""), hair_color,
## beard (bool), parta (partatyyli, mpfb_parta.gd TYYLIT), stripes (bool), height (m), shine (0..1).
## Vartalo: belly (0..1 kaljamaha), bulk (-1..1 hoikka..tukeva), shoulders (-1..1 kapeat..leveät hartiat),
## muscle (-1..0 lihakset pienemmiksi; oletus DEFAULT_MUSCLE).
func setup(look: Dictionary) -> void:
	add_to_group(Ilmeet.RYHMA)  # puhekuplan lähimmän hahmon haku (ilmeet.gd etsi)
	heilunta = null  # uusi ulkonäkö (restyle): vanha tukka lähti mallin mukana
	if Mpfb.enabled(look):
		_setup_mpfb(look)
		Kampaus.pue(self, kampaus)  # ennen hattuja (Looks.make): hattu painaa muotoillun tukan alleen
		heilunta = Heilunta.liita(self)
		_kasvot(look)
		return
	if look.has("tupsut"):
		push_warning("look.tupsut: nännilaput ja tupsut vain MPFB-hahmoille (tupsut.gd, V-360)")
	var kind: String = look.get("model", "male")
	born_frame = Engine.get_process_frames()
	shoe_type = Shoes.type_for(look)
	anat_on = Anatomia.enabled(look)
	profile_key = "%s_%.3f_%.2f_%.2f_%.2f_%s_%d" % [kind, float(look.get("height", REST_HEIGHT)), float(look.get("belly", 0.0)),
		float(look.get("bulk", 0.0)), float(look.get("muscle", DEFAULT_MUSCLE)), shoe_type, 1 if anat_on else 0] + "_%.2f" % float(look.get("sag", 0.0))
	model = load(MODELS[kind][0]).instantiate()
	add_child(model)
	model.rotation.y = PI
	model.scale = Vector3.ONE * (float(look.get("height", REST_HEIGHT)) / REST_HEIGHT)
	_sole = SOLE[kind]
	_scale = model.scale.y
	model.position.y = float(_sole[""]) * _scale
	skeleton = model.get_node("Armature/Skeleton3D")

	var body: MeshInstance3D = null
	for mi in skeleton.get_children():
		if mi is MeshInstance3D and (body == null or mi.mesh.surface_get_array_len(0) > body.mesh.surface_get_array_len(0)):
			body = mi
	var src: StandardMaterial3D = body.mesh.surface_get_material(0)
	var body_src: Mesh = body.mesh  # vaatettamaton lähdeverkko (hiusten etäisyys kalloon)
	var shape := {"belly": float(look.get("belly", 0.0)), "bulk": float(look.get("bulk", 0.0)),
		"shoulders": float(look.get("shoulders", 0.0)), "muscle": float(look.get("muscle", DEFAULT_MUSCLE)),
		"curves": float(look.get("curves", 0.0)), "bust": float(look.get("bust", 0.0)), "sag": float(look.get("sag", 0.0)),
		"anat": 1.0 if anat_on else 0.0,  # anat: osa verkon avaimessa (välimuisti), ei muodon termi
		"anat_arch": 1.0 if anat_on and shoe_type == "paljas" else 0.0}  # jalkaholvi vain paljaalle jalalle: kengät rakennetaan alkuperäisestä jalkaverkosta (ei muodon termi)
	body_shape = shape
	body.mesh = _clothed_mesh(kind, body.mesh, body.skin, skeleton, bool(look.get("stripes", false)), shape)
	body_mat = ShaderMaterial.new()
	Taustarakennus.pida(body_mat)
	body_mat.shader = load(SHADER)
	body_mat.set_shader_parameter("albedo_tex", load(MODELS[kind][1]))
	body_mat.set_shader_parameter("normal_tex", src.normal_texture)
	body_mat.set_shader_parameter("rough_tex", src.roughness_texture)
	body_mat.set_shader_parameter("skin_tint", look.get("skin", Color(1.0, 0.95, 0.92)))
	body_mat.set_shader_parameter("shirt", look.get("shirt", Color(0.5, 0.5, 0.5)))
	body_mat.set_shader_parameter("pants", look.get("pants", Color(0.2, 0.25, 0.4)))
	body_mat.set_shader_parameter("shoes", look.get("shoes", Color(0.12, 0.1, 0.1)))
	body_mat.set_shader_parameter("fabric_shine", look.get("shine", 0.0))
	# Kaljamaha pehmentää superhero-lihakset kankaan alla.
	var mus := float(look.get("muscle", DEFAULT_MUSCLE))
	body_mat.set_shader_parameter("muscle_def", (1.0 - 0.8 * clampf(float(look.get("belly", 0.0)), 0.0, 1.0)) * (1.0 + 0.6 * mus))
	if kind != "female" and float(look.get("belly", 0.0)) > 0.0:
		# Paidan helma selässä suorana (taka 1,095, laskee mahan mukana 9 cm; vrt. mies Juntti belly 1 -> 1,005): verteksiluokka
		# (spine / pelvis + mahan pullistuma) portaili selän alaosassa (#T), ks. character.gdshader hem_back.
		body_mat.set_shader_parameter("hem_back", 1.095 - 0.09 * float(look.get("belly", 0.0)))
		# Etuhelma: sileä kaari y = a + k x^2 sovitettuna verkon omaan luokkarajaan (mahan muodon mukaan, belly/sag).
		var hf := _hem_front(body.mesh)
		body_mat.set_shader_parameter("hem_front", hf.x)
		body_mat.set_shader_parameter("hem_front_k", hf.y)
	for k in ["shorts_y", "crop_y", "sleeve_x", "tube_y", "denim", "bare_skin", "jeans", "belt_y", "belt_col", "net_shirt",
			"suspenders", "strap_col", "grime", "workwear", "flannel", "tattoo", "shirt_puff", "pants_puff", "string_bikini", "ski_suit", "vest_open", "chest_hair", "body_hair", "satin", "face_match"]:
		if look.has(k):
			body_mat.set_shader_parameter(k, look[k])
	if anat_on:
		body_mat.set_shader_parameter("anat_wrist_x", Anatomia.WRIST_X["female" if kind == "female" else "male"])
	# Nännit aikuisille (ei lapsille eikä nuorille: pituus alle 1,5 m tai look.nipples = false). Naisella rinnan
	# muotoillun kärjen kohdalla, miehellä rintalihaksen alareunassa.
	if bool(look.get("nipples", float(look.get("height", REST_HEIGHT)) >= 1.5)):
		var female := kind == "female"
		var fit := _nipple_fit(body.mesh, female)
		body_mat.set_shader_parameter("nipple_pos", fit[0])
		body_mat.set_shader_parameter("nipple_metric", fit[1])
		var nr := 0.017 if female else 0.011  # todellinen säde pinnalla (m)
		body_mat.set_shader_parameter("nipple_r", nr)
		body_mat.set_shader_parameter("nipple_h", 0.007 if female else 0.004)
		# Kohouma näkyy ohuen ja tiukan kankaan läpi: bikinit ja tuubitoppi; muu vaate peittää sen (look.nipple_cloth ohittaa).
		var thin := 1.0 if look.get("string_bikini", false) else (0.8 if look.has("tube_y") else 0.0)
		body_mat.set_shader_parameter("nipple_cloth", float(look.get("nipple_cloth", thin)))
		# Oikea kohouma: vartalon verkko on nännin kohdalla liian harva, joten nännin päälle tulee tiheä pintapala
		# samalla materiaalilla ja luustolla. Varjostin nostaa sen pisteet nupiksi (nipple_height).
		var patch := MeshInstance3D.new()
		patch.name = "Nannit"
		patch.mesh = _nipple_patch(body.mesh, fit[0], fit[1], nr, female)
		patch.skin = body.skin
		patch.transform = body.transform  # sama paikka luuston alla kuin vartalon verkolla
		patch.skeleton = body.skeleton  # luuston polku ei periydy: ilman tätä pala jäisi lepoasentoon
		patch.material_override = body_mat
		skeleton.add_child(patch)
	if look.has("stripe_color"):
		body_mat.set_shader_parameter("stripe_col", look.stripe_color)
	body_mat.set_shader_parameter("triple_stripe", bool(look.get("triple_stripe", false)))
	if look.has("tracksuit"):
		# Tuulipuku: kiiltävä nailon, 90-luvun vinot värikentät, vetoketju, väljä leikkaus.
		var ts: Dictionary = look.tracksuit
		body_mat.set_shader_parameter("tracksuit", true)
		body_mat.set_shader_parameter("panel_a", ts.get("a", Color(0.1, 0.65, 0.62)))
		body_mat.set_shader_parameter("panel_b", ts.get("b", Color(0.08, 0.08, 0.1)))
		body_mat.set_shader_parameter("shirt_puff", 0.034)
		body_mat.set_shader_parameter("pants_puff", 0.038)
	body.material_override = body_mat
	if anat_on:
		body_mat.set_shader_parameter("anat_head", Anatomia.Paa.frame(kind))  # osa C: pään kehys ja sukupuoli (huulet, poimut)
		body_mat.set_shader_parameter("anat_female", 1.0 if kind == "female" else 0.0)
	body_mi = body
	press_boxes.clear()
	# Uusi ulkonäkö (restyle) vapautti vanhan mallin: hiusverkot ja materiaalit, heilahdus ja hyllyntä rakennetaan alusta
	# (muuten _update_hair_sway kävi läpi vapautettuja hiusverkkoja ja haki niiltä "hair_cw"-metaa).
	hair_mats.clear()
	hair_mis.clear()
	_head_bone = -1
	_reset_sway()
	_sway_zero = true
	_jig.clear()
	_jig_taso.clear()
	_jig_valid = false
	_jig_zero = true
	jig_mats.clear()

	var hair_color: Color = look.get("hair_color", Color(0.25, 0.18, 0.12))
	for mi in skeleton.get_children():
		if mi is MeshInstance3D and mi.name == "Eyebrows":
			if anat_on:
				Anatomia.Paa.brows(mi, kind)  # osa C: ohuemmat kulmakarvat, sisäpää ylös (ennen sävytystä)
			_tint(mi, hair_color)
	var hair: String = look.get("hair", "Hair_SimpleParted")
	if hair != "":
		_attach_hair(HAIR_DIR + hair + ".gltf", hair_color, kind, body_src)
	if look.get("beard", false):
		_attach_hair(HAIR_DIR + "Hair_Beard.gltf", hair_color, kind, body_src)
	_attach_shoes(look, kind, body, shape)
	_attach_anatomia(look, kind, body, shape)

	# Matalilla laatutasoilla kaukaiset hahmot jäävät piirtämättä (Kajaanin keskustassa kymmeniä hahmoja, jokaisella oma luusto).
	var q: int = Settings.get_v("quality")
	if q <= 1:
		for gi in model.find_children("*", "GeometryInstance3D", true, false):
			(gi as GeometryInstance3D).visibility_range_end = [60.0, 90.0][q]
	anim = AnimationPlayer.new()
	model.add_child(anim)
	anim.add_animation_library("", _library())
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	play("Idle", 0.0)
	anim.seek(randf() * 2.0, true)


## MPFB/MakeHuman-hahmo (mpfb_rig.gd): valmis runko, paita, housut, kengät ja hiukset glb:ssä; tässä valitaan näkyvät osat
## ja sävytetään ne look-arvoilla. Kosketus- ja IK-koodi toimii samalla luustolla (luunimet kuten Quaterniuksella).
## Päähahmon kasvot: look.kuka on hahmon tunnus ("pelaaja", "santtu", "helena", ...), sama kuin repliikkien ääniryhmä.
## Kasvot seuraavat hahmoa kaikkialle, missä se luodaan tästä ulkonäöstä (myös restyle: Ilmeet huomaa uuden rungon).
## Muut hahmot eivät saa kasvoja: muotoavaimet ja suun verkko rakennetaan vain päähahmoille (docs/ilmeet.md).
func _kasvot(look: Dictionary) -> void:
	var kuka := String(look.get("kuka", ""))
	if kuka == "":
		return
	ilmeet = Ilmeet.liita(self)
	if ilmeet != null:
		ilmeet.kuka = kuka


func _setup_mpfb(look: Dictionary) -> void:
	var kind := Mpfb.kind_for(look)
	_mpfb_kind = kind
	# Uusi ulkonäkö (restyle): jouset ja voimakkuudet (bust) alusta, vanhan mallin vaatemateriaalit pois.
	_jig.clear()
	_jig_taso.clear()
	_jig_valid = false
	_jig_zero = true
	jig_mats.clear()
	jig_u.clear()
	tupsut = null  # vanha lähti vanhan mallin mukana (restyle)
	shoe_mi = null  # samoin: kengättömässä asussa (sauna) viite jäi poistettuun kenkään ja rakennus katkesi
	_gen_chains = []  # samoin: uudessa luurangossa ei ole vanhan lisäluita
	_override_base.clear()
	_top_mi = null
	_hihat = false
	born_frame = Engine.get_process_frames()
	anat_on = false
	shoe_type = String(look.get("shoe", "lenkkari"))
	if shoe_type == "paljas" and not look.get("barefoot", false):
		# Eksplisiittinen paljas jalka (bikiniasu): MPFB-kenkätaulukossa ei ole avainta, joten kengät pois,
		# paljaat jalkaterät (Feet) ja nilkan sävy kuten saunassa (V-232).
		look = look.duplicate()
		look["barefoot"] = true
	# Sandaali (V-232): paljaat jalkaterät ja niiden alle pohja, hihnat ja kantakuppi (sandaali.gd). MakeHumanin kengät ovat
	# umpikenkiä. Ilman Feet-lisäosaa lenkkarit kuten ennen.
	# SANDAALI_POIS=1 (ympäristö): vertailuajo ilman sandaaleja, lenkkarit kuten ennen.
	var sandaali: bool = (shoe_type == "sandaali" and not look.get("barefoot", false) and Mpfb.extras(kind).has("Feet")
		and OS.get_environment("SANDAALI_POIS") == "")
	if sandaali:
		look = look.duplicate()
		look["barefoot"] = true
	var height := float(look.get("height", REST_HEIGHT))
	profile_key = "mpfb_%s_%.3f_%s" % [kind, height, shoe_type]
	model = Mpfb.instantiate(kind)
	add_child(model)
	model.rotation.y = PI
	model.scale = Vector3.ONE * (height / float(Mpfb.HEIGHT[kind]))
	_scale = model.scale.y
	_sole = (Mpfb.SOLE[kind] as Dictionary).duplicate()
	if look.get("barefoot", false) and not sandaali:
		var pudotus: Dictionary = Mpfb.PALJAS_DROP[kind.left(1)]
		for liike: String in pudotus:
			_sole[liike] = float(_sole[liike]) - float(pudotus[liike])
	_sole.merge({"Sitting": 0.0, "Driving": 0.0, "Swim": 0.0})
	model.position.y = float(_sole[""]) * _scale
	skeleton = model.find_children("*", "Skeleton3D")[0]
	body_shape = {"belly": float(look.get("belly", 0.0)), "bulk": float(look.get("bulk", 0.0)),
		"shoulders": float(look.get("shoulders", 0.0)), "muscle": float(look.get("muscle", DEFAULT_MUSCLE)),
		"curves": float(look.get("curves", 0.0)), "bust": float(look.get("bust", 0.0)), "sag": float(look.get("sag", 0.0)),
		"anat": 0.0, "anat_arch": 0.0}
	body_mat = ShaderMaterial.new()  # varalla: _mpfb_skin vaihtaa ihon materiaaliin (hyllyntä). pose.gd lukee Quaterniuksen parametreja, joita MPFB-ihossa ei ole (null)
	Taustarakennus.pida(body_mat)
	var parts := Mpfb.meshes(skeleton)
	var hair_color: Color = look.get("hair_color", Color(0.25, 0.18, 0.12))
	var skin: Color = look.get("skin", Color(1.0, 0.95, 0.92))
	var bikini: bool = look.get("string_bikini", false)
	# Bikinit: naisilla oikeat bikinit (luo_hahmot.py make_bikini: kolmiokupit, olkaimet, matala alaosa), miehillä toppi ja alaosa.
	var bikini_parts := bikini and kind.begins_with("f_")
	var shirt_kind := String(look.get("mpfb_shirt", "bikini" if bikini_parts else "tube" if (bikini or look.has("tube_y")) else "long" if (look.has("tracksuit") or look.has("flannel") or look.has("toppa") or look.get("ski_suit", false)) else "short"))
	# Avonainen nahkaliivi (pelaajan nahkaliiviasu, Pentti): liivi leikataan rungon pinnasta (amatoori_asu.gd liivi), ei paitaa.
	var avoliivi: bool = look.get("vest_open", false) and not look.has("mpfb_shirt") and kind.begins_with("m_")
	if avoliivi:
		shirt_kind = "none"
	var pants_kind := String(look.get("mpfb_pants", "bikini" if bikini_parts else "brief" if bikini else "short" if look.has("shorts_y") else "long"))
	var hair_name: String = Mpfb.HAIR.get(String(look.get("hair", "Hair_SimpleParted")), "")
	if look.has("mpfb_hair"):
		hair_name = String(look.mpfb_hair)  # MPFB:n hiusmalli suoraan (long01, bob02, ...) tai "none": ei hiusverkkoa
	kampaus = Kampaus.valitse(look, kind)
	if kampaus != "":
		hair_name = Kampaus.malli(kampaus)  # kampaus (kampaus.gd) valitsee mallin ja muotoilee sen (setup)
	var shoe_n: int = -1 if look.get("barefoot", false) else Mpfb.SHOE.get(shoe_type, 5)  # barefoot: sauna, uinti
	# SOLE on mitattu lenkkarilla (shoes05): muun kengän ohuempi pohja laskee mallia (_lift_sole, V-299).
	_shoe_lift = -float(Mpfb.SHOE_DROP.get(shoe_n, 0.0))
	var vaatteet := {} if look.has("asu") else Perusvaate.malli(look, kind)  # perusvaatteiden mallit (perusvaate.gd)
	var fit_shirt_mi: MeshInstance3D = null
	var fit_pants_mi: MeshInstance3D = null
	var top_mi: MeshInstance3D = null  # näkyvä yläosa (hyllyntä)
	for nm: String in parts:
		var mi: MeshInstance3D = parts[nm]
		var show := true
		if nm.begins_with("short") or nm.begins_with("long") or nm.begins_with("bob") or nm.begins_with("ponytail") or nm.begins_with("braid") or nm.begins_with("afro"):
			show = nm == hair_name
			if show:
				if kampaus == "" and (nm.begins_with("short") or nm.begins_with("bob")):
					Otsatukka.sovita(mi, parts.get("eyebrow001"), nm.begins_with("bob"))  # kampaus.gd muotoilee omat mallinsa itse
				# Mummon permanentti (look.perm, perm_col): valkoinen hieman tummempana, muuten suortuvat palavat puhki auringossa.
				_mpfb_hair(mi, (look.get("perm", look.get("perm_col", hair_color)) as Color).darkened(0.12) if kampaus == "mummo" else hair_color)
				if kampaus == "" and String(look.get("kalju", "")) != "":
					Vanhuus.harvenna(mi, parts.get("eyebrow001"), parts.get("Body"), String(look.kalju))
		elif nm.begins_with("shoes"):
			show = nm == "shoes%02d" % shoe_n
			if show:
				_mpfb_tint(mi, look.get("shoes", Color(0.12, 0.1, 0.1)), 0.7)
				# Kengän suu on avoin kuori: sisäpinta piirretään, muuten suusta näkyy kengän läpi maahan (vaalea rengas nilkan ympärillä).
				(mi.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
				shoe_mi = mi
		elif nm.begins_with("Shirt_"):
			show = nm == "Shirt_" + shirt_kind and shirt_kind != "none"
			if show:
				_mpfb_cloth(mi, look.get("shirt", Color(0.5, 0.5, 0.5)), look)
				if vaatteet.has("paita") and shirt_kind in ["short", "long"]:
					Perusvaate.paita(mi, skeleton, look, vaatteet.paita)
				top_mi = mi
				if shirt_kind != "tube" and shirt_kind != "bikini":
					fit_shirt_mi = mi
		elif nm.begins_with("Pants_"):
			show = nm == "Pants_" + pants_kind and pants_kind != "none"
			if show:
				_mpfb_cloth(mi, (look.tracksuit.b if look.has("tracksuit") else look.get("pants", Color(0.2, 0.25, 0.4))), look)
				if pants_kind != "brief" and pants_kind != "bikini":
					fit_pants_mi = mi
		elif nm == "Body":
			body_mi = mi
			_mpfb_skin(mi, skin, look, kind)
		elif nm.begins_with("eyebrow"):
			_mpfb_hair(mi, look.get("kulmat", hair_color), MPFB_RIPSI_SHADER)  # kulmat: kulmakarvojen väri (vaalennettu tukka, tummat kulmat)
		elif nm.begins_with("eyelashes"):
			_mpfb_hair(mi, look.get("ripset", hair_color.darkened(0.5)), MPFB_RIPSI_SHADER)  # ripset: ripsiväri
		elif nm == "low-poly":
			var sm := ShaderMaterial.new()
			Taustarakennus.pida(sm)
			sm.shader = load("res://shaders/mpfb_silma.gdshader")
			sm.set_shader_parameter("tex", Mpfb.texture_for(Mpfb.mesh_key(mi), _mpfb_kind))
			sm.set_shader_parameter("iiris", look.get("silmat", _iiris(hair_color, skin)))
			mi.material_override = sm
		mi.visible = show
	body_mi.set_meta("body", true)
	if avoliivi:
		# load eikä preload: amatoori_asu.gd lataa looks.gd:n, joka lataa tämän.
		load("res://scripts/amatoori_asu.gd").liivi(self, look.get("shirt", Color(0.37, 0.205, 0.09)))
	var parta := MpfbParta.tyyli(look)
	if parta != "" and kind.begins_with("m_"):
		MpfbParta.lisaa(skeleton, body_mi, parts.get("low-poly"), kind, MpfbParta.vari(look, hair_color), parta)
	var pv: Dictionary = Perusvaate.PAIDAT.get(vaatteet.get("paita", ""), {})
	if top_mi != null and pv.has("aukko") and (shirt_kind == "long" or shirt_kind == "short"):
		MpfbKaulus.lisaa(skeleton, body_mi, kind, top_mi, Color(0, 0, 0, 0), pv.aukko, pv.get("pysty", 0.0))
	elif (look.get("kaulus", look.get("flannel", false)) or pv.get("kaulus", false)) and top_mi != null and (shirt_kind == "long" or shirt_kind == "short"):
		MpfbKaulus.lisaa(skeleton, body_mi, kind, top_mi, look.get("kaulus_raita", Color(0, 0, 0, 0)))
	# Paljas vartalo (sauna, uinti): jalkaterät ilman kenkiä (barefoot) ja sukuelimet ilman housuja (mpfb_pants "none"):
	# miehillä perusverkon apugeometria, naisilla rungon pinnasta muotoiltu häpy (luo_hahmot.py make_vulva). Lisäosat samalla luurangolla (Mpfb.extras), iho samalla tekstuurilla ja sävyllä kuin runko.
	var lisa := Mpfb.extras(kind)
	if lisa.has("Feet") and shoe_mi != null and (pants_kind != "long" or look.has("asu")):
		Nilkka.liita(skeleton, lisa.Feet, body_mi.material_override)  # paljas sääri jatkuu sukan sisään
	for nm: String in ["Feet", "Genitals"]:
		# look.genitals = false: ei sukuelimiä ilman housujakaan (amatoori_asu.gd: stringin pussi on oma muotonsa).
		if not lisa.has(nm) or (nm == "Feet" and not look.get("barefoot", false)) or (nm == "Genitals" and (pants_kind != "none" or not look.get("genitals", true))):
			continue
		var e: Array = lisa[nm]
		var emi := MeshInstance3D.new()
		emi.name = nm
		emi.mesh = e[0]
		emi.skin = e[1]
		emi.transform = e[2]
		if nm == "Genitals":
			_gen_chains = []  # miehillä roikkuvat luuketjut (mpfb_rig.gd _genitals_drape)
			for cd: Dictionary in emi.mesh.get_meta("gen_chains", []):
				var gi := Mpfb.add_genital_chain(skeleton, emi.skin, cd.names)
				if gi.size() >= 2:
					var penis := String(cd.names[0]).begins_with(Mpfb.GEN_BONE + "p")
					_gen_chains.append({"bones": gi, "rad": cd.rad, "seg": cd.seg, "stiff": cd.stiff, "dir": cd.dir,
						"front": cd.front, "p": PackedVector3Array(), "prev": PackedVector3Array(), "root": Vector3.INF,
						"back": GEN_BACK_P if penis else GEN_BACK})
		skeleton.add_child(emi)
		emi.skeleton = emi.get_path_to(skeleton)
		if nm == "Feet" and look.has("sukat"):
			# Sukkasillaan (tuppi_game.gd rasy_look): sukan verkko jalkaterästä (sukka.gd).
			Sukka.liita(emi, look.sukat, look.get("sukka_raidat", Color(0, 0, 0, 0)))
			continue
		if nm == "Feet" or kind.begins_with("f_"):
			# Sama verkko ja UV kuin rungolla (jalkaterät, naisen häpy: rungon pinnasta muotoiltu): sama materiaali.
			emi.material_override = body_mi.material_override
			if nm == "Feet":  # lakka: look.nails tai meikin kynsiväri, muuten luonnonkynnet (V-562)
				var kynnet: Color = (look.get("meikki", {}) as Dictionary).get("kynnet", Color(0, 0, 0, 0))
				Varpaankynnet.liita(emi, skin, look.get("nails", kynnet))
			if nm == "Feet" and sandaali:
				shoe_mi = Sandaali.liita(self, emi, parts.get("shoes05"), look.get("shoes", Color(0.95, 0.93, 0.88)))
				if shoe_mi != null:
					_shoe_lift = float(shoe_mi.mesh.get_meta("nosto", 0.0))  # pohja on paksumpi kuin jalan ja maan väli
			continue
		# Sukuelinten iho hieman rungon ihoa tummempi ja punertavampi (apugeometrialla ei ole omaa ihotekstuuria).
		var d := StandardMaterial3D.new()
		Taustarakennus.pida(d)
		d.albedo_color = (skin * Color(0.78, 0.6, 0.55)).lerp(Color(0.62, 0.4, 0.36), 0.25)
		d.roughness = 0.62
		emi.material_override = d
	# Paidan helma (cloth_fit.gd): roikkuu housujen päällä. look.tuck = paita housuissa: vain silloin housut vedetään
	# paidan helman päälle.
	# Takki ei mene housuihin: verkkatakki, haalari, avoliivi ja takin helma ohittavat avaimen.
	var tuck: bool = look.get("tuck", look.get("suspenders", false)) and fit_shirt_mi != null and fit_pants_mi != null
	for jk in ["tracksuit", "ski_suit", "vest_open", "coat_hem", "toppa"]:
		var jv: Variant = look.get(jk)
		if jv != null and not (jv is bool and jv == false):  # avain arvolla false ei ole takki
			tuck = false
	if tuck:
		ClothFit.pants_over(fit_pants_mi, skeleton, fit_shirt_mi)
		ClothFit.shirt_tucked(fit_shirt_mi, fit_pants_mi)
	elif fit_shirt_mi != null:
		ClothFit.shirt(fit_shirt_mi, skeleton, float(look.get("fit_shirt", 1.0)), fit_pants_mi,
			Perusvaate.kavennus(vaatteet.get("paita", ""), kind))
	if look.has("toppa") and fit_shirt_mi != null and shirt_kind == "long":
		Toppatakki.muotoile(fit_shirt_mi, skeleton, body_mi, look)
		if vaatteet.get("paita", "") == "toppa":
			Toppatakki.kaulus(skeleton, body_mi, fit_shirt_mi, look)
	if look.has("huivi") and fit_shirt_mi != null:
		Toppatakki.huivi(skeleton, body_mi, fit_shirt_mi, look.huivi)
	if look.has("kintaat"):
		Toppatakki.kintaat(skeleton, body_mi, look.kintaat)
	# Hyllyntä (V-307): naisilla rintojen painot (CUSTOM1) runkoon ja tiukkaan yläosaan (bikinit, tuubi: rungon pinnan kopio
	# 6–8 mm irti), jonka materiaali saa samat jiggle_*-uniformit kuin iho (_set_jiggle). Väljän paidan kanssa ei hyllyntää:
	# paita on 17 mm irti, painot eroavat rinnan reunoilla ja rinta voisi työntyä läpi.
	if kind.begins_with("f_") and (top_mi == null or shirt_kind == "bikini" or shirt_kind == "tube"):
		var bg := _mpfb_bust_geo(kind, body_mi)
		if not bg.is_empty():
			_mpfb_jiggle_mesh(body_mi, bg)
			if top_mi != null:
				_mpfb_jiggle_mesh(top_mi, bg)
				jig_mats.append(top_mi.material_override)
	_top_mi = top_mi
	_hihat = top_mi != null and shirt_kind in ["short", "long"] and String(look.get("asu", "")) != "hevari"  # hevarin paita on hihaton
	_paita_peitto()
	# Suorat lahkeet kengän päälle ja varrelliset jalkineet (perusvaate.gd). Asuilla on omat housunsa (asu.gd).
	if not look.has("asu"):
		Perusvaate.jalat(self, fit_pants_mi, shoe_mi, look)
		Perusvaate.housut(self, fit_pants_mi, look, vaatteet.housut, tuck)
	# Raidat ja ruudut lepoasennosta (kangas_lepo.gd), muuten ne liukuvat kankaalla, kun raaja taipuu.
	if look.get("stripes", false) or look.get("flannel", false) or not pv.is_empty():
		if top_mi != null and top_mi.material_override is ShaderMaterial:
			KangasLepo.lisaa(top_mi, skeleton, true)
		if fit_pants_mi != null and look.get("stripes", false):
			KangasLepo.lisaa(fit_pants_mi, skeleton, false)
	if look.get("suspenders", false) and tuck and not look.has("asu"):
		Perusvaate.Henkselit.lisaa(self, fit_shirt_mi, fit_pants_mi, look.get("strap_col", Perusvaate.HENKSELIT))
	# Asu (look "asu": "<nimi>", asu.gd ASUT): paita ja housut omalla varjostimellaan (bändipaita ja revityt farkut, neuletoppi
	# ja farkkushortsit). Niitit (niitit.gd): vyö housujen päälle, rannekkeet ja kaulapanta. Meikki (meikki.gd): huulet,
	# luomet ja kynnet ihon varjostimessa.
	if look.get("asu", "") == "pentti":
		PentinAsu.pue(self, fit_pants_mi, shoe_mi, look)
	if look.has("asu"):
		var vanha: Material = top_mi.material_override if top_mi != null else null
		Asu.pue(self, top_mi, fit_pants_mi, look)
		if top_mi != null and top_mi.material_override != vanha and jig_mats.has(vanha):
			jig_mats[jig_mats.find(vanha)] = top_mi.material_override  # hyllyntä uudelle materiaalille (samat uniformit)
	if look.get("niitit", false):
		Niitit.liita(self, fit_pants_mi)
	var meikki: Dictionary = look.get("meikki", {})
	if look.has("nails") and not meikki.has("kynnet"):  # sama lakka sormiin kuin varpaisiin
		meikki = meikki.merged({"kynnet": look.nails})
	if not meikki.is_empty():
		var kulma_mi: MeshInstance3D = null
		for pn: String in parts:
			if pn.begins_with("eyebrow"):
				kulma_mi = parts[pn]
		Meikki.liita(self, meikki, parts.get("low-poly"), kulma_mi)
	# Nännilaput ja tupsut (tupsut.gd, docs/tupsut.md): rungon hyllyntäkopion päälle, samat luut ja hyllyntä.
	var tv: Variant = look.get("tupsut", false)
	if kind.begins_with("f_") and tv != null and not (tv is bool and tv == false):
		var tp: Node3D = Tupsut.new()
		if tp.setup(self, look, top_mi):
			tupsut = tp
		else:
			push_warning("tupsut: lappuja ei voitu rakentaa (%s)" % kind)
			if tp.get_parent() != null:
				tp.get_parent().remove_child(tp)
			tp.free()
	var q: int = Settings.get_v("quality")
	if q <= 1:
		for gi in model.find_children("*", "GeometryInstance3D", true, false):
			(gi as GeometryInstance3D).visibility_range_end = [60.0, 90.0][q]
	anim = AnimationPlayer.new()
	model.add_child(anim)
	anim.add_animation_library("", Mpfb.library(kind, model, skeleton, _library()))
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	play("Idle", 0.0)
	anim.seek(randf() * 2.0, true)


## Yläosa päälle tai pois (Titty Twisterin show, kaarmetanssi.gd): MPFB-hahmolla näkyvä yläosa (_top_mi) ja tupsut
## (helmet ja tupsut esiin riisuttuna). Sisältövarmistin: yläosaa ei riisuta, jos hahmolla ei ole näkyviä nännilappuja
## (look.tupsut); palauttaa false, kun pyyntö hylättiin.
func set_top_visible(on: bool) -> bool:
	if _top_mi == null:
		return on
	if not on and (tupsut == null or tupsut.geo.is_empty()):
		push_warning("set_top_visible(false): hahmolla ei ole nännilappuja (look.tupsut), yläosa jää päälle")
		return false
	if not on:
		tupsut.set_revealed(true)
		if not tupsut.pasty_visible() and is_visible_in_tree():
			tupsut.set_revealed(false)
			push_warning("set_top_visible(false): nännilappu ei näy, yläosa jää päälle")
			return false
	_top_mi.visible = on
	_paita_peitto()
	if tupsut != null:
		tupsut.set_revealed(not on)
	return true


## Olkapään iho vedetään sisään vain, kun päällä on näkyvä paita, jossa on hihat (mpfb_skin.gdshader peitto_olka).
func _paita_peitto() -> void:
	if body_mat == null or body_mat.shader == null or body_mat.shader.resource_path != MPFB_SKIN_SHADER:
		return
	var paita: bool = _hihat and _top_mi != null and _top_mi.visible
	body_mat.set_shader_parameter("paita_maski", load(PAITA_MASKI) if paita else null)
	body_mat.set_shader_parameter("peitto_olka", PAITA_PEITTO if paita else 0.0)


func top_visible() -> bool:
	return _top_mi == null or _top_mi.visible


## Vartalon iho: tekstuuri ja sävy kuten _mpfb_tint ja maltillinen karvoitus (häpy, vana, harva rinta, sääret,
## kyynärvarret; naisilla vain häpykarvat; shaders/mpfb_skin.gdshader). Karvojen väri hiuksista tummennettuna tai
## look.body_hair. look.body_hair_amt ohittaa määrän (0 = ei karvoja).
func _mpfb_skin(mi: MeshInstance3D, color: Color, look: Dictionary, kind: String) -> void:
	var sm := ShaderMaterial.new()
	Taustarakennus.pida(sm)
	sm.shader = load(MPFB_SKIN_SHADER)
	# look.mpfb_iho: toisen tyypin ihotekstuuri (sama UV kaikilla; esim. f_bust-vartalo nuoremmalla f_sinikka-iholla).
	var iho := String(look.get("mpfb_iho", _mpfb_kind))
	sm.set_shader_parameter("albedo_tex", Mpfb.texture_for(Mpfb.mesh_key(mi), iho))
	sm.set_shader_parameter("pisamat", float(look.get("pisamat", 0.0)))  # painot CUSTOM2.b (_mpfb_jiggle_mesh, vain naisilla)
	sm.set_shader_parameter("tint", color)
	var amt := float(look.get("body_hair_amt", 1.0))  # aikuiset; naisilla maski antaa vain häpykarvat
	sm.set_shader_parameter("hair_amt", amt)
	sm.set_shader_parameter("hair_mask", Mpfb.hair_mask(kind, mi))  # myös naisen häpy (b), karvoista riippumatta
	if look.get("barefoot", false):
		sm.set_shader_parameter("tone_fix", Mpfb.foot_tone(kind, mi, iho))  # paljaat jalkaterät nilkan sävyyn
	if amt > 0.0:
		var hc: Color = look.get("body_hair", (look.get("hair_color", Color(0.25, 0.18, 0.12)) as Color).darkened(0.3))
		sm.set_shader_parameter("hair_color", hc)
	mi.material_override = sm
	body_mat = sm  # hyllyntä (_update_jiggle: jiggle_*) ja testien jiggle_debug (V-307)


## Ihon, silmien ja kenkien materiaali: jaettu tekstuuri kerrotaan värillä. rough >= 0 ohittaa karheuden.
func _mpfb_tint(mi: MeshInstance3D, color: Color, rough: float) -> void:
	var d := StandardMaterial3D.new()
	Taustarakennus.pida(d)
	d.albedo_texture = Mpfb.texture_for(Mpfb.mesh_key(mi), _mpfb_kind)
	d.albedo_color = color
	d.roughness = rough if rough >= 0.0 else 0.62
	mi.material_override = d


## Paita ja housut: umpinainen kangas (sävy look-värissä), kiilto look.shine mukaan, tuulipuvun raidat varjostimessa.
func _mpfb_cloth(mi: MeshInstance3D, color: Color, look: Dictionary) -> void:
	var sm := ShaderMaterial.new()
	Taustarakennus.pida(sm)
	sm.shader = load(MPFB_CLOTH_SHADER)
	sm.set_shader_parameter("color", color)
	sm.set_shader_parameter("rough", lerpf(0.88, 0.3, clampf(float(look.get("shine", 0.0)), 0.0, 1.0)))
	if look.get("stripes", false) and look.has("stripe_color"):
		sm.set_shader_parameter("stripes", 1.0)
		sm.set_shader_parameter("stripe_color", look.stripe_color)
		sm.set_shader_parameter("triple", 1.0 if look.get("triple_stripe", false) else 0.0)
	if look.get("flannel", false) and String(mi.name).contains("Shirt_"):
		sm.set_shader_parameter("flannel", 1.0)
	mi.material_override = sm


## Hiukset ja kulmat: tekstuurin kirkkaus antaa suortuvat, väri tulee look-arvosta (vaalea ei jää tummaksi).
## Iiriksen väri, kun ulkonäössä ei ole avainta "silmat": MPFB:n silmätekstuurin iiris on tummanpunainen (48, 0, 0).
## Tummalla iholla ja noin joka toisella tummatukkaisella ruskea, muilla sininen, harmaa tai vihertävä. Väri lasketaan
## hiusten ja ihon väristä, joten samalla hahmolla se on aina sama vaatteista riippumatta.
static func _iiris(tukka: Color, iho: Color) -> Color:
	const VAALEAT := [Color(0.22, 0.32, 0.42), Color(0.24, 0.29, 0.33), Color(0.27, 0.3, 0.31), Color(0.25, 0.29, 0.22)]
	const RUSKEA := Color(0.26, 0.15, 0.08)
	var h := hash("%s %s" % [tukka.to_html(false), iho.to_html(false)])
	if iho.get_luminance() < 0.6 or (tukka.v < 0.3 and h % 2 == 0):
		return RUSKEA
	return VAALEAT[(h / 2) % VAALEAT.size()]


func _mpfb_hair(mi: MeshInstance3D, color: Color, varjostin := MPFB_HAIR_SHADER) -> void:
	var sm := ShaderMaterial.new()
	Taustarakennus.pida(sm)
	sm.shader = load(varjostin)
	sm.set_shader_parameter("tex", Mpfb.texture_for(Mpfb.mesh_key(mi), _mpfb_kind))
	sm.set_shader_parameter("color", color)
	mi.material_override = sm


## Rintojen hyllyntäalue MPFB-rungolle (lepoasento, rungon verkon avaruus, kasvot +Z, metrit): kärki = etummainen piste
## nännien korkeudella (Mpfb.hair_landmarks), keskikohta cx = etupinnan pisteiden (2 cm kärjestä) |x|:n keskiarvo, seinä =
## rintalastan yläosan etupinta 12 cm kärjen yläpuolella ja säde ulkoneman (kärki - seinä) mukaan. Mitattu glb:istä
## 2026-12-20: f_norm kärki z 0,164, seinä 0,102, säde 7,9 cm; f_bust 8,6 cm. 2026-12-22:
## f_strippari (malli B) kärki z 0,208, seinä 0,095, säde 10,0 cm, cx 0,083 (paino keskiviivalla n. 0,5).
static func _mpfb_bust_geo(kind: String, body: MeshInstance3D) -> Dictionary:
	if Lukko.on(_jig_geo, kind):
		return Lukko.hae(_jig_geo, kind)
	var vs: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var nip: float = Mpfb.hair_landmarks(kind, body).nipple
	var tip := Vector3(0.0, nip, -INF)
	for v in vs:
		if absf(v.x) > 0.05 and absf(v.x) < 0.16 and absf(v.y - nip) < 0.06 and v.z > tip.z:
			tip = Vector3(absf(v.x), v.y, v.z)
	var g := {}
	if tip.z > -INF:
		var wall := tip.z - 0.06
		var top := -INF
		var sx := 0.0
		var n := 0
		for v in vs:
			if absf(v.x) < 0.015 and absf(v.y - tip.y - 0.12) < 0.015:
				top = maxf(top, v.z)
			if v.z > tip.z - 0.02 and absf(v.y - tip.y) < 0.03 and absf(v.x) > 0.02:
				sx += absf(v.x)
				n += 1
		if top > -INF:
			wall = top
		g = {"tip": tip, "cx": sx / n if n > 0 else tip.x, "wall": wall, "r": clampf(0.055 + 0.4 * (tip.z - wall), 0.06, 0.12)}
	Lukko.aseta(_jig_geo, kind, g)
	return g


## Rinnan hyllyntäpaino (0..1) MPFB-verkon pisteelle (rungon verkon avaruus): pyöreä alue rinnan keskikohdan ympärillä
## etutasossa (sivuille 0,85, alas 0,9 ja ylös 1,2 x säde; täysi 0,7:ään, nolla 1,25:stä), vain rintakehän seinän
## etupuolella (selkä, kyljet ja T-asennon käsivarret jäävät pois), yläreuna puoliksi kiinni rintakehässä kuten
## Elastic.jiggle_weights. Vain paikasta: saumojen kaksoispisteet, nännipinta ja tiukka yläosa saavat lähes saman painon.
static func _mpfb_bust_w(p: Vector3, g: Dictionary) -> float:
	var tip: Vector3 = g.tip
	var r: float = g.r
	var dy := p.y - (tip.y + 0.01)
	var q := Vector2((absf(p.x) - float(g.cx)) / (r * 0.85), dy / (r * (1.2 if dy > 0.0 else 0.9)))
	var w := 1.0 - smoothstep(0.7, 1.25, q.length())
	w *= smoothstep(float(g.wall) - 0.08, float(g.wall) - 0.02, p.z)
	return w * lerpf(1.0, 0.5, smoothstep(tip.y, tip.y + r, p.y))


## MPFB-verkko hyllyntäpainoineen: kopio, jossa CUSTOM1 = (rinta, 0, 0, 0) kuten Quaterniuksen rungossa (r rinta, g vatsa,
## b pakara; MPFB:llä vatsa ja pakara puuttuvat, V-307). Kaikki pinnat (runko, nännit, huulet, kynnet, korvat) samalla
## kentällä, LOD-tasot lähteestä (_source_lods). Kopio jaetaan saman tyypin ja verkon hahmoille (heikko välimuisti).
func _mpfb_jiggle_mesh(mi: MeshInstance3D, g: Dictionary) -> void:
	var src := mi.mesh as ArrayMesh
	if src == null:
		return
	var key := "%s|%s" % [_mpfb_kind, ClothFit._id(src)]
	var out: ArrayMesh = Lukko.hae_heikko(_jig_meshes, key)
	if out == null:
		var to_body := body_mi.transform.affine_inverse() * mi.transform
		# Rungolle myös CUSTOM2.r = vaatteen alle jäävän vartalon paino (Mekko.peitto_w): mekon alla iho vedetään sisään
		# (mpfb_skin.gdshader peitto; ilman mekkoa uniformi on 0 eikä paino vaikuta).
		var rj: Dictionary = Mekko.rajat(skeleton, body_mi, g) if mi == body_mi else {}
		var pm: Dictionary = _mpfb_pisama_maamerkit(src) if mi == body_mi else {}
		out = ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var jig := PackedByteArray()
			jig.resize(vs.size() * 4)  # g, b, a = 0
			var peitto := PackedFloat32Array()  # liukulukuina: OpenGL-piirto lukee tavukanavasta vain r:n
			if not rj.is_empty():
				peitto.resize(vs.size() * 4)
			for v in vs.size():
				jig[v * 4] = roundi(_mpfb_bust_w(to_body * vs[v], g) * 255.0)
				if not rj.is_empty():
					peitto[v * 4] = maxf(Mekko.peitto_w(vs[v].y, rj), Mekko.peitto_reisi(vs[v], rj))
					peitto[v * 4 + 1] = Mekko.peitto_tiukka(vs[v].y, rj)  # testin vuototarkistus
					if s == 0 and not pm.is_empty():  # pisamat vain ihopinnalla (ei huulet, nännit, korvat, kynnet)
						var pw := _mpfb_pisama_w(vs[v], ns[v], pm)
						peitto[v * 4 + 2] = pw.x
						peitto[v * 4 + 3] = pw.y
			for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
				arr[c] = null
			if not rj.is_empty():
				arr[Mesh.ARRAY_CUSTOM2] = peitto
			arr[Mesh.ARRAY_CUSTOM1] = jig
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], _source_lods("mpfb|" + key, src, s, vs.size()),
				(src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
				| (0 if rj.is_empty() else Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
			out.surface_set_material(s, src.surface_get_material(s))
		out.shadow_mesh = src.shadow_mesh
		out.set_meta("fit_id", key)
		Lukko.aseta_heikko(_jig_meshes, key, out)
	mi.mesh = out


## Pisamien maamerkit rungon verkon avaruudessa (+Z eteen): nenänpää = pään etummaisin piste keskiviivalla, d = päälaki -
## nenänpää (kasvojen mittakaava, n. 15 cm) ja kaulan tyven korkeus.
func _mpfb_pisama_maamerkit(src: ArrayMesh) -> Dictionary:
	var hb := skeleton.find_bone("Head")
	var nb := skeleton.find_bone("neck_01")
	if hb < 0 or nb < 0:
		return {}
	var to_mesh := body_mi.transform.affine_inverse()
	var head_y: float = (to_mesh * skeleton.get_bone_global_rest(hb).origin).y
	var crown := -INF
	var nose := Vector3(0.0, 0.0, -INF)
	for v in (src.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		crown = maxf(crown, v.y)
		if v.y > head_y - 0.03 and absf(v.x) < 0.012 and v.z > nose.z:
			nose = v
	return {"nose": nose, "d": crown - nose.y, "neck_y": (to_mesh * skeleton.get_bone_global_rest(nb).origin).y}


## Pisamien paino pisteelle (x) ja alue (y: 0 kasvot, 1 vartalo). Kasvoissa nenänvarsi ja posket täydellä painolla, otsa
## kevyemmin; silmäkuopat, suu ja leuka jäävät ilman. Vartalolla hartiat, olkapäät ja rintakehän yläosa kevyesti
## (ylös tai eteen osoittavat pinnat, joihin aurinko osuu).
static func _mpfb_pisama_w(p: Vector3, n: Vector3, pm: Dictionary) -> Vector2:
	var nose: Vector3 = pm.nose
	var d: float = pm.d
	var neck_y: float = pm.neck_y
	if p.y > neck_y + 0.04:
		var ry := (p.y - nose.y) / d
		var ax := absf(p.x) / d
		var w := smoothstep(-0.13, -0.02, ry) * (1.0 - smoothstep(0.2, 0.29, ry)) * (1.0 - smoothstep(0.36, 0.5, ax))
		w = maxf(w, 0.8 * smoothstep(0.12, 0.2, ry) * (1.0 - smoothstep(0.34, 0.44, ry)) * (1.0 - smoothstep(0.05, 0.09, ax)))
		w = maxf(w, 0.4 * smoothstep(0.44, 0.52, ry) * (1.0 - smoothstep(0.7, 0.85, ry)) * (1.0 - smoothstep(0.3, 0.45, ax)))
		return Vector2(w * smoothstep(0.15, 0.6, n.z), 0.0)
	var b := smoothstep(neck_y - 0.17, neck_y - 0.09, p.y) * (1.0 - smoothstep(neck_y - 0.01, neck_y + 0.04, p.y))
	return Vector2(0.45 * b * smoothstep(0.1, 0.6, maxf(n.y, n.z * 0.8)) * (1.0 - smoothstep(0.22, 0.3, absf(p.x))), 1.0)


## Uusi ulkonäkö paikallaan (pelaajan asun vaihto, looks.gd restyle_player): malli vaihdetaan, mutta tämä solmu,
## sen lapset (kassit) ja luiden ohitukset ja IK-ketjut säilyvät, joten viittaukset hahmoon pysyvät voimassa.
## Luihin kiinnitetyt (attach) lähtevät mallin mukana; kutsuja lisää ne uudelleen.
func restyle(look: Dictionary) -> void:
	var cur := _current
	var spd := anim.speed_scale if anim != null else 1.0
	var pos := anim.current_animation_position if anim != null and anim.is_playing() else 0.0
	var layers := 0
	for mi in model.find_children("*", "VisualInstance3D", true, false):
		layers = (mi as VisualInstance3D).layers
		break
	remove_child(model)
	model.free()
	_current = ""
	setup(look)
	if layers != 0 and layers != 1:
		for mi in model.find_children("*", "VisualInstance3D", true, false):
			(mi as VisualInstance3D).layers = layers
	if cur != "":
		play(cur, 0.0, spd)
		anim.seek(pos, true)


func play(anim_name: String, blend := 0.2, speed := 1.0) -> void:
	if _current == anim_name:
		anim.speed_scale = speed
		return
	_current = anim_name
	anim.speed_scale = speed
	anim.play(anim_name, blend)
	_lift_sole(anim_name)


## Sama animaatio alusta (esim. kirveen isku uudestaan).
func restart(anim_name: String, blend := 0.1, speed := 1.0) -> void:
	_current = anim_name
	anim.speed_scale = speed
	anim.play(anim_name, blend)
	anim.seek(0.0, true)
	_lift_sole(anim_name)


## Malli kengänpohjan verran ylös animaation mukaan (SOLE).
func _lift_sole(anim_name: String) -> void:
	var lift: float = _sole[""]
	var ryhma := ""
	for pre: String in _sole:
		if pre != "" and anim_name.begins_with(pre):
			lift = _sole[pre]
			ryhma = pre
	if lift > 0.0 and ryhma != "Sitting":
		lift += _shoe_lift  # kengänpohja (istuen, ajaessa ja uidessa kontakti nostaa jalan tukeen ft.sole:lla)
	model.position.y = lift * _scale


func current() -> String:
	return _current


func anim_length(anim_name: String) -> float:
	return anim.get_animation(anim_name).length


## Liiketyyli nimellä (Liiketyyli.TYYLIT) ja painolla 0..1 (osuus tyylin liikkeistä). "" = pois.
func set_tyyli(nimi: String, paino := 1.0) -> void:
	Liiketyyli.aseta(self, nimi, paino)


## Tyylin osat päälle tai pois (oletus molemmat päällä). Kohtaus, jonka seisontavaiheet ovat omaa koreografiaa animaation
## perusasennon päällä (kabinetti_show.gd), pitää vain kävelyn: seisonta muuttaisi asentoa, josta koreografia lähtee.
func set_tyyli_osat(kavely: bool, seisonta: bool) -> void:
	if not tyyli.is_empty():
		tyyli.kavely = kavely
		tyyli.seisonta = seisonta


## true, kun kohtaus ohjaa itse runkoa tai jalkoja (nollasta poikkeava ohitus lantiossa tai selässä, jalan IK-ketju):
## liiketyyli väistyy, jotta se ei muuta kohtauksen omaa koreografiaa. Kulmalla 0 asetettu ohitus ei ohjaa mitään
## (esim. Tanssiliike.lantio voimakkuudella 0 kävelyn aikana), joten tyyli pysyy päällä. Ohituksia ei poisteta
## tyylin takia: ne sovelletaan lisäysjärjestyksessä, ja poisto ja uusi lisäys vaihtaisi järjestyksen (pää ennen
## lantiota), mikä muuttaa kohtauksen asentoja.
func runko_ohjattu() -> bool:
	for bone: String in Liiketyyli.RUNKO:
		if _overrides.has(bone) and not is_zero_approx(float(_overrides[bone][1])):
			return true
	for chain in _ik:
		if str(_ik[chain][0]).begins_with("thigh"):
			return true
	return false


## Kiertää luuta hahmon omassa avaruudessa (esim. Vector3.RIGHT = eteen/taakse heilautus) animaation päälle.
func set_override(bone: String, axis: Vector3, angle: float) -> void:
	_overrides[bone] = [axis, angle]


func clear_overrides() -> void:
	_overrides.clear()
	_override_base.clear()


## Kaksiniveinen IK: ketju a -> b -> c (esim. reisi, sääri, jalkaterä) kurottaa c:n kohteeseen,
## taipuen pole-pisteen suuntaan. Kohde ja pole hahmon avaruudessa; päivitetään joka ruutu.
## twist: loppuluun (käsi, jalkaterä) lisäkierto hahmon avaruudessa ratkaisun jälkeen (esim. kämmen reiden suuntaan).
func set_ik(chain: String, a: String, b: String, c: String, target: Vector3, pole: Vector3, twist := Basis()) -> void:
	_ik[chain] = [a, b, c, target, pole, twist]


## Loppuluun (käsi, jalkaterä) asento suoraan hahmon avaruudessa painolla w (0 = IK:n tulos, 1 = orient), kun
## suhteellinen kierto (twist) vaihtelisi kyynärvarren asennon mukana. Kutsu set_ik:n jälkeen.
func set_ik_orient(chain: String, orient: Basis, w: float) -> void:
	if _ik.has(chain):
		var c: Array = _ik[chain]
		c.resize(8)
		c[6] = orient
		c[7] = w


## Ketjun paino (0 = animaatio sellaisenaan, 1 = IK): ketjun kolmen luun kierrot häivytetään animaation ja ratkaisun
## välillä, kun IK otetaan käyttöön tai päästetään irti liikkeen aikana (esim. marssista juoksuun). Kutsu set_ik:n ja
## set_ik_orient:n jälkeen joka ruutu; set_ik palauttaa painon ykköseksi.
func set_ik_weight(chain: String, w: float) -> void:
	if _ik.has(chain):
		var c: Array = _ik[chain]
		if c.size() < 9:
			c.resize(9)
		c[8] = clampf(w, 0.0, 1.0)


## Päähineen alle painettu tukka (looks.gd _tuck_hair) takaisin omaan muotoonsa, kun lakki on kädessä (vapaa), tai painetuksi,
## kun se on taas päässä. Verkko, jonka joku muu on sillä välin vaihtanut, jää rauhaan.
func tukka_vapaaksi(vapaa: bool) -> void:
	for mi in skeleton.get_children():
		if not mi is MeshInstance3D or not mi.has_meta("tukka_vapaa"):
			continue
		if vapaa and mi.mesh == mi.get_meta("tukka_painettu"):
			mi.mesh = mi.get_meta("tukka_vapaa")
		elif not vapaa and mi.mesh == mi.get_meta("tukka_vapaa"):
			mi.mesh = mi.get_meta("tukka_painettu")


## Avoin kämmen kontaktiin: sormien paikalliset kierrot animaatiosta kohti lepoasentoa (suorat sormet) painolla w,
## peukalo puolella painolla (lepoasennossa se sojottaisi kämmenpuolelle). Lr "_l"/"_r"; kutsu joka ruutu otteen ajan,
## clear_ik nollaa. Paikallinen kierto kohti lepoa, joten vasen ja oikea ovat peilikuvat ilman etumerkkejä.
## thumb_flat: peukalon kärki nostetaan kämmenen tasoon (ks. _flat_thumb), kun kämmen painaa vaatetta (tanssin selkäkäsi).
func set_open_hand(lr: String, w: float, thumb_flat := false) -> void:
	_open[lr] = clampf(w, 0.0, 1.0)
	if thumb_flat:
		_thumb_flat[lr] = true
	else:
		_thumb_flat.erase(lr)


## Sylinteriote (scripts/ote.gd): sormien paikalliset kierrot asetetaan joka ruutu animaation päälle. pysty (Ote.hold):
## {"up", "f", "n", "a": esineen akseli ja käden kehys käden luun avaruudessa, "w": paino 0..1, "kyynarpaa": saa
## koukistaa kyynärpäätä}; tyhjä = esine seuraa kättä sellaisenaan.
func set_grip(lr: String, rots: Dictionary, pysty := {}) -> void:
	# Sormien kierrot ovat paikallisia ja vakioita: nivelrajat kerran tässä, ei joka ruudulla (Nivelet).
	var r2 := {}
	for i: int in rots:
		r2[i] = rots[i] if vapaat_nivelet or Nivelet.pois else Nivelet.rajaa_kierto(self, i, rots[i])
	_grip[lr] = [r2, pysty]


## Otteessa olevan esineen tavoiteltu yläsuunta maailmassa (pysty-otteella; oletus ylös). Juominen: tölkin suu kohti
## suuta (esim. ylös kallistettuna kasvoja kohti). Vector3.ZERO palauttaa pystyn.
func set_grip_up(lr: String, world_up: Vector3) -> void:
	if not _grip.has(lr) or (_grip[lr][1] as Dictionary).is_empty():
		return
	var p: Dictionary = _grip[lr][1]
	if world_up.length() < 1e-4:
		p.erase("want")
	else:
		p["want"] = world_up.normalized()


func clear_grip(lr: String) -> void:
	_grip.erase(lr)


func has_grip(lr: String) -> bool:
	return _grip.has(lr)


func _apply_grip_fingers() -> void:
	for lr: String in _grip:
		var rots: Dictionary = _grip[lr][0]
		for bi: int in rots:
			skeleton.set_bone_pose_rotation(bi, rots[bi])


## Ihmisen nivelten liikeradat (astetta, animaation asennosta lähtien; vrt. AAOS:n normaalit liikelaajuudet: ranne
## koukistus 80, ojennus 70, värttinäluun puolelle 20, kyynärluun puolelle 30, kyynärvarsi kierto 80 + 80,
## kyynärpää koukistus 150). Hieman normaalia pienemmät, jotta asento näyttää luontevalta eikä ääriasennolta.
const WRIST_FLEX := 70.0
const WRIST_EXT := 60.0
const WRIST_RADIAL := 18.0
const WRIST_ULNAR := 28.0
const FOREARM_TWIST := 75.0
const ELBOW_MAX := 140.0
const ELBOW_ADD := 100.0  # kyynärpää koukistuu animaatiosta enintään näin paljon
const PYSTY_ELBOW_FROM := 12.0  # kyynärpää koukistuu vasta, kun ranne ja kyynärvarsi jättävät näin paljon kallistusta


## Pitää otteessa olevan esineen pystyssä ihmisen nivelten rajoissa: ensin kyynärvarren kierto (pronaatio/supinaatio:
## värttinäluu kiertyy kyynärluun ympäri, joten kierto tehdään kyynärvarren luuhun eikä ranteeseen, ja käsi kiertyy sen
## mukana), sitten ranteen koukistus/ojennus ja sivutaivutus. Jos esine jää yhä vinoon (roikkuva käsi: tölkki
## vaakatasossa, eikä ranne taivu niin), kyynärpää koukistuu eteen (juoma kädessä: kyynärpää koukussa, peukalo ylös)
## ja ranne tarkennetaan uudestaan. IK:n kättä (set_ik) ei siirretä: silloin vain ranne ja kyynärvarren kierto.
func _apply_grip_upright() -> void:
	for lr: String in _grip:
		var p: Dictionary = _grip[lr][1]
		if p.is_empty() or float(p.get("w", 0.0)) <= 0.0:
			continue
		var w: float = p.w
		var hi := skeleton.find_bone("hand" + lr)
		var li := skeleton.find_bone("lowerarm" + lr)
		var ui := skeleton.find_bone("upperarm" + lr)
		if hi < 0 or li < 0 or ui < 0:
			continue
		var to_sk := (global_transform * model.transform * skeleton.transform).basis.orthonormalized().inverse()
		var want := (to_sk * (p.get("want", Vector3.UP) as Vector3)).normalized()  # set_grip_up: esim. juodessa kallistettu
		# Ensin pelkkä ranne ja kyynärvarren kierto. Jos esine jää yli PYSTY_ELBOW_FROM vinoon, ne perutaan ja kyynärpää
		# koukistuu ensin (roikkuva käsi, peukalo eteen: 90° koukistus nostaa peukalon ylös), sitten ranne tarkentaa.
		var lq := skeleton.get_bone_pose_rotation(li)
		var hq := skeleton.get_bone_pose_rotation(hi)
		var tot := {"twist": 0.0, "flex": 0.0, "dev": 0.0}
		_upright_wrist(lr, p, want, w, tot)
		var ik_arm := false
		for chain in _ik:
			if _ik[chain][2] == "hand" + lr:
				ik_arm = true
		if not bool(p.get("kyynarpaa", true)) or ik_arm:
			continue
		var u0: Vector3 = (skeleton.get_bone_global_pose(hi).basis.orthonormalized() * (p.up as Vector3)).normalized()
		if rad_to_deg(u0.angle_to(want)) <= PYSTY_ELBOW_FROM:
			continue
		skeleton.set_bone_pose_rotation(li, lq)
		skeleton.set_bone_pose_rotation(hi, hq)
		# Kyynärpään koukistus eteen: akseli olkavarren ja vartalon etusuunnan ristitulo (sama kummallekin kädelle).
		var ug := skeleton.get_bone_global_pose(ui)
		var lg := skeleton.get_bone_global_pose(li)
		var hg := skeleton.get_bone_global_pose(hi)
		var upper := (lg.origin - ug.origin).normalized()
		var fore := (hg.origin - lg.origin).normalized()
		var front := (to_sk * (global_basis.orthonormalized() * Vector3(0, 0, -1))).normalized()
		var ax := upper.cross(front)
		if ax.length() > 0.1:
			ax = ax.normalized()
			var u: Vector3 = (hg.basis.orthonormalized() * (p.up as Vector3)).normalized()
			var bent := rad_to_deg(upper.angle_to(fore))
			var lim := deg_to_rad(clampf(ELBOW_MAX - bent, 0.0, ELBOW_ADD))
			var d := clampf(_best_angle(u, want, ax), 0.0, lim) * w
			_set_global_rot(li, Basis(ax, d) * lg.basis.orthonormalized())
		tot = {"twist": 0.0, "flex": 0.0, "dev": 0.0}
		_upright_wrist(lr, p, want, w, tot)


## Kulma akselin ax ympäri, jolla vektori u kääntyy lähimmäs vektoria want.
static func _best_angle(u: Vector3, want: Vector3, ax: Vector3) -> float:
	var up := u - ax * u.dot(ax)
	var wp := want - ax * want.dot(ax)
	if up.length() < 1e-4 or wp.length() < 1e-4:
		return 0.0
	return atan2(ax.dot(up.cross(wp)), up.dot(wp))


## Kyynärvarren kierto ja ranteen kaksi akselia, kukin rajoissaan (tot = tähän mennessä käytetyt kulmat, rad).
func _upright_wrist(lr: String, p: Dictionary, want: Vector3, w: float, tot: Dictionary) -> void:
	var hi := skeleton.find_bone("hand" + lr)
	var li := skeleton.find_bone("lowerarm" + lr)
	var steps := [["twist", -FOREARM_TWIST, FOREARM_TWIST], ["flex", -WRIST_EXT, WRIST_FLEX], ["dev", -WRIST_ULNAR, WRIST_RADIAL]]
	for st in steps:
		var hg := skeleton.get_bone_global_pose(hi)
		var hb := hg.basis.orthonormalized()
		var u: Vector3 = (hb * (p.up as Vector3)).normalized()
		var f: Vector3 = (hb * (p.f as Vector3)).normalized()
		var n: Vector3 = (hb * (p.n as Vector3)).normalized()
		var a: Vector3 = (hb * (p.a as Vector3)).normalized()
		var ax: Vector3
		match st[0]:
			"twist":
				ax = (hg.origin - skeleton.get_bone_global_pose(li).origin).normalized()  # kyynärvarren akseli
			"flex":
				ax = f.cross(n).normalized()  # + = sormet kohti kämmenen puolta
			_:
				ax = f.cross(a).normalized()  # + = peukalon (värttinäluun) puolelle
		var cur: float = tot[st[0]]
		var lo := deg_to_rad(st[1])
		var hi_l := deg_to_rad(st[2])
		var nxt := clampf(cur + _best_angle(u, want, ax) * w, lo, hi_l)
		var d := nxt - cur
		tot[st[0]] = nxt
		if absf(d) < 1e-5:
			continue
		if st[0] == "twist":
			var lg := skeleton.get_bone_global_pose(li)
			_set_global_rot(li, Basis(ax, d) * lg.basis.orthonormalized())
		else:
			_set_global_rot(hi, Basis(ax, d) * hb)


## Yksi IK-ketju pois (muut ja ote jäävät).
func clear_ik_chain(chain: String) -> void:
	_ik.erase(chain)
	ik_sarana.erase(chain)


var _nivelasento := {}  # nimi -> [luu a, luu b, luu c, [kierrot], siirto] (set_joint_pose)


## Raaja nivelkulmina: ketjun kolmen luun paikalliset kierrot suoraan (rots, Quaternion). Kun liike lasketaan nivelkulmissa
## avainasentojen välillä (pingis_pelaaja.gd), käsi kulkee luonnollista kaarta eikä välille osu asentoja, joista nivelraja
## heittäisi käden sivuun. siirto = pieni korjaus loppuluun paikkaan (hahmon avaruus), loppuluun suunta säilyy.
func set_joint_pose(chain: String, a: String, b: String, c: String, rots: Array, siirto := Vector3.ZERO) -> void:
	_nivelasento[chain] = [a, b, c, rots, siirto]


func clear_joint_pose(chain: String) -> void:
	_nivelasento.erase(chain)


func _apply_joint_poses() -> void:
	for chain: String in _nivelasento:
		var c: Array = _nivelasento[chain]
		var luut: Array = []
		for k in 3:
			var i := skeleton.find_bone(c[k])
			luut.append(i)
			skeleton.set_bone_pose_position(i, skeleton.get_bone_rest(i).origin)
			skeleton.set_bone_pose_scale(i, Vector3.ONE)
			skeleton.set_bone_pose_rotation(i, c[3][k])
		if (c[4] as Vector3).length() < 0.0005:
			continue
		var to_skel := (model.transform * skeleton.transform).affine_inverse()
		var kasi := skeleton.get_bone_global_pose(luut[2])
		ik_ratkaise(luut[0], luut[1], luut[2], kasi.origin + to_skel.basis * (c[4] as Vector3), skeleton.get_bone_global_pose(luut[1]).origin)
		_set_global_rot(luut[2], kasi.basis)


func clear_ik() -> void:
	_ik.clear()
	ik_sarana.clear()
	_open.clear()
	_thumb_flat.clear()
	remove_meta("kosketus_luut")  # PariOte.hand_to: tarkoituksellinen kämmenkosketus
	_reset_sway()
	_reset_jiggle()
	clear_contacts()


## Kontaktilaatikot painumaa varten: [[Transform3D maailmassa, puolikoko Vector3], ...] (enintään PRESS_MAX), laatikon
## paikallinen +Y on aktiivinen pinta, jota vasten pehmeät osat painuvat (Elastic, varjostin vertex()). Muunnetaan
## vartalon verkon avaruuteen kerran; ei ruutukohtaista työtä. Kutsu asennon valmistuttua (Pose.sit viimeisenä).
func set_contacts(world_boxes: Array) -> void:
	press_boxes.clear()
	if body_mi == null:
		return
	var inv := body_mi.global_transform.affine_inverse()
	for wb in world_boxes:
		if press_boxes.size() >= PRESS_MAX:
			break
		var xf: Transform3D = inv * (wb[0] as Transform3D)
		var sc := xf.basis.x.length()
		var local := Transform3D(xf.basis.orthonormalized(), xf.origin)
		press_boxes.append([local.affine_inverse(), (wb[1] as Vector3) * sc])
	_upload_contacts()


## Poistaa painumat (hahmo nousee tai vaihtaa asentoa): lepoverkko takaisin.
func clear_contacts() -> void:
	if press_boxes.is_empty():
		return
	press_boxes.clear()
	_upload_contacts()


func _upload_contacts() -> void:
	_upload_press(body_mat)
	var org := _head_center()
	for m in hair_mats:
		_upload_press(m)
		m.set_shader_parameter("press_origin", org)


## Pään keskus (kallon keskipiste) verkon avaruudessa nykyisessä asennossa: hiusten leviämisen keskus.
func _head_center() -> Vector3:
	var hi := skeleton.find_bone("Head")
	if hi < 0:
		return Vector3.ZERO
	var rest := skeleton.get_bone_global_rest(hi)
	return skeleton.get_bone_global_pose(hi) * (rest.affine_inverse() * (rest.origin + Vector3(0.0, 0.09, 0.0)))


func _upload_press(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("press_n", press_boxes.size())
	for i in press_boxes.size():
		mat.set_shader_parameter("press_xf%d" % i, Projection(press_boxes[i][0]))
		mat.set_shader_parameter("press_h%d" % i, press_boxes[i][1])


## Luun paikka tämän solmun avaruudessa.
func bone_position(bone: String) -> Vector3:
	var p := skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	return (model.transform * skeleton.transform * p)


## Luun nykyinen kierto lepoasennosta hahmon avaruudessa (esim. päänkallistus: kierrä sillä lepoasennon siirtymä).
func bone_delta(bone: String) -> Basis:
	var i := skeleton.find_bone(bone)
	var m := (model.transform * skeleton.transform).basis
	return m * (skeleton.get_bone_global_pose(i).basis * skeleton.get_bone_global_rest(i).basis.inverse()) * m.inverse()


## Kiinnittää solmun luuhun; offset hahmon avaruudessa lepoasennosta, pysyy pystyssä lepoasennossa.
func attach(bone: String, node: Node3D, offset: Vector3) -> BoneAttachment3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	skeleton.add_child(ba)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	var inv_model := (model.transform * skeleton.transform).affine_inverse()
	var target := rest.origin + (inv_model.basis * offset)
	if _mpfb_kind != "":
		target += Mpfb.attach_shift(skeleton, bone, _mpfb_kind)
	node.transform = Transform3D(rest.basis.inverse() * inv_model.basis, rest.basis.inverse() * (target - rest.origin))
	ba.add_child(node)
	return ba


## Kaukana tai piilossa olevat hahmot päivittyvät harvemmin (luuston animaatio ja IK ovat kalliita: Kajaanin keskustassa on
## kymmeniä hahmoja): kertynyt aika ajetaan kerralla, joten animaatio ei hidastu. Lähellä joka ruutu.
const LOD_STEPS := [[35.0, 1], [80.0, 2], [160.0, 4], [INF, 8]]
static var _cam_frame := -1
static var _cam_ruutu := 0  # näkymä, jonka kamerasta _cam_pos on: tarkan näyttämön hahmoilla (tarkka_nayttamo.gd) on eri kamera kuin maailman väellä
static var _cam_pos := Vector3.INF
var _pending := 0.0
var _phase := -1


func _lod_interval() -> int:
	var f := Engine.get_process_frames()
	var ruutu := get_viewport()
	if f != _cam_frame or ruutu.get_instance_id() != _cam_ruutu:
		_cam_frame = f
		_cam_ruutu = ruutu.get_instance_id()
		var cam := ruutu.get_camera_3d()
		_cam_pos = cam.global_position if cam != null else Vector3.INF
	if _cam_pos == Vector3.INF:
		return 1
	var d := global_position.distance_to(_cam_pos)
	for st in LOD_STEPS:
		if d < st[0]:
			return st[1]
	return 8


func _process(delta: float) -> void:
	if anim == null:
		return
	_pending += delta
	if not is_visible_in_tree():
		_pending = minf(_pending, 2.0)  # piilossa ei päivitetä; näkyviin tullessa animaatio jatkuu luontevasti
		_reset_jiggle()
		return
	var every := _lod_interval()
	if every > 1:
		if _phase < 0:
			_phase = get_instance_id() % 8
		if (Engine.get_process_frames() + _phase) % every != 0:
			return
	delta = _pending
	_pending = 0.0
	_update_pose(delta)


## Laskee asennon heti (lepo, animaatio, ohitukset ja IK), jotta paistettu verkko ja luiden paikat ovat ajan tasalla
## ilman ruudun odotusta (Contact.resolve, Pose.sit).
func refresh_pose() -> void:
	if anim != null:
		_update_pose(0.0)


func _update_pose(delta: float) -> void:
	if not tyyli.is_empty():
		Liiketyyli.palauta(self)  # edellisen ruudun tyyli pois ennen animaatiota (ei kerry, vaikka raitaa ei olisi)
	# Luut, joilla ei ole animaatioraitaa, eivät nollaudu itsestään: palautetaan lepoon ennen animaatiota.
	for bone in _overrides:
		var bi := skeleton.find_bone(bone)
		skeleton.set_bone_pose_rotation(bi, skeleton.get_bone_rest(bi).basis.get_rotation_quaternion())
	# IK-ketjujen luiden paikat lepoon: animaatiossa ei ole niille paikkaraitoja, joten virhe ei saa kertyä.
	for chain in _ik:
		for bn in _ik[chain].slice(0, 3):
			var bj := skeleton.find_bone(bn)
			skeleton.set_bone_pose_position(bj, skeleton.get_bone_rest(bj).origin)
			skeleton.set_bone_pose_scale(bj, Vector3.ONE)
	var pel_i := skeleton.find_bone("pelvis") if lantio_siirto != Vector3.ZERO or _lantio_oli else -1
	if pel_i >= 0:
		skeleton.set_bone_pose_position(pel_i, skeleton.get_bone_rest(pel_i).origin)  # siirto ei kerry, jos raitaa ei ole
	anim.advance(delta)
	_lantio_oli = lantio_siirto != Vector3.ZERO and pel_i >= 0
	if _lantio_oli:
		# Siirto lantion vanhemman (root) avaruuteen: hahmon avaruus -> luuranko -> vanhemman globaali asento.
		var par := skeleton.get_bone_parent(pel_i)
		var pb := skeleton.get_bone_global_pose(par).basis if par >= 0 else Basis()
		var v := pb.inverse() * ((model.transform * skeleton.transform).basis.inverse() * lantio_siirto)
		skeleton.set_bone_pose_position(pel_i, skeleton.get_bone_pose_position(pel_i) + v)
	if anat_on:
		Anatomia.pose(self)  # luiden lepoasentopainot ennen ohituksia, jotta ne pinoutuvat päälle
	if not tyyli.is_empty():
		Liiketyyli.kayta(self, delta)  # tyyli animaation päälle; ohitukset ja IK pinoutuvat tämän päälle
	var to_skel := (model.transform * skeleton.transform).basis.inverse()
	for bone in _overrides:
		var o: Array = _overrides[bone]
		if is_zero_approx(o[1]):
			continue
		var i := skeleton.find_bone(bone)
		var parent := skeleton.get_bone_parent(i)
		var parent_rot := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
		var axis: Vector3 = (to_skel * o[0]).normalized()
		var q := Quaternion(axis, o[1])
		var base := skeleton.get_bone_pose_rotation(i)
		_override_base[i] = base
		skeleton.set_bone_pose_rotation(i, parent_rot.inverse() * q * parent_rot * base)
	_open_fingers()
	_apply_grip_fingers()
	if not _nivelasento.is_empty():
		_apply_joint_poses()
	_apply_ik()
	_apply_grip_upright()
	nivel_korjaukset = 0 if vapaat_nivelet or Nivelet.pois else _rajaa_nivelet()
	lapimeno_korjaukset = Lapimenot.korjaa(self) if lapimenot and not vapaat_nivelet else 0
	_drape_genitals(delta)
	_update_hair_sway(delta)
	if heilunta != null:
		if _lod_interval() > 1:
			heilunta.nollaa()
		else:
			heilunta.paivita(self, delta)
	_update_jiggle(delta)


## Löysät, roikkuvat sukuelimet (Mpfb.GEN_CHAINS: penis ja kivespussi omina luuketjuinaan): ketjun nivelet simuloidaan
## maailmassa (verlet, painovoima, vaimennus GEN_DAMP) tyven seuratessa lantiota, joten ne heilahtavat liikkeessä ja
## roikkuvat aina alaspäin. Rajoitteet: nivelväli, taivutusjäykkyys (suunta kohti edellistä nivelväliä, tyvessä lantion
## lepoasennon roikkumissuunta), ei taakse vartalon sisään (lepoasennon linjaa GEN_BACK, penis GEN_BACK_P pidemmälle) ja istuimen pinta
## (nivelen säde + GEN_CLEAR, väli kattaa lauteen pyyhkeen). Istuin kontaktilaatikoista (press_boxes, Pose.sit) tai
## ilman niitä lantion luusta GEN_SEAT_HIP alas (= Pose.HIP_OVER_SEAT), kun reidet ovat taivutettuina yli GEN_SIT.
const GEN_H := 1.0 / 60.0
const GEN_DAMP := 0.95
const GEN_REBASE := 4.0  # m: simuloinnin origo siirtyy luurangon luo, kun tämä ylittyy (_gen_chain)
const GEN_ITER := 2
const GEN_BACK := 0.01
## Penis saa heilahtaa taaksepäin reisien väliin 10 cm lepolinjan taakse (pussi pysyy lepolinjallaan, GEN_BACK). 1 cm:n
## raja (kuten pussilla) pysäytti heilahduksen taakse noin 12°:een, nyt noin 35° (eteen noin 59°).
const GEN_BACK_P := 0.1
const GEN_CLEAR := 0.014
const GEN_SEAT_HIP := 0.1
const GEN_SIT := deg_to_rad(60.0)
const GEN_LIFT := 0.03  # istuessa ketjun tyvi saa nousta näin paljon istuimen yläpuolelle (tyven pinta lantiossa venyy)
## Reidet pehmeänä kosketuksena (_gen_reisivoima): nivel, joka on reiden kappaleen (Lapimenot.parts, säde lihan sisällä)
## sisällä (säde + GEN_THIGH_R nivelen säteestä + GEN_THIGH_PAD), saa ulospäin jousivoiman GEN_THIGH_K syvyyden mukaan
## ja pintaa kohti oleva nopeus vaimenee (GEN_THIGH_DAMP). Voima lisätään liikkeeseen painovoiman tapaan, ei siirtona,
## joten heilunta pysyy sileänä (kova siirto taisteli nivelvälin ja jäykkyyden kanssa ja sai ketjun hytkymään). Reiden
## yläpäässä (GEN_THIGH_FROM pituudesta) säde kapenee GEN_THIGH_TOP-kertaiseksi, koska pussi on reisien välissä. Työntö ei
## vie taaksepäin reisien väliin piiloon: suunnasta poistetaan taaksepäin osoittava osa.
const GEN_THIGH_PAD := 0.006
const GEN_THIGH_FROM := 0.15
const GEN_THIGH_TOP := 0.75
const GEN_THIGH_R := 0.5
const GEN_THIGH_K := 2500.0  # 1/s²: 1 cm syvyys = 25 m/s² ulospäin
const GEN_THIGH_DAMP := 0.4  # osuus pintaa kohti olevasta nopeudesta, joka vaimenee askeleella
var _gen_chains: Array = []
## Istuimen reunat (klonkku_game.gd): maailman tasoja, normaali osoittaa laudalta pois vapaaseen tilaan. Nivel on vapaa
## (ei nojaa istuimeen), kun se on kaikkien tasojen positiivisella puolella: yksi taso = istuimen etureuna, kaksi
## vastakkaista = rako laudassa (pussi roikkuu lauteen raosta). Reunoissa laudan paksuuden (GEN_LAUTA) verran seinää ja
## pyöristetty kulma (_gen_reunat). Tyhjä = istuin jatkuu joka suuntaan (ennen).
var gen_reunat: Array = []
## Penis noudattaa reunoja (oletus). false: vain pussi roikkuu raosta, ja penikselle istuin jatkuu joka suuntaan, jottei
## raon reunalla lepäävä penis valu rakoon (klonkku: tyvi vain 1 cm raon etureunasta).
var gen_reunat_penis := true
## Penis kädessä pidettynä (wc_game.gd, ykkönen) tai taitettuna alas kulhoon (kakkonen): maailman suunta, johon ketju
## osoittaa suorana tyvestä (ZERO = roikkuu vapaasti). Kärjen paikka ja suunta: gen_karki().
var gen_pito := Vector3.ZERO
## Istuimessa on aukko lantion alla (pönttö, huussi: wc_game.gd): sukuelimet roikkuvat aukosta eivätkä lepää istuinpinnalla.
var gen_aukko := false
const GEN_LAUTA := 0.035  # laudan paksuus: reunan seinä ulottuu pinnasta näin syvälle
const GEN_REUNA_VALI := 0.004  # väli reunan seinään ja kulmaan (raossa ei ole pyyhettä, toisin kuin GEN_CLEAR)


## Peniksen kärki maailmassa: [paikka, suunta, säde] ketjun kahdesta viimeisestä nivelestä ([] = ei sukuelimiä näkyvissä).
func gen_karki() -> Array:
	if _gen_chains.is_empty():
		return []
	var c: Dictionary = _gen_chains[0]
	var p: PackedVector3Array = c.get("p", PackedVector3Array())
	if p.size() < 2:
		return []
	var n := p.size() - 1
	var d := (p[n] - p[n - 1]).normalized()
	var r: float = (c.rad as PackedFloat32Array)[n] * float(c.get("sc", 1.0))
	return [p[n] + d * r, d, r]


## Isku sukuelimeen (klonkku_game.gd napautus): nopeuden muutos dv (m/s, maailmassa) ketjulle i (0 penis, 1 pussi),
## tyvestä kärkeen kasvaen (tyvi on kiinni lantiossa). Verletin edellisiä paikkoja siirretään, joten isku näkyy
## seuraavassa askeleessa ja vaimenee kuten muukin heilunta.
func gen_isku(i: int, dv: Vector3) -> void:
	if i < 0 or i >= _gen_chains.size():
		return
	var c: Dictionary = _gen_chains[i]
	var pv: PackedVector3Array = c.get("lprev", PackedVector3Array())
	var n := pv.size() - 1
	if n < 1:
		return
	var h: float = c.get("h", GEN_H)
	for k in range(1, n + 1):
		pv[k] -= dv * h * (float(k) / n)
	c.lprev = pv


func _drape_genitals(delta: float) -> void:
	if _gen_chains.is_empty():
		return
	# Ruudun aika jaetaan yhtä pitkiin, enintään GEN_H:n mittaisiin askeliin (verletin nopeus aikakorjataan), joten
	# simulointi kulkee ajan tahdissa kaikilla ruudunpäivitysnopeuksilla eikä hytki. Aiemmin askeleet olivat aina GEN_H
	# (ceil(delta / GEN_H) kpl), joten yli 60 Hz:n näytöllä simulointi kulki nopeammin kuin aika, ja kiinteällä askeleella
	# jäännöksineen 120 Hz:n ruutu sai vuorotellen 0 ja 1 askelta (hytkyi). 30 fps:n video: 2 askelta à 1/60 s kuten ennen.
	var dt := minf(maxf(delta, 0.0), 0.25)
	var steps := ceili(dt / GEN_H - 0.001) if dt > 0.0 else 0
	var h := dt / steps if steps > 0 else GEN_H
	var ip := skeleton.find_bone("pelvis")
	var sg := skeleton.global_transform
	var pel := skeleton.get_bone_global_pose(ip)
	var seat_y := -INF if gen_aukko else _gen_seat(sg, pel, ip)
	var thighs := []
	var ps: Dictionary = Lapimenot.parts(self) if body_mi != null else {}
	for nm in ["thigh_l", "thigh_r"]:
		if ps.has(nm):
			var pt: Dictionary = ps[nm]
			thighs.append([pt, skeleton.get_bone_global_pose(pt.bi)])
	for ci in _gen_chains.size():
		var c: Dictionary = _gen_chains[ci]
		c.seat = seat_y
		c.thighs = thighs
		c.reunaton = ci == 0 and not gen_reunat_penis  # [0] penis, [1] pussi
		c.pito = gen_pito if ci == 0 else Vector3.ZERO
		_gen_chain(c, steps, h, sg, pel.basis.orthonormalized(), seat_y)


## Istuimen pinnan korkeus maailmassa lantion kohdalla (-INF = ei istuinta).
func _gen_seat(sg: Transform3D, pel: Transform3D, ip: int) -> float:
	var pel_w := sg * pel.origin
	if not press_boxes.is_empty() and body_mi != null:
		var mg := body_mi.global_transform
		var r := mg.affine_inverse() * pel_w
		var best := -INF
		for b in press_boxes:
			var q: Vector3 = (b[0] as Transform3D) * r
			var h: Vector3 = b[1]
			if absf(q.x) <= h.x + 0.1 and absf(q.z) <= h.z + 0.1:
				best = maxf(best, (mg * ((b[0] as Transform3D).affine_inverse() * Vector3(q.x, h.y, q.z))).y)
		if best > -INF:
			return best
	# Reisien taivutus lantion avaruudessa (lonkasta polveen, lepo vs. nyt).
	var pg := pel.basis.orthonormalized().inverse()
	var pr := skeleton.get_bone_global_rest(ip).basis.orthonormalized().inverse()
	var flex := 0.0
	for lr in ["_l", "_r"]:
		var it := skeleton.find_bone("thigh" + lr)
		var ic := skeleton.find_bone("calf" + lr)
		if it < 0 or ic < 0:
			return -INF
		var now: Vector3 = pg * (skeleton.get_bone_global_pose(ic).origin - skeleton.get_bone_global_pose(it).origin)
		var rest: Vector3 = pr * (skeleton.get_bone_global_rest(ic).origin - skeleton.get_bone_global_rest(it).origin)
		flex += now.angle_to(rest) * 0.5
	if flex < GEN_SIT:
		return -INF
	return pel_w.y - GEN_SEAT_HIP * sg.basis.get_scale().y


func _gen_chain(c: Dictionary, steps: int, h: float, sg: Transform3D, pel_b: Basis, seat_y: float) -> void:
	var bones: PackedInt32Array = c.bones
	var n := bones.size()
	for b in bones:
		skeleton.set_bone_pose_rotation(b, Quaternion.IDENTITY)
	skeleton.set_bone_pose_position(bones[0], skeleton.get_bone_rest(bones[0]).origin)
	# Simulointi omassa avaruudessaan: maailman suunnat, origo c.o (luurangon paikka, siirtyy vasta GEN_REBASE:n päässä).
	# Maailmakoordinaatit ovat kaukana origosta liian epätarkkoja (float32: 6 km:n päässä, kuten Paapelissa, 0,5 mm, ja ennen karttojen siirtoa 1 mm),
	# ja millimetrin kohina joka askeleella piti peniksen heilumassa seisovallakin hahmolla. c.p ja c.root ovat
	# maailmassa (testit ja näkymä), simuloinnin tila on c.lp, c.lprev ja c.lroot.
	var o: Vector3 = c.get("o", Vector3.INF)
	var lp: PackedVector3Array = c.get("lp", PackedVector3Array())
	var lpv: PackedVector3Array = c.get("lprev", PackedVector3Array())
	if not o.is_finite() or (sg.origin - o).length() > GEN_REBASE:
		if o.is_finite():
			var sh := o - sg.origin
			for k in lp.size():
				lp[k] += sh
				lpv[k] += sh
			c.lroot = (c.get("lroot", Vector3.INF) as Vector3) + sh
		o = sg.origin
		c.o = o
	var sgr := Transform3D(sg.basis, sg.origin - o)
	c.sg = sgr
	var root: Vector3 = sgr * skeleton.get_bone_global_pose(bones[0]).origin
	var seg: float = (sg.basis * (skeleton.get_bone_global_pose(bones[1]).origin
		- skeleton.get_bone_global_pose(bones[0]).origin)).length()
	var base: Vector3 = (sg.basis * (pel_b * (c.dir as Vector3))).normalized()  # lepoasennon roikkumissuunta
	var fwd: Vector3 = (sg.basis * (pel_b * (c.front as Vector3))).normalized()
	var p := lp
	var pv := lpv
	var r0: Vector3 = c.get("lroot", Vector3.INF)  # edellisen ruudun tyvi
	var sc := seg / float(c.seg)  # verkon mitoista maailmaan (hahmon koko)
	c.sc = sc
	seat_y = seat_y - o.y if seat_y > -INF else -INF  # simuloinnin avaruuteen
	var es: Array = []  # istuimen reunat simuloinnin avaruuteen
	var reunat: Array = [] if c.get("reunaton", false) else gen_reunat
	var root_yli := not reunat.is_empty()  # tyvi vapaassa tilassa (reunan edessä tai raon kohdalla)
	for e: Plane in reunat:
		var pe := Plane(e.normal, e.d - e.normal.dot(o))
		es.append(pe)
		if pe.distance_to(root) < 0.0:
			root_yli = false
	c.reunat = es
	# Alku tai siirto: suoraan roikkumaan. Reunallisella istuimella myös silloin, kun ketju alustettiin ennen istuinta
	# (animaatio ei vielä istunut, seat_y -INF): roikkuva alku jäisi laudan sisään ja lähtisi lyhintä tietä rakoon.
	var reunallinen: bool = not gen_reunat.is_empty()  # reunallinen istuin (myös penis, joka ei itse noudata reunoja)
	var ilman_istuinta: bool = reunallinen and seat_y > -INF and not c.get("alku_istuin", false)
	if p.size() != n + 1 or root.distance_to(r0) > 0.5 or ilman_istuinta:
		c.alku_istuin = seat_y > -INF
		r0 = root
		p.resize(n + 1)
		pv.resize(n + 1)
		# Reunallisella istuimella (gen_reunat) laudan päällä alkava ketju alkaa makaamasta laudalla eteenpäin: suoraan
		# alas roikkuva alku painuisi laudan sisään ja reunan lähellä se työntyisi lyhintä tietä rakoon (penis raosta).
		var lie := reunallinen and seat_y > -INF and not root_yli
		var dir0 := base
		if lie:
			dir0 = Vector3(fwd.x, 0.0, fwd.z).normalized()
		for k in n + 1:
			p[k] = root + dir0 * seg * k
			if lie and k > 0:
				p[k].y = maxf(p[k].y, seat_y + (c.rad as PackedFloat32Array)[k] * sc + GEN_CLEAR)
			pv[k] = p[k]
	if seat_y > -INF and not root_yli:
		# tyvi istuimen yläpuolelle (säde + väli), enintään GEN_LIFT; reunan edessä tyvi saa olla pinnan alla
		var lift := clampf(seat_y + (c.rad as PackedFloat32Array)[0] * sc + GEN_CLEAR - root.y, 0.0, GEN_LIFT)
		if lift > 0.0:
			var pb := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bones[0])).basis
			skeleton.set_bone_pose_position(bones[0], skeleton.get_bone_rest(bones[0]).origin
				+ pb.inverse() * (sg.basis.inverse() * Vector3(0, lift, 0)))
			root.y += lift
	p[0] = root
	pv[0] = root
	c.lroot = root
	c.root = root + o
	var g := Vector3(0, -9.8, 0) * h * h
	var damp := pow(GEN_DAMP, h / GEN_H)  # vaimennukset GEN_H-askeleen mukaan
	var tdamp := 1.0 - pow(1.0 - GEN_THIGH_DAMP, h / GEN_H)
	c.sk = h / GEN_H
	var hp: float = c.get("h", h)  # edellisen askeleen pituus: verletin siirtymä skaalataan uuteen askeleeseen
	for _s in steps:
		# Tyvi kulkee ruudun aikana tasaisesti edellisestä paikasta uuteen: hyppäys kerralla nykäisi penistä sitä
		# enemmän, mitä harvemmin ruutuja tulee (30 fps:n video heilui reaaliaikaa laajemmin).
		var rs := r0.lerp(root, float(_s + 1) / float(steps))
		p[0] = rs
		var vs := h / hp
		for k in range(1, n + 1):
			var v := (p[k] - pv[k]) * damp * vs
			var push := _gen_reisivoima(c, p[k], k, fwd)
			if push != Vector3.ZERO:
				var nw := push.normalized()
				v -= nw * v.dot(nw) * tdamp  # kosketuksessa normaalinopeus vaimenee kumpaankin suuntaan: ei pomppua
			pv[k] = p[k]
			p[k] += v + g + push * h * h
		p = _gen_rajat(c, p, rs, base, fwd, seg, sc, seat_y)
		hp = h
	c.h = hp
	if steps == 0:
		c.sk = 0.0  # aika ei kulu: vain kovat rajat
		p = _gen_rajat(c, p, root, base, fwd, seg, sc, seat_y)
	var pito: Vector3 = c.get("pito", Vector3.ZERO)
	if pito != Vector3.ZERO:  # kädessä pidetty (gen_pito): ketju suorana annettuun suuntaan, ei heiluntaa
		var pd := pito.normalized()
		for k in range(1, n + 1):
			p[k] = root + pd * seg * k
			pv[k] = p[k]
	c.lp = p
	c.lprev = pv
	var pw := PackedVector3Array()
	pw.resize(p.size())
	for k in p.size():
		pw[k] = p[k] + o
	c.p = pw
	# Luut nivelestä seuraavaan: lepoasennon suunta (c.dir, kannat identiteettejä) kohti simuloitua.
	var sinv := sg.basis.inverse()
	var rd: Vector3 = (c.dir as Vector3).normalized()
	for k in n:
		var bb := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bones[k])).basis.orthonormalized()
		var want := (bb.inverse() * (sinv * (p[k + 1] - p[k]))).normalized()
		if want.length() > 0.5 and want.dot(rd) > -0.999:
			skeleton.set_bone_pose_rotation(bones[k], Quaternion(rd, want))


func _gen_rajat(c: Dictionary, p: PackedVector3Array, root: Vector3, base: Vector3, fwd: Vector3, seg: float, sc: float,
		seat_y: float) -> PackedVector3Array:
	var n := p.size() - 1
	var stiff: Array = c.stiff
	var rad: PackedFloat32Array = c.rad
	var back := base.dot(fwd)  # lepoasennon linjan etäisyys tyven tasosta nivelväliä kohti (pussilla negatiivinen)
	# Jäykkyys (Mpfb.GEN_CHAINS stiff) on GEN_H-askeleelle: lyhyemmällä askeleella vastaavasti vähemmän, muuten nopea
	# ruudunpäivitys jäykistäisi ketjua (reaaliajassa 120 fps heilui puolet vähemmän kuin 30 fps:n video).
	var sk: float = c.get("sk", 1.0)
	for _it in GEN_ITER:
		for k in range(1, n + 1):
			var pd: Vector3 = base if k == 1 else (p[k - 1] - p[k - 2]).normalized()
			var d := p[k] - p[k - 1]
			d = d / d.length() if d.length() > 0.0001 else pd
			d = d.lerp(pd, 1.0 - pow(1.0 - float(stiff[k - 1]), sk)).normalized()
			var q := p[k - 1] + d * seg
			var f := (q - root).dot(fwd) - minf(back, 0.0) * seg * k
			var blim: float = c.get("back", GEN_BACK)
			if f < -blim:
				q -= fwd * (f + blim)
			if seat_y > -INF:
				var lim := seat_y + rad[k] * sc + GEN_CLEAR
				if q.y < lim:
					var es: Array = c.get("reunat", [])
					if es.is_empty():
						q.y = lim
					else:
						q = _gen_reunat(q, es, seat_y, rad[k] * sc)
			p[k] = q
	return p


## Istuimen reunojen kontakti (gen_reunat) nivelelle q (säde r): laudan päällä nivel pysyy pinnalla (r + GEN_CLEAR,
## pyyhe), laudan kohdalla pinnan alle painunut nivel siirtyy lyhyemmän matkan ulos (vapaaseen tilaan tai pinnalle) ja
## laudan alla se on vapaa. Vapaassa tilassa (reunan edessä, raossa) nivel pysyy laudan seinästä irti laudan paksuuden
## syvyydellä ja kulmasta r + GEN_REUNA_VALI:n päässä (pyöreä kulma: reunalle osittain työntynyt nivel vierii alas, ei jää
## kulmalle). Kun kuvaus koskee kaistaa (lim), q.y on jo alle pinnan + r + GEN_CLEAR.
func _gen_reunat(q: Vector3, es: Array, seat_y: float, r: float) -> Vector3:
	var rw := r + GEN_REUNA_VALI
	var up := q.y - seat_y
	var wd := INF
	var we: Plane
	for e: Plane in es:
		var dd := e.distance_to(q)
		if dd < wd:
			wd = dd
			we = e
	if wd > 0.0:  # vapaassa tilassa
		for e: Plane in es:
			var dd := e.distance_to(q)
			if up > 0.0:
				var v := Vector2(dd, up)
				if v.length() < rw:
					v = v.normalized() * rw
					q += e.normal * (v.x - dd)
					q.y = seat_y + v.y
					up = v.y
			elif up > -GEN_LAUTA - rw and dd < rw:  # laudan seinä
				q += e.normal * (rw - dd)
	elif up < -GEN_LAUTA - rw:
		pass  # laudan alla
	elif up < 0.0 and rw - wd < r + GEN_CLEAR - up:  # laudan sisällä lähellä reunaa: ulos vapaaseen tilaan
		q += we.normal * (rw - wd)
	else:
		q.y = seat_y + r + GEN_CLEAR
	return q


## Reisien jousivoima (m/s², maailmassa) nivelelle k pisteessä q (ks. GEN_THIGH_K). Syvyys luurangon avaruudessa
## (verkon mitat), suunta maailmaan luurangon muunnoksella.
func _gen_reisivoima(c: Dictionary, q: Vector3, k: int, fwd: Vector3) -> Vector3:
	var thighs: Array = c.get("thighs", [])
	if thighs.is_empty():
		return Vector3.ZERO
	var sg: Transform3D = c.get("sg", Transform3D())
	var sgi := sg.affine_inverse()
	var fs := (sgi.basis * fwd).normalized()  # hahmon eteen luurangon avaruudessa
	var qs: Vector3 = sgi * q
	var rj: float = (c.rad as PackedFloat32Array)[k]
	var out := Vector3.ZERO
	for th: Array in thighs:
		var pt: Dictionary = th[0]
		var g: Transform3D = th[1]
		var d: Vector3 = g.affine_inverse() * qs - (pt.c as Vector3)
		var ax: Vector3 = pt.a
		var tt := d.dot(ax)
		var t0: float = pt.t0
		var t1: float = pt.t1
		if tt < t0 or tt > t1:
			continue
		var radial := d - ax * tt
		var rl := radial.length()
		var kap := lerpf(GEN_THIGH_TOP, 1.0, smoothstep(t0, t0 + (t1 - t0) * GEN_THIGH_FROM, tt))
		var r := Lapimenot._radius(pt, tt, d) * kap + rj * GEN_THIGH_R + GEN_THIGH_PAD
		if rl >= r or rl < 0.0001:
			continue
		var ns := (g.basis * (radial / rl)).normalized()
		var nb := ns.dot(fs)
		if nb < 0.0:  # ei taaksepäin reisien väliin: sivulle tai eteen
			ns = ns - fs * nb
			ns = ns.normalized() if ns.length() > 0.2 else fs
		out += sg.basis * (ns * (r - rl)) * GEN_THIGH_K
	return out


## Nivelrajat (Nivelet) luille, joita koodi on kääntänyt animaation päälle: IK-ketjut, otteet ja ohitukset. Animaatiot
## itse on mitattu (tools/testit/nivelet.tscn), joten niitä ei rajata joka ruudulla. Palauttaa korjattujen luiden määrän.
func _rajaa_nivelet() -> int:
	if _ik.is_empty() and _grip.is_empty() and _overrides.is_empty() and _nivelasento.is_empty():
		return 0
	var n := 0
	var done := {}
	for chain: String in _nivelasento:
		var c: Array = _nivelasento[chain]
		n += Nivelet.rajaa_kulmina(self, c[0], c[1], c[2])
		for k in 3:
			done[c[k]] = true
	for chain in _ik:
		if _nivelasento.has(chain):
			continue  # IK vain tarkentaa nivelkulmina annettua kättä (kipina_vahti.gd): luut rajattiin jo, kyynärpäätä ei kierretä
		var c: Array = _ik[chain]
		n += Nivelet.rajaa_ketju(self, c[0], c[1], c[2])
		for k in 3:
			done[c[k]] = true
	for lr: String in _grip:
		if not done.has("hand" + lr):
			n += Nivelet.rajaa_ketju(self, "upperarm" + lr, "lowerarm" + lr, "hand" + lr)
			done["hand" + lr] = true
	if not _overrides.is_empty():
		var idx := []
		for bone: String in _overrides:
			if not done.has(bone) and not is_zero_approx(float(_overrides[bone][1])):
				idx.append(skeleton.find_bone(bone))
		idx.sort()  # vanhemmat ensin
		for i: int in idx:
			n += Nivelet.rajaa_kohti(self, i, _override_base.get(i, skeleton.get_bone_pose_rotation(i)))
	return n


## set_open_hand: sormet kohti lepoasentoa ennen IK:ta (IK kääntää vain ranteen, sormet seuraavat).
func _open_fingers() -> void:
	for lr: String in _open:
		var w: float = _open[lr]
		if w <= 0.0:
			continue
		for f in ["thumb", "index", "middle", "ring", "pinky"]:
			var fw := w * 0.5 if f == "thumb" else w
			for k in ["01", "02", "03"]:
				var i := skeleton.find_bone("%s_%s%s" % [f, k, lr])
				if i < 0:
					continue
				var rest := skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
				skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i).slerp(rest, fw))
		if _thumb_flat.has(lr):
			_flat_thumb(lr, w)


## Peukalo jää puolikkaaseen asentoon ja sen kärki ulottuu kämmenen tason alle (tanssin selkäkäsi: 13 mm), jolloin kynsi pistää
## painetun vaatteen läpi (kangas painuu vain kämmenen tasolle). Peukaloa kierretään tyvestään (thumb_01) kämmenselän suuntaan,
## kunnes kärki on etusormen rystysen tasolla - THUMB_FLAT. Kaikki käden avaruudessa (kämmenselkä = +X oikealla, -X vasemmalla,
## Pose.palm_on), joten vasen ja oikea ovat peilikuvat ja tulos ei riipu IK:sta. w = painoarvo (set_open_hand).
const THUMB_FLAT := 0.004
func _flat_thumb(lr: String, w: float) -> void:
	var ih := skeleton.find_bone("hand" + lr)
	var i1 := skeleton.find_bone("thumb_01" + lr)
	var i2 := skeleton.find_bone("thumb_02" + lr)
	var i3 := skeleton.find_bone("thumb_03" + lr)
	var ik := skeleton.find_bone("index_01" + lr)
	if ih < 0 or i1 < 0 or i2 < 0 or i3 < 0 or ik < 0 or skeleton.get_bone_parent(i1) != ih:
		return
	var hg := skeleton.get_bone_global_pose(ih)
	var hb := hg.basis.orthonormalized()
	var to_h := func(q: Vector3) -> Vector3: return hb.inverse() * (q - hg.origin)
	var back := Vector3(1.0 if lr == "_r" else -1.0, 0, 0)
	var g2 := skeleton.get_bone_global_pose(i2)
	var g3 := skeleton.get_bone_global_pose(i3)
	var base: Vector3 = to_h.call(skeleton.get_bone_global_pose(i1).origin)
	var tip: Vector3 = to_h.call(g3.origin + g3.basis.orthonormalized().y * g2.origin.distance_to(g3.origin))
	var lim: float = (to_h.call(skeleton.get_bone_global_pose(ik).origin) as Vector3).dot(back) - THUMB_FLAT
	var v := tip - base
	if tip.dot(back) >= lim or v.length() < 0.001:
		return
	var axis := v.cross(back)
	if axis.length() < 0.0001:
		return
	var vb := v.dot(back)
	var now := atan2(vb, sqrt(maxf(v.length_squared() - vb * vb, 0.0)))
	var want := asin(clampf((lim - base.dot(back)) / v.length(), -1.0, 1.0))
	var q := Quaternion(axis.normalized(), (want - now) * w)
	# thumb_01:n pose on käden avaruudessa (vanhempi = käsi): kierto käden kehyksessä tyven ympäri.
	skeleton.set_bone_pose_rotation(i1, q * skeleton.get_bone_pose_rotation(i1))


func _apply_ik() -> void:
	if _ik.is_empty():
		return
	var to_skel := (model.transform * skeleton.transform).affine_inverse()
	for chain in _ik:
		var c: Array = _ik[chain]
		var ia := skeleton.find_bone(c[0])
		var ib := skeleton.find_bone(c[1])
		var ic := skeleton.find_bone(c[2])
		var paino := 1.0 if c.size() < 9 or c[8] == null else float(c[8])
		var ennen: Array = []
		if paino < 1.0:
			ennen = [skeleton.get_bone_pose_rotation(ia), skeleton.get_bone_pose_rotation(ib), skeleton.get_bone_pose_rotation(ic)]
		ik_ratkaise(ia, ib, ic, to_skel * c[3], to_skel * c[4], float(ik_sarana.get(chain, 0.0)))
		var tw: Basis = c[5]
		if tw != Basis():
			var ts := to_skel.basis.orthonormalized()
			_set_global_rot(ic, (ts * tw * ts.inverse()) * skeleton.get_bone_global_pose(ic).basis)
		if c.size() > 7 and c[6] != null and float(c[7]) > 0.0:
			var gc := skeleton.get_bone_global_pose(ic)
			var want: Basis = to_skel.basis.orthonormalized() * (c[6] as Basis)
			var q := gc.basis.orthonormalized().get_rotation_quaternion().slerp(want.get_rotation_quaternion(), clampf(float(c[7]), 0.0, 1.0))
			_set_global_rot(ic, Basis(q))
		if paino < 1.0:
			var luut := [ia, ib, ic]
			for k in 3:
				skeleton.set_bone_pose_rotation(luut[k], (ennen[k] as Quaternion).slerp(skeleton.get_bone_pose_rotation(luut[k]), paino))


## Kahden luun IK luurangon avaruudessa (_apply_ik, Liiketyyli): ketju ia -> ib -> ic kurottaa ic:n kohteeseen t ja
## taipuu pole-pisteen suuntaan. Kiertää vain luita ia ja ib; ic:n asento jää kutsujalle.
func ik_ratkaise(ia: int, ib: int, ic: int, t: Vector3, pole: Vector3, sarana := 0.0) -> void:
	var ga := skeleton.get_bone_global_pose(ia)
	var gb := skeleton.get_bone_global_pose(ib)
	var gc := skeleton.get_bone_global_pose(ic)
	var a := ga.origin
	var l1 := a.distance_to(gb.origin)
	var l2 := gb.origin.distance_to(gc.origin)
	var to_t := t - a
	var d := clampf(to_t.length(), 0.01, (l1 + l2) * 0.999)
	var dir := to_t.normalized()
	var bend := (pole - a) - dir * (pole - a).dot(dir)
	if bend.length() < 0.001:
		bend = (gb.origin - a) - dir * (gb.origin - a).dot(dir)
	bend = bend.normalized()
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var knee := a + dir * cos_a * l1 + bend * sqrt(1.0 - cos_a * cos_a) * l1
	# Kierretään a niin, että b osuu polveen, sitten b niin, että c osuu kohteeseen.
	var q1 := _arc(gb.origin - a, knee - a)
	_set_global_rot(ia, Basis(q1) * ga.basis)
	if sarana > 0.0:
		_sarana_kierto(ia, ib, a, knee, a + dir * d, minf(sarana, 1.0))
	gb = skeleton.get_bone_global_pose(ib)
	gc = skeleton.get_bone_global_pose(ic)
	var q2 := _arc(gc.origin - gb.origin, (a + dir * d) - gb.origin)
	_set_global_rot(ib, Basis(q2) * gb.basis)


## Saranaketju (ik_sarana): ylempi luu ia kiertyy akselinsa (a -> polvi) ympäri niin, että saranaluun ib taivutussuunta
## (Nivelet: f0 ylemmän luun avaruudessa) osoittaa sinne, minne kärki polvesta poikkeaa. Suoralla nivelellä suunta ei
## määräydy: kierto häivytetään pois mutkan mukana.
func _sarana_kierto(ia: int, ib: int, a: Vector3, knee: Vector3, tip: Vector3, paino := 1.0) -> void:
	var frs := Nivelet.frames(self)
	if not frs.has(ib):
		return
	var ax := (knee - a).normalized()
	var ga := skeleton.get_bone_global_pose(ia).basis.orthonormalized()
	var h: Vector3 = ga * (frs[ib].f0 as Vector3)
	h -= ax * h.dot(ax)
	var want := tip - knee
	var l2 := want.length()
	want -= ax * want.dot(ax)
	if h.length() < 0.001 or want.length() < 0.001 or l2 < 0.001:
		return
	var w := smoothstep(0.03, 0.12, want.length() / l2)  # mutka 2..7 astetta: suunta vasta määräytyy
	var kulma := h.signed_angle_to(want, ax) * w * paino
	if absf(kulma) <= 0.0001:
		return
	# Ylemmän luun oma kierto pysyy rajoissaan (1° vara): kierretään vain niin paljon kuin mahtuu, loppu jää mutkaan.
	var fa: Dictionary = frs.get(ia, {})
	var vara := 1.0
	for osuus: float in [1.0, 0.8, 0.6, 0.4, 0.2, 0.0]:
		_set_global_rot(ia, Basis(ax, kulma * osuus) * ga)
		if fa.is_empty():
			break
		var tw := Nivelet.angles(fa, skeleton.get_bone_pose_rotation(ia)).z
		if tw >= float(fa.lim[4]) + vara and tw <= float(fa.lim[5]) - vara:
			break


## Asettaa luun globaalin kierron muuttamalla vain paikallista kiertoa (paikka ja mittakaava ennallaan).
func _set_global_rot(i: int, gbasis: Basis) -> void:
	var parent := skeleton.get_bone_parent(i)
	var pg := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis()
	skeleton.set_bone_pose_rotation(i, (pg.orthonormalized().inverse() * gbasis.orthonormalized()).get_rotation_quaternion())


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	var f := from.normalized()
	var t := to.normalized()
	var axis := f.cross(t)
	if axis.length() < 0.00001:
		return Quaternion.IDENTITY
	return Quaternion(axis.normalized(), f.angle_to(t))


# --- Lataus ------------------------------------------------------------------

## Kengät (Shoes): oma skinnattu verkko luuston lapseksi kuten hiukset, painot vartalosta, joten kenkä taipuu jalkaterän
## mukana. Vartalon jalkaterä painuu kengän sisään (shoe_on, shoe_cut: lepoavaruuden taso, jonka takana (n·p < w)
## olevat jalkaterän kärjet piilotetaan; suljettu kenkä = kaikki). Verkko jaetaan saman mallin, muodon ja tyypin kesken.
func _attach_shoes(look: Dictionary, kind: String, body: MeshInstance3D, shape: Dictionary) -> void:
	shoe_mi = null
	shoe_sole = 0.0
	_shoe_lift = 0.0
	body_mat.set_shader_parameter("shoe_on", false)
	body_mat.set_shader_parameter("foot_skin", false)
	body_mat.set_shader_parameter("shoe_top", -10.0)
	body_mat.set_shader_parameter("bare_foot_mode", 0)
	if shoe_type == "paljas":
		# Eksplisiittinen look.shoe = "paljas": jalkaterä ihonvärinen (1) tai look.foot_col (2). Ilman shoe-avainta vanha
		# käytös: luokan 3 väri on shoes (maalatut jalat, saunan "shoes = ihonväri").
		var fc := Anatomia.bare_foot_color(look)
		if fc.a > 0.5:
			if look.has("foot_col"):
				body_mat.set_shader_parameter("foot_col", fc)
			body_mat.set_shader_parameter("bare_foot_mode", 2 if look.has("foot_col") else 1)
			if anat_on and not look.has("foot_col"):
				body_mat.set_shader_parameter("anat_toes", Anatomia.Jalat.toe_nails(kind, body.mesh))
			body_mat.set_shader_parameter("anat_ankle_y", Anatomia.CLASS_Y["nilkka_female" if kind == "female" else "nilkka_male"])
		return
	var key := "shoe/%s/%s/%s" % [shoe_type, kind, shape]
	var mesh: ArrayMesh = Lukko.hae_heikko(_meshes, key)
	if mesh == null:
		var cache := _cache_path(key)
		mesh = _lue_valimuisti(cache, key)
		if mesh == null or not mesh.has_meta("pohja"):
			mesh = Shoes.build(kind, shoe_type, body.mesh.surface_get_arrays(0), body.skin, skeleton)
			DirAccess.make_dir_recursive_absolute(MESH_CACHE)
			ResourceSaver.save(mesh, cache)
		Lukko.aseta(_meshes, key, weakref(mesh))
	var t: Dictionary = Shoes.TYPES[shoe_type]
	var sm := ShaderMaterial.new()
	Taustarakennus.pida(sm)
	sm.shader = load(Shoes.SHADER)
	sm.set_shader_parameter("main_col", look.get("shoes", Color(0.9, 0.9, 0.9)))
	sm.set_shader_parameter("sole_col", t.sole_col)
	sm.set_shader_parameter("rough", look.get("shoe_rough", t.rough))  # shoe_rough: esim. mokka
	sm.set_shader_parameter("sole_rough", t.sole_rough)
	sm.set_shader_parameter("sole_h", t.sole)
	sm.set_shader_parameter("rand_h", t.rand)
	for k in ["style", "spec", "clearcoat", "cord_col"]:
		if t.has(k):
			sm.set_shader_parameter(k, t[k])
	if t.has("shaft"):
		sm.set_shader_parameter("shaft_h", float(mesh.get_meta("varsi_h", float(t.shaft.top) + float(t.lift) - float(t.sole))))  # yläreuna kuoren alapinnasta
	var mi := MeshInstance3D.new()
	mi.name = "Kengat"
	mi.mesh = mesh
	mi.material_override = sm
	skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = body.skin
	mi.set_meta("kenka", shoe_type)
	if int(Settings.get_v("quality")) <= 1:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shoe_mi = mi
	_shoe_lift = float(mesh.get_meta("pohja"))
	shoe_sole = _shoe_lift * _scale
	if t.has("sandal"):  # avoin kenkä: jalkaterä näkyy ihona pohjalaatan päällä, kynnet lakattu (nail_col)
		body_mat.set_shader_parameter("foot_skin", true)
		body_mat.set_shader_parameter("nail_col", look.get("nails", look.get("shoes", Color(0.8, 0.08, 0.1))))
		var kf: PackedFloat32Array = mesh.get_meta("kynnet", PackedFloat32Array())
		var nails: Array[Vector4] = []
		for i in 10:
			nails.append(Vector4(kf[i * 4], kf[i * 4 + 1], kf[i * 4 + 2], kf[i * 4 + 3]) if kf.size() >= i * 4 + 4 else Vector4(0, -10, 0, 0))
		body_mat.set_shader_parameter("nails", nails)
		return
	body_mat.set_shader_parameter("shoe_on", true)
	body_mat.set_shader_parameter("shoe_cut", Vector4(0, 0, 1, 10.0))  # suljettu kenkä: koko jalkaterä tason takana
	if float(mesh.get_meta("varsi", 0.0)) > 0.0:
		body_mat.set_shader_parameter("shoe_top", float(mesh.get_meta("varsi")))  # lahje varren sisään (lepo-y)


## Anatomiamoduulien lisäverkot (kynnet ym.): yksi yhdistetty skinnattu MeshInstance "Anatomia" luuston lapseksi kuten
## kengät; verkko jaetaan saman mallin ja muodon kesken ja talletetaan levylle. Ei lisäosia (Anatomia.build = null) = ei solmua.
func _attach_anatomia(look: Dictionary, kind: String, body: MeshInstance3D, shape: Dictionary) -> void:
	anat_mi = null
	if not anat_on:
		return
	var key := "anat/%s/%s/%s" % [kind, shape, shoe_type]
	var mesh: ArrayMesh = Lukko.hae_heikko(_meshes, key)
	if mesh == null:
		var cache := _cache_path(key)
		mesh = _lue_valimuisti(cache, key)
		if mesh == null:
			mesh = Anatomia.build({"kind": kind, "shape": shape, "look": look, "shoe_type": shoe_type,
				"body": body.mesh.surface_get_arrays(0), "skin": body.skin, "skeleton": skeleton})
			if mesh == null:
				return
			DirAccess.make_dir_recursive_absolute(MESH_CACHE)
			ResourceSaver.save(mesh, cache)
		Lukko.aseta(_meshes, key, weakref(mesh))
	var mi := MeshInstance3D.new()
	mi.name = "Anatomia"
	mi.mesh = mesh
	mi.material_override = body_mat
	skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = body.skin
	if int(Settings.get_v("quality")) <= 1:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 25.0
	anat_mi = mi


func _attach_hair(path: String, color: Color, kind: String, body_src: Mesh) -> void:
	var scene: Node = load(path).instantiate()
	var head := skeleton.find_bone("Head")
	var y_ref := skeleton.get_bone_global_rest(head).origin.y + 0.08
	for mi in scene.find_children("*", "MeshInstance3D"):
		mi.owner = null
		mi.get_parent().remove_child(mi)
		skeleton.add_child(mi)
		mi.skeleton = NodePath("..")
		var m: Material = mi.mesh.surface_get_material(0)
		if m is StandardMaterial3D and body_src != null:
			# Oma varjostin: hiukset painuvat ja heiluvat (hair.gdshader), ulkonäkö kuin gltf:n materiaalissa.
			var hm := _hair_mesh(path.get_file() + "/" + str(mi.name), kind, mi.mesh, body_src, y_ref)
			var sm := ShaderMaterial.new()
			Taustarakennus.pida(sm)
			sm.shader = load(HAIR_SHADER)
			sm.set_shader_parameter("albedo_tex", (m as StandardMaterial3D).albedo_texture)
			sm.set_shader_parameter("normal_tex", (m as StandardMaterial3D).normal_texture)
			sm.set_shader_parameter("hair_col", color * 1.6)
			sm.set_shader_parameter("hair_rough", (m as StandardMaterial3D).roughness)
			sm.set_shader_parameter("press_radial", 1.0)
			mi.mesh = hm
			mi.material_override = sm
			mi.set_meta("hair_press", true)
			mi.set_meta("hair_center", hm.get_meta("hair_center"))
			mi.set_meta("hair_cw", hm.get_meta("hair_cw"))
			hair_mats.append(sm)
			hair_mis.append(mi)
		else:
			_tint(mi, color)
	scene.free()


## Hiusverkko, jossa CUSTOM0.w = painumaraja ja CUSTOM0.x = heilahduspaino. Raja = 0,9 x etäisyys lähimpään vartaloverkon
## pisteeseen (kallon pinta; max 6 cm), joten hiukset litistyvät lähes paksuutensa verran ja kallo pysyy jäykkänä.
## Heilahduspaino: pitkät latvat (alle pään) heiluvat, päälaki ja siilitukka eivät. Verteksien järjestys säilyy (looks.gd
## _tuck_hair). meta "hair_center"/"hair_cw": heilahduspainolla painotettu keskipiste ja painojen summa (verkon avaruus).
static func _hair_mesh(hname: String, kind: String, src: Mesh, body_src: Mesh, y_ref: float) -> ArrayMesh:
	var key := "hair/%s/%s" % [hname, kind]
	var live: ArrayMesh = Lukko.hae_heikko(_meshes, key)
	if live != null:
		return live
	var cell := 0.02
	var ymin := INF
	for s in src.get_surface_count():
		for v in (src.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			ymin = minf(ymin, v.y)
	var grid := {}  # ruutu -> pisteet
	for s in body_src.get_surface_count():
		for v in (body_src.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if v.y < ymin - 0.1:
				continue
			var c := Vector3i((v / cell).floor())
			if not grid.has(c):
				grid[c] = PackedVector3Array()
			(grid[c] as PackedVector3Array).append(v)
	var out := ArrayMesh.new()
	var csum := Vector3.ZERO
	var wsum := 0.0
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var fmt: int = (src as ArrayMesh).surface_get_format(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var c0 := PackedFloat32Array()
		c0.resize(verts.size() * 4)
		for i in verts.size():
			var p := verts[i]
			var d := _grid_dist(grid, cell, p)
			var wl := minf(0.9 * maxf(d - 0.002, 0.0), 0.06)
			var sw := smoothstep(0.0, 0.3, y_ref - p.y) * smoothstep(0.005, 0.03, d)
			c0[i * 4] = sw
			c0[i * 4 + 3] = wl
			csum += p * sw
			wsum += sw
		arr[Mesh.ARRAY_CUSTOM0] = c0
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			(fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		out.surface_set_material(s, src.surface_get_material(s))
	out.set_meta("hair_center", csum / wsum if wsum > 0.0 else Vector3.ZERO)
	out.set_meta("hair_cw", wsum)
	Lukko.aseta(_meshes, key, weakref(out))
	return out


## Etäisyys lähimpään ruutuhajautetun pistejoukon pisteeseen (kuorihaku; 4 ruudun yli palauttaa 0,08).
static func _grid_dist(grid: Dictionary, cell: float, p: Vector3) -> float:
	var c := Vector3i((p / cell).floor())
	var best := INF
	for r in 5:
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if maxi(maxi(absi(dx), absi(dy)), absi(dz)) != r:
						continue
					var pts = grid.get(c + Vector3i(dx, dy, dz))
					if pts == null:
						continue
					for q in (pts as PackedVector3Array):
						best = minf(best, p.distance_squared_to(q))
		if best <= (r * cell) * (r * cell):
			break
	return sqrt(best) if best < INF else cell * 4.0


## Hiusten heilahdus: jousi (Elastic.spring_step) hiusmassan keskipisteen kiihtyvyydestä, uniformina hair_sway. Vain
## lähellä (LOD-väli 1); kauempana nollataan. Painuma tehdään heilahduksen jälkeen, joten noja pitää hiukset pois sisältä.
const SWAY_K := 101.0  # (2 pi x 1,6 Hz)^2
const SWAY_C := 4.0  # vaimennussuhde 0,2: 2 x 0,2 x sqrt(k)
const SWAY_MAX := 0.05
const SWAY_STEP := 1.0 / 120.0


func _update_hair_sway(delta: float) -> void:
	if hair_mis.is_empty() or delta <= 0.0:
		return
	if _lod_interval() > 1:
		_reset_sway()
		return
	if _head_bone < 0:
		_head_bone = skeleton.find_bone("Head")
		var csum := Vector3.ZERO
		var wsum := 0.0
		for mi in hair_mis:
			var w: float = mi.get_meta("hair_cw")
			csum += (mi.get_meta("hair_center") as Vector3) * w
			wsum += w
		_sway_local = skeleton.get_bone_global_rest(_head_bone).affine_inverse() * (csum / wsum if wsum > 0.0 else Vector3.ZERO)
	var p := skeleton.global_transform * (skeleton.get_bone_global_pose(_head_bone) * _sway_local)
	if not _sway_valid or p.distance_to(_sway_p) > 1.0:
		_sway_p = p
		_sway_pv = Vector3.ZERO
		_sway_valid = true
		_sway_x = Vector3.ZERO
		_sway_v = Vector3.ZERO
		return
	var vel := (p - _sway_p) / delta
	var acc := ((vel - _sway_pv) / delta).limit_length(80.0)
	_sway_p = p
	_sway_pv = vel
	var steps := clampi(ceili(delta / SWAY_STEP), 1, 8)
	for i in steps:
		var r := Elastic.spring_step(_sway_x, _sway_v, acc, SWAY_K, SWAY_C, delta / steps)
		_sway_x = r[0]
		_sway_v = r[1]
		if _sway_x.length() > SWAY_MAX:
			_sway_x = _sway_x.limit_length(SWAY_MAX)
			_sway_v = Vector3.ZERO
	if _sway_x.length() < 1e-4 and _sway_v.length() < 1e-3:
		_sway_x = Vector3.ZERO
		_sway_v = Vector3.ZERO
	if _sway_x == Vector3.ZERO and _sway_zero:
		return
	_sway_zero = _sway_x == Vector3.ZERO
	var local := body_mi.global_basis.inverse() * _sway_x
	for m in hair_mats:
		m.set_shader_parameter("hair_sway", local)


func _reset_sway() -> void:
	_sway_x = Vector3.ZERO
	_sway_v = Vector3.ZERO
	_sway_valid = false
	if _sway_zero:
		return
	_sway_zero = true
	for m in hair_mats:
		m.set_shader_parameter("hair_sway", Vector3.ZERO)


## Rintojen, vatsan ja pakaroiden hyllyntä: jokaisella osalla oma jousi (Elastic.JIGGLE: taajuus, vaimennus, suunta,
## suurin siirto), jota ajaa osan luun pisteen kiihtyvyys; voimakkuus vartalosta (Elastic.jiggle_gain). Siirto pehmeästi
## rajattu (tanh) ja uniformeina jiggle_*, paino verkon CUSTOM1:ssä. Vain lähellä (LOD-väli 1); kauempana nollataan.
const JIGGLE_STEP := 1.0 / 240.0
const JIG_SAUMA := 0.04  # m: vasemman ja oikean rinnan siirron sulautus rintojen välissä


func _update_jiggle(delta: float) -> void:
	if body_mat == null or delta <= 0.0:
		return
	if _lod_interval() > 1:
		_reset_jiggle()
		return
	if _jig.is_empty():
		for part in Elastic.JIGGLE:
			var jp := Elastic.jiggle_params(part, body_shape)
			var bi := skeleton.find_bone(Elastic.JIGGLE[part].bone)
			if float(jp.max) > 0.0 and bi >= 0:
				var rest_inv := skeleton.get_bone_global_rest(bi).affine_inverse()
				var center: Vector3 = Elastic.JIGGLE[part].center
				var pari := float(jp.pari)
				if pari > 0.0:
					# Rinnat erikseen: oma jousi kummallekin, ajopisteenä rinnan keskikohta (vasen = verkon +X).
					var geo := _mpfb_bust_geo(_mpfb_kind, body_mi) if _mpfb_kind.begins_with("f_") else {}
					if geo.has("cx"):
						pari = geo.cx
					for puoli: float in [1.0, -1.0]:
						_jig.append([part, bi, rest_inv * (center + Vector3(pari * puoli, 0.0, 0.0)), jp, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, puoli])
					_jig_taso = [bi, rest_inv * center, (rest_inv.basis * Vector3.RIGHT).normalized(),
						_puussa(body_mi).affine_inverse() * _puussa(skeleton)]
				else:
					_jig.append([part, bi, rest_inv * center, jp, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, 0.0])
	var pts := []
	var jump := not _jig_valid
	# Pisteet vanhemman avaruudessa paikallisista muunnoksista: maailman koordinaateissa kaukana origosta (Titty Twister
	# -24000, 24000) float32 pyöristää n. 2 mm:iin, ja erotuksista laskettu kiihtyvyys kohisi (hyllyntä väreili n. 0,5 mm).
	var to_parent: Transform3D = transform * model.transform * skeleton.transform
	var par := get_parent() as Node3D
	var par_basis: Basis = par.global_basis if par != null else Basis()
	for j in _jig:
		var p: Vector3 = to_parent * (skeleton.get_bone_global_pose(j[1]) * (j[2] as Vector3))
		pts.append(p)
		jump = jump or p.distance_to(j[6]) > 1.0
	if jump:  # ensimmäinen ruutu tai teleportti: jousi lepoon
		for i in _jig.size():
			_jig[i][4] = Vector3.ZERO
			_jig[i][5] = Vector3.ZERO
			_jig[i][6] = pts[i]
			_jig[i][7] = Vector3.ZERO
		_jig_valid = true
		return
	var to_mesh := body_mi.global_basis.inverse()
	var any := false
	var steps := clampi(ceili(delta / JIGGLE_STEP), 1, 16)
	var osat := {}  # osa -> [siirtojen summa, summa puolen etumerkillä, jousia]
	for i in _jig.size():
		var j: Array = _jig[i]
		var prm: Dictionary = j[3]  # koon mukaan (iso rinta: matalampi taajuus, vapaampi vaakasuunta)
		var vel: Vector3 = (pts[i] - j[6]) / delta
		var acc: Vector3 = par_basis * ((vel - j[7]) / delta).limit_length(150.0)  # maailman suuntiin (painovoima pystyssä)
		j[6] = pts[i]
		j[7] = vel
		var side: float = prm.side
		acc = Vector3(acc.x * side, acc.y, acc.z * side)  # pienellä osalla pääosin pystysuunta
		# Pysty- ja vaakasuunnalle oma jäykkyys (maailman akselit: y = pysty); muilla osilla sama kumpaankin.
		var kv := pow(TAU * float(prm.hz), 2.0)
		var kh := pow(TAU * float(prm.hz_side), 2.0)
		var k := Vector3(kh, kv, kh)
		var c := Vector3(sqrt(kh), sqrt(kv), sqrt(kh)) * 2.0 * float(prm.zeta)
		var m: float = prm.max
		var x: Vector3 = j[4]
		var v: Vector3 = j[5]
		for s in steps:
			var r := Elastic.spring_step3(x, v, acc, k, c, delta / steps)
			x = r[0]
			v = r[1]
		if x.length() > 3.0 * m:
			x = x.limit_length(3.0 * m)
			v = Vector3.ZERO
		if x.length() < 1e-4 and v.length() < 1e-3:
			x = Vector3.ZERO
			v = Vector3.ZERO
		j[4] = x
		j[5] = v
		any = any or x != Vector3.ZERO
		var xl := x.length()
		var shown := x * (m * tanh(xl / m) / xl) if xl > 0.0 else Vector3.ZERO  # pehmeä raja: suurin siirto m
		var o: Array = osat.get(j[0], [Vector3.ZERO, Vector3.ZERO, 0])
		osat[j[0]] = [(o[0] as Vector3) + shown, (o[1] as Vector3) + shown * float(j[8]), int(o[2]) + 1]
	if any or not _jig_zero:
		for part: String in osat:
			var o: Array = osat[part]
			_set_jiggle(part, to_mesh * ((o[0] as Vector3) / float(o[2])))  # jousien keskiarvo
			if int(o[2]) > 1:
				_set_jiggle(part + "_ero", to_mesh * ((o[1] as Vector3) / float(o[2])))  # puoliero: vasen +, oikea -
		if not _jig_taso.is_empty():
			_set_jiggle_taso()
	_jig_zero = not any


## Taso rintojen välissä verkon avaruudessa (rintakehän luun mukana), jaettuna sulautusleveydellä JIG_SAUMA: varjostin
## ja tupsut.gd skin_point saavat pisteen puolen suoraan (dot(p, xyz) + w, rajattu -1..1; vasen +, oikea -).
func _set_jiggle_taso() -> void:
	var m: Transform3D = (_jig_taso[3] as Transform3D) * skeleton.get_bone_global_pose(_jig_taso[0])
	var c: Vector3 = m * (_jig_taso[1] as Vector3)
	var n: Vector3 = (m.basis * (_jig_taso[2] as Vector3)).normalized() / JIG_SAUMA
	jig_taso = Vector4(n.x, n.y, n.z, -n.dot(c))
	body_mat.set_shader_parameter("jiggle_rinta_taso", jig_taso)
	for mt: ShaderMaterial in jig_mats:
		mt.set_shader_parameter("jiggle_rinta_taso", jig_taso)


## Solmun muunnos hahmon avaruudessa paikallisista muunnoksista (ei maailman koordinaateista: kaukana origosta float32
## pyöristää n. 2 mm:iin, ks. _update_jiggle).
func _puussa(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var k: Node = n
	while k != null and k != self:
		if k is Node3D:
			t = (k as Node3D).transform * t
		k = k.get_parent()
	return t


## Hyllyntä lepoon (LOD, teleportti, asennon vaihto): uniformit nollaan ja jousi alkaa alusta.
func _reset_jiggle() -> void:
	_jig_valid = false
	if heilunta != null:
		heilunta.nollaa()
	if _jig_zero:
		return
	_jig_zero = true
	for part in Elastic.JIGGLE:
		_set_jiggle(part, Vector3.ZERO)
		if Elastic.JIGGLE[part].has("pari"):
			_set_jiggle(part + "_ero", Vector3.ZERO)


## Hyllynnän siirto ihoon (body_mat) ja sen mukana liikkuviin vaatteisiin (jig_mats: MPFB:n tiukka yläosa).
func _set_jiggle(part: String, v: Vector3) -> void:
	jig_u[part] = v
	body_mat.set_shader_parameter("jiggle_" + part, v)
	for m: ShaderMaterial in jig_mats:
		m.set_shader_parameter("jiggle_" + part, v)


func _tint(mi: MeshInstance3D, color: Color) -> void:
	var m := mi.mesh.surface_get_material(0)
	if m is StandardMaterial3D:
		var d: StandardMaterial3D = m.duplicate()
		d.albedo_color = color * 1.6
		mi.material_override = d


## Animaatiot kerran: vain kierrot (ja lantion paikka), jotta mittasuhteet eivät vääristy.
## Godot poistaa tuonnissa nimistä _Loop-päätteen ja asettaa silmukan itse (esim. "Walk").
static func _library() -> AnimationLibrary:
	if _lib != null:
		return _lib
	var scene: Node = load(ANIM_FILE).instantiate()
	var ap: AnimationPlayer = scene.find_children("*", "AnimationPlayer")[0]
	var src := ap.get_animation_library("")
	var lib := AnimationLibrary.new()  # valmiina vasta lopussa: toinen säie ei saa nähdä keskeneräistä kirjastoa
	for n in src.get_animation_list():
		var a: Animation = src.get_animation(n).duplicate(true)
		for t in range(a.get_track_count() - 1, -1, -1):
			var ty := a.track_get_type(t)
			var path := str(a.track_get_path(t))
			if ty == Animation.TYPE_SCALE_3D or (ty == Animation.TYPE_POSITION_3D and not path.ends_with(":pelvis")):
				a.remove_track(t)
		if n == "Fixing_Kneeling":
			Polviasento.korjaa(a, scene.find_children("*", "Skeleton3D")[0])
		lib.add_animation(n, a)
	scene.free()
	_lib = lib
	return _lib


## Vartalomesh, jonka verteksiväri kertoo vaateluokan (painavimman luun mukaan).
const NIPPLE_MALE := Vector2(0.098, 1.31)
const BUST_CENTER := Vector2(0.082, 1.32)  # rinnan etupinnan näkyvä keskikohta lepoasennossa (naisen malli)


## Nännin paikka lepoasennon koordinaateissa (UV2) ja pinnan venymä sen ympärillä: [paikka, metriikka]. Naisella
## paikka on rinnan kärki (muotoillun verkon uloin piste rinnan korkeudella), miehellä NIPPLE_MALE. Metriikka (m.x, m.y,
## m.z) kertoo, kuinka pitkä lepoasennon siirtymä (dx, dy) on muotoillulla pinnalla: d² = m.x·dx² + 2·m.y·dx·dy + m.z·dy².
## Se sovitetaan pienimmän neliösumman tasona P ≈ P0 + A·dx + B·dy kärjen ympäristön pisteisiin (m = A·A, A·B, B·B).
## Tulos talteen verkkoon.
static func _nipple_fit(mesh: Mesh, female: bool) -> Array:
	var key := "nipple_fit_f" if female else "nipple_fit_m"
	if mesh.has_meta(key):
		return mesh.get_meta(key)
	var arrs := mesh.surface_get_arrays(0)
	var sv: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
	var ru: PackedVector2Array = arrs[Mesh.ARRAY_TEX_UV2]
	var pos := NIPPLE_MALE
	if female:
		var best := -1
		for k in sv.size():
			if sv[k].x > 0.02 and sv[k].y > 1.2 and sv[k].y < 1.45 and (best < 0 or sv[k].z > sv[best].z):
				best = k
		# Uloin piste on isoilla rinnoilla alareunassa: nänni sen ja rinnan etupinnan keskikohdan (BUST_CENTER, sama
		# kuin bikinikupin keskus varjostimessa) väliin, lähemmäs keskikohtaa.
		pos = Vector2(absf(ru[best].x), ru[best].y).lerp(BUST_CENTER, 0.65) if best >= 0 else BUST_CENTER
	# Normaaliyhtälöt [1, dx, dy]: 3 x 3 -matriisi ja oikea puoli kullekin koordinaatille.
	var n := 0
	var sx := 0.0
	var sy := 0.0
	var sxx := 0.0
	var sxy := 0.0
	var syy := 0.0
	var bp := Vector3.ZERO
	var bx := Vector3.ZERO
	var by := Vector3.ZERO
	for k in sv.size():
		if sv[k].x <= 0.0 or sv[k].z <= 0.0:
			continue  # vain oikea etupuoli (vasen on peilikuva)
		var d := ru[k] - pos
		if d.length() > 0.05:
			continue
		n += 1
		sx += d.x
		sy += d.y
		sxx += d.x * d.x
		sxy += d.x * d.y
		syy += d.y * d.y
		bp += sv[k]
		bx += sv[k] * d.x
		by += sv[k] * d.y
	var metric := Vector3(1, 0, 1)
	var m := Basis(Vector3(n, sx, sy), Vector3(sx, sxx, sxy), Vector3(sy, sxy, syy))
	if n >= 6 and absf(m.determinant()) > 1e-12:
		var inv := m.inverse()
		# Ratkaisu koordinaatti kerrallaan: (P0, A, B) = inv · (Σp, Σp·dx, Σp·dy).
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		for c in 3:
			var sol := inv * Vector3(bp[c], bx[c], by[c])
			a[c] = sol.y
			b[c] = sol.z
		metric = Vector3(a.dot(a), a.dot(b), b.dot(b))
	var fit := [pos, metric]
	mesh.set_meta(key, fit)
	return fit


## Nännien pintapalat (vasen ja oikea): tiheä kiekko vartalon pinnalla nännin ympärillä. Jokainen piste lasketaan
## vartalon kolmiosta, jonka sisään sen lepoasennon paikka (UV2) osuu: paikka, normaali ja muut tiedot painopistein,
## luupainot lähimmältä kulmalta. Lepopaikka on tarkka, joten varjostin värittää palan samoin kuin ihon sen alla
## (nännipiha, tatuointi, vaate) ja nostaa sen nupiksi normaalin suuntaan. Kiekon säteet ovat todellisia metrejä
## pinnalla (metriikka, ks. _nipple_fit). Tulos talteen verkkoon.
static func _nipple_patch(mesh: Mesh, pos: Vector2, metric: Vector3, r: float, female: bool) -> ArrayMesh:
	var key := "nipple_patch_f" if female else "nipple_patch_m"
	if mesh.has_meta(key):
		return mesh.get_meta(key)
	var src := mesh.surface_get_arrays(0)
	var sv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var sn: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var st: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
	var sc: PackedColorArray = src[Mesh.ARRAY_COLOR]
	var su: PackedVector2Array = src[Mesh.ARRAY_TEX_UV]
	var ru: PackedVector2Array = src[Mesh.ARRAY_TEX_UV2]
	var sb: PackedInt32Array = src[Mesh.ARRAY_BONES]
	var sw: PackedFloat32Array = src[Mesh.ARRAY_WEIGHTS]
	var c0: PackedFloat32Array = src[Mesh.ARRAY_CUSTOM0]
	var c1: PackedByteArray = src[Mesh.ARRAY_CUSTOM1]
	var si: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var wpv := sb.size() / sv.size()
	# Todellinen siirtymä (metrit) -> lepoasennon siirtymä: metriikan Cholesky M = L·Lᵀ, q = L⁻ᵀ·p.
	var l11 := sqrt(maxf(metric.x, 1e-6))
	var l21 := metric.y / l11
	var l22 := sqrt(maxf(metric.z - l21 * l21, 1e-6))
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var ot := PackedFloat32Array()
	var oc := PackedColorArray()
	var ou := PackedVector2Array()
	var ou2 := PackedVector2Array()
	var ob := PackedInt32Array()
	var ow := PackedFloat32Array()
	var o0 := PackedFloat32Array()
	var o1 := PackedByteArray()
	var oi := PackedInt32Array()
	var rings := 7
	var segs := 24
	for side in [1.0, -1.0]:
		var cen := Vector2(pos.x * side, pos.y)
		# Ehdokaskolmiot: etupuolella (lepo-z > 0) ja kiekon lähellä.
		var tris: Array = []
		for t in range(0, si.size(), 3):
			var ok := true
			for k in 3:
				var vi := si[t + k]
				if c0[vi * 4] <= 0.0 or ru[vi].distance_to(cen) > 0.09:
					ok = false
					break
			if ok:
				tris.append(t)
		var base := ov.size()
		for ring in rings + 1:
			for sg in (segs if ring > 0 else 1):
				var rho := r * 1.15 * ring / rings
				var ph := TAU * sg / segs
				var px := rho * cos(ph)
				var py := rho * sin(ph)
				var qy := py / l22
				var q := Vector2((px - l21 * qy) / l11 * side, qy)
				var rp := cen + q
				# Kolmio, jonka sisään lepopiste osuu (painopistekoordinaatit UV2:ssa); muuten lähin.
				var best_t := -1
				var bw := Vector3.ZERO
				var best_out := INF
				for t in tris:
					var a := ru[si[t]]
					var b := ru[si[t + 1]]
					var c := ru[si[t + 2]]
					var den := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
					if absf(den) < 1e-12:
						continue
					var w0 := ((b.y - c.y) * (rp.x - c.x) + (c.x - b.x) * (rp.y - c.y)) / den
					var w1 := ((c.y - a.y) * (rp.x - c.x) + (a.x - c.x) * (rp.y - c.y)) / den
					var w := Vector3(w0, w1, 1.0 - w0 - w1)
					var out := maxf(0.0, -minf(w.x, minf(w.y, w.z)))
					if out < best_out:
						best_out = out
						best_t = t
						bw = w
						if out == 0.0:
							break
				if best_t < 0:
					continue
				var i0 := si[best_t]
				var i1 := si[best_t + 1]
				var i2 := si[best_t + 2]
				var nrm := (sn[i0] * bw.x + sn[i1] * bw.y + sn[i2] * bw.z).normalized()
				ov.append(sv[i0] * bw.x + sv[i1] * bw.y + sv[i2] * bw.z + nrm * 0.0004)  # hieman ihon päällä: ei välkettä
				on.append(nrm)
				ou.append(su[i0] * bw.x + su[i1] * bw.y + su[i2] * bw.z)
				ou2.append(rp)
				var near := i0 if bw.x >= bw.y and bw.x >= bw.z else (i1 if bw.y >= bw.z else i2)
				oc.append(sc[near])
				for k in 4:
					ot.append(st[near * 4 + k])
					o0.append(c0[i0 * 4 + k] * bw.x + c0[i1 * 4 + k] * bw.y + c0[i2 * 4 + k] * bw.z)
					o1.append(c1[near * 4 + k])
				for k in wpv:
					ob.append(sb[near * wpv + k])
					ow.append(sw[near * wpv + k])
		# Kolmiot: keskipisteen viuhka ja renkaat. Etupinta kiertää Godotissa myötäpäivään (ristitulo normaalia vastaan).
		var quad := func(a: int, b: int, c: int) -> void:
			if (ov[b] - ov[a]).cross(ov[c] - ov[a]).dot(on[a]) > 0.0:
				oi.append_array([a, c, b])
			else:
				oi.append_array([a, b, c])
		if ov.size() - base != 1 + rings * segs:
			continue  # jokin piste jäi löytymättä: tälle puolelle ei palaa
		for sg in segs:
			quad.call(base, base + 1 + sg, base + 1 + (sg + 1) % segs)
		for ring in range(1, rings):
			var r0 := base + 1 + (ring - 1) * segs
			var r1 := r0 + segs
			for sg in segs:
				var s2 := (sg + 1) % segs
				quad.call(r0 + sg, r1 + sg, r1 + s2)
				quad.call(r0 + sg, r1 + s2, r0 + s2)
	var out_mesh := ArrayMesh.new()
	if not oi.is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = ov
		arr[Mesh.ARRAY_NORMAL] = on
		arr[Mesh.ARRAY_TANGENT] = ot
		arr[Mesh.ARRAY_COLOR] = oc
		arr[Mesh.ARRAY_TEX_UV] = ou
		arr[Mesh.ARRAY_TEX_UV2] = ou2
		arr[Mesh.ARRAY_BONES] = ob
		arr[Mesh.ARRAY_WEIGHTS] = ow
		arr[Mesh.ARRAY_CUSTOM0] = o0
		arr[Mesh.ARRAY_CUSTOM1] = o1
		arr[Mesh.ARRAY_INDEX] = oi
		var fmt: int = (mesh as ArrayMesh).surface_get_format(0)
		out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			(fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			| (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	mesh.set_meta(key, out_mesh)
	return out_mesh


static func _clothed_mesh(kind: String, mesh: Mesh, skin: Skin, skel: Skeleton3D, stripes: bool,
		shape := {}) -> ArrayMesh:
	var key := "%s/%s/%s" % [kind, stripes, shape]
	var shaped := false
	for k in shape:
		shaped = shaped or (k != "anat" and k != "anat_arch" and absf(shape[k]) > 0.001)
	var live: ArrayMesh = Lukko.hae_heikko(_meshes, key)
	if live != null:
		return live
	var cache := _cache_path(key)
	var cached := _lue_valimuisti(cache, key)
	if cached != null and cached.get_surface_count() == mesh.get_surface_count():
		Lukko.aseta(_meshes, key, weakref(cached))
		return cached
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var fmt: int = (mesh as ArrayMesh).surface_get_format(s)
		var src_count: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()  # LOD-indeksien muoto
		if kind == "female" and shape.get("bust", 0.0) > 1.4:
			_subdivide_bust(arr, shape.bust)
		if kind != "female" and (shape.get("belly", 0.0) >= 0.6 or shape.get("sag", 0.0) > 0.0):
			_subdivide_belly(arr, shape, 1)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / verts.size()
		var cols := PackedColorArray()
		cols.resize(verts.size())
		var vbone := PackedStringArray()
		vbone.resize(verts.size())
		for v in verts.size():
			var best := 0
			for k in per:
				if weights[v * per + k] > weights[v * per + best]:
					best = k
			var bind := bones[v * per + best]
			var bone := str(skin.get_bind_name(bind))
			if bone == "":
				bone = skel.get_bone_name(skin.get_bind_bone(bind))
			vbone[v] = bone
			var cat := _category(bone)
			if cat == 2 and shape.get("belly", 0.0) > 0.0 and verts[v].y > 0.88:
				# Maha roikkuu vyön yli: pullistuva osa on paitaa, ei housuja.
				if _shape_offset(verts[v], {"belly": shape.belly, "sag": shape.get("sag", 0.0)}).length() > 0.012:
					cat = 1
			var stripe := 0.0
			if stripes:
				# Raita-alue (reuna ja raidan paikka lasketaan fragmentissa lepoasennon normaalista: verteksikohtainen
				# kynnys interpoloituna antoi hihoihin ja olkapäille teräviä sirpaleita).
				if bone.begins_with("thigh") or bone.begins_with("calf") or bone.begins_with("upperarm") or bone.begins_with("lowerarm"):
					stripe = 1.0
			# B = etupuoli (vetoketju vain edessä).
			# A = lepoasennon normaalin x (tuulipuvun terävät sivuraidat).
			cols[v] = Color(cat / 4.0, stripe, 1.0 if verts[v].z > 0.0 else 0.0, 0.5 + 0.5 * norms[v].x)
		arr[Mesh.ARRAY_COLOR] = cols
		# UV2 = lepoasennon paikka (x, y): tuulipuvun kuviot pikselintarkasti, vartalon muodosta riippumatta.
		var rest := PackedVector2Array()
		rest.resize(verts.size())
		for v in verts.size():
			rest[v] = Vector2(verts[v].x, verts[v].y)
		arr[Mesh.ARRAY_TEX_UV2] = rest
		if kind == "female":
			_chest_weights(arr, skin, skel, per)
		# CUSTOM0 = lepoasennon syvyys z ja normaalin y ja z (UV2:n ja värin A:n lisäksi): lappubikinit lasketaan
		# vartalon pinnalla (kulma vartalon ympäri, pinnan suunta), ks. character.gdshader bikini_sd.
		var joints := {}
		for i in skin.get_bind_count():
			var jn := str(skin.get_bind_name(i))
			if jn == "":
				jn = skel.get_bone_name(skin.get_bind_bone(i))
			joints[jn] = skin.get_bind_pose(i).affine_inverse().origin
		var amask := PackedByteArray()  # CUSTOM1.a: anatomiamaski (alue*16 + voimakkuus), 0 = ei vaikutusta
		amask.resize(verts.size())
		if shape.get("anat", 0.0) > 0.5:
			Anatomia.deform({"kind": kind, "arr": arr, "vbone": vbone, "joints": joints, "shape": shape, "mask": amask})
			verts = arr[Mesh.ARRAY_VERTEX]  # moduulit voivat siirtää pisteitä (lepoasento, ennen _reshapea)
			norms = arr[Mesh.ARRAY_NORMAL]
		var rest3 := PackedFloat32Array()
		rest3.resize(verts.size() * 4)
		# CUSTOM1 = hyllyntäpainot (Elastic.jiggle_weights): r rinta, g vatsa, b pakara ja reiden yläosa.
		var jig := PackedByteArray()
		jig.resize(verts.size() * 4)
		for v in verts.size():
			rest3[v * 4] = verts[v].z
			rest3[v * 4 + 1] = norms[v].y
			rest3[v * 4 + 2] = norms[v].z
			var bw: float = _bust(verts[v], shape.get("bust", 0.0)).weight if kind == "female" else 0.0
			# w = painumaraja (Elastic): pehmeä osa painuu kontaktissa korkeintaan tämän verran, luinen ei lainkaan.
			rest3[v * 4 + 3] = Elastic.limit(vbone[v], verts[v], norms[v], shape, joints, bw)
			var jw := Elastic.jiggle_weights(verts[v], bw, shape)
			jig[v * 4] = roundi(jw.x * 255.0)
			jig[v * 4 + 1] = roundi(jw.y * 255.0)
			jig[v * 4 + 2] = roundi(jw.z * 255.0)
			jig[v * 4 + 3] = amask[v]
		if shaped:
			_reshape(arr, shape)
		for c in [Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			arr[c] = null  # muita lisäkanavia ei tarvita
		arr[Mesh.ARRAY_CUSTOM0] = rest3
		arr[Mesh.ARRAY_CUSTOM1] = jig
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], _source_lods(kind, mesh, s, src_count),
			(fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			| (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	Lukko.aseta(_meshes, key, weakref(out))  # heikko: Vaalan hahmojen vartalot vapautuvat Vaalan mukana (levyvälimuisti lataa)
	if kind != "female" and shape.get("belly", 0.0) > 0.0:
		_hem_front(out)  # metatieto tallentuu välimuistiin
	DirAccess.make_dir_recursive_absolute(MESH_CACHE)
	ResourceSaver.save(out, cache)
	return out


## Miehen paidan etuhelma (lepo, x/y): verteksiluokka (paita 1 / housut 2: spine / pelvis ja mahan pullistuma) vaihtuu
## kolmioittain, joten raja oli sahalaitainen (#T, #06-maha). Rajaksi valitaan sileä kaari y = a + k x^2, joka erottaa etupuolen
## paitapisteet (yläpuolelle) ja housupisteet (alapuolelle) suurimmalla marginaalilla: jokaiselle k:lle sallittu a-väli on
## [max(housu y - k x^2), min(paita y - k x^2)], ja valitaan k, jolla väli on levein (a = välin keskikohta). Verkon rivit ovat
## 2-8 cm:n välein, joten kaari, joka on kaikkien pisteiden kanssa samaa mieltä, on yhtä oikea kuin verkko, mutta sileä.
## Varjostin (hem_front) värittää sen mukaan; verteksiluokat (pöyhennys, kontaktipeili) eivät muutu. Tulos mesh-metana (välimuisti).
static func _hem_front(mesh: Mesh) -> Vector2:
	if mesh.has_meta("hem_front"):
		return mesh.get_meta("hem_front")
	var up := PackedVector2Array()  # paita: (x^2, y)
	var dn := PackedVector2Array()  # housut
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
		var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var c0: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
		if uv2.is_empty() or col.is_empty() or c0.is_empty():
			continue
		for v in uv2.size():
			var r := uv2[v]
			if c0[v * 4] < 0.02 or absf(r.x) > 0.24 or r.y < 0.85 or r.y > 1.2:
				continue
			var cat := roundi(col[v].r * 4.0)
			if cat == 1:
				up.append(Vector2(r.x * r.x, r.y))
			elif cat == 2:
				dn.append(Vector2(r.x * r.x, r.y))
	var res := Vector2(-1.0, 0.0)
	if up.is_empty() or dn.is_empty():
		mesh.set_meta("hem_front", res)
		return res
	var best := -INF
	for i in range(-300, 401):
		var k := i * 0.01
		var lo := -INF
		var hi := INF
		for q in dn:
			lo = maxf(lo, q.y - k * q.x)
		for q in up:
			hi = minf(hi, q.y - k * q.x)
		if hi - lo > best + 1e-6:
			best = hi - lo
			res = Vector2(0.5 * (lo + hi), k)
	mesh.set_meta("hem_front", res)
	return res


## Naismallin rinnat: alaosa seuraa mallissa nikamaa spine_02 ja yläosa spine_03, ja raja kulkee rintojen poikki, joten
## asennon selkä puristaa rintoihin poimun. Rintojen alue sidotaan rintakehään (spine_03) niin, että painojen vaihto
## tapahtuu rinnan alapuolella tasaisella kylkikaarella (y 1,17–1,25).
static func _chest_weights(arr: Array, skin: Skin, skel: Skeleton3D, per: int) -> void:
	var chest := -1
	for b in skin.get_bind_count():
		var bn := str(skin.get_bind_name(b))
		if bn == "":
			bn = skel.get_bone_name(skin.get_bind_bone(b))
		if bn == "spine_03":
			chest = b
	if chest < 0:
		return
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	for v in verts.size():
		var p := verts[v]
		var t := smoothstep(1.17, 1.25, p.y) * (1.0 - smoothstep(1.4, 1.46, p.y)) * smoothstep(-0.02, 0.05, p.z)
		t *= 1.0 - smoothstep(0.15, 0.2, absf(p.x))
		if t <= 0.0:
			continue
		var acc := {}
		for k in per:
			var wk := weights[v * per + k] * (1.0 - t)
			if wk > 0.0:
				acc[bones[v * per + k]] = acc.get(bones[v * per + k], 0.0) + wk
		acc[chest] = acc.get(chest, 0.0) + t
		var keys: Array = acc.keys()
		keys.sort_custom(func(x, y): return acc[x] > acc[y])
		var total := 0.0
		for k in mini(per, keys.size()):
			total += acc[keys[k]]
		for k in per:
			bones[v * per + k] = keys[k] if k < keys.size() else 0
			weights[v * per + k] = acc[keys[k]] / total if k < keys.size() else 0.0
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights


## Vaatemeshien levyvälimuisti: laskenta (vartalon muoto verteksi kerrallaan GDScriptillä) vei käynnistyksestä 2,7 s
## 36 vartalolle. Tiedostonimessä on tämän skriptin lähdekoodin tiiviste (muutettu laskenta = uudet tiedostot) ja
## CACHE_VERSION: nosta sitä, jos vartalon laskenta muuttuu vientipaketissa, jossa lähdekoodia ei ole luettavissa.
const MESH_CACHE := "user://hahmot"
const CACHE_VERSION := 17
static var _cache_tag := ""


## Oma välimuisti (cache) tai vientiversiossa valmis (mesh_bundle.gd VALMIS/hahmot/<avaimen tiiviste>.res: leivottu
## samasta commitista, joten lähdekoodin tiivistettä ei tarvita; vientiversiossa lähdekoodia ei voi edes lukea).
static func _lue_valimuisti(cache: String, key: String) -> ArrayMesh:
	var polut := [cache]
	if MeshBundle.kayta_valmista():
		polut.append("%s/hahmot/%x.res" % [MeshBundle.VALMIS, key.hash() & 0xffffffff])
	for p: String in polut:
		if ResourceLoader.exists(p):
			var m := ResourceLoader.load(p, "ArrayMesh", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
			if m != null:
				return m
	return null


static func _cache_path(key: String) -> String:
	if _cache_tag == "":
		var src := FileAccess.get_file_as_string("res://scripts/character.gd")
		src += FileAccess.get_file_as_string("res://scripts/elastic.gd")  # rajat tulevat sieltä
		src += FileAccess.get_file_as_string("res://scripts/shoes.gd")  # kenkäverkot
		for af in Anatomia.FILES:  # anatomiamoduulit muuttavat verkon pisteitä ja maskia
			src += FileAccess.get_file_as_string("res://scripts/" + af)
		_cache_tag = "v%d_%x" % [CACHE_VERSION, src.hash() & 0xffffffff]
		# Vanhan version tiedostot pois.
		if DirAccess.dir_exists_absolute(MESH_CACHE):
			for f in DirAccess.get_files_at(MESH_CACHE):
				if not f.begins_with(_cache_tag + "_"):
					DirAccess.remove_absolute(MESH_CACHE.path_join(f))
	return MESH_CACHE.path_join("%s_%x.res" % [_cache_tag, key.hash() & 0xffffffff])


## Tuonnissa luodut LOD-tasot (generate_lods) alkuperäisestä pinnasta: vaatemesh pitää verteksien järjestyksen,
## joten samat indeksilistat kelpaavat. Ilman niitä jokainen hahmo piirtyi täysin kolmioin joka etäisyydellä ja
## jokaiseen varjokaskadiin (lavalla 2,6 M kolmiota).
## Topologia on sama kaikilla saman mallin vartaloilla, joten indeksit puretaan kerran mallia ja pintaa kohden.
static var _lods := {}


static func _source_lods(kind: String, mesh: Mesh, surface: int, vert_count: int) -> Dictionary:
	var key := "%s/%d" % [kind, surface]
	if Lukko.on(_lods, key):
		return Lukko.hae(_lods, key)
	var out := {}
	var sd: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), surface)
	for lod in sd.get("lods", []):
		var data: PackedByteArray = lod.index_data
		var idx := PackedInt32Array()
		if vert_count <= 65535:
			idx.resize(data.size() / 2)
			for i in idx.size():
				idx[i] = data.decode_u16(i * 2)
		else:
			idx = data.to_int32_array()
		out[float(lod.edge_length)] = idx
	Lukko.aseta(_lods, key, out)
	return out


## Muokkaa vartaloa lepoasennossa (T-asento, metrit, kasvot +Z). Pisteet siirtyvät pehmeästi,
## ja normaalit/tangentit käännetään siirtymän Jacobin matriisilla, jotta valaistus pysyy oikeana.
static func _reshape(arr: Array, shape: Dictionary) -> void:
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var tans: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT] if arr[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var h := 0.004
	for v in verts.size():
		var p := verts[v]
		var d := _shape_offset(p, shape)
		if d.length_squared() < 1e-10:
			continue
		# Jacobin matriisi eteenpäin erotuksin (d on jo laskettu): 4 _shape_offset-kutsua 7:n sijaan.
		var jx := (_shape_offset(p + Vector3(h, 0, 0), shape) - d) / h
		var jy := (_shape_offset(p + Vector3(0, h, 0), shape) - d) / h
		var jz := (_shape_offset(p + Vector3(0, 0, h), shape) - d) / h
		var m := Basis(Vector3(1, 0, 0) + jx, Vector3(0, 1, 0) + jy, Vector3(0, 0, 1) + jz)
		verts[v] = p + d
		if m.determinant() < 0.02:
			# Lähes litistyvä kohta: alkuperäinen normaali, paitsi rinnan pinnalla ellipsoidin normaali.
			var bu0: float = shape.get("bust", 0.0)
			if bu0 > 0.0:
				var b0 := _bust(p, bu0)
				if b0.weight > 0.0:
					norms[v] = norms[v].lerp(b0.normal, b0.weight).normalized()
			continue
		norms[v] = (m.inverse().transposed() * norms[v]).normalized()
		var bu: float = shape.get("bust", 0.0)
		if bu > 0.0:
			var b := _bust(p, bu)
			if b.weight > 0.0:
				norms[v] = norms[v].lerp(b.normal, b.weight).normalized()
		if tans.size() >= (v + 1) * 4:
			var t := (m * Vector3(tans[v * 4], tans[v * 4 + 1], tans[v * 4 + 2])).normalized()
			tans[v * 4] = t.x
			tans[v * 4 + 1] = t.y
			tans[v * 4 + 2] = t.z
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	if tans.size() > 0:
		arr[Mesh.ARRAY_TANGENT] = tans


## Isot rinnat (bust > 1,4): pohjamallin harva verkko tihennetään rinnan alueella ennen muotoilua, muuten iso
## ellipsoidi näkyy särmikkäänä ja lappubikinien reuna porrastuu. Kolmiot, joiden jokin kärki siirtyy rintamuodossa,
## jaetaan keskipisteistä neljään (kahdesti); naapurikolmiot jaetaan jaettujen särmien mukaan, jottei saumaan jää rakoa.
## Uusien pisteiden attribuutit ovat särmän päiden keskiarvoja (luupainoista vahvimmat).
static func _subdivide_bust(arr: Array, bu: float) -> void:
	_subdivide_where(arr, func(p: Vector3) -> bool: return _bust(p, bu).offset.length() > 0.002, 2)


## Iso maha (belly >= 0,6 tai sag): sama tihennys mahan alueella, yksi kierros (kaksi kasvatti pelaajan lantiokapselia
## 2 cm ja rikkoi halauksen). Pohjamallin rivit ovat 2,5 cm:n välein, ja maha venyttää ne huipun kohdalla 5 cm:n välein,
## joten tiukasti kaartuva alareuna ja huippu näkyivät siluetissa kulmikkaina (#K9). Janttu (0,55) jää harvaksi: hänen
## olkavartensa rako vatsaan (janttu.gd) on mitoitettu harvalle verkolle.
static func _subdivide_belly(arr: Array, shape: Dictionary, passes: int) -> void:
	var sh := {"belly": shape.get("belly", 0.0), "sag": shape.get("sag", 0.0)}
	_subdivide_where(arr, func(p: Vector3) -> bool: return p.z > -0.04 and _shape_offset(p, sh).length() > 0.002, passes)


## Tihennys: kolmiot, joiden jokin kärki täyttää ehdon moved(p), jaetaan keskipisteistä (passes kertaa).
static func _subdivide_where(arr: Array, moved_fn: Callable, passes: int) -> void:
	for _pass in passes:
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var moved := PackedByteArray()
		moved.resize(verts.size())
		for v in verts.size():
			moved[v] = 1 if moved_fn.call(verts[v]) else 0
		var mid := {}  # särmä (pienempi, suurempi indeksi) -> uuden pisteen indeksi
		var pairs := []
		for t in range(0, idx.size(), 3):
			if moved[idx[t]] + moved[idx[t + 1]] + moved[idx[t + 2]] == 0:
				continue
			for e in 3:
				var a := idx[t + e]
				var b := idx[t + (e + 1) % 3]
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not mid.has(key):
					mid[key] = verts.size() + pairs.size()
					pairs.append(key)
		if pairs.is_empty():
			return
		_append_midpoints(arr, pairs)
		var out := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var c := [idx[t], idx[t + 1], idx[t + 2]]
			var m := []
			var n := 0
			for e in 3:
				var key := Vector2i(mini(c[e], c[(e + 1) % 3]), maxi(c[e], c[(e + 1) % 3]))
				m.append(mid.get(key, -1))
				n += 1 if mid.has(key) else 0
			if n == 0:
				out.append_array(PackedInt32Array(c))
			elif n == 3:
				out.append_array(PackedInt32Array([c[0], m[0], m[2], m[0], c[1], m[1], m[2], m[1], c[2], m[0], m[1], m[2]]))
			else:
				# Kierretään niin, että ensimmäinen jaettu särmä on c0 -> c1 (kiertosuunta säilyy).
				var r := 0
				while m[r] < 0:
					r += 1
				var c0: int = c[r]
				var c1: int = c[(r + 1) % 3]
				var c2: int = c[(r + 2) % 3]
				var m0: int = m[r]
				var m1: int = m[(r + 1) % 3]
				var m2: int = m[(r + 2) % 3]
				if n == 1:
					out.append_array(PackedInt32Array([c0, m0, c2, m0, c1, c2]))
				elif m1 >= 0:
					out.append_array(PackedInt32Array([c0, m0, c2, m0, c1, m1, m0, m1, c2]))
				else:  # jaetut särmät c2 -> c0 ja c0 -> c1
					out.append_array(PackedInt32Array([c0, m0, m2, m0, c1, c2, m0, c2, m2]))
		arr[Mesh.ARRAY_INDEX] = out


static func _append_midpoints(arr: Array, pairs: Array) -> void:
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n0 := verts.size()
	var per := 0
	if arr[Mesh.ARRAY_BONES] != null:
		per = (arr[Mesh.ARRAY_BONES] as PackedInt32Array).size() / n0
	for ai in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR, Mesh.ARRAY_TANGENT]:
		if arr[ai] == null:
			continue
		var a: Variant = arr[ai]
		var w := 4 if ai == Mesh.ARRAY_TANGENT else 1
		for pr: Vector2i in pairs:
			for k in w:
				if ai == Mesh.ARRAY_TANGENT:
					a.append((a[pr.x * 4 + k] + a[pr.y * 4 + k]) * 0.5)
				elif ai == Mesh.ARRAY_NORMAL:
					a.append(((a[pr.x] + a[pr.y]) as Vector3).normalized())
				else:
					a.append((a[pr.x] + a[pr.y]) * 0.5)
		arr[ai] = a
	if per > 0:
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		for pr: Vector2i in pairs:
			var sum := {}
			for v in [pr.x, pr.y]:
				for k in per:
					var wk: float = wts[v * per + k]
					if wk > 0.0:
						sum[bones[v * per + k]] = sum.get(bones[v * per + k], 0.0) + wk * 0.5
			var keys := sum.keys()
			keys.sort_custom(func(x, y): return sum[x] > sum[y])
			var tot := 0.0
			for k in mini(per, keys.size()):
				tot += sum[keys[k]]
			for k in per:
				bones.append(keys[k] if k < keys.size() else 0)
				wts.append(sum[keys[k]] / tot if k < keys.size() else 0.0)
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = wts
	for ai in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
		if arr[ai] != null:
			arr[ai] = null  # _clothed_mesh laskee omat kanavansa uudelleen


## Rintamus (naismalli): pohjamallin pieni rinta ja sen alapuolinen poimu tasoitetaan ensin sileäksi rintakehäksi
## (muuten poimun ääriviiva näkyy uuden muodon läpi; vain rinnan alaosassa, yläpuolella tasoitus painaisi ryppyyn), ja sen jälkeen kummankin rinnan pinta pullistetaan ellipsoidin
## pinnalle pehmeällä maksimilla kuten maha: pyöreä ja täyteläinen muoto. Keskilinjalla puolet sulautetaan (paino
## sivun mukaan), jolloin väliin muodostuu sileä uurre. Rintakehän etupinta mitattu pohjamallista (z ≈ 0,105 rintojen
## alla, kaartuu taakse ylöspäin ja sivuille). Palauttaa siirtymän sekä ellipsoidin normaalin ja sen painon:
## tasoitus litistää pinnan, joten Jacobin muunnos ei anna sille käyttökelpoista normaalia (_reshape).
static func _bust(p: Vector3, bu: float) -> Dictionary:
	var out := {"offset": Vector3.ZERO, "normal": Vector3.ZERO, "weight": 0.0}
	var ax := absf(p.x)
	var flat_w := smoothstep(1.16, 1.22, p.y) * (1.0 - smoothstep(1.33, 1.38, p.y)) * (1.0 - smoothstep(0.14, 0.18, ax)) \
		* smoothstep(0.0, 0.04, p.z)
	var chest := 0.108 - 3.5 * pow(maxf(0.0, p.y - 1.3), 2.0) - 12.0 * pow(maxf(0.0, ax - 0.06), 2.0)
	var pf := p
	pf.z = lerpf(p.z, minf(p.z, chest), flat_w)
	for sx in [-1.0, 1.0]:
		var side := smoothstep(-0.025, 0.025, sx * p.x)
		if side <= 0.0:
			continue
		# Yli 1,4:n osa (e) kasvattaa ulkonemaa eteen eikä leveyttä: hoikalla isot rinnat (DD) ovat rintakehän levyiset
		# ja pyöreät, eivät leviä kylkien yli. Keskipiste siirtyy hieman eteen ja alas (paino), alareunan rajaus mukana.
		var e := maxf(bu - 1.4, 0.0)
		var b1 := bu - e
		var c := Vector3(sx * (0.085 - 0.006 * e), 1.295, 0.015 + 0.025 * e)
		var r := Vector3(0.075 + 0.012 * b1 - 0.008 * e, 0.068 + 0.01 * b1 + 0.002 * e, 0.06 + 0.045 * bu)
		var q := (pf - c) / r
		var ln := q.length()
		if ln > 0.001 and ln < 1.4:
			var k := 0.14  # pehmeä siirtymä ellipsoidin pinnalta ympäröivään ihoon (terävämpi teki reunaan piikkejä)
			var target := ln + 0.8 * k * log(1.0 + exp((1.0 - ln) / k))
			# Etupuoli vaakasuunnassa (ei pystykomponenttia): rinnan yläreunalla q osoittaa ylös, ja pelkkä q.z / ln
			# puolittaisi pullistuksen ja painaisi yläreunaan rypyn.
			var face := smoothstep(-0.3, 0.3, q.z / maxf(Vector2(q.x, q.z).length(), 0.001))
			var ymask := smoothstep(1.16, 1.22, p.y) * (1.0 - smoothstep(1.42, 1.48, p.y))
			var inflated := c + q * (target / ln) * r
			out.offset += (inflated - p) * face * ymask * side
			# Pinnalle päätyvä kohta (ln < 1): normaali ellipsoidin gradientista.
			var on_surf := face * ymask * side * (1.0 - smoothstep(0.9, 1.3, ln))
			if on_surf > 0.0:
				out.normal += (q / r).normalized() * on_surf
				out.weight += on_surf
	if out.weight > 0.0:
		out.normal = (out.normal as Vector3).normalized()
		out.weight = minf(out.weight, 1.0)
	return out


static func _shape_offset(p: Vector3, shape: Dictionary) -> Vector3:
	var off := Vector3.ZERO
	var ax := absf(p.x)
	var torso := (1.0 - smoothstep(0.2, 0.3, ax)) * smoothstep(0.85, 0.95, p.y) * (1.0 - smoothstep(1.5, 1.6, p.y))
	var belly: float = shape.get("belly", 0.0)
	if belly > 0.0:
		# Pyöreä ja pullea maha: vatsan pinta pullistetaan ellipsoidin pinnalle (pehmeä maksimi), edestä ja sivuilta täysin,
		# selästä ei lainkaan. Kehys (Elastic.belly_frame): keskipiste navan tasolla, alapuolisko lyhyempi (maha kaartuu
		# alhaalta vyön päälle, ei haaraan). sag (0..1, pelaaja): löllerömaha, yläosa ohenee (pehmeä rinnan alla) ja alareuna
		# roikkuu housunvyön yli.
		var sag: float = shape.get("sag", 0.0)
		var fr := Elastic.belly_frame(shape)
		var c: Vector3 = fr.c
		var r: Vector3 = fr.r
		if p.y < c.y:
			r.y = fr.r_lo  # epäsymmetrinen: molemmilla puoliskoilla pystysuora tangentti päiväntasaajalla (C1)
		var y_lo: float = fr.y_lo
		var q := (p - c) / r
		var ln := q.length()
		if ln > 0.001 and ln < 1.3:
			# Pehmeä, aidosti kasvava kuvaus (kulmakerroin 0.2..1), ettei pinta litisty eikä käänny.
			var k := 0.1
			var target := ln + 0.8 * k * log(1.0 + exp((1.0 - ln) / k))
			var face := smoothstep(-0.7, 0.1, q.z / ln)
			# anatomia D: yläreuna ohenee jo rinnan alla (osittain 1,25..1,42), jotta pallo ei jää rintalihasten päälle ledjeksi;
			# pelaajalla ohennus edessä 1,0..1,38 (pitkä liukuma rinnasta huippuun: ilman sitä pallon yläreuna jäi rinnan alle
			# kynnykseksi), kyljissä ennallaan 0,95..1,28 (kylki ei levene: halauksen kämmen selän ja kyljen välissä).
			var thin := lerpf(smoothstep(1.25 - 0.3 * sag, 1.42 - 0.14 * sag, p.y), smoothstep(1.25 - 0.25 * sag, 1.42 - 0.04 * sag, p.y),
				smoothstep(0.3, 0.8, q.z / ln))
			var ymask := smoothstep(y_lo - 0.03, y_lo + 0.05, p.y) * (1.0 - (0.7 + 0.28 * sag) * thin) * (1.0 - smoothstep(1.4, 1.5, p.y))
			var wgt := face * ymask * (1.0 - smoothstep(0.24, 0.32, ax))
			var inflated := c + q * (target / ln) * r
			off += (inflated - p) * wgt
			if sag > 0.0:
				# Roikkuva alareuna: painovoima vetää alaosaa eteen. Leveä liukuma (7 cm) ja vain eteen: 4 cm:n kapea eteen-alas-veto
				# teki alareunaan 84°:n kulman siluettiin (#K9).
				var hang := exp(-pow((p.y - (y_lo + 0.03)) / 0.07, 2.0)) * wgt * smoothstep(0.0, 0.1, p.z + 0.05)
				off.z += 0.03 * sag * hang
				# Pehmeä maha valuu kokonaisuutena alas (ihonalainen rasva): huippu navan alle, napa pysyy paikallaan. Ei taitteessa,
				# ettei alareuna valu haaraan.
				off.y -= 0.02 * sag * wgt * smoothstep(y_lo, y_lo + 0.1, p.y)
	var bulk: float = shape.get("bulk", 0.0)
	if bulk != 0.0:
		off.x += p.x * 0.2 * bulk * torso
		off.z += (p.z + 0.02) * 0.16 * bulk * torso
		var arm := smoothstep(0.2, 0.3, ax) * smoothstep(1.25, 1.35, p.y)
		var arm_in := 1.0 - smoothstep(0.52, 0.64, ax)  # ranteet ja kädet ennallaan
		off.y += (p.y - 1.45) * 0.4 * bulk * arm * arm_in
		off.z += (p.z + 0.06) * 0.4 * bulk * arm * arm_in
		var leg := (1.0 - smoothstep(0.88, 0.98, p.y)) * smoothstep(0.12, 0.22, p.y) * smoothstep(0.0, 0.06, ax)
		var cx := signf(p.x) * 0.11
		off.x += (p.x - cx) * 0.24 * bulk * leg
		off.z += (p.z + 0.04) * 0.24 * bulk * leg
	var mu: float = shape.get("muscle", 0.0)
	if mu < 0.0:
		var m := -mu
		var torso_x := 1.0 - smoothstep(0.24, 0.32, ax)
		# Olkapäät (hartialihas): käsivarren tyvi kohti käsivarren akselia ja sisemmäs.
		var delt := exp(-pow((ax - 0.2) / 0.1, 2.0)) * exp(-pow((p.y - 1.48) / 0.11, 2.0))
		off.y += (1.45 - p.y) * 0.75 * m * delt
		off.z += (-0.06 - p.z) * 0.55 * m * delt
		off.x -= signf(p.x) * 0.045 * m * delt
		# Niskan ja hartioiden väliset epäkäslihakset alemmas.
		var trap := smoothstep(0.04, 0.1, ax) * (1.0 - smoothstep(0.16, 0.24, ax)) * exp(-pow((p.y - 1.54) / 0.06, 2.0))
		off.y -= 0.035 * m * trap
		# Rintalihakset litteämmiksi.
		var pec := smoothstep(0.02, 0.08, p.z) * exp(-pow((p.y - 1.36) / 0.08, 2.0)) * torso_x
		off.z -= (p.z - 0.02) * 0.6 * m * pec
		# Selkälihakset ja kyljet.
		var lat := exp(-pow((p.y - 1.3) / 0.13, 2.0)) * torso_x * smoothstep(0.06, 0.16, ax)
		off.x -= p.x * 0.14 * m * lat
		off.z -= (p.z + 0.02) * 0.2 * m * lat * (1.0 - smoothstep(-0.05, 0.02, p.z))
		# Käsivarret ohuemmiksi (ranteet ja kädet ennallaan).
		var arm := smoothstep(0.2, 0.3, ax) * smoothstep(1.3, 1.36, p.y) * (1.0 - smoothstep(0.52, 0.64, ax))
		off.y += (1.45 - p.y) * 0.45 * m * arm
		off.z += (-0.065 - p.z) * 0.45 * m * arm
		# Yläselkä (takaolkapäät ja lapojen seutu) litteämmäksi: ei kyttyrää.
		var upper_back := (1.0 - smoothstep(-0.08, -0.03, p.z)) * exp(-pow((p.y - 1.4) / 0.12, 2.0)) * (1.0 - smoothstep(0.26, 0.34, ax))
		off.z += (-0.06 - p.z) * 0.5 * m * upper_back
		# Pakarat ja reidet.
		var glute := (1.0 - smoothstep(-0.1, -0.04, p.z)) * exp(-pow((p.y - 0.9) / 0.1, 2.0)) * (1.0 - smoothstep(0.2, 0.26, ax))
		off.z += (-0.07 - p.z) * 0.4 * m * glute
		var leg := (1.0 - smoothstep(0.86, 0.96, p.y)) * smoothstep(0.14, 0.24, p.y) * smoothstep(0.0, 0.06, ax)
		var lcx := signf(p.x) * 0.11
		off.x += (lcx - p.x) * 0.16 * m * leg
		off.z += (-0.04 - p.z) * 0.16 * m * leg
	var cu: float = shape.get("curves", 0.0)
	if cu > 0.0:
		# Tiimalasi: kapea vyötärö, leveämmät lantiot ja pyöreämmät pakarat, hieman täyteläisempi rintamus.
		var tx := 1.0 - smoothstep(0.22, 0.3, ax)
		var waist := exp(-pow((p.y - 1.1) / 0.07, 2.0)) * tx
		off.x -= p.x * 0.16 * cu * waist
		off.z -= (p.z + 0.01) * 0.1 * cu * waist
		var hips := exp(-pow((p.y - 0.93) / 0.08, 2.0)) * (1.0 - smoothstep(0.26, 0.34, ax))
		off.x += p.x * 0.16 * cu * hips
		var seat := (1.0 - smoothstep(-0.08, -0.02, p.z)) * exp(-pow((p.y - 0.9) / 0.08, 2.0)) * (1.0 - smoothstep(0.2, 0.26, ax))
		off.z -= 0.03 * cu * seat
		var bust := smoothstep(0.0, 0.06, p.z) * exp(-pow((p.y - 1.34) / 0.07, 2.0)) * (1.0 - smoothstep(0.16, 0.22, ax))
		off.z += 0.025 * cu * bust
	var bu: float = shape.get("bust", 0.0)
	if bu > 0.0:
		# Rintamus (naismalli): ks. _bust.
		off += _bust(p, bu).offset
	var sh: float = shape.get("shoulders", 0.0)
	if sh != 0.0:
		var band := exp(-pow((p.y - 1.44) / 0.1, 2.0))
		off.x += p.x * 0.13 * sh * band * (1.0 - smoothstep(0.25, 0.35, ax))
		off.x += signf(p.x) * 0.035 * sh * smoothstep(0.25, 0.35, ax) * smoothstep(1.3, 1.38, p.y)
		off.z += (p.z + 0.02) * 0.1 * sh * band * (1.0 - smoothstep(0.25, 0.35, ax))
		# Leveät selkälihakset (V-muoto) kylkien yläosassa.
		var lats := exp(-pow((p.y - 1.3) / 0.12, 2.0)) * (1.0 - smoothstep(0.24, 0.32, ax)) * smoothstep(0.06, 0.16, ax)
		off.x += p.x * 0.2 * sh * lats
		off.z += (p.z + 0.02) * 0.15 * sh * lats * (1.0 - smoothstep(-0.05, 0.02, p.z))
	return off


static func _category(bone: String) -> int:
	if bone.begins_with("spine") or bone.begins_with("clavicle") or bone.begins_with("upperarm") or bone.begins_with("lowerarm"):
		return 1
	if bone == "pelvis" or bone.begins_with("thigh") or bone.begins_with("calf") or bone == "root":
		return 2
	if bone.begins_with("foot") or bone.begins_with("ball"):
		return 3
	return 0
