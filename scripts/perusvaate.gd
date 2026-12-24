extends RefCounted
## Perusvaatteet MPFB-hahmoille (V-600, docs/vaatteet.md): kaikille, joilla ei ole omaa asua (asu.gd).
## 1) Lahje: MPFB:n pitkät housut ovat vartalon pinnan paisutettu kopio, joka loppuu 21 cm:n korkeuteen sukan suun kohdalle
##    (väliin jäi rako). Polven alla lahje putoaa suorana putkena pohkeen leveimmästä kohdasta ja jatkuu kengän päälle: edessä
##    kengän rintaan, takana kannan päälle. Säteet mitataan hahmon omista housuista ja kengästä.
## 2) Varret: kumisaapas, kuukenkä, nahkasaapas ja maihari saavat varren, jonka sisällä lahje on.
## 3) Mallit (malli()): farkut, suorat housut tai työhousut ja t-paita, pusero, kauluspaita, työtakki, verkkatakki, verkkopaita
##    tai hiihtohaalari. Kuviot, saumat ja laskokset piirtävät varjostimet mpfb_cloth.gdshader ja mpfb_asu.gdshader.
## Kaikki lasketaan lepoasennossa (rungon verkon avaruus: +Y ylös, +Z eteen, vasen +X, metrit) vasemmasta jalasta ja
## peilataan oikeaan. Tulokset jäävät välimuistiin verkkojen mukaan.
const Taustarakennus := preload("res://scripts/taustarakennus.gd")
const Lukko := preload("res://scripts/lukko.gd")
const ClothFit := preload("res://scripts/cloth_fit.gd")
const PentinAsu := preload("res://scripts/pentin_asu.gd")
const KangasLepo := preload("res://scripts/kangas_lepo.gd")
const Henkselit := preload("res://scripts/henkselit.gd")
const Toppatakki := preload("res://scripts/toppatakki.gd")

const KULMIA := 36  # mitattavat suunnat jalan ympäri
const RIVEJA := 6  # lahkeen jatkon vaakarivit
const HELMA_MAA := 0.042  # lahkeen suu takana maasta (m)
const HELMA_YLIN := 0.135  # korkeintaan näin korkealla kengän rinnalla
const VARA := 0.005  # lahkeen ja kengän väli
## Varrelliset jalkineet: kor = varren suu polven ja nilkan välissä (0..1), vali = varren väli housuihin nilkassa ja suussa (m),
## min = varren pienin säde, matala = varsi loppuu pohkeen alle: säde mitataan suun korkeudelta eikä pohkeen leveimmästä kohdasta, pohja = pohjan väri (a 0 = kengän väri), laji = saapas.gdshader.
const VARRET := {
	"kumi": {"kor": 0.66, "vali": Vector2(0.004, 0.011), "min": 0.055, "karheus": 0.34, "pohja": Color(0.86, 0.83, 0.74), "laji": 0},
	"nahka": {"kor": 0.70, "vali": Vector2(0.002, 0.006), "min": 0.0, "karheus": 0.42, "pohja": Color(0.06, 0.05, 0.045), "laji": 1},
	"maihari": {"kor": 0.36, "vali": Vector2(0.002, 0.004), "min": 0.0, "karheus": 0.6, "pohja": Color(0.05, 0.05, 0.05), "laji": 2, "matala": true},
	"lapikas": {"kor": 0.64, "vali": Vector2(0.003, 0.009), "min": 0.0, "karheus": 0.52, "pohja": Color(0.035, 0.028, 0.022), "laji": 4, "sukka": 0.046, "karki": 0.024},
	"kuu": {"kor": 0.50, "vali": Vector2(0.016, 0.022), "min": 0.07, "karheus": 0.5, "pohja": Color(0.3, 0.3, 0.33), "laji": 3},
}

## Paidan mallit: mpfb_cloth.gdshader paita ja pyöreän pääntien reuna edessä ja takana (m, ZERO = kaulus tai ei mitään).
const PAIDAT := {
	"t": {"paita": 1, "aukko": Vector2(0.026, 0.012)},
	"pusero": {"paita": 7, "aukko": Vector2(0.040, 0.016)},
	"mummo": {"paita": 7, "aukko": Vector2(0.004, 0.004), "pysty": -1.0},  # vanhan naisen pusero: pääntie kaulan juureen (vanhuus.gd)
	"kaulus": {"paita": 2, "kaulus": true},
	"ruutu": {"paita": 1, "kaulus": true},
	"tyotakki": {"paita": 3, "kaulus": true},
	"verkkatakki": {"paita": 4, "aukko": Vector2(0.004, 0.002), "pysty": 0.022},
	"verkko": {"paita": 5, "aukko": Vector2(0.036, 0.014)},
	"haalari": {"paita": 6, "aukko": Vector2(0.004, 0.002), "pysty": 0.022},
	"toppa": {"paita": 11, "aukko": Vector2(0.004, 0.002), "pysty": 0.022},  # muodon ja kauluksen tekee toppatakki.gd
	"virkatoppa": {"paita": 11, "kaulus": true},  # poliisin talvitakki: sileä täyte, paidan kaulus ja virkapuvun osat
	"pikee": {"paita": 8, "kaulus": true},
	"eraflanelli": {"paita": 9, "kaulus": true},
	"maasto": {"paita": 0, "kaulus": true},  # kuvion piirtää sotilas.gd; istuvuus kuten ennen (sulkeisten kädet on sovitettu siihen)
	"virka": {"paita": 0, "kaulus": true},  # napit, taskut, merkit ja vyön tekee virkapuku.gd
}
## Paidan väljyys: kuinka jyrkästi kangas saa kaventua rinnalta alaspäin (m/m, pieni = väljä), ks. cloth_fit.gd shirt.
const KAVENNUS := {"m": 0.05, "f": 0.20, "takki": 0.02}
const VYO := Color(0.13, 0.085, 0.055)
const HENKSELIT := Color(0.26, 0.19, 0.13)

