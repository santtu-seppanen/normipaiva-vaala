extends RefCounted
## Savusaunan kiuas (mokki.gd _build_savusauna, kiuas_game.gd): luonnonkivistä savilaastilla muurattu pesä ilman savupiippua.
## Kivet lepäävät pesän yllä rautakiskojen varassa, ja tuli ja savu nousevat kivien välistä saunaan: muuri ja kivet ovat nokiset.
## Esikuva (docs/minipelien-grafiikka.md): pesä 70-80 cm korkea, kivet kaarien tai kiskojen päällä, isoimmat alimpina ja
## pienemmät ylempänä, kivet pyöristyneitä luonnonkiviä.
## Kiukaan kehys: origo lattialla kiukaan keskellä, pesän suu -X (saunan keskelle), ala X ±0,475 ja Z ±0,45, -Z = lauteiden puoli.
## Eturivin kuusi kiveä suun yllä ovat ne, jotka rapautuvat kuumimmassa kohdassa ja vaihdetaan (kiuas_game.gd): kolme isoa
## kiskoilla, kaksi pientä niiden väleissä ja yksi päällimmäisenä. Takana pysyvä nokinen kiviröykkiö.

const B := preload("res://scripts/build.gd")
const Kivi := preload("res://scripts/kiuaskivi.gd")

const ALA := Vector2(0.475, 0.45)  # alan puolikkaat (X, Z)
const SEINA := 0.17  # muurin paksuus
const SAUMA := 0.02  # kivet ulkonevat savilaastista tämän verran
const SUU := Vector2(0.2, 0.4)  # pesän suun puolileveys (Z) ja korkeus
const KAMANA_Y := 0.52  # suun kamanakiven laki = kiskojen alapinta
const KISKO := 0.03  # kiskon sivu
const ARINA_Y := 0.55  # kiskojen laki: kivet lepäävät tällä
const KISKOT_X: Array[float] = [-0.29, -0.19, -0.09, 0.01, 0.11, 0.21]
const REUNA_Y := 0.71  # sivu- ja takamuurin laki
const ETURIVI_X := -0.24  # vaihdettavien kivien rivi suun yllä
const ROYKKIO_X := -0.105  # pysyvä röykkiö alkaa tästä (eturivin taakse jää käden mentävä rako)
const PAIKKOJA := 6
const ISOT_PAIKAT := 3  # paikat 0-2 ovat isoille kiville (kiskoilla), 3-5 pienille (kivien päällä)
const PAIKAN_Z: Array[float] = [-0.165, 0.0, 0.165, -0.0825, 0.0825, 0.0]
const PAIKAN_Y: Array[float] = [0.606, 0.606, 0.606, 0.684, 0.684, 0.728]  # keskipisteen korkeus suunnilleen (tähtäys, tyhjä paikka)
## Paikan kivi lepää näiden paikkojen kivien päällä.
const TUET: Array = [[], [], [], [0, 1], [1, 2], [3, 4]]
const VANHA := -1  # tila: vanha rapautunut kivi paikallaan
const TYHJA := -2
const KAANNETTY := 8  # tila: uuden kiven numero + tämä = kivi on paikassa puoli kierrosta käännettynä (niin päin kuin se kädestä laskettiin)
const VANHA_SIEMEN := 700
const UUSI_SIEMEN := 500  # uudet kivet: samat kuin sangossa (kiuaskivi.gd sangon_kivet), 0-2 isot ja 3-5 pienet
const SUURENNOS := 50.0  # TriangleMesh.intersect_ray ei näe muutaman millin kolmioita: verkot suurennetaan (kuten tools/testit/asento.gd)
## Pelaaja kiukaan edessä (kiuas_game.gd:n origo lattialla; katse +X) ja silmä ja oikea hartia pelin kehyksessä: kivet käännetään
## paikoillaan niin, että käsi tulee niiden päälle sormet hartiasta poispäin (kivikasi.gd kiven_suunta, sama kaava).
const PELAAJA := Vector3(-0.92, 0.0, -0.17)
const SILMA := Vector3(0.0, 1.42, -0.05)
const HARTIA := Vector3(0.17, -0.21, 0.07)
const KIVEN_KIERTO := 0.3
const PENKKI_Y := 0.44  # alalauteen laki kiukaan kehyksessä (mokki.gd LAUDE_ALA 0,53 - lattia 0,09)
## Uudet kivet alalauteella ennen ladontaa (kiven numero -> paikka): isot etummaisella lankulla, pienet takimmaisella. Lähin kivi
## on 9 cm kiukaan etuseinän linjasta ulospäin: lähempää nostaessa kyynärpää osuu kiukaan kulmaan (kiuas_peli.tscn).
const PENKIN_KIVET: Array[Vector3] = [Vector3(-0.9, PENKKI_Y, -0.6), Vector3(-0.73, PENKKI_Y, -0.6), Vector3(-0.56, PENKKI_Y, -0.6),
	Vector3(-0.86, PENKKI_Y, -0.8), Vector3(-0.73, PENKKI_Y, -0.8), Vector3(-0.6, PENKKI_Y, -0.8)]
