extends RefCounted
## Kokoontaitettava retkipöytä 1970–90-luvulta: kaksi punaruskeaa vanerikaukaloa, jotka taittuvat salkuksi, ja galvanoidut U-putkijalat, jotka
## kääntyvät ja teleskooppivat kaukaloiden sisään. Esikuva Luston retkipöytä (docs/tekijanoikeudet.md): levy 85 × 60 cm, korkeus 63,5 cm.
## Kehys: levyn yläpinta y = 0, taitto x = 0, +Z pelaajan puoli. rakenna() -> {"juuri", "puolet", "jalat", "jatkot"}, avaa(p, u): 0 = salkku, 1 = pöytä.

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Muoto := preload("res://scripts/muoto.gd")

const KOKO := Vector3(0.85, 0.046, 0.60)
const KORKEUS := 0.635
const JALKA_X := 0.375  # jalan sarana taitosta
const JALKA_Y := -0.030
const JALKA := Vector2(0.330, 0.605)  # jalan pituus kaukalossa ja auki
const PUTKI := 0.0088
const VANERI := Color(0.40, 0.150, 0.068)
const LISTA := Color(0.28, 0.100, 0.048)


static func _galvanoitu() -> StandardMaterial3D:
	return K.rosteri(Color(0.66, 0.67, 0.66))


