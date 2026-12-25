extends Node3D
## Kiuaskivien keruu (scripts/kivet_game.gd) rannalla ilman koko pihaa: kivilajit ja sinkkisanko lähikuvina, sangon ladonnan
## päällekkäisyydet oikeista verkoista, pelin vaiheet ja säännöt, käden asennot (NIVEL_LOKI=1) ja läpimenot.
## aja.sh tscn tools/testit/kivet_peli.tscn [--osa=mallit | --osa=kadet]
## Tarkistaa: kivien mitat, sangon kivet eivät mene toistensa eivätkä pellin läpi, tähtäin valitsee kiven, kivi nousee käteen ja on
## ruudulla riittävän iso, hyvä kivi menee sankoon ja laskuri kasvaa, kelvoton kivi sangossa kaivetaan pois ja heitetään, heitto
## päätyy järveen, neljäs saman kokoinen ei mahdu, peli valmistuu kolmella isolla ja kolmella pienellä, käsi on kiven pinnassa
## (ei läpi, ei irti) ja läpimenoja ei ole.

const B := preload("res://scripts/build.gd")
const Kivi := preload("res://scripts/kiuaskivi.gd")
const KivetGame := preload("res://scripts/kivet_game.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Auto := preload("res://tools/testit/kivet_auto.gd")
const KALTEVUUS := 0.05  # ranta viettää järvelle (+Z)
const VESI_Z := 5.0
const SORMET := ["index", "middle", "ring", "pinky", "thumb"]

var vikoja := 0
var out := "user://kivet_peli"
var g: Node3D
var _liike := {}  # vaihe -> [ruutuja, ruutuja joissa nivelrajaus osui, enimmillään luita, käden suurin virhe (m)]
var _liike_pahin := {}  # "vaihe kivi" -> [virhe (m), osuus vaiheesta, luita, ruutuja]
var isanta  # pelin isäntä (kota): Ranta tässä, Sauna kiuas_peli.gd:ssä


class Ranta extends Node3D:
	var hahmo: Node3D
	var kupla: Label3D

	func h(_x: float, z: float) -> float:
		return -0.05 * z

	func watcher_node(_who: String) -> Node3D:
		return hahmo

	func watcher_bubble(_who: String) -> Label3D:
		return kupla

	func watcher_say(_who: String, text: String, _s: float) -> void:
		kupla.text = text

	func kivisanko_piiloon(_piiloon: bool) -> void:
		pass


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	if not is_instance_valid(g):  # peli on jo sulkeutunut (videon loppu): odotetaan ruutuina
		await _frames(int(s * 60.0))
		return
	var t0: float = g._t
	while is_instance_valid(g) and g._t - t0 < s:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("kg_%s.png" % nimi))


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_ymparisto()
	if args.has("--osa=mallit"):
		await _mallit()
	else:
		_rakenna()
		await _frames(20)
		if not args.has("--osa=lepo") and not args.has("--osa=kalibrointi") and not args.has("--osa=kattavuus") and not args.has("--osa=video"):
			get_tree().process_frame.connect(_seuraa_liiketta)
		if args.has("--osa=video"):
			await _video()
		elif args.has("--osa=kadet"):
			await _kadet_testi()
		elif args.has("--osa=kattavuus"):
			await _kattavuus()
		elif args.has("--osa=kurotukset"):
			await _kurotukset()
		elif args.has("--osa=kalibrointi"):
			await _kalibroi()
		elif args.has("--osa=lepo"):
			await Auto.vaiheeseen(g, "vapaa")
			var maassa: Array = g.kivet_maassa()
			maassa.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.p.x < y.p.x)
			await _hae_lepo([maassa[maassa.size() / 2], maassa[0], maassa[-1]])
		else:
			await _pelaa()
		_liike_tulos()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


func _ymparisto() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 215, 0)  # iltapäivän aurinko pelaajan takaa vasemmalta
	sun.shadow_enabled = true
	sun.light_energy = 1.25
	add_child(sun)


## Ranta: järvelle viettävä hiekka, vesi, kivikasa, Santtu ja peli.
func _rakenna() -> void:
	isanta = Ranta.new()
	add_child(isanta)
	var kulma := atan(KALTEVUUS)
	var hiekka := B.mesh(isanta, B.boxm(Vector3(40, 0.4, 40)), Vector3.ZERO, Color(0.8, 0.72, 0.5))
	hiekka.transform = Transform3D(Basis(Vector3.RIGHT, kulma), Basis(Vector3.RIGHT, kulma) * Vector3(0, -0.2, 0))
	var vesi := B.mesh(isanta, B.boxm(Vector3(60, 0.02, 60)), Vector3(0, -KALTEVUUS * VESI_Z - 0.01, 0), Color(0.2, 0.36, 0.46))
	vesi.set_meta("pehmea", true)  # vesi ei ole kiinteä kappale
	var kasa := Node3D.new()
	var kp: Vector3 = KivetGame.KASA
	kasa.position = Vector3(kp.x, isanta.h(kp.x, kp.z), kp.z)
	isanta.add_child(kasa)
	Kivi.kasa(kasa)
	isanta.hahmo = Looks.make(isanta, Mokki.SANTTU_LOOK)
	isanta.kupla = Label3D.new()
	isanta.add_child(isanta.kupla)
	g = KivetGame.new()
	g.kota = isanta
	isanta.add_child(g)
	g._vesi = Vector3(0, -KALTEVUUS * VESI_Z, VESI_Z + 0.8)
	g._rng.seed = 77
	seed(77)


func _katso(p: Vector3) -> void:
	Auto.katso(g, p)


## Maassa olevista kivistä valinta: laji, koko ja järjestys (vertailu a < b).
func _maasta(laji: String, iso: bool) -> Dictionary:
	for k: Dictionary in g.kivet_maassa():
		if k.laji == laji and k.iso == iso:
			return k
	return {}


## Kiven pituus ruudulla (px) pelin kamerasta.
func _px(kivi: Node3D) -> float:
	var puoli: Vector3 = kivi.get_meta("puoli")
	var a: Vector2 = g._cam.unproject_position(kivi.global_transform * Vector3(-puoli.x, 0, 0))
	var b: Vector2 = g._cam.unproject_position(kivi.global_transform * Vector3(puoli.x, 0, 0))
	return a.distance_to(b)


## Pisteen p (maailma) etäisyys kiven pinnasta kiven osan keskipisteestä lähtevän säteen suunnassa: < 0 = kiven sisällä.
func _pinnasta(kivi: Node3D, p: Vector3) -> float:
	var paras := INF
	for n in kivi.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var t := Asento.kolmiot(mi.mesh)
		if t == null:
			continue
		var q := mi.global_transform.affine_inverse() * p
		var d := q.length()
		if d < 0.0005:
			return -1.0
		var h := Asento.osuma(t, Vector3.ZERO, q / d)
		if not h.is_empty():
			paras = minf(paras, d - (h["position"] as Vector3).length())
	return paras


## Kiven verkkojen pisteet maailmassa.
func _pisteet(kivi: Node3D) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for n in kivi.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				pts.append(mi.global_transform * v)
	return pts


## Käden ihon pisteet maailmassa: luut = sormet ("index" jne.) tai "hand"; nivelet = sormen luut ("01".."03").
func _iho(luut: Array, nivelet := ["01", "02", "03"]) -> PackedVector3Array:
	var nimet: Array = []
	for fn: String in luut:
		if fn == "hand":
			nimet.append("hand_r")
		else:
			for k: String in nivelet:
				nimet.append("%s_%s_r" % [fn, k])
	var pts := Pose.limb_points(g._omat.hahmo, g, nimet, 1)
	for i in pts.size():
		pts[i] = g.to_global(pts[i])
	return pts