const SANKO := Vector3(-0.7, 0.0, 0.5)  # sinkkisanko lattialla suun oikealla puolella: rapautuneiden kivien murska
const MUURIN_SAVYT := [Color(0.36, 0.35, 0.34), Color(0.43, 0.38, 0.34), Color(0.31, 0.32, 0.34)]
const LAASTI := Color(0.2, 0.17, 0.14)  # savilaasti, nokinen
const RAUTA := Color(0.16, 0.13, 0.12)  # ruosteinen, nokinen rauta


## Kiviä yhteen verkkoon aineittain: muurin ja röykkiön kymmenet kivet ovat muutama piirtokutsu.
class Ladonta:
	var st: Array[SurfaceTool] = []
	var aineet: Array[ShaderMaterial] = []

	func aine(m: ShaderMaterial) -> int:
		aineet.append(m)
		st.append(SurfaceTool.new())
		return aineet.size() - 1

	func lisaa(i: int, verkko: Mesh, x: Transform3D) -> void:
		st[i].append_from(verkko, 0, x)

	func valmis(parent: Node3D) -> void:
		for i in st.size():
			st[i].generate_normals()  # skaalattujen kivien normaalit oikein
			var m := st[i].commit()
			if m == null or m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = aineet[i]
			mi.visibility_range_end = 40.0
			parent.add_child(mi)


# --- Paikat ja tila -------------------------------------------------------------------------

static func peliin(p: Vector3) -> Vector3:
	var d := p - PELAAJA
	return Vector3(-d.z, d.y, d.x)


static func pelista(p: Vector3) -> Vector3:
	return PELAAJA + Vector3(p.z, p.y, -p.x)


## Kiven kierto (Y, kiukaan kehys) paikassa p: pitkä akseli poikittain pelaajan oikeasta hartiasta katsoen + KIVEN_KIERTO.
static func kierto(p: Vector3) -> float:
	var g := peliin(p)
	var sade := g - (SILMA + Basis(Vector3.UP, PI + atan2(g.x, g.z)) * HARTIA)
	return atan2(sade.x, sade.z) + KIVEN_KIERTO + PI / 2.0


static func paikka(k: int) -> Vector3:
	return Vector3(ETURIVI_X, PAIKAN_Y[k], PAIKAN_Z[k])


static func tila_alku() -> Array:
	return [VANHA, VANHA, VANHA, VANHA, VANHA, VANHA]


static func tila_valmis() -> Array:
	return [0, 1, 2, 3, 4, 5]




static func kiven_nro(t: int) -> int:
	return t % KAANNETTY if t >= 0 else t


static func kaannetty(t: int) -> bool:
	return t >= KAANNETTY


## Paikka, jossa uusi kivi numero u on (-1 = ei vielä kiukaassa).
static func paikka_kivelle(tila: Array, u: int) -> int:
	for k in mini(tila.size(), PAIKKOJA):
		if int(tila[k]) >= 0 and kiven_nro(tila[k]) == u:
			return k
	return -1


static func valmis(tila: Array) -> bool:
	if tila.size() < PAIKKOJA:
		return false
	for k in PAIKKOJA:
		if int(tila[k]) < 0:
			return false
	return true


static func vanhoja(tila: Array) -> int:
	return tila.count(VANHA)


## Paikat, joiden kivi lepää paikan k kiven päällä.
static func paalla(k: int) -> Array:
	var out: Array = []
	for j in PAIKKOJA:
		if (TUET[j] as Array).has(k):
			out.append(j)
	return out


