extends RefCounted
## Kaisuan nostolaitekoneet ja viljakärry: lautasniittokone, nelisiipinen kääntöaura, joustopiikkiäes, kylvökone ja kippikärry.
## Esikuvat Wikimedia Commonsin valokuvista (docs/tekijanoikeudet.md): JF CM 190, Kverneland AB 85 ja LD 85, Kverneland TLA,
## Nordsten Combi-matic ja telikippi Fårösundista. Nimet ovat keksittyjä (KARHU, TOUKO). Karhotin on omassa tiedostossaan (karhotin.gd) ja paalain satokoneissa.
## Kehys kuten kaisua_koneet.gd: -Z eteen (vetotapit z = 0, x ±0,36, y 0,50), +X oikea, y = 0 maan pinta työasennossa.
## Kuvat: tools/testit/mallikuvat.tscn --malli=niittokone,aura,aes,kylvokone,perakarry ja tyokone_ajo.tscn.

const B := preload("res://scripts/build.gd")
const V := preload("res://scripts/vehicles.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")
const Sato := preload("res://scripts/satokoneet.gd")
const Karhotin := preload("res://scripts/karhotin.gd")

const TEKSTI := Color(0.92, 0.91, 0.87)
## Niittokoneen palkin nivel (sama kuin kaisua_ajoneuvo.gd BAR_BASE), nostosylinterin kiinnitykset rungossa ja palkissa.
const NIVEL := Vector3(0.55, 0.12, 0.9)
const SYL_RUNKO := Vector3(-0.08, 1.12, 0.74)
const SYL_PALKKI := Vector3(0.30, 0.36, 0.0)
const LAUTASIA := 8
const NIITTO_PARKKI := -0.0115  # palkin kulma parkissa: ulkopään jalas maassa (rad)
const AURA_ALKU := Vector3(0.05, 0.78, 0.50)  # runkopalkin linja: neljä vannasta tasavälein
const AURA_LOPPU := Vector3(1.75, 0.78, 3.30)
const AES_RIVIT := [0.62, 1.00, 1.38, 1.76]
const LAVA_P := 4.6  # viljakärryn lavan pituus


static func _puna() -> Material:
	return Karhotin._puna()


static func _vihrea() -> Material:
	return Pikku._maali(Color(0.035, 0.22, 0.17), 0.45)


## Mullan kiillottama teräs.
static func _kiilto() -> Material:
	return Pikku._metalli(Color(0.74, 0.75, 0.77), 0.16)


static func _laatta(m: Muoto, pts: Array, lev: float, paks: float, x: Vector3, mat: Material) -> void:
	# Taivutettu lattateräs pisteiden kautta: leveys lev suuntaan x, paksuus paks kohtisuoraan polkua ja leveyttä vastaan.
	var k := Muoto.kaari(pts, 5)
	var r := []
	for i in k.size():
		var d := (k[mini(i + 1, k.size() - 1)] - k[maxi(i - 1, 0)]).normalized()
		var u := (x - d * x.dot(d)).normalized() * lev / 2.0
		var v := d.cross(u).normalized() * paks / 2.0
		r.append(PackedVector3Array([k[i] + u + v, k[i] - u + v, k[i] - u - v, k[i] + u - v]))
	m.loft(r, mat, true, 28.0)


static func _pultti(m: Muoto, p: Vector3, suunta: Vector3, r := 0.013) -> void:
	m.sorvi(p, suunta, [Vector2(r, -0.002), Vector2(r, r * 0.9), Vector2(0, r * 0.9)], Sato._teras(), 6)


## Vetotapit, sokat ja korvakot kolmipisteen alapäissä.
static func _tapit(m: Muoto, mat: Material) -> void:
	var teras := Sato._teras()
	for s: float in [-1.0, 1.0]:
		var ala := Vector3(s * 0.36, 0.50, 0.0)
		for dx: float in [-0.045, 0.045]:
			Sato._pelti(m, [Vector2(-0.055, 0.44), Vector2(0.075, 0.44), Vector2(0.075, 0.60), Vector2(-0.02, 0.60), Vector2(-0.055, 0.55)], ala.x + dx, 0.014, mat, 0.02)
		m.tanko(ala - Vector3(0.085, 0, 0), ala + Vector3(0.085, 0, 0), 0.0145, teras, -1.0, 12)
		m.sorvi(ala + Vector3(s * 0.085, 0, 0), Vector3(s, 0, 0), [Vector2(0, 0), Vector2(0.024, 0), Vector2(0.024, 0.010), Vector2(0, 0.010)], teras, 12)
		m.jousi(ala + Vector3(s * 0.066, 0.014, 0), ala + Vector3(s * 0.072, 0.014, 0), 0.020, 0.0025, 1.0, teras)


## A-kehys: vinot jalat vetotapeilta työntövarren korvakkoon. kork ja z = työntövarren tapin paikka.
static func _akehys(m: Muoto, mat: Material, kork := 1.045, z := 0.165) -> void:
	_tapit(m, mat)
	for s: float in [-1.0, 1.0]:
		Sato._palkki(m, Vector3(s * 0.345, 0.56, 0.045), Vector3(s * 0.055, kork - 0.02, z), Vector3(0.034, 0.021, 0), Vector3(0, 0, 0.030), mat)
		Sato._pelti(m, [Vector2(z - 0.065, kork - 0.12), Vector2(z + 0.07, kork - 0.12), Vector2(z + 0.06, kork + 0.03), Vector2(z, kork + 0.055), Vector2(z - 0.065, kork + 0.02)], s * 0.040, 0.014, mat, 0.02)
	Sato._palkki(m, Vector3(-0.40, 0.55, 0.045), Vector3(0.40, 0.55, 0.045), Vector3(0, 0.042, 0), Vector3(0, 0, 0.042), mat)
	m.tanko(Vector3(-0.075, kork, z), Vector3(0.075, kork, z), 0.0125, Sato._teras(), -1.0, 12)


static func _tarra(m: Muoto, t: String, kork: float, p: Vector3, s: float, vari := TEKSTI) -> void:
	Pikku.tasoteksti(m, t, kork, p, Pikku._maali(vari, 0.4), Vector3(0, 0, -s), Vector3.UP)


## Varoituskolmio keltaisella pohjalla (tarra).
static func _varoitus(m: Muoto, p: Vector3, x: Vector3, k := 0.05) -> void:
	var n := x.cross(Vector3.UP).normalized()
	var u := x * k / 2.0
	var v := Vector3.UP * k * 0.75
	m.kansi(PackedVector3Array([p - u - v, p + u - v, p + u + v, p - u + v]), n, Pikku._maali(Color(0.92, 0.70, 0.04), 0.4))
	var o := p + n * 0.0008
	m.kansi(PackedVector3Array([o - u * 0.7 - v * 0.1, o + u * 0.7 - v * 0.1, o + Vector3.UP * k * 0.55]), n, Sato._mustaa())


# --- Traktorin nostolaite --------------------------------------------------------------------------------------------------

const VETO_P := 0.714  # vetovarren pituus
const NOSTO_P := 0.428  # nostovarren pituus
const TANKO_P := 0.246  # nostotangon pituus
const YLA_P := 0.58  # työntövarren puolikas


## Solmu pisteestä a kohti pistettä b (verkko -Z:aan). pit > 0: venytetään tasan välin mittaiseksi.
static func _kohti(n: Node3D, a: Vector3, b: Vector3, pit := 0.0) -> void:
	var bb := Basis.looking_at(b - a, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.BACK)
	if pit > 0.0:
		bb = Basis(bb.x, bb.y, bb.z * (a.distance_to(b) / pit))
	n.transform = Transform3D(bb, a)


## Traktorin kolmipistenostin omina osinaan: vetovarret, nostovarret, nostotangot ja työntövarsi. Asento: nosta().
static func nostolaite(parent: Node3D) -> Dictionary:
	var osat := {"veto": [], "nosto": [], "tanko": [], "yla": []}
	var tee := func(avain: String, nimi: String, f: Callable) -> void:
		var n := Node3D.new()
		n.name = nimi
		parent.add_child(n)
		Pikku._osa(n, "tyokone_" + avain, f)
		osat[avain.trim_suffix("2")].append(n)
	for k in 2:
		tee.call("veto", "Vetovarsi%d" % k, _vetovarsi)
		tee.call("nosto", "Nostovarsi%d" % k, _nostovarsi)
		tee.call("tanko", "Nostotanko%d" % k, _nostotanko)
	tee.call("yla", "Tyontovarsi", _tyontovarsi)
	tee.call("yla2", "TyontovarsiRuuvi", _tyontoruuvi)
	nosta(osat, 0.0, 0.36, Vector3.ZERO)
	return osat


static func _vetovarsi(m: Muoto) -> void:
	var t := Pikku._maali(Color(0.10, 0.10, 0.11), 0.5)
	Sato._palkki(m, Vector3(0, 0, 0.02), Vector3(0, 0, -VETO_P + 0.05), Vector3(0.011, 0, 0), Vector3(0, 0.034, 0), t)
	for z: float in [0.0, -VETO_P]:  # nivelpallot renkaineen
		m.sorvi(Vector3(-0.019, 0, z), Vector3.RIGHT, [Vector2(0.018, 0), Vector2(0.046, 0), Vector2(0.046, 0.038), Vector2(0.018, 0.038)], t, 18)
		m.sorvi(Vector3(-0.026, 0, z), Vector3.RIGHT, [Vector2(0.015, 0), Vector2(0.024, 0.004), Vector2(0.030, 0.026), Vector2(0.024, 0.048), Vector2(0.015, 0.052)], _kiilto(), 16)
	m.tanko(Vector3(-0.03, 0, -VETO_P * 0.64), Vector3(0.03, 0, -VETO_P * 0.64), 0.012, Sato._teras(), -1.0, 10)


static func _nostovarsi(m: Muoto) -> void:
	Sato._palkki(m, Vector3(0, 0, 0.03), Vector3(0, 0, -NOSTO_P), Vector3(0.022, 0, 0), Vector3(0, 0.042, 0), _puna(), 0.6)
	m.sorvi(Vector3(-0.05, 0, 0), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.055, 0), Vector2(0.055, 0.10), Vector2(0, 0.10)], _puna(), 18)
	m.tanko(Vector3(-0.045, 0, -NOSTO_P + 0.02), Vector3(0.045, 0, -NOSTO_P + 0.02), 0.013, Sato._teras(), -1.0, 10)


static func _nostotanko(m: Muoto) -> void:
	m.tanko(Vector3.ZERO, Vector3(0, 0, -TANKO_P), 0.012, Sato._teras(), -1.0, 10)
	m.tanko(Vector3(0, 0, -0.05), Vector3(0, 0, -0.17), 0.021, Pikku._maali(Color(0.10, 0.10, 0.11), 0.5), -1.0, 12)
	for z: float in [0.0, -TANKO_P]:
		Sato._pala(m, Vector3(0, 0, z), Vector3(0.036, 0.036, 0.040), Sato._teras())


