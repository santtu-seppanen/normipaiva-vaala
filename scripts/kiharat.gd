extends RefCounted
## Pehmeät glamour-kiharat olkapäille (Minttu; looks.gd add_curls, MPFB-hahmot): sileä päälaki, laineet ja isot löysät kiharat.
##
## Esikuva: Hollywood-laineet ja punaisen maton kiharat: sivujakaus, päälaelta sileänä lähtevä tukka, joka laineilee
## korvien kohdalla ja päättyy isoihin löysiin kierrekiharoihin olkapäiden yläpuolella; otsalla sivulle kammattu laine.
## Käyttäjän ohje 2026-12-23: "pehmeät glamour kiharat" (ensimmäinen versio oli tiukat korkkiruuvit).
## Rakenne (kiinnitysavaruus: Character.attach("Head"), -Z eteen, hahmon mittakaava):
## 1. Hiusmassa: kupu kallon ympärillä (kallon sovitus looks.gd skull_fit + MASSA) ja siitä alas verho korvien ja niskan
##    ympäri. Kupu on näkyvä sileä päälaki: hiusten väri juovina ja jakaus (JAKAUS astetta keskeltä) tummana viivana.
##    Kasvojen kohdalla (KASVOT astetta keskeltä) kupu loppuu hiusrajaan eikä verhoa ole. Verhon alareuna lasketaan
##    vartalosta (olkapään ja selän korkeus sillä kohdalla + OLKAVARA), ei kiinteä mitta; verho on tumma tausta kiharoille.
## 2. Suortuvat (_laine): leveä litteä nauha lähtee kuvun pinnasta sen tasalta, laineilee kuvun reunalle ja verhon pintaa
##    alas (sivuttaisheilahdus ja harja korkeuden mukaan, aallonpituus LAINE: vierekkäisten laineet osuvat kohdakkain) ja
##    päättyy löysään kierteeseen pystyakselin ympäri (säde n. 17 mm, nousu NOUSU): nauha kiertää lieriön pintaa.
##    Kaksi kerrosta: pitkä olkapäille ja sen päällä lyhyempi. Otsalla suortuvat kaartuvat jakaukselta ohimolle.
## Hiukset ovat jäykästi pääluussa: pään kääntyessä alimmat kiharat voivat hipoa olkapäätä (OLKAVARA antaa varaa).
const AVAIN := "kiharat_v12"  # välimuisti rungon verkon metassa (avain + mittakaava + väri)
const MASSA := 0.011  # m: hiusmassan pinta kallon sovituksen yläpuolella
const KASVOT := 58.0  # astetta keskeltä eteen: kasvojen aukko
const OTSA := 40.0  # hiusrajan korkeuskulma otsan keskellä (astetta kallon keskipisteestä)
const OHIMO := 8.0  # ja kasvojen aukon reunalla
const OLKAVARA := 0.012  # m: kiharoiden alareuna olkapään pinnan yläpuolella
const MASSA_OSUUS := 0.66  # hiusmassan verhon pituus kiharoiden pituudesta: massan alareuna jää kiharoiden taakse piiloon
const MASSA_ALKU := 74.0  # astetta keskeltä: tästä taaksepäin massalla on verho (lähempänä kasvoja vain kiharat)
const SIVUJA := 8  # suortuvan poikkileikkauksen kulmat (litteä soikio)
const ASKEL := 0.006  # m: suortuvan keskiviivan pisteväli
const LAINE := 0.085  # m: laineen aallonpituus pystysuunnassa
const LAINE_SIVU := 0.1  # rad pään ympäri: laineen sivuttaisheilahdus (n. 10 mm)
const LAINE_ULOS := 0.006  # m: laineen harja kuopan yläpuolella
const LAINE_ULOS_KUPU := 0.003  # sama kuvun päällä (matalampi: päälaki pysyy sileänä)
const LEVEYS := 0.04  # m: suortuvan leveys
const PAKSUUS := 0.0036  # m: suortuvan puolipaksuus
const NOUSU := 0.06  # m: kierrekiharan nousu kierroksella (latvassa)
const JAKAUS := -26.0  # astetta keskeltä: sivujakaus (kupu tummempi viiva)
const NOSTE := 0.006  # m: suortuvan kohouma kuvun pinnasta matkan puolivälissä (tilavuus; ylempi kerros kaksinkertainen)
const VARJOSTIN := preload("res://shaders/hiukset.gdshader")
const MASKI := 1024  # hiusjuurten maskin koko (rungon UV-avaruus)
const HATTU_VARA := 0.002  # m: tukka piirretään tähän asti hatun lierin tason yläpuolelle
## Tyylit (liita: tyyli): avaimet ohittavat yllä olevat vakiot. "glamour" = Mintun kiharat sellaisenaan.
## "hevari" (Katja): iso tupeerattu rokkitukka keskijakauksella: kolme kerrosta, loivat laineet, latvat kääntyvät
## ulos vain vajaan kierroksen, ja kasvoja kehystävät pitkät suortuvat jakaukselta ohimon kautta leuan tasalle.
## Pitkä takatukka on tämän alla MPFB:n oma hiusmalli (luupainotettu, seuraa selkää).
## "pommi" (Sinikka): iso platinablondi föönattu tukka sivujakauksella: kolme kerrosta leveitä loivia laineita, latvat
## kääntyvät ulos puoli kierrosta, otsalla korkea sivulle kaartuva aalto. Alla MPFB:n pitkä takatukka.
## "laine" (Helena): pitkä sileä tumma tukka sivujakauksella: leveät suortuvat, pitkä loiva laine, latvat lähes suorat,
## kasvoja kehystää pitkä suortuva kummallakin puolella. Alla MPFB:n pitkä takatukka ("alla" = sen värin kerroin: MPFB:n
## hiusvarjostin tummentaa väriä enemmän kuin suortuvien varjostin, ja tummanruskeassa ero näkyy mustana levynä).
## "permis" (tanssija): ysärin permanentti: tiheät kierrekiharat kolmessa kerroksessa olkapäille, iso tilavuus, otsalla
## kiharat. Ei MPFB:n hiusmallia alla (look mpfb_hair "none").
const TYYLIT := {
	"glamour": {},
	"pommi": {"massa": 0.017, "jakaus": -24.0, "laine": 0.15, "laine_sivu": 0.1, "noste": 0.008, "leveys": 0.052, "karheus": 0.5, "kiilto": 0.2,
		"varjo": 0.45, "kontrasti": 0.45, "hehku": 0.22, "kierre_r": Vector2(0.024, 0.032), "kierroksia": Vector2(0.2, 0.4),
		"kerrokset": [[18, 30.0, 0.98, 1.08, 0.0], [14, 56.0, 0.9, 1.02, 0.008]]},
	"laine": {"massa": 0.011, "jakaus": -18.0, "laine": 0.17, "laine_sivu": 0.07, "noste": 0.005, "leveys": 0.052, "karheus": 0.42, "kiilto": 0.1,
		"hohde": Color(0.1, 0.07, 0.05), "alla": 1.55, "kierre_r": Vector2(0.022, 0.028), "kierroksia": Vector2(0.25, 0.45),
		"kerrokset": [[16, 30.0, 0.95, 1.05, 0.0], [13, 54.0, 0.75, 0.95, 0.006]],
		"otsa": [[-14.0, 52.0, 0.2, 0.85], [-6.0, 44.0, 0.13, 0.8], [4.0, 34.0, 0.07, 0.7], [-26.0, -50.0, 0.19, 0.85], [-34.0, -56.0, 0.22, 0.8]]},
	"permis": {"alla_katko": -0.02, "massa": 0.017, "jakaus": 0.0, "laine": 0.075, "laine_sivu": 0.09, "noste": 0.009, "leveys": 0.034, "karheus": 0.62, "kiilto": 0.16,
		"varjo": 0.6, "kontrasti": 0.6, "hehku": 0.15,
		"kierre_r": Vector2(0.012, 0.017), "kierroksia": Vector2(2.2, 3.2),
		"kerrokset": [[20, 26.0, 0.9, 1.05, 0.0], [18, 46.0, 0.62, 0.85, 0.006], [15, 64.0, 0.36, 0.55, 0.009]],
		"otsa": [[8.0, 30.0, 0.05, 0.6], [-8.0, -30.0, 0.05, 0.6], [20.0, 48.0, 0.09, 0.65], [-20.0, -48.0, 0.09, 0.65], [34.0, 56.0, 0.13, 0.7],
			[-34.0, -56.0, 0.13, 0.7], [0.0, 8.0, 0.04, 0.55]]},
	"hevari": {"massa": 0.016, "jakaus": 0.0, "laine": 0.13, "laine_sivu": 0.12, "noste": 0.007, "leveys": 0.046, "karheus": 0.6, "kiilto": 0.07,
		"hohde": Color(0.27, 0.28, 0.33), "kierre_r": Vector2(0.02, 0.027), "kierroksia": Vector2(0.4, 0.75),
		"kerrokset": [[17, 30.0, 0.95, 1.05, 0.0], [15, 50.0, 0.7, 0.92, 0.006], [12, 68.0, 0.42, 0.62, 0.012]],
		"otsa": [[5.0, 50.0, 0.19, 0.85], [13.0, 56.0, 0.23, 0.85], [-5.0, -50.0, 0.19, 0.85], [-13.0, -56.0, 0.23, 0.85],
			[22.0, 40.0, 0.1, 0.7], [-22.0, -40.0, 0.1, 0.7]]},
}