## Saako paikan k kiven nostaa pois: sen päällä ei ole kiveä.
static func saa_ottaa(tila: Array, k: int) -> bool:
	if int(tila[k]) == TYHJA:
		return false
	for j: int in paalla(k):
		if int(tila[j]) != TYHJA:
			return false
	return true


## Pysyykö kivi paikassa k: paikka on tyhjä ja sen alla olevat kivet ovat paikoillaan.
static func tuettu(tila: Array, k: int) -> bool:
	if int(tila[k]) != TYHJA:
		return false
	for j: int in TUET[k]:
		if int(tila[j]) == TYHJA:
			return false
	return true


static func vanha_kivi(k: int) -> Node3D:
	return Kivi.tee("rapautunut", k < ISOT_PAIKAT, VANHA_SIEMEN + k, 0.45)


static func uusi_kivi(i: int) -> Node3D:
	return Kivi.tee("hyva", i < ISOT_PAIKAT, UUSI_SIEMEN + i)


static func _pisteet(kivi: Node3D) -> PackedVector3Array:
	if not kivi.has_meta("pisteet"):
		kivi.set_meta("pisteet", Kivi.pisteet(kivi))
	return kivi.get_meta("pisteet")


## Kivi tasaiselle alustalle (lauteen lankku) kohtaan p: alin kohta alustan pinnassa.
static func tasolle(kivi: Node3D, p: Vector3, kaannetty_ := false) -> Transform3D:
	var b := Basis(Vector3.UP, kierto(p) + (PI if kaannetty_ else 0.0))
	var alin := INF
	for v in _pisteet(kivi):
		alin = minf(alin, (b * v).y)
	return Transform3D(b, Vector3(p.x, p.y - alin, p.z))


## Kiven osat säteitä varten: [[TriangleMesh (suurennettu), kiven kehyksestä osan kehykseen], ...].
static func _osat(kivi: Node3D) -> Array:
	if not kivi.has_meta("osat"):
		var osat: Array = []
		for m: MeshInstance3D in kivi.find_children("*", "MeshInstance3D", true, false):
			var t := TriangleMesh.new()
			t.create_from_faces(Transform3D(Basis.from_scale(Vector3.ONE * SUURENNOS), Vector3.ZERO) * m.mesh.get_faces())
			osat.append([t, m.transform.affine_inverse()])
		kivi.set_meta("osat", osat)
	return kivi.get_meta("osat")


## Onko piste p (kiven kehys) kiven sisällä: osan keskipisteestä lähtevä säde osuu pintaan vasta pisteen takana. Kivet ja niiden
## lohkot ovat keskipisteestään katsoen tähtimäisiä (pallo, jota on paineltu), joten yksi säde riittää.
static func _sisalla(kivi: Node3D, p: Vector3) -> bool:
	for osa: Array in _osat(kivi):
		var q: Vector3 = (osa[1] as Transform3D) * p
		var d := q.length()
		if d < 0.0005:
			return true
		var h := (osa[0] as TriangleMesh).intersect_ray(Vector3.ZERO, q / d)
		if not h.is_empty() and (h["position"] as Vector3).length() / SUURENNOS > d:
			return true
	return false


## Menevätkö kivet a ja b (asennot xa ja xb) toistensa sisään: kummankin verkon pisteet toisen kiven oikeaa pintaa vasten.
## Vain pisteet, jotka ovat toisen kiven mittojen sisällä (rajauslaatikko), tutkitaan säteellä.
static func _paallekkain(a: Node3D, xa: Transform3D, b: Node3D, xb: Transform3D) -> bool:
	for pari: Array in [[a, xa, b, xb], [b, xb, a, xa]]:
		var toinen: Node3D = pari[2]
		var puoli: Vector3 = toinen.get_meta("puoli")
		var x: Transform3D = (pari[3] as Transform3D).affine_inverse() * (pari[1] as Transform3D)
		for v in _pisteet(pari[0]):
			var q := x * v
			if absf(q.x) < puoli.x and absf(q.y) < puoli.y and absf(q.z) < puoli.z and _sisalla(toinen, q):
				return true
	return false


