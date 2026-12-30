extends RefCounted
## Ylen TV-ryhmä lavatansseissa 90-luvulla (lava_game.gd, valssin TV-ilta): Betacam-kamera nestepääjalustalla ja sen kuvaaja,
## äänimies puomimikin kanssa sekä kuvausvalo jalallaan. Esikuvat (Wikimedia Commons, vain muodon malliksi): Sony BVW-300AP
## jalustalla (harmaa runko, kantokahva, vaahtomuovinen mikki, vihreä raita zoomissa, suorakulmainen vastavalosuoja) ja rannalla
## kuvaava ryhmä (puomi molemmissa käsissä pään yläpuolella). Etsin on studiomallinen kuvaputki kahvan päällä: kuvaaja seisoo
## kameran takana kahden ohjaustangon välissä.
## Solmun origo lattiassa objektiivin alla, -Z = tanssijoihin päin, +X = kuvaajan oikea.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")

const LINSSI_Y := 1.42  # objektiivin akselin korkeus lattiasta
const TANKO_R := 0.015  # ohjaustangon kumikahva
const PUOMI_R := 0.014
const KUVAAJA := Vector3(0, 0, 0.88)
const AANIMIES := Vector3(-2.0, 0, -0.35)
const VALO := Vector3(1.9, 0, 0.35)
const VALO_Y := 2.5
## Puomin otteet äänimiehen avaruudessa: oikea käsi takana pään vieressä, vasen edessä ylempänä; puomi kulkee pään yli.
const OTE_TAKA := Vector3(0.26, 1.80, 0.0)
const OTE_ETU := Vector3(-0.22, 1.94, -0.14)
const LAUKKU := Vector3(0.66, 0, 0.50)  # mikserilaukku äänimiehen avaruudessa, kaapelin päässä


## Koko ryhmä solmuun isa (jo paikallaan ja suunnattu). Palauttaa osat: kamera, kuvaaja, aanimies, valo (SpotLight3D).
static func tee(isa: Node3D) -> Dictionary:
	var mi: MeshInstance3D = _kamera().solmu(isa, "TV-kamera")
	var o := {"kamera": mi}
	var k := Looks.make(isa, {"shirt": Color(0.2, 0.2, 0.22), "pants": Color(0.3, 0.3, 0.35), "hair": "Hair_Buzzed",
		"hair_color": Color(0.3, 0.25, 0.2), "height": 1.8, "shoe": "tyokenka"})
	k.position = KUVAAJA
	k.play("Idle", 0.0)
	for s: float in [1.0, -1.0]:
		var t := tangon_paa(s)
		_tartu(k, "_r" if s > 0.0 else "_l", TANKO_R, (t[1] + t[2]) / 2.0 - KUVAAJA, t[2] - t[1], Vector3(0.40 * s, 1.10, -0.10), Vector3.DOWN)
	o["kuvaaja"] = k
	var a := Looks.make(isa, {"shirt": Color(0.85, 0.85, 0.8), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_SimpleParted",
		"hair_color": Color(0.5, 0.4, 0.3), "height": 1.76, "shoe": "tyokenka"})
	a.position = AANIMIES
	# Mikki parin eteen kuvan yläpuolelle: puomin vaakasuunta (kohti pistettä tanssilattian puolella) kääntää miestä kyljittäin.
	var d := OTE_ETU - OTE_TAKA
	var kohti := Vector3(-0.7, 0, -3.2) - AANIMIES
	a.rotation.y = atan2(-kohti.x, -kohti.z) - atan2(-d.x, -d.z)
	a.play("Idle", 0.0)
	var ak := d.normalized()
	var eteen := Vector3(d.z, 0, -d.x).normalized()
	_tartu(a, "_r", PUOMI_R, OTE_TAKA, ak, Vector3(0.40, 1.45, -0.17), eteen if eteen.z < 0.0 else -eteen)
	_tartu(a, "_l", PUOMI_R, OTE_ETU, ak, Vector3(-0.30, 1.68, -0.02), eteen if eteen.z < 0.0 else -eteen)
	var luurit := Node3D.new()
	_kuulokkeet().solmu(luurit)
	a.attach("Head", luurit, Vector3(0, 0.045, 0.0))
	_puomi(ak).solmu(a, "Mikkipuomi")
	o["aanimies"] = a
	var laukku: MeshInstance3D = _mikseri().solmu(isa, "Mikserilaukku")
	laukku.transform = a.transform * Transform3D(Basis(Vector3.UP, 0.4), LAUKKU)
	_valaisin().solmu(isa, "Kuvausvalo").position = VALO
	var valo := SpotLight3D.new()
	valo.position = VALO + Vector3(0, VALO_Y, -0.16)
	valo.light_energy = 3.0
	valo.spot_range = 16.0
	valo.light_color = Color(1.0, 0.95, 0.85)
	isa.add_child(valo)
	o["valo"] = valo
	var kyltti := B.sign_plate(isa, "KESÄILLAN VALSSI · TV", Color(0.1, 0.15, 0.35), Color(1.0, 1.0, 0.7), 0.08, 13, Color(0.9, 0.9, 0.5), "lihava")
	kyltti.position = Vector3(0, 0.74, -0.24)
	kyltti.rotation.y = PI  # teksti tanssijoihin päin
	return o


