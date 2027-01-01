extends RefCounted
## Paapelin mökin ulkokuori yhtenä verkkona (rakennus.gdshader): paneeliseinät, nurkka- ja vuorilaudat, ikkunoiden ja ovien karmit,
## poimupeltikatto otsalautoineen, kuistin loiva katos ruoteineen ja palkkeineen, kansi, kaide, portaat, harkko- ja lautasokkeli,
## ränni syöksytorvineen ja piippu. Törmäykset, lasit ja pelipaikat ovat mokki.gd:ssä (_build_cottage).
## Kehys = mökin runko: -Z kuisti (järvi), +Z tien puoli, x-akseli harjan suunta, y 0 = lattiatason maa.

const B := preload("res://scripts/build.gd")

const VALKO := Color(0.86, 0.86, 0.82)
const SEINA := Color(0.29, 0.195, 0.13)
const KANSI := Color(0.60, 0.49, 0.36)
const RAAKA := Color(0.66, 0.54, 0.38)
const ALUSTA := Color(0.36, 0.29, 0.22)
const BETONI := Color(0.62, 0.62, 0.59)
const PELTI := Color(0.50, 0.51, 0.53)
const RANNI := Color(0.44, 0.45, 0.47)
const PIIPPU := Color(0.15, 0.15, 0.16)

const POIMU := 0.19  # peltikaton poimun leveys ja korkeus (m)
const POIMU_K := 0.024

var st := SurfaceTool.new()
var siemen0 := 0.0  # syiden paikan lisäys: samassa kohdassa olevat irtolankut (lankku) eivät ole kopioita


func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


## Monikulmio (viuhka) tasossa: s0 ja p0 = UV:n nollakohdat, poikki ja pitkin = laudan suunnat.
func taso(pisteet: Array[Vector3], n: Vector3, poikki: Vector3, pitkin: Vector3, nolla: Vector3, vari: Color, lev: float, pinta: float, uv0 := Vector2.ZERO, ala := Color.TRANSPARENT, ala_y := -INF) -> void:
	for i in range(1, pisteet.size() - 1):
		var q: Array[Vector3] = [pisteet[0], pisteet[i], pisteet[i + 1]]
		if (q[1] - q[0]).cross(q[2] - q[0]).dot(n) > 0.0:  # etupuoli n:n suuntaan
			q.reverse()
		for p in q:
			st.set_normal(n)
			st.set_tangent(Plane(poikki, 1.0))
			st.set_uv(Vector2((p - nolla).dot(poikki), (p - nolla).dot(pitkin)) + uv0)
			st.set_uv2(Vector2(lev, pinta))
			var v := vari
			if ala.a > 0.0 and p.y <= ala_y:
				v = Color(ala.r, ala.g, ala.b, vari.a)
			st.set_color(v)
			st.add_vertex(p)


## Laatikko, jonka laudat kulkevat akselin k (0 = x, 1 = y, 2 = z) suuntaan. lev 0 = yksi lauta, muuten pinta jaetaan lautoihin, joiden
## välissä on rako. pohja: sävy laatikon alareunassa (maan kostuttama sokkeli).
func laatikko(c: Vector3, koko: Vector3, vari: Color, pinta := 0.0, lev := 0.0, rako := 0.006, k := -1, kierto := Basis.IDENTITY, pohja := Color.TRANSPARENT) -> void:
	if k < 0:
		k = koko.max_axis_index()
	var h := koko * 0.5
	var siemen := fposmod(sin(c.dot(Vector3(12.9, 78.2, 37.7)) + siemen0) * 4375.8, 1.0)
	var uv0 := Vector2(siemen * 3.0, siemen * 7.0) if lev <= 0.0 else Vector2(0, siemen * 3.0)
	var v := Color(vari.r, vari.g, vari.b, rako / 0.04)
	for a in 3:
		var u := (a + 1) % 3
		var w := (a + 2) % 3
		var pit := k if k != a else u
		var poi := w if pit == u else u
		for sg: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[a] = sg
			var ps: Array[Vector3] = []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[a] = sg * h[a]
				p[u] = q.x * h[u]
				p[w] = q.y * h[w]
				ps.append(c + kierto * p)
			var e1 := Vector3.ZERO
			e1[poi] = 1.0
			var e2 := Vector3.ZERO
			e2[pit] = 1.0
			var l := lev if k != a and koko[poi] > lev * 1.5 else 0.0
			# Pystylaudoitus alkaa rungon nollakohdasta, joten vierekkäisten seinäpalojen laudat osuvat kohdakkain.
			taso(ps, kierto * n, kierto * e1, kierto * e2, Vector3(0, c.y - h.y, 0) if lev > 0.0 and k == 1 else c - kierto * h, v, l, pinta, uv0, pohja, c.y - h.y + 0.001)