## Työntövarsi: holkki kampineen traktorin puolella ja kierretanko koneen puolella (tangon väli muuttuu nostossa).
static func _tyontovarsi(m: Muoto) -> void:
	var t := Pikku._maali(Color(0.10, 0.10, 0.11), 0.5)
	m.tanko(Vector3(0, 0, 0.0), Vector3(0, 0, -YLA_P * 0.35), 0.016, Sato._teras(), -1.0, 12)
	m.tanko(Vector3(0, 0, -YLA_P * 0.30), Vector3(0, 0, -YLA_P), 0.027, t, -1.0, 14)
	m.tanko(Vector3(0, 0, -YLA_P * 0.62), Vector3(0, 0.13, -YLA_P * 0.62), 0.007, Sato._teras(), -1.0, 8)
	m.sorvi(Vector3(-0.022, 0, 0), Vector3.RIGHT, [Vector2(0.013, 0), Vector2(0.034, 0), Vector2(0.034, 0.044), Vector2(0.013, 0.044)], t, 16)


static func _tyontoruuvi(m: Muoto) -> void:
	m.tanko(Vector3(0, 0, -0.01), Vector3(0, 0, -YLA_P), 0.016, Sato._teras(), -1.0, 12)
	m.sorvi(Vector3(-0.022, 0, 0), Vector3.RIGHT, [Vector2(0.013, 0), Vector2(0.034, 0), Vector2(0.034, 0.044), Vector2(0.013, 0.044)], Pikku._maali(Color(0.10, 0.10, 0.11), 0.5), 16)


## Nostolaitteen asento traktorin kehyksessä: y = koneen korkeus vetotappien normaalikorkeudesta (0,50 m), x = tappien
## etäisyys keskeltä ja tappi = työntövarren tappi koneen kehyksessä (nolla: ei konetta, työntövarsi levossa).
static func nosta(osat: Dictionary, y: float, x: float, tappi: Vector3) -> void:
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		var a := Vector3(s * 0.22, 0.52, 0.32)
		var b := Vector3(s * x, 0.50 + y, 1.02)
		_kohti(osat.veto[k], a, b, VETO_P)
		var c := a.lerp(b, 0.64)
		var kulma := asin(clampf((c.y + 0.23 - 1.02) / 0.416, -0.95, 0.95))
		var o := Vector3(s * 0.20, 1.02, 0.36)
		var p := o + Vector3(s * 0.10, sin(kulma) * 0.416, cos(kulma) * 0.416)
		_kohti(osat.nosto[k], o, p, NOSTO_P)
		_kohti(osat.tanko[k], p, c, TANKO_P)
	var ya := Vector3(0, 0.80, 0.40)
	var yb := Vector3(0, 1.10, 1.06) if tappi == Vector3.ZERO else tappi + Vector3(0, y, 1.02)
	_kohti(osat.yla[0], ya, yb)
	_kohti(osat.yla[1], yb, ya)


## Kone nostimessa: varret, työntövarsi ja nivelakseli koneen mukaan. y = koneen kehyksen korkeus traktorissa.
static func kytke(osat: Dictionary, parts: Dictionary, y: float) -> void:
	nosta(osat, y, float(parts.get("tappi_x", 0.36)), parts.get("tappi", Vector3.ZERO))
	if parts.has("akseli"):
		Karhotin.akselin_asento(parts, Vector3(0, 0.62 - y, 0.70 - 1.02))


# --- Niittokone ------------------------------------------------------------------------------------------------------------

## Riippuva ketju: lenkit köyden suuntaan ja joka toinen käännettynä, pituus 4,4 cm ja väli 3,4 cm.
static func _ketju(m: Muoto, a: Vector3, b: Vector3, painuma: float, mat: Material) -> void:
	var kohta := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, sin(PI * t) * painuma, 0)
	var pituus := 0.0
	for k in 40:
		pituus += (kohta.call((k + 1) / 40.0) as Vector3).distance_to(kohta.call(k / 40.0))
	var n := int(pituus / 0.034)
	for k in n:
		var t := (k + 0.5) / n
		var p: Vector3 = kohta.call(t)
		var d: Vector3 = ((kohta.call(t + 0.01) as Vector3) - (kohta.call(t - 0.01) as Vector3)).normalized()
		var s := d.cross(Vector3.UP).normalized()
		if k % 2 == 1:
			s = d.cross(s)
		var l := []
		for i in 13:
			var an := TAU * i / 12.0
			l.append(p + d * cos(an) * 0.0215 + s * sin(an) * 0.0125)
		m.putki(l, 0.0040, mat, 5, 1)


static func _niitto_runko(m: Muoto) -> void:
	var puna := _puna()
	var teras := Sato._teras()
	var musta := Sato._mustaa()
	# Portaali: leveä poikkipalkki, josta jalat laskevat vetotapeille.
	for s: float in [-1.0, 1.0]:
		var r := []
		for q: Array in [[0.445, 0.055, 0.035], [0.56, 0.060, 0.045], [0.80, 0.085, 0.060], [0.95, 0.085, 0.060]]:
			r.append(Muoto.soikio(Vector3(s * 0.36, q[0], 0.06), Vector3(0, 0, q[1]), Vector3(q[2], 0, 0), 20, 9.0))
		m.loft(r, puna, true, 25.0)
		m.tanko(Vector3(s * 0.30, 0.50, 0.0), Vector3(s * 0.52, 0.50, 0.0), 0.0145, teras, -1.0, 12)
		m.sorvi(Vector3(s * 0.40, 0.50, 0), Vector3(s, 0, 0), [Vector2(0, 0), Vector2(0.034, 0), Vector2(0.034, 0.014), Vector2(0.024, 0.030), Vector2(0, 0.030)], teras, 14)
		m.jousi(Vector3(s * 0.505, 0.515, 0), Vector3(s * 0.512, 0.515, 0), 0.020, 0.0025, 1.0, teras)
	Sato._palkki(m, Vector3(-0.42, 0.88, 0.07), Vector3(0.42, 0.88, 0.07), Vector3(0, 0.072, 0), Vector3(0, 0, 0.065), puna)
	# Torni työntövarrelle: kaksi levyä ja reikärivi.
	for dx: float in [-0.055, 0.055]:
		Sato._pelti(m, [Vector2(0.0, 0.92), Vector2(0.30, 0.92), Vector2(0.24, 1.20), Vector2(0.10, 1.26), Vector2(0.03, 1.22)], dx, 0.014, puna, 0.03)
	for y: float in [1.06, 1.17]:
		m.tanko(Vector3(-0.075, y, 0.08), Vector3(0.075, y, 0.08), 0.0125, teras, -1.0, 12)
	# Runkopalkki portaalista palkin niveleen ja kulmavaihde.
	Sato._palkki(m, Vector3(0.12, 0.84, 0.10), Vector3(0.44, 0.50, 0.70), Vector3(0.055, 0, 0.03), Vector3(0, 0.065, 0), puna)
	Sato._palkki(m, Vector3(-0.10, 0.86, 0.12), Vector3(0.0, 1.10, 0.72), Vector3(0.028, 0, 0), Vector3(0, 0.030, 0), puna)  # sylinterin tuki
	Sato._palkki(m, Vector3(-0.02, 1.10, 0.72), Vector3(0.40, 0.56, 0.72), Vector3(0.022, 0.018, 0), Vector3(0, 0, 0.024), puna)
	for dz: float in [-0.045, 0.045]:
		Sato._palkki(m, SYL_RUNKO + Vector3(0.10, -0.03, dz), SYL_RUNKO + Vector3(-0.035, 0.0, dz), Vector3(0, 0.032, 0), Vector3(0, 0, 0.006), puna)
	m.tanko(SYL_RUNKO - Vector3(0, 0, 0.06), SYL_RUNKO + Vector3(0, 0, 0.06), 0.013, teras, -1.0, 10)
	# Hihnakotelo: voima vaihteesta palkin sisäpäähän.
	Sato._pelti(m, [Vector2(0.44, 0.50), Vector2(0.70, 0.30), Vector2(0.92, 0.18), Vector2(1.03, 0.24), Vector2(1.02, 0.40), Vector2(0.74, 0.62), Vector2(0.54, 0.70), Vector2(0.44, 0.64)], 0.33, 0.13, puna, 0.05)
	_varoitus(m, Vector3(0.397, 0.44, 0.76), Vector3(0, 0, -1), 0.075)
	m.sorvi(Vector3(0.265, 0.60, 0.56), Vector3(-1, 0, 0), [Vector2(0.09, 0), Vector2(0.10, 0.02), Vector2(0.10, 0.11), Vector2(0.075, 0.14), Vector2(0, 0.14)], Karhotin._valu(), 20)
	m.sorvi(Vector3(0.18, 0.60, 0.50), Vector3.FORWARD, [Vector2(0.06, 0), Vector2(0.055, 0.08), Vector2(0.065, 0.085), Vector2(0.065, 0.10), Vector2(0, 0.10)], Karhotin._valu(), 16)
	# Nivelhaarukka palkin sisäpäässä: tappi ajosuuntaan.
	for dz: float in [-0.16, 0.16]:
		Sato._palkki(m, Vector3(0.40, 0.42, 0.90 + dz), NIVEL + Vector3(0.0, 0.0, dz), Vector3(0.045, 0.02, 0), Vector3(0, 0, 0.012), puna)
	Sato._palkki(m, Vector3(0.40, 0.46, 0.70), Vector3(0.40, 0.44, 1.08), Vector3(0.05, 0, 0), Vector3(0, 0.05, 0), puna)
	m.tanko(NIVEL - Vector3(0, 0, 0.19), NIVEL + Vector3(0, 0, 0.19), 0.017, teras, -1.0, 12)
	Sato._palkki(m, Vector3(-0.452, 0.56, 0.09), Vector3(-0.452, 0.74, 0.09), Vector3(0.030, 0, 0), Vector3(0, 0, 0.030), puna)  # tuen holkki
	# Kevennysjousi, ketju ja hydrauliletku.
	m.jousi(Vector3(0.26, 0.93, 0.13), Vector3(0.36, 0.62, 0.52), 0.032, 0.0055, 13.0, puna)
	m.tanko(Vector3(0.24, 1.0, 0.05), Vector3(0.26, 0.92, 0.14), 0.008, teras, -1.0, 8)
	m.tanko(Vector3(0.36, 0.63, 0.51), Vector3(0.39, 0.52, 0.64), 0.008, teras, -1.0, 8)
	_ketju(m, Vector3(-0.26, 0.86, 0.14), Vector3(0.18, 0.72, 0.32), 0.12, teras)
	m.putki([SYL_RUNKO + Vector3(0.02, 0.03, 0.02), SYL_RUNKO + Vector3(0.10, 0.12, -0.15), Vector3(0.09, 1.24, 0.30), Vector3(0.09, 1.20, 0.05), Vector3(0.12, 1.14, -0.05)], 0.0085, musta, 7, 5)
	m.tanko(Vector3(0.12, 1.14, -0.05), Vector3(0.13, 1.12, -0.12), 0.013, teras, -1.0, 10)