class Rak:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()  # rgb sävy, a = suortuvan satunnaisluku
	var uv := PackedVector2Array()  # x poikki, y juuresta latvaan
	var uv2 := PackedVector2Array()  # x pituus (m), y laji (0 suortuva, 2 massa)
	var i := PackedInt32Array()


## Hiukset hahmon päähän. kallo = looks.gd skull_fit(c) (center, r), runko = vartalon pisteet kiinnitysavaruudessa
## (pää, kaula ja hartiat: korvien leveys ja olkapään korkeus mitataan näistä).
## tr = rungon verkon avaruus -> kiinnitysavaruus (hiusjuurten maski ihoon; ilman sitä juuria ei maalata).
static func liita(c: Node3D, col: Color, kallo: Dictionary, runko: PackedVector3Array, tr := Transform3D(), tyyli := "glamour") -> Node3D:
	var body: MeshInstance3D = c.body_mi
	var t: Dictionary = TYYLIT.get(tyyli, {})
	var s: float = (c.model.transform * c.skeleton.transform).basis.get_scale().y
	var avain := "%s_%s_%d_%s" % [AVAIN, tyyli, roundi(s * 1000.0), col.to_html(false)]
	var verkot: Array = body.mesh.get_meta(avain) if body != null and body.mesh.has_meta(avain) else []
	if verkot.is_empty():
		verkot = _rakenna(col, kallo, runko, t)
		if body != null:
			body.mesh.set_meta(avain, verkot)
	var juuri := Node3D.new()
	juuri.name = "Kiharat"
	var massa := MeshInstance3D.new()
	massa.name = "Hiusmassa"
	massa.mesh = verkot[0]
	massa.material_override = _materiaali(float(t.get("karheus", 0.55)) + 0.07, float(t.get("kiilto", 0.3)), t)
	juuri.add_child(massa)
	var kiharat := MeshInstance3D.new()
	kiharat.name = "Kiharat"
	kiharat.mesh = verkot[1]
	kiharat.material_override = _materiaali(float(t.get("karheus", 0.55)), float(t.get("kiilto", 0.3)), t)  # kiilto tulee sävytyksestä: leveä pinta heijastaisi taivaan siniseksi
	juuri.add_child(kiharat)
	# Tukka on pehmeää: toisen hahmon käsi tai pää saa painua siihen (poskisuukko, ote niskan takaa), joten se ei ole
	# läpimenotarkistuksen kiinteä kappale (tools/testit/asento.gd, meta "pehmea"). Ihon läpimenot tarkistetaan erikseen.
	massa.set_meta("pehmea", true)
	kiharat.set_meta("pehmea", true)
	c.attach("Head", juuri, Vector3.ZERO)
	# Hattu päässä (lakit.gd, meta "hattu"): lierin tason yläpuolinen tukka jää hatun kuvun sisään, eikä sitä piirretä
	# (muuten tukan tilavuus työntyisi kuvun läpi). Tukka tulee näkyviin lierin alta.
	for ba in c.skeleton.get_children():  # jokaisella kiinnityksellä oma BoneAttachment3D samassa pääluussa
		if not (ba is BoneAttachment3D) or String((ba as BoneAttachment3D).bone_name) != "Head":
			continue
		for h in ba.get_children():
			if h is MeshInstance3D and h.has_meta("hattu"):
				var ht: Transform3D = juuri.transform.affine_inverse() * (h as MeshInstance3D).transform
				var nrm := ht.basis.y.normalized()
				var taso := Vector4(nrm.x, nrm.y, nrm.z, -nrm.dot(ht.origin + nrm * HATTU_VARA))
				(massa.material_override as ShaderMaterial).set_shader_parameter("hattu_taso", taso)
				(kiharat.material_override as ShaderMaterial).set_shader_parameter("hattu_taso", taso)
	# Hiusjuuret ihoon (mpfb_skin.gdshader hiusraja): hiukset kasvavat päästä eivätkä ole irrallinen kupu.
	var iho: ShaderMaterial = c.body_mat
	if body != null and iho != null and tr != Transform3D():
		var mavain := avain + "_juuret"
		var maski: ImageTexture = body.mesh.get_meta(mavain) if body.mesh.has_meta(mavain) else null
		if maski == null:
			maski = _juurimaski(body, kallo, tr, float(t.get("massa", MASSA)))
			if maski != null:
				body.mesh.set_meta(mavain, maski)
		if maski != null:
			iho.set_shader_parameter("hiusraja_mask", maski)
			iho.set_shader_parameter("hiusraja_col", Color(col.r * 0.6, col.g * 0.6, col.b * 0.6))
			iho.set_shader_parameter("hiusraja", 1.0)
	return juuri