## Kiven asento paikassa k (kiukaan kehys): isot lepäävät kiskoilla (alin kiskon kohdalla oleva piste kiskon laessa), pienet alempien
## kivien päällä (lasketaan alas, kunnes koskettaa). alla = paikka -> [kivi, sen asento kiukaan kehyksessä]. kaannetty_ = puoli
## kierrosta käännettynä (kiuas_game.gd: kivi lasketaan niin päin kuin se on kädessä).
static func istuta(k: int, kivi: Node3D, alla: Dictionary, kaannetty_ := false) -> Transform3D:
	var p := paikka(k)
	var b := Basis(Vector3.UP, kierto(p) + (PI if kaannetty_ else 0.0))
	if k < ISOT_PAIKAT:
		var y := -INF
		for v in _pisteet(kivi):
			var q := b * v
			for kx: float in KISKOT_X:
				if absf(p.x + q.x - kx) <= KISKO / 2.0:
					y = maxf(y, ARINA_Y - q.y)
		return Transform3D(b, Vector3(p.x, y, p.z))
	var lo := p.y - 0.045  # päällekkäin
	var hi := p.y + 0.06  # irti
	for kierros in 11:
		var y := (lo + hi) / 2.0
		var osuu := false
		for j: int in TUET[k]:
			if alla.has(j) and _paallekkain(kivi, Transform3D(b, Vector3(p.x, y, p.z)), alla[j][0], alla[j][1]):
				osuu = true
				break
		if osuu:
			lo = y
		else:
			hi = y
	return Transform3D(b, Vector3(p.x, hi, p.z))


## Kivet paikoilleen tilan mukaan (tila[k]: VANHA, TYHJA tai uuden kiven numero): palauttaa paikka -> [kivi, asento].
## Kivet ovat parentin lapsia kiukaan kehyksessä.
static func lado(parent: Node3D, tila: Array) -> Dictionary:
	var out := {}
	for k in PAIKKOJA:
		var t: int = int(tila[k]) if k < tila.size() else VANHA
		if t == TYHJA:
			continue
		var kivi := vanha_kivi(k) if t == VANHA else uusi_kivi(kiven_nro(t))
		var x := istuta(k, kivi, out, kaannetty(t))
		kivi.transform = x
		parent.add_child(kivi)
		out[k] = [kivi, x]
	return out


## Kiuas ja sen ympäristö pelin ulkopuolella (mokki.gd kiuas_piirra): vaihdettavat kivet tilan mukaan ja, kun työ on kesken,
## uudet kivet lauteella odottamassa ja sanko, jossa on poistettujen kivien murska.
static func kivet(parent: Node3D, tila: Array, kesken: bool) -> void:
	for c in parent.get_children():
		c.free()
	lado(parent, tila)
	if not kesken:
		return
	for i in PAIKKOJA:
		if paikka_kivelle(tila, i) < 0:
			var kivi := uusi_kivi(i)
			kivi.transform = tasolle(kivi, PENKIN_KIVET[i])
			parent.add_child(kivi)
	var sanko := Kivi.sanko(false)
	sanko.position = SANKO
	sanko.rotation.y = -0.6
	parent.add_child(sanko)
	var tayte: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for k in range(PAIKKOJA - 1, -1, -1):
		if k < tila.size() and int(tila[k]) != VANHA:
			for pala: Array in murskaa(vanha_kivi(k), tayte, rng):
				var m: MeshInstance3D = pala[0]
				m.transform = pala[1]
				sanko.add_child(m)


## Rapautunut kivi lohkoiksi sangon pohjalle: irrottaa lohkot kivestä (kivi vapautetaan) ja palauttaa [[lohko, asento sangon
## kehyksessä], ...]. tayte = sangossa jo olevat lohkot ([paikka, säde]); täydentyy.
static func murskaa(kivi: Node3D, tayte: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for m: MeshInstance3D in kivi.find_children("pala*", "MeshInstance3D", true, false):
		var koko := m.mesh.get_aabb().size
		var r := (koko.x + koko.y + koko.z) / 6.0 * 0.82
		var p := pudota_sankoon(tayte, r, rng)
		kivi.remove_child(m)
		out.append([m, Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)), p)])
	kivi.free()
	return out