## Ohjaustangon tyvi, mutka ja kahvan pää (s = 1 oikea, -1 vasen). Kahva taipuu ulos kuin ohjaustanko: kämmen on päällä ja ranne suorana.
static func tangon_paa(s: float) -> Array:
	return [Vector3(0.075 * s, LINSSI_Y - 0.21, 0.06), Vector3(0.19 * s, LINSSI_Y - 0.25, 0.44), Vector3(0.345 * s, LINSSI_Y - 0.25, 0.47)]


## Ote tangosta niin, että sormet osoittavat kyynärvarren jatkeena: kyynar = kyynärpään paikka, kammen = mihin päin kämmen painaa.
static func _tartu(ch: Node3D, lr: String, sade: float, p: Vector3, akseli: Vector3, kyynar: Vector3, kammen: Vector3) -> void:
	var ak := akseli.normalized()
	var varsi := p - kyynar
	var sormet := (varsi - ak * varsi.dot(ak)).normalized()
	var sisaan := ak.cross(sormet)
	Ote.tartu(ch, lr, sade, p, ak, sisaan if sisaan.dot(kammen) > 0.0 else -sisaan, sormet, kyynar)


static func _mat(c: Color, karheus: float, metalli := 0.0, hehku := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = karheus
	m.metallic = metalli
	if hehku > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = hehku
	return m


## Suorakulmainen pyöreäkulmainen poikkileikkaus kohdassa z.
static func _suora(x: float, y: float, z: float, lev: float, kork: float, eks := 7.0) -> PackedVector3Array:
	return Muoto.soikio(Vector3(x, y, z), Vector3(lev, 0, 0), Vector3(0, kork, 0), 32, eks)


## Laatikko, jonka reunat viistetään v:n verran.
static func _laatikko(m: RefCounted, a: Vector3, b: Vector3, mat: Material, v := 0.006) -> void:
	var c := (a + b) / 2.0
	var p := (b - a).abs() / 2.0
	var z0 := minf(a.z, b.z)
	var z1 := maxf(a.z, b.z)
	m.loft([_suora(c.x, c.y, z0, p.x - v, p.y - v, 9.0), _suora(c.x, c.y, z0 + v, p.x, p.y, 9.0),
		_suora(c.x, c.y, z1 - v, p.x, p.y, 9.0), _suora(c.x, c.y, z1, p.x - v, p.y - v, 9.0)], mat)


static func _kamera() -> RefCounted:
	var m := Muoto.new()
	var harmaa := _mat(Color(0.27, 0.275, 0.285), 0.6)
	var tumma := _mat(Color(0.07, 0.07, 0.075), 0.65)
	var musta := _mat(Color(0.025, 0.025, 0.028), 0.85)
	var metalli := _mat(Color(0.55, 0.56, 0.58), 0.35, 0.8)
	var puna := _mat(Color(0.75, 0.06, 0.05), 0.5)
	var vihrea := _mat(Color(0.05, 0.5, 0.25), 0.4)
	var vaalea := _mat(Color(0.72, 0.73, 0.70), 0.6)
	var naytto := _mat(Color(0.45, 0.52, 0.42), 0.3)
	var lasi := _mat(Color(0.05, 0.07, 0.15), 0.05, 0.5)
	var kuva := _mat(Color(0.55, 0.68, 0.8), 0.4, 0.0, 0.9)
	var rec := _mat(Color(1.0, 0.08, 0.05), 0.4, 0.0, 2.0)
	var y := LINSSI_Y
	var eteen := Vector3(0, 0, -1)
	# Runko: kameraosa edessa, leveampi nauhuriosa takana, akku ja olkapaan kaari alla.
	_laatikko(m, Vector3(-0.052, y - 0.085, -0.10), Vector3(0.052, y + 0.10, 0.06), harmaa, 0.008)
	_laatikko(m, Vector3(-0.060, y - 0.095, 0.062), Vector3(0.060, y + 0.105, 0.25), harmaa, 0.008)
	_laatikko(m, Vector3(-0.045, y - 0.075, 0.25), Vector3(0.045, y + 0.055, 0.30), tumma, 0.008)
	_laatikko(m, Vector3(-0.040, y - 0.118, -0.06), Vector3(0.040, y - 0.080, 0.20), musta, 0.006)
	# Oikea kylki: kasettiluukku, punainen merkkilaatta ja arvokilpi. Vasen kylki: laskurin naytto, napit ja aanitason saatimet.
	_laatikko(m, Vector3(0.058, y - 0.065, 0.078), Vector3(0.063, y + 0.085, 0.235), tumma, 0.002)
	_laatikko(m, Vector3(0.062, y + 0.045, 0.15), Vector3(0.0645, y + 0.066, 0.225), puna, 0.001)
	_laatikko(m, Vector3(0.062, y + 0.048, 0.10), Vector3(0.0645, y + 0.063, 0.140), vaalea, 0.001)
	_laatikko(m, Vector3(-0.063, y + 0.005, 0.085), Vector3(-0.058, y + 0.090, 0.235), tumma, 0.002)
	_laatikko(m, Vector3(-0.0645, y + 0.040, 0.10), Vector3(-0.062, y + 0.075, 0.165), naytto, 0.001)
	for i in 3:
		m.tanko(Vector3(-0.062, y + 0.066 - i * 0.018, 0.195), Vector3(-0.069, y + 0.066 - i * 0.018, 0.195), 0.006, vaalea if i == 0 else harmaa)
	for i in 4:
		m.tanko(Vector3(-0.050, y - 0.045, -0.06 + i * 0.026), Vector3(-0.058, y - 0.045, -0.06 + i * 0.026), 0.0055, tumma)
	for i in 5:  # jaahdytysraot nauhurin alaosassa
		_laatikko(m, Vector3(-0.0625, y - 0.030 - i * 0.011, 0.10), Vector3(-0.058, y - 0.024 - i * 0.011, 0.22), tumma, 0.001)
	# Kantokahva: tolpat ja vaahtomuovilla paallystetty tanko.
	m.putki([Vector3(0, y + 0.095, -0.075), Vector3(0, y + 0.165, -0.060), Vector3(0, y + 0.185, -0.02), Vector3(0, y + 0.187, 0.08),
		Vector3(0, y + 0.185, 0.175), Vector3(0, y + 0.165, 0.205), Vector3(0, y + 0.10, 0.215)], 0.0095, tumma, 12, 5)
	m.tanko(Vector3(0, y + 0.187, 0.0), Vector3(0, y + 0.187, 0.155), 0.0165, musta, -1.0, 16)
	# Zoomobjektiivi: kiinnityslaippa, uritetut renkaat, vihrea raita ja suorakulmainen vastavalosuoja.
	m.sorvi(Vector3(0, y, -0.10), eteen, [Vector2(0.050, 0.0), Vector2(0.050, 0.012), Vector2(0.040, 0.014), Vector2(0.040, 0.055)], tumma, 32)
	for q: Array in [[0.055, 0.044, 0.034], [0.112, 0.050, 0.040]]:
		var z: float = -0.10 - q[0]
		var r: float = q[1]
		m.sorvi(Vector3(0, y, z), eteen, [Vector2(0.038, 0.0), Vector2(r, 0.002), Vector2(r, q[2]), Vector2(0.040, q[2] + 0.002)], musta, 32)
		for k in 24:
			var an := TAU * k / 24.0
			var s := Vector3(cos(an), sin(an), 0) * r
			m.tanko(Vector3(0, y, z - 0.005) + s, Vector3(0, y, z - float(q[2]) + 0.004) + s, 0.0022, tumma, -1.0, 5)
	m.sorvi(Vector3(0, y, -0.191), eteen, [Vector2(0.040, 0.0), Vector2(0.0465, 0.001), Vector2(0.0465, 0.017), Vector2(0.040, 0.018)], tumma, 32)
	m.sorvi(Vector3(0, y, -0.252), eteen, [Vector2(0.040, 0.0), Vector2(0.0505, 0.001), Vector2(0.0505, 0.005), Vector2(0.040, 0.006)], vihrea, 32)
	m.sorvi(Vector3(0, y, -0.256), eteen, [Vector2(0.044, 0.0), Vector2(0.051, 0.003), Vector2(0.051, 0.022)], tumma, 32)
	m.loft([Muoto.soikio(Vector3(0, y, -0.268), Vector3(0.052, 0, 0), Vector3(0, 0.052, 0), 32, 2.0), _suora(0, y, -0.30, 0.072, 0.058, 5.0),
		_suora(0, y, -0.365, 0.082, 0.064), _suora(0, y, -0.365, 0.078, 0.060), _suora(0, y, -0.30, 0.066, 0.053, 5.0),
		Muoto.soikio(Vector3(0, y, -0.275), Vector3(0.048, 0, 0), Vector3(0, 0.048, 0), 32, 2.0)], musta, false)
	m.sorvi(Vector3(0, y, -0.274), eteen, [Vector2(0.049, 0.0), Vector2(0.038, 0.007), Vector2(0.020, 0.011), Vector2(0.0, 0.012)], lasi, 28)
	# Zoomin moottorikahva objektiivin oikealla kyljella, hihna yli.
	m.loft([_suora(0.062, y - 0.006, -0.135, 0.020, 0.030, 3.0), _suora(0.069, y - 0.006, -0.150, 0.027, 0.040, 3.0),
		_suora(0.069, y - 0.008, -0.215, 0.026, 0.038, 3.0), _suora(0.062, y - 0.008, -0.232, 0.018, 0.026, 3.0)], tumma)
	m.putki([Vector3(0.080, y - 0.038, -0.19), Vector3(0.108, y - 0.020, -0.19), Vector3(0.108, y + 0.018, -0.18), Vector3(0.080, y + 0.030, -0.17)], 0.008, musta, 8, 5)
	# Mikrofoni vaahtomuovisuojassa oikealla etukulmassa.
	m.tanko(Vector3(0.050, y + 0.07, -0.06), Vector3(0.078, y + 0.105, -0.07), 0.008, tumma)
	m.tanko(Vector3(0.078, y + 0.11, -0.02), Vector3(0.078, y + 0.11, -0.13), 0.011, tumma)
	m.sorvi(Vector3(0.078, y + 0.11, -0.10), eteen, [Vector2(0.0, 0.0), Vector2(0.022, 0.002), Vector2(0.026, 0.015), Vector2(0.026, 0.135),
		Vector2(0.021, 0.152), Vector2(0.010, 0.160), Vector2(0.0, 0.161)], musta, 20)
	# Studioetsin kahvan paalla: laatikko, taakse avautuva suppilo ja kuva; edessa punainen tally-valo.
	m.tanko(Vector3(0, y + 0.19, -0.035), Vector3(0, y + 0.235, -0.035), 0.013, metalli)
	_laatikko(m, Vector3(-0.080, y + 0.23, -0.115), Vector3(0.080, y + 0.365, 0.05), tumma, 0.012)
	m.loft([_suora(0, y + 0.2975, 0.045, 0.074, 0.061), _suora(0, y + 0.2975, 0.135, 0.088, 0.073), _suora(0, y + 0.2975, 0.135, 0.084, 0.069),
		_suora(0, y + 0.2975, 0.052, 0.068, 0.055)], musta, false)
	_laatikko(m, Vector3(-0.062, y + 0.25, 0.050), Vector3(0.062, y + 0.345, 0.0535), kuva, 0.001)
	_laatikko(m, Vector3(-0.022, y + 0.366, -0.10), Vector3(0.022, y + 0.384, -0.07), rec, 0.004)
	# Nestepaa: levy, rumpu, saatonuppi, kaulus ja kulho.
	_laatikko(m, Vector3(-0.045, y - 0.135, -0.10), Vector3(0.045, y - 0.118, 0.18), metalli, 0.003)
	_laatikko(m, Vector3(-0.052, y - 0.158, -0.07), Vector3(0.052, y - 0.135, 0.14), tumma, 0.004)
	m.tanko(Vector3(-0.075, y - 0.215, 0.03), Vector3(0.075, y - 0.215, 0.03), 0.060, tumma, -1.0, 28)
	m.tanko(Vector3(-0.083, y - 0.215, 0.03), Vector3(0.083, y - 0.215, 0.03), 0.036, harmaa, -1.0, 24)
	m.tanko(Vector3(0.03, y - 0.20, -0.02), Vector3(0.03, y - 0.20, -0.055), 0.012, puna, -1.0, 14)
	m.sorvi(Vector3(0, y - 0.255, 0.03), Vector3.DOWN, [Vector2(0.045, 0.0), Vector2(0.045, 0.03), Vector2(0.062, 0.034), Vector2(0.062, 0.062),
		Vector2(0.085, 0.066), Vector2(0.085, 0.092), Vector2(0.050, 0.120), Vector2(0.0, 0.125)], tumma, 28)
	for s: float in [1.0, -1.0]:  # ohjaustangot ja kumikahvat
		var t := tangon_paa(s)
		var suunta: Vector3 = (t[2] - t[1]).normalized()
		m.putki([t[0], t[0].lerp(t[1], 0.5), t[1] - (t[1] - t[0]).normalized() * 0.03, t[1] + suunta * 0.02, t[2]], 0.0095, metalli, 12, 5)
		m.sorvi(t[1] + suunta * 0.018, suunta, [Vector2(0.0, 0.0), Vector2(TANKO_R, 0.001), Vector2(TANKO_R, 0.138), Vector2(0.010, 0.145), Vector2(0.0, 0.146)], musta, 16)
		m.tanko(Vector3(0.20 * s, 0.795, -0.24), Vector3(0.055 * s, y - 0.345, -0.01), 0.0035, vaalea, -1.0, 6)  # kyltin naru jalustan kaulukseen
	# Jalat: ylhaalla kaksi rinnakkaista putkea, alhaalla yksi, lukko valissa, kumitassu; valituki lahella lattiaa.
	var juuri := Vector3(0, y - 0.335, 0.03)
	var napa := Vector3(0, 0.36, 0.03)
	for k in 3:
		var an := PI / 2.0 + TAU * k / 3.0
		var u := Vector3(cos(an), 0, sin(an))
		var sivu := Vector3(-u.z, 0, u.x) * 0.026
		var yla := juuri + u * 0.075
		var ala := Vector3(0, 0.02, 0.03) + u * 0.52
		var lukko := yla.lerp(ala, 0.52)
		m.tanko(yla + sivu, lukko + sivu, 0.0115, metalli)
		m.tanko(yla - sivu, lukko - sivu, 0.0115, metalli)
		m.tanko(yla - sivu * 1.6, yla + sivu * 1.6, 0.020, tumma)
		m.tanko(lukko - sivu * 1.6, lukko + sivu * 1.6, 0.020, tumma)
		m.tanko(lukko + (yla - lukko) * 0.25, ala, 0.0125, tumma)
		m.sorvi(Vector3(ala.x, 0.0, ala.z), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.030, 0.001), Vector2(0.030, 0.012), Vector2(0.014, 0.034), Vector2(0.0, 0.035)], musta, 16)
		m.tanko(napa, yla.lerp(ala, 0.76), 0.008, tumma)
	m.tanko(napa + Vector3(0, 0.012, 0), napa - Vector3(0, 0.012, 0), 0.028, tumma, -1.0, 16)
	# Kaapeli nauhurin takaa lattialle ja lavan suuntaan.
	m.putki([Vector3(0.02, y - 0.05, 0.295), Vector3(0.05, y - 0.16, 0.37), Vector3(0.10, 0.75, 0.30), Vector3(0.20, 0.10, 0.20), Vector3(0.34, 0.012, 0.10),
		Vector3(0.75, 0.010, 0.22), Vector3(1.25, 0.010, 0.10), Vector3(1.80, 0.010, 0.42)], 0.0065, musta, 8, 6)
	return m


