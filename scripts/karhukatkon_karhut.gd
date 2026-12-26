extends RefCounted
## Karhukätkön illan karhut ja korpit (karhu_game.gd): kuka tulee milloinkin, kävely metsästä syöteille, syöminen, kuulo ja pako.
## Kuulo: aani(v) nostaa jokaisen karhun valppautta (0..1) arkuuden mukaan; tuuli peittää äänen. Valppaana karhu nostaa pään ja katsoo
## kätköön, enemmän valppaana nousee takajaloilleen, ja rajalla lähtee metsään. Kuvaajalle siis: pieni ääni tuo parhaan kuvan, iso vie sen.
## Paikat retken (retki_kuhmo.gd) kehyksessä, kätkö z -3,4:ssä ja niitty sen takana.

signal tapahtui(laji: String, karhu: Dictionary)

const Karhu := preload("res://scripts/karhu.gd")

const KESTO := 150.0  # s, hämärä laskeutuu
const KATSOO := 0.42
const NOUSEE := 0.72
const RAUHOITTUU := 0.045  # valppauden lasku sekunnissa
## Illan vieraat: alku (s), lähtö (s), nimi, koko, väri, arkuus, reitti syöteille (retki_kuhmo.gd SYOTIT), tulosuunta, pennut.
const VIERAAT := [
	{"nimi": "nuori", "alku": 7.0, "loppu": 56.0, "koko": 0.88, "savy": Color(1.10, 1.04, 0.96), "arkuus": 1.2, "syotit": [0, 1], "suunta": Vector2(-0.45, -1.0)},
	{"nimi": "uros", "alku": 55.0, "loppu": 97.0, "koko": 1.20, "savy": Color(0.70, 0.68, 0.70), "arkuus": 0.75, "syotit": [1, 0], "suunta": Vector2(1.0, 0.12)},
	{"nimi": "emo", "alku": 95.0, "loppu": 148.0, "koko": 1.0, "savy": Color(0.95, 0.92, 0.88), "arkuus": 1.0, "syotit": [2, 0], "suunta": Vector2(-1.0, -0.15), "pentuja": 2},
]

var retki: Node3D
var karhut: Array[Dictionary] = []
var kello := 0.0
var tuuli := 0.0  # 0..1, peittää äänet
var katsepiste := Vector3.ZERO  # kameran paikka: tänne valpas karhu katsoo
var _seuraava := 0
var _siirto := 0.0  # aikataulun aikaistus, kun niitty tyhjeni pakoon
var _rng := RandomNumberGenerator.new()
var _korpit := []  # [solmu, koti, lento]


func _init(r: Node3D, siemen := 0) -> void:
	retki = r
	if siemen != 0:
		_rng.seed = siemen
	else:
		_rng.randomize()
	for k: Node3D in retki.korpit:
		_korpit.append({"solmu": k, "koti": k.position, "suunta": k.rotation.y, "t": -1.0, "alku": Vector3.ZERO, "loppu": Vector3.ZERO})


func tyhjenna() -> void:
	for k: Dictionary in karhut:
		(k.solmu as Node3D).queue_free()
	karhut.clear()
	for q: Dictionary in _korpit:
		var n: Node3D = q.solmu
		n.position = q.koti
		n.rotation = Vector3(0, q.suunta, 0)
		n.tila = "maassa"
		n.visible = true


## Ääni kätköstä, v = voimakkuus läheltä kuultuna. Palauttaa, kuuliko joku.
func aani(v: float) -> bool:
	var peitto := 1.0 - 0.80 * tuuli
	var kuuli := false
	for k: Dictionary in karhut:
		if k.tila in ["pakenee", "lahtee"]:
			continue
		var d: float = (k.solmu as Node3D).position.distance_to(katsepiste)
		var l := v * peitto * float(k.arkuus) * clampf(13.0 / maxf(d, 5.0), 0.45, 1.6)
		# Yksi ääni nostaa enintään yhden portaan: ensin katse, sitten pystyyn, vasta sitten pako
		var ennen: float = k.valppaus
		k.valppaus = minf(ennen + l, NOUSEE - 0.02 if ennen < KATSOO else (0.97 if ennen < NOUSEE else 1.0))
		kuuli = kuuli or l > 0.05
	return kuuli