## Käden ja kiven välit paistetusta verkosta: kämmenen lähin kohta, sormenpäiden lähin kohta ja syvin läpimeno (mm).
func _kasi_kivessa(nimi: String, kivi: Node3D, kiinni: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var m := _kasi_mitat(kivi)
	var kammen: float = m[0]
	var paat: float = m[1]
	var syvin: float = m[2]
	# Litteää laattaa pidetään reunoista: kämmen jää kaarelle sen päälle (sylinterin yläreuna - laatan yläpinta).
	var kaari := 0.0
	for kv: Dictionary in g._kivet:
		if kv.n == kivi and kv.laji == "liuske":
			kaari = float(kv.r) + float(kv.yc) - (kivi.get_meta("puoli") as Vector3).y
	var ok := syvin > -0.006 and kammen < 0.012 + kaari and (not kiinni or paat < 0.014)
	_ok(ok, "käsi %s: kämmen %.1f mm kiven pinnasta, sormenpäät %.1f mm, syvin läpimeno %.1f mm" % [nimi, kammen * 1000.0, paat * 1000.0, -syvin * 1000.0])


## Käden ihon etäisyys kiven pinnasta (m): [kämmen lähimmillään, sormenpäät lähimmillään, syvin läpimeno (negatiivinen = sisällä)].
func _kasi_mitat(kivi: Node3D) -> Array:
	g._omat.hahmo.refresh_pose()
	var kammen := INF
	var syvin := 0.0
	for p in _iho(["hand"]):
		var d := _pinnasta(kivi, p)
		kammen = minf(kammen, d)
		syvin = minf(syvin, d)
	var paat := INF
	for p in _iho(SORMET, ["03"]):
		paat = minf(paat, _pinnasta(kivi, p))
	for p in _iho(SORMET):
		syvin = minf(syvin, _pinnasta(kivi, p))
	return [kammen, paat, syvin]


## Otteen kalibrointi (--osa=kalibrointi): jokaiselle kivilajille käden kallistus kiven pitkän akselin ympäri 0..1 rad ja siitä käden
## etäisyydet kiven pinnasta. Tästä valitaan kivet_game.gd:n KALLISTUS-arvot.
func _kalibroi() -> void:
	g.set_process(false)
	for laji: Array in [["hyva", true], ["hyva", false], ["liuske", true], ["liuske", false], ["haljennut", true], ["haljennut", false]]:
		var kv := _maasta(laji[0], laji[1])
		if kv.is_empty():
			continue
		for k: Dictionary in g.kivet_maassa():
			if k.i != kv.i:
				(g._kivet[k.i].n as Node3D).position = Vector3(0, -5, 0)
		var n: Node3D = g._kivet[kv.i].n
		var puoli: Vector3 = n.get_meta("puoli")
		var nimi := "%s %s" % [kv.laji, "iso" if kv.iso else "pieni"]
		print("KAL %s: puoli %s, ote r %.0f mm, akseli %.1f mm" % [nimi, (puoli * 1000.0).snapped(Vector3.ONE), float(g._kivet[kv.i].r) * 1000.0, float(g._kivet[kv.i].yc) * 1000.0])
		for r: float in [(g.SADE_LAHI + g.SADE_KAUKANA) * 0.5]:
			var p := Vector3(0, 0, r)
			var sade: Vector3 = p - g._hartia_kohti(p)
			n.transform = Transform3D(Basis(Vector3.UP, atan2(sade.x, sade.z) + g.KIVEN_KIERTO), Vector3(p.x, g.ground_y(Vector2(p.x, p.z)) + puoli.y * g.UPOTUS, p.z))
			for sormet: float in [1.0, 0.9, 0.8, 0.7, 0.6]:
				g._nojaus = Vector3.ZERO
				g.eye = g.silma
				_katso(n.position)
				g._kasi = kv.i
				g._vaihe = "tartu"
				g._sormet = sormet
				g._valitse_kaanto(kv.i)
				g._v = g._kiven_ote(kv.i)
				g._nojaa(g._v.origin, 10.0)
				var arv := _arvio()
				var m := _kasi_mitat(n)
				var osat := ""
				for osa: Array in [["sormenpäät", ["index", "middle", "ring", "pinky"], ["03"]], ["sormet", ["index", "middle", "ring", "pinky"], ["01", "02"]], ["peukalo", ["thumb"], ["01", "02", "03"]], ["kämmen", ["hand"], []]]:
					var maa := INF
					for q in _iho(osa[1], osa[2]):
						var l: Vector3 = g.to_local(q)
						maa = minf(maa, l.y - g.ground_y(Vector2(l.x, l.z)))
					osat += " %s %.0f" % [osa[0], maa * 1000.0]
				print("KAL %s etäisyys %.2f sormet %.1f: kämmen %5.1f sormenpäät %5.1f syvin %5.1f mm kivestä; maasta%s mm; korj %d" % [nimi, r, sormet, m[0] * 1000.0, m[1] * 1000.0, -m[2] * 1000.0, osat, arv[0]])
	g.kallistus_testi = -1.0


## Nivelrajaloki asennoittain (NIVEL_LOKI=1): tämän rivin jälkeen tulostuvat NIVELRAJA-rivit kuuluvat juuri tähän asentoon.
func _asento(nimi: String) -> void:
	if not Nivelet.loki:
		return
	print("LG asento ", nimi)
	Nivelet._logged.clear()
	g._kadet(true)
	g._omat.hahmo.refresh_pose()
	print("LG asento loppu")
	Nivelet._logged.clear()


## Käsivarren nivelkulmat ilman rajausta (koukistus, sivu, kierto): mistä ylitys tulee.
func _raaka(nimi: String) -> void:
	Nivelet.pois = true
	g._kadet(true)
	var h: Node3D = g._omat.hahmo
	h.refresh_pose()
	var sk: Skeleton3D = h.skeleton
	var frs := Nivelet.frames(h)
	var osat: Array = []
	for luu: String in ["clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]:
		var i := sk.find_bone(luu)
		if frs.has(i):
			var k := Nivelet.angles(frs[i], sk.get_bone_pose_rotation(i))
			osat.append("%s (%.0f, %.0f, %.0f)" % [luu.trim_suffix("_r"), k.x, k.y, k.z])
	Nivelet.pois = false
	var r := _arvio()
	print("RAAKA %s: %s | rajattuna korj %d, %.0f mm" % [nimi, " ".join(osat), r[0], r[1]])


## Läpimenot (Asento.solids). Kädessä oleva kivi jätetään tästä pois: solids mittaa verkon syvyyden suoraan ylöspäin, jolloin
## kiven alla oleva kämmen näyttäisi olevan koko kiven paksuuden verran sisällä. Kädessä olevan kiven mittaa _kasi_kivessa.
func _lapimenot(nimi: String, kivi: Node3D = null) -> void:
	if not g._omat.hahmo.visible:
		return
	var verkot: Array = []
	if not g.kadessa().is_empty():
		kivi = g._kivet[g.kadessa().i].n
	if kivi != null:
		verkot = kivi.find_children("*", "MeshInstance3D", true, false)
	for m: Node in verkot:
		m.set_meta("pehmea", true)
	var n := Asento.solids(g._omat.hahmo, isanta, 1.4)
	for m: Node in verkot:
		m.remove_meta("pehmea")
	_ok(n == 0, "%s: %d läpimenoa" % [nimi, n])


const KYYNARPAAT := [Vector3(0.6, -0.8, 0.2), Vector3(0.3, -1, 0.1), Vector3(0.0, -1, 0.3), Vector3(0.9, -0.4, 0.2), Vector3(1, 0.1, 0.1), Vector3(1, 0.6, 0.1),
	Vector3(0.6, -0.3, 0.8), Vector3(0.2, -0.8, 0.8), Vector3(1.0, -0.5, 0.6), Vector3(0.4, -1.0, -0.4)]


## Nykyisen asennon arvio: [nivelkorjausten ja kehon omien läpimenokorjausten määrä, käden virhe mm, käden kiertovirhe °].
## Läpimenokorjaus (Lapimenot: käsivarsi painuisi kylkeen) siirtää kättä, joten sekin on asennon vika.
func _arvio() -> Array:
	g._kadet(true)
	var h: Node3D = g._omat.hahmo
	h.refresh_pose()
	var sk: Skeleton3D = h.skeleton
	var t: Array = g._omat._tyokalut["_r"]
	var haluttu: Transform3D = h.transform.affine_inverse() * (t[1] as Transform3D) * (t[0].kasi as Transform3D)
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))).basis.orthonormalized()
	var kulma := rad_to_deg(nyt.get_rotation_quaternion().angle_to(haluttu.basis.orthonormalized().get_rotation_quaternion()))
	return [int(h.nivel_korjaukset) + int(h.lapimeno_korjaukset), g._omat.virhe("_r", t) * 1000.0, kulma]