## Leikkuupalkki +X-suuntaan nivelestä: litteä vaihdelaatikko, liukujalakset, peltikatto viistottuine päineen ja kankainen suojaverho.
static func _niitto_palkki(m: Muoto) -> void:
	var puna := _puna()
	var teras := Sato._teras()
	var kangas := Pikku._maali(Color(0.10, 0.19, 0.14), 0.85)
	Sato._pelti(m, [Vector2(-0.16, -0.055), Vector2(0.16, -0.055), Vector2(0.15, -0.012), Vector2(-0.12, -0.012)], 1.76, 3.36, Pikku._maali(Color(0.09, 0.09, 0.10), 0.5), 0.02)
	for i in LAUTASIA:  # jalas joka lautasen alla
		var x := 0.36 + i * 0.41
		_laatta(m, [Vector3(x, 0.00, -0.17), Vector3(x, -0.045, -0.165), Vector3(x, -0.074, -0.10), Vector3(x, -0.076, 0.10), Vector3(x, -0.05, 0.17)], 0.24, 0.008, Vector3.RIGHT, teras)
	# Sisäkenkä: levy nivelessä ja vaihde ensimmäisen lautasen päällä.
	Sato._pelti(m, [Vector2(-0.30, -0.07), Vector2(0.28, -0.07), Vector2(0.30, 0.10), Vector2(0.16, 0.34), Vector2(-0.10, 0.36), Vector2(-0.22, 0.16)], 0.075, 0.014, puna, 0.04)
	m.sorvi(Vector3(0.0, 0.0, -0.13), Vector3.BACK, [Vector2(0.036, 0), Vector2(0.036, 0.26)], puna, 16)
	# Ulkokenkä ja karhopelti (kääntää niitetyn heinän sisään).
	Sato._pelti(m, [Vector2(-0.34, -0.06), Vector2(0.22, -0.07), Vector2(0.24, 0.24), Vector2(-0.14, 0.26)], 3.43, 0.012, puna, 0.04)
	_laatta(m, [Vector3(3.43, 0.10, 0.22), Vector3(3.38, 0.10, 0.45), Vector3(3.22, 0.10, 0.80)], 0.30, 0.007, Vector3.UP, puna)
	# Katto: poikkileikkaus (z, y) viistottuina päihin.
	var r := []
	for q: Array in [[0.10, 0.52, 0.62], [0.42, 0.98, 1.0], [1.75, 1.0, 1.0], [3.06, 0.98, 1.0], [3.44, 0.50, 0.60]]:
		var x: float = q[0]
		var kz: float = q[1]
		var rengas := PackedVector3Array()
		for p: Vector2 in [Vector2(-0.46, 0.225), Vector2(-0.445, 0.245), Vector2(-0.24, 0.375), Vector2(0.10, 0.395), Vector2(0.26, 0.33), Vector2(0.30, 0.255), Vector2(0.28, 0.255), Vector2(0.24, 0.315), Vector2(0.09, 0.380), Vector2(-0.235, 0.360), Vector2(-0.44, 0.228)]:
			rengas.append(Vector3(x, p.y, p.x * kz if p.x < 0.0 else p.x))
		r.append(rengas)
	m.loft(r, puna, true, 25.0)
	for x: float in [0.42, 1.19, 1.96, 2.72, 3.06]:  # kulmaraudat katon päällä
		Sato._palkki(m, Vector3(x, 0.252, -0.445), Vector3(x, 0.386, -0.24), Vector3(0.018, 0, 0), Vector3(0, 0.013, 0.008), puna)
		Sato._palkki(m, Vector3(x, 0.386, -0.24), Vector3(x, 0.406, 0.10), Vector3(0.018, 0, 0), Vector3(0, 0.013, 0), puna)
	# Kantopalkki katon takana ja sen tuet palkkiin.
	Sato._palkki(m, Vector3(0.05, 0.33, 0.20), Vector3(3.40, 0.33, 0.20), Vector3(0, 0.030, 0), Vector3(0, 0, 0.030), puna)
	for x: float in [0.10, 3.38]:
		Sato._palkki(m, Vector3(x, -0.03, 0.12), Vector3(x, 0.33, 0.20), Vector3(0.012, 0, 0), Vector3(0, 0, 0.035), puna)
	# Sylinterin korvakko.
	for dz: float in [-0.04, 0.04]:
		Sato._palkki(m, Vector3(0.13, 0.30, 0.06 + dz * 0.4), SYL_PALKKI + Vector3(0.03, 0.02, dz), Vector3(0, 0.036, 0), Vector3(0, 0, 0.006), puna)
	m.tanko(SYL_PALKKI - Vector3(0, 0, 0.055), SYL_PALKKI + Vector3(0, 0, 0.055), 0.013, teras, -1.0, 10)
	# Suojaverho katon reunasta: edessä ja päissä, helma aaltoilee.
	var reuna := [Vector3(0.10, 0.235, 0.10), Vector3(0.10, 0.232, -0.28), Vector3(0.42, 0.232, -0.452), Vector3(3.06, 0.232, -0.452), Vector3(3.44, 0.232, -0.27), Vector3(3.445, 0.235, 0.10)]
	var yla := PackedVector3Array()
	for i in reuna.size() - 1:
		var n := maxi(3, int((reuna[i + 1] as Vector3).distance_to(reuna[i]) / 0.075))
		for k in n:
			yla.append((reuna[i] as Vector3).lerp(reuna[i + 1], float(k) / n))
	yla.append(reuna[-1])
	var kesk := Vector3(1.76, 0, 0)
	var g := []
	for j in 4:
		var t := j / 3.0
		var rivi := PackedVector3Array()
		for i in yla.size():
			var ulos := yla[i] - kesk
			ulos.y = 0
			ulos = Vector3(0, 0, -1) if absf(yla[i].z + 0.452) < 0.01 else ulos.normalized()
			rivi.append(yla[i] + Vector3(0, -0.245 * t, 0) + ulos * (0.006 + t * (0.014 + 0.012 * sin(i * 1.9) + 0.007 * sin(i * 4.3))))
		g.append(rivi)
	m.avoin(g, kangas, Vector3(0, 0, -1))
	var sis := []
	for rivi: PackedVector3Array in g:
		var u := PackedVector3Array()
		for p in rivi:
			var d := p - kesk
			d.y = 0
			u.append(p - (Vector3(0, 0, -1) if absf(p.z) > 0.43 else d.normalized()) * 0.004)
		sis.append(u)
	m.avoin(sis, kangas, Vector3(0, 0, 1))
	_kattotarrat(m)


static func _kattotarrat(m: Muoto) -> void:
	var y := Vector3(0, 0.130, 0.205).normalized()  # katon etuviisteen suunta ylös
	Pikku.tasoteksti(m, "KARHU 320", 0.088, Vector3(1.575, 0.3130, -0.344), Pikku._maali(TEKSTI, 0.4), Vector3.LEFT, y)
	for x: float in [0.62, 2.55]:
		Pikku.tasoteksti(m, "!", 0.09, Vector3(x, 0.3130, -0.344), Pikku._maali(Color(0.92, 0.70, 0.04), 0.4), Vector3.LEFT, y)


## Leikkuulautanen: soikea kupera kiekko, kaksi terää ja kulutuspala.
static func _lautanen(m: Muoto) -> void:
	var tumma := Pikku._maali(Color(0.10, 0.10, 0.11), 0.4)
	var r := []
	for q: Array in [[0.0, 0.92], [0.012, 1.0], [0.020, 0.98], [0.042, 0.55], [0.062, 0.42], [0.070, 0.30]]:
		r.append(Muoto.soikio(Vector3(0, q[0], 0), Vector3(0.195 * q[1], 0, 0), Vector3(0, 0, 0.145 * q[1]), 28, 2.3))
	m.loft(r, tumma, true, 40.0)
	m.sorvi(Vector3(0, 0.07, 0), Vector3.UP, [Vector2(0.030, 0), Vector2(0.026, 0.014), Vector2(0, 0.014)], Sato._teras(), 6)
	for s: float in [-1.0, 1.0]:
		Sato._palkki(m, Vector3(s * 0.165, 0.004, 0), Vector3(s * 0.252, 0.002, s * 0.012), Vector3(0, 0, 0.022), Vector3(0, 0.002, 0), _kiilto())
		_pultti(m, Vector3(s * 0.172, 0.018, 0), Vector3.UP, 0.012)


static func niittokone(root: Node3D) -> Dictionary:
	Pikku._osa(root, "tyokone_niitto_runko", _niitto_runko)
	var bar := Node3D.new()
	bar.name = "Palkki"
	bar.position = NIVEL
	root.add_child(bar)
	Pikku._osa(bar, "tyokone_niitto_palkki", _niitto_palkki)
	var lautaset: Array[Node3D] = []
	for i in LAUTASIA:
		var d := Node3D.new()
		d.position = Vector3(0.36 + i * 0.41, 0.0, 0.0)
		bar.add_child(d)
		var mi := Pikku._osa(d, "tyokone_lautanen", _lautanen)
		mi.rotation.y = PI / 2.0 * (i % 2)  # vierekkäisten terät eivät osu toisiinsa
		lautaset.append(d)
	var putki := Node3D.new()
	putki.name = "Sylinteri"
	root.add_child(putki)
	Pikku._osa(putki, "tyokone_syl_putki", func(m: Muoto) -> void:
		m.tanko(Vector3.ZERO, Vector3(0, 0, -0.60), 0.032, Sato._mustaa(), -1.0, 14)
		m.tanko(Vector3(0, 0, -0.57), Vector3(0, 0, -0.605), 0.037, Sato._mustaa(), -1.0, 14)
		m.tanko(Vector3(-0.03, 0, 0), Vector3(0.03, 0, 0), 0.030, Sato._mustaa(), -1.0, 12))
	var varsi := Node3D.new()
	varsi.name = "SylinterinVarsi"
	root.add_child(varsi)
	Pikku._osa(varsi, "tyokone_syl_varsi", func(m: Muoto) -> void:
		m.tanko(Vector3.ZERO, Vector3(0, 0, -0.64), 0.016, Pikku._metalli(Color(0.80, 0.81, 0.83), 0.08), -1.0, 12)
		m.tanko(Vector3(-0.026, 0, 0), Vector3(0.026, 0, 0), 0.026, Sato._mustaa(), -1.0, 12))
	bar.rotation.z = NIITTO_PARKKI
	var tuki := Node3D.new()  # seisontatuki: hitch nostaa sen ylös holkkiinsa
	tuki.name = "Seisontatuki"
	root.add_child(tuki)
	Pikku._osa(tuki, "tyokone_niitto_tuki", func(m: Muoto) -> void:
		Sato._palkki(m, Vector3(-0.452, 0.014, 0.11), Vector3(-0.452, 0.60, 0.11), Vector3(0.022, 0, 0), Vector3(0, 0, 0.022), Sato._teras(0.5))
		Sato._pala(m, Vector3(-0.452, 0.008, 0.11), Vector3(0.14, 0.016, 0.14), Sato._teras(0.5)))
	var parts := {"tuki": tuki, "bar": bar, "spin": lautaset, "sylinteri": [putki, varsi], "tappi": Vector3(0, 1.17, 0.08), "tappi_x": 0.455}
	parts.merge(Karhotin.akseli(root, Vector3(0.18, 0.60, 0.40), 0.46, 0.034))
	sylinteri(parts)
	return parts


## Nostosylinteri kulkee palkin mukana: putki kiinni rungossa ja varsi palkin korvakossa, molemmat samalla linjalla.
static func sylinteri(parts: Dictionary) -> void:
	var a := SYL_RUNKO
	var b: Vector3 = (parts.bar as Node3D).transform * SYL_PALKKI
	(parts.sylinteri[0] as Node3D).transform = Transform3D(Basis.looking_at(b - a, Vector3.BACK), a)
	(parts.sylinteri[1] as Node3D).transform = Transform3D(Basis.looking_at(a - b, Vector3.BACK), b)