func askel(delta: float) -> void:
	kello += delta
	if _seuraava < VIERAAT.size():
		var v: Dictionary = VIERAAT[_seuraava]
		# Kaikki pakenivat: seuraava uskaltautuu aiemmin
		if karhut.all(func(k: Dictionary) -> bool: return k.tila in ["pakenee", "poissa"]) and float(v.alku) - _siirto - kello > 9.0 and kello > 3.0:
			_siirto = float(v.alku) - kello - 9.0
		if kello >= float(v.alku) - _siirto:
			_tuo(v)
			_seuraava += 1
	for i in range(karhut.size() - 1, -1, -1):
		var k := karhut[i]
		_karhu(k, delta)
		if k.tila == "poissa":
			(k.solmu as Node3D).queue_free()
			karhut.remove_at(i)
	_korpit_askel(delta)


# --- Tulo ja reitit -----------------------------------------------------------------------------------------------------------------

## Puuton kulkureitti metsään: suunta lähelle d:tä niityn reunalta ulos.
func _metsaan(d: Vector2) -> Array:
	var paras := -INF
	var tulos := [Vector3(-9, 0, -22), Vector3(-12, 0, -30)]
	for i in 25:
		var s := d.normalized().rotated((i - 12) * 0.055)
		var reuna := Vector2(-2, -13.0) + s * Vector2(18.5, 9.5).length() * 0.5 / maxf(absf(s.x) * 0.565, absf(s.y) * 1.02)
		reuna = Vector2(clampf(reuna.x, -18.0, 15.0), clampf(reuna.y, -21.0, -6.5))
		var ulos := reuna + s * 9.0
		var vara := 9.0
		for t: Vector4 in _rungot():
			var p := Geometry2D.get_closest_point_to_segment(Vector2(t.x, t.z), reuna, ulos)
			vara = minf(vara, p.distance_to(Vector2(t.x, t.z)) - t.w)
		var arvo := minf(vara, 1.3) * 3.0 - absf((i - 12) * 0.055)
		if arvo > paras:
			paras = arvo
			tulos = [Vector3(reuna.x, 0, reuna.y), Vector3(ulos.x, 0, ulos.y)]
	return tulos


var _runkolista: Array[Vector4] = []


## Metsän rungot retken kehyksessä (x, _, z, säde).
func _rungot() -> Array[Vector4]:
	if _runkolista.is_empty():
		var m := retki.get_node_or_null("Metsa")
		if m != null:
			for t: Vector4 in m.trunks_near(retki.to_global(Vector3(-2, 0, -14)), 40.0, 0.0):
				var p := retki.to_local(Vector3(t.x, t.y, t.z))
				_runkolista.append(Vector4(p.x, p.y, p.z, maxf(t.w * 0.017, 0.10)))
	return _runkolista


func maa(p: Vector3) -> float:
	var l := retki.to_local(p)
	return retki.global_position.y + float(retki.maasto.korkeus(l.x, l.z))


func _tuo(v: Dictionary) -> void:
	var reitti := _metsaan(v.suunta)
	var k := _uusi(v, reitti[1], 18)
	k.reitti = [reitti[0]]
	k.syotit = (v.syotit as Array).duplicate()
	k.loppu = float(v.loppu)
	tapahtui.emit(str(v.nimi), k)
	for i in int(v.get("pentuja", 0)):
		var p := _uusi({"nimi": "pentu", "koko": 0.40 + 0.04 * i, "savy": Color(1.12, 1.02, 0.92) if i == 0 else Color(0.82, 0.78, 0.76), "arkuus": 0.9}, reitti[1] + Vector3(0.9 * (i * 2 - 1), 0, 0.5 * i) - ((reitti[0] as Vector3) - (reitti[1] as Vector3)).normalized() * (2.0 + 1.1 * i), 10)
		p.emo = k
		p.jarjestys = i
		p.solmu.paan_koko = 1.26
		p.t = 3.0 + 4.0 * i


func _uusi(v: Dictionary, p: Vector3, kerroksia: int) -> Dictionary:
	var n := Karhu.new()
	n.koko = v.koko
	n.savy = v.savy
	n.kerroksia = kerroksia
	n.maa = maa
	n.position = Vector3(p.x, retki.maasto.korkeus(p.x, p.z), p.z)
	retki.add_child(n)
	var k := {"nimi": v.nimi, "solmu": n, "koko": float(v.koko), "arkuus": float(v.arkuus), "tila": "tulee", "valppaus": 0.0, "t": 0.0, "kohde": p, "reitti": [], "syotit": [], "syotti": -1,
		"vauhti": 0.0, "emo": {}, "jarjestys": 0, "vilkaisu": _rng.randf_range(5.0, 9.0), "loppu": KESTO, "katse_t": 0.0}
	karhut.append(k)
	return k


# --- Yksi karhu ----------------------------------------------------------------------------------------------------------------------