## Avainasennon haku (--haku): tartunnalle otteen kallistus ja kyynärpää, muille asennon kulmat ja kyynärpää. Tulostaa parhaat
## (vähiten nivelkorjauksia, pienin käden virhe, lähimpänä suunniteltua). Arvot viedään käsin kivet_game.gd:n avaimiin.
func _hae(nimi: String, kivi := -1, haku := true) -> void:
	var arv_ := _arvio()
	var t_: Array = g._omat._tyokalut["_r"]
	var ranne_: Vector3 = ((t_[1] as Transform3D) * (t_[0].kasi as Transform3D)).origin
	var olka_: Vector3 = g._omat.hahmo.transform * (g._omat._olat["_r"] as Vector3)
	print("KG arvio %s: korj %d, %.0f mm, %.0f°" % ([nimi] + arv_), "  ulottuma %.2f, nojaus %s, katse (%.2f, %.2f)" % [ranne_.distance_to(olka_) / g._omat._kasivarsi, (g._nojaus as Vector3).snapped(Vector3.ONE * 0.01), g._yaw, g._pitch])
	if not haku or not OS.get_cmdline_user_args().has("--haku"):
		return
	var a: Array = g.avaimet[nimi]
	var alku: Array = a.duplicate()
	var v0: Transform3D = g._v
	var tulokset: Array = []
	if nimi == "tartu":
		# Kiven kierto maassa (käden suunta hartiasta katsoen), otteen kallistus ja kyynärpää.
		var n: Node3D = g._kivet[kivi].n
		var b0 := n.transform.basis
		var f0: bool = g._kivet[kivi].f
		var hartia: Vector3 = g.silma + g._katse() * g.HARTIA
		var sade: Vector3 = n.position - hartia
		sade.y = 0.0
		if OS.get_cmdline_user_args().has("--raaka"):
			for e: Vector3 in KYYNARPAAT + [Vector3(1, 0.3, -0.5), Vector3(0.5, 0.5, -1), Vector3(0, 1, 0), Vector3(-1, 0, 0)]:
				n.transform.basis = Basis(Vector3.UP, atan2(sade.x, sade.z))
				g._kivet[kivi].f = false
				g.kallistus_testi = 0.0
				g._v = g._kiven_ote(kivi)
				g._nojaa(g._v.origin, 10.0)
				a[5] = e
				_raaka("tartu etäisyys %.2f kyynär %s" % [sade.length(), e])
		for dk: float in [-0.9, -0.6, -0.3, 0.0, 0.3, 0.6, 0.9]:
			for al: float in [0.0, 0.25, 0.5, 0.75]:
				for e: Vector3 in KYYNARPAAT:
					# Kiven pitkä akseli kohtisuoraan hartian säteeseen, käännettynä dk (sormet osoittavat säteen suuntaan + dk).
					n.transform.basis = Basis(Vector3.UP, atan2(sade.x, sade.z) + dk)
					g._kivet[kivi].f = false
					g.kallistus_testi = al
					g._v = g._kiven_ote(kivi)
					g._nojaa(g._v.origin, 10.0)
					a[5] = e
					var r := _arvio()
					tulokset.append([r[0] * 100.0 + r[1] + r[2], "etäisyys %.2f kierto %.1f kallistus %.2f kyynär %s: korj %d, %.0f mm, %.0f°" % [sade.length(), dk, al, e, r[0], r[1], r[2]]])
		n.transform.basis = b0
		g._kivet[kivi].f = f0
	else:
		if OS.get_cmdline_user_args().has("--paikat") and nimi == "tutki":
			# Avainasennon paikan haku: montako (kulmat, kyynärpää) -yhdistelmää on korjauksettomia kussakin paikassa (väljyys).
			var p0: Vector3 = a[0]
			for dx: float in [-0.06, 0.0, 0.06, 0.12]:
				for dyy: float in [-0.06, 0.0, 0.06]:
					for dz: float in [0.0, 0.06, 0.12]:
						a[0] = p0 + Vector3(dx, dyy, dz)
						var hyvia := 0
						var omalla := 0
						var per := {}
						for dy: float in [-0.25, 0.0, 0.25]:
							for dp: float in [-0.25, 0.0, 0.25]:
								for dr: float in [-0.25, 0.0, 0.25]:
									for e: Vector3 in KYYNARPAAT:
										a[1] = alku[1] + dy
										a[2] = alku[2] + dp
										a[3] = alku[3] + dr
										a[5] = e
										g._v = g._avain(nimi)
										var r := _arvio()
										if int(r[0]) == 0 and float(r[1]) < 3.0:
											hyvia += 1
											per[e] = int(per.get(e, 0)) + 1
											if e.is_equal_approx(alku[5]):
												omalla += 1
						var paras := Vector3.ZERO
						for e: Vector3 in per:
							if paras == Vector3.ZERO or int(per[e]) > int(per[paras]):
								paras = e
						print("PAIKKA %s %s: korjauksettomia %d / 270, omalla kyynärpäällä %d / 27, paras kyynärpää %s %d / 27" % [nimi, a[0], hyvia, omalla, paras, int(per.get(paras, 0))])
			a[0] = p0
		for dy: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
			for dp: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
				for dr: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
					for e: Vector3 in KYYNARPAAT:
						a[1] = alku[1] + dy
						a[2] = alku[2] + dp
						a[3] = alku[3] + dr
						a[5] = e
						g._v = g._avain(nimi)
						var r := _arvio()
						tulokset.append([r[0] * 100.0 + r[1] + r[2] + 6.0 * (absf(dy) + absf(dp) + absf(dr)),
							"kulmat (%.2f, %.2f, %.2f) kyynär %s: korj %d, %.0f mm, %.0f°" % [a[1], a[2], a[3], e, r[0], r[1], r[2]]])
	tulokset.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var nollia := 0
	for t: Array in tulokset:
		if t[0] < 3.0:
			nollia += 1
			if nimi == "tartu":
				print("HAKU0 %s | %s" % [nimi, t[1]])
	print("HAKU %s | korjauksettomia %d / %d" % [nimi, nollia, tulokset.size()])
	for t: Array in tulokset.slice(0, 4):
		print("HAKU %s | %s" % [nimi, t[1]])
	for k in a.size():
		a[k] = alku[k]
	g.kallistus_testi = -1.0
	g._v = v0
	g._kadet(true)
	g._omat.hahmo.refresh_pose()


## Liike ruutu ruudulta: rajasiko nivelrajaus käsivartta (käsi ei silloin ole kivessä kiinni) ja kuinka kauas käsi jäi halutusta.
## Pysäytetyt asennot tarkistetaan erikseen (_tarkista); tämä näkee myös niiden välit.
var _liike_loki := 6  # montako huonoa ruutua tulostetaan tarkasti
var _liike_nimi := ""