## Hiusjuurten maski rungon UV-avaruudessa: r = 1 päänahassa ja liukuu nollaan hiusrajalla (n. sentin matkalla sen
## yläpuolella). Paino lasketaan tekseleittäin kolmion sisään interpoloidusta paikasta, joten hiusraja on sileä
## kaari verkon tiheydestä riippumatta. Vain pinta 0 (iho; korvat ovat oma pintansa).
static func _juurimaski(body: MeshInstance3D, kallo: Dictionary, tr: Transform3D, massa_m := MASSA) -> ImageTexture:
	var a: Array = body.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if uv.size() != vs.size() or ix.is_empty():
		return null
	var C: Vector3 = kallo.center
	var R: Vector3 = (kallo.r as Vector3) + Vector3.ONE * massa_m
	var qs := PackedVector3Array()  # paikka kallon yksikköpallossa
	var paa := PackedByteArray()
	qs.resize(vs.size())
	paa.resize(vs.size())
	for k in vs.size():
		var d := (tr * vs[k] - C) / R
		qs[k] = d
		paa[k] = 1 if d.length() < 1.3 and _juuri_w(d) > 0.0 else 0
	var img := Image.create(MASKI, MASKI, false, Image.FORMAT_R8)
	for t in range(0, ix.size(), 3):
		if paa[ix[t]] + paa[ix[t + 1]] + paa[ix[t + 2]] == 0:
			continue
		var p0 := uv[ix[t]] * MASKI
		var p1 := uv[ix[t + 1]] * MASKI
		var p2 := uv[ix[t + 2]] * MASKI
		var ala := (p1 - p0).cross(p2 - p0)
		if absf(ala) < 1e-6:
			continue
		for y in range(maxi(0, floori(minf(p0.y, minf(p1.y, p2.y))) - 1), mini(MASKI - 1, ceili(maxf(p0.y, maxf(p1.y, p2.y))) + 1) + 1):
			for x in range(maxi(0, floori(minf(p0.x, minf(p1.x, p2.x))) - 1), mini(MASKI - 1, ceili(maxf(p0.x, maxf(p1.x, p2.x))) + 1) + 1):
				var q := Vector2(x + 0.5, y + 0.5)
				var b0 := (p1 - q).cross(p2 - q) / ala
				var b1 := (p2 - q).cross(p0 - q) / ala
				var b2 := 1.0 - b0 - b1
				if minf(b0, minf(b1, b2)) < -0.35:  # hieman yli reunan: UV-saumoihin ei jää rakoa
					continue
				var arvo := _juuri_w(qs[ix[t]] * b0 + qs[ix[t + 1]] * b1 + qs[ix[t + 2]] * b2)
				if arvo > img.get_pixel(x, y).r:
					img.set_pixel(x, y, Color(arvo, 0.0, 0.0))
	return ImageTexture.create_from_image(img)