# --- Kääntöaura ------------------------------------------------------------------------------------------------------------

## Siiven pinta: t = matka kärjestä taakse (0–1), v = korkeus vantaan pohjasta (m). Vaakasuora viiva on vinossa ajosuuntaan nähden,
## ja siipi on kovera eteen: terä nostaa viipaleen, yläreuna kaataa sen oikealle.
static func _siipi_p(t: float, v: float) -> Vector3:
	var kulma := deg_to_rad(38.0 - 4.0 * sin(PI * clampf(v / 0.42, 0.0, 1.0)) + 9.0 * t * t)
	var d := Vector3(sin(kulma), 0, cos(kulma))
	var n := Vector3(cos(kulma), 0, -sin(kulma))
	var f := 0.15 * pow((0.21 - v) / 0.21, 2.0) if v < 0.21 else 0.10 * pow((v - 0.21) / 0.21, 2.0)
	f += 0.17 * t * t * (v - 0.12) / 0.3
	return d * (t * 0.80) + n * f + Vector3(-0.02, v, -0.14)


static func _siipi(m: Muoto, o: Vector3, up: float) -> void:
	var g := []
	var taka := []
	var ulos := Vector3(0.6, 0, -0.8)
	for i in 17:
		var t := i / 16.0
		var ala := 0.105 + 0.02 * t if t < 0.5 else 0.115 + 0.17 * pow((t - 0.5) / 0.5, 1.6)
		var yla := 0.31 + 0.13 * sin(PI * clampf(t / 0.95, 0.0, 1.0) * 0.62) if t < 0.80 else 0.0
		if t >= 0.80:
			yla = lerpf(0.31 + 0.13 * sin(PI * 0.80 / 0.95 * 0.62), 0.33, pow((t - 0.80) / 0.20, 1.7))
		var rengas := PackedVector3Array()
		var selka := PackedVector3Array()
		for k in 9:
			var p := _siipi_p(t, lerpf(ala, yla, k / 8.0))
			rengas.append(o + Vector3(p.x, p.y * up, p.z))
		for k in 9:
			var p := _siipi_p(t, lerpf(yla, ala, k / 8.0)) - ulos * 0.008
			rengas.append(o + Vector3(p.x, p.y * up, p.z))
			var q := p - ulos * 0.0015
			selka.append(o + Vector3(q.x, q.y * up, q.z))
		g.append(rengas)
		taka.append(selka)
	m.loft(g, _kiilto(), true, 50.0)
	m.avoin(taka, _puna(), -ulos)
	# Terä: siiven alareunassa pohjasta 12 cm ylös, kärki eteen ja maahan.
	var tera := []
	for i in 9:
		var t := i / 8.0 * 0.56
		var r := PackedVector3Array()
		for k in 4:
			var p := _siipi_p(t, lerpf(0.0, 0.118, k / 3.0)) + ulos * 0.004
			r.append(o + Vector3(p.x, p.y * up, p.z))
		for k in 4:
			var p := _siipi_p(t, lerpf(0.118, 0.0, k / 3.0)) - ulos * 0.010
			r.append(o + Vector3(p.x, p.y * up, p.z))
		tera.append(r)
	m.loft(tera, Pikku._metalli(Color(0.60, 0.61, 0.63), 0.28), true, 50.0)
	var karki := _siipi_p(0.0, 0.03)
	var kp := o + Vector3(karki.x, karki.y * up, karki.z)
	Sato._palkki(m, kp + Vector3(0.03, 0.03 * up, 0.13), kp + Vector3(-0.012, -0.028 * up, -0.13), Vector3(0.030, 0, 0), Vector3(0, 0.010, 0), Pikku._metalli(Color(0.60, 0.61, 0.63), 0.28), 0.45)
	for q: Vector2 in [Vector2(0.10, 0.07), Vector2(0.24, 0.07), Vector2(0.38, 0.07), Vector2(0.16, 0.19), Vector2(0.24, 0.27)]:
		var p := _siipi_p(q.x, q.y)
		m.sorvi(o + Vector3(p.x, p.y * up, p.z), ulos, [Vector2(0.011, 0), Vector2(0.010, 0.002), Vector2(0, 0.0025)], Sato._teras(), 8)


## Vannas: kaareva ojas runkopalkista, runkokenkä, maapuoli ja siipi. at = kiinnitys palkissa, up = 1 alasarja, -1 yläsarja.
static func _vannas(m: Muoto, at: Vector3, up: float) -> void:
	var puna := _puna()
	var o := Vector3(at.x, at.y - 0.78 * up, at.z - 0.10)  # vantaan pohja: maan pinta parkissa
	var y := func(v: float) -> float: return o.y + v * up
	_laatta(m, [Vector3(o.x, y.call(0.80), o.z + 0.02), Vector3(o.x, y.call(0.68), o.z + 0.14), Vector3(o.x, y.call(0.50), o.z + 0.23), Vector3(o.x, y.call(0.32), o.z + 0.22), Vector3(o.x, y.call(0.12), o.z + 0.12)], 0.028, 0.095, Vector3.RIGHT, puna)
	Sato._palkki(m, Vector3(o.x + 0.005, y.call(0.06), o.z - 0.02), Vector3(o.x + 0.02, y.call(0.28), o.z + 0.22), Vector3(0.016, 0, 0), Vector3(0, 0.03, 0.09), Sato._mustaa())  # runkokenkä
	Sato._palkki(m, Vector3(o.x + 0.03, y.call(0.27), o.z + 0.20), Vector3(o.x + 0.30, y.call(0.27), o.z + 0.42), Vector3(0, 0.022, 0), Vector3(0.007, 0, -0.007), puna)  # siiven tuki
	Sato._palkki(m, Vector3(o.x - 0.022, y.call(0.075), o.z - 0.02), Vector3(o.x - 0.022, y.call(0.075), o.z + 0.50), Vector3(0, 0.060, 0), Vector3(0.007, 0, 0), Pikku._metalli(Color(0.50, 0.51, 0.53), 0.35))  # maapuoli
	_siipi(m, o, up)


static func _aura_runko(m: Muoto) -> void:
	var puna := _puna()
	var vihrea := _vihrea()
	var teras := Sato._teras()
	var musta := Sato._mustaa()
	# Kääntöpukki: kaksi peltilevyä vetotapeilta työntövarteen, välissä kääntöakselin laakeri.
	_tapit(m, puna)
	Sato._palkki(m, Vector3(-0.42, 0.50, 0.075), Vector3(0.42, 0.50, 0.075), Vector3(0, 0.050, 0), Vector3(0, 0, 0.045), puna)
	for z: float in [0.075, 0.30]:
		var r := []
		for q: Array in [[0.46, 0.27], [0.58, 0.26], [0.80, 0.17], [1.10, 0.075], [1.28, 0.065]]:
			r.append(PackedVector3Array([Vector3(-q[1], q[0], z - 0.009), Vector3(q[1], q[0], z - 0.009), Vector3(q[1], q[0], z + 0.009), Vector3(-q[1], q[0], z + 0.009)]))
		m.loft(r, puna, true, 25.0)
	for s: float in [-1.0, 1.0]:  # kyljet
		var g := []
		for q: Array in [[0.46, 0.262], [0.58, 0.252], [0.80, 0.162], [1.10, 0.068]]:
			g.append(PackedVector3Array([Vector3(s * q[1], q[0], 0.075), Vector3(s * q[1], q[0], 0.30), Vector3(s * (q[1] - 0.012), q[0], 0.30), Vector3(s * (q[1] - 0.012), q[0], 0.075)]))
		m.loft(g, puna, true, 25.0)
	for y: float in [1.16, 1.23]:
		m.tanko(Vector3(-0.0, y, 0.03), Vector3(0.0, y, 0.33), 0.0125, teras, -1.0, 12)
	m.tanko(Vector3(-0.09, 1.20, 0.19), Vector3(0.09, 1.20, 0.19), 0.0125, teras, -1.0, 12)
	m.sorvi(Vector3(0, 0.78, 0.045), Vector3.BACK, [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.085, 0.02), Vector2(0.085, 0.30), Vector2(0.11, 0.31), Vector2(0.11, 0.36), Vector2(0.065, 0.38), Vector2(0.065, 0.50), Vector2(0, 0.50)], puna, 20)
	Sato._palkki(m, Vector3(-0.06, 0.78, 0.46), Vector3(0.12, 0.78, 0.60), Vector3(0, 0.085, 0), Vector3(0.05, 0, -0.06), puna)
	# Kääntösylinteri, venttiili, letkut.
	Sato._sylinteri(m, Vector3(-0.10, 1.07, 0.35), Vector3(0.20, 0.72, 0.47), 0.034, 0.62)
	Sato._pala(m, Vector3(-0.20, 0.93, 0.36), Vector3(0.10, 0.14, 0.09), vihrea)
	for k in 2:
		m.sorvi(Vector3(-0.22 + k * 0.045, 0.96, 0.405), Vector3.BACK, [Vector2(0.014, 0), Vector2(0.014, 0.02), Vector2(0, 0.02)], teras, 8)
		m.putki([Vector3(-0.22 + k * 0.045, 1.00, 0.36), Vector3(-0.21 + k * 0.04, 1.20, 0.30), Vector3(-0.12 + k * 0.03, 1.30, 0.12), Vector3(-0.08 + k * 0.05, 1.22, -0.08)], 0.0085, musta, 7, 5)
		m.tanko(Vector3(-0.08 + k * 0.05, 1.22, -0.08), Vector3(-0.075 + k * 0.05, 1.18, -0.15), 0.013, teras, -1.0, 10)
	_varoitus(m, Vector3(0.0, 0.93, 0.0655), Vector3.LEFT, 0.10)
	# Runkopalkki: neliöputki vinosti taakse, vanteiden kiinnityslevyt, tarrat.
	var a := AURA_ALKU
	var b := AURA_LOPPU
	var d := (b - a).normalized()
	var siv := d.cross(Vector3.UP).normalized()  # oikealle eteen
	Sato._palkki(m, a, b + d * 0.12, siv * 0.062, Vector3(0, 0.062, 0), puna)
	m.kansi(PackedVector3Array([b + d * 0.1205 + siv * 0.05 + Vector3(0, 0.05, 0), b + d * 0.1205 - siv * 0.05 + Vector3(0, 0.05, 0), b + d * 0.1205 - siv * 0.05 - Vector3(0, 0.05, 0), b + d * 0.1205 + siv * 0.05 - Vector3(0, 0.05, 0)]), d, musta)
	for k in 4:
		var at := a.lerp(b, 0.10 + k * 0.27)
		for s: float in [-1.0, 1.0]:
			Sato._palkki(m, at + siv * s * 0.070 - d * 0.10, at + siv * s * 0.070 + d * 0.10, Vector3(0, 0.115, 0), siv * 0.007, vihrea)
			for q: Vector2 in [Vector2(-0.07, 0.085), Vector2(0.07, 0.085), Vector2(-0.07, -0.085), Vector2(0.07, -0.085)]:
				_pultti(m, at + siv * s * 0.077 + d * q.x + Vector3(0, q.y, 0), siv * s, 0.013)
		for up: float in [1.0, -1.0]:
			_vannas(m, at, up)
			_leikkuri(m, at, up)
	for s: float in [-1.0, 1.0]:
		var p := a.lerp(b, 0.505) + siv * s * 0.0628
		Pikku.tasoteksti(m, "KARHU 4x14", 0.062, p, Pikku._maali(TEKSTI, 0.4), d * -s, Vector3.UP)
	# Syvyyspyörän varsi ja säätöruuvi.
	var pk := _aurapyora()
	var ph := b + d * 0.02
	Sato._palkki(m, ph + siv * -0.08, ph - siv * 0.17 + d * 0.10, Vector3(0, 0.05, 0), siv.cross(Vector3.UP) * 0.03, vihrea)
	Sato._palkki(m, ph - siv * 0.17 + d * 0.10, Vector3(pk.x - 0.115, pk.y, pk.z), Vector3(0.012, 0, 0), Vector3(0, 0.02, 0.035), vihrea)
	m.tanko(Vector3(pk.x - 0.12, pk.y, pk.z), Vector3(pk.x + 0.02, pk.y, pk.z), 0.016, teras, -1.0, 10)
	m.tanko(ph - siv * 0.17 + d * 0.10 + Vector3(0, 0.02, 0), ph - siv * 0.17 + d * 0.14 + Vector3(0, 0.34, 0), 0.014, teras, -1.0, 10)
	m.putki([ph - siv * 0.17 + d * 0.14 + Vector3(0, 0.34, 0), ph - siv * 0.17 + d * 0.15 + Vector3(0, 0.38, 0), ph - siv * 0.24 + d * 0.15 + Vector3(0, 0.39, 0)], 0.010, teras, 6, 4)