func _seuraa_liiketta() -> void:
	if g == null or not is_instance_valid(g) or g._omat == null or not g.is_processing() or g.vaihe() == "vapaa":
		return
	var h: Node3D = g._omat.hahmo
	var r: Array = _liike.get(g.vaihe(), [0, 0, 0, 0.0])
	var k := int(h.nivel_korjaukset)
	r[0] += 1
	r[1] += 1 if k > 0 else 0
	r[2] = maxi(r[2], k)
	var virhe := 0.0
	if g._omat._tyokalut.has("_r"):
		virhe = g._omat.virhe("_r", g._omat._tyokalut["_r"])
		r[3] = maxf(r[3], virhe)
	_liike[g.vaihe()] = r
	if virhe > 0.012 and _liike_loki > 0:  # huono ruutu: missä ja mistä asennosta
		_liike_loki -= 1
		print("KG liike OHI %s %s kohdassa %.2f: käsi %.1f mm halutusta, rajattuja luita %d, nojaus %s, kyynärpää %s, katse (%.2f, %.2f)" % [g.vaihe(),
			_liike_nimi, g._osuus(), virhe * 1000.0, k, (g._nojaus as Vector3).snapped(Vector3.ONE * 0.01), (g._ky as Vector3).snapped(Vector3.ONE * 0.01),
			g._yaw, g._pitch])
	if k > 0 or virhe > 0.005:
		var kv: Dictionary = g._kivet[g._kasi] if g._kasi >= 0 else {}
		var avain := "%s %s" % [g.vaihe(), "-" if kv.is_empty() else (("uusi %d" % kv.uusi if kv.uusi >= 0 else "vanha") if kv.has("uusi") else
			"%s %s" % [kv.laji, "iso" if kv.iso else "pieni"])]
		var pahin: Array = _liike_pahin.get(avain, [0.0, 0.0, 0, 0])
		pahin[3] += 1
		if virhe >= float(pahin[0]):
			pahin[0] = virhe
			pahin[1] = g._osuus()
		pahin[2] = maxi(pahin[2], k)
		_liike_pahin[avain] = pahin


func _liike_tulos() -> void:
	for v: String in _liike:
		var r: Array = _liike[v]
		_ok(float(r[3]) < 0.012, "liike %s: %d ruutua, nivelrajaus osui %d ruudussa (enintään %d luuta), käsi enintään %.1f mm halutusta" % [v, r[0], r[1],
			r[2], float(r[3]) * 1000.0])
	for avain: String in _liike_pahin:
		var pahin: Array = _liike_pahin[avain]
		print("KG liike %s: %d ruutua rajattu tai ohi, käsi enintään %.1f mm ohi kohdassa %.2f, luita enintään %d" % [avain, pahin[3], float(pahin[0]) * 1000.0,
			pahin[1], pahin[2]])


## Kurotus pelin omalla liikkeellä jokaiseen paikkaan (suunta x etäisyys, iso ja pieni kivi): käsi pysyy halutussa asennossa joka
## ruudussa kurotuksesta nostoon. Peli pyörii oikeasti (nojaus tulee viiveellä), toisin kuin kattavuudessa, ja jokainen kurotus
## alkaa edellisen heiton jälkeisestä levosta kuten pelatessa. Rivit "KU ...": suurin poikkeama ja rajausruudut paikoittain.
func _kurotukset() -> void:
	await _wait(0.5)
	g._paikat.resize(1)  # yksi paikka: kasasta vierivä uusi kivi ei tule muualle
	g._varattu.resize(1)
	var huonoja := 0
	var yht := 0
	_liike_loki = 12
	# Kahdesti: kivi heitetään järveen (pitkä paluu lepoon, katse seuraa kiveä) tai pannaan sankoon (seuraava kurotus alkaa heti).
	for sankoon: bool in [false, true]:
		for iso: bool in [true, false]:
			for a: float in [-1.2, -0.8, -0.4, 0.0, 0.4, 0.8, 1.2]:
				for r: float in [g.SADE_LAHI, 0.55, g.PIENI_SADE, g.SADE_KAUKANA]:
					var p := Vector3(sin(a) * r, 0, cos(a) * r)
					if not g.paikka_kelpaa(p) or (not iso and r > g.PIENI_SADE + 0.001):
						continue
					await Auto.vaiheeseen(g, "vapaa")
					for k: int in g._kivet.size():  # hiekalle jääneet, kasasta vierivät ja sangon kivet pois
						if g._kivet[k].tila in ["maassa", "vierii", "sangossa"]:
							g._kivet[k].tila = "pois"
							(g._kivet[k].n as Node3D).visible = false
					g.isot = 0
					g.pienet = 0
					g._paikat[0] = p
					g._varattu[0] = -1
					var i: int = g._lisaa_kivi("hyva", iso, 1 + yht, "maassa")
					g._maahan(i, 0)
					_liike.clear()
					_liike_nimi = "%s suunta %.1f etäisyys %.2f%s" % ["iso" if iso else "pieni", a, r, " (sangon jälkeen)" if sankoon else ""]
					var kadessa: bool = await Auto.nosta(g, i)
					var pahin := 0.0
					var rajattu := 0
					var osat: Array = []
					for v: String in ["kurotus", "tartu", "nosto"]:
						var x: Array = _liike.get(v, [0, 0, 0, 0.0])
						pahin = maxf(pahin, float(x[3]))
						rajattu += int(x[1])
						osat.append("%s %.0f" % [v, float(x[3]) * 1000.0])
					yht += 1
					var huono := not kadessa or pahin >= 0.012
					huonoja += 1 if huono else 0
					print("KU %s%s: käteen %s, käsi enintään %.1f mm halutusta (%s), rajausruutuja %d" % ["HUONO " if huono else "", _liike_nimi, kadessa,
						pahin * 1000.0, ", ".join(osat), rajattu])
					if kadessa:
						if sankoon:
							g._action()
						else:
							g._alt_action()  # järveen: paluu lepoon kuten pelatessa
						await _frames(2)
	_liike.clear()
	_liike_nimi = ""
	_ok(huonoja == 0, "kurotus jokaiseen paikkaan pelin omalla liikkeellä: %d / %d huonoa" % [huonoja, yht])


## Koko peli ilman tarkistuksia ja pysäytyksiä videota varten (aja.sh --video tscn ... -- --osa=video): kivi käy kädessä hetken,
## kuten pelaajalla, ennen kuin se menee sankoon tai järveen.
func _video() -> void:
	await _wait(1.5)
	await Auto.pelaa(g, func(_nimi: String) -> void: await _wait(0.9))
	await _video_loppu()


func _video_loppu() -> void:
	for i in 600:
		if not is_instance_valid(g) or g._done:
			break
		await get_tree().process_frame
	await _wait(0.5)


## Kurotuksen kohta u (0..1) kiveen i lepoasennosta lepo: käden asento ja nojaus kuten pelissä, arvio kuten _arvio.
func _kurotus_kohta(i: int, lepo: Transform3D, u: float) -> Array:
	var kohde: Transform3D = g._kiven_ote(i)
	var t: float = float(g.kestot["kurotus"]) * u
	g._vt = t
	g._nojaus = Vector3.ZERO
	g.eye = g.silma
	g._v = g._sekoita(lepo, kohde, smoothstep(0.0, 1.0, u))
	g._v.origin.y += 0.1 * (1.0 - smoothstep(0.55, 1.0, u)) * smoothstep(0.0, 0.3, u)
	g._nojaa(kohde.origin, t)
	return _arvio()