static var _cache := {}


## Vaatteiden mallit ulkonäöstä: {"paita": PAIDAT-avain tai "", "housut": "farkut" | "suorat" | "tyo" | ""}. Avaimet
## look.paita ja look.housut ohittavat päättelyn. "" = pelkkä kangas (univormut, verkkahousut).
static func malli(look: Dictionary, kind: String) -> Dictionary:
	var nainen := kind.begins_with("f_")
	var kenka := String(look.get("shoe", ""))
	var siisti := kenka in ["nauhakenka", "kavelykenka"]
	var p: Color = look.get("shirt", Color(0.5, 0.5, 0.5))
	var h: Color = look.get("pants", Color(0.2, 0.25, 0.4))
	var verkat: bool = look.has("tracksuit") or look.get("stripes", false)
	# Sama väri ylhäällä ja alhaalla (ei musta eikä kiiltävä): työhaalari eli työtakki ja -housut.
	var haalari: bool = (not nainen and not verkat and h.v > 0.16 and Vector3(p.r - h.r, p.g - h.g, p.b - h.b).length() < 0.05
		and float(look.get("shine", 0.0)) < 0.3)
	var housut := "suorat"
	if look.get("army", false) or verkat or look.get("ski_suit", false):
		housut = ""
	elif look.get("workwear", false) or haalari:
		housut = "tyo"
	elif look.get("jeans", false) or look.get("denim", false) or (not siisti and h.h > 0.53 and h.h < 0.7 and h.s > 0.4 and h.v > 0.12):
		housut = "farkut"
	elif not siisti and not nainen and kenka in ["tyokenka", "kumisaapas", "saapas"]:
		housut = "tyo"
	var paita := "pusero" if nainen else "t"
	if look.get("army", false):
		paita = ""
	elif look.has("virkapuku"):
		paita = "virkatoppa" if look.has("toppa") else "virka"
	elif look.has("toppa"):
		paita = "toppa"
	elif look.get("ski_suit", false):
		paita = "haalari"
	elif look.get("net_shirt", false):
		paita = "verkko"
	elif look.has("tracksuit"):
		paita = "verkkatakki"
	elif look.get("flannel", false):
		paita = "ruutu"
	elif look.has("kaulus_raita"):
		paita = ""  # pikee: oma kaulus ja nappilista (mpfb_kaulus.gd)
	elif haalari:
		paita = "tyotakki"
	elif look.get("kaulus", false) or (siisti and not nainen) or (look.get("tuck", false) and not nainen):
		paita = "kaulus"
	return {"paita": String(look.get("paita", paita)), "housut": String(look.get("housut", housut))}


static func kavennus(nimi: String, kind: String) -> float:
	if nimi in ["", "haalari", "maasto"] or not kind.length() > 1:
		return -1.0
	return KAVENNUS.takki if nimi in ["verkkatakki", "tyotakki", "toppa", "virkatoppa"] else KAVENNUS.f if kind.begins_with("f_") else KAVENNUS.m


## Paidan malli materiaaliin (character.gd _mpfb_cloth on jo asettanut värin). Kutsu ennen kaulusta: se kopioi materiaalin.
static func paita(mi: MeshInstance3D, sk: Skeleton3D, look: Dictionary, nimi: String) -> void:
	var sm := mi.material_override as ShaderMaterial
	if sm == null or not PAIDAT.has(nimi):
		return
	var o := sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin
	var ab := mi.mesh.get_aabb()
	sm.set_shader_parameter("paita", PAIDAT[nimi].paita)
	sm.set_shader_parameter("pmitat", Vector4(absf(o.x), o.y, ab.position.y, ab.end.x))
	sm.set_shader_parameter("etu_z", o.z)
	sm.set_shader_parameter("kyynar", absf(sk.get_bone_global_rest(sk.find_bone("lowerarm_l")).origin.x))
	if nimi == "verkko":
		sm.set_shader_parameter("iho", (look.get("skin", Color(1.0, 0.95, 0.92)) as Color) * Color(0.86, 0.66, 0.55))
	sm.set_shader_parameter("lika", float(look.get("grime", 0.0)) * 0.7)
	if nimi in ["toppa", "virkatoppa"]:
		Toppatakki.kuosi(sm, look)
	if nimi == "haalari":
		sm.set_shader_parameter("kutistus", -0.010)  # toppaus


