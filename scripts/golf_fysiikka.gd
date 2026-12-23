extends RefCounted
## Golfpallon rata (golf_game.gd): koko lyönti lasketaan kerralla valmiiksi (lento, pomput, vierintä, este) ja peli toistaa sen.
## Sama laskenta kaikille pelaajille: tekoäly etsii voiman ja suunnan kokeilemalla samaa funktiota, joten puut, rinteet,
## tuuli ja vesi vaikuttavat siihen kuten pelaajaan. Laskenta on toistettava: puun oksan osumat arvotaan paikasta, ei satunnaisesti.
## Koordinaatit ovat radan solmun (golf_rata.gd) kehyksessä, y ylös, metrit ja sekunnit.

const DT := 1.0 / 60.0  # ratapisteiden väli
const OSAT := 2  # askelta ratapisteiden välissä
const G := 9.81
const R := 0.0214
const VASTUS := 0.0052  # ilmanvastus / massa (Cd 0,27)
const NOSTE := 0.0030  # kierteen nostovoima / massa
const KUPPI_R := 0.10  # pallo putoaa, kun keskipiste on näin lähellä kupin keskustaa (kahvipurkki, säde 6 cm + reunan murtuma)
const KUPPI_V := 2.3  # tätä kovempaa vierivä pallo hyppää kupin yli
const KESTO_MAX := 26.0

## Mailat: suurin lähtönopeus (m/s), lähtökulma (°), kierre (nosteen kerroin) ja vapaa kantama tasaisella (m, mitattu testissä
## tools/testit/golf_fysiikka.gd). Putti vierii.
const MAILAT := {
	"rauta": {"nimi": "7-rauta", "v": 42.0, "kulma": 25.0, "kierre": 1.0, "leveys": 1.0},
	"wedge": {"nimi": "Wedge", "v": 28.5, "kulma": 43.0, "kierre": 1.25, "leveys": 0.8},
	"putti": {"nimi": "Putteri", "v": 7.6, "kulma": 0.0, "kierre": 0.0, "leveys": 0.35},
}
## Pinnat: kimmoisuus, pompun vauhdista jäävä osuus, vierintävastus (g:n kerroin) ja lyönnin voima pinnalta.
const PINNAT := {
	"tii": [0.38, 0.62, 0.16, 1.0], "vayla": [0.36, 0.60, 0.17, 1.0], "griini": [0.26, 0.52, 0.085, 1.0],
	"raffi": [0.20, 0.38, 0.55, 0.86], "metsa": [0.16, 0.30, 0.75, 0.72], "sora": [0.42, 0.55, 0.40, 0.8],
	"asfaltti": [0.66, 0.80, 0.045, 0.95], "nurmikko": [0.28, 0.50, 0.26, 0.94],
}


## Lähtönopeus: maila, voima 0..1, suunta (vaaka, yksikkö), osuman virhe -1..1 (vasen/aikainen .. oikea/myöhäinen) ja pinta.
## Palauttaa [nopeus, kierteen akseli].
static func lahto(maila: String, voima: float, suunta: Vector3, virhe := 0.0, pinta := "vayla") -> Array:
	var m: Dictionary = MAILAT[maila]
	var teho: float = PINNAT.get(pinta, PINNAT.vayla)[3] if maila != "putti" else 1.0
	var v: float = m.v * sqrt(clampf(voima, 0.0, 1.15)) * lerpf(1.0, 0.86, absf(virhe)) * sqrt(teho)
	if maila == "putti":
		v = m.v * clampf(voima, 0.0, 1.15)  # vierintämatka kasvaa nopeuden neliössä: hallinta lyhyillä puteilla
		v *= lerpf(1.0, 0.94, absf(virhe))
	var kulma := deg_to_rad(m.kulma) * lerpf(1.0, 0.72, absf(virhe) * float(maila != "putti"))
	var s := suunta.rotated(Vector3.UP, -deg_to_rad(virhe * (6.5 if maila != "putti" else 2.4)))
	var oikea := s.cross(Vector3.UP).normalized()
	var akseli := (oikea - Vector3.UP * virhe * 0.55).normalized() * float(m.kierre)  # sivukierre: virhe oikealle kaartaa oikealle
	return [s * cos(kulma) * v + Vector3.UP * sin(kulma) * v, akseli]