## Lepoasennon haku (--osa=lepo): kurotuksen ensimmäinen ja paluun viimeinen käden asento. Käy läpi paikat, perusasennot, kulmat ja
## kyynärpäät pystyasennossa ensimmäisellä kohteella ja tarkistaa korjauksettomilta välin tartuntaan (25, 50 ja 75 % kurotuksesta)
## jokaiseen kohteeseen. kohteet = [{i, p}] (pelin kivet). Arvot viedään käsin kivikasi.gd:n avaimeen "lepo".
func _hae_lepo(kohteet: Array) -> void:
	g.set_process(false)
	var a: Array = g.avaimet["lepo"]
	var alku: Array = a.duplicate()
	var ehdokkaat: Array = []
	var kyynarpaat: Array = KYYNARPAAT + [Vector3(0.5, -0.2, 1.0), Vector3(0.2, -0.5, 1.0), Vector3(0.8, -0.3, 0.6), Vector3(0.3, -1.0, 0.6)]
	var eka: Dictionary = kohteet[0]
	_katso(eka.p)
	g._kasi = eka.i
	g._valitse_kaanto(eka.i)
	g._vaihe = "kurotus"
	for perus: Array in [["alas", g.B_ALAS], ["pysty", g.B_PYSTY], ["roikkuu", g.B_ROIKKUU]]:
		for p: Vector3 in [Vector3(0.27, -0.6, -0.1), Vector3(0.24, -0.62, -0.02), Vector3(0.22, -0.66, 0.0), Vector3(0.25, -0.55, -0.18),
				Vector3(0.3, -0.52, -0.05), Vector3(0.2, -0.5, -0.25)]:
			for nyok: float in [-0.6, -0.3, 0.0, 0.3, 0.6, 0.9]:
				for kierto: float in [-0.4, 0.0, 0.4]:
					for e: Vector3 in kyynarpaat:
						a[0] = p
						a[1] = kierto
						a[2] = nyok
						a[3] = 0.0
						a[4] = perus[1]
						a[5] = e
						g._vt = 0.0
						g._nojaus = Vector3.ZERO
						g.eye = g.silma
						g._v = g._avain("lepo")
						var r := _arvio()
						if int(r[0]) == 0 and float(r[1]) < 3.0 and float(r[2]) < 3.0:
							ehdokkaat.append([perus[0], p, kierto, nyok, e, perus[1]])
	print("LEPO ehdokkaita (pystyasennossa korjauksettomia) %d" % ehdokkaat.size())
	var tulokset: Array = []
	for c: Array in ehdokkaat:
		a[0] = c[1]
		a[1] = c[2]
		a[2] = c[3]
		a[4] = c[5]
		a[5] = c[4]
		var korj := 0
		var mm := 0.0
		for kv: Dictionary in kohteet:
			_katso(kv.p)
			g._kasi = kv.i
			g._valitse_kaanto(kv.i)
			g._vt = 0.0
			g._nojaus = Vector3.ZERO
			g.eye = g.silma
			var lepo: Transform3D = g._avain("lepo")
			g._v = lepo
			var r0 := _arvio()
			korj += int(r0[0])
			mm = maxf(mm, float(r0[1]))
			for u: float in [0.25, 0.5, 0.75]:
				var r := _kurotus_kohta(kv.i, lepo, u)
				korj += int(r[0])
				mm = maxf(mm, float(r[1]))
		tulokset.append([korj * 100.0 + mm, "%s %s kierto %.1f nyökkäys %.1f kyynär %s: välillä korjauksia %d, käsi enintään %.0f mm" % [c[0], c[1], c[2], c[3], c[4], korj, mm]])
	tulokset.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for t: Array in tulokset.slice(0, 30):
		print("LEPO ", t[1])
	# Nykyinen avain vertailuksi.
	for k in a.size():
		a[k] = alku[k]
	for kv: Dictionary in kohteet:
		_katso(kv.p)
		g._kasi = kv.i
		g._valitse_kaanto(kv.i)
		g._vt = 0.0
		g._nojaus = Vector3.ZERO
		g.eye = g.silma
		var lepo: Transform3D = g._avain("lepo")
		g._v = lepo
		var rivit := PackedStringArray(["%d/%.0f" % [_arvio()[0], _arvio()[1]]])
		for u: float in [0.25, 0.5, 0.75, 1.0]:
			var r := _kurotus_kohta(kv.i, lepo, u)
			rivit.append("%d/%.0f" % [r[0], r[1]])
		print("LEPO nykyinen, kohde %s: korjauksia/mm kohdissa 0, 25, 50, 75, 100 %%: %s" % [(kv.p as Vector3).snapped(Vector3.ONE * 0.01), ", ".join(rivit)])


## Kuva pelin kamerasta ja lisäksi sivulta, edestä ja ylhäältä kohdan p (pelin kehys) ympäriltä. Peli pysäytetään kuvien ajaksi.
func _kulmat(nimi: String, p: Vector3) -> void:
	g.set_process(false)
	await _snap("k_%s_1peli" % nimi)
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	g._layer.visible = false
	for v in [["2oikealta", Vector3(-0.75, 0.25, 0.1)], ["3edesta", Vector3(0.1, 0.3, 0.75)], ["4ylhaalta", Vector3(0.0, 0.8, -0.05)], ["5vasemmalta", Vector3(0.7, 0.35, -0.35)]]:
		var q: Vector3 = g.to_global(p)
		cam.look_at_from_position(q + v[1], q)
		await _frames(1)
		await _snap("k_%s_%s" % [nimi, v[0]])
	g._cam.current = true
	cam.queue_free()
	g._layer.visible = true
	g.set_process(true)


## Odottaa vaihetta; osuus = kuinka pitkälle vaiheen sisällä (0..1 vaiheen kestosta).
func _vaihe(nimi: String, osuus := 0.0) -> bool:
	if not await Auto.vaiheeseen(g, nimi):
		_ok(false, "vaihe '%s' ei tullut (nyt '%s')" % [nimi, g.vaihe()])
		return false
	if osuus > 0.0 and g.kestot.has(nimi):
		# Lyhyt vaihe (tartunta 0,14 s) ehtii vaihtua ruutujen välissä: odotetaan lähelle ja asetetaan hetki tarkasti.
		var hetki := float(g.kestot[nimi]) * osuus
		while g.vaihe() == nimi and g._vt < hetki - 0.04:
			await get_tree().process_frame
		if g.vaihe() != nimi:
			_ok(false, "vaihe '%s' meni ohi ennen kohtaa %.2f (nyt '%s')" % [nimi, osuus, g.vaihe()])
			return false
		# Aika viedään kohtaan pelin omalla askeleella: pelkkä _vt:n siirto veisi käden tavoitteen eteenpäin, mutta nojaus ja
		# kyynärpään suunta (liukuvat askeleen ajasta) jäisivät paikalleen, ja kaukaiseen kiveen kurottaessa käsi jäisi nivelrajan
		# takia 5 cm tavoitteesta kahden ruudun ajaksi.
		g._tick(maxf(0.0, hetki - g._vt))
	return true