## Lohkon (pallo, säde r) lepopaikka sangossa: alin kohta, jossa se ei mene pellin eikä aiempien lohkojen läpi.
static func pudota_sankoon(tayte: Array, r: float, rng: RandomNumberGenerator) -> Vector3:
	var paras := Vector3(0, INF, 0)
	var alku := rng.randf() * TAU
	for rengas in 4:
		for kulma in (1 if rengas == 0 else 10):
			var d := (Kivi.SANKO_POHJA_R - 0.012) * rengas / 3.0
			var a := alku + TAU * kulma / 10.0 + rengas * 0.3
			var q := Vector2(cos(a), sin(a)) * d
			# Seinä: sangon säde kasvaa ylöspäin, lohko mahtuu, kun säde korkeudella y on vähintään d + r.
			var y := maxf(0.008 + r, (d + r - Kivi.SANKO_POHJA_R + 0.004) / (Kivi.SANKO_R - Kivi.SANKO_POHJA_R) * Kivi.SANKO_H)
			for t: Array in tayte:
				var tp: Vector3 = t[0]
				var vaaka := Vector2(tp.x, tp.z).distance_to(q)
				var summa: float = r + float(t[1])
				if vaaka < summa:
					y = maxf(y, tp.y + sqrt(summa * summa - vaaka * vaaka))
			if y < paras.y - 0.002:
				paras = Vector3(q.x, y, q.y)
	tayte.append([paras, r])
	return paras


# --- Malli ------------------------------------------------------------------------------------

## Kivirivit muurin pintaan: suorakaide (origo o, leveys u-suuntaan, korkeus v-suuntaan, n = pinnasta ulos) ladotaan riveittäin
## limittäin eri kokoisilla kivillä. Kiven uloin kohta on pinnan tasossa; laasti jää SAUMAn verran sisemmäs.
static func _muuraa(lad: Ladonta, aineet: Array, muodot: Array, rng: RandomNumberGenerator, o: Vector3, u: Vector3, v: Vector3, n: Vector3,
		leveys: float, korkeus: float, noki_raja: float) -> void:
	var ux := u if u.cross(v).dot(n) > 0.0 else -u  # kiven oma kehys oikeakätiseksi: muuten kolmioiden kiertosuunta kääntyisi
	var y := 0.0
	var rivi := 0
	while y < korkeus - 0.02:
		var h := rng.randf_range(0.105, 0.15)
		if korkeus - y - h < 0.075:
			h = korkeus - y
		var x := -rng.randf_range(0.03, 0.1) if rivi % 2 == 1 else 0.0
		while x < leveys - 0.02:
			var w := rng.randf_range(0.13, 0.21)
			if leveys - x - w < 0.085:
				w = leveys - x
			var x0 := maxf(x, 0.0)
			var syvyys := rng.randf_range(0.04, 0.05)
			var keski := o + u * ((x0 + x + w) / 2.0) + v * (y + h / 2.0) - n * syvyys
			var b := Basis(n, rng.randf_range(-0.1, 0.1)) * Basis(ux * ((x + w - x0) / 2.0 * 1.07), v * (h / 2.0 * 1.07), n * syvyys)
			var nokinen := 1 if keski.y + rng.randf_range(-0.06, 0.06) > noki_raja else 0
			lad.lisaa(int(aineet[rng.randi() % MUURIN_SAVYT.size()][nokinen]), muodot[rng.randi() % muodot.size()], Transform3D(b, keski))
			x += w
		y += h
		rivi += 1


