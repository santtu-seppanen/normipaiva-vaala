extends RefCounted
## Vaalan yksinkertaisten talojen yksityiskohdat (vaala.gd): kaupan näyteikkuna ja ovi, joita kaikki nimettömät liiketalot
## käyttävät, Siitarin pääoven sisäänkäynti ja S-marketin julkisivu. Kuvien mukaan mallinnetut talot (vaala_raitti.gd,
## vaala_talot.gd, vaala_kunnantalo.gd, Kaleva, Tekstiili, Kirppis) eivät käytä näitä.
## Kehys julkisivuissa: Z ulos seinästä, X oikealle ulkoa katsottuna, y = 0 lattia.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Ketjumerkit := preload("res://scripts/ketjumerkit.gd")

const VALKO := Color(0.93, 0.93, 0.9)
const TUMMA := Color(0.13, 0.14, 0.15)
const TERAS := Color(0.72, 0.73, 0.75)
const BETONI := Color(0.58, 0.57, 0.54, B.PINTA_BETONI)  # alfa = pinnan laji (talo.gdshader)


static func _l(bt: B.Batch, koko: Vector3, p: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	bt.add(B.boxm(koko), Transform3D(Basis.from_euler(rot), p), col)


static func _putki(bt: B.Batch, a: Vector3, b: Vector3, r: float, col: Color, sivut := 6) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	bt.add(B.cyl(r, r, a.distance_to(b), sivut), Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0), col)