## Koko peli läpi: vaiheet, säännöt ja kuvat.
func _pelaa() -> void:
	await _wait(0.5)
	await _snap("01_alku")
	var maassa: Array = g.kivet_maassa()
	_ok(maassa.size() == KivetGame.KIVIA, "hiekalla %d kiveä" % maassa.size())
	var pienin := INF
	var lahin := INF
	for a: Dictionary in maassa:
		pienin = minf(pienin, _px(g._kivet[a.i].n))
		for b: Dictionary in maassa:
			if a.i != b.i:
				lahin = minf(lahin, (a.p as Vector3).distance_to(b.p))
	_ok(pienin >= 40.0, "pienin kivi ruudulla %.0f px" % pienin)
	var pienia_kaukana := maassa.filter(func(a: Dictionary) -> bool:
		return not g._kivet[a.i].iso and Vector2(a.p.x, a.p.z).length() > KivetGame.PIENI_SADE + 0.001).size()
	_ok(pienia_kaukana == 0, "pienet kivet enintään %.2f m päässä (kauempana %d)" % [KivetGame.PIENI_SADE, pienia_kaukana])
	_ok(lahin > 0.18, "kivien väli vähintään %.2f m" % lahin)
	var sanko_px: Vector2 = g._cam.unproject_position(g._sanko.global_position + Vector3(0, Kivi.SANKO_H, 0))
	_ok(Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).has_point(sanko_px), "sangon suu ruudulla %s" % sanko_px.round())
	# Tähtäin valitsee kiven.
	var k: Dictionary = _maasta("hyva", true)
	_katso(k.p)
	await _frames(4)
	_ok(g._kohde == k.i, "tähtäin valitsi kiven %d (kohde %d)" % [k.i, g._kohde])
	await _snap("02_tahtain")
	# Iso hyvä kivi käteen ja sankoon.
	g._action()
	await _vaihe("kurotus", 0.6)
	await _snap("03_kurotus")
	await _vaihe("tartu", 0.9)
	await _snap("04_tartu")
	await _vaihe("nosto", 0.5)
	await _snap("05_nosto")
	await _vaihe("kadessa")
	await _wait(0.4)
	_ok(g.kadessa().get("i", -1) == k.i, "kivi kädessä")
	_ok(_px(g._kivet[k.i].n) >= 120.0, "kivi kädessä ruudulla %.0f px" % _px(g._kivet[k.i].n))
	await _snap("06_kadessa_hyva_iso")
	_lapimenot("kädessä iso")
	_kasi_kivessa("tutkii isoa", g._kivet[k.i].n, false)
	g._action()
	await _vaihe("sankoon", 0.75)
	await _snap("07_sankoon")
	await _vaihe("pudotus", 0.5)
	await _snap("08_pudotus")
	await Auto.vaiheeseen(g, "vapaa")
	await _wait(0.3)
	_ok(g.isot == 1 and g.pienet == 0, "iso kivi sangossa (isot %d, pienet %d)" % [g.isot, g.pienet])
	await _snap("09_sangossa_1")
	# Liuske: näyttää kerrokset kädessä; sankoon vietynä kaivetaan pois ja lentää järveen.
	k = _maasta("liuske", true)
	_ok(await Auto.nosta(g, k.i), "liuske käteen")
	await _wait(0.4)
	await _snap("10_kadessa_liuske")
	_kasi_kivessa("tutkii liusketta", g._kivet[k.i].n, false)
	_lapimenot("kädessä liuske")
	g._action()
	await _vaihe("ulos_tartu", 0.9)
	await _snap("11_liuske_sangossa")
	_ok(g.virheet == 1 and g.isot == 1, "kelvoton kivi sangossa: virheitä %d, isot %d" % [g.virheet, g.isot])
	_ok(g._sub.text != "", "huomautus kelvottomasta: '%s'" % g._sub.text)
	await _vaihe("heitto", 0.5)
	await _snap("12_heitto_taakse")
	await Auto.vaiheeseen(g, "paluu")
	_ok(g._lento.size() == 1, "kivi lentää")
	await _wait(0.3)
	await _snap("13_lento")
	var kohde: Vector3 = g._lento[0].p1 if not g._lento.is_empty() else Vector3.ZERO
	while not g._lento.is_empty():
		await get_tree().process_frame
	_ok(kohde.z > VESI_Z, "kivi putosi järveen (z %.1f m)" % kohde.z)
	await _wait(0.12)
	await _snap("14_molskahdus")
	# Haljennut: halkeama näkyy kädessä; heitetään suoraan pois.
	await Auto.vaiheeseen(g, "vapaa")
	k = _maasta("haljennut", true)
	if k.is_empty():  # hiekalla on yksi haljennut, koko arvotaan
		k = _maasta("haljennut", false)
	_ok(await Auto.nosta(g, k.i), "haljennut käteen")
	await _wait(0.4)
	await _snap("15_kadessa_haljennut")
	g._alt_action()
	await Auto.vaiheeseen(g, "vapaa")
	_ok(g.virheet == 1 and g.hukatut == 0, "kelvoton heitetty pois ilman virhettä")
	# Pieni hyvä sankoon, pieni haljennut ja pieni liuske kuviin.
	k = _maasta("hyva", false)
	_ok(await Auto.nosta(g, k.i), "pieni hyvä käteen")
	await _wait(0.4)
	_ok(_px(g._kivet[k.i].n) >= 80.0, "pieni kivi kädessä ruudulla %.0f px" % _px(g._kivet[k.i].n))
	await _snap("16_kadessa_hyva_pieni")
	_kasi_kivessa("tutkii pientä", g._kivet[k.i].n, false)
	_lapimenot("kädessä pieni")
	g._action()
	await Auto.vaiheeseen(g, "vapaa")
	_ok(g.pienet == 1, "pieni kivi sangossa")
	for laji: String in ["liuske", "haljennut"]:
		k = _maasta(laji, false)
		if k.is_empty():
			continue
		_ok(await Auto.nosta(g, k.i), "pieni %s käteen" % laji)
		await _wait(0.4)
		await _snap("17_kadessa_%s_pieni" % laji)
		g._alt_action()
		await Auto.vaiheeseen(g, "vapaa")
	# Hyvä kivi järveen = hukka.
	k = _maasta("hyva", false)
	_ok(await Auto.nosta(g, k.i), "toinen pieni käteen")
	g._alt_action()
	await Auto.vaiheeseen(g, "vapaa")
	_ok(g.hukatut == 1, "hyvä kivi järveen lasketaan hukaksi")
	# Isot täyteen; neljäs iso ei mahdu.
	for kerta in 2:
		k = _maasta("hyva", true)
		_ok(not k.is_empty() and await Auto.nosta(g, k.i), "iso %d käteen" % (kerta + 2))
		g._action()
		await Auto.vaiheeseen(g, "vapaa")
	_ok(g.isot == 3, "kolme isoa sangossa")
	await _wait(0.8)
	await _snap("18_sangossa_3_1")
	k = _maasta("hyva", true)
	if k.is_empty():
		await _wait(1.5)
		k = _maasta("hyva", true)
	if not k.is_empty():
		_ok(await Auto.nosta(g, k.i), "neljäs iso käteen")
		g._action()
		await _frames(3)
		_ok(g.vaihe() == "kadessa" and g.isot == 3, "neljäs iso ei mene sankoon ('%s')" % g._sub.text)
		await _snap("19_isoja_tarpeeksi")
		g._alt_action()
		await Auto.vaiheeseen(g, "vapaa")
	# Loput automaattipelaajalla.
	var valmis := [false]
	g.valmis.connect(func() -> void: valmis[0] = true)
	var n: int = await Auto.pelaa(g)
	_ok(n >= 0 and g.isot == 3 and g.pienet == 3, "sanko täynnä: isot %d, pienet %d (%d nostoa)" % [g.isot, g.pienet, n])
	await _wait(0.9)
	await _snap("20_valmis")
	# Sangon kivet eivät ole toistensa sisällä (pelin omat kivet, satunnaiset muodot).
	_paallekkain("pelin sanko", g._sangossa.get_children())
	while is_instance_valid(g) and not valmis[0]:
		await get_tree().process_frame
	_ok(valmis[0], "peli ilmoitti valmistuneensa")


## Kivien keskinäinen läpimeno (mm) ja pellin ylitys: jokaisen kiven pisteet muita kiviä vasten.
func _paallekkain(nimi: String, kivet: Array) -> void:
	var syvin := 0.0
	var pelti := 0.0
	var laki := 0.0
	for a: Node3D in kivet:
		var sanko := (a.get_parent() as Node3D).global_transform.affine_inverse()
		for p in _pisteet(a):
			var l := sanko * p
			laki = maxf(laki, l.y)
			var sade := lerpf(Kivi.SANKO_POHJA_R, Kivi.SANKO_R, clampf(l.y / Kivi.SANKO_H, 0.0, 1.0)) - 0.003
			if l.y < Kivi.SANKO_H:
				pelti = maxf(pelti, Vector2(l.x, l.z).length() - sade)
				pelti = maxf(pelti, 0.006 - l.y)
			for b: Node3D in kivet:
				if b != a and p.distance_to(b.global_position) < 0.09:
					syvin = minf(syvin, _pinnasta(b, p))
	_ok(syvin > -0.005 and pelti < 0.003, "%s: %d kiveä, syvin keskinäinen läpimeno %.1f mm, pellin läpi %.1f mm, laki %.0f mm reunasta" % [nimi,
		kivet.size(), -syvin * 1000.0, pelti * 1000.0, (laki - Kivi.SANKO_H) * 1000.0])


## Oma kamera mallikuviin.
func _kamera(mista: Vector3, mihin: Vector3, fov := 35.0) -> void:
	var cam := get_node_or_null("Mallikamera") as Camera3D
	if cam == null:
		cam = Camera3D.new()
		cam.name = "Mallikamera"
		cam.near = 0.02
		add_child(cam)
		cam.current = true
	cam.fov = fov
	cam.look_at_from_position(mista, mihin)