static func _aurapyora() -> Vector3:
	return AURA_LOPPU + Vector3(0.33, -0.46, 0.42)


## Kiekkoleikkuri vantaan edessä: vihreä pystyakseli kampineen ja ohut teräskiekko.
static func _leikkuri(m: Muoto, at: Vector3, up: float) -> void:
	var vihrea := _vihrea()
	var o := at + Vector3(-0.10, -0.78 * up, -0.44)
	var y := func(v: float) -> float: return o.y + v * up
	Sato._palkki(m, at + Vector3(-0.07, -0.02 * up, -0.05), Vector3(o.x, at.y - 0.02 * up, o.z + 0.10), Vector3(0, 0.028, 0), Vector3(0.022, 0, 0), vihrea)
	m.tanko(Vector3(o.x, y.call(0.84), o.z + 0.10), Vector3(o.x, y.call(0.55), o.z + 0.10), 0.019, vihrea, -1.0, 12)
	m.putki([Vector3(o.x, y.call(0.56), o.z + 0.10), Vector3(o.x + 0.01, y.call(0.46), o.z + 0.10), Vector3(o.x + 0.035, y.call(0.38), o.z + 0.05), Vector3(o.x + 0.035, y.call(0.27), o.z)], 0.015, vihrea, 8, 4)
	m.sorvi(Vector3(o.x + 0.045, y.call(0.27), o.z), Vector3.LEFT, [Vector2(0, 0), Vector2(0.030, 0), Vector2(0.034, 0.02), Vector2(0.034, 0.05), Vector2(0, 0.05)], vihrea, 14)
	m.sorvi(Vector3(o.x - 0.004, y.call(0.27), o.z), Vector3.LEFT, [Vector2(0, 0), Vector2(0.190, 0), Vector2(0.205, 0.002), Vector2(0.190, 0.004), Vector2(0, 0.004)], _kiilto(), 32)


static func aura(root: Node3D) -> Dictionary:
	Pikku._osa(root, "tyokone_aura", _aura_runko)
	var w := V.wheel(root, _aurapyora(), 0.32, 0.18, 14, V.paint(Color(0.05, 0.30, 0.24)), 0.6)
	w.set_meta("sade", 0.32)
	return {"wheels": [w], "tappi": Vector3(0, 1.20, 0.19)}


# --- Joustopiikkiäes -------------------------------------------------------------------------------------------------------

## S-piikki kiinnitys origossa (putken päällä): kiristin, kierros ylös ja taakse, kaari alas ja kärki eteen (-Z). Kärki y = -0,60.
static func _piikki(m: Muoto) -> void:
	var musta := Pikku._maali(Color(0.035, 0.035, 0.040), 0.35)
	Sato._pala(m, Vector3(0, 0.012, 0.0), Vector3(0.050, 0.040, 0.075), musta)
	_pultti(m, Vector3(0, 0.032, 0), Vector3.UP, 0.011)
	_laatta(m, [Vector3(0, 0.0, -0.02), Vector3(0, 0.0, 0.055), Vector3(0, 0.045, 0.125), Vector3(0, 0.125, 0.115), Vector3(0, 0.155, 0.035), Vector3(0, 0.115, -0.045), Vector3(0, 0.020, -0.062),
		Vector3(0, -0.085, 0.005), Vector3(0, -0.135, 0.105), Vector3(0, -0.215, 0.190), Vector3(0, -0.345, 0.205), Vector3(0, -0.470, 0.140), Vector3(0, -0.560, 0.045)], 0.032, 0.010, Vector3.RIGHT, musta)
	# Terä: kulunut kärki eteen.
	_laatta(m, [Vector3(0, -0.440, 0.150), Vector3(0, -0.520, 0.080), Vector3(0, -0.600, -0.012)], 0.042, 0.007, Vector3.RIGHT, _kiilto())


## Jälkihara: punainen kierrejousi ja pitkä vaaka-sormi maahan.
static func _sormi(m: Muoto) -> void:
	m.jousi(Vector3(-0.040, 0, 0), Vector3(0.040, 0, 0), 0.055, 0.0055, 3.0, Pikku._maali(Color(0.60, 0.05, 0.035), 0.4))
	m.putki([Vector3(0.040, 0.055, 0), Vector3(0.040, 0.050, 0.12), Vector3(0.040, -0.16, 0.36), Vector3(0.040, -0.415, 0.58)], 0.0055, Sato._teras(0.45), 6, 3)


static func _aes_runko(m: Muoto) -> void:
	var puna := _puna()
	var teras := Sato._teras()
	# Kapea korkea torni ja tukivarret taakse.
	_tapit(m, puna)
	for s: float in [-1.0, 1.0]:
		Sato._palkki(m, Vector3(s * 0.345, 0.56, 0.045), Vector3(s * 0.050, 1.20, 0.20), Vector3(0.034, 0.016, 0), Vector3(0, 0, 0.030), puna)
		Sato._pelti(m, [Vector2(0.13, 1.08), Vector2(0.27, 1.08), Vector2(0.26, 1.26), Vector2(0.20, 1.30), Vector2(0.13, 1.24)], s * 0.040, 0.014, puna, 0.02)
		Sato._palkki(m, Vector3(s * 0.045, 1.13, 0.23), Vector3(s * 0.75, 0.66, 1.76), Vector3(0.007, 0.004, 0), Vector3(0, 0.028, 0), puna)
		Sato._palkki(m, Vector3(s * 0.36, 0.56, 0.06), Vector3(s * 0.36, 0.60, 1.80), Vector3(0.030, 0, 0), Vector3(0, 0.035, 0), puna)
		Sato._palkki(m, Vector3(s * 1.30, 0.60, 0.40), Vector3(s * 1.30, 0.60, 1.80), Vector3(0.026, 0, 0), Vector3(0, 0.030, 0), puna)
		Sato._palkki(m, Vector3(s * 2.25, 0.60, 0.24), Vector3(s * 2.25, 0.60, 2.04), Vector3(0.012, 0, 0), Vector3(0, 0.060, 0), puna)
		_tarra(m, "KARHU S 450", 0.066, Vector3(s * 2.2632, 0.60, 1.42), s)
		for z: float in AES_RIVIT:
			_pultti(m, Vector3(s * 2.262, 0.60, z), Vector3(s, 0, 0), 0.012)
	for y: float in [1.16, 1.23]:
		m.tanko(Vector3(-0.075, y, 0.20), Vector3(0.075, y, 0.20), 0.0125, teras, -1.0, 12)
	Sato._palkki(m, Vector3(-2.24, 0.60, 0.36), Vector3(2.24, 0.60, 0.36), Vector3(0, 0.040, 0), Vector3(0, 0, 0.040), puna)  # etupalkki
	Pikku.tasoteksti(m, "KARHU", 0.052, Vector3(-0.86, 0.60, 0.3192), Pikku._maali(TEKSTI, 0.4), Vector3.LEFT, Vector3.UP)
	for z: float in AES_RIVIT:
		Sato._palkki(m, Vector3(-2.24, 0.585, z), Vector3(2.24, 0.585, z), Vector3(0, 0.020, 0), Vector3(0, 0, 0.020), puna)
	# Pyörien kiikut: varsi etupalkista ja säätöruuvi.
	for p: Vector3 in _aespyorat():
		var s := signf(p.x)
		for dx: float in [-0.105, 0.105]:
			Sato._palkki(m, Vector3(p.x + dx, 0.62, 0.36), Vector3(p.x + dx, p.y, p.z), Vector3(0.007, 0, 0), Vector3(0, 0.022, 0.022), puna)
		m.tanko(Vector3(p.x - 0.125, p.y, p.z), Vector3(p.x + 0.125, p.y, p.z), 0.014, teras, -1.0, 10)
		Sato._palkki(m, Vector3(p.x - s * 0.145, 0.60, 0.36), Vector3(p.x - s * 0.145, 0.86, 0.42), Vector3(0.020, 0, 0), Vector3(0, 0, 0.035), puna)
		m.tanko(Vector3(p.x - s * 0.145, 0.84, 0.42), Vector3(p.x - s * 0.145, 0.66, 0.92), 0.013, teras, -1.0, 10)
		m.tanko(Vector3(p.x - s * 0.145, 0.84, 0.42), Vector3(p.x - s * 0.145, 0.90, 0.25), 0.011, teras, -1.0, 8)
	# Jälkiharan palkki kannattimineen.
	Sato._palkki(m, Vector3(-2.20, 0.52, 2.26), Vector3(2.20, 0.52, 2.26), Vector3(0, 0.024, 0), Vector3(0, 0, 0.024), puna)
	for x: float in [-1.95, -0.75, 0.75, 1.95]:
		Sato._palkki(m, Vector3(x, 0.60, 1.76), Vector3(x, 0.62, 2.10), Vector3(0.022, 0, 0), Vector3(0, 0.030, 0), puna)
		Sato._pelti(m, [Vector2(2.06, 0.70), Vector2(2.16, 0.70), Vector2(2.31, 0.49), Vector2(2.21, 0.47)], x + 0.032, 0.010, puna, 0.02)
		for q: Vector2 in [Vector2(2.12, 0.65), Vector2(2.18, 0.57)]:
			_pultti(m, Vector3(x + 0.037, q.y, q.x), Vector3.RIGHT, 0.011)


## Kannatinpyörät etupalkin takana (säde 0,27).
static func _aespyorat() -> Array:
	return [Vector3(-1.78, 0.27, 0.81), Vector3(1.78, 0.27, 0.81)]