func _suunta(k: Dictionary) -> Vector3:
	return -(k.solmu as Node3D).transform.basis.z.normalized()


## Kävelee kohti pistettä; palauttaa etäisyyden.
func _kulje(k: Dictionary, kohti: Vector3, vauhti: float, delta: float) -> float:
	var n: Node3D = k.solmu
	var d := kohti - n.position
	d.y = 0.0
	var matka := d.length()
	if matka > 0.02:
		var tavoite := atan2(-d.x, -d.z)
		# Toinen karhu edessä: väistää sivuun
		for m: Dictionary in karhut:
			if m == k:
				continue
			var e: Vector3 = (m.solmu as Node3D).position - n.position
			var vali := (float(k.koko) + float(m.koko)) * 1.15
			if e.length() < vali and e.normalized().dot(d / matka) > 0.3:
				tavoite += signf((d / matka).cross(e).y + 0.001) * -0.9
				vauhti *= 0.7
		var ero := wrapf(tavoite - n.rotation.y, -PI, PI)
		n.rotation.y += clampf(ero, -1.0, 1.0) * minf(1.0, delta * lerpf(1.9, 3.2, clampf(vauhti / 6.0, 0.0, 1.0)))
		vauhti *= clampf(1.25 - absf(ero), 0.25, 1.0)
	k.vauhti = move_toward(float(k.vauhti), vauhti, (7.0 if vauhti > 2.0 else 1.4) * delta)
	n.position += _suunta(k) * float(k.vauhti) * delta
	_vaista(n, float(k.koko))
	n.position.y = retki.maasto.korkeus(n.position.x, n.position.z)
	return matka


## Rungot, syötit ja kätkö ympyröinä (x, z, säde): ruho liukuu ohi eikä mene läpi.
var _esteet: Array[Vector3] = []


func esteet() -> Array[Vector3]:
	if _esteet.is_empty():
		for t in _rungot():
			_esteet.append(Vector3(t.x, t.z, t.w))
		var s: Array = retki.SYOTIT
		_esteet.append(Vector3(s[0][0].x, s[0][0].z, 0.40))
		_esteet.append(Vector3(s[2][0].x, s[2][0].z, 0.56))
		_esteet.append(Vector3(s[2][0].x + 0.74, s[2][0].z + 0.22, 0.24))
		for i in 9:
			var p: Vector3 = (s[1][0] as Vector3) + (retki.KELO[0] as Vector3).lerp(retki.KELO[1], i / 8.0)
			_esteet.append(Vector3(p.x, p.z, 0.20))
	return _esteet


func _vaista(n: Node3D, koko: float) -> void:
	var e := -n.transform.basis.z.normalized()
	for kohta: float in KOHDAT + KOHDAT:  # kaksi kierrosta: kivi kannon vieressä
		var p := n.position + e * kohta * koko
		for q in esteet():
			var d := Vector2(p.x - q.x, p.z - q.y)
			var raja := q.z + RUHO * koko
			if absf(d.x) < raja and absf(d.y) < raja and d.length() < raja:
				var ulos := d.normalized() * (raja - d.length())
				n.position += Vector3(ulos.x, 0, ulos.y)
				if kohta > 0.0:  # nokka kääntyy esteen ohi
					n.rotation.y += clampf(e.cross(Vector3(ulos.x, 0, ulos.y)).y, -0.03, 0.03) * 1.2
				p = n.position + e * kohta * koko


const KOHDAT := [0.55, 0.0, -0.45]  # ruhon tarkistuspisteet keskeltä eteen ja taakse (m, koko 1)
const RUHO := 0.27  # ruhon puolileveys


func _seis(k: Dictionary, delta: float) -> void:
	k.vauhti = move_toward(float(k.vauhti), 0.0, 1.8 * delta)
	var n: Node3D = k.solmu
	n.position += _suunta(k) * float(k.vauhti) * delta
	_vaista(n, float(k.koko))


## Syöntipaikka: ruho poikittain kätköön nähden, kuono syötin reunalla.
func syontipaikka(i: int, koko: float, tulo: Vector3) -> Array:
	var s: Array = retki.SYOTIT[i]
	var p: Vector3 = s[0]
	var nako := (p - katsepiste) * Vector3(1, 0, 1)
	var sivu := nako.normalized().cross(Vector3.UP)
	var puoli := -1.0 if int(s[3]) == 1 else -signf((tulo - p).dot(sivu) + 0.01)
	var suunta := (sivu * puoli - nako.normalized() * 0.42).normalized()  # kuono hieman kätköön päin
	return [p - suunta * (float(s[1]) + SYO_ULOTTUMA * koko), suunta]