## Puomi äänimiehen avaruudessa: kolmiosainen putki, kärjessä jousikiinnitys ja karvasuojainen mikki, johto kierteellä putken pinnassa.
static func _puomi(ak: Vector3) -> RefCounted:
	var m := Muoto.new()
	var putki := _mat(Color(0.05, 0.05, 0.055), 0.4, 0.2)
	var metalli := _mat(Color(0.5, 0.5, 0.52), 0.35, 0.7)
	var karva := _mat(Color(0.34, 0.33, 0.32), 1.0)
	var kumi := _mat(Color(0.03, 0.03, 0.03), 0.9)
	var a := OTE_TAKA - ak * 0.22
	var v1 := OTE_ETU + ak * 0.55
	var v2 := OTE_ETU + ak * 1.55
	var b := OTE_ETU + ak * 2.55
	m.tanko(a, v1, PUOMI_R, putki, -1.0, 14)
	m.tanko(v1, v2, 0.0115, putki, -1.0, 14)
	m.tanko(v2, b, 0.0090, putki, -1.0, 12)
	m.tanko(v1 - ak * 0.02, v1 + ak * 0.03, 0.018, metalli, -1.0, 16)
	m.tanko(v2 - ak * 0.02, v2 + ak * 0.03, 0.0155, metalli, -1.0, 16)
	m.sorvi(a, -ak, [Vector2(PUOMI_R, 0.0), Vector2(0.017, 0.002), Vector2(0.017, 0.022), Vector2(0.0, 0.026)], kumi, 14)
	# Mikki riippuu kärjestä ja osoittaa viistosti alas pariin.
	var alas := (ak * 0.55 + Vector3.DOWN * 0.85).normalized()
	m.tanko(b, b + Vector3(0, -0.05, 0), 0.007, metalli)
	m.sorvi(b + Vector3(0, -0.05, 0) - alas * 0.07, alas, [Vector2(0.0, 0.0), Vector2(0.030, 0.006), Vector2(0.044, 0.025), Vector2(0.047, 0.07),
		Vector2(0.047, 0.21), Vector2(0.042, 0.25), Vector2(0.026, 0.275), Vector2(0.0, 0.285)], karva, 22)
	m.putki([a, a + Vector3(0.05, -0.25, 0.10), Vector3(0.50, 1.0, 0.24), Vector3(0.60, 0.50, 0.36), LAUKKU + Vector3(-0.06, 0.262, -0.04)], 0.004, kumi, 6, 6)
	return m