## Lauta tai palkki pisteestä a pisteeseen b (keskilinja); leveys sivusuuntaan (poikki b - a ja ylos), paksuus ylos-suuntaan.
func palkki(a: Vector3, b: Vector3, leveys: float, paksuus: float, ylos: Vector3, vari: Color, pinta := 0.0) -> void:
	var x := (b - a).normalized()
	var z := x.cross(ylos).normalized()
	laatikko((a + b) * 0.5, Vector3(a.distance_to(b), paksuus, leveys), vari, pinta, 0.0, 0.0, 0, Basis(x, z.cross(x), z))


func putki(pisteet: Array[Vector3], r: float, vari: Color) -> void:
	var v := Color(vari.r, vari.g, vari.b, 0.0)
	for i in pisteet.size() - 1:
		var x := (pisteet[i + 1] - pisteet[i]).normalized()
		var e := x.cross(Vector3.BACK if absf(x.z) < 0.9 else Vector3.UP).normalized()
		var f := x.cross(e)
		for j in 8:
			var d0 := e * cos(TAU * j / 8.0) + f * sin(TAU * j / 8.0)
			var d1 := e * cos(TAU * (j + 1) / 8.0) + f * sin(TAU * (j + 1) / 8.0)
			var jatko := x * r * 0.35  # mutkassa pätkät limittyvät
			var ps: Array[Vector3] = [pisteet[i] - jatko + d0 * r, pisteet[i] - jatko + d1 * r, pisteet[i + 1] + jatko + d1 * r, pisteet[i + 1] + jatko + d0 * r]
			taso(ps, (d0 + d1).normalized(), d1.cross(x), x, pisteet[i], v, 0.0, -2.0)


## Poimupellin lape: yläreuna a ja alareuna b (z, y) pellin aallon pohjassa, x0..x1 harjan suunnassa. Alla laudoitus, jonka näkee räystäältä.
func lape(x0: float, x1: float, a: Vector2, b: Vector2) -> void:
	var alas := Vector3(0, b.y - a.y, b.x - a.x)
	var pituus := alas.length()
	alas /= pituus
	var n := alas.cross(Vector3.RIGHT)
	if n.y < 0.0:
		n = -n
	var ala := Vector3(0, a.y, a.x)
	var x := x0
	var profiili: Array[Vector2] = []
	while x < x1 - 0.001:
		for q: Vector2 in [Vector2(0.0, 0.0), Vector2(0.42, 0.0), Vector2(0.56, 1.0), Vector2(0.86, 1.0)]:
			profiili.append(Vector2(minf(x + q.x * POIMU, x1), q.y * POIMU_K))
		x += POIMU
	profiili.append(Vector2(x1, 0.0))
	var v := Color(PELTI.r, PELTI.g, PELTI.b, 0.0)
	for i in profiili.size() - 1:
		var p := profiili[i]
		var q := profiili[i + 1]
		if q.x - p.x < 0.0005:
			continue
		var p0 := ala + Vector3.RIGHT * p.x + n * p.y
		var p1 := ala + Vector3.RIGHT * q.x + n * q.y
		var nn := (p1 - p0).normalized().cross(alas)
		if nn.dot(n) < 0.0:
			nn = -nn
		taso([p0, p1, p1 + alas * pituus, p0 + alas * pituus], nn, Vector3.RIGHT, alas, Vector3(x0, a.y, a.x), v, 0.0, -2.0)
	# Ruodelaudoitus pellin alla.
	var kulma := Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n))
	laatikko(ala + Vector3.RIGHT * (x0 + x1) * 0.5 + alas * (pituus - 0.02) * 0.5 - n * 0.022, Vector3(x1 - x0 - 0.02, 0.04, pituus - 0.02), RAAKA.darkened(0.12), 0.75, 0.12, 0.012, 0, kulma)