static func _solmu(isa: Node3D, bt: B.Batch, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = bt.commit()
	mi.material_override = B.talo_mat()
	mi.transform = xf
	isa.add_child(mi)
	return mi


## Myymälä lasin takana (nayteikkuna.gdshader): lattia ja katto laatikon keskikohdasta.
## vaihtelu 1 = liikkeen seinä, vyö ja hyllyväli vaihtelevat kortteleittain (Kajaanin keskusta).
static func lasi(lattia := -1.2, katto := 1.5, valo := 0.42, vaihtelu := 0.0) -> ShaderMaterial:
	return B.shader_mat("res://shaders/nayteikkuna.gdshader", {"lattia": lattia, "katto": katto, "valo": valo, "vaihtelu": vaihtelu})


## Näyteikkunan karmi (lasi 2,7 x 2,2 m, keskikohta 1,4 m lattiasta): listat, välipuitteet, vesipelti ja sokkelilevy.
static func ikkunakarmi() -> Mesh:
	var bt := B.Batch.new()
	for sx: float in [-1.0, 1.0]:
		_l(bt, Vector3(0.12, 2.44, 0.12), Vector3(sx * 1.41, 0, 0.03), VALKO)
	for y: float in [1.16, -1.16]:
		_l(bt, Vector3(2.94, 0.12, 0.12), Vector3(0, y, 0.03), VALKO)
	for x: float in [-0.45, 0.45]:
		_l(bt, Vector3(0.055, 2.2, 0.1), Vector3(x, 0, 0.03), VALKO)
	_l(bt, Vector3(2.7, 0.05, 0.1), Vector3(0, 0.62, 0.03), VALKO)
	_l(bt, Vector3(3.0, 0.03, 0.2), Vector3(0, -1.235, 0.09), TERAS, Vector3(0.12, 0, 0))
	return bt.commit()


## Talon ovi (kehys z ulos): karmi, peililehti, kapea lasi, pitkä vedin, potkulevy, postiluukku, kaksi askelmaa, matto,
## lippa kannattimineen ja valaisin.
static func ovi(lippa := true, lehti := Color(0.4, 0.24, 0.13)) -> Mesh:
	var bt := B.Batch.new()
	for sx: float in [-1.0, 1.0]:
		_l(bt, Vector3(0.12, 2.24, 0.12), Vector3(sx * 0.56, 1.12, 0.02), VALKO)
	_l(bt, Vector3(1.24, 0.12, 0.12), Vector3(0, 2.18, 0.02), VALKO)
	_l(bt, Vector3(1.0, 2.12, 0.05), Vector3(0, 1.06, 0), lehti)
	for k in 5:  # vaakapeilit
		_l(bt, Vector3(0.56, 0.3, 0.03), Vector3(-0.17, 0.33 + k * 0.38, 0.03), lehti.lightened(0.09))
		_l(bt, Vector3(0.56, 0.02, 0.034), Vector3(-0.17, 0.49 + k * 0.38, 0.03), lehti.darkened(0.35))
	_l(bt, Vector3(0.3, 1.5, 0.03), Vector3(0.29, 1.2, 0.03), VALKO.darkened(0.1))
	_l(bt, Vector3(0.23, 1.43, 0.04), Vector3(0.29, 1.2, 0.03), Color(0.2, 0.28, 0.33))
	_l(bt, Vector3(0.96, 0.16, 0.04), Vector3(0, 0.12, 0.03), TERAS)
	_l(bt, Vector3(0.26, 0.05, 0.05), Vector3(-0.17, 0.87, 0.04), TERAS)
	_putki(bt, Vector3(0.08, 0.85, 0.1), Vector3(0.08, 1.25, 0.1), 0.014, TERAS)
	for y: float in [0.87, 1.23]:
		_putki(bt, Vector3(0.08, y, 0.03), Vector3(0.08, y, 0.1), 0.01, TERAS)
	_l(bt, Vector3(1.7, 0.5, 1.0), Vector3(0, -0.28, 0.5), BETONI)
	_l(bt, Vector3(2.0, 0.5, 1.5), Vector3(0, -0.44, 0.75), BETONI.darkened(0.08))
	_l(bt, Vector3(0.85, 0.02, 0.5), Vector3(0, -0.02, 0.5), Color(0.16, 0.15, 0.14))
	if lippa:
		_l(bt, Vector3(1.8, 0.05, 1.15), Vector3(0, 2.62, 0.56), Color(0.26, 0.27, 0.29), Vector3(0.09, 0, 0))
		_l(bt, Vector3(1.84, 0.16, 0.05), Vector3(0, 2.56, 1.13), VALKO)
	for sx: float in ([-0.8, 0.8] if lippa else []):
		_l(bt, Vector3(0.05, 0.16, 1.1), Vector3(sx * 1.12, 2.6, 0.57), VALKO, Vector3(0.09, 0, 0))
		_putki(bt, Vector3(sx, 2.12, 0.04), Vector3(sx, 2.56, 0.85), 0.022, VALKO)
	_l(bt, Vector3(0.14, 0.2, 0.12), Vector3(0.82, 1.95, 0.08), Color(1.0, 0.93, 0.74))
	_l(bt, Vector3(0.18, 0.04, 0.16), Vector3(0.82, 2.07, 0.08), TUMMA)
	return bt.commit()


## Liikkeen lasipariovi: alumiinikarmi, kaksi lasilehteä vetimineen, yläikkuna, askelma ja matto.
static func kaupan_ovi() -> Mesh:
	var bt := B.Batch.new()
	var lasi_v := Color(0.17, 0.23, 0.27)
	_l(bt, Vector3(2.0, 2.6, 0.05), Vector3(0, 1.3, 0), lasi_v)
	for x: float in [-1.0, 1.0]:
		_l(bt, Vector3(0.11, 2.66, 0.13), Vector3(x, 1.33, 0.02), VALKO)
	for y: float in [2.13, 2.62]:
		_l(bt, Vector3(2.1, 0.1, 0.13), Vector3(0, y, 0.02), VALKO)
	for sx: float in [-1.0, 1.0]:
		for ex: float in [0.05, 0.9]:
			_l(bt, Vector3(0.09, 2.08, 0.08), Vector3(sx * ex, 1.04, 0.03), TERAS)
		_l(bt, Vector3(0.88, 0.22, 0.08), Vector3(sx * 0.48, 0.12, 0.03), TERAS)
		_l(bt, Vector3(0.8, 0.07, 0.04), Vector3(sx * 0.48, 1.45, 0.03), Color(0.9, 0.9, 0.88))  # huomioteippi
		_putki(bt, Vector3(sx * 0.17, 0.85, 0.12), Vector3(sx * 0.17, 1.35, 0.12), 0.018, TUMMA)
		for y: float in [0.9, 1.3]:
			_putki(bt, Vector3(sx * 0.17, y, 0.04), Vector3(sx * 0.17, y, 0.12), 0.011, TUMMA)
	_l(bt, Vector3(0.2, 0.28, 0.02), Vector3(-0.62, 1.72, 0.04), Color(0.97, 0.95, 0.85))  # aukioloajat
	_l(bt, Vector3(2.8, 0.5, 1.5), Vector3(0, -0.28, 0.75), BETONI)
	_l(bt, Vector3(1.7, 0.02, 0.8), Vector3(0, -0.02, 0.55), Color(0.16, 0.15, 0.14))
	return bt.commit()


const NOUSU := 0.165
const ETENEMA := 0.3


## Maan korkeus oven kehyksessä (0 = oven alareuna).
static func _maa(v: Node3D, xf: Transform3D, x: float, z: float) -> float:
	var q := xf * Vector3(x, 0, z)
	return v.h(q.x, q.z) - xf.origin.y


## Montako askelmaa tasanteen (syvyys syv) reunasta tarvitaan maahan. 0 = tasanne on maan tasossa.
static func porrasmaara(v: Node3D, xf: Transform3D, syv: float) -> int:
	if _maa(v, xf, 0.0, syv + 0.15) > -0.42:
		return 0
	for k in range(1, 14):
		if -0.02 - k * NOUSU - _maa(v, xf, 0.0, syv + k * ETENEMA + 0.15) < 0.2:
			return k
	return 14


## Rinnetalon ovi maan yläpuolella (vaala.gd _ovien_portaat): umpinainen betonitasanne maahan asti, portaat ja kolmesta askelmasta
## alkaen putkikaiteet. Ovimallin omat askelmat (ovi, kaupan_ovi) jäävät tasanteen sisään. Tasannetta ei tehdä, jos ne yltävät maahan.
static func portaat(v: Node3D, ovi_xf: Transform3D, lev: float, syv: float) -> bool:
	var xf := ovi_xf.orthonormalized()
	var alin := 0.0
	for x: float in [-lev / 2.0, 0.0, lev / 2.0]:
		for z: float in [0.1, syv / 2.0, syv]:
			alin = minf(alin, _maa(v, xf, x, z))
	var n := porrasmaara(v, xf, syv)
	if n == 0 and alin > -0.5:
		return false
	var bt := B.Batch.new()
	var body := StaticBody3D.new()
	body.name = "Ovitasanne"
	body.transform = xf
	var kork := -0.02 - alin + 0.15
	_l(bt, Vector3(lev, kork, syv), Vector3(0, -0.02 - kork / 2.0, syv / 2.0), BETONI)
	body.add_child(B.box_shape(Vector3(lev, kork, syv), Vector3(0, -0.02 - kork / 2.0, syv / 2.0)))
	for k in range(1, n + 1):
		var z := syv + (k - 0.5) * ETENEMA
		var yla := -0.02 - k * NOUSU
		var ala := minf(_maa(v, xf, 0.0, z), minf(_maa(v, xf, -0.85, z), _maa(v, xf, 0.85, z))) - 0.15
		if yla > ala:
			_l(bt, Vector3(1.7, yla - ala, ETENEMA), Vector3(0, (yla + ala) / 2.0, z), BETONI.lightened(0.04 if k % 2 == 0 else 0.0))
	if n > 0:  # luiska portaille (CharacterBody ei nouse askelmia)
		var a := Vector3(0, -0.02, syv)
		var b := Vector3(0, -0.02 - (n + 1) * NOUSU, syv + (n + 1) * ETENEMA)
		var cs := B.box_shape(Vector3(1.7, 0.2, a.distance_to(b)))
		var kulma := atan2(a.y - b.y, b.z - a.z)
		cs.transform = Transform3D(Basis(Vector3.RIGHT, kulma), (a + b) / 2.0 - Basis(Vector3.RIGHT, kulma).y * 0.1)
		body.add_child(cs)
	if n >= 3:
		var zl := syv + (n - 0.5) * ETENEMA
		var yl := -0.02 - n * NOUSU
		for s: float in [-1.0, 1.0]:
			var x := s * (lev / 2.0 - 0.06)
			var px := s * 0.79
			_putki(bt, Vector3(px, -0.05, syv - 0.06), Vector3(px, 0.9, syv - 0.06), 0.02, TERAS)
			_putki(bt, Vector3(px, yl - 0.03, zl), Vector3(px, yl + 0.92, zl), 0.02, TERAS)
			_putki(bt, Vector3(x, -0.05, syv - 0.06), Vector3(x, 0.9, syv - 0.06), 0.02, TERAS)
			_putki(bt, Vector3(x, -0.05, 0.14), Vector3(x, 0.9, 0.14), 0.02, TERAS)
			for y: float in [0.45, 0.9]:
				_putki(bt, Vector3(px, y, syv - 0.06), Vector3(px, yl + 0.02 + y, zl), 0.02, TERAS)
				_putki(bt, Vector3(px, y, syv - 0.06), Vector3(x, y, syv - 0.06), 0.02, TERAS)
				_putki(bt, Vector3(x, y, syv - 0.06), Vector3(x, y, 0.14), 0.02, TERAS)
	_solmu(body, bt)
	v.add_child(body)
	return true


## Siitarin pääovi päätyseinässä: kivetty tasanne, tammiset lasipariovet messinkivetimin, valoikkunat, punaiset puoliverhot,
## tolppien varassa seisova harjakattoinen katos, lyhdyt, ruokalista, aukiolokyltti ja kukkatynnyrit. ovi_p = oviaukon
## alareunan keskikohta (v:n kehys), yaw = oven suunta ulos. Ulkoasu on arvio (ovesta ei ole kuvaa).
static func siitari(v: Node3D, ovi_p: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), ovi_p)
	var y0 := -10.0  # tasanne maan yläpuolelle koko alaltaan
	var alin := 10.0
	for x: float in [-2.3, 0.0, 2.3]:
		for z: float in [0.1, 1.4, 2.8]:
			var q := xf * Vector3(x, 0, z)
			var y: float = v.h(q.x, q.z) - ovi_p.y
			y0 = maxf(y0, y)
			alin = minf(alin, y)
	y0 += 0.04
	var n := Node3D.new()
	n.name = "SiitarinOvi"
	n.transform = xf.translated_local(Vector3(0, y0, 0))
	v.add_child(n)
	var bt := B.Batch.new()
	var kerma := Color(0.9, 0.85, 0.72)
	var tammi := Color(0.55, 0.31, 0.14)
	var messinki := Color(0.83, 0.64, 0.26)
	var ruskea := Color(0.3, 0.18, 0.1)
	var h := y0 - alin + 0.35
	_l(bt, Vector3(4.8, h, 3.0), Vector3(0, -h / 2.0, 1.5), Color(0.47, 0.46, 0.44))
	for ix in 8:  # kiveys
		for iz in 5:
			_l(bt, Vector3(0.57, 0.03, 0.57), Vector3(-2.1 + ix * 0.6, 0.002, 0.3 + iz * 0.6), Color(0.6, 0.56, 0.5).darkened(0.05 * ((ix * 7 + iz * 3) % 4)))
	_l(bt, Vector3(1.9, 0.025, 1.0), Vector3(0, 0.025, 0.85), Color(0.13, 0.12, 0.12))
	for k in 9:
		_l(bt, Vector3(1.84, 0.008, 0.03), Vector3(0, 0.04, 0.42 + k * 0.107), Color(0.25, 0.24, 0.23))
	# Karmit: ovipari keskellä, valoikkunat sivuilla ja ylhäällä.
	_l(bt, Vector3(3.34, 2.86, 0.06), Vector3(0, 1.43, 0.0), ruskea.darkened(0.3))
	for x: float in [-1.6, -0.94, 0.94, 1.6]:
		_l(bt, Vector3(0.12, 2.8, 0.14), Vector3(x, 1.4, 0.05), kerma)
	for y: float in [2.27, 2.8]:
		_l(bt, Vector3(3.32, 0.12, 0.14), Vector3(0, y, 0.05), kerma)
	_l(bt, Vector3(3.5, 0.06, 0.24), Vector3(0, 2.89, 0.08), kerma)
	for sx: float in [-1.0, 1.0]:
		_l(bt, Vector3(0.54, 0.75, 0.08), Vector3(sx * 1.27, 0.4, 0.05), tammi)  # valoikkunan umpiosa
		_l(bt, Vector3(0.4, 0.55, 0.1), Vector3(sx * 1.27, 0.42, 0.055), tammi.lightened(0.1))
		_l(bt, Vector3(0.54, 0.07, 0.12), Vector3(sx * 1.27, 0.8, 0.06), kerma)
		# Ovilehti: kehyspuut, alapeili vinorimoin, messinkinen potkulevy ja vedin.
		var cx := sx * 0.44
		for ex: float in [-0.37, 0.37]:
			_l(bt, Vector3(0.13, 2.18, 0.08), Vector3(cx + ex, 1.1, 0.06), tammi)
		for e: Array in [[2.12, 0.14], [0.82, 0.16], [0.13, 0.24]]:
			_l(bt, Vector3(0.66, e[1], 0.08), Vector3(cx, e[0], 0.06), tammi)
		_l(bt, Vector3(0.62, 0.52, 0.04), Vector3(cx, 0.5, 0.05), tammi.darkened(0.15))
		for k in 4:
			_l(bt, Vector3(0.05, 0.42, 0.03), Vector3(cx - 0.21 + k * 0.14, 0.5, 0.075), tammi.lightened(0.12), Vector3(0, 0, sx * 0.5))
		_l(bt, Vector3(0.84, 0.17, 0.012), Vector3(cx, 0.1, 0.106), messinki)
		var hx := sx * 0.13
		_putki(bt, Vector3(hx, 0.92, 0.17), Vector3(hx, 1.5, 0.17), 0.02, messinki, 10)
		for y: float in [0.97, 1.45]:
			_putki(bt, Vector3(hx, y, 0.08), Vector3(hx, y, 0.17), 0.014, messinki, 8)
	# Katos: tolpat betonijaloilla, vinotuet, palkki, harjakatto (kaksi lapetta samasta kulmasta) ja laudoitettu pääty.
	var ps := 2.62   # palkin korkeus
	var zp := 2.55
	var kulma := deg_to_rad(23.0)
	var pl := 2.45   # lappeen vaakamitta harjalta räystäälle
	var harja := ps + 0.2 + 2.15 * tan(kulma)
	for sx: float in [-1.0, 1.0]:
		_l(bt, Vector3(0.3, 0.22, 0.3), Vector3(sx * 2.05, 0.1, zp), BETONI)
		_l(bt, Vector3(0.16, ps, 0.16), Vector3(sx * 2.05, ps / 2.0, zp), ruskea)
		_putki(bt, Vector3(sx * 2.05, 1.95, zp), Vector3(sx * 1.4, ps, zp), 0.05, ruskea, 4)
		_l(bt, Vector3(0.14, 0.2, zp + 0.1), Vector3(sx * 2.05, ps + 0.1, zp / 2.0 + 0.05), ruskea)
		_l(bt, Vector3(0.1, 2.75, 0.1), Vector3(sx * 2.05, 1.37, 0.06), ruskea)
		var kp := Vector3(sx * pl / 2.0, harja - pl / 2.0 * tan(kulma) + 0.09, zp / 2.0 + 0.2)
		_l(bt, Vector3(pl / cos(kulma) + 0.04, 0.07, zp + 0.55), kp, Color(0.2, 0.2, 0.22), Vector3(0, 0, -sx * kulma))
		_l(bt, Vector3(pl / cos(kulma) - 0.02, 0.03, zp + 0.45), kp - Vector3(0, 0.055, 0), Color(0.72, 0.5, 0.28), Vector3(0, 0, -sx * kulma))  # sisäkatto
		for k in 5:  # peltikaton saumat
			_l(bt, Vector3(pl / cos(kulma), 0.035, 0.03), kp + Vector3(-sx * 0.0, 0.05, -1.25 + k * 0.62), Color(0.27, 0.27, 0.29), Vector3(0, 0, -sx * kulma))
		_l(bt, Vector3(pl / cos(kulma) + 0.06, 0.17, 0.05), kp + Vector3(0, -0.02, zp / 2.0 + 0.29), kerma, Vector3(0, 0, -sx * kulma))
	_l(bt, Vector3(4.3, 0.22, 0.16), Vector3(0, ps + 0.11, zp), ruskea)
	for k in 17:  # päädyn pystylaudat harjan alle
		var x := -2.0 + k * 0.25
		var yl := harja - absf(x) * tan(kulma) - ps - 0.2
		if yl > 0.03:
			_l(bt, Vector3(0.24, yl, 0.05), Vector3(x, ps + 0.2 + yl / 2.0, zp), Color(0.42, 0.25, 0.14).lightened(0.05 * (k % 2)))
	# Tuhkakuppi, kukkatynnyrit ja ruokalistakaappi.
	_putki(bt, Vector3(1.75, 0, 0.5), Vector3(1.75, 0.8, 0.5), 0.09, Color(0.33, 0.34, 0.36), 12)
	_putki(bt, Vector3(1.75, 0.8, 0.5), Vector3(1.75, 0.86, 0.5), 0.13, TERAS, 12)
	for sx: float in [-1.0, 1.0]:
		var t := Vector3(sx * 2.05, 0, 2.05)
		bt.add(B.cyl(0.27, 0.23, 0.46, 14), Transform3D(Basis.IDENTITY, t + Vector3(0, 0.23, 0)), Color(0.46, 0.29, 0.15))
		for y: float in [0.1, 0.36]:
			bt.add(B.cyl(0.272, 0.268, 0.04, 14), Transform3D(Basis.IDENTITY, t + Vector3(0, y, 0)), Color(0.2, 0.2, 0.21))
		bt.add(B.cyl(0.24, 0.24, 0.02, 14), Transform3D(Basis.IDENTITY, t + Vector3(0, 0.46, 0)), Color(0.18, 0.13, 0.09))
		for k in 13:
			var a := k * 2.4
			var r := 0.055 * sqrt(float(k)) + 0.01
			var kq := t + Vector3(cos(a) * r, 0.53 + 0.05 * float(k % 3), sin(a) * r)
			bt.add(B.sphere(0.075, 6), Transform3D(Basis.IDENTITY, kq - Vector3(0, 0.05, 0)), Color(0.2, 0.4, 0.16))
			bt.add(B.sphere(0.04, 6), Transform3D(Basis.IDENTITY, kq + Vector3(0, 0.03, 0)), [Color(0.85, 0.12, 0.2), Color(0.95, 0.75, 0.2), Color(0.95, 0.9, 0.92)][k % 3])
	_l(bt, Vector3(0.56, 0.78, 0.09), Vector3(-2.5, 1.55, 0.05), ruskea.darkened(0.2))  # ruokalistakaappi katoksen vieressä
	_l(bt, Vector3(0.47, 0.69, 0.1), Vector3(-2.5, 1.55, 0.05), Color(0.95, 0.93, 0.86))
	for k in 9:
		_l(bt, Vector3(0.36 if k > 0 else 0.24, 0.022 if k > 0 else 0.05, 0.104), Vector3(-2.5, 1.82 - k * 0.062, 0.05), Color(0.25, 0.2, 0.18) if k > 0 else Color(0.6, 0.08, 0.08))
	for sx: float in [-1.0, 1.0]:  # lyhdyt oven kummallakin puolella
		_l(bt, Vector3(0.06, 0.05, 0.16), Vector3(sx * 1.83, 2.12, 0.08), TUMMA)
		_l(bt, Vector3(0.2, 0.04, 0.2), Vector3(sx * 1.83, 2.11, 0.17), TUMMA)
		_l(bt, Vector3(0.16, 0.03, 0.16), Vector3(sx * 1.83, 1.82, 0.17), TUMMA)
	_solmu(n, bt)
	# Lasit: lämmin baarin valo, punaiset puoliverhot; lyhtyjen hehku.
	var lasit := B.Batch.new()
	for sx: float in [-1.0, 1.0]:
		_l(lasit, Vector3(0.62, 1.15, 0.03), Vector3(sx * 0.44, 1.47, 0.05), Color.WHITE)
		_l(lasit, Vector3(0.54, 1.38, 0.03), Vector3(sx * 1.27, 1.52, 0.04), Color.WHITE)
		_l(lasit, Vector3(1.52, 0.42, 0.03), Vector3(sx * 0.77, 2.54, 0.04), Color.WHITE)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.2, 0.2, 0.2)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.7, 0.42)
	gm.emission_energy_multiplier = 0.035
	gm.metallic = 0.8
	gm.roughness = 0.07
	_solmu(n, lasit).material_override = gm
	var verhot := B.Batch.new()
	for sx: float in [-1.0, 1.0]:
		for k in 9:
			_l(verhot, Vector3(0.072, 0.52, 0.02), Vector3(sx * 0.44 - 0.27 + k * 0.0675, 1.17, 0.068), Color(0.6, 0.1, 0.1).darkened(0.25 * (k % 2)))
		for k in 7:
			_l(verhot, Vector3(0.08, 0.56, 0.02), Vector3(sx * 1.27 - 0.23 + k * 0.077, 1.13, 0.058), Color(0.6, 0.1, 0.1).darkened(0.25 * (k % 2)))
		_putki(verhot, Vector3(sx * 0.44 - 0.31, 1.44, 0.07), Vector3(sx * 0.44 + 0.31, 1.44, 0.07), 0.01, messinki)
	_solmu(n, verhot)
	var hehku := B.Batch.new()
	for sx: float in [-1.0, 1.0]:
		_l(hehku, Vector3(0.13, 0.25, 0.13), Vector3(sx * 1.83, 1.96, 0.17), Color.WHITE)
	hehku.add(B.sphere(0.13, 10), Transform3D(Basis.IDENTITY, Vector3(0, harja - 0.28, 1.3)), Color.WHITE)
	_solmu(n, hehku).material_override = B.unshaded(Color(1.0, 0.86, 0.6))
	var kyltti := B.sign_plate(n, "BAARI · RAVINTOLA", Color(0.55, 0.05, 0.06), Color(1.0, 0.92, 0.6), 0.34, 40, Color(0.9, 0.72, 0.3), "funkis", {"yksi": true})
	kyltti.position = Vector3(0, ps + 0.01 + float(kyltti.get_meta("height")) / 2.0, zp + 0.08 + Kyltit.seinasta(kyltti))  # palkin etupinnassa
	var auki := B.sign_plate(n, "AVOINNA 11–02\nPizza · Karaoke · Tanssit", Color(0.13, 0.1, 0.08), Color(0.98, 0.9, 0.7), 0.17, 24, Color(0.83, 0.64, 0.26), "cooper", {"yksi": true})
	Kyltit.skaalaa(auki, 0.9)
	auki.position = Vector3(2.15 + float(auki.get_meta("width")) * 0.45, 1.65, 0.02 + Kyltit.seinasta(auki))  # lyhdyn ja seinätolpan vieressä
	# Katoksen tolpat ja tynnyrit: ei läpi kävelyä. Tasanteelle noustaan loivia reunoja (katkaistu pyramidi, ei porrasta).
	var body := StaticBody3D.new()
	n.add_child(body)
	var tasanne := ConvexPolygonShape3D.new()
	var tp := PackedVector3Array()
	for e: Array in [[0.0, 0.02], [1.1, -h + 0.3]]:
		for x: float in [-2.4 - e[0], 2.4 + e[0]]:
			for z: float in [0.0, 3.0 + e[0]]:
				tp.append(Vector3(x, e[1], z))
	tasanne.points = tp
	var tcs := CollisionShape3D.new()
	tcs.shape = tasanne
	body.add_child(tcs)
	for sx: float in [-1.0, 1.0]:
		body.add_child(B.box_shape(Vector3(0.45, 2.6, 0.9), Vector3(sx * 2.05, 1.3, 2.3)))


