extends RefCounted
## Tervakalvo savusaunan itäseinällä (terva_game.gd, mokki.gd): paksuus ruudukossa seinän tasolla, harjan jälki, valumat ja peitto.
## Seinän taso: x = seinän suunta (0 = keskellä), y = korkeus saunan lattian tasosta. Paksuus 0 = paljas puu, 1 = kunnon kalvo,
## yli PAKSU valuu. Kuva seinälle: tekstuuri (R = paksuus / 2) hirsi.gdshaderin karttana.

const N := Vector2i(350, 255)  # ruutu 8 mm
const KOKO := Vector2(2.8, 2.04)
const ALKU := Vector2(-1.4, -0.02)
const RUUTU := 0.008
const ALUE := Rect2(-1.36, 0.0, 2.72, 1.97)  # tervattava osa: nurkkien ristikkäiset hirret on jo tervattu
const PEITTAA := 0.45  # näin paksu kalvo lasketaan tervatuksi
const KALVO := 1.15  # liikkuvan täyden harjan jälki
const PAKSU := 1.5  # tätä paksumpi lähtee valumaan
const HARJA := Vector2(0.028, 0.08)  # harjan puolikkaat: vedon suunta (hirttä pitkin) ja leveys (pystyssä)
const HARJAN_REUNA := 0.012  # karvat levenevät reunan yli
const VETO := 0.2  # hitaampi harja (m/s) jättää paksun kerroksen
const TARTTUU := 25.0  # kalvon syntynopeus liikkuvan harjan alla (1/s)
const SEISOO := 2.1  # ja paikallaan seisovan
const KUORMA := 9500.0  # täydessä harjassa tervaa (ruutua täyttä kalvoa): noin 3 m vetoa
const VALUMIA := 7

var paksuus := PackedFloat32Array()
var tekstuuri: ImageTexture
var valumat: Array[Dictionary] = []  # {"x", "y0" (alku), "y" (kärki), "v" (m/s), "maara" (m jäljellä)}
var _tavut := PackedByteArray()
var _kuva: Image
var _alue := Rect2i()
var _hyvia := 0
var _muuttui := true
var _karvat := PackedFloat32Array()  # harjan karvatuppojen erot: vetoihin jää juovia


func _init() -> void:
	paksuus.resize(N.x * N.y)
	_tavut.resize(N.x * N.y)
	var a := _solu(ALUE.position)
	_alue = Rect2i(a, _solu(ALUE.end) - a)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in 64:
		_karvat.append(rng.randf_range(0.72, 1.12))
	_kuva = Image.create_from_data(N.x, N.y, false, Image.FORMAT_R8, _tavut)
	tekstuuri = ImageTexture.create_from_image(_kuva)


static func _solu(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int((p.x - ALKU.x) / RUUTU), 0, N.x - 1), clampi(int((p.y - ALKU.y) / RUUTU), 0, N.y - 1))


## Kohta tekstuurissa (0..1) seinän tason pisteelle.
static func uv(p: Vector2) -> Vector2:
	return (p - ALKU) / KOKO


func lue(p: Vector2) -> float:
	var s := _solu(p)
	return paksuus[s.y * N.x + s.x]


func _aseta(ix: int, iy: int, v: float) -> void:
	var i := iy * N.x + ix
	var ennen := paksuus[i]
	paksuus[i] = v
	_tavut[i] = clampi(int(v * 127.5), 0, 255)
	if (ennen >= PEITTAA) != (v >= PEITTAA) and _alue.has_point(Vector2i(ix, iy)):
		_hyvia += 1 if v >= PEITTAA else -1
	_muuttui = true


## Tervattu osuus alueesta (0..1).
func peitto() -> float:
	return float(_hyvia) / float(_alue.get_area())


## Harja kohdassa p vauhdilla nopeus (m/s), kuorma 0..1, ajan dt. Palauttaa {"kuorma": kuorman muutos, "paksu": paksuimman kohdan
## paikka tai INF}. Liikkuva harja tasoittaa liian paksun kohdan ja imee ylimääräisen tervan itseensä: niin valuma pyyhitään auki.
func sivele(p: Vector2, nopeus: float, kuorma: float, dt: float) -> Dictionary:
	var g := smoothstep(0.0, 0.35, kuorma)
	var liike := smoothstep(VETO * 0.6, VETO * 1.4, nopeus)
	var raja := lerpf(2.0, KALVO, liike) * g
	var k := lerpf(SEISOO, TARTTUU, liike)
	var a := _solu(p - HARJA - Vector2(0, HARJAN_REUNA))
	var b := _solu(p + HARJA + Vector2(0, HARJAN_REUNA))
	var summa := 0.0
	var paksuin := PAKSU
	var paikka := Vector2.INF
	for iy in range(a.y, b.y + 1):
		var y := ALKU.y + (iy + 0.5) * RUUTU
		if y < ALUE.position.y or y > ALUE.end.y:
			continue
		var w := 1.0 - smoothstep(HARJA.y - HARJAN_REUNA, HARJA.y + HARJAN_REUNA, absf(y - p.y))
		if w <= 0.01:
			continue
		w *= _karvat[posmod(iy - a.y, _karvat.size())]
		var osa := 1.0 - exp(-k * w * dt)
		var tasaa := (1.0 - exp(-22.0 * w * dt)) * liike
		for ix in range(a.x, b.x + 1):
			var i := iy * N.x + ix
			var f := paksuus[i]
			var uusi := f
			if f < raja:
				uusi = f + (raja - f) * osa
			elif f > KALVO:
				uusi = f + (KALVO - f) * tasaa
			if absf(uusi - f) > 0.0005:
				summa += uusi - f
				_aseta(ix, iy, uusi)
			if uusi > paksuin:
				paksuin = uusi
				paikka = Vector2(ALKU.x + (ix + 0.5) * RUUTU, y)
	return {"kuorma": -summa / KUORMA, "paksu": paikka}