## Toinen puolikas saranan kehyksessä: sarana levyn alareunassa, kaukalo suuntaan sx.
static func _puolikas(isa: Node3D, sx: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Oikea" if sx > 0.0 else "Vasen"
	n.position = Vector3(0, -KOKO.y, 0)
	isa.add_child(n)
	var w := KOKO.x / 2.0
	var h := KOKO.y
	var d := KOKO.z
	var kesk := sx * w / 2.0
	var vaneri := K.puu(VANERI, 0, 0.52)
	var lista := K.puu(LISTA, 0, 0.5)
	var paaty := K.puu(LISTA, 2, 0.5)
	var rauta := _galvanoitu()
	S.osa(n, S.pehmuste(Vector3(w - 0.0012, 0.008, d), 0.0025), Vector3(kesk + sx * 0.0006, h - 0.004, 0), vaneri)
	S.laatikko(n, Vector3(w - 0.03, 0.0012, d - 0.03), Vector3(kesk, h - 0.0088, 0), K.puu(Color(0.27, 0.17, 0.10), 0, 0.8))  # filmivaneri alla
	for sz: float in [-1.0, 1.0]:
		S.osa(n, S.pehmuste(Vector3(w - 0.0012, h - 0.007, 0.012), 0.002), Vector3(kesk + sx * 0.0006, (h - 0.007) / 2.0, sz * (d / 2.0 - 0.0075)), lista)
	S.osa(n, S.pehmuste(Vector3(0.012, h - 0.007, d - 0.026), 0.002), Vector3(sx * (w - 0.0075), (h - 0.007) / 2.0, 0), paaty)
	# Kulmapellit nauloineen
	for sz: float in [-1.0, 1.0]:
		var k := Vector3(sx * (w - 0.011), h / 2.0 - 0.002, sz * (d / 2.0 - 0.011))
		S.osa(n, S.pehmuste(Vector3(0.0245, h - 0.014, 0.0245), 0.003), k, rauta)
		for y: float in [-0.010, 0.010]:
			S.osa(n, B.sphere(0.0017, 8), k + Vector3(sx * 0.0124, y, -sz * 0.004), K.kromi())
			S.osa(n, B.sphere(0.0017, 8), k + Vector3(-sx * 0.004, y, sz * 0.0124), K.kromi())
	# Saranat taitoksessa ja hakasalvat ulkopäädyssä
	for z: float in [-0.215, 0.215]:
		S.laatikko(n, Vector3(0.030, 0.0014, 0.050), Vector3(sx * 0.0165, h + 0.0004, z), rauta)
		for q: Vector2 in [Vector2(0.012, -0.016), Vector2(0.024, 0.0), Vector2(0.012, 0.016)]:
			S.osa(n, B.sphere(0.0021, 8), Vector3(sx * q.x, h + 0.0008, z + q.y), K.kromi())
	for z: float in [-0.175, 0.175]:
		S.osa(n, S.pehmuste(Vector3(0.0035, 0.022, 0.026), 0.001), Vector3(sx * (w + 0.0008), 0.020, z), rauta)
		S.osa(n, S.pehmuste(Vector3(0.0040, 0.011, 0.012), 0.001), Vector3(sx * (w + 0.0034), 0.014, z), K.kromi())
	var e := Muoto.new()
	if sx > 0.0:  # kantokahva: vain toisessa puolikkaassa
		var kahva: Array = [Vector3(w + 0.001, 0.018, -0.052), Vector3(w + 0.014, 0.018, -0.049), Vector3(w + 0.022, 0.018, -0.034), Vector3(w + 0.023, 0.018, 0.0),
			Vector3(w + 0.022, 0.018, 0.034), Vector3(w + 0.014, 0.018, 0.049), Vector3(w + 0.001, 0.018, 0.052)]
		var musta := StandardMaterial3D.new()
		musta.albedo_color = Color(0.035, 0.033, 0.032)
		musta.roughness = 0.45
		e.putki(kahva, 0.0058, musta, 12)
	for sz: float in [-1.0, 1.0]:  # jalan saranatappi kaukalon laidassa
		e.tanko(Vector3(sx * JALKA_X, h + JALKA_Y, sz * (d / 2.0 - 0.010)), Vector3(sx * JALKA_X, h + JALKA_Y, sz * (d / 2.0 - 0.024)), 0.0062, rauta, -1.0, 14)
	e.solmu(n, "Raudat")
	return n


## U-jalka saranansa kehyksessä: ylempi putki pysyy, jatko liukuu ulos.
static func _jalka(puoli: Node3D, sx: float) -> Array:
	var n := Node3D.new()
	n.name = "Jalka"
	n.position = Vector3(sx * JALKA_X, KOKO.y + JALKA_Y, 0)
	puoli.add_child(n)
	var rauta := _galvanoitu()
	var zz := KOKO.z / 2.0 - 0.030
	var e := Muoto.new()
	for sz: float in [-1.0, 1.0]:
		e.tanko(Vector3(0, 0.004, sz * zz), Vector3(0, -JALKA.x + 0.02, sz * zz), PUTKI, rauta, -1.0, 14)
		e.tanko(Vector3(0, -JALKA.x + 0.012, sz * zz), Vector3(0, -JALKA.x + 0.030, sz * zz), PUTKI + 0.0022, B.mat(Color(0.05, 0.05, 0.055)), -1.0, 14)  # muoviholkki
	e.tanko(Vector3(0, -0.055, -zz), Vector3(0, -0.055, zz), 0.0052, rauta, -1.0, 10)
	e.solmu(n, "Ylaputki")
	var j := Node3D.new()
	j.name = "Jatko"
	n.add_child(j)
	var a := Muoto.new()
	var r := 0.045  # U-taivutus alhaalla
	var y0 := -JALKA.x + 0.0
	a.putki([Vector3(0, y0 + 0.295, -zz), Vector3(0, y0 + r + 0.02, -zz), Vector3(0, y0 + r * 0.9, -zz), Vector3(0, y0 + r * 0.28, -zz + r * 0.28), Vector3(0, y0 + PUTKI, -zz + r * 1.0), Vector3(0, y0 + PUTKI, 0),
		Vector3(0, y0 + PUTKI, zz - r * 1.0), Vector3(0, y0 + r * 0.28, zz - r * 0.28), Vector3(0, y0 + r * 0.9, zz), Vector3(0, y0 + r + 0.02, zz), Vector3(0, y0 + 0.295, zz)], PUTKI - 0.0014, rauta, 12)
	for sz: float in [-1.0, 1.0]:
		a.tanko(Vector3(0, y0 + PUTKI, sz * 0.13), Vector3(0, y0 + PUTKI, sz * 0.165), PUTKI + 0.0016, B.mat(Color(0.05, 0.05, 0.055)), -1.0, 12)  # kumirengas maata vasten
	a.solmu(j, "Alaputki")
	return [n, j]


static func rakenna(isa: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "Retkipoyta"
	isa.add_child(n)
	var p := {"juuri": n, "puolet": [], "jalat": [], "jatkot": []}
	for sx: float in [-1.0, 1.0]:
		var puoli := _puolikas(n, sx)
		var j := _jalka(puoli, sx)
		p.puolet.append(puoli)
		p.jalat.append(j[0])
		p.jatkot.append(j[1])
	avaa(p, 1.0)
	return p


## Etulaidan ote ulkokulman vieressä pelin kehyksessä: puoli i (0 vasen, 1 oikea); Y = levyn normaali, +Z pelaajaan.
static func reuna(p: Dictionary, i: int) -> Transform3D:
	var sx := -1.0 if i == 0 else 1.0
	var n: Node3D = p.puolet[i]
	return (p.juuri as Node3D).transform * n.transform * Transform3D(Basis(), Vector3(sx * (KOKO.x / 2.0 - 0.055), KOKO.y / 2.0, KOKO.z / 2.0))


## u 0..1: salkku -> pöytä. Puolikkaat nousevat vaakaan, jalat kääntyvät alas, ja jatkot liukuvat maahan viimeisenä. maa = jalkojen (vasen,
## oikea) lisämitta epätasaisella maalla.
static func avaa(p: Dictionary, u: float, maa := Vector2.ZERO) -> void:
	var levy := smoothstep(0.0, 0.55, u)
	var jalka := smoothstep(0.28, 0.78, u)
	var jatko := smoothstep(0.72, 1.0, u)
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		(p.puolet[i] as Node3D).rotation.z = -sx * PI / 2.0 * (1.0 - levy)
		(p.jalat[i] as Node3D).rotation.z = -sx * PI / 2.0 * (1.0 - jalka) * 0.985
		(p.jatkot[i] as Node3D).position.y = -(JALKA.y - JALKA.x + maa[i]) * jatko