## Karmi ja vuorilaudat aukon w x h ympärille seinällä: n = seinästä ulos (±z), c = aukon keskikohta seinän pinnassa.
func karmi(c: Vector3, n: Vector3, w: float, h: float, vuori: float, puite: bool, penkki := true, vari := VALKO) -> void:
	var t := 0.05
	var kk := c + n * t * 0.5
	for sx: float in [-1.0, 1.0]:
		laatikko(kk + Vector3(sx * (w + vuori) * 0.5, 0, 0), Vector3(vuori, h + 0.002, t), vari)
	laatikko(kk + Vector3(0, (h + vuori) * 0.5, 0) + n * 0.004, Vector3(w + vuori * 2.0 + 0.03, vuori, t + 0.008), vari)
	if penkki:
		laatikko(kk + Vector3(0, -(h + vuori) * 0.5, 0), Vector3(w + vuori * 2.0, vuori, t), vari)
		var kulma := 0.2 * n.z
		laatikko(c + n * 0.055 + Vector3(0, -h * 0.5 + 0.004, 0), Vector3(w + 0.05, 0.012, 0.13), vari, -2.0, 0.0, 0.0, 0, Basis(Vector3.RIGHT, kulma))  # vesipelti
	# Puite: kapeampi kehys lasin reunassa ja pystyjako keskellä (kaksiruutuinen kuten sisällä, mokki_interior.gd).
	var pu := 0.038
	for sx: float in [-1.0, 1.0]:
		laatikko(c + n * 0.018 + Vector3(sx * (w - pu) * 0.5, 0, 0), Vector3(pu, h, 0.036), vari.darkened(0.05))
	for sy: float in [-1.0, 1.0]:
		laatikko(c + n * 0.018 + Vector3(0, sy * (h - pu) * 0.5, 0), Vector3(w - pu * 2.0, pu, 0.035), vari.darkened(0.05))
	if puite:
		laatikko(c + n * 0.018 + Vector3(0, 0, 0), Vector3(0.05, h - pu * 2.0, 0.036), vari.darkened(0.05))


## Irtolankku omana solmunaan (laiturin ja lauteiden korjaus): sama puupinta kuin mökin kuistilla.
static func lankku(isa: Node3D, koko: Vector3, vari: Color, siemen: int, pinta := 0.85) -> MeshInstance3D:
	var u: RefCounted = new()
	u.siemen0 = siemen * 1.37
	u.laatikko(Vector3.ZERO, koko, vari, pinta)
	return u.valmis(isa)


## Solmun suorat laatikkolapset, jotka ovat puun värisiä (ruskea perusmateriaali, ei viittauksia eikä näkyvyysrajoja), yhdeksi
## verkoksi puupinnalla: terassit, portaat, penkit ja kehikot. harmaat = myös harmaantuneet laudat (laavu, tynnyrisauna), mustat eivät.
## Muut lapset jäävät ennalleen. Palauttaa muutettujen määrän.
static func puuksi(isa: Node3D, pinta := 0.85, harmaat := false) -> int:
	var u: RefCounted = new()
	var n := 0
	for c in isa.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not (mi.mesh is BoxMesh) or mi.visibility_range_end > 0.0 or mi.get_child_count() > 0:
			continue
		var m := mi.material_override as StandardMaterial3D
		if m == null or m.emission_enabled or m.albedo_texture != null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var v := m.albedo_color
		if (v.r < v.g or v.g < v.b or v.r < 0.15) if harmaat else (v.r < v.g * 1.08 or v.g < v.b * 1.12):
			continue
		u.laatikko(mi.position, (mi.mesh as BoxMesh).size, v, pinta, 0.0, 0.0, -1, mi.basis)
		mi.free()
		n += 1
	if n > 0:
		u.valmis(isa)
	return n