## Äänimiehen suljetut kuulokkeet: origo korvien välissä, sanka päälaen yli.
static func _kuulokkeet() -> RefCounted:
	var m := Muoto.new()
	var musta := _mat(Color(0.03, 0.03, 0.033), 0.7)
	var pehmuste := _mat(Color(0.06, 0.06, 0.065), 0.95)
	for s: float in [1.0, -1.0]:
		m.sorvi(Vector3(0.070 * s, 0, 0), Vector3(s, 0, 0), [Vector2(0.0, 0.0), Vector2(0.034, 0.001), Vector2(0.040, 0.007), Vector2(0.038, 0.016)], pehmuste, 24)
		m.sorvi(Vector3(0.085 * s, 0, 0), Vector3(s, 0, 0), [Vector2(0.038, 0.0), Vector2(0.036, 0.012), Vector2(0.026, 0.020), Vector2(0.0, 0.021)], musta, 24)
	m.putki([Vector3(-0.099, 0.01, 0), Vector3(-0.104, 0.07, 0), Vector3(-0.075, 0.135, 0), Vector3(0, 0.166, 0), Vector3(0.075, 0.135, 0),
		Vector3(0.104, 0.07, 0), Vector3(0.099, 0.01, 0)], 0.008, musta, 10, 6)
	return m