static func aes(root: Node3D) -> Dictionary:
	Pikku._osa(root, "tyokone_aes", _aes_runko)
	var piikit: Array[Transform3D] = []
	for r in 4:
		for i in 11:
			# Rivit porrastettu: jälkien väli 10 cm.
			var x: float = -2.13 + i * 0.40 + [0.0, 0.20, 0.10, 0.30][r] * 0.98
			if x > 2.20 or absf(absf(x) - 0.36) < 0.05 or absf(absf(x) - 1.30) < 0.045:
				x -= 0.075 * signf(x)
			var vie := false
			for p: Vector3 in _aespyorat():
				vie = vie or (absf(x - p.x) < 0.17 and r in [0, 1])
			if not vie:
				piikit.append(Transform3D(Basis(), Vector3(x, 0.605, AES_RIVIT[r])))
	_monista(root, "Piikit", "tyokone_piikki", _piikki, piikit)
	var sormet: Array[Transform3D] = []
	for i in 26:
		sormet.append(Transform3D(Basis(), Vector3(-2.10 + i * 0.168, 0.605, 2.26)))
	_monista(root, "Jalkihara", "tyokone_sormi", _sormi, sormet)
	var pyorat: Array[Node3D] = []
	for p: Vector3 in _aespyorat():
		var w := V.wheel(root, p, 0.27, 0.15, 0, V.paint(Color(0.05, 0.30, 0.24)), 0.55)
		w.set_meta("sade", 0.27)
		pyorat.append(w)
	return {"wheels": pyorat, "tappi": Vector3(0, 1.16, 0.20)}


## Sama verkko monessa paikassa yhdellä piirrolla.
static func _monista(root: Node3D, nimi: String, avain: String, tee: Callable, paikat: Array[Transform3D]) -> MultiMeshInstance3D:
	var apu := Node3D.new()
	var mi := Pikku._osa(apu, avain, tee)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	mm.instance_count = paikat.size()
	for i in paikat.size():
		mm.set_instance_transform(i, paikat[i])
	apu.free()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nimi
	mmi.multimesh = mm
	root.add_child(mmi)
	return mmi


# --- Kylvökone -------------------------------------------------------------------------------------------------------------

static func _sini() -> Material:
	return Pikku._maali(Color(0.018, 0.045, 0.26), 0.32)


static func _kylvo_runko(m: Muoto) -> void:
	var sini := _sini()
	var orans := Pikku._maali(Color(0.80, 0.16, 0.025), 0.38)
	var teras := Sato._teras()
	var musta := Sato._mustaa()
	_akehys(m, sini, 1.10, 0.20)
	for s: float in [-1.0, 1.0]:
		Sato._palkki(m, Vector3(s * 0.06, 1.05, 0.24), Vector3(s * 0.55, 0.86, 0.60), Vector3(0.024, 0, 0), Vector3(0, 0.028, 0), sini)
		Sato._palkki(m, Vector3(s * 0.36, 0.55, 0.05), Vector3(s * 0.60, 0.62, 0.62), Vector3(0.030, 0, 0), Vector3(0, 0.035, 0), sini)
	Sato._palkki(m, Vector3(-1.98, 0.62, 0.62), Vector3(1.98, 0.62, 0.62), Vector3(0, 0.050, 0), Vector3(0, 0, 0.050), sini)
	Sato._palkki(m, Vector3(-1.98, 0.62, 1.28), Vector3(1.98, 0.62, 1.28), Vector3(0, 0.035, 0), Vector3(0, 0, 0.035), sini)
	# Säiliö: suppilo päädyistä päätyihin, taitteet kuten kuvassa, avoin yläreuna kannen alla.
	Sato._pelti(m, [Vector2(0.80, 0.72), Vector2(1.12, 0.72), Vector2(1.36, 0.98), Vector2(1.40, 1.34), Vector2(0.52, 1.34), Vector2(0.55, 1.02)], 0.0, 3.86, sini, 0.025)
	for s: float in [-1.0, 1.0]:  # päädyn vahvike ja alustan kylki pyörälle
		Sato._pelti(m, [Vector2(0.78, 0.70), Vector2(1.14, 0.70), Vector2(1.385, 0.97), Vector2(1.425, 1.355), Vector2(0.495, 1.355), Vector2(0.525, 1.01)], s * 1.945, 0.030, sini, 0.025)
		Sato._pelti(m, [Vector2(0.56, 0.55), Vector2(1.34, 0.55), Vector2(1.40, 0.66), Vector2(1.34, 0.90), Vector2(0.60, 0.90), Vector2(0.50, 0.72)], s * 1.985, 0.050, sini, 0.03)
		m.sorvi(Vector3(s * 1.96, 0.40, 0.98), Vector3(s, 0, 0), [Vector2(0.045, 0), Vector2(0.045, 0.09), Vector2(0.030, 0.10), Vector2(0.030, 0.20)], teras, 14)
		Sato._palkki(m, Vector3(s * 1.985, 0.60, 0.98), Vector3(s * 1.985, 0.38, 0.98), Vector3(0.020, 0, 0), Vector3(0, 0, 0.055), sini)
		_tarra(m, "TOUKO", 0.080, Vector3(s * 1.9615, 1.18, 0.96), s)
		# Rivimerkitsin pystyssä: varsi ja kiekko.
		m.tanko(Vector3(s * 1.90, 0.66, 0.47), Vector3(s * 1.84, 1.78, 0.42), 0.017, sini, -1.0, 10)
		Sato._pala(m, Vector3(s * 1.90, 0.66, 0.53), Vector3(0.07, 0.10, 0.10), sini)
		m.sorvi(Vector3(s * 1.84, 1.78, 0.42), Vector3(s, 0.25, 0), [Vector2(0, 0), Vector2(0.02, 0), Vector2(0.03, 0.03), Vector2(0.15, 0.045), Vector2(0.152, 0.048), Vector2(0.03, 0.036), Vector2(0, 0.036)], _kiilto(), 24)
	# Kansi: loiva harja, saranat edessä, kahva takana.
	Sato._pelti(m, [Vector2(0.475, 1.345), Vector2(1.44, 1.345), Vector2(1.45, 1.375), Vector2(0.98, 1.435), Vector2(0.47, 1.375)], 0.0, 3.96, sini, 0.010)
	m.putki([Vector3(-1.60, 1.40, 1.36), Vector3(-1.58, 1.445, 1.39), Vector3(1.58, 1.445, 1.39), Vector3(1.60, 1.40, 1.36)], 0.013, sini, 8, 3)
	for x: float in [-1.5, 0.0, 1.5]:
		m.tanko(Vector3(x - 0.06, 1.365, 0.468), Vector3(x + 0.06, 1.365, 0.468), 0.012, teras, -1.0, 8)
	# Takaseinän tekstit (taitteen yläpuolella) ja säätövivut.
	var ny := Vector3(0, 0.36, 0.04).normalized()
	Pikku.tasoteksti(m, "TOUKO 400", 0.135, Vector3(-0.95, 1.19, 1.3855), Pikku._maali(TEKSTI, 0.4), Vector3.RIGHT, ny)
	Pikku.tasoteksti(m, "RIVIKYLVÖ", 0.060, Vector3(1.10, 1.10, 1.3755), Pikku._maali(Color(0.10, 0.62, 0.50), 0.4), Vector3.RIGHT, ny)
	for i in 16:
		var x := -1.80 + i * 0.24
		m.tanko(Vector3(x, 0.93, 1.30), Vector3(x + 0.012, 0.985, 1.415), 0.006, teras, -1.0, 6)
		m.sorvi(Vector3(x + 0.012, 0.98, 1.405), Vector3(0, 0.45, 0.9), [Vector2(0, 0), Vector2(0.013, 0.004), Vector2(0.013, 0.026), Vector2(0, 0.032)], musta, 8)
	# Oranssi suojapelti syöttökoteloiden päällä.
	Sato._pelti(m, [Vector2(1.18, 0.915), Vector2(1.30, 0.925), Vector2(1.46, 0.80), Vector2(1.47, 0.70), Vector2(1.455, 0.70), Vector2(1.44, 0.79), Vector2(1.295, 0.905), Vector2(1.18, 0.895)], 0.0, 3.84, orans, 0.004)
	for x: float in [-1.88, 0.0, 1.88]:
		m.sorvi(Vector3(x, 0.86, 1.395), Vector3(0, 0.6, 0.8), [Vector2(0.012, 0), Vector2(0.012, 0.012), Vector2(0, 0.012)], teras, 6)
	m.tanko(Vector3(-1.96, 0.70, 0.98), Vector3(1.96, 0.70, 0.98), 0.014, teras, -1.0, 8)  # syöttöakseli
	m.sorvi(Vector3(-1.99, 0.74, 0.70), Vector3.LEFT, [Vector2(0.11, 0), Vector2(0.12, 0.02), Vector2(0.12, 0.06), Vector2(0.10, 0.08), Vector2(0, 0.08)], musta, 20)  # variaattori
	# Vantaiden nostopalkit.
	for z: float in [0.86, 1.10]:
		Sato._palkki(m, Vector3(-1.94, 0.50, z - 0.22), Vector3(1.94, 0.50, z - 0.22), Vector3(0, 0.020, 0), Vector3(0, 0, 0.020), sini)
	# Jälkiharan palkki.
	Sato._palkki(m, Vector3(-1.90, 0.42, 1.78), Vector3(1.90, 0.42, 1.78), Vector3(0, 0.018, 0), Vector3(0, 0, 0.018), sini)
	for x: float in [-1.45, 0.0, 1.45]:
		Sato._palkki(m, Vector3(x, 0.61, 1.28), Vector3(x, 0.43, 1.78), Vector3(0.016, 0, 0), Vector3(0, 0.022, 0), sini)


## Kylvövannas (kiinnitys origossa nostopalkissa): vetovarsi, siementorvi haitariletkulla ja laahavannas. Kärki maan pinnassa.
static func _kylvovannas(m: Muoto) -> void:
	var musta := Sato._mustaa()
	Sato._palkki(m, Vector3(0, 0, 0), Vector3(0, -0.29, 0.34), Vector3(0.010, 0, 0), Vector3(0, 0.014, 0.010), musta)
	m.jousi(Vector3(0.018, 0.03, 0.03), Vector3(0.018, -0.17, 0.26), 0.016, 0.003, 14.0, Sato._teras())
	# Haitariletku ja torvi.
	var p := []
	for k in 13:
		p.append(Vector2(0.026 if k % 2 == 0 else 0.020, k * 0.0125))
	m.sorvi(Vector3(0, 0.235, 0.36), Vector3(0, -1, 0.06), p, Pikku._maali(Color(0.03, 0.03, 0.032), 0.7), 10, 80.0)
	m.sorvi(Vector3(0, 0.09, 0.367), Vector3(0, -0.36, 0.10), [Vector2(0.026, 0), Vector2(0.024, 0.03), Vector2(0.020, 0.36), Vector2(0, 0.36)], Pikku._metalli(Color(0.42, 0.43, 0.46), 0.35), 12)
	Sato._pelti(m, [Vector2(0.40, -0.25), Vector2(0.49, -0.27), Vector2(0.515, -0.42), Vector2(0.485, -0.485), Vector2(0.445, -0.505), Vector2(0.385, -0.44)], 0.0, 0.034, musta, 0.015)