const SYO_ULOTTUMA := 0.97  # m rungon keskeltä kuonoon syödessä (karhu_kuvat --osa=mitat)


func _vaihda(k: Dictionary, tila: String) -> void:
	k.tila = tila
	k.t = 0.0


func _seuraava_syotti(k: Dictionary) -> void:
	if (k.syotit as Array).is_empty():
		lahde(k)
		return
	k.syotti = (k.syotit as Array).pop_front()
	k.paikka = syontipaikka(k.syotti, k.koko, (k.solmu as Node3D).position)
	# Lähestyy syöttiä takaa: ensin hieman paikan taakse, jotta kääntyy oikein päin
	k.reitti = [(k.paikka[0] as Vector3) - (k.paikka[1] as Vector3) * 1.3, k.paikka[0]]
	_vaihda(k, "kulkee")


func lahde(k: Dictionary) -> void:
	var p: Vector3 = (k.solmu as Node3D).position
	k.reitti = _metsaan(Vector2(p.x + 2.0, minf(p.z + 11.0, -1.0)))
	_vaihda(k, "lahtee")


func _pakene(k: Dictionary) -> void:
	var p: Vector3 = (k.solmu as Node3D).position
	k.reitti = _metsaan(Vector2((p.x + 2.0) * 0.8, -7.0))
	_vaihda(k, "pakenee")
	tapahtui.emit("pako", k)


func _karhu(k: Dictionary, delta: float) -> void:
	var n: Karhu = k.solmu
	k.t = float(k.t) + delta
	if float(k.valppaus) > 0.0 and not k.tila in ["katsoo", "pystyssa"]:
		k.valppaus = maxf(0.0, float(k.valppaus) - RAUHOITTUU * delta)
	if not (k.emo as Dictionary).is_empty():
		_pentu(k, delta)
	elif not k.tila in ["pakenee", "lahtee", "poissa"]:
		if float(k.valppaus) >= 1.0:
			_pakene(k)
		elif float(k.valppaus) >= NOUSEE and k.tila != "pystyssa":
			_vaihda(k, "pystyssa")
			k.valppaus = NOUSEE  # yhden laukaisun se sietää, kelausta tai toista naksua ei (paitsi tuulessa)
			tapahtui.emit("pystyssa", k)
		elif float(k.valppaus) >= KATSOO and not k.tila in ["katsoo", "pystyssa"]:
			_vaihda(k, "katsoo")
			tapahtui.emit("katsoo", k)
		elif kello > float(k.loppu) - _siirto and k.tila in ["syo", "kulkee", "tulee", "haistelee"]:
			lahde(k)
	n.kita = 0.0
	match k.tila:
		"tulee", "kulkee":
			n.tila = "kavele"
			n.katse = null
			if _kulje(k, k.reitti[0], 0.95 * sqrt(float(k.koko)), delta) < 0.35:
				(k.reitti as Array).pop_front()
				if (k.reitti as Array).is_empty():
					if k.tila == "tulee":
						_vaihda(k, "haistelee")
					else:
						_vaihda(k, "syo")
		"haistelee":
			_seis(k, delta)
			n.tila = "haistele"
			if float(k.t) > 3.4:
				_seuraava_syotti(k)
		"syo":
			_seis(k, delta)
			# Kääntyy syöttiin ja syö; välillä nostaa pään ja vilkaisee
			var suunta: Vector3 = k.paikka[1]
			n.rotation.y = rotate_toward(n.rotation.y, atan2(-suunta.x, -suunta.z), 0.8 * delta)
			n.position = n.position.lerp(Vector3((k.paikka[0] as Vector3).x, n.position.y, (k.paikka[0] as Vector3).z), 1.0 - exp(-1.5 * delta))
			k.vilkaisu = float(k.vilkaisu) - delta
			if float(k.vilkaisu) < 0.0:
				n.tila = "haistele"
				n.katse = katsepiste if float(k.vilkaisu) < -1.0 else null
				if float(k.vilkaisu) < -3.0:
					k.vilkaisu = _rng.randf_range(6.0, 11.0)
			else:
				n.tila = "syo"
				n.katse = null
			if float(k.t) > 21.0:
				_seuraava_syotti(k)
		"katsoo":
			_seis(k, delta)
			n.tila = "seiso"
			n.katse = katsepiste
			if float(k.t) > 3.2:
				k.valppaus = minf(float(k.valppaus), KATSOO - 0.10)
				_palaa(k)
		"pystyssa":
			_seis(k, delta)
			n.katse = katsepiste
			var auki: bool = float(k.t) < 4.6
			n.tila = "pysty" if auki else "seiso"
			if not auki and n.pysty <= 0.0:
				k.valppaus = minf(float(k.valppaus), NOUSEE - 0.20)
				_palaa(k)
		"lahtee", "pakenee":
			var pako: bool = k.tila == "pakenee"
			n.tila = "kavele"
			n.katse = null
			if n.pysty > 0.05:
				n.tila = "seiso"
				_seis(k, delta)
			elif _kulje(k, k.reitti[0], 6.4 if pako else 1.15, delta) < (1.2 if pako else 0.4):
				(k.reitti as Array).pop_front()
				if (k.reitti as Array).is_empty():
					k.tila = "poissa"
	n.vauhti = float(k.vauhti)
	n.animoi(delta)


