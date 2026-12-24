extends Node3D
## Rallin vastustaja (ralli_game.gd): Sivikki-Timo ratissa ja Hevari-Tero vieressä Timon punaisella amis-viritetyllä Civicillä.
## Auto kulkee reittiä pitkin tavoitevauhdin mukaan (kiihtyvyys ja jarrutus rajattu), ajaa hidasteiden porteista, väistää
## pelaajaa ohittaessaan ja tönäistään sivuun. Vauhti joustaa eron mukaan, jotta kisa pysyy kisana. Kaiuttimista jumputtaa.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Moottori := preload("res://scripts/moottori.gd")

const VARI := Color(0.72, 0.05, 0.08)
const PERUS := 0.965  # vauhti tavoitteeseen nähden, kun autot ovat rinnakkain
const JOUSTO := 0.075  # hidastaa enintään tämän verran, kun Civic on edellä
const KIRI := 0.1  # kiihdyttää enintään tämän verran, kun pelaaja on edellä
const LEVEYS := 1.72
const PITUUS := 4.0

var peli: Node3D  # ralli_game.gd
var s := 4.0  # reitin näyte (liukuluku)
var siv := -1.7  # sivuero reitin keskeltä, + oikealle
var v := 0.0
var maalissa := 0.0  # aika, jolla maali ylitettiin; 0 = ajossa
var _tyrkky := 0.0  # törmäyksen sivuvauhti
var _pyorat: Array = []
var _kulma := 0.0
var _moottori: AudioStreamPlayer3D
var musiikki: AudioStreamPlayer3D
var kaiuttimet: Array = []
var timo: Node3D
var tero: Node3D


func _ready() -> void:
	for p: Node3D in Vehicles.henkiloauto(self, "civic", VARI, "TIM-07"):
		_pyorat.append([p, p.basis])
	kaiuttimet = Vehicles.tuunaa(self, "civic", 11).kaiuttimet
	timo = Vehicles.kuski(self, "civic", Looks.SIVIKKI_TIMO)
	tero = Looks.make(self, Looks.HEVARI_TERO)
	tero.play("Sitting_Idle", 0.0)
	Vehicles.istuta(tero, "civic", "etu")
	_moottori = Moottori.silmukka(self, "auto", 0.0)
	_moottori.set_meta("saato", 1.16)  # VTEC
	musiikki = AudioStreamPlayer3D.new()
	musiikki.unit_size = 9.0
	musiikki.max_distance = 110.0
	musiikki.position = Vector3(0, 1.0, 1.2)
	add_child(musiikki)
	sijoita(0.0)


## Sivuero kohdassa i: hidasteissa portin aukkoon (kuten ralli_game.gd _botti), muuten oma kaista tai pelaajan ohi.
func _linja(i: int) -> float:
	for hd: Dictionary in peli.hidasteet:
		if hd.i - 22 > i or int(hd.portit[-1][0]) + 6 < i:
			continue
		for g in hd.portit.size():
			var gp: Array = hd.portit[g]
			if gp[0] >= i:
				var ed: float = hd.portit[g - 1][1] if g > 0 else siv
				var alku: int = hd.portit[g - 1][0] if g > 0 else int(gp[0]) - 18
				return lerpf(ed, gp[1], smoothstep(0.1, 0.85, float(i - alku) / maxf(gp[0] - alku, 1.0)))
	var ero: float = (peli.rk[0] - s) * peli.maailma.step
	if absf(ero) < 26.0:  # pelaajan lähellä vastakkaiselle puolelle tietä
		var raja: float = maxf(float(peli.maailma.r[i][3]) - 1.1, 1.2)
		return -signf(peli.rk[1] if absf(peli.rk[1]) > 0.3 else 1.0) * minf(2.0, raja)
	return -0.6