## Laskee radan. rata: maa(x, z) -> y, pinta(x, z) -> nimi, vesi(x, z) -> pinnan y tai -INF, kuppi: Vector3, rungot (ruudukko),
## este(a, b) -> {} tai {position, normal} (rakennukset). tuuli = vaakanopeus m/s.
## Palauttaa {polku, tapahtumat: [[indeksi, laji, paikka, nopeus]], loppu, tila: "maa" | "reika" | "vesi" | "ulkona", kuiva}.
static func laske(rata: Object, alku: Vector3, v0: Vector3, akseli: Vector3, tuuli := Vector3.ZERO, tarkka := true) -> Dictionary:
	var polku := PackedVector3Array([alku])
	var tap: Array = []
	var p := alku
	var v := v0
	var ilmassa := v.y > 0.3
	var kuiva := alku  # viimeisin paikka kuivalla maalla (vesiesteen pudotus)
	var dt := DT / OSAT
	var t := 0.0
	var kierre := 1.0
	var pomppuja := 0
	var kuppi: Vector3 = rata.kuppi
	var jumi := 0
	while t < KESTO_MAX:
		for osa in OSAT:
			var q := p
			if ilmassa:
				var suhde := v - tuuli * clampf((p.y - rata.maa(p.x, p.z)) / 6.0, 0.25, 1.0)
				var l := suhde.length()
				var a := Vector3(0, -G, 0) - suhde * (VASTUS * l) + akseli.cross(suhde) * (NOSTE * l * kierre)
				v += a * dt
				p += v * dt
				kierre *= 1.0 - 0.05 * dt
			else:
				# Vierintä pintaa pitkin: rinne vetää, pinta jarruttaa.
				var g := _kaltevuus(rata, p)
				var mu: float = PINNAT[rata.pinta(p.x, p.z)][2]
				var hv := Vector3(v.x, 0, v.z)
				var nop := hv.length()
				var veto := Vector3(-g.x, 0, -g.y) * G * 0.72
				if nop < 0.09 and veto.length() < mu * G * 1.15:
					return _loppu(polku, tap, p, "maa", kuiva)
				hv += veto * dt
				var jarru := mu * G * 0.72 * dt
				var l2 := hv.length()
				hv = hv * (maxf(l2 - jarru, 0.0) / l2) if l2 > 0.0001 else Vector3.ZERO
				if hv.length() < 0.002:
					jumi += 1
					if jumi > 6:
						return _loppu(polku, tap, p, "maa", kuiva)
				else:
					jumi = 0
				v = hv
				p += hv * dt
				p.y = rata.maa(p.x, p.z) + R
				var dk := Vector2(p.x - kuppi.x, p.z - kuppi.z).length()
				if dk < KUPPI_R:
					if hv.length() < KUPPI_V:
						polku.append(p)
						polku.append(Vector3(kuppi.x, kuppi.y - 0.02, kuppi.z))
						polku.append(Vector3(kuppi.x, kuppi.y - 0.075, kuppi.z))
						tap.append([polku.size() - 2, "reika", kuppi, hv.length()])
						return _loppu(polku, tap, polku[-1], "reika", kuiva)
					if tap.is_empty() or tap[-1][1] != "reuna" or polku.size() - int(tap[-1][0]) > 10:
						tap.append([polku.size(), "reuna", p, hv.length()])  # reunan yli: vauhti hidastuu, suunta muuttuu vähän
						v = (hv * 0.72).rotated(Vector3.UP, 0.25 * signf((p - kuppi).cross(hv).y))
						v.y = 0.0
			var e := _puu(rata, q, p, v) if tarkka else {}
			if not e.is_empty():
				tap.append([polku.size(), e.laji, p, v.length()])
				v = e.v
				p = e.p
				kierre *= 0.3
				ilmassa = ilmassa or v.y > 0.2
			if tarkka and rata.has_method("este"):
				var s: Dictionary = rata.este(q, p)
				if not s.is_empty():
					var n: Vector3 = s.normal
					var vn := v.dot(n)
					if vn < 0.0:
						tap.append([polku.size(), "seina", s.position, v.length(), s.get("mika", "")])
						v = (v - n * vn * 1.45) * 0.62
						p = s.position + n * 0.05
						kierre = 0.0
			var vy: float = rata.vesi(p.x, p.z)
			if vy > -1000.0 and p.y < vy + 0.02:
				polku.append(Vector3(p.x, vy, p.z))
				polku.append(Vector3(p.x, vy - 0.5, p.z))
				tap.append([polku.size() - 2, "vesi", Vector3(p.x, vy, p.z), v.length()])
				return _loppu(polku, tap, p, "vesi", kuiva)
			var m: float = rata.maa(p.x, p.z) + R
			if ilmassa and p.y <= m:
				p.y = m
				var pn: String = rata.pinta(p.x, p.z)
				var pi: Array = PINNAT[pn]
				var g2 := _kaltevuus(rata, p)
				var nn := Vector3(-g2.x, 1.0, -g2.y).normalized()
				var vn2 := v.dot(nn)
				if vn2 < 0.0:
					var tang := v - nn * vn2
					# Alakierre syö etenemistä ensimmäisessä pompussa, wedge pysähtyy griinille.
					var jaa: float = pi[1] * (1.0 - 0.30 * minf(akseli.length(), 1.3) * kierre * float(pomppuja == 0))
					var kim: float = pi[0] * clampf(1.15 - absf(vn2) * 0.012, 0.6, 1.1)
					v = tang * jaa - nn * vn2 * kim
					if absf(vn2) > 0.7:
						tap.append([polku.size(), "maa", p, absf(vn2), pn])
					pomppuja += 1
					kierre *= 0.35
					if v.dot(nn) < 0.55:
						ilmassa = false
						v.y = 0.0
			if vy <= -1000.0 and rata.maa(p.x, p.z) + 1.5 > p.y:
				kuiva = p
		t += DT
		polku.append(p)
		if absf(p.x - alku.x) > 400.0 or absf(p.z - alku.z) > 400.0:
			return _loppu(polku, tap, p, "ulkona", kuiva)
	return _loppu(polku, tap, p, "maa", kuiva)