func valmis(body: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Ulkokuori"
	mi.mesh = st.commit()
	mi.material_override = B.shader_mat("res://shaders/rakennus.gdshader")
	body.add_child(mi)
	return mi


## Kameran väistökatto lappeen kohdalle (build.gd kamerakatto).
static func _kamerakatto(body: Node3D, x: float, a: Vector2, b: Vector2) -> void:
	var alue := B.kamerakatto(body, Vector3(x * 2.0, 0.08, a.distance_to(b)), Vector3(0, (a.y + b.y) * 0.5, (a.x + b.x) * 0.5))
	var alas := Vector3(0, b.y - a.y, b.x - a.x).normalized()
	var n := alas.cross(Vector3.RIGHT)
	if n.y < 0.0:
		n = -n
	alue.basis = Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n))


## Koko ulkokuori. m: l, d, found_h, wall_h, rise, porch_d, notch, low, nlow (sokkelin alareuna talon ja loven kohdalla), wash_x, foot, steps,
## step_h (portaat) ja gutter_up. Mitat ovat mokki.gd:n, joten törmäykset ja pelipaikat täsmäävät.
func mokki(body: Node3D, m: Dictionary) -> void:
	var l: float = m.l
	var d: float = m.d
	var fh: float = m.found_h
	var wh: float = m.wall_h
	var notch: Vector2 = m.notch
	var nx := -l / 2.0 + notch.x  # loven kulma
	var y0 := fh + wh
	var hd := d / 2.0
	var ulko_z: float = -hd - m.porch_d  # kuistin ulkoreuna
	var maa := Color(0.23, 0.20, 0.15)  # sokkelin alareuna: roiskevesi ja sammal
	# Seinät ja loven yläpuolinen kaista katon alle.
	var osat := [[Vector3(notch.x / 2.0, 0, 0), Vector3(l - notch.x, 0, d)], [Vector3(-l / 2.0 + notch.x / 2.0, 0, notch.y / 2.0), Vector3(notch.x, 0, d - notch.y)]]
	for part: Array in osat:
		laatikko(Vector3(part[0].x, fh + wh / 2.0, part[0].z), Vector3(part[1].x, wh, part[1].z), SEINA, 0.12, 0.145, 0.009, 1)
		# Sokkeli: tummat laudat, joiden välissä vaaleat harkkopilarit.
		laatikko(Vector3(part[0].x, (fh + m.low) / 2.0, part[0].z), Vector3(part[1].x - 0.06, fh - m.low, part[1].z - 0.06), ALUSTA, 0.85, 0.13, 0.014, 1, Basis.IDENTITY, maa)
	laatikko(Vector3(0, y0 + 0.13, -hd + 0.04), Vector3(l, 0.30, 0.08), SEINA, 0.12, 0.145, 0.009, 1)
	laatikko(Vector3(-l / 2.0 + notch.x / 2.0, y0 + 0.01, -hd + notch.y / 2.0), Vector3(notch.x, 0.03, notch.y), RAAKA, 0.6, 0.12, 0.006, 0)
	for x: float in [-l / 2.0 + 0.2, -1.6, 1.5, l / 2.0 - 0.2]:
		laatikko(Vector3(x, (fh + m.low) / 2.0, hd - 0.10), Vector3(0.4, fh - m.low, 0.2), BETONI, -1.0, 0.0, 0.0, 1, Basis.IDENTITY, maa.lightened(0.15))
	for sx: float in [-1.0, 1.0]:
		laatikko(Vector3(sx * (l / 2.0 - 0.10), (fh + m.low) / 2.0, 0.3), Vector3(0.2, fh - m.low, 0.4), BETONI, -1.0, 0.0, 0.0, 1, Basis.IDENTITY, maa.lightened(0.15))
	# Nurkkalaudat ja seinän alareunan vesilista.
	var nurkka := SEINA.lightened(0.05)
	for q: Vector2 in [Vector2(l / 2.0, hd), Vector2(-l / 2.0, hd), Vector2(l / 2.0, -hd), Vector2(nx, -hd), Vector2(-l / 2.0, -hd + notch.y)]:
		var sis := Vector2(-signf(q.x) if absf(q.x) > l / 2.0 - 0.01 else 1.0, -signf(q.y)) * (0.065 - 0.02)
		laatikko(Vector3(q.x + sis.x, y0 - wh / 2.0, q.y + sis.y), Vector3(0.13, wh - 0.004, 0.13), nurkka, 0.12)
	laatikko(Vector3(0, fh + 0.03, hd + 0.012), Vector3(l + 0.05, 0.10, 0.03), nurkka, 0.12)
	laatikko(Vector3(l / 2.0 + 0.012, fh + 0.03, 0), Vector3(0.03, 0.10, d + 0.04), nurkka, 0.12)
	laatikko(Vector3(-l / 2.0 - 0.012, fh + 0.03, notch.y / 2.0), Vector3(0.03, 0.10, d - notch.y + 0.04), nurkka, 0.12)
	# Katto: takalape räystäälle, etulape kuistin katoksen alle ja loivempi katos kuistin yli.
	var kx := l / 2.0 + 0.5
	var k: float = m.rise / hd
	var harja := Vector2(0, y0 + m.rise + 0.05)
	var taka := Vector2(hd + 0.30, harja.y - k * (hd + 0.30))
	var taite := Vector2(-1.7, harja.y - k * 1.7)
	var etu := Vector2(ulko_z - 0.30, y0 + 0.125)
	lape(-kx, kx, harja, taka)
	lape(-kx, kx, harja, taite + Vector2(-0.12, -0.12 * k))
	lape(-kx, kx, taite + Vector2(0, 0.012), etu)
	for q: Array in [[harja, taka], [harja, taite], [taite, etu]]:
		_kamerakatto(body, kx, q[0], q[1])
	# Päätykolmio: valkoinen pystylaudoitus, kuistin puolella katoksen alle.
	for sx: float in [-1.0, 1.0]:
		var px := sx * (l / 2.0 + 0.02)
		var kohta := func(z: float, y: float) -> Vector3: return Vector3(px, y, z)
		var paaty: Array[Vector3] = [kohta.call(0.0, y0 + m.rise), kohta.call(hd, y0), kohta.call(-hd, y0), kohta.call(-hd, y0 + 0.24), kohta.call(-1.7, y0 + m.rise - k * 1.7)]
		taso(paaty, Vector3(sx, 0, 0), Vector3.BACK, Vector3.UP, Vector3(px, y0, -hd), Color(VALKO.r, VALKO.g, VALKO.b, 0.2), 0.12, 0.0)
		laatikko(Vector3(px + sx * 0.012, y0 + 0.01, 0), Vector3(0.03, 0.09, d + 0.06), VALKO)
		# Otsalaudat lappeiden päissä ja niiden päällä kapea pellitys.
		for q: Array in [[harja + Vector2(0, 0.0), taka], [harja, taite], [taite, etu]]:
			var a := Vector3(sx * (kx + 0.012), q[0].y - 0.055, q[0].x)
			var b := Vector3(sx * (kx + 0.012), q[1].y - 0.055, q[1].x)
			var suunta := (b - a).normalized()
			var yl := Vector3.RIGHT.cross(suunta)
			yl = yl if yl.y > 0.0 else -yl
			palkki(a - suunta * 0.01, b + suunta * 0.01, 0.024, 0.16, yl, VALKO)
			palkki(a + yl * 0.088 - Vector3(sx * 0.02, 0, 0), b + yl * 0.088 - Vector3(sx * 0.02, 0, 0), 0.09, 0.012, yl, PELTI, -2.0)
	# Harjapelti, räystäiden otsalaudat.
	for sz: float in [-1.0, 1.0]:
		var alas := Vector3(0, -k, sz).normalized()
		var n := Vector3(0, 1, sz * k).normalized()
		var h0 := Vector3(0, harja.y + 0.012, 0) + n * POIMU_K
		palkki(h0 + alas * 0.08 + Vector3(-kx - 0.02, 0, 0), h0 + alas * 0.08 + Vector3(kx + 0.02, 0, 0), 0.17, 0.006, n, PELTI.darkened(0.06), -2.0)
	laatikko(Vector3(0, taka.y - 0.075, taka.x - 0.02), Vector3(kx * 2.0, 0.11, 0.022), VALKO)
	laatikko(Vector3(0, etu.y - 0.07, etu.x + 0.01), Vector3(kx * 2.0, 0.13, 0.024), VALKO)
	# Kuistin katoksen kattotuolit ja etupalkki tolppien päällä.
	var kalt := (etu.y - taite.y) / (etu.x - taite.x)
	var alla := func(z: float) -> float: return taite.y + kalt * (z - taite.x) - 0.045
	for i in 11:
		var x := -l / 2.0 + 0.05 + i * (l - 0.1) / 10.0
		palkki(Vector3(x, alla.call(-hd) - 0.055, -hd), Vector3(x, alla.call(etu.x + 0.04) - 0.055, etu.x + 0.04), 0.05, 0.11, Vector3.UP, RAAKA, 0.6)
	var palkin_yla: float = alla.call(ulko_z) - 0.108
	laatikko(Vector3(0, palkin_yla - 0.07, ulko_z), Vector3(l + 0.1, 0.14, 0.12), VALKO)
	# Tolpat jalkoineen ja kaide: käsijohde, alajuoksu ja pinnat.
	var kansi_y := fh + 0.03
	var tolpat := [-l / 2.0 + 0.3, -l / 2.0 + 1.9, -l / 2.0 + 3.5, -l / 2.0 + 5.1, -l / 2.0 + 6.7, l / 2.0 - 0.3]
	for x: float in tolpat:
		var ty := palkin_yla - 0.14
		laatikko(Vector3(x, (kansi_y + ty) / 2.0, ulko_z), Vector3(0.12, ty - kansi_y, 0.12), VALKO)
		laatikko(Vector3(x, kansi_y + 0.05, ulko_z), Vector3(0.15, 0.10, 0.15), VALKO)
		laatikko(Vector3(x, ty - 0.03, ulko_z), Vector3(0.16, 0.06, 0.16), VALKO)
	var rz := ulko_z + 0.07
	laatikko(Vector3(0, fh + 0.875, rz), Vector3(l - 0.36, 0.035, 0.11), VALKO)
	laatikko(Vector3(0, fh + 0.83, rz), Vector3(l - 0.5, 0.06, 0.04), VALKO)
	laatikko(Vector3(0, fh + 0.15, rz), Vector3(l - 0.5, 0.06, 0.04), VALKO)
	for i in 60:
		var x := -l / 2.0 + 0.41 + i * (l - 0.82) / 59.0
		if tolpat.any(func(t: float) -> bool: return absf(t - x) < 0.075):
			continue
		laatikko(Vector3(x, fh + 0.49, rz), Vector3(0.026, 0.64, 0.022), VALKO)
	# Kuistin kansi, reunalauta ja alusta harkkopilareineen tolppien alla; kansi jatkuu loveen.
	var dz: float = -hd - m.porch_d / 2.0
	laatikko(Vector3(0, fh - 0.02, dz), Vector3(l, 0.1, m.porch_d), KANSI, 0.85, 0.118, 0.008, 0)
	laatikko(Vector3(-l / 2.0 + notch.x / 2.0, fh - 0.02, -hd + notch.y / 2.0), Vector3(notch.x, 0.1, notch.y), KANSI, 0.85, 0.118, 0.008, 0)
	laatikko(Vector3(0, fh - 0.06, ulko_z - 0.012), Vector3(l + 0.02, 0.15, 0.028), KANSI.darkened(0.2), 0.8)
	laatikko(Vector3(l / 2.0 + 0.012, fh - 0.06, dz), Vector3(0.028, 0.15, m.porch_d), KANSI.darkened(0.2), 0.8)
	laatikko(Vector3(0, (fh - 0.07 + m.low) / 2.0, dz), Vector3(l - 0.1, fh - 0.07 - m.low, m.porch_d - 0.1), ALUSTA, 0.9, 0.125, 0.022, 1, Basis.IDENTITY, maa)
	laatikko(Vector3(-l / 2.0 + notch.x / 2.0, (fh - 0.07 + m.nlow) / 2.0, -hd + notch.y / 2.0), Vector3(notch.x - 0.05, fh - 0.07 - m.nlow, notch.y - 0.05), ALUSTA, 0.9, 0.125, 0.022, 1, Basis.IDENTITY, maa)
	for x: float in tolpat:
		laatikko(Vector3(x, (fh - 0.08 + m.low) / 2.0, ulko_z + 0.13), Vector3(0.32, fh - 0.08 - m.low, 0.2), BETONI, -1.0, 0.0, 0.0, 1, Basis.IDENTITY, maa.lightened(0.15))
	# Portaat: askellaudat reisilankkujen varassa.
	var px0 := -l / 2.0 - 0.15
	var pz := dz + 0.5
	for i in int(m.steps):
		laatikko(Vector3(px0 - i * 0.3, fh - i * m.step_h - 0.022, pz), Vector3(0.33, 0.044, 1.1), KANSI, 0.85, 0.108, 0.01, 2)
	var ala_x: float = px0 - (m.steps - 1) * 0.3 - 0.14
	for sz: float in [-1.0, 1.0]:
		palkki(Vector3(px0 + 0.14, fh - 0.10, pz + sz * 0.50), Vector3(ala_x, fh - (m.steps - 1) * m.step_h - 0.12 - m.step_h * 0.9, pz + sz * 0.50), 0.045, 0.2, Vector3.UP, KANSI.darkened(0.25), 0.8)
	# Ikkunat ja ovet: lasit tekee mokki.gd.
	var iy := fh + 1.35
	for x: float in [nx + 0.6, -0.6, 3.7]:
		karmi(Vector3(x, iy, -hd), Vector3(0, 0, -1), 0.85, 0.98, 0.09, true)
	karmi(Vector3(2.7, iy, hd), Vector3(0, 0, 1), 0.85, 0.98, 0.09, true)
	karmi(Vector3(m.wash_x + 0.95, fh + 1.6, -hd), Vector3(0, 0, -1), 0.45, 0.35, 0.07, false)
	var ovi := Color(0.66, 0.46, 0.27)
	laatikko(Vector3(m.wash_x, fh + 1.03, -hd - 0.012), Vector3(0.84, 2.0, 0.03), ovi, 0.55, 0.12, 0.007, 1)
	karmi(Vector3(m.wash_x, fh + 1.03, -hd), Vector3(0, 0, -1), 0.84, 2.0, 0.08, false, false)
	karmi(Vector3(m.wash_x, fh + 1.5, -hd - 0.02), Vector3(0, 0, -1), 0.46, 0.52, 0.045, false, false, ovi.darkened(0.12))
	laatikko(Vector3(m.wash_x, fh + 1.5 - 0.28, -hd - 0.045), Vector3(0.55, 0.045, 0.05), ovi.darkened(0.12), 0.4)
	# Lasiovi loven perällä: valkoinen kehys ja potkulista.
	var oz := -hd + notch.y
	var ox := -l / 2.0 + notch.x / 2.0
	for sx: float in [-1.0, 1.0]:
		laatikko(Vector3(ox + sx * 0.415, fh + 1.04, oz - 0.03), Vector3(0.10, 2.02, 0.06), VALKO)
		laatikko(Vector3(ox + sx * 0.50, fh + 1.06, oz - 0.02), Vector3(0.07, 2.08, 0.07), VALKO.darkened(0.04))
	laatikko(Vector3(ox, fh + 2.0, oz - 0.03), Vector3(0.74, 0.10, 0.058), VALKO)
	laatikko(Vector3(ox, fh + 0.13, oz - 0.03), Vector3(0.74, 0.20, 0.058), VALKO)
	laatikko(Vector3(ox, fh + 2.11, oz - 0.02), Vector3(1.07, 0.08, 0.075), VALKO.darkened(0.04))
	# Rännit räystäillä ja syöksytorvi takaräystään päästä seinää pitkin alas.
	ranni(l + 0.9, hd + 0.35, m.gutter_up)
	ranni(l + 0.9, etu.x - 0.055, etu.y - 0.08)
	var gy: float = m.gutter_up - 0.05
	var sx0 := -l / 2.0 - 0.3
	putki([Vector3(sx0, gy, hd + 0.35), Vector3(sx0, gy - 0.12, hd + 0.35), Vector3(-l / 2.0 + 0.03, gy - 0.42, hd + 0.08), Vector3(-l / 2.0 + 0.03, 0.12, hd + 0.08), Vector3(-l / 2.0 + 0.03, 0.02, hd + 0.24)], 0.042, RANNI)
	for y: float in [0.7, 1.9]:
		laatikko(Vector3(-l / 2.0 + 0.03, fh + y - 0.4, hd + 0.05), Vector3(0.11, 0.03, 0.11), RANNI, -2.0)
	# Pellitetty piippu: juuripelti, varsi, kruunu ja hattu jalkojen varassa. Lapetikkaat takalappeella.
	var c := Vector3(l / 2.0 - 2.2, 0, 0.4)
	var kat := harja.y - k * 0.4
	laatikko(Vector3(c.x, kat + 0.02, c.z), Vector3(0.64, 0.30, 0.64), PELTI.darkened(0.12), -2.0)
	laatikko(Vector3(c.x, y0 + m.rise + 0.42, c.z), Vector3(0.5, 0.96, 0.5), PIIPPU, -2.0, 0.25, 0.004, 1)
	laatikko(Vector3(c.x, y0 + m.rise + 0.885, c.z), Vector3(0.58, 0.05, 0.58), PIIPPU.lightened(0.05), -2.0)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		laatikko(Vector3(c.x + q.x * 0.21, y0 + m.rise + 0.98, c.z + q.y * 0.21), Vector3(0.025, 0.15, 0.025), PIIPPU, -2.0)
	for q: Array in [[0.70, 1.06], [0.44, 1.085], [0.18, 1.11]]:
		laatikko(Vector3(c.x, y0 + m.rise + q[1], c.z), Vector3(q[0], 0.026, q[0]), PIIPPU.lightened(0.04), -2.0)
	var tn := Vector3(0, 1, k).normalized()
	var kohta2 := func(x: float, z: float) -> Vector3: return Vector3(x, harja.y - k * z, z) + tn * 0.075
	for sx: float in [-0.18, 0.18]:
		palkki(kohta2.call(c.x + sx, 0.78), kohta2.call(c.x + sx, hd + 0.2), 0.03, 0.045, tn, PIIPPU, -2.0)
	for i in 7:
		palkki(kohta2.call(c.x - 0.18, 0.86 + i * 0.29), kohta2.call(c.x + 0.18, 0.86 + i * 0.29), 0.028, 0.028, tn, PIIPPU, -2.0)