## S-market, Kolehmaisentie 1 (OSM 225699565). Esikuva: Commons Kolehmaisentie_1_Vaala_0972-1-2.jpg (2019): valkoinen
## levyseinä, vinosti nouseva katto ja 2,4 m:n räystäs punaruskeiden liimapuupilarien varassa, siniset ristisiteet ja
## liitoslevyt, pilarien takana lasinauha tummin puittein, ovet kummassakin päässä puukatosten alla, katolla sininen S-MARKET ja
## seinän vieressä ostoskärrykatos ja penkit. Kylttien kampanjakuvat (2019) on jätetty pois.
## a, b = julkisivun nurkat ulkoa katsottuna vasemmalta oikealle, base = lattian taso, hh = seinän korkeus.
static func smarket(v: Node3D, a: Vector2, b: Vector2, base: float, hh: float) -> void:
	var ex := (b - a).normalized()
	var L := a.distance_to(b)
	var ulos := Vector2(-ex.y, ex.x)  # X × ... : Z = X:n oikealla puolella (Y ylös)
	var c := (a + b) / 2.0
	var n := Node3D.new()
	n.name = "S-market"
	n.transform = Transform3D(Basis(Vector3(ex.x, 0, ex.y), Vector3.UP, Vector3(ulos.x, 0, ulos.y)), Vector3(c.x, base, c.y))
	v.add_child(n)
	var maa := func(x: float, z: float) -> float:
		var q := n.transform * Vector3(x, 0, z)
		return v.h(q.x, q.z) - base
	var bt := B.Batch.new()
	var puu := Color(0.5, 0.2, 0.12)
	var sini := Color(0.1, 0.3, 0.68)
	var levy := Color(0.93, 0.92, 0.89)
	var hl := L / 2.0
	var zp := 1.9  # pilarilinja
	var nousu := 0.9 / L  # katto nousee vasemmalle (kuva)
	var ka := func(x: float) -> float: return hh + 0.75 - (x + hl) * nousu  # katon alapinta
	# Seinäpaneeli julkisivussa ja sen vaakasaumat, sokkeli.
	_l(bt, Vector3(L, hh, 0.08), Vector3(0, hh / 2.0, 0.05), levy)
	for y: float in [3.05, 4.1, 5.15, 6.2]:
		if y < hh:
			_l(bt, Vector3(L, 0.025, 0.09), Vector3(0, y, 0.05), levy.darkened(0.16))
	_l(bt, Vector3(L + 0.06, 1.2, 0.12), Vector3(0, -0.28, 0.06), BETONI)
	# Katto: levy, valkoinen otsa, palkki pilarien päällä ja orret.
	var kk := atan(nousu)
	_l(bt, Vector3(L + 2.4, 0.16, 5.4), Vector3(0, ka.call(0.0) + 0.3, -0.1), Color(0.3, 0.3, 0.32), Vector3(0, 0, -kk))
	_l(bt, Vector3(L + 2.44, 0.2, 0.08), Vector3(0, ka.call(0.0) + 0.3, 2.62), Color(0.95, 0.95, 0.95), Vector3(0, 0, -kk))
	_l(bt, Vector3(L + 1.6, 0.34, 0.2), Vector3(0, ka.call(0.0) - 0.05, zp), puu, Vector3(0, 0, -kk))
	_l(bt, Vector3(L, 1.0, 0.1), Vector3(0, ka.call(0.0) - 0.25, 0.03), levy, Vector3(0, 0, -kk))
	var orsia := int(L / 0.9)
	for k in orsia + 1:
		var x := -hl - 0.6 + k * (L + 1.2) / orsia
		_l(bt, Vector3(0.07, 0.17, 2.6), Vector3(x, ka.call(x) + 0.15, 1.3), puu.lightened(0.1))
	# Pilarit, liitoslevyt ja ristisiteet.
	var px: Array[float] = []
	for k in 7:
		px.append(-hl + 1.3 + k * (L - 2.0) / 6.0)
	var body := StaticBody3D.new()
	n.add_child(body)
	for k in 7:
		var x := px[k]
		var y1: float = ka.call(x) - 0.2
		var y0: float = maa.call(x, zp) - 0.1
		bt.add(B.cyl(0.13, 0.13, y1 - y0, 12), Transform3D(Basis.IDENTITY, Vector3(x, (y0 + y1) / 2.0, zp)), puu)
		bt.add(B.cyl(0.18, 0.18, 0.25, 10), Transform3D(Basis.IDENTITY, Vector3(x, y0 + 0.15, zp)), BETONI)
		body.add_child(B.box_shape(Vector3(0.3, 3.0, 0.3), Vector3(x, 1.3, zp)))
		for y: float in [1.45, y1 - 0.45]:
			_l(bt, Vector3(0.3, 0.3, 0.03), Vector3(x, y, zp + 0.13), sini, Vector3(0, 0, PI / 4.0))
		if k < 6:
			var x2 := px[k + 1]
			var y2: float = ka.call(x2) - 0.65
			_putki(bt, Vector3(x, 1.45, zp + 0.13), Vector3(x2, y2, zp + 0.13), 0.014, sini)
			_putki(bt, Vector3(x, y1 - 0.45, zp + 0.13), Vector3(x2, 1.45, zp + 0.13), 0.014, sini)
			_l(bt, Vector3(0.14, 0.14, 0.03), Vector3((x + x2) / 2.0, (1.45 * 2.0 + y1 - 0.45 + y2) / 4.0, zp + 0.13), sini, Vector3(0, 0, PI / 4.0))
	# Lasinauha pilarien takana.
	var g0 := px[1] + 0.2
	var g1 := px[5] - 0.6
	var ga := 0.62
	var gy := 4.0
	var gc := Vector3((g0 + g1) / 2.0, (ga + gy) / 2.0, 0.1)
	var lm := MeshInstance3D.new()
	lm.mesh = B.boxm(Vector3(g1 - g0, gy - ga, 0.05))
	lm.material_override = lasi(-gc.y, 4.2 - gc.y, 0.5)
	lm.position = gc
	n.add_child(lm)
	var puite := Color(0.1, 0.13, 0.13)
	var nv := int((g1 - g0) / 1.45)
	for k in nv + 1:
		_l(bt, Vector3(0.07, gy - ga, 0.09), Vector3(lerpf(g0, g1, float(k) / nv), gc.y, 0.12), puite)
	for y: float in [ga, 1.5, 2.8, gy]:
		_l(bt, Vector3(g1 - g0 + 0.07, 0.07, 0.09), Vector3(gc.x, y, 0.12), puite)
	_l(bt, Vector3(g1 - g0 - 0.05, 0.36, 0.06), Vector3(gc.x, 1.05, 0.13), sini)  # sininen teippaus ja keltainen raita
	_l(bt, Vector3(g1 - g0 - 0.05, 0.1, 0.062), Vector3(gc.x, 0.8, 0.13), Color(0.98, 0.84, 0.1))
	# Sisäänkäynnit: tummapuitteiset lasiparit puukatoksen alla; vasemmalla pääovet, oikealla pieni ovi.
	for o: Array in [[[px[0] + 1.6, px[0] + 4.0], px[0] - 0.3, px[1] + 0.3], [[px[6] - 2.4], px[5] - 0.2, px[6] + 0.3]]:
		var cx: float = (o[1] + o[2]) / 2.0
		_l(bt, Vector3(o[2] - o[1], 0.42, 1.7), Vector3(cx, 3.0, 0.95), puu)
		_l(bt, Vector3(o[2] - o[1] + 0.1, 0.05, 1.8), Vector3(cx, 3.23, 0.95), Color(0.3, 0.3, 0.32))
		for dx: float in o[0]:
			_l(bt, Vector3(1.95, 2.45, 0.1), Vector3(dx, 1.2, 0.1), puite)
			for sx: float in [-0.46, 0.46]:
				var dl := MeshInstance3D.new()
				dl.mesh = B.boxm(Vector3(0.82, 2.1, 0.04))
				dl.material_override = lasi(-1.2, 2.9, 0.5)
				dl.position = Vector3(dx + sx, 1.2, 0.15)
				n.add_child(dl)
				_putki(bt, Vector3(dx + sx * 0.2, 0.9, 0.22), Vector3(dx + sx * 0.2, 1.4, 0.22), 0.016, TERAS)
				_l(bt, Vector3(0.8, 0.1, 0.03), Vector3(dx + sx, 1.45, 0.17), sini)
			var my: float = maxf(maa.call(dx, 1.0), -0.4)
			_l(bt, Vector3(2.6, 0.5, 2.0), Vector3(dx, minf(my + 0.05, 0.0) - 0.23, 1.1), BETONI)
			_l(bt, Vector3(1.6, 0.03, 0.9), Vector3(dx, minf(my + 0.05, 0.0) + 0.03, 0.75), Color(0.15, 0.15, 0.15))
	for x: float in [px[0] + 2.8, px[5] + 0.7]:  # siniset roska-astiat
		var ry: float = maa.call(x, 0.5)
		bt.add(B.cyl(0.2, 0.2, 0.7, 12), Transform3D(Basis.IDENTITY, Vector3(x, ry + 0.45, 0.45)), sini)
	for x: float in [px[3] - 0.8, px[4] + 2.9]:  # penkit
		var by: float = maa.call(x, 0.9)
		for z: float in [0.65, 0.82, 0.99]:
			_l(bt, Vector3(1.9, 0.045, 0.13), Vector3(x, by + 0.45, z), Color(0.4, 0.13, 0.1))
		for y: float in [0.68, 0.84]:
			_l(bt, Vector3(1.9, 0.12, 0.04), Vector3(x, by + y, 0.55), Color(0.4, 0.13, 0.1))
		for sx: float in [-0.8, 0.8]:
			_l(bt, Vector3(0.05, 0.9, 0.05), Vector3(x + sx, by + 0.45, 0.56), TUMMA)
			_l(bt, Vector3(0.05, 0.45, 0.05), Vector3(x + sx, by + 0.22, 1.0), TUMMA)
	# Ostoskärrykatos pilarien edessä: teräskehikko, kirkas kaarikatto ja kärryrivi.
	var kx := (px[1] + px[2]) / 2.0 + 1.4
	var ky: float = maa.call(kx, 3.2)
	for sx: float in [-2.0, 0.0, 2.0]:
		for z: float in [2.4, 4.0]:
			_putki(bt, Vector3(kx + sx, ky, z), Vector3(kx + sx, ky + 2.0, z), 0.03, TERAS)
		_putki(bt, Vector3(kx + sx, ky + 2.0, 2.4), Vector3(kx + sx, ky + 2.25, 3.2), 0.025, TERAS)
		_putki(bt, Vector3(kx + sx, ky + 2.25, 3.2), Vector3(kx + sx, ky + 2.0, 4.0), 0.025, TERAS)
	for z: float in [2.4, 4.0]:
		for y: float in [0.5, 2.0]:
			_putki(bt, Vector3(kx - 2.0, ky + y, z), Vector3(kx + 2.0, ky + y, z), 0.022, TERAS)
	for s: float in [-1.0, 1.0]:
		_l(bt, Vector3(4.2, 0.02, 0.86), Vector3(kx, ky + 2.14, 3.2 + s * 0.4), Color(0.72, 0.78, 0.82), Vector3(s * 0.3, 0, 0))
	for k in 9:  # sisäkkäiset kärryt
		var qx := kx - 1.5 + k * 0.3
		for z: float in [2.95, 3.45]:
			_putki(bt, Vector3(qx, ky + 0.55, z), Vector3(qx + 0.12, ky + 0.98, z), 0.012, TERAS, 4)
			_putki(bt, Vector3(qx, ky + 0.12, z), Vector3(qx + 0.1, ky + 0.55, z), 0.012, TERAS, 4)
		for y: float in [0.6, 0.72, 0.84]:
			_putki(bt, Vector3(qx + 0.03, ky + y, 2.95), Vector3(qx + 0.03, ky + y, 3.45), 0.008, TERAS, 4)
		_putki(bt, Vector3(qx + 0.12, ky + 0.99, 2.9), Vector3(qx + 0.12, ky + 0.99, 3.5), 0.02, sini, 6)
	body.add_child(B.box_shape(Vector3(4.1, 1.2, 1.7), Vector3(kx, ky + 0.6, 3.2)))
	# Kattomainos telineellä.
	var my2: float = ka.call(-hl + 5.5) + 1.9
	for k in 5:
		_putki(bt, Vector3(-hl + 2.4 + k * 1.6, my2 - 1.7, 1.6), Vector3(-hl + 2.4 + k * 1.6, my2 + 0.2, 1.6), 0.03, TERAS)
	_solmu(n, bt)
	var iso := Ketjumerkit.kotelo(n, "s-market", 2.0, {"merkki": 0.6, "syv": 0.2})
	iso.position = Vector3(-hl + 5.6, my2 - 0.15, 1.6)
	Kyltit.tolppaan(iso, 0.03, [-3.2, -1.6, 0.0, 1.6, 3.2])  # telineen tolpat
	# Keltainen kyltti pääoven puukatoksen otsaan ja aukioloajat pääovien väliin seinään: lasinauha jää vapaaksi.
	var pieni := Ketjumerkit.kilpi(n, "s-market", 0.38, {"pohja": Color(0.98, 0.84, 0.1), "ruuvit": 0.0})
	pieni.position = Vector3((px[0] + px[1]) / 2.0, 3.0, 1.8 + Kyltit.seinasta(pieni))
	var ajat := B.sign_plate(n, "MA–PE\n9–20\nLA\n9–18", Color(0.98, 0.84, 0.1), sini, 0.13, 20, sini, "lihava", {"laji": Kyltit.EMALI})
	Kyltit.skaalaa(ajat, 0.4 / float(ajat.get_meta("width")))  # ovien väli 0,45 m
	ajat.position = Vector3(px[0] + 2.8, 1.65, 0.09 + Kyltit.seinasta(ajat))