## Kenttämikseri alumiinilaukussaan lattialla.
static func _mikseri() -> RefCounted:
	var m := Muoto.new()
	var alu := _mat(Color(0.62, 0.63, 0.65), 0.4, 0.6)
	var musta := _mat(Color(0.04, 0.04, 0.045), 0.6)
	var mittari := _mat(Color(0.95, 0.88, 0.62), 0.4, 0.0, 0.6)
	var nuppi := _mat(Color(0.7, 0.7, 0.72), 0.4)
	_laatikko(m, Vector3(-0.21, 0.0, -0.15), Vector3(0.21, 0.24, 0.15), alu, 0.010)
	_laatikko(m, Vector3(-0.185, 0.235, -0.125), Vector3(0.185, 0.262, 0.125), musta, 0.004)
	for s: float in [-1.0, 1.0]:
		_laatikko(m, Vector3(s * 0.10 - 0.055, 0.258, -0.10), Vector3(s * 0.10 + 0.055, 0.268, -0.035), mittari, 0.002)
	for i in 5:
		m.tanko(Vector3(-0.14 + i * 0.07, 0.26, 0.05), Vector3(-0.14 + i * 0.07, 0.282, 0.05), 0.014, nuppi, 0.012, 14)
	m.putki([Vector3(-0.07, 0.13, -0.150), Vector3(-0.065, 0.13, -0.185), Vector3(0.065, 0.13, -0.185), Vector3(0.07, 0.13, -0.150)], 0.009, musta, 8, 4)
	return m