## Puolipyöreä ränni: ulkopinta, matala sisäpohja (roskat pysyvät reunan tasalla, ranni_game.gd) ja päädyt.
func ranni(pituus: float, z: float, y: float) -> void:
	var r := 0.065
	var v := Color(RANNI.r, RANNI.g, RANNI.b, 0.0)
	var x0 := -pituus / 2.0
	var x1 := pituus / 2.0
	var yla := y + 0.01
	var paa: Array[Vector3] = []
	for j in 7:
		var a := PI * j / 6.0
		paa.append(Vector3(0, yla - sin(a) * r, z + cos(a) * r))
	for j in 6:
		var p := paa[j]
		var q := paa[j + 1]
		var n := Vector3(0, (p.y + q.y) / 2.0 - yla, (p.z + q.z) / 2.0 - z).normalized()
		taso([p + Vector3(x0, 0, 0), q + Vector3(x0, 0, 0), q + Vector3(x1, 0, 0), p + Vector3(x1, 0, 0)], n, Vector3.RIGHT.cross(n), Vector3.RIGHT, Vector3(x0, yla, z), v, 0.0, -2.0)
	var pohja := Color(0.30, 0.28, 0.25, 0.0)
	taso([Vector3(x0, yla - 0.022, z - r), Vector3(x1, yla - 0.022, z - r), Vector3(x1, yla - 0.022, z + r), Vector3(x0, yla - 0.022, z + r)], Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3(x0, yla, z), pohja, 0.0, -1.0)
	for sz: float in [-1.0, 1.0]:  # taitettu reuna
		laatikko(Vector3(0, yla - 0.004, z + sz * (r - 0.002)), Vector3(pituus, 0.014, 0.012), RANNI, -2.0)
		laatikko(Vector3(0, yla - 0.012, z + sz * (r - 0.010)), Vector3(pituus, 0.024, 0.004), RANNI.darkened(0.2), -2.0)
	for sx: float in [-1.0, 1.0]:
		var ps: Array[Vector3] = []
		for p in paa:
			ps.append(p + Vector3(sx * pituus / 2.0, 0, 0))
		taso(ps, Vector3(sx, 0, 0), Vector3.BACK, Vector3.UP, Vector3(x0, yla, z), v, 0.0, -2.0)