## Jälkiharan piikki (origossa palkki).
static func _harapiikki(m: Muoto) -> void:
	m.jousi(Vector3(-0.022, 0, 0), Vector3(0.022, 0, 0), 0.026, 0.004, 3.0, Sato._teras())
	m.putki([Vector3(0.022, 0.024, 0), Vector3(0.022, -0.05, 0.06), Vector3(0.022, -0.26, 0.17), Vector3(0.022, -0.42, 0.30)], 0.004, Sato._teras(0.45), 5, 3)


static func kylvokone(root: Node3D) -> Dictionary:
	Pikku._osa(root, "tyokone_kylvo", _kylvo_runko)
	var vantaat: Array[Transform3D] = []
	for i in 32:
		vantaat.append(Transform3D(Basis(), Vector3(-1.86 + i * 0.12, 0.505, 0.64 if i % 2 == 0 else 0.88)))
	_monista(root, "Vantaat", "tyokone_kylvovannas", _kylvovannas, vantaat)
	var harat: Array[Transform3D] = []
	for i in 30:
		harat.append(Transform3D(Basis(), Vector3(-1.86 + i * 0.128, 0.42, 1.78)))
	_monista(root, "Jalkihara", "tyokone_harapiikki", _harapiikki, harat)
	var pyorat: Array[Node3D] = []
	for s: float in [-1.0, 1.0]:
		var w := V.wheel(root, Vector3(s * 2.14, 0.38, 0.98), 0.38, 0.19, 0, V.paint(Color(0.62, 0.05, 0.035)), 0.55)
		w.set_meta("sade", 0.38)
		pyorat.append(w)
	return {"wheels": pyorat, "tappi": Vector3(0, 1.10, 0.20)}


# --- Viljakärry ------------------------------------------------------------------------------------------------------------

static func _karryn_pyorat() -> Array:
	return [Vector3(-0.92, 0.42, 3.86), Vector3(0.92, 0.42, 3.86), Vector3(-0.92, 0.42, 4.74), Vector3(0.92, 0.42, 4.74)]


static func _karryn_runko(m: Muoto) -> void:
	var musta := Pikku._maali(Color(0.045, 0.045, 0.050), 0.45)
	var teras := Sato._teras()
	# V-aisa, vetosilmä ja rungon pitkittäispalkit (U-profiilin näköinen).
	m.sorvi(Vector3(0, 0.405, 0), Vector3.UP, [Vector2(0.026, 0), Vector2(0.052, 0), Vector2(0.056, 0.015), Vector2(0.052, 0.03), Vector2(0.026, 0.03), Vector2(0.026, 0)], teras, 20)
	Sato._palkki(m, Vector3(0, 0.42, 0.045), Vector3(0, 0.44, 0.30), Vector3(0.042, 0, 0), Vector3(0, 0.030, 0), musta)
	for s: float in [-1.0, 1.0]:
		Sato._palkki(m, Vector3(s * 0.035, 0.44, 0.24), Vector3(s * 0.42, 0.72, 1.50), Vector3(0.032, 0, 0), Vector3(0, 0.055, 0), musta)
		Sato._palkki(m, Vector3(s * 0.42, 0.72, 1.42), Vector3(s * 0.42, 0.78, 6.05), Vector3(0.034, 0, 0), Vector3(0, 0.060, 0), musta)
		for dy: float in [-0.052, 0.052]:
			Sato._palkki(m, Vector3(s * 0.462, 0.722 + dy, 1.50), Vector3(s * 0.462, 0.778 + dy, 6.05), Vector3(0.012, 0, 0), Vector3(0, 0.006, 0), musta)
		# Teli: keinupalkki, tappi ja akselit.
		Sato._pelti(m, [Vector2(3.76, 0.37), Vector2(4.84, 0.37), Vector2(4.84, 0.47), Vector2(4.42, 0.60), Vector2(4.18, 0.60), Vector2(3.76, 0.47)], s * 0.56, 0.075, musta, 0.03)
		m.tanko(Vector3(s * 0.40, 0.55, 4.30), Vector3(s * 0.62, 0.55, 4.30), 0.050, teras, -1.0, 14)
		Sato._palkki(m, Vector3(s * 0.45, 0.74, 4.30), Vector3(s * 0.45, 0.52, 4.30), Vector3(0.030, 0, 0), Vector3(0, 0, 0.12), musta)
		for z: float in [3.86, 4.74]:
			m.sorvi(Vector3(s * 0.60, 0.42, z), Vector3(s, 0, 0), [Vector2(0.034, 0), Vector2(0.034, 0.12), Vector2(0.065, 0.13), Vector2(0.065, 0.20), Vector2(0, 0.20)], teras, 14)
	for z: float in [1.50, 2.90, 5.55, 6.02]:
		var y := 0.72 + (z - 1.42) / 4.63 * 0.06
		Sato._palkki(m, Vector3(-0.42, y, z), Vector3(0.42, y, z), Vector3(0, 0.050, 0), Vector3(0, 0, 0.030), musta)
	Sato._palkki(m, Vector3(-0.42, 0.50, 3.20), Vector3(-0.10, 0.50, 3.20), Vector3(0, 0.040, 0), Vector3(0, 0, 0.040), musta)  # kippisylinterin kannatin
	Sato._palkki(m, Vector3(0.10, 0.50, 3.20), Vector3(0.42, 0.50, 3.20), Vector3(0, 0.040, 0), Vector3(0, 0, 0.040), musta)
	for s: float in [-1.0, 1.0]:
		Sato._palkki(m, Vector3(s * 0.42, 0.74, 3.20), Vector3(s * 0.42, 0.46, 3.20), Vector3(0.012, 0, 0), Vector3(0, 0, 0.060), musta)
	Sato._palkki(m, Vector3(-0.42, 0.53, 4.30), Vector3(0.42, 0.53, 4.30), Vector3(0, 0.045, 0), Vector3(0, 0, 0.045), musta)
	m.tanko(Vector3(-0.50, 0.90, 6.10), Vector3(0.50, 0.90, 6.10), 0.026, teras, -1.0, 14)  # kipin saranatappi
	for s: float in [-1.0, 1.0]:
		Sato._pelti(m, [Vector2(5.94, 0.80), Vector2(6.17, 0.80), Vector2(6.15, 0.92), Vector2(6.10, 0.945), Vector2(6.05, 0.92)], s * 0.44, 0.022, musta, 0.02)
	# Takavalopalkki, valot ja heijastimet, alleajosuoja.
	Sato._palkki(m, Vector3(-1.02, 0.60, 6.10), Vector3(1.02, 0.60, 6.10), Vector3(0, 0.050, 0), Vector3(0, 0, 0.020), musta)
	for s: float in [-1.0, 1.0]:
		Sato._palkki(m, Vector3(s * 0.42, 0.76, 6.04), Vector3(s * 0.42, 0.60, 6.09), Vector3(0.025, 0, 0), Vector3(0, 0, 0.02), musta)
		Sato._pala(m, Vector3(s * 0.84, 0.60, 6.130), Vector3(0.24, 0.10, 0.030), musta)
		Sato._pala(m, Vector3(s * 0.90, 0.60, 6.148), Vector3(0.10, 0.086, 0.012), Pikku._maali(Color(0.62, 0.02, 0.02), 0.15))
		Sato._pala(m, Vector3(s * 0.785, 0.60, 6.148), Vector3(0.09, 0.086, 0.012), Pikku._maali(Color(0.9, 0.42, 0.03), 0.15))
		m.kansi(PackedVector3Array([Vector3(s * 0.56 - 0.075, 0.555, 6.1212), Vector3(s * 0.56 + 0.075, 0.555, 6.1212), Vector3(s * 0.56, 0.685, 6.1212)]), Vector3.BACK, Pikku._maali(Color(0.72, 0.03, 0.02), 0.2))
	# Letkut aisaa pitkin.
	for k in 2:
		m.putki([Vector3(0.02 + k * 0.03, 0.62, -0.12), Vector3(0.03 + k * 0.03, 0.70, 0.10), Vector3(0.05 + k * 0.03, 0.54, 0.45), Vector3(0.24 + k * 0.03, 0.72, 1.20), Vector3(0.30, 0.80 + k * 0.03, 1.90)], 0.0085, Sato._mustaa(), 7, 6)
		m.tanko(Vector3(0.02 + k * 0.03, 0.62, -0.12), Vector3(0.018 + k * 0.03, 0.595, -0.19), 0.013, teras, -1.0, 10)


## Lokasuoja yhdelle puolelle (kaareva pelti telin yli) omana osanaan.
static func _lokasuojat(m: Muoto) -> void:
	for s: float in [-1.0, 1.0]:
		_laatta(m, [Vector3(s * 0.93, 0.50, 3.33), Vector3(s * 0.93, 0.74, 3.44), Vector3(s * 0.93, 0.868, 3.72), Vector3(s * 0.93, 0.870, 4.30), Vector3(s * 0.93, 0.868, 4.88), Vector3(s * 0.93, 0.74, 5.16), Vector3(s * 0.93, 0.50, 5.27)], 0.33, 0.006, Vector3.RIGHT, _puna())


## Kippilava: nivel takana alhaalla origossa, lava -Z:aan. Profiloidut laidat, pystytuet, yläreunan putki ja verkkokorotus.
static func _lava(m: Muoto) -> void:
	var puna := _puna()
	var sis := Pikku._maali(Color(0.50, 0.06, 0.045), 0.6)
	var L := LAVA_P
	Sato._pala(m, Vector3(0, 0.0, -L / 2.0), Vector3(2.10, 0.05, L), sis)
	for i in 6:  # pohjan poikkituet
		Sato._pala(m, Vector3(0, -0.050, -0.55 - i * 0.75), Vector3(1.90, 0.050, 0.06), puna)
	for s: float in [-1.0, 1.0]:
		# Laita: vaakasuorat taitteet, sama profiili sisältä.
		var prof := [[0.02, 1.050], [0.15, 1.050], [0.19, 1.078], [0.33, 1.078], [0.37, 1.050], [0.52, 1.050], [0.56, 1.078], [0.70, 1.078], [0.74, 1.050], [0.86, 1.050]]
		for u: Array in [[0.0, puna, s], [-0.010, sis, -s]]:
			var g := []
			for z: float in [-0.02, -L + 0.02]:
				var r := PackedVector3Array()
				for q: Array in prof:
					r.append(Vector3(s * (q[1] + u[0]), q[0], z))
				g.append(r)
			m.avoin(g, u[1], Vector3(u[2], 0, 0), 20.0)
		for i in range(1, 5):
			var z := -0.05 - i * (L - 0.10) / 5.0
			Sato._palkki(m, Vector3(s * 1.098, -0.02, z), Vector3(s * 1.098, 0.87, z), Vector3(0.036, 0, 0), Vector3(0, 0, 0.036), puna)
		Sato._palkki(m, Vector3(s * 1.068, 0.885, 0.0), Vector3(s * 1.068, 0.885, -L), Vector3(0.048, 0, 0), Vector3(0, 0.028, 0), puna)
		for z: float in [-1.40, -3.20]:  # tolppien väliin
			_tarra(m, "KARHU 6000", 0.090, Vector3(s * 1.0795, 0.26, z), s)
		for z: float in [-0.045, -L + 0.035]:  # kulmatolpat sulkevat laidan taitteet
			Sato._pala(m, Vector3(s * 1.079, 0.43, z), Vector3(0.082, 0.90, 0.090), puna)
		for i in 3:  # sivuheijastimet
			m.sorvi(Vector3(s * 1.079, 0.625, -0.50 - i * 1.80), Vector3(s, 0, 0), [Vector2(0.032, 0), Vector2(0.030, 0.006), Vector2(0, 0.007)], Pikku._maali(Color(0.92, 0.45, 0.03), 0.2), 14)
	# Etuseinä taitteineen, tikkaat.
	Sato._pala(m, Vector3(0, 0.44, -L + 0.01), Vector3(2.10, 0.86, 0.022), puna)
	for x: float in [-0.95, -0.35, 0.35, 0.95]:
		Sato._palkki(m, Vector3(x, 0.0, -L - 0.022), Vector3(x, 0.88, -L - 0.022), Vector3(0.030, 0, 0), Vector3(0, 0, 0.022), puna)
	Sato._palkki(m, Vector3(-1.11, 0.885, -L), Vector3(1.11, 0.885, -L), Vector3(0, 0.028, 0), Vector3(0, 0, 0.035), puna)
	for x: float in [0.50, 0.80]:
		m.tanko(Vector3(x, -0.02, -L - 0.10), Vector3(x, 0.90, -L - 0.10), 0.012, Sato._teras(), -1.0, 8)
	for y: float in [0.08, 0.34, 0.60, 0.86]:
		m.tanko(Vector3(0.50, y, -L - 0.10), Vector3(0.80, y, -L - 0.10), 0.011, Sato._teras(), -1.0, 8)
	for y: float in [0.05, 0.80]:
		for x: float in [0.50, 0.80]:
			m.tanko(Vector3(x, y, -L - 0.02), Vector3(x, y, -L - 0.10), 0.009, Sato._teras(), -1.0, 6)
	# Luukun yläsaranat.
	for s: float in [-1.0, 1.0]:
		Sato._pelti(m, [Vector2(-0.10, 0.86), Vector2(0.045, 0.86), Vector2(0.045, 0.94), Vector2(-0.04, 0.95), Vector2(-0.10, 0.91)], s * 1.075, 0.018, puna, 0.02)