## Kivilajit, sanko ja kasa lähikuvina sekä mitat.
func _mallit() -> void:
	B.mesh(self, B.boxm(Vector3(8, 0.2, 6)), Vector3(1.0, -0.1, 0.5), Color(0.8, 0.72, 0.5))
	var rivit := [
		[["hyva", true, 11, 0.0], ["hyva", true, 12, 0.0], ["hyva", true, 13, 0.0], ["hyva", false, 21, 0.0], ["hyva", false, 22, 0.0], ["hyva", false, 23, 0.0]],
		[["liuske", true, 31, 0.0], ["liuske", false, 32, 0.0], ["haljennut", true, 41, 0.0], ["haljennut", false, 42, 0.0], ["rapautunut", true, 51, 0.0],
			["rapautunut", false, 52, 0.0]],
		[["hyva", true, 14, 0.75], ["hyva", false, 24, 0.75], ["rapautunut", true, 53, 0.8], ["rapautunut", false, 54, 0.8], ["liuske", true, 33, 0.0],
			["haljennut", true, 43, 0.0]]]
	for r in rivit.size():
		for k in (rivit[r] as Array).size():
			var s: Array = rivit[r][k]
			var kivi := Kivi.tee(s[0], s[1], s[2], s[3])
			var puoli: Vector3 = kivi.get_meta("puoli")
			kivi.position = Vector3(-0.6 + 0.24 * k, puoli.y, -0.3 + 0.27 * r)
			kivi.rotation.y = 0.25
			add_child(kivi)
			# Mitat: verkkojen yhteinen laatikko = meta "puoli" (rapautunut on lohkoja, joilla on rakoja: sallitaan 15 %).
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for p in _pisteet(kivi):
				var l := kivi.global_transform.affine_inverse() * p
				lo = lo.min(l)
				hi = hi.max(l)
			var mitta := (hi - lo) / 2.0
			var vara := 0.15 if s[0] == "rapautunut" else (0.06 if s[0] == "liuske" else 0.01)
			var sopii := absf(mitta.x - puoli.x) < puoli.x * vara + 0.001 and absf(mitta.y - puoli.y) < puoli.y * vara + 0.001 and absf(mitta.z - puoli.z) < puoli.z * vara + 0.001
			_ok(sopii, "%s %s: koko %.0f x %.0f x %.0f mm (meta %.0f x %.0f x %.0f)" % [s[0], "iso" if s[1] else "pieni", mitta.x * 2000, mitta.y * 2000,
				mitta.z * 2000, puoli.x * 2000, puoli.y * 2000, puoli.z * 2000])
	_kamera(Vector3(0.0, 1.25, 1.75), Vector3(0.0, 0.02, 0.0), 30.0)
	await _frames(8)
	await _snap("m_1_kaikki")
	for r in 3:
		_kamera(Vector3(0.0, 0.5, 0.45 + 0.27 * r), Vector3(0.0, 0.04, -0.3 + 0.27 * r), 36.0)
		await _frames(3)
		await _snap("m_2_rivi%d" % r)
		_kamera(Vector3(0.0, 0.12, 0.5 + 0.27 * r), Vector3(0.0, 0.05, -0.3 + 0.27 * r), 36.0)
		await _frames(3)
		await _snap("m_3_rivi%d_sivulta" % r)
	for x: float in [-0.48, 0.0, 0.48]:
		_kamera(Vector3(x, 0.42, 0.3), Vector3(x, 0.04, -0.03), 34.0)
		await _frames(3)
		await _snap("m_4_lahi_%s" % ["vasen", "keski", "oikea"][int(round(x / 0.48)) + 1])
	# Sangot: tyhjä, 1 iso, 3 isoa, 3 + 2 ja täysi kantoasennossa.
	var sangot := [[0, 0, false], [1, 0, false], [3, 0, false], [3, 2, false], [3, 3, true], [0, 3, false], [2, 3, false]]
	for k in sangot.size():
		var s: Array = sangot[k]
		var sanko := Kivi.sanko(s[2])
		sanko.position = Vector3(-1.2 + 0.42 * k, 0, 1.6)
		add_child(sanko)
		var kivet := Node3D.new()
		sanko.add_child(kivet)
		Kivi.sangon_kivet(kivet, s[0], s[1])
		_paallekkain("sanko %d + %d" % [s[0], s[1]], kivet.get_children())
	_kamera(Vector3(0.05, 1.15, 3.0), Vector3(0.05, 0.12, 1.6), 34.0)
	await _frames(4)
	await _snap("m_5_sangot")
	_kamera(Vector3(-0.15, 1.3, 1.95), Vector3(-0.15, 0.1, 1.6), 34.0)
	await _frames(3)
	await _snap("m_6_sangot_ylhaalta_a")
	_kamera(Vector3(0.9, 1.3, 1.95), Vector3(0.9, 0.1, 1.6), 34.0)
	await _frames(3)
	await _snap("m_6_sangot_ylhaalta_b")
	_kamera(Vector3(0.48, 0.5, 2.3), Vector3(0.48, 0.2, 1.6), 30.0)
	await _frames(3)
	await _snap("m_7_sanko_kannossa")
	# Satunnaiset kivet (pelaajan poimimat): pahin läpimeno 12 sangossa.
	for k in 12:
		var kivet := Node3D.new()
		kivet.position = Vector3(6.0 + k, 0, 6.0)
		add_child(kivet)
		Kivi.sangon_kivet(kivet, 3, 3, 1000 + k * 37)
		_paallekkain("satunnainen sanko %d" % k, kivet.get_children())
	# Rannan kasa.
	var kasa := Node3D.new()
	kasa.position = Vector3(3.2, 0, 0.3)
	add_child(kasa)
	Kivi.kasa(kasa)
	_kamera(Vector3(3.2, 1.0, 2.6), Vector3(3.2, 0.15, 0.3), 36.0)
	await _frames(4)
	await _snap("m_8_kasa")
	_kamera(Vector3(3.9, 0.45, 1.3), Vector3(3.2, 0.15, 0.3), 36.0)
	await _frames(3)
	await _snap("m_9_kasa_lahelta")


## Käden asennot: tartunta, nosto, tutkiminen, sanko, sangosta kaivaminen ja heitto neljästä suunnasta sekä nivelrajat.
## Joka suunnasta kivi viedään sankoon (kelvoton kaivetaan sieltä itsestään ja heitetään) ja lisäksi yksi kivi heitetään suoraan.
func _kadet_testi() -> void:
	print("KG paikkoja %d, kiviä maassa %d" % [g._paikat.size(), g.kivet_maassa().size()])
	for nimi: String in ["vasen", "oikea", "kaukaa", "lahelta"]:
		var k := _suunnasta(nimi)
		await _poimi(nimi, k, true)
		g._action()
		await _vaihe("sankoon", 0.98)
		g.set_process(false)
		_asento("sangon yllä " + nimi)
		_hae("sanko")
		_lapimenot("sangon yllä " + nimi)
		await _kulmat("sanko_" + nimi, g._v.origin)
		g.set_process(true)
		if k.laji != "hyva":
			await _vaihe("ulos_tartu", 0.9)
			g.set_process(false)
			_asento("sangosta " + nimi)
			_hae("tartu", k.i, false)
			_kasi_kivessa("kaivaa sangosta %s" % nimi, g._kivet[k.i].n, true)
			await _kulmat("sangosta_" + nimi, g._v.origin)
			g.set_process(true)
			await _heitto(nimi + " sangosta")
		await Auto.vaiheeseen(g, "vapaa")
		await _wait(0.3)
		# Toinen kivi samasta suunnasta heitetään suoraan kädestä.
		k = _suunnasta(nimi)
		await _poimi(nimi + " 2", k, false)
		g._alt_action()
		await _heitto(nimi)
		await Auto.vaiheeseen(g, "vapaa")
		await _wait(0.3)