## Tervaläiskä (roiske tai valuman alku): pyöreä paksu kohta.
func laiska(p: Vector2, sade: float, maara: float) -> void:
	var a := _solu(p - Vector2.ONE * sade)
	var b := _solu(p + Vector2.ONE * sade)
	for iy in range(a.y, b.y + 1):
		for ix in range(a.x, b.x + 1):
			var q := ALKU + (Vector2(ix, iy) + Vector2.ONE * 0.5) * RUUTU
			if not ALUE.has_point(q):
				continue
			var w := 1.0 - smoothstep(sade * 0.55, sade * 1.05, q.distance_to(p))
			if w > 0.05:
				_aseta(ix, iy, maxf(paksuus[iy * N.x + ix], maara * w))


## Uusi valuma kohdasta p, ellei vieressä jo valu. maara = kuinka pitkälle se ehtii (m).
func valuma(p: Vector2, maara: float) -> bool:
	if valumat.size() >= VALUMIA:
		return false
	for v: Dictionary in valumat:
		if absf(v.x - p.x) < 0.07 and p.y < v.y0 + 0.1 and p.y > v.y - 0.1:
			return false
	valumat.append({"x": p.x, "y0": p.y, "y": p.y, "v": 0.02, "maara": maara})
	laiska(p, 0.016, 1.75)
	return true


## Valumat alaspäin: kärki hidastuu, kun terva loppuu. Pois pyyhityt (harja on tasoittanut jäljen) poistuvat listasta.
## Palauttaa pyyhittyjen määrän.
func valuta(delta: float) -> int:
	var pois := 0
	for i in range(valumat.size() - 1, -1, -1):
		var v: Dictionary = valumat[i]
		if v.maara > 0.0:
			v.v = move_toward(v.v, clampf(v.maara * 0.45, 0.004, 0.06), delta * 0.08)
			var askel: float = minf(v.v * delta, v.maara)
			v.maara -= askel
			v.y -= askel
			if v.y < ALUE.position.y:
				v.y = ALUE.position.y
				v.maara = 0.0
			_jalki(v)
		if _tasoitettu(v):
			valumat.remove_at(i)
			pois += 1
	return pois


func _jalki(v: Dictionary) -> void:
	var s := _solu(Vector2(v.x, v.y))
	for dx in range(-1, 2):
		var ix := s.x + dx
		if ix < 0 or ix >= N.x:
			continue
		var f := 1.9 if dx == 0 else 1.3
		for dy in 2:  # kärjessä pullistuma
			var iy := mini(s.y + dy, N.y - 1)
			if paksuus[iy * N.x + ix] < f:
				_aseta(ix, iy, f)


func _tasoitettu(v: Dictionary) -> bool:
	var ylhaalla: float = v.y0
	var n := maxi(3, ceili((ylhaalla - v.y) / 0.02))
	var paksuja := 0
	for k in n:
		if lue(Vector2(v.x, lerpf(v.y, ylhaalla, (k + 0.5) / n))) > 1.35:
			paksuja += 1
	return paksuja <= n * 0.25


## Loput paljaat ja epätasaiset kohdat umpeen, kun työ on valmis (osuus 0..1 tässä ruudussa).
func viimeistele(osuus: float) -> void:
	for iy in range(_alue.position.y, _alue.end.y + 1):
		for ix in range(_alue.position.x, _alue.end.x + 1):
			var f := paksuus[iy * N.x + ix]
			if f < 0.9:
				_aseta(ix, iy, lerpf(f, 1.0, osuus))


## Kuva seinälle, jos jokin muuttui.
func paivita() -> void:
	if not _muuttui:
		return
	_muuttui = false
	_kuva.set_data(N.x, N.y, false, Image.FORMAT_R8, _tavut)
	tekstuuri.update(_kuva)


# --- Tallennus: kesken jäänyt seinä 4 cm:n ruutuina (merkki 0–9 = paksuus / 0,15) ---------------------------------------

const KARKEA := 5

func tallenne() -> String:
	var t := PackedStringArray()
	for by in N.y / KARKEA:
		var rivi := ""
		for bx in N.x / KARKEA:
			var s := 0.0
			for d: Vector2i in [Vector2i(1, 1), Vector2i(3, 1), Vector2i(1, 3), Vector2i(3, 3)]:
				s += minf(paksuus[(by * KARKEA + d.y) * N.x + bx * KARKEA + d.x], 1.3)
			rivi += str(clampi(roundi(s / 4.0 / 0.15), 0, 9))
		t.append(rivi)
	return "/".join(t)


func lataa(t: String) -> void:
	var rivit := t.split("/")
	if rivit.size() != N.y / KARKEA:
		return
	for iy in N.y:
		var rivi: String = rivit[iy / KARKEA]
		for ix in N.x:
			if ix / KARKEA < rivi.length():
				_aseta(ix, iy, float(rivi[ix / KARKEA].to_int()) * 0.15)
	paivita()
