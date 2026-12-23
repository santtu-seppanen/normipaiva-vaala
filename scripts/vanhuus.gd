extends RefCounted
## Vanhuksen piirteet (docs/vanhat.md). Vartalo ja iho tulevat mallista (mpfb_rig.gd kind_for: *_old, *_heavy_old); tämä lisää
## ulkonäköön sen, mikä muuten jäisi nuoreksi: harveneva tukka, haalistuneet silmät, harmaat kulmat, pitkät hihat ja kumara
## ryhti (liiketyyli "vanha"). Käyttö: "old": true lookissa (Looks.make kutsuu taydenna()); mummon permanentti riittää myös.
## Harmaantuneelle työikäiselle (noin 60) "iakas": true: pelkkä ryppyinen iho.
## Lookin omat avaimet voittavat aina. Miehen tukka: look.kalju = "laki" (kalju päälaki, tukkaa sivuilla ja niskassa),
## "vetaytynyt" (korkeat ohimot), "harva" tai "" (täysi tukka); ilman avainta valitaan lookin pysyvistä arvoista.

const Lukko := preload("res://scripts/lukko.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const KALJUT := ["laki", "vetaytynyt", "laki", "harva"]
const SILMAT := [Color(0.42, 0.49, 0.53), Color(0.44, 0.48, 0.47), Color(0.40, 0.46, 0.53), Color(0.38, 0.35, 0.28)]
const KULMA_LEV := 0.122  # kulmakarvojen leveys (m), johon mitat suhteutetaan (kuten otsatukka.gd)
## Vaatteet, joiden kanssa hihoja ei pidennetä: sauna, uinti, univormu ja erikoisasut.
const OMA_ASU := ["mpfb_shirt", "asu", "army", "string_bikini", "tube_y", "gown", "barefoot", "vest_open", "net_shirt", "ski_suit", "tracksuit"]

static var _verkot := {}


## Lookin täydennys vanhukselle. Muut lookit palautuvat sellaisinaan.
static func taydenna(look: Dictionary) -> Dictionary:
	var mies := String(look.get("model", "male")) != "female"
	if look.get("iakas", false) and not look.has("mpfb_iho"):  # 60+: ryppyinen iho, vartalo ja ryhti ennallaan
		return ({"mpfb_iho": "m_old" if mies else "f_old"} as Dictionary).merged(look, true)
	if not Mpfb.vanha(look) or not Mpfb.enabled(look) or look.has("mpfb_kind"):
		return look
	var harmaa: Color = look.get("perm", look.get("perm_col", look.get("hair_color", Color(0.8, 0.8, 0.78))))
	var n := posmod(("%s|%s|%.2f|%.2f" % [harmaa.to_html(false), (look.get("shirt", Color.WHITE) as Color).to_html(false),
		float(look.get("height", 0.0)), float(look.get("belly", 0.0))]).hash(), 997)
	var lisa := {"old": true, "tyyli": "vanha", "silmat": SILMAT[n % SILMAT.size()],
		# Kulmat ja ripset lämpimän harmaina: taivaan valo tekee vaaleasta tukasta sinertävän.
		"kulmat": harmaa.lerp(Color(0.62, 0.58, 0.52), 0.6), "ripset": Color(0.42, 0.37, 0.33)}
	if mies:
		lisa["kalju"] = KALJUT[n / 7 % KALJUT.size()]
	var oma := false
	for avain: String in OMA_ASU:
		oma = oma or look.has(avain)
	if not oma:
		lisa["mpfb_shirt"] = "long"
		if not mies and not look.get("kaulus", false):
			lisa["paita"] = "kaulus" if n % 3 == 0 else "mummo"
	return lisa.merged(look, true)


## Harveneva tukka: pisteen kaljuus 0..1 CUSTOM0.r:ään (liukulukuina kuten muilla tukilla: looks.gd _tuck_hair kopioi sen hatun alle), jonka mukaan
## varjostin (mpfb_hair.gdshader kalju) jättää suortuvia pois. Harva tukka painuu päänahkaa vasten. mi = näkyvä tukka,
## kulmat = kulmakarvojen verkko, runko = vartalo (kaikilla sama avaruus: y ylös, kasvot +Z).
static func harvenna(mi: MeshInstance3D, kulmat: MeshInstance3D, runko: MeshInstance3D, tapa: String) -> void:
	if tapa == "" or mi.mesh == null or runko == null or kulmat == null or kulmat.mesh == null:
		return
	var avain := "%s/%s" % [mi.mesh.get_rid(), tapa]
	if not Lukko.on(_verkot, avain):
		Lukko.aseta(_verkot, avain, _verkko(mi.mesh as ArrayMesh, kulmat.mesh.get_aabb(), runko.mesh as ArrayMesh, tapa))
	mi.mesh = Lukko.hae(_verkot, avain)
	var hm := mi.material_override as ShaderMaterial
	if hm != null:
		hm.set_shader_parameter("kalju", 1.0)
		hm.set_shader_parameter("kiilto", 0.2)
		hm.set_shader_parameter("kirkkain", 1.2)


static func _verkko(src: ArrayMesh, kb: AABB, runko: ArrayMesh, tapa: String) -> ArrayMesh:
	var k := kb.size.x / KULMA_LEV
	var c := Vector3(0, kb.end.y + 0.005 * k, kb.end.z - 0.095 * k)  # kallon keskikohta
	var kallo := _kallo(runko, c, k)
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var w := PackedFloat32Array()
		w.resize(vs.size() * 4)
		for i in vs.size():
			var a := _kaljuus(Vector3(absf(vs[i].x) / k, (vs[i].y - kb.end.y) / k, (vs[i].z - kb.end.z) / k), tapa)
			w[i * 4] = a
			# Tukan paksuus kallon pinnasta: täysi tukka 65 %, harva alue 2 mm päänahan päällä.
			var d := vs[i] - c
			var r := d.length()
			var rk := _sade(kallo, d / maxf(r, 0.0001))
			if rk > 0.0 and r > rk + 0.002 * k:
				vs[i] = c + d * ((rk + 0.002 * k + (r - rk - 0.002 * k) * lerpf(0.65, 0.0, smoothstep(0.05, 0.45, a))) / r)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_CUSTOM0] = w
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			(src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		out.surface_set_material(s, src.surface_get_material(s))
	return out


## Kallon säteet suunnittain keskikohdasta c vartalon verkosta: ruudukko SUUNNAT x KULMAT (kiertokulma, korkeuskulma).
const SUUNNAT := 36
const KULMAT := 18

static func _kallo(runko: ArrayMesh, c: Vector3, k: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(SUUNNAT * KULMAT)
	for s in runko.get_surface_count():
		for p: Vector3 in runko.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var d := p - c
			var r := d.length()
			if r < 0.13 * k and r > 0.05 * k and d.y > -0.09 * k:
				var i := _ruutu(d / r)
				o[i] = maxf(o[i], r)
	for kierros in 4:  # tyhjät ruudut naapureista
		var e := o.duplicate()
		for j in KULMAT:
			for i in SUUNNAT:
				if e[j * SUUNNAT + i] == 0.0:
					var summa := 0.0
					var n := 0
					for q: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var v := e[clampi(j + q.y, 0, KULMAT - 1) * SUUNNAT + posmod(i + q.x, SUUNNAT)]
						if v > 0.0:
							summa += v
							n += 1
					if n > 0:
						o[j * SUUNNAT + i] = summa / n
	return o


static func _ruutu(d: Vector3) -> int:
	var j := clampi(int((asin(clampf(d.y, -1.0, 1.0)) / PI + 0.5) * KULMAT), 0, KULMAT - 1)
	return j * SUUNNAT + posmod(int(floor((atan2(d.x, d.z) / TAU + 0.5) * SUUNNAT)), SUUNNAT)


## Säde suuntaan d ruudukosta (kaksisuuntainen välisovitus), 0 = ei tietoa.
static func _sade(o: PackedFloat32Array, d: Vector3) -> float:
	var fj := (asin(clampf(d.y, -1.0, 1.0)) / PI + 0.5) * KULMAT - 0.5
	var fi := (atan2(d.x, d.z) / TAU + 0.5) * SUUNNAT - 0.5
	var j0 := int(floor(fj))
	var i0 := int(floor(fi))
	var summa := 0.0
	var paino := 0.0
	for a in 2:
		for b in 2:
			var v := o[clampi(j0 + a, 0, KULMAT - 1) * SUUNNAT + posmod(i0 + b, SUUNNAT)]
			var w := absf(1.0 - a - (fj - j0)) * absf(1.0 - b - (fi - i0))
			if v > 0.0:
				summa += v * w
				paino += w
	return summa / paino if paino > 0.001 else 0.0


## Kaljuus 0 (täysi tukka) .. 1 (paljas). p: x etäisyys keskiviivasta, y kulmakarvojen yläreunasta ylös, z kulmakarvojen
## etupinnasta (takaraivo n. -0,19); metrejä 1,8 m:n hahmolla. Päälaki on n. 0,10 m kulmien yläpuolella.
static func _kaljuus(p: Vector3, tapa: String) -> float:
	var ohimo := smoothstep(0.018, 0.05, p.x)
	match tapa:
		"laki":  # seppele: korvien yltä niskaan, sen yläpuoli ja otsa paljaana
			var reuna := lerpf(0.045, 0.012, smoothstep(-0.10, -0.18, p.z))
			reuna = lerpf(reuna, -0.06, smoothstep(-0.085, -0.055, p.z))
			return smoothstep(-0.016, 0.016, p.y - reuna)
		"vetaytynyt":
			var linja := lerpf(-0.060, -0.098, ohimo) + 0.05 * smoothstep(0.03, 0.0, p.y) * smoothstep(0.058, 0.07, p.x)
			return maxf(0.3 * smoothstep(0.045, 0.08, p.y), smoothstep(-0.02, 0.016, p.z - linja))
		"harva":
			var linja := lerpf(-0.040, -0.075, ohimo) + 0.05 * smoothstep(0.03, 0.0, p.y) * smoothstep(0.058, 0.07, p.x)
			return maxf(0.6 * smoothstep(0.03, 0.08, p.y), smoothstep(-0.02, 0.016, p.z - linja))
	return 0.0