## Kuvausvalo: punaoranssi lamppupää neljällä läpällä teleskooppijalan päässä; valo osoittaa tanssijoihin (-Z, viistosti alas).
static func _valaisin() -> RefCounted:
	var m := Muoto.new()
	var oranssi := _mat(Color(0.80, 0.22, 0.08), 0.5)
	var musta := _mat(Color(0.03, 0.03, 0.033), 0.7)
	var metalli := _mat(Color(0.55, 0.56, 0.58), 0.35, 0.8)
	var kupu := _mat(Color(1.0, 0.93, 0.78), 0.4, 0.0, 3.0)
	for q: Array in [[0.10, 1.05, 0.0165], [1.05, 1.80, 0.0135], [1.80, VALO_Y - 0.15, 0.0105]]:
		m.tanko(Vector3(0, q[0], 0), Vector3(0, q[1], 0), q[2], metalli, -1.0, 14)
		m.tanko(Vector3(0, float(q[1]) - 0.035, 0), Vector3(0, float(q[1]) + 0.012, 0), float(q[2]) + 0.006, musta, -1.0, 14)
	for k in 3:
		var an := PI / 2.0 + TAU * k / 3.0
		var u := Vector3(cos(an), 0, sin(an))
		m.tanko(Vector3(0, 0.62, 0) + u * 0.02, Vector3(0, 0.02, 0) + u * 0.48, 0.0095, metalli)
		m.tanko(Vector3(0, 0.16, 0) + u * 0.02, Vector3(0, 0.25, 0) + u * 0.30, 0.0065, metalli)
		m.tanko(Vector3(0, 0.02, 0) + u * 0.465, Vector3(0, 0.02, 0) + u * 0.50, 0.018, musta)
	# Haarukka ja lamppupaa.
	m.putki([Vector3(-0.125, VALO_Y, 0), Vector3(-0.125, VALO_Y - 0.10, 0), Vector3(-0.09, VALO_Y - 0.145, 0), Vector3(0.09, VALO_Y - 0.145, 0),
		Vector3(0.125, VALO_Y - 0.10, 0), Vector3(0.125, VALO_Y, 0)], 0.007, musta, 8, 4)
	var suunta := Vector3(0, -0.22, -1).normalized()
	var p := Vector3(0, VALO_Y, 0)
	m.sorvi(p - suunta * 0.12, suunta, [Vector2(0.0, 0.0), Vector2(0.055, 0.004), Vector2(0.085, 0.03), Vector2(0.105, 0.09), Vector2(0.108, 0.20),
		Vector2(0.102, 0.20), Vector2(0.095, 0.10)], oranssi, 28)
	m.sorvi(p, suunta, [Vector2(0.098, 0.0), Vector2(0.05, 0.004), Vector2(0.0, 0.006)], kupu, 24)
	var x := Vector3.RIGHT
	var ylos := x.cross(suunta).normalized()
	if ylos.y < 0.0:
		ylos = -ylos
	var suu := p + suunta * 0.082
	for l: Array in [[ylos, x], [-ylos, x], [x, ylos], [-x, ylos]]:  # lapat hieman auki, ohut pelti
		var ulos: Vector3 = l[0]
		var pitkin: Vector3 = l[1]
		var levyn: Vector3 = (suunta + ulos * 0.45).normalized()
		var norm := levyn.cross(pitkin).normalized() * 0.0015
		var r := []
		for t: float in [0.0, 0.15]:
			var kk := suu + ulos * 0.104 + levyn * t
			var w := pitkin * (0.075 + t * 0.35)
			r.append(PackedVector3Array([kk - w - norm, kk + w - norm, kk + w + norm, kk - w + norm]))
		m.loft(r, musta)
	m.putki([Vector3(0, VALO_Y - 0.02, 0.12), Vector3(0.03, VALO_Y - 0.25, 0.10), Vector3(0.02, 1.4, 0.04), Vector3(0.03, 0.5, 0.05), Vector3(0.10, 0.012, 0.16),
		Vector3(0.5, 0.010, 0.4)], 0.005, musta, 6, 6)
	return m