## Takaluukku: sarana ylhäällä origossa (y = 0,90 lavan kehyksessä).
static func _luukku(m: Muoto) -> void:
	var puna := _puna()
	m.tanko(Vector3(-1.06, 0.0, 0.0), Vector3(1.06, 0.0, 0.0), 0.016, Sato._teras(), -1.0, 10)
	Sato._pala(m, Vector3(0, -0.455, 0.018), Vector3(2.13, 0.87, 0.024), puna)
	for x: float in [-1.02, -0.52, 0.0, 0.52, 1.02]:
		Sato._palkki(m, Vector3(x, -0.88, 0.046), Vector3(x, -0.01, 0.046), Vector3(0.028, 0, 0), Vector3(0, 0, 0.018), puna)
	for y: float in [-0.86, -0.045]:
		Sato._palkki(m, Vector3(-1.05, y, 0.046), Vector3(1.05, y, 0.046), Vector3(0, 0.026, 0), Vector3(0, 0, 0.020), puna)
	# Jyväluukku keskellä: kehys, liukulevy ja vipu.
	Sato._pala(m, Vector3(0.26, -0.70, 0.040), Vector3(0.36, 0.26, 0.022), Sato._mustaa())
	Sato._pala(m, Vector3(0.26, -0.69, 0.054), Vector3(0.29, 0.21, 0.010), Sato._teras())
	Sato._palkki(m, Vector3(0.26, -0.60, 0.062), Vector3(0.40, -0.38, 0.070), Vector3(0.012, 0.008, 0), Vector3(0, 0, 0.005), Sato._teras())
	for s: float in [-1.0, 1.0]:
		Karhotin._kilpi(m, Vector3(s * 0.77, -0.45, 0.034), 0.26, 0.42, s)
		m.tanko(Vector3(s * 1.075, -0.80, 0.02), Vector3(s * 1.075, -0.80, 0.09), 0.012, Sato._teras(), -1.0, 8)  # lukkotappi


static func _tuki(m: Muoto) -> void:
	Sato._palkki(m, Vector3(0, 0.014, 0.62), Vector3(0, 0.66, 0.62), Vector3(0.030, 0, 0), Vector3(0, 0, 0.030), Sato._teras(0.5))
	Sato._pala(m, Vector3(0, 0.008, 0.62), Vector3(0.20, 0.016, 0.20), Sato._teras(0.5))


static func _tukiholkki(m: Muoto) -> void:
	Sato._palkki(m, Vector3(0, 0.45, 0.62), Vector3(0, 0.70, 0.62), Vector3(0.038, 0, 0), Vector3(0, 0, 0.038), Sato._mustaa())
	Sato._palkki(m, Vector3(-0.15, 0.555, 0.62), Vector3(0.15, 0.555, 0.62), Vector3(0, 0.035, 0), Vector3(0, 0, 0.012), Sato._mustaa())
	m.putki([Vector3(0.038, 0.66, 0.62), Vector3(0.09, 0.66, 0.62), Vector3(0.09, 0.74, 0.62)], 0.009, Sato._teras(), 6, 3)


static func perakarry(root: Node3D) -> Dictionary:
	Pikku._osa(root, "tyokone_karry_runko", _karryn_runko)
	Pikku._osa(root, "tyokone_lokasuojat", _lokasuojat)
	Pikku._osa(root, "tyokone_karry_holkki", func(m: Muoto) -> void: _tukiholkki(m))
	var bed := Node3D.new()
	bed.name = "Lava"
	bed.position = Vector3(0, 0.9, 6.1)
	root.add_child(bed)
	Pikku._osa(bed, "tyokone_lava", _lava)
	var gate := Node3D.new()
	gate.name = "Luukku"
	gate.position = Vector3(0, 0.9, 0.0)
	bed.add_child(gate)
	Pikku._osa(gate, "tyokone_luukku", _luukku)
	# Vilja: suora osa ja kumpu, joiden korkeus seuraa kuormaa (kaisua.gd).
	var vilja := V._mat("kaisua/vilja", Color(0.80, 0.62, 0.27), 0.0, 0.95)
	var heap := MeshInstance3D.new()
	heap.mesh = B.boxm(Vector3(2.05, 1.0, LAVA_P - 0.06))
	heap.material_override = vilja
	heap.position = Vector3(0, 0.03, -LAVA_P / 2.0)
	heap.scale = Vector3(1, 0.01, 1)
	heap.visible = false  # tyhjä lava näyttää pohjapellin
	bed.add_child(heap)
	var mound := MeshInstance3D.new()
	mound.mesh = _kumpu()
	mound.material_override = vilja
	mound.position = Vector3(0, 0.03, -LAVA_P / 2.0)
	mound.scale = Vector3(0.9, 0.01, 2.0)
	mound.visible = false
	bed.add_child(mound)
	var pyorat: Array[Node3D] = []
	for p: Vector3 in _karryn_pyorat():
		var w := V.wheel(root, p, 0.42, 0.29, 16, V.paint(Color(0.82, 0.80, 0.76)), 0.6)
		w.set_meta("sade", 0.42)
		pyorat.append(w)
	var tuki := Node3D.new()
	tuki.name = "Seisontatuki"
	root.add_child(tuki)
	Pikku._osa(tuki, "tyokone_karry_tuki", _tuki)
	var sylinteri_: Array[Node3D] = []
	for k in 5:
		var n := Node3D.new()
		n.name = "Kippisylinteri%d" % k
		root.add_child(n)
		Pikku._osa(n, "tyokone_kippi%d" % k, func(m: Muoto) -> void: _kippiputki(m, k))
		sylinteri_.append(n)
	var parts := {"bed": bed, "gate": gate, "heap": heap, "mound": mound, "wheels": pyorat, "tuki": tuki, "kippi": sylinteri_}
	kippi(parts)
	return parts


const KIPPI_RUNKO := Vector3(0, 0.50, 3.20)  # sylinterin alapää rungon poikkipalkissa
const KIPPI_LAVA := Vector3(0, -0.07, -2.40)  # yläpää lavan pohjassa (lavan kehys)
const KIPPI_P := 0.55  # yhden putken pituus


static func _kippiputki(m: Muoto, k: int) -> void:
	var r: float = [0.078, 0.066, 0.054, 0.043, 0.032][k]
	m.tanko(Vector3.ZERO, Vector3(0, 0, -KIPPI_P), r, Sato._mustaa() if k == 0 else Pikku._metalli(Color(0.80, 0.81, 0.83), 0.10), -1.0, 18)
	if k < 4:
		m.tanko(Vector3(0, 0, -KIPPI_P + 0.025), Vector3(0, 0, -KIPPI_P - 0.004), r + 0.005, Sato._mustaa(), -1.0, 18)
	if k in [0, 4]:  # tappi rungossa ja lavassa
		var z := 0.0 if k == 0 else -KIPPI_P
		m.tanko(Vector3(-0.14, 0, z), Vector3(0.14, 0, z), 0.022, Sato._teras(), -1.0, 12)


## Kippisylinterin viisi sisäkkäistä putkea rungon ja lavan välissä lavan kulman mukaan.
static func kippi(parts: Dictionary) -> void:
	var a := KIPPI_RUNKO
	var b: Vector3 = (parts.bed as Node3D).transform * KIPPI_LAVA
	var d := a.distance_to(b)
	for k in 5:
		var n: Node3D = parts.kippi[k]
		n.transform = Transform3D(Basis.looking_at(b - a, Vector3.FORWARD), a.lerp(b, maxf(0.0, d - KIPPI_P) * k / 4.0 / d))


## Viljakasan kumpu: korkeus 1 keskellä ja 0 lavan reunoilla, puolikkaat 1,13 x 1,13 (skaalattuna lavan kokoiseksi).
static func _kumpu() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n := 16
	var p := func(i: int, k: int) -> Vector3:
		var u := i * 2.0 / n - 1.0
		var v := k * 2.0 / n - 1.0
		return Vector3(u * 1.135, (1.0 - pow(absf(u), 1.7)) * (1.0 - pow(absf(v), 2.6)) * (1.0 + 0.05 * sin(i * 2.1 + k * 1.3)), v * 1.13)
	for i in n:
		for k in n:
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.add_vertex(p.call(i + q[0], k + q[1]))
	st.generate_normals()
	return st.commit()


## Verkot valmiiksi pienissä erissä tilan rakennusvaiheessa (kaisua.gd), kuten satokoneet.gd esivaiheet().
static func esivaiheet() -> Array[Callable]:
	var v: Array[Callable] = []
	for q: Array in [[["tyokone_niitto_runko", _niitto_runko]], [["tyokone_niitto_palkki", _niitto_palkki], ["tyokone_lautanen", _lautanen]], [["tyokone_aura", _aura_runko]],
			[["tyokone_aes", _aes_runko], ["tyokone_piikki", _piikki], ["tyokone_sormi", _sormi]], [["tyokone_kylvo", _kylvo_runko]], [["tyokone_kylvovannas", _kylvovannas], ["tyokone_harapiikki", _harapiikki]],
			[["tyokone_karry_runko", _karryn_runko], ["tyokone_lokasuojat", _lokasuojat]], [["tyokone_lava", _lava], ["tyokone_luukku", _luukku]]]:
		v.append(func() -> void:
			var n := Node3D.new()
			for o: Array in q:
				Pikku._osa(n, o[0], o[1])
			n.free())
	return v