## Housujen malli: oma materiaali (mpfb_asu.gdshader) lepoasennon mitoilla. vyolla = paita on housuissa, vyötärö näkyy.
static func housut(c: Node3D, mi: MeshInstance3D, look: Dictionary, nimi: String, vyolla: bool) -> void:
	var body: MeshInstance3D = c.body_mi
	var sk: Skeleton3D = c.skeleton
	if mi == null or mi.mesh == null or body == null:
		return
	if look.get("ski_suit", false):
		var hs := mi.material_override as ShaderMaterial
		hs.set_shader_parameter("paita", 6)
		hs.set_shader_parameter("housut_osa", 1.0)
		hs.set_shader_parameter("pmitat", Vector4(9.0, 9.0, 0.0, 9.0))
		hs.set_shader_parameter("kutistus", -0.008)
		KangasLepo.lisaa(mi, sk, false)
		return
	if not nimi in ["farkut", "suorat", "tyo", "era"]:
		return
	var Asu: GDScript = load("res://scripts/asu.gd")  # load: asu.gd lataa saman ketjun
	var siirto := body.transform.affine_inverse() * mi.transform
	if not mi.mesh.has_meta("keskilinja"):
		var yla := -INF
		var ala := INF
		var haara := INF
		for v in (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var p := siirto * v
			yla = maxf(yla, p.y)
			ala = minf(ala, p.y)
			if absf(p.x) < 0.008:
				haara = minf(haara, p.y)
		mi.mesh.set_meta("perusmitat", Vector3(yla, haara, ala))
		# Lahkeen keskilinja: z-suunnan puoliväli haaran alla, polvessa ja pohkeessa.
		var ky := (body.transform.affine_inverse() * sk.get_bone_global_rest(sk.find_bone("calf_l")).origin).y
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for v in (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var p := siirto * v
			for k in 3:
				if absf(p.y - [haara - 0.06, ky, ky - 0.2][k]) < 0.03:
					lo[k] = minf(lo[k], p.z)
					hi[k] = maxf(hi[k], p.z)
		for k in 3:  # lyhyissä housuissa ei ole pohjetta
			if lo[k] == INF:
				lo[k] = lo[maxi(k - 1, 0)]
				hi[k] = hi[maxi(k - 1, 0)]
		mi.mesh.set_meta("keskilinja", (lo + hi) * 0.5)
	var mitat: Vector3 = mi.mesh.get_meta("perusmitat")
	var linja: Vector3 = mi.mesh.get_meta("keskilinja")  # ennen kopiota: verkon metatiedot eivät siirry siihen
	var inv := body.transform.affine_inverse()
	var reisi := inv * sk.get_bone_global_rest(sk.find_bone("thigh_l")).origin
	var polvi := inv * sk.get_bone_global_rest(sk.find_bone("calf_l")).origin
	var suorat: bool = mi.mesh.has_meta("suu_uv")
	Asu._lepo_kopio(mi, siirto)
	var m := ShaderMaterial.new()
	Taustarakennus.pida(m)
	m.shader = Asu.VARJOSTIN
	m.set_shader_parameter("laji", 1 if nimi == "farkut" else 3)
	m.set_shader_parameter("color", look.get("pants", Color(0.2, 0.25, 0.4)))
	m.set_shader_parameter("rough", lerpf(0.88, 0.3, clampf(float(look.get("shine", 0.0)), 0.0, 1.0)))
	m.set_shader_parameter("jalka", Vector3(absf(reisi.x), polvi.y, (reisi.z + polvi.z) * 0.5))
	m.set_shader_parameter("keskilinja", linja)
	m.set_shader_parameter("vyotaro_y", mitat.x)
	m.set_shader_parameter("haara_y", mitat.y if mitat.y < INF else reisi.y - 0.08)
	m.set_shader_parameter("revitty", 0.0)
	m.set_shader_parameter("poimut", 1.0)
	m.set_shader_parameter("suu_uv", 1.0 if suorat else 0.0)
	if suorat:
		m.set_shader_parameter("lahje_y", 0.0)
	elif String(mi.name).ends_with("Pants_short"):
		m.set_shader_parameter("lahje_y", mitat.z)
	if nimi == "farkut":
		m.set_shader_parameter("pesu", 0.65)
	else:
		m.set_shader_parameter("tyo", 0.0 if nimi == "suorat" else 3.0 if nimi == "era" else 2.0 if look.get("workwear", false) else 1.0)
		m.set_shader_parameter("prassi", 1.0 if nimi == "suorat" and String(look.get("shoe", "")) in ["nauhakenka", "kavelykenka"] and String(c.get("_mpfb_kind")).begins_with("m_") else 0.0)
	if vyolla and String(c.get("_mpfb_kind")).begins_with("m_") and not look.get("suspenders", false) and not look.has("virkapuku"):
		var vv: Color = look.get("belt_col", VYO)
		m.set_shader_parameter("vyo", Color(vv.r, vv.g, vv.b, 1.0))
	mi.material_override = m


## Varren laji (VARRET) tai "" = lahje kengän päällä. pitkat = hahmolla on pitkät housut.
static func varsi_laji(look: Dictionary, pitkat: bool) -> String:
	if look.has("varsi"):
		return String(look.varsi)
	match String(look.get("shoe", "")):
		"kumisaapas":
			return "kumi"
		"kuukenka":
			return "kuu"
		"saapas":
			return "nahka" if not pitkat or look.get("army", false) else ""
	return ""


## Lahkeet ja varret. housut = näkyvät pitkät housut tai null, kenka = näkyvä MPFB-kenkä tai null (paljain jaloin).
static func jalat(c: Node3D, housut: MeshInstance3D, kenka: MeshInstance3D, look: Dictionary) -> void:
	if kenka == null or kenka.mesh == null or c.body_mi == null:
		return
	var pitkat := housut != null and String(housut.name).ends_with("Pants_long")
	var laji := varsi_laji(look, pitkat)
	if laji != "" and VARRET.has(laji):
		_saappaat(c, housut if pitkat else null, kenka, look, laji)
	elif pitkat and not look.has("skirt"):  # hameen alla kapea lahje (sukkahousut), ei housunlahkeita
		var avain := "lahje/%s/%s" % [ClothFit._id(housut.mesh), kenka.name]
		if not Lukko.on(_cache, avain):
			var uusi := _lahkeet(housut.mesh, Jalka.new(c, housut, kenka))
			uusi.set_meta("fit_id", avain)
			uusi.set_meta("suu_uv", true)
			Lukko.aseta(_cache, avain, uusi)
		housut.mesh = Lukko.hae(_cache, avain)


## Vasemman jalan mitat: keskiviiva (x, z) korkeuden mukaan, lahkeen säde suunnittain ja kengän säteet korkeuksittain.
class Jalka:
	const Y0 := 0.01
	const DY := 0.01
	const NY := 24
	var polvi := 0.5
	var nilkka := 0.07
	var maa := 0.0  # kengän pohjan alin kohta
	var c_ala := Vector2.ZERO  # nilkan keskikohta 10 cm:n korkeudella
	var c_yla := Vector2.ZERO  # pohkeen keskikohta
	var y_yla := 0.4
	var putki := PackedFloat32Array()  # suoran lahkeen säde suunnittain
	var saari_p := PackedVector3Array()  # housujen (tai paljaan säären) pisteet polven alla
	var kenka: Array[PackedFloat32Array] = []  # kengän säde: rivi = Y0 + DY * i
	var lahde: RefCounted  # kengän pisteet ja painot (PentinAsu.Lahde)
	var saari := 0  # säären sidontaluu

	func _init(c: Node3D, housut: MeshInstance3D, kenka_mi: MeshInstance3D) -> void:
		var sk: Skeleton3D = c.skeleton
		var inv: Transform3D = (c.body_mi as MeshInstance3D).transform.affine_inverse()
		polvi = (inv * sk.get_bone_global_rest(sk.find_bone("calf_l")).origin).y
		nilkka = (inv * sk.get_bone_global_rest(sk.find_bone("foot_l")).origin).y
		lahde = PentinAsu.Lahde.new(kenka_mi, c.body_mi)
		var kp := PackedVector3Array()
		maa = INF
		for p: Vector3 in lahde.v:
			maa = minf(maa, p.y)
			if p.x > 0.0:
				kp.append(p)
		# Sandaali: lahje mahtuu myös paljaan nilkan ja kantapään ympäri (sandaalin omassa verkossa on vain pohja ja hihnat).
		if kenka_mi.name == "Sandaalit":
			for mi: MeshInstance3D in [c.body_mi, sk.get_node_or_null("Feet")]:
				if mi != null and mi.mesh != null:
					kp.append_array(_pisteet(mi, inv, 0.0, Y0 + DY * NY))
			# Painot paljaasta jalkaterästä: hihnoissa on niin harvassa pisteitä, että lahkeen suu taittuisi.
			if sk.get_node_or_null("Feet") != null:
				lahde = PentinAsu.Lahde.new(sk.get_node("Feet"), c.body_mi)
		# Pohje housujen (tai paljaan säären) pinnasta, särmät tihennettyinä: verkon rivit ovat 4–5 cm:n välein.
		var pohje := _pisteet(housut if housut != null else c.body_mi, inv, polvi - 0.24, polvi + 0.02)
		saari_p = pohje
		y_yla = polvi - 0.12
		c_yla = _keski(pohje, y_yla, 0.03)
		c_ala = _keski(kp, 0.10, 0.012)
		if not c_ala.is_finite():  # sandaali: kengässä ei ole pintaa nilkan korkeudella, joten mitataan paljas nilkka
			c_ala = _keski(_pisteet(c.body_mi, inv, 0.085, 0.115), 0.10, 0.015)
		if not c_ala.is_finite():
			var luu: Vector3 = inv * sk.get_bone_global_rest(sk.find_bone("foot_l")).origin
			c_ala = Vector2(luu.x, luu.z)
		putki.resize(KULMIA)
		for i in 7:
			var y := polvi - 0.02 - i * 0.03
			var r := _sateet(pohje, y, 0.012)
			for k in KULMIA:
				putki[k] = maxf(putki[k], r[k])
		for kierros in 3:
			putki = _pehmenna(putki)
		for i in NY:
			kenka.append(_sateet(kp, Y0 + DY * i, 0.0085))
		for b in (c.body_mi as MeshInstance3D).skin.get_bind_count():
			var nimi := String((c.body_mi as MeshInstance3D).skin.get_bind_name(b))
			if nimi == "calf_l" or (nimi == "" and (c.body_mi as MeshInstance3D).skin.get_bind_bone(b) == sk.find_bone("calf_l")):
				saari = b

	func keski(y: float) -> Vector2:
		return c_ala.lerp(c_yla, clampf((y - 0.10) / (y_yla - 0.10), 0.0, 1.0))

	static func _pisteet(mi: MeshInstance3D, inv: Transform3D, y0: float, y1: float) -> PackedVector3Array:
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var siirto := inv * mi.transform
		var out := PackedVector3Array()
		for t in range(0, ix.size(), 3):
			for e in 3:
				var p := siirto * v[ix[t + e]]
				var q := siirto * v[ix[t + (e + 1) % 3]]
				if p.x < 0.0 or q.x < 0.0 or maxf(p.y, q.y) < y0 or minf(p.y, q.y) > y1:
					continue
				for k in 5:
					out.append(p.lerp(q, k / 5.0))
		return out

	func _keski(pts: PackedVector3Array, y: float, puoli: float) -> Vector2:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p in pts:
			if absf(p.y - y) < puoli:
				lo = lo.min(Vector2(p.x, p.z))
				hi = hi.max(Vector2(p.x, p.z))
		return (lo + hi) * 0.5

	## Kuperan verhon säteet korkeudella y (0 = ei pisteitä).
	func _sateet(pts: PackedVector3Array, y: float, puoli: float) -> PackedFloat32Array:
		var taso := PackedVector2Array()
		for p in pts:
			if absf(p.y - y) < puoli:
				taso.append(Vector2(p.x, p.z))
		if taso.size() < 3:
			var nolla := PackedFloat32Array()
			nolla.resize(KULMIA)
			return nolla
		return PentinAsu._sateet(taso, keski(y), KULMIA)

	## Pehmennys, joka vain kasvattaa.
	static func _pehmenna(a: PackedFloat32Array) -> PackedFloat32Array:
		var out := a.duplicate()
		var n := a.size()
		for k in n:
			out[k] = maxf(a[k], (a[(k + n - 1) % n] + 2.0 * a[k] + a[(k + 1) % n]) * 0.25)
		return out

	static func nayte(a: PackedFloat32Array, th: float) -> float:
		var u := fposmod(th, TAU) / TAU * a.size()
		var i := int(u) % a.size()
		return lerpf(a[i], a[(i + 1) % a.size()], u - floorf(u))

	func kengan_sade(th: float, y: float) -> float:
		var u := clampf((y - Y0) / DY, 0.0, NY - 1.001)
		return lerpf(nayte(kenka[int(u)], th), nayte(kenka[int(u) + 1], th), u - floorf(u))


## Suorat lahkeet: polven alapuolen pisteet putken säteelle ja lahkeen suusta uudet rivit kengän päälle.
static func _lahkeet(src: ArrayMesh, j: Jalka) -> ArrayMesh:
	var arr := src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var per := bo.size() / v.size()
	# Lahkeen suun korkeus suunnittain: kengän pinnan yläpuolella siellä, missä kenkä on putkea leveämpi (rinta edessä).
	var helma := PackedFloat32Array()
	for k in KULMIA:
		var th := TAU * k / KULMIA
		var h := j.maa + HELMA_MAA
		for i in range(Jalka.NY - 1, -1, -1):
			if j.kenka[i][k] > j.putki[k] - VARA:
				h = maxf(h, Jalka.Y0 + Jalka.DY * (i + 1.0))
				break
		helma.append(minf(h, HELMA_YLIN))
	# Suu on yksi pehmeä kaari: takana matala, edessä juuri niin korkealla, että se mahtuu kengän rinnan yli.
	var nousu := 0.0
	for k in KULMIA:
		var paino := pow(0.5 + 0.5 * cos(TAU * k / KULMIA), 1.5)
		if paino > 0.35:
			nousu = maxf(nousu, (helma[k] - j.maa - HELMA_MAA) / paino)
	for k in KULMIA:
		helma[k] = j.maa + HELMA_MAA + minf(nousu, HELMA_YLIN - HELMA_MAA) * pow(0.5 + 0.5 * cos(TAU * k / KULMIA), 1.5)
	var uv2 := PackedVector2Array()  # etäisyys lahkeen suusta (m): päärme ja laskokset seuraavat vinoa suuta
	for i in v.size():
		var p := v[i]
		var t := smoothstep(j.polvi + 0.13, j.polvi - 0.05, p.y)
		if t <= 0.0:
			uv2.append(Vector2(1.0, 0.0))
			continue
		var s := signf(p.x)
		var ke := j.keski(p.y)
		var d := Vector2(p.x * s, p.z) - ke
		uv2.append(Vector2(p.y - Jalka.nayte(helma, atan2(d.x, d.y)), 0.0))
		var r := d.length()
		var uusi := maxf(r, lerpf(r, Jalka.nayte(j.putki, atan2(d.x, d.y)), t))
		d *= uusi / maxf(r, 0.001)
		v[i] = Vector3((ke.x + d.x) * s, p.y, ke.y + d.y)
	# Lahkeen suun reuna: särmät, jotka kuuluvat vain yhteen kolmioon (samassa paikassa olevat pisteet yhdistettynä).
	var id := {}
	var uid := PackedInt32Array()
	var eka := PackedInt32Array()
	for i in v.size():
		var a := Vector3i((v[i] * 20000.0).round())
		if not id.has(a):
			id[a] = eka.size()
			eka.append(i)
		uid.append(id[a])
	var sarmat := {}
	for t in range(0, ix.size(), 3):
		for e in 3:
			var a := uid[ix[t + e]]
			var b := uid[ix[t + (e + 1) % 3]]
			if v[eka[a]].y > 0.3 or v[eka[b]].y > 0.3:
				continue
			var takaisin := Vector2i(b, a)
			if sarmat.has(takaisin):
				sarmat.erase(takaisin)
			else:
				sarmat[Vector2i(a, b)] = [ix[t + e], ix[t + (e + 1) % 3]]
	# UV jatkuu alaspäin samalla tiheydellä (sotilaiden maastokuvio lasketaan UV:stä).
	var tiheys := Vector2.ZERO
	var kpl := 0
	for t in range(0, ix.size(), 3):
		for e in 3:
			var a := ix[t + e]
			var b := ix[t + (e + 1) % 3]
			if v[a].y < 0.4 and v[a].y - v[b].y > 0.02:
				tiheys += (uv[b] - uv[a]) / (v[a].y - v[b].y)
				kpl += 1
	tiheys /= maxi(kpl, 1)
	var laatikko := AABB(Vector3(0.0, 0.03, -0.25), Vector3(0.3, 0.2, 0.5))
	j.lahde.rajaa(laatikko)
	var pari := _parit(j.lahde, src)
	var rivit := {}  # reunan piste -> uusien rivien pisteet
	for sarma: Vector2i in sarmat:
		for u: int in [sarma.x, sarma.y]:
			if rivit.has(u):
				continue
			var i := eka[u]
			var p := v[i]
			var s := signf(p.x)
			var ke := j.keski(p.y)
			var d := Vector2(p.x * s, p.z) - ke
			var th := atan2(d.x, d.y)
			var r0 := d.length()
			var suu := Jalka.nayte(helma, th)
			var etu := 0.5 + 0.5 * cos(th)
			var rivi := PackedInt32Array()
			for k in RIVEJA + 3:
				var t := minf(float(k) / RIVEJA, 1.0)
				var y := lerpf(p.y, suu, t)
				var r := lerpf(r0, maxf(Jalka.nayte(j.putki, th), j.kengan_sade(th, y) + VARA), smoothstep(0.0, 0.35, t))
				if k > RIVEJA:  # taite sisään: lahkeella on paksuus ja nurja puoli
					r -= 0.0035
					y += 0.03 * (k - RIVEJA - 1)
				var kk := j.keski(y)
				var q := Vector2(kk.x + sin(th) * r, kk.y + cos(th) * r)
				rivi.append(v.size())
				v.append(Vector3(q.x * s, y, q.y))
				n.append(Vector3(sin(th) * s, 0.0, cos(th)))
				uv.append(uv[i] + tiheys * (p.y - y))
				uv2.append(Vector2(maxf(y - suu, 0.0), 0.0))
				# Suu seuraa kenkää (rinta työntää lahjetta ylös, kanta taakse), ylempänä sääri vie.
				var osuus := smoothstep(p.y - 0.02, 0.085, y) * lerpf(0.72, 0.9, etu)
				var summa := {}
				for e in per:
					if we[i * per + e] > 0.0:
						summa[bo[i * per + e]] = float(summa.get(bo[i * per + e], 0.0)) + we[i * per + e] * (1.0 - osuus)
				if osuus > 0.0:
					var kw: Array = j.lahde.paino(Vector3(q.x, y, q.y), 5)
					for e in range(0, kw.size(), 2):
						var luu: int = int(kw[e]) if s > 0.0 else int(pari.get(int(kw[e]), kw[e]))
						summa[luu] = float(summa.get(luu, 0.0)) + float(kw[e + 1]) * osuus
				var w: Array = PentinAsu.Lahde._tiivis(summa)
				for e in per:
					bo.append(int(w[e * 2]) if e * 2 < w.size() else 0)
					we.append(float(w[e * 2 + 1]) if e * 2 < w.size() else 0.0)
			rivit[u] = rivi
	for sarma: Vector2i in sarmat:
		var a: PackedInt32Array = rivit[sarma.x]
		var b: PackedInt32Array = rivit[sarma.y]
		for k in a.size() - 1:
			ix.append_array([b[k], a[k], a[k + 1], b[k], a[k + 1], b[k + 1]])
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_BONES] = bo
	arr[Mesh.ARRAY_WEIGHTS] = we
	arr[Mesh.ARRAY_INDEX] = ix
	arr[Mesh.ARRAY_TANGENT] = null
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, src.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	m.surface_set_material(0, src.surface_get_material(0))
	return ClothFit._bake(m, func(_pos: Array[Vector3]) -> void: pass)  # normaalit pinnasta


## Vasemman puolen sidontaluu -> oikean puolen (kenkäverkon pisteparit peilaamalla).
static func _parit(k: RefCounted, _src: Mesh) -> Dictionary:
	var oikea := {}
	for i in k.v.size():
		if k.v[i].x < 0.0:
			oikea[Vector3i((Vector3(-k.v[i].x, k.v[i].y, k.v[i].z) * 500.0).round())] = i
	var aanet := {}
	for i in k.v.size():
		if k.v[i].x <= 0.0:
			continue
		var o: int = oikea.get(Vector3i((k.v[i] * 500.0).round()), -1)
		if o < 0:
			continue
		var a: int = _paaluu(k, i)
		var b: int = _paaluu(k, o)
		if not aanet.has(a):
			aanet[a] = {}
		aanet[a][b] = int(aanet[a].get(b, 0)) + 1
	var out := {}
	for a: int in aanet:
		var paras := -1
		for b: int in aanet[a]:
			if paras < 0 or aanet[a][b] > aanet[a][paras]:
				paras = b
		out[a] = paras
	return out


static func _paaluu(k: RefCounted, i: int) -> int:
	var b := 0
	for e: int in k.per:
		if k.bw[i * k.per + e] > k.bw[i * k.per + b]:
			b = e
	return k.bi[i * k.per + b]


# --- Varrelliset jalkineet ---

static func _saappaat(c: Node3D, housut: MeshInstance3D, kenka: MeshInstance3D, look: Dictionary, laji: String) -> void:
	var avain := "varsi/%s/%s/%s/%s" % [laji, c.get("_mpfb_kind"), kenka.name, housut != null]
	if not Lukko.on(_cache, avain):
		Lukko.aseta(_cache, avain, _saapas(Jalka.new(c, housut, kenka), VARRET[laji]))
	var mi := MeshInstance3D.new()
	mi.name = "Saappaat"
	mi.mesh = Lukko.hae(_cache, avain)
	mi.skin = (c.body_mi as MeshInstance3D).skin
	mi.transform = (c.body_mi as MeshInstance3D).transform
	var d: Dictionary = VARRET[laji]
	var m := ShaderMaterial.new()
	Taustarakennus.pida(m)
	m.shader = load("res://shaders/saapas.gdshader")
	var vari: Color = look.get("shoes", Color(0.12, 0.1, 0.1))
	m.set_shader_parameter("vari", vari)
	m.set_shader_parameter("pohja", d.pohja)
	m.set_shader_parameter("karheus", d.karheus)
	m.set_shader_parameter("laji", d.laji)
	m.set_shader_parameter("maa", float(mi.mesh.get_meta("maa")))
	m.set_shader_parameter("suu", float(mi.mesh.get_meta("suu")))
	mi.material_override = m
	c.skeleton.add_child(mi)
	mi.skeleton = mi.get_path_to(c.skeleton)
	kenka.visible = false


static func _saapas(j: Jalka, d: Dictionary) -> ArrayMesh:
	var suu: float = lerpf(j.nilkka, j.polvi, d.kor)
	var vali: Vector2 = d.vali
	var kuu: bool = d.laji == 3
	var k: Lahde2 = Lahde2.new()
	var pari := _parit(j.lahde, null)
	# Jalkaosa: kengän terä (sukka jää pois), hieman paisutettuna.
	var kaikki: PackedInt32Array = j.lahde.idx
	j.lahde.kappaleet(0.15, false)
	var tera: PackedInt32Array = j.lahde.idx
	j.lahde.idx = kaikki
	var paisu := 0.010 if kuu else 0.0015
	var nor := _normaalit(j.lahde.v, tera)
	var kartta := {}
	for i in tera:
		if not kartta.has(i):
			var p: Vector3 = j.lahde.v[i]
			var ylos := smoothstep(j.maa + 0.004, j.maa + 0.02, p.y)
			var w: Array = []
			for e: int in j.lahde.per:
				w.append_array([j.lahde.bi[i * j.lahde.per + e], j.lahde.bw[i * j.lahde.per + e]])
			var no: Vector3 = nor[Vector3i((p * 20000.0).round())]
			p += Vector3(no.x, no.y * ylos, no.z) * paisu
			if d.has("karki"):  # lapikkaan kippura ja kapeneva kärki
				var t := clampf((p.z - 0.085) / 0.125, 0.0, 1.0)
				p = Vector3(0.11 + (p.x - 0.11) * (1.0 - 0.20 * t * t), p.y + float(d.karki) * t * t * t, p.z + 0.010 * t * t) if p.x > 0.0 \
					else Vector3(-0.11 + (p.x + 0.11) * (1.0 - 0.20 * t * t), p.y + float(d.karki) * t * t * t, p.z + 0.010 * t * t)
			kartta[i] = k.piste(p, w, 0.0)
		k.idx.append(kartta[i])
	j.lahde.rajaa(AABB(Vector3(0.0, 0.03, -0.25), Vector3(0.3, 0.16, 0.5)))
	# Varsi: rivit suusta alas. Alareuna seuraa terän pintaa rinnalla ja kannassa.
	const M := 26
	var n := KULMIA
	var ala := PackedFloat32Array()
	for q in n:
		var h := j.maa + 0.045
		for i in range(Jalka.NY - 1, -1, -1):
			var y := Jalka.Y0 + Jalka.DY * i
			if y < 0.16 and j.kenka[i][q] > 0.098:
				h = maxf(h, y + Jalka.DY)
				break
		ala.append(minf(h, 0.12))
	for kierros in 4:
		ala = Jalka._pehmenna(ala)
	var pohje_s: PackedFloat32Array = j.putki
	if d.get("matala", false):
		pohje_s = j._sateet(j.saari_p, suu, 0.02)
		for kierros in 3:
			pohje_s = Jalka._pehmenna(pohje_s)
	var sateet: Array[PackedFloat32Array] = []
	for m in M + 1:
		var rivi := PackedFloat32Array()
		for q in n:
			var th := TAU * q / n
			var y := lerpf(ala[q], suu, float(m) / M)
			var pohje := pohje_s[q] * lerpf(0.97, 1.0, smoothstep(0.2, j.y_yla, y))
			rivi.append(maxf(lerpf(j.kengan_sade(th, minf(y, 0.17)), pohje, smoothstep(0.12, 0.27, y)) + lerpf(vali.x, vali.y, smoothstep(0.10, suu, y)),
				float(d.min) * smoothstep(0.075, 0.12, y)))
		sateet.append(rivi)
	for kierros in 12:  # nilkan mittausten rosot pois: pystysuunnassa ja varren ympäri vain kasvattaen
		var uudet: Array[PackedFloat32Array] = []
		for m in M + 1:
			var rivi := sateet[m].duplicate()
			for q in n:
				rivi[q] = maxf(rivi[q], (sateet[maxi(m - 1, 0)][q] + sateet[m][q] * 2.0 + sateet[mini(m + 1, M)][q]) * 0.25)
			uudet.append(Jalka._pehmenna(rivi) if kierros % 3 == 0 else rivi)
		sateet = uudet
	var sade := func(q: int, m: int, y: float) -> float:
		var th := TAU * q / n
		# Alareuna painuu terän pintaan.
		var r := lerpf(j.kengan_sade(th, y) + paisu + 0.0012, sateet[m][q], smoothstep(ala[q], ala[q] + 0.035, y))
		if kuu:  # toppauksen makkarat
			r += 0.008 * absf(sin((y - 0.09) / 0.062 * PI)) * smoothstep(ala[q], ala[q] + 0.03, y)
		elif d.laji != 0:  # nahka poimuilee nilkan taipeessa
			r += 0.0012 * sin(y * 330.0 + 1.3 * cos(th)) * smoothstep(0.112, 0.128, y) * smoothstep(0.182, 0.16, y) * (0.5 + 0.5 * cos(th))
		return r
	var painot: Array = []
	for q in n:  # nilkan painot kengästä, tasoitettuna
		var th := TAU * q / n
		var ke := j.keski(0.095)
		var r := j.kengan_sade(th, 0.095)
		var su := {}
		var kw: Array = j.lahde.paino(Vector3(ke.x + sin(th) * r, 0.095, ke.y + cos(th) * r), 5)
		for e in range(0, kw.size(), 2):
			su[int(kw[e])] = float(kw[e + 1])
		painot.append(su)
	painot = PentinAsu._tasoita(painot, 4)
	var alku := k.v.size()
	for m in M + 4:
		for q in n + 1:
			var qq := q % n
			var th := TAU * qq / n
			var t := minf(float(m) / M, 1.0)
			var y := lerpf(ala[qq], suu, t)
			var r: float = sade.call(qq, mini(m, M), y)
			var osa := 1.0
			if m > M:  # suun reunus ja sisäpuoli
				r += [0.0016, -0.0012, -0.0035][m - M - 1]
				y += [0.002, 0.004, -0.07][m - M - 1]
				osa = 1.0 if m < M + 3 else 2.0
				if m == M + 3:  # sisäpinta varren mukaan: suun säteellä se työntyi kapenevan varren läpi
					var mm := clampi(roundi((y - ala[qq]) / (suu - ala[qq]) * M), 0, M)
					r = minf(r, float(sade.call(qq, mm, y)) - 0.0035)
			var w := smoothstep(0.19, 0.095, y)
			var su := {j.saari: 1.0 - w}
			if w > 0.0:
				for luu: int in painot[qq]:
					su[luu] = float(su.get(luu, 0.0)) + float(painot[qq][luu]) * w
			var ke := j.keski(y)
			k.piste(Vector3(ke.x + sin(th) * r, y, ke.y + cos(th) * r), PentinAsu.Lahde._tiivis(su), osa)
	for m in M + 3:
		for q in n:
			var a := alku + m * (n + 1) + q
			k.nelio(a, a + 1, a + n + 2, a + n + 1)
	if d.has("sukka"):  # villasukan käänne suun yli: ulkopinta alhaalta ylös, taite ja sisäpuoli lahkeen viereen
		var alas: float = d.sukka
		var prof := [[-alas - 0.001, 0.0008], [-alas, 0.0048], [-alas + 0.004, 0.0066], [-alas * 0.55, 0.0070], [-alas * 0.2, 0.0072], [0.006, 0.0070],
			[0.014, 0.0052], [0.017, 0.0020], [0.015, -0.0016], [0.004, -0.0040], [-0.02, -0.0050]]
		alku = k.v.size()
		for e: Array in prof:
			for q in n + 1:
				var qq := q % n
				var th := TAU * qq / n
				var y: float = suu + float(e[0]) + 0.0025 * sin(th * 3.0 + 0.7) * smoothstep(0.0, -alas, float(e[0]))
				var mm := clampi(roundi((minf(y, suu) - ala[qq]) / (suu - ala[qq]) * M), 0, M)
				var r: float = float(sade.call(qq, mm, minf(y, suu))) + float(e[1])
				var ke := j.keski(y)
				k.piste(Vector3(ke.x + sin(th) * r, y, ke.y + cos(th) * r), [j.saari, 1.0], 3.0)
		for m in prof.size() - 1:
			for q in n:
				var a := alku + m * (n + 1) + q
				k.nelio(a, a + 1, a + n + 2, a + n + 1)
	k.peilaa(tera.size(), pari)
	var out := k.verkko()
	out.set_meta("maa", j.maa)
	out.set_meta("suu", suu)
	return out


static func _normaalit(v: PackedVector3Array, ix: PackedInt32Array) -> Dictionary:
	var out := {}
	for t in range(0, ix.size(), 3):
		var fn := (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
		for e in 3:
			var a := Vector3i((v[ix[t + e]] * 20000.0).round())
			out[a] = (out.get(a, Vector3.ZERO) as Vector3) + fn
	for a: Vector3i in out:
		out[a] = (out[a] as Vector3).normalized()
	return out


## Koottava verkko: vasen saapas ja sen peilikuva. CUSTOM0 = lepoasennon paikka ja osa (0 terä, 1 varsi, 2 sisäpuoli).
class Lahde2:
	var v := PackedVector3Array()
	var osa := PackedFloat32Array()
	var luut := PackedInt32Array()
	var painot := PackedFloat32Array()
	var idx := PackedInt32Array()

	func piste(p: Vector3, paino: Array, o: float) -> int:
		v.append(p)
		osa.append(o)
		for e in 4:
			luut.append(int(paino[e * 2]) if e * 2 < paino.size() else 0)
			painot.append(float(paino[e * 2 + 1]) if e * 2 < paino.size() else 0.0)
		return v.size() - 1

	func nelio(a: int, b: int, c: int, d: int) -> void:
		idx.append_array([a, c, b, a, d, c])

	## Terässä (idx:n alku) ovat valmiiksi molemmat jalat, varresta tehdään oikea peilaamalla.
	func peilaa(tera: int, pari: Dictionary) -> void:
		var uusi := {}
		var lisa := PackedInt32Array()
		for t in range(tera, idx.size(), 3):
			var kolmio := PackedInt32Array()
			for e in 3:
				var i := idx[t + e]
				if not uusi.has(i):
					var w: Array = []
					for q in 4:
						var luu := luut[i * 4 + q]
						w.append_array([pari.get(luu, luu), painot[i * 4 + q]])
					uusi[i] = piste(Vector3(-v[i].x, v[i].y, v[i].z), w, osa[i])
				kolmio.append(uusi[i])
			lisa.append_array([kolmio[0], kolmio[2], kolmio[1]])
		idx.append_array(lisa)

	func verkko() -> ArrayMesh:
		var summa := {}
		for t in range(0, idx.size(), 3):
			var fn := (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]])
			for e in 3:
				var a := Vector4i(roundi(v[idx[t + e]].x * 20000.0), roundi(v[idx[t + e]].y * 20000.0), roundi(v[idx[t + e]].z * 20000.0), int(osa[idx[t + e]]))
				summa[a] = (summa.get(a, Vector3.ZERO) as Vector3) + fn
		var nor := PackedVector3Array()
		var lepo := PackedFloat32Array()
		for i in v.size():
			nor.append((summa.get(Vector4i(roundi(v[i].x * 20000.0), roundi(v[i].y * 20000.0), roundi(v[i].z * 20000.0), int(osa[i])), Vector3.UP) as Vector3).normalized())
			lepo.append_array([v[i].x, v[i].y, v[i].z, osa[i]])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nor
		arr[Mesh.ARRAY_CUSTOM0] = lepo
		arr[Mesh.ARRAY_BONES] = luut
		arr[Mesh.ARRAY_WEIGHTS] = painot
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m