func aja(delta: float) -> void:
	var n: int = peli.maailma.r.size()
	var i := clampi(int(s), 0, n - 3)
	var ero: float = (peli.rk[0] - s) * peli.maailma.step  # + = pelaaja edellä
	var taso := PERUS + (clampf(ero / 160.0, 0.0, 1.0) * KIRI if ero > 0.0 else clampf(ero / 260.0, -1.0, 0.0) * JOUSTO)
	var e := mini(i + 2, n - 3)
	var tv: float = peli.maailma.step / maxf(peli._tavoite[e + 1] - peli._tavoite[e], 0.01) * taso
	if maalissa > 0.0:
		tv = 0.0 if s > n - 14 else 9.0
	var edessa: float = ero
	if edessa > 0.0 and edessa < 7.0 + v * 0.25 and absf(peli.rk[1] - siv) < 1.7:
		tv = minf(tv, maxf(absf(peli.u) - 0.5, 0.0))  # ei perään
	v = move_toward(v, tv, (clampf(82.0 / maxf(v, 6.0), 0.8, 5.0) if tv > v else 8.5) * delta)
	s = minf(s + v * delta / peli.maailma.step, n - 6.0)
	_tyrkky = move_toward(_tyrkky, 0.0, 6.0 * delta)
	siv = move_toward(siv, _linja(mini(i + 2, n - 3)), clampf(v * 0.13, 0.6, 3.4) * delta) + _tyrkky * delta
	var hw: float = peli.maailma.r[i][3]
	siv = clampf(siv, -hw - 0.6, hw + 0.6)
	if maalissa == 0.0 and s >= n - 26:
		maalissa = peli.aika
	sijoita(delta)
	Moottori.aja(_moottori, v, 1.0 if tv > v + 0.3 else 0.2, delta)


func sijoita(delta: float) -> void:
	var m: Node3D = peli.maailma
	var i := clampi(int(s), 0, m.r.size() - 3)
	var f := s - i
	var p: Vector3 = (m.kohta(i) as Vector3).lerp(m.kohta(i + 1), f) + (m.sivu(i) as Vector3).lerp(m.sivu(i + 1), f) * siv
	var ete: Vector3 = ((m.suunta(i) as Vector3).lerp(m.suunta(i + 1), f)).normalized()
	var kor := func(q: Vector3) -> float: return m.pinta(q, m.reitilla(q, i, 6))[0]
	p.y = kor.call(p)
	var nousu := atan2(kor.call(p + ete * 1.2) - kor.call(p - ete * 1.2), 2.4)
	var uusi := Basis(Vector3.UP, atan2(-ete.x, -ete.z)) * Basis(Vector3.RIGHT, nousu)
	position = p
	basis = basis.slerp(uusi, 1.0 - exp(-10.0 * delta)).orthonormalized() if delta > 0.0 else uusi
	_kulma = fmod(_kulma - v * delta / 0.29, TAU)
	for q: Array in _pyorat:
		(q[0] as Node3D).basis = Basis(Vector3.RIGHT, _kulma) * (q[1] as Basis)


## Pelaajan auto osuu: [sivutyöntö m (+ oikealle), pelaajan uusi vauhti] tai [].
func osuma(pos: Vector3, ete: Vector3, oik: Vector3, u: float) -> Array:
	var d := position - pos
	var pit := d.dot(ete)
	var si := d.dot(oik)
	if absf(pit) > PITUUS or absf(si) > LEVEYS or absf(d.y) > 2.0:
		return []
	var sg := signf(si) if si != 0.0 else 1.0
	var paalle := LEVEYS - absf(si)
	if PITUUS - absf(pit) < paalle * 1.3:  # perään tai keulaan
		var yht := (u + v) / 2.0
		var uv := yht - 0.6 if pit > 0.0 else yht + 0.6
		v = yht + (0.8 if pit > 0.0 else -0.8)
		s += signf(pit) * (PITUUS - absf(pit)) * 0.6 / peli.maailma.step
		return [0.0, uv, absf(u - v)]
	_tyrkky = sg * 2.6
	siv += sg * paalle * 0.5
	return [-sg * paalle * 0.5, u * 0.995, 2.0]