static func _loppu(polku: PackedVector3Array, tap: Array, p: Vector3, tila: String, kuiva: Vector3) -> Dictionary:
	return {"polku": polku, "tapahtumat": tap, "loppu": p, "tila": tila, "kuiva": kuiva}


## Maan kaltevuus (dy/dx, dy/dz) 0,5 m:n välein: maastoverkon taitteet eivät heilauta palloa.
static func _kaltevuus(rata: Object, p: Vector3) -> Vector2:
	const D := 0.5
	return Vector2(rata.maa(p.x + D, p.z) - rata.maa(p.x - D, p.z), rata.maa(p.x, p.z + D) - rata.maa(p.x, p.z - D)) / (2.0 * D)


static func _hajautus(x: float, y: float, z: float) -> float:
	return fposmod(sin(floorf(x * 3.0) * 12.9898 + floorf(y * 3.0) * 78.233 + floorf(z * 3.0) * 37.719) * 43758.5453, 1.0)


## Puut: runko pysäyttää ja kimmottaa, latvuksen oksat hidastavat (joka metrillä 14 % mahdollisuus osua oksaan).
static func _puu(rata: Object, a: Vector3, b: Vector3, v: Vector3) -> Dictionary:
	var ruudut: Dictionary = rata.puuruudut
	if ruudut.is_empty():
		return {}
	var lista: Variant = ruudut.get(Vector2i(floori(b.x / 4.0), floori(b.z / 4.0)))
	if lista == null:
		return {}
	for t: Vector4 in lista:
		var dy := b.y - t.y
		if dy > t.w or dy < 0.0:
			continue
		var d := Vector2(b.x - t.x, b.z - t.z)
		var l := d.length()
		var rr := 0.10 + t.w * 0.006
		if l < rr + R and dy < t.w * 0.85:
			var n := Vector3(d.x, 0, d.y).normalized() if l > 0.001 else -v.normalized()
			var vn := v.dot(n)
			if vn < 0.0:
				var k := (_hajautus(b.x, b.y, b.z) - 0.5) * 0.9
				var uusi := (v - n * vn * 1.5) * 0.45
				return {"laji": "runko", "v": uusi.rotated(Vector3.UP, k), "p": Vector3(t.x, b.y, t.z) + n * (rr + R + 0.02)}
		elif dy > t.w * 0.22 and l < minf(t.w * 0.11, 1.9) * (1.15 - dy / t.w):
			if _hajautus(b.x, b.y, b.z) < 0.14 * a.distance_to(b) * 3.0:
				return {"laji": "oksa", "v": v * 0.5 + Vector3(0, -0.6, 0), "p": b}
	return {}


## Matkat tasaisella ilman tuulta: [voima 0.1, 0.2, ... 1.0] -> pysähtymismatka (m). Kerran mailaa ja pintaa kohden.
static var _matkat := {}


class Tasainen:
	extends RefCounted
	var kuppi := Vector3(0, 0, 9999)
	var puuruudut := {}
	var laji := "vayla"

	func maa(_x: float, _z: float) -> float:
		return 0.0

	func vesi(_x: float, _z: float) -> float:
		return -INF

	func pinta(_x: float, _z: float) -> String:
		return laji


static func matkat(maila: String, pinta := "vayla", lasku := "") -> PackedFloat32Array:
	var k := maila + pinta + lasku
	if not _matkat.has(k):
		var r := Tasainen.new()
		r.laji = lasku if lasku != "" else ("griini" if maila == "putti" else "vayla")
		var out := PackedFloat32Array([0.0])
		for i in 10:
			var l := lahto(maila, (i + 1) * 0.1, Vector3(0, 0, 1), 0.0, pinta)
			out.append(laske(r, Vector3(0, R, 0), l[0], l[1], Vector3.ZERO, false).loppu.z)
		_matkat[k] = out
	return _matkat[k]


## Matka voimalla 0..1 ja kääntäen voima matkalle (rajataan 0,02..1).
static func matka(maila: String, voima: float, pinta := "vayla") -> float:
	var m := matkat(maila, pinta)
	var x := clampf(voima, 0.0, 1.0) * 10.0
	var i := mini(int(x), 9)
	return lerpf(m[i], m[i + 1], x - i)


static func voima(maila: String, d: float, pinta := "vayla") -> float:
	var m := matkat(maila, pinta)
	for i in 10:
		if m[i + 1] >= d:
			return clampf((i + (d - m[i]) / maxf(m[i + 1] - m[i], 0.001)) * 0.1, 0.02, 1.0)
	return 1.0
