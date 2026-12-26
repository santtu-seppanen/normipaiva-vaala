extends Node3D
## Muskeliveneen ohjaus humalassa (muskelivene.gd _drive): ajaa oikeaa ohjauskoodia avovedellä (tynkäjärvi) täydellä kaasulla
## 60 s kerrallaan usealla satunnaissiemenellä. "irti" = ei ohjausta, "kuski" = korjaa suuntaa kohti lähtösuuntaa 0,35 s
## viiveellä kuten pelaaja. Tarkistaa: selvin päin vene kulkee suoraan, haitta kasvaa humalan mukaan, nykäyksiä tulee vain yli
## 0,3:n humalassa, ja kuski pitää veneen suunnassa myös täydessä humalassa (peli on vaikea, ei mahdoton).
## Ajo: tools/testit/aja.sh --headless tscn tools/testit/vene_humala.tscn

const Muskelivene := preload("res://scripts/muskelivene.gd")
const TASOT: Array[float] = [0.0, 0.25, 0.5, 0.8, 1.0]
const SIEMENIA := 12
const KESTO := 60.0
const DT := 1.0 / 60.0
const VIIVE := 21  # ruutua (0,35 s)

var vikoja := 0


class Jarvi extends RefCounted:
	func boat_free(_x: float, _z: float) -> bool:
		return true

	func water_y(_x: float, _z: float) -> float:
		return 0.0


func _ready() -> void:
	var tulos := {}
	for kuski: bool in [false, true]:
		for h in TASOT:
			tulos[[kuski, h]] = _aja(h, kuski)
	for h in TASOT.size() - 1:
		var a: Dictionary = tulos[[false, TASOT[h]]]
		var b: Dictionary = tulos[[false, TASOT[h + 1]]]
		_vaadi(b.heitto > a.heitto, "heitto kasvaa humalan mukaan: %.2f → %.2f" % [TASOT[h], TASOT[h + 1]])
	_vaadi(tulos[[false, 0.0]].heitto < 0.1 and tulos[[false, 0.0]].sivulle < 0.5, "selvin päin vene kulkee suoraan ilman ohjausta")
	_vaadi(tulos[[false, 0.25]].nykayksia == 0.0, "ei nykäyksiä humalassa 0,25")
	_vaadi(tulos[[false, 0.8]].nykayksia >= 8.0, "nykäyksiä humalassa 0,8 vähintään 8 minuutissa")
	_vaadi(tulos[[true, 1.0]].perilla > 0.7, "kuski etenee täydessä humalassa yli 70 % suorasta matkasta")
	_vaadi(tulos[[true, 1.0]].heitto > 2.0 * maxf(tulos[[true, 0.0]].heitto, 1.0), "humala tuntuu myös kuskilla")
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _vaadi(ehto: bool, mita: String) -> void:
	if ehto:
		print("VENE OK %s" % mita)
	else:
		vikoja += 1
		print("TESTI VIKA %s" % mita)


## Keskiarvot siemenistä: heitto = suunnan keskipoikkeama asteina, huippu = suurin poikkeama, sivulle = poikkeama linjasta (m),
## perilla = edetty matka lähtösuuntaan jaettuna selvän veneen matkalla, nykayksia = kpl minuutissa.
func _aja(humala: float, kuski: bool) -> Dictionary:
	var s := {"heitto": 0.0, "huippu": 0.0, "sivulle": 0.0, "perilla": 0.0, "nykayksia": 0.0}
	for i in SIEMENIA:
		seed(1000 + i)
		var g := Muskelivene.new()
		g.vaala = Jarvi.new()
		g.drunk = humala
		add_child(g)
		g.set_process(false)
		g._slide_t = 9.0  # laiturin liuku ohi
		var alku: Vector3 = g._pos
		var yaw0: float = g._yaw
		var suunta: Vector3 = g._fwd()
		var viive: Array[float] = []
		var t := 0.0
		var edellinen := 0.0
		var summa := 0.0
		var huippu := 0.0
		Input.action_press("forward")
		while t < KESTO:
			t += DT
			g._t += DT
			var ero := wrapf(g._yaw - yaw0, -PI, PI)
			viive.append(ero)
			var nahty: float = viive.pop_front() if viive.size() > VIIVE else 0.0
			var ohjaus := 0.0
			if kuski and absf(nahty) > deg_to_rad(4.0):
				ohjaus = -signf(nahty)
			_paina("left", ohjaus > 0.0)
			_paina("right", ohjaus < 0.0)
			g._drive(DT)
			if absf(g._yank) > absf(edellinen) + 0.05:
				s.nykayksia += 1.0
			edellinen = g._yank
			summa += absf(rad_to_deg(ero)) * DT
			huippu = maxf(huippu, absf(rad_to_deg(ero)))
		for a: String in ["forward", "left", "right"]:
			Input.action_release(a)
		var d: Vector3 = g._pos - alku
		s.heitto += summa / KESTO
		s.huippu = maxf(s.huippu, huippu)
		s.sivulle += (d - suunta * d.dot(suunta)).length()
		s.perilla += d.dot(suunta) / (Muskelivene.MAX_SPEED * (KESTO - 2.5))
		g.free()
	for k: String in ["heitto", "sivulle", "perilla", "nykayksia"]:
		s[k] /= SIEMENIA
	print("VENE humala %.2f %s: suunta heittää keskim. %.1f°, enintään %.0f°, sivussa %.0f m, eteneminen %.0f %%, nykäyksiä %.1f/min"
		% [humala, "kuski" if kuski else "irti ", s.heitto, s.huippu, s.sivulle, s.perilla * 100.0, s.nykayksia])
	return s


func _paina(a: String, paalla: bool) -> void:
	if paalla:
		Input.action_press(a)
	else:
		Input.action_release(a)