## Säikähdyksen jälkeen takaisin siihen, mitä oli tekemässä.
func _palaa(k: Dictionary) -> void:
	if int(k.syotti) < 0:
		_vaihda(k, "haistelee")
	elif (k.solmu as Node3D).position.distance_to(k.paikka[0]) < 0.6:
		_vaihda(k, "syo")
	else:
		if (k.reitti as Array).is_empty():
			k.reitti = [k.paikka[0]]
		_vaihda(k, "kulkee")


## Pentu seuraa emoa, nousee välillä pystyyn katsomaan ja pakenee emon mukana.
func _pentu(k: Dictionary, delta: float) -> void:
	var emo: Dictionary = k.emo
	var n: Karhu = k.solmu
	if emo.tila == "pakenee" and k.tila != "pakenee":
		k.reitti = (emo.reitti as Array).duplicate()
		_vaihda(k, "pakenee")
	if k.tila == "pakenee":
		return
	if emo.tila == "poissa" or not is_instance_valid(emo.solmu):
		if k.tila != "lahtee":
			lahde(k)
		return
	var en: Node3D = emo.solmu
	var s := 1.0 if int(k.jarjestys) == 0 else -1.0
	var paikka := en.position + en.transform.basis.z.normalized() * (0.9 + 0.75 * int(k.jarjestys)) + en.transform.basis.x.normalized() * s * 1.45
	k.tila = "seuraa"
	var d := (paikka - n.position).length()
	var liikkeella: bool = float(emo.vauhti) > 0.2
	k.katse_t = float(k.katse_t) - delta
	if d > (0.7 if liikkeella else 1.1) or (float(k.vauhti) > 0.1 and d > 0.35):
		n.tila = "kavele"
		n.katse = null
		_kulje(k, paikka, clampf(d * 0.9, 0.5, 2.3), delta)
		k.t = minf(float(k.t), 4.0)
		return
	_seis(k, delta)
	if emo.tila in ["katsoo", "pystyssa"] or (float(k.t) > 9.0 and float(k.t) < 13.0):
		n.tila = "pysty"
		n.katse = katsepiste
	else:
		if float(k.t) >= 13.0:
			k.t = _rng.randf_range(0.0, 4.0)
		n.tila = "syo" if fposmod(float(k.t), 6.0) < 3.5 else "seiso"
		n.katse = null if fposmod(float(k.t), 6.0) < 3.5 else en.position + Vector3(0, 0.9, 0) + retki.global_position


# --- Korpit --------------------------------------------------------------------------------------------------------------------------

func _korpit_askel(delta: float) -> void:
	var lahti := false
	for q: Dictionary in _korpit:
		var n: Node3D = q.solmu
		if not n.visible:
			continue
		if float(q.t) < 0.0:
			for k: Dictionary in karhut:
				if (k.solmu as Node3D).position.distance_to(n.position) < 4.6:
					q.t = 0.0
					q.alku = n.position
					q.loppu = n.position + Vector3(_rng.randf_range(-14, 14), _rng.randf_range(9, 13), -26)
					n.tila = "lento"
					lahti = true
					break
		else:
			q.t = float(q.t) + delta
			var u := float(q.t) / 6.5
			var a: Vector3 = q.alku
			var b: Vector3 = q.loppu
			var ed := n.position
			n.position = a.bezier_interpolate(a + Vector3((b.x - a.x) * 0.1, 2.6, -1.5), a.lerp(b, 0.5) + Vector3(0, 2.0, 0), b, minf(u, 1.0))
			var v := n.position - ed
			if v.length() > 0.001:
				n.rotation = Vector3(clampf(atan2(v.y, Vector2(v.x, v.z).length()), -0.5, 0.6), atan2(-v.x, -v.z), 0)
			if u >= 1.0:
				n.visible = false
		n.animoi(delta)
	if lahti:
		tapahtui.emit("korpit", {})