## Kiuas parentin lapseksi kohtaan pos (lattian pinta). Vaihdettavat eturivin kivet eivät kuulu tähän (kivet()).
static func rakenna(parent: Node3D, pos: Vector3) -> Node3D:
	var k := Node3D.new()
	k.name = "Kiuas"
	k.position = pos
	parent.add_child(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1996
	var muodot: Array = []
	for i in 5:
		muodot.append(Kivi.muoto(40 + i, Vector3.ONE, 12, 7))
	var lad := Ladonta.new()
	var aineet: Array = []  # sävy -> [puhdas, nokinen]
	for s in MUURIN_SAVYT.size():
		aineet.append([lad.aine(Kivi.aine(MUURIN_SAVYT[s], 11 + s, {"tapla": 0.45, "noki": 0.3})),
			lad.aine(Kivi.aine(MUURIN_SAVYT[s], 14 + s, {"tapla": 0.35, "noki": 0.72}))])
	var ax := ALA.x
	var az := ALA.y
	var sisa_x := ax - SEINA  # pesän sisäpinnat
	var sisa_z := az - SEINA
	# Savilaastisydän: sivumuurit, takamuuri ja suun pielet. Kivet ovat sen pinnassa.
	var runko := REUNA_Y - 0.035
	for s: float in [-1.0, 1.0]:
		B.mesh(k, B.boxm(Vector3(ax * 2.0 - SAUMA * 2.0, runko, SEINA - SAUMA * 2.0)), Vector3(0, runko / 2.0, s * (az - SEINA / 2.0)), LAASTI)
		B.mesh(k, B.boxm(Vector3(SEINA - SAUMA, SUU.y, sisa_z + SAUMA - SUU.x)), Vector3(-ax + SAUMA + (SEINA - SAUMA) / 2.0, SUU.y / 2.0,
			s * (SUU.x + sisa_z + SAUMA) / 2.0), LAASTI.darkened(0.35))
	B.mesh(k, B.boxm(Vector3(SEINA - SAUMA * 2.0, runko, sisa_z * 2.0 + SAUMA * 2.0)), Vector3(ax - SEINA / 2.0, runko / 2.0, 0), LAASTI)
	# Pesän pohja (tulenkestävä laatta lautalattian päällä) ja tuhka.
	B.mesh(k, B.boxm(Vector3(ax + sisa_x, 0.016, sisa_z * 2.0 + SAUMA * 2.0)), Vector3((sisa_x - ax) / 2.0, 0.008, 0), Color(0.1, 0.095, 0.09))
	var tuhka := B.mesh(k, Kivi.muoto(71, Vector3(0.25, 0.022, 0.2), 14, 8), Vector3(-0.02, 0.02, 0.0), Color.WHITE)
	tuhka.material_override = Kivi.aine(Color(0.3, 0.29, 0.28), 2, {"tapla": 0.8})
	tuhka.visibility_range_end = 25.0
	for h: Array in [[Vector3(-0.12, 0.05, 0.06), 0.5, 0.3], [Vector3(0.04, 0.045, -0.07), -0.3, 0.24]]:  # hiiltyneet halonpäät
		var halko := B.mesh(k, B.cyl(0.032, 0.036, h[2], 9), h[0], Color(0.05, 0.045, 0.04), Vector3(90, rad_to_deg(h[1]), 0))
		halko.visibility_range_end = 25.0
	# Muurin kivet: sivut ja takaseinä ulkoa, suun pielet, sivumuurien päädyt kamanan vieressä ja sisäpinnat kiskojen yläpuolella.
	var korkeus := REUNA_Y - 0.045
	_muuraa(lad, aineet, muodot, rng, Vector3(-ax, 0, -az), Vector3.RIGHT, Vector3.UP, Vector3.FORWARD, ax * 2.0, korkeus, 0.45)
	_muuraa(lad, aineet, muodot, rng, Vector3(ax, 0, az), Vector3.LEFT, Vector3.UP, Vector3.BACK, ax * 2.0, korkeus, 0.45)
	_muuraa(lad, aineet, muodot, rng, Vector3(ax, 0, az), Vector3.FORWARD, Vector3.UP, Vector3.RIGHT, az * 2.0, korkeus, 0.45)
	for s: float in [-1.0, 1.0]:
		var u := Vector3(0, 0, s)
		_muuraa(lad, aineet, muodot, rng, Vector3(-ax, 0, s * SUU.x), u, Vector3.UP, Vector3.LEFT, az - SUU.x, SUU.y, 0.2)
		_muuraa(lad, aineet, muodot, rng, Vector3(-ax, SUU.y, s * (sisa_z + 0.02)), u, Vector3.UP, Vector3.LEFT, SEINA - 0.02, korkeus - SUU.y, 0.2)
		_muuraa(lad, aineet, muodot, rng, Vector3(-ax, KAMANA_Y, s * sisa_z), Vector3.RIGHT, Vector3.UP, Vector3(0, 0, -s), ax + sisa_x, korkeus - KAMANA_Y, 0.0)
	# Muurin laki: yksi kivirivi sivumuurien ja takamuurin päällä.
	for s: float in [-1.0, 1.0]:
		_muuraa(lad, aineet, muodot, rng, Vector3(-ax, REUNA_Y, s * az), Vector3.RIGHT, Vector3(0, 0, -s), Vector3.UP, ax * 2.0, SEINA, 0.0)
	_muuraa(lad, aineet, muodot, rng, Vector3(ax, REUNA_Y, -sisa_z), Vector3.BACK, Vector3.LEFT, Vector3.UP, sisa_z * 2.0, SEINA, 0.0)
	lad.valmis(k)
	# Kamanakivi suun yllä: pitkä laakakivi pielien varassa, etupinta hieman muurin pinnasta ulkona. Nokinen: savu tulee suusta.
	var kamana := B.mesh(k, Kivi.laatta(23, Vector3(SEINA / 2.0 + 0.005, (KAMANA_Y - SUU.y) / 2.0, sisa_z + 0.012), 14, 0, 0.3), Vector3(-ax + SEINA / 2.0 - 0.005,
		(KAMANA_Y + SUU.y) / 2.0, 0), Color.WHITE)
	kamana.material_override = Kivi.aine(Color(0.33, 0.32, 0.32), 5, {"tapla": 0.4, "noki": 0.62})
	# Eduskivi lattialla suun edessä: kipinät eivät putoa lautalattialle.
	var edus := B.mesh(k, Kivi.laatta(29, Vector3(0.085, 0.017, 0.3), 14, 0, 0.45), Vector3(-ax - 0.085, 0.017, 0.0), Color.WHITE)
	edus.material_override = Kivi.aine(Color(0.38, 0.36, 0.34), 8, {"tapla": 0.3, "noki": 0.35})
	# Kiskot pesän yli sivumuurista sivumuuriin.
	for kx: float in KISKOT_X:
		var kisko := B.mesh(k, B.boxm(Vector3(KISKO, KISKO, sisa_z * 2.0 + 0.06)), Vector3(kx, ARINA_Y - KISKO / 2.0, 0), RAUTA)
		(kisko.material_override as StandardMaterial3D).roughness = 0.85
	_roykkio(k, rng)
	return k


## Pysyvä kiviröykkiö kiskoilla eturivin takana: kerroksittain, isoimmat alimpina, takaa korkeampi. Kivet pudotetaan paikoilleen
## yksi kerrallaan (litistettyinä palloina): jokainen lepää alempien päällä.
static func _roykkio(k: Node3D, rng: RandomNumberGenerator) -> void:
	var lad := Ladonta.new()
	var aineet: Array[int] = []
	for i in 4:
		aineet.append(lad.aine(Kivi.aine(Kivi.TUMMAT[i], 30 + i, {"tapla": 0.4, "noki": [0.55, 0.78, 0.66, 0.85][i]})))
	var muodot: Array = []
	for i in 6:
		muodot.append(Kivi.muoto(80 + i, Vector3(1.0, 0.8, 0.92), 14, 9))
	var sisa_x := ALA.x - SEINA
	var sisa_z := ALA.y - SEINA
	var kerrokset := [
		[[-0.03, 0.105, 0.235], [-0.2, -0.067, 0.067, 0.2], 0.064, 0.073],
		[[0.04, 0.165, 0.262], [-0.14, 0.0, 0.14], 0.055, 0.064],
		[[0.1, 0.22], [-0.115, 0.0, 0.115], 0.05, 0.058],
		[[0.16, 0.25], [-0.06, 0.065], 0.046, 0.052]]
	var kivet_: Array = []  # [keskipiste, säde]
	for kerros: Array in kerrokset:
		for x: float in kerros[0]:
			for z: float in kerros[1]:
				var r := rng.randf_range(kerros[2], kerros[3])
				var q := Vector2(clampf(x + rng.randf_range(-0.012, 0.012), ROYKKIO_X + r, sisa_x - r * 0.9),
					clampf(z + rng.randf_range(-0.012, 0.012), -sisa_z + r * 0.95, sisa_z - r * 0.95))
				# Litistetty pallo (korkeus 0,8 r): kosketus lasketaan avaruudessa, jossa pystysuunta on venytetty palloksi.
				var y := ARINA_Y + 0.8 * r
				for t: Array in kivet_:
					var tp: Vector3 = t[0]
					var vaaka := Vector2(tp.x, tp.z).distance_to(q)
					var summa: float = r + float(t[1])
					if vaaka < summa:
						y = maxf(y, tp.y + 0.8 * sqrt(summa * summa - vaaka * vaaka))
				kivet_.append([Vector3(q.x, y, q.y), r])
				var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * r)
				lad.lisaa(aineet[rng.randi() % aineet.size()], muodot[rng.randi() % muodot.size()], Transform3D(b, Vector3(q.x, y, q.y)))
	lad.valmis(k)