## Päänahan paino pisteelle d (kallon yksikköpallossa): 0 hiusrajalla ja sen alla, 1 n. sentin hiusrajan yläpuolella.
## Kasvojen kohdalla raja on _raja, ohimolta se laskee pulisongiksi korvan eteen ja korvan takaa niskaan.
static func _juuri_w(d: Vector3) -> float:
	if d.y < -0.75:
		return 0.0
	var el := atan2(d.y, Vector2(d.x, d.z).length())
	var fa := atan2(d.x, -d.z)
	var kk := absf(rad_to_deg(fa)) / KASVOT
	var raja := _raja(fa)
	if kk >= 1.0:
		raja = lerpf(lerpf(0.0, -0.12, smoothstep(1.0, 1.3, kk)), -0.45, smoothstep(1.6, 1.95, kk))
	return smoothstep(raja - 0.01, raja + 0.11, el)


## Hiusten materiaali (shaders/hiukset.gdshader): pinta hiuskimppuina, harittava latva.
static func _materiaali(karheus: float, kiilto: float, ty: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = VARJOSTIN
	m.set_shader_parameter("karheus", karheus)
	m.set_shader_parameter("kiilto", kiilto)
	m.set_shader_parameter("kontrasti", float(ty.get("kontrasti", 1.0)))
	m.set_shader_parameter("hehku", float(ty.get("hehku", 0.0)))
	return m


## Hiusrajan korkeuskulma (rad) suunnassa fa (rad keskeltä edestä, etumerkki = puoli): kasvojen kohdalla otsan raja,
## muualla 0 (kuvun levein kohta, josta verho jatkuu alas).
static func _raja(fa: float) -> float:
	var k := absf(rad_to_deg(fa)) / KASVOT
	if k >= 1.0:
		return 0.0
	return deg_to_rad(lerpf(OTSA, OHIMO, smoothstep(0.0, 1.0, k))) * (1.0 - smoothstep(0.85, 1.0, k))


static func _rakenna(col: Color, kallo: Dictionary, runko: PackedVector3Array, ty: Dictionary = {}) -> Array:
	var massa_m := float(ty.get("massa", MASSA))
	var jakaus := float(ty.get("jakaus", JAKAUS))
	var noste := float(ty.get("noste", NOSTE))
	var C: Vector3 = kallo.center
	var R: Vector3 = (kallo.r as Vector3) + Vector3.ONE * massa_m
	# Korvien leveys (verho kiertää ne) ja olkapään korkeus ruudukkona (2 cm): ylin vartalon piste leuan alapuolella.
	var korva := R.x
	var ruutu := 0.02
	var olat := {}
	for q in runko:
		if q.y < C.y and q.y > C.y - 0.09:
			korva = maxf(korva, absf(q.x) + 0.008)
		if q.y < C.y - R.y * 0.95:
			var k := Vector2i(floori(q.x / ruutu), floori(q.z / ruutu))
			if not olat.has(k) or q.y > float(olat[k]):
				olat[k] = q.y
	var pohja := C.y - R.y - 0.16  # varalla, jos vartalon pisteitä ei ole kohdalla
	var olka := func(x: float, z: float) -> float:
		var y := -INF
		var k := Vector2i(floori(x / ruutu), floori(z / ruutu))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				y = maxf(y, float(olat.get(k + Vector2i(dx, dz), -INF)))
		return maxf(y + OLKAVARA, pohja) if y > -INF else pohja
	var pullistus := maxf(0.012, korva - R.x)
	# Pinnan piste: el > raja = kupu, t 0..1 = verho kuvun reunasta alas. Palauttaa [paikka, ulkonormaali, verhon pituus].
	var pinta := func(fa: float, el: float, t: float, massa_osa := false) -> Array:
		var dir := Vector3(sin(fa), 0.0, -cos(fa))
		var p := C + Vector3(dir.x * cos(el) * R.x, sin(el) * R.y, dir.z * cos(el) * R.z)
		var nrm := Vector3(dir.x * cos(el) / R.x, sin(el) / R.y, dir.z * cos(el) / R.z).normalized()
		var pituus := 0.0
		var k := absf(rad_to_deg(fa)) / KASVOT
		if k >= 1.0:
			var ala: float = olka.call(p.x + nrm.x * pullistus, p.z + nrm.z * pullistus)
			pituus = maxf(p.y - ala, 0.02) * lerpf(0.5, 1.0, smoothstep(1.0, 1.4, k))  # kasvojen vieressä lyhyempi kerros
			if massa_osa:  # massa lyhyempi kuin kiharat ja alkaa vasta korvan edestä: ei tummaa levyä posken vieressä
				pituus *= MASSA_OSUUS * smoothstep(MASSA_ALKU / KASVOT, MASSA_ALKU / KASVOT + 0.45, k)
		if t > 0.0:
			var vaaka := Vector3(nrm.x, 0.0, nrm.z).normalized()
			# Massan verho kaartuu alhaalla sisään (niskaan päin), kiharat pullistuvat sen ulkopuolelle.
			var ulos_m: float = pullistus * sin(PI * minf(t * 1.15, 1.0)) - (0.018 * t * t if massa_osa else 0.0)
			p += Vector3(0.0, -pituus * t, 0.0) + vaaka * ulos_m
			nrm = vaaka
		return [p, nrm, pituus]
	# 1. Hiusmassa: ruudukko suunta x (kuvun rivit + verhon rivit).
	var sar := 144
	var kupu := 9
	var verho := 7
	var rivit := kupu + verho
	var mo := Rak.new()
	var varjo := float(ty.get("varjo", 1.0))  # tummennusten voimakkuus: vaaleassa tukassa pienempi, ettei tukka likaannu
	var tumma := col.darkened(0.34 * varjo)
	for j in sar + 1:
		var fa := -PI + TAU * j / sar
		var raja := _raja(fa)
		var kasvo := absf(rad_to_deg(fa)) < KASVOT
		for i in rivit:
			var o: Array
			if i < kupu:
				var el := lerpf(PI * 0.5, raja, float(i) / (kupu - 1))
				o = pinta.call(fa, el, 0.0)
				if kasvo:  # hiusrajalla massa ohenee ihoon: ei kypärän reunaa otsalla
					o[0] = (o[0] as Vector3) - (o[1] as Vector3) * (massa_m * 0.75 * smoothstep(0.55, 1.0, float(i) / (kupu - 1)))
			else:
				o = pinta.call(fa, raja, float(i - kupu + 1) / verho, true)
			mo.v.append(o[0])
			mo.n.append(o[1])
			# Kasvojen kohdalla hiukset loppuvat hiusrajaan (v = 1 kuvun reunalla), muualla verhon alareunaan.
			mo.uv.append(Vector2(float(j) / sar, minf(1.0, float(i) / (kupu - 1)) if kasvo else float(i) / (rivit - 1)))
			mo.uv2.append(Vector2(1.0 if kasvo else 0.0, 2.0))
			if i < kupu:  # näkyvä päälaki: hiusten väri juovina, jakaus tummana
				var juova := lerpf(1.0, 0.64 + 0.2 * fmod(j * 0.37, 1.0), varjo)  # suortuvien varjostetun sävyn tasolla
				if absf(rad_to_deg(fa) - jakaus) < 1.6:
					juova *= 0.72
				var hm: Color = ty.get("hohde", Color(0.0, 0.0, 0.0))
				var hk := 0.5 * fmod(j * 0.37, 1.0)  # päälaen hiusjuovat erottuvat mustassakin tukassa
				mo.c.append(Color(col.r * juova + hm.r * hk, col.g * juova + hm.g * hk, col.b * juova + hm.b * hk, 0.5))
			else:
				var tv := tumma.darkened(0.15 * fmod(j * 0.37 + i * 0.21, 1.0))
				tv.a = 0.5
				mo.c.append(tv)
	var mi := PackedInt32Array()
	for j in sar:
		for i in rivit - 1:
			var a := j * rivit + i
			var b := (j + 1) * rivit + i
			mi.append_array(PackedInt32Array([a, b, a + 1, b, b + 1, a + 1]))
	mo.i = mi
	var massa := _verkko(mo)
	# 2. Suortuvat.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7411
	var ko := Rak.new()
	var y_ref: float = C.y + R.y
	var vali := 360.0 - 2.0 * KASVOT
	# [määrä, juuren korkeuskulma, pituus verhosta (väli), ulos massan pinnasta]: pitkä kerros olkapäille, päällä lyhyempi.
	var kerrokset: Array = ty.get("kerrokset", [[15, 34.0, 0.9, 1.0, 0.0], [13, 58.0, 0.5, 0.68, 0.008]])
	for ki_n in kerrokset.size():
		var ker: Array = kerrokset[ki_n]
		var n: int = ker[0]
		for k in n:
			var aste := KASVOT + vali * (k + 0.5 + 0.5 * (ki_n % 2)) / n + rng.randf_range(-2.0, 2.0)
			aste = clampf(aste, KASVOT + 2.0, 360.0 - KASVOT - 2.0)
			var fa := deg_to_rad(aste if aste <= 180.0 else aste - 360.0)
			_laine(ko, pinta, fa, deg_to_rad(float(ker[1]) + rng.randf_range(-4.0, 4.0)), 0.0, rng.randf_range(ker[2], ker[3]), 0.0,
				float(ker[4]), 1.0, noste * (1.0 + ki_n), col, rng, y_ref, ty)
	# Otsa ja kasvojen kehys: jakaukselta suortuvat kaartuvat otsan yläreunaa pitkin ohimolle ja jatkuvat vapaina kiharoina
	# posken viereen; jakauksen puolella lyhyt kaari ohimolle. [juuren suunta, hiusrajan suunta (astetta), vapaa pituus m, leveys]
	var otsa: Array = ty.get("otsa", [[JAKAUS + 4.0, 51.0, 0.11, 0.8], [JAKAUS + 14.0, 44.0, 0.09, 0.75], [JAKAUS + 24.0, 36.0, 0.065, 0.7],
		[JAKAUS + 34.0, 27.0, 0.045, 0.65], [JAKAUS - 6.0, -46.0, 0.075, 0.75], [JAKAUS - 16.0, -54.0, 0.11, 0.8], [48.0, 57.0, 0.13, 0.85]])
	for o: Array in otsa:
		_laine(ko, pinta, deg_to_rad(float(o[0])), deg_to_rad(74.0 + rng.randf_range(-3.0, 3.0)),
			deg_to_rad(float(o[1]) - float(o[0])), 0.0, float(o[2]), 0.003, float(o[3]), noste * 1.7, col, rng, y_ref, ty)
	var kiharat := _verkko(ko)
	return [massa, kiharat]


static func _verkko(o: Rak) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = o.v
	arr[Mesh.ARRAY_NORMAL] = o.n
	arr[Mesh.ARRAY_COLOR] = o.c
	arr[Mesh.ARRAY_TEX_UV] = o.uv
	arr[Mesh.ARRAY_TEX_UV2] = o.uv2
	arr[Mesh.ARRAY_INDEX] = o.i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Yksi suortuva: leveä litteä nauha juuresta (fa0, el0) kuvun yli hiusrajalle tai kuvun reunalle (suunta kääntyy matkalla
## kaato rad: otsan sivukampaus), siitä verhon pintaa alas (osuus verhon pituudesta) tai kasvojen kohdalla vapaasti
## (vapaa m), ja latvassa löysä kierrekihara pystyakselin ympäri. Akseli on kierteen säteen verran pinnan ulkopuolella,
## joten kihara lähtee pinnasta ja kiertää sen ulkopuolella; kiertosuunta kasvoista poispäin. Sivuttaisheilahdus ja
## harja samassa vaiheessa korkeuden mukaan (y_ref = päälaki), joten vierekkäisten suortuvien laineet osuvat kohdakkain.
static func _laine(ko: Rak, pinta: Callable, fa0: float, el0: float, kaato: float, osuus: float, vapaa: float, ulos: float, lev_k: float,
		noste: float, col: Color, rng: RandomNumberGenerator, y_ref: float, ty: Dictionary = {}) -> void:
	var laine := float(ty.get("laine", LAINE))
	var laine_sivu := float(ty.get("laine_sivu", LAINE_SIVU))
	var kr: Vector2 = ty.get("kierre_r", Vector2(0.015, 0.019))
	var kk: Vector2 = ty.get("kierroksia", Vector2(1.45, 2.0))
	var lev := float(ty.get("leveys", LEVEYS)) * lev_k * rng.randf_range(0.88, 1.12)
	var vaihe := rng.randf_range(-0.4, 0.4)
	var fa1 := fa0 + kaato
	var raja := _raja(fa1)
	var reuna: Array = pinta.call(fa1, raja, 0.0)
	var pituus: float = float(reuna[2]) * osuus if vapaa <= 0.0 else vapaa
	var r_k := minf(rng.randf_range(kr.x, kr.y) * lerpf(0.75, 1.0, lev_k), pituus * 0.28)
	var kierroksia := rng.randf_range(kk.x, kk.y)
	var kierre_h := minf(pituus * 0.62, NOUSU * (kierroksia + 0.4))
	kierroksia = minf(kierroksia, maxf(minf(0.8, kk.x), kierre_h / NOUSU - 0.4))
	var suora := pituus - kierre_h
	var kasi := 1.0 if fa1 >= 0.0 else -1.0
	var vaaka0 := Vector3((reuna[1] as Vector3).x, 0.0, (reuna[1] as Vector3).z).normalized()
	var sivu0 := vaaka0.cross(Vector3.UP).normalized()
	# Piste h metriä kuvun reunan alapuolella: [paikka, vaakanormaali, laineen vaihe]. amp = laineen voimakkuus.
	var alas := func(h: float, amp: float) -> Array:
		if vapaa <= 0.0:
			var tt := h / maxf(float(reuna[2]), 0.001)
			var o: Array = pinta.call(fa1, raja, tt)
			var ph := TAU * (y_ref - (o[0] as Vector3).y) / laine + vaihe
			o = pinta.call(fa1 + amp * laine_sivu * sin(ph), raja, tt)
			var nrm: Vector3 = o[1]
			return [(o[0] as Vector3) + nrm * (ulos + PAKSUUS + amp * LAINE_ULOS * (0.5 + 0.5 * cos(ph))), nrm, ph]
		# Vapaasti alas hiusrajasta, loivasti ulospäin (ohimo ja poski jäävät alle).
		var ph2 := TAU * (y_ref - ((reuna[0] as Vector3).y - h)) / laine + vaihe
		return [(reuna[0] as Vector3) + Vector3(0.0, -h, 0.0) + sivu0 * (amp * 0.105 * laine_sivu * sin(ph2))
			+ vaaka0 * (ulos + PAKSUUS + 0.22 * h + amp * LAINE_ULOS * (0.5 + 0.5 * cos(ph2))), vaaka0, ph2]
	# Keskiviiva: [paikka, pinnan ulkosuunta, leveyskerroin, sävy (-1..1)]
	var pts: Array = []
	var n_kupu := maxi(4, ceili(maxf(el0 - raja, 0.05) * 0.1 / ASKEL))
	for i in n_kupu:
		var t := float(i) / n_kupu
		var fa := lerpf(fa0, fa1, t * t)
		var el := lerpf(el0, raja, t)
		var o: Array = pinta.call(fa, el, 0.0)
		var ph := TAU * (y_ref - (o[0] as Vector3).y) / laine + vaihe
		var amp := smoothstep(0.25, 1.0, t)
		o = pinta.call(fa + amp * laine_sivu * sin(ph), el, 0.0)
		# Juuri kuvun pinnan tasalla ja kapeana: suortuva nousee tukasta, ei ole liimattu sen päälle.
		var irti := lerpf(0.0006, ulos + PAKSUUS + amp * LAINE_ULOS_KUPU * (0.5 + 0.5 * cos(ph)), smoothstep(0.2, 0.9, t)) \
			+ noste * sin(PI * smoothstep(0.05, 1.0, t))
		pts.append([(o[0] as Vector3) + (o[1] as Vector3) * irti, o[1], lerpf(0.5, 1.0, smoothstep(0.0, 0.4, t)), amp * cos(ph)])
	var n_alas := maxi(1, ceili(suora / ASKEL))
	for i in n_alas + 1:
		var h := suora * i / n_alas
		var amp := 1.0 - smoothstep(0.75, 1.0, float(i) / n_alas) * 0.6  # laine vaimenee kierteen alkuun
		var o: Array = alas.call(h, amp)
		pts.append([o[0], o[1], 1.0, amp * cos(float(o[2]))])
	# Kierre: kulma etenee tasaisesti, lasku nopeampi alussa (suortuva kääntyy pehmeästi alas-suunnasta kierteeseen).
	var kulma_yht := TAU * kierroksia
	var n_k := maxi(8, ceili(kulma_yht * r_k / ASKEL))
	for i in range(1, n_k + 1):
		var sk := float(i) / n_k
		var h := suora + kierre_h * (0.35 * sk + 0.65 * (1.0 - (1.0 - sk) * (1.0 - sk)))
		var o: Array = alas.call(h, 0.4 * (1.0 - sk))
		var vk := Vector3((o[1] as Vector3).x, 0.0, (o[1] as Vector3).z).normalized()
		var sv := vk.cross(Vector3.UP).normalized() * kasi
		var th := PI + kulma_yht * sk
		var sade := vk * cos(th) + sv * sin(th)
		var r := r_k * (1.0 - 0.3 * sk)
		pts.append([(o[0] as Vector3) + vk * r_k + sade * r, sade, lerpf(1.0, 0.5, sk * sk), 0.15 + 0.85 * sade.dot(vk)])
	# Verkko: litteä soikio keskiviivan ympäri. Sävy: harjalla vaalea, kuopassa tumma, alapinta varjossa. UV: x poikki
	# (sama ylä- ja alapinnalla: hiuskimput osuvat kohdakkain), y matka juuresta latvaan.
	var varjo_s := float(ty.get("varjo", 1.0))
	var savy := col * lerpf(1.0, rng.randf_range(0.96, 1.16), varjo_s)
	var hohde: Color = ty.get("hohde", Color(0.0, 0.0, 0.0))  # laineen harjalle lisättävä kiilto (musta tukka: väri ei muuten erotu)
	var siemen := float(rng.randi_range(1, 254)) / 255.0
	var alku := ko.v.size()
	var m := pts.size()
	var matka := PackedFloat32Array([0.0])
	for i in range(1, m):
		matka.append(matka[i - 1] + ((pts[i][0] as Vector3) - (pts[i - 1][0] as Vector3)).length())
	var w_ed := Vector3.ZERO
	for i in m:
		var a: Array = pts[i]
		var p: Vector3 = a[0]
		var tng: Vector3 = ((pts[mini(i + 1, m - 1)][0] as Vector3) - (pts[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var w: Vector3 = tng.cross(a[1] as Vector3).normalized()
		if w_ed != Vector3.ZERO and w.dot(w_ed) < 0.0:
			w = -w
		w_ed = w
		var u := w.cross(tng).normalized()
		var ulko := 1.0 if u.dot(a[1] as Vector3) >= 0.0 else -1.0
		var kapenee := 1.0 if i < m - 4 else lerpf(0.45, 1.0, float(m - 1 - i) / 4.0)
		var hw := lev * 0.5 * float(a[2]) * kapenee
		var ht := PAKSUUS * lerpf(0.5, 1.0, float(a[2])) * kapenee
		for k in SIVUJA:
			var b := TAU * k / SIVUJA
			ko.v.append(p + w * (hw * cos(b)) + u * (ht * sin(b)))
			ko.n.append((w * (cos(b) / hw) + u * (sin(b) / ht)).normalized())
			var v := savy * (lerpf(1.0 - 0.28 * varjo_s, 1.0 + 0.08 * varjo_s, 0.5 + 0.5 * float(a[3])) * lerpf(1.0 - 0.26 * varjo_s, 1.0, 0.5 + 0.5 * sin(b) * ulko))
			v += hohde * (pow(0.5 + 0.5 * float(a[3]), 3.0) * maxf(0.0, sin(b) * ulko))
			v.a = siemen
			ko.c.append(v)
			ko.uv.append(Vector2(0.5 + 0.5 * cos(b), matka[i] / maxf(matka[m - 1], 0.001)))
			ko.uv2.append(Vector2(matka[m - 1], 0.0))
	for i in m - 1:
		for k in SIVUJA:
			var a := alku + i * SIVUJA + k
			var b := alku + i * SIVUJA + (k + 1) % SIVUJA
			ko.i.append_array(PackedInt32Array([a, a + SIVUJA, b, b, a + SIVUJA, b + SIVUJA]))