## Tartunnan kattavuus (--osa=kattavuus): jokainen kivilaji jokaiseen suuntaan ja etäisyyteen, jokaisessa kierrossa, jossa peli voi
## sen maahan panna (_maahan: KIVEN_KIERTO ± 0,3 ja puoli kierrosta). Nivelkorjaukset pelin kyynärpäällä ja vertailun vuoksi muilla
## (--haku), käden sovitus kiveen ja läpimenot. Kaikki lasketaan suoraan loppuasennosta ilman animaatiota.
func _kattavuus() -> void:
	g.set_process(false)
	var haku := OS.get_cmdline_user_args().has("--haku")
	var kivet: Array = []
	for laji: Array in [["hyva", true], ["hyva", false], ["liuske", true], ["liuske", false], ["haljennut", true], ["haljennut", false]]:
		var k := _maasta(laji[0], laji[1])
		if not k.is_empty():
			kivet.append(k)
	for k: Dictionary in g.kivet_maassa():
		if not kivet.any(func(x: Dictionary) -> bool: return x.i == k.i):
			(g._kivet[k.i].n as Node3D).position = Vector3(0, -5, 0)  # muut kivet pois tieltä
	# Ehdokkaat: "" = pelin oma kyynärpää; haussa lisäksi muut suunnat.
	var ehdokkaat: Array = [""]
	if haku:
		ehdokkaat += KYYNARPAAT
	var kierrot: Array = [-0.9, -0.6, -0.3, 0.0, 0.3, 0.6, 0.9] if haku else [g.KIVEN_KIERTO - g.KIERTO_VARA, g.KIVEN_KIERTO - g.KIERTO_VARA * 0.5,
		g.KIVEN_KIERTO, g.KIVEN_KIERTO + g.KIERTO_VARA * 0.5, g.KIVEN_KIERTO + g.KIERTO_VARA]
	var suunnat: Array = [-1.2, 0.0, 1.2] if haku else [-1.2, -0.8, -0.4, 0.0, 0.4, 0.8, 1.2]
	var huonot := {}
	var yht := 0
	for kv: Dictionary in kivet:
		var n: Node3D = g._kivet[kv.i].n
		var puoli: Vector3 = n.get_meta("puoli")
		var nimi := "%s %s" % [kv.laji, "iso" if kv.iso else "pieni"]
		for muu: Dictionary in kivet:
			(g._kivet[muu.i].n as Node3D).position = Vector3(0, -5, 0)  # yksi kivi kerrallaan hiekalla
		for a: float in suunnat:
			for r: float in [g.SADE_LAHI, (g.SADE_LAHI + g.SADE_KAUKANA) * 0.5, g.SADE_KAUKANA]:
				for dk: float in kierrot:
					for kaanto: Array in [[0.0, 0.0, 0.0], [PI, 0.0, 0.0], [0.0, 0.1, 0.1], [0.0, -0.1, 0.1], [PI, 0.1, -0.1], [PI, -0.1, -0.1]]:
						var p := Vector3(sin(a) * r, 0, cos(a) * r)
						if not g.paikka_kelpaa(p):
							continue  # peli ei pane kiveä sangon viereen eikä taakse
						var sade: Vector3 = p - g._hartia_kohti(p)
						n.transform = Transform3D(Basis(Vector3.UP, atan2(sade.x, sade.z) + dk + float(kaanto[0])) * Basis(Vector3.RIGHT, kaanto[1]) * Basis(Vector3.BACK, kaanto[2]),
							Vector3(p.x, g.ground_y(Vector2(p.x, p.z)) + puoli.y * g.UPOTUS, p.z))
						g._nojaus = Vector3.ZERO
						g.eye = g.silma
						_katso(n.position)
						g._kasi = kv.i
						g._vaihe = "tartu"
						g._sormet = 1.0
						g._valitse_kaanto(kv.i)
						g._v = g._kiven_ote(kv.i)
						g._nojaa(g._v.origin, 10.0)
						var kuvaus := "%s suunta %.1f etäisyys %.2f kierto %.2f%s kallellaan (%.1f, %.1f)" % [nimi, a, r, dk, " käännetty" if kaanto[0] > 0.0 else "", kaanto[1], kaanto[2]]
						yht += 1
						for e: Variant in ehdokkaat:
							g.ky_testi = Vector3.ZERO
							if e is Vector3:
								g.ky_testi = e
							var arv := _arvio()
							if int(arv[0]) > 0 or float(arv[1]) > 3.0:
								var avain := "%s | kierto %+.2f" % [e, dk]
								huonot[avain] = int(huonot.get(avain, 0)) + 1
								if e is String and e == "" and not haku:
									_asento("kattavuus " + kuvaus)
									_ok(false, "tartunta %s: nivelkorjauksia %d, käden virhe %.0f mm" % [kuvaus, arv[0], arv[1]])
						g.ky_testi = Vector3.ZERO
						g._kadet(true)
						if not haku and kaanto == [0.0, 0.0, 0.0] and absf(a) != 0.4:
							_kasi_kivessa("tarttuu %s" % kuvaus, n, true)
							var maa := INF
							for q in _iho(SORMET + ["hand"]):
								var l: Vector3 = g.to_local(q)
								maa = minf(maa, l.y - g.ground_y(Vector2(l.x, l.z)))
							_ok(maa > -0.004, "käsi %s: alin kohta %.1f mm hiekan pinnasta" % [kuvaus, maa * 1000.0])
							_lapimenot("tartu " + kuvaus, n)
							if a == 0.0 and dk == g.KIVEN_KIERTO and r > g.SADE_LAHI and r < g.SADE_KAUKANA:
								await _kulmat("katt_%s" % nimi.replace(" ", "_"), n.position)
								g.set_process(false)
	var per := yht / kierrot.size()
	for e: Variant in ehdokkaat:
		var rivi := ""
		for dk: float in kierrot:
			rivi += "  %+.2f: %3d" % [dk, int(huonot.get("%s | kierto %+.2f" % [e, dk], 0))]
		print("KATT kyynär %-18s huonoja / %d kierroittain:%s" % [("oma" if e is String and e == "" else str(e)), per, rivi])


## Maassa oleva kivi suunnasta: vasen (suurin x), oikea (pienin x), kaukaa (suurin z) tai läheltä (pienin etäisyys).
func _suunnasta(nimi: String) -> Dictionary:
	var paras := {}
	var paras_arvo := -INF
	for k: Dictionary in g.kivet_maassa():
		var p: Vector3 = k.p
		var arvo: float = {"vasen": p.x, "oikea": -p.x, "kaukaa": p.z, "lahelta": -p.length()}[nimi]
		if arvo > paras_arvo:
			paras_arvo = arvo
			paras = k
	return paras


## Kivi maasta käteen: tartunta, nosto ja tutkiminen tarkistuksineen (kuvat = kuvat joka vaiheesta).
func _poimi(nimi: String, k: Dictionary, kuvat: bool) -> void:
	_katso(k.p)
	await _frames(4)
	g._action()
	await _vaihe("tartu", 0.95)
	g.set_process(false)
	_asento("tartu %s (%s %s, paikka %s)" % [nimi, k.laji, "iso" if k.iso else "pieni", (k.p as Vector3).snapped(Vector3.ONE * 0.01)])
	_hae("tartu", k.i)
	_kasi_kivessa("tarttuu %s" % nimi, g._kivet[k.i].n, true)
	_lapimenot("tartu " + nimi, g._kivet[k.i].n)
	if kuvat:
		await _kulmat("tartu_" + nimi, k.p)
	g.set_process(true)
	await _vaihe("nosto", 0.5)
	g.set_process(false)
	_asento("nosto puolivälissä " + nimi)
	_hae("keski")
	if kuvat and nimi == "vasen":
		await _kulmat("nosto", g._v.origin)
	g.set_process(true)
	await _vaihe("kadessa")
	await _wait(0.5)
	g.set_process(false)
	_asento("tutkii %s (%s)" % [nimi, k.laji])
	_hae("tutki")
	_kasi_kivessa("tutkii %s (%s %s)" % [nimi, k.laji, "iso" if k.iso else "pieni"], g._kivet[k.i].n, false)
	_lapimenot("tutkii " + nimi)
	if kuvat:
		await _kulmat("tutki_" + nimi, g._v.origin)
	g.set_process(true)


## Heiton asennot: käsi takana ja irrotus.
func _heitto(nimi: String) -> void:
	await _vaihe("heitto", 0.5)
	g.set_process(false)
	_asento("heitto takana " + nimi)
	_hae("taakse")
	_lapimenot("heitto takana " + nimi)
	if not nimi.ends_with("sangosta"):
		await _kulmat("heitto_taakse_" + nimi.replace(" ", "_"), g._v.origin)
	g.set_process(true)
	await _vaihe("heitto", 0.97)
	g.set_process(false)
	_asento("heitto irti " + nimi)
	_hae("irti")
	if not nimi.ends_with("sangosta"):
		await _kulmat("heitto_irti_" + nimi.replace(" ", "_"), g._v.origin)
	g.set_process(true)
