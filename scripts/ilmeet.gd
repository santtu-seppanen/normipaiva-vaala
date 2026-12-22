extends Node
## Kasvojen ilmeet MPFB-hahmoille (kokeilu 2026-12-22, docs/ilmeet.md).
## Lähde: MakeHumanin ilmeyksiköt, hampaat ja kieli (CC0; yksiköitä 34: silmät, kulmat, suu, nenä), tools/blender/ilmeet_data.py pakkaa ne tiedostoon
## assets/characters/mpfb/ilmeet.bin. Rungon glb:tä ei muuteta: yksiköt lisätään rungon verkkoon muotoavaimiksi (blend shape)
## vasta, kun hahmolle pyydetään ilmeet (liita). Rungon piste yhdistetään MakeHumanin perusverkon pisteeseen UV:n mukaan.
## Kulmakarvat ja ripset ovat omia verkkojaan: ne seuraavat rungon kolmea lähintä pistettä.
## Käyttö: var ilm := Ilmeet.liita(hahmo); ilm.aseta("hymy"); ilm.puhu(2.5). Räpytys on päällä itsestään (rapsytys).
## Muotoavaimet ovat normalisoidussa tilassa (BLEND_SHAPE_MODE_NORMALIZED) ja taulut absoluuttisia: Godot pakkaa normaalit
## yksikkövektoreiksi, joten nollasiirtoa ei voi tallentaa (suhteellisessa tilassa koko kasvot tummuivat).
## Koordinaatit: rungon verkon avaruus, x hahmon vasen, y ylös, z kasvojen etupuoli (sama kuin MakeHumanissa), metrit.

const DATA := "res://assets/characters/mpfb/ilmeet.bin"
const Q := 10000.0  # UV-ruudukko: solu 1e-4
const UV_TOL := 8e-5

## Kanava = pelin säädin = yksi muotoavain. Arvo: MakeHumanin yksiköt painoineen.
const KANAVAT := {
	"silma_v": {"eye-left-closure": 1.0},
	"silma_o": {"eye-right-closure": 1.0},
	"silmat_auki": {"eye-left-opened-up": 1.0, "eye-right-opened-up": 1.0},
	"silmat_viiru": {"eye-left-slit": 1.0, "eye-right-slit": 1.0},
	"kulmat_alas": {"eyebrows-left-down": 1.0, "eyebrows-right-down": 1.0},
	"kulmat_ylos": {"eyebrows-left-up": 1.0, "eyebrows-right-up": 1.0},
	"kulmat_sisa": {"eyebrows-left-inner-up": 1.0, "eyebrows-right-inner-up": 1.0},
	"kulmat_ulko": {"eyebrows-left-extern-up": 1.0, "eyebrows-right-extern-up": 1.0},
	"suu_auki": {"mouth-open": 1.0},
	"hymy": {"mouth-corner-puller": 1.0},
	"suu_alas": {"mouth-depression": 1.0},
	"suu_ylos": {"mouth-elevation": 1.0},
	"suu_leve": {"mouth-retraction": 1.0},
	"suu_irvi": {"mouth-upward-retraction": 1.0},
	"suu_torvi": {"mouth-pursing": 1.0},
	"suu_rako": {"mouth-parling": 1.0},
	"suu_tiukka": {"mouth-compression": 1.0},
	"huulet_auki": {"mouth-part-later": 1.0},
	"nena": {"nose-left-elevation": 1.0, "nose-right-elevation": 1.0},
}

## Ilme = kanavien painot. Liioiteltu tarkoituksella: kasvot ovat ruudulla pienet.
const ILMEET := {
	"neutraali": {},
	"hymy": {"hymy": 0.85, "silmat_viiru": 0.35, "kulmat_ylos": 0.15},
	# suu_ylos ja suu_rako nostavat ylähuulen ylähampaiden edestä: pelkkä hymy + suu_auki näyttää vain alahampaat.
	# Ei suu_irviä hymyn kanssa: yhdessä ne vetävät miehillä suupieleen tumman viivan (avoimet-viat.md, Kasvojen ilmeet).
	"nauru": {"hymy": 1.0, "suu_auki": 0.42, "suu_ylos": 0.8, "suu_rako": 0.5, "silmat_viiru": 0.7, "kulmat_ylos": 0.3},
	"vihainen": {"kulmat_alas": 1.0, "silmat_viiru": 0.45, "suu_tiukka": 0.7, "suu_alas": 0.5, "nena": 0.7},
	"yllattynyt": {"kulmat_ylos": 1.0, "kulmat_ulko": 0.5, "silmat_auki": 1.0, "suu_auki": 0.45, "suu_torvi": 0.25},
	"surullinen": {"kulmat_sisa": 1.0, "suu_alas": 0.9, "silmat_viiru": 0.2, "silma_v": 0.15, "silma_o": 0.15},
	# hampaat yhteen purtuina: huulet raollaan (huulet_auki), leuka lähes kiinni
	"tuska": {"kulmat_alas": 0.8, "kulmat_sisa": 0.7, "silma_v": 0.85, "silma_o": 0.85, "suu_auki": 0.25, "suu_leve": 1.0,
		"nena": 0.9, "huulet_auki": 0.5},
	"epaluulo": {"kulmat_alas": 0.6, "kulmat_ulko": 0.5, "silmat_viiru": 0.8, "suu_tiukka": 0.4, "suu_ylos": 0.3},
}

const SUUN_KANAVAT := ["suu_auki", "hymy", "suu_alas", "suu_ylos", "suu_leve", "suu_irvi", "suu_torvi", "suu_rako", "huulet_auki"]

static var _data := {}
static var _lahteet := {}  # rakennetun ilmeverkon id -> lähdeverkko (välimuisti pitää molemmat elossa)
static var _valimuisti := {}  # avain (lähdeverkon id) -> {mesh, src, ...}: vahva viite, kokeilussa ei vapauteta

var ch: Node3D
var rapsytys := true
var nopeus := 10.0  # ilmeen vaihtumisen nopeus (1/s)
var puhe_t := 0.0  # puhetta jäljellä (s): suu liikkuu
var _mis: Array = []  # [MeshInstance3D, kartta kanava -> muotoavain]
var _runko: MeshInstance3D
var _verkko: Mesh  # rungolle asetettu ilmeverkko: jos runko saa muun verkon (asu, restyle), ilmeet rakennetaan uudelleen
var _suu: MeshInstance3D
var _nyt := PackedFloat32Array()
var _kohde := PackedFloat32Array()
var _rapsy := 0.0
var _rapsy_odotus := 2.0
var _rapsy_vaihe := -1.0
var _puhe_vaihe := 0.0


## Lisää hahmolle ilmeet (tai palauttaa aiemmin lisätyn). null, jos hahmo ei ole MPFB-hahmo.
static func liita(c: Node3D) -> Node:
	var vanha := c.get_node_or_null("Ilmeet")
	if vanha != null:
		return vanha
	if c.get("body_mi") == null or String(c.get("_mpfb_kind")) == "":
		return null
	var n: Node = (load("res://scripts/ilmeet.gd") as GDScript).new()
	n.name = "Ilmeet"
	n.set("ch", c)
	c.add_child(n)
	n.call("_alusta")
	return n


static func kanavat() -> Array:
	return KANAVAT.keys()


## Ilme nimellä (ILMEET) tai omilla painoilla ({kanava: paino}). voima skaalaa, heti = ilman liukumaa.
func aseta(ilme: Variant, voima := 1.0, heti := false) -> void:
	var w: Dictionary = ILMEET.get(ilme, {}) if ilme is String else ilme
	if ilme is String and not ILMEET.has(ilme):
		push_warning("Ilmeet: tuntematon ilme " + String(ilme))
	var nimet := KANAVAT.keys()
	for i in nimet.size():
		_kohde[i] = float(w.get(nimet[i], 0.0)) * voima
	if heti:
		_nyt = _kohde.duplicate()
		_vie()


## Suu liikkuu puheen tahtiin näin monta sekuntia (ilman ääntä: tavutahti 4–6 /s).
func puhu(sekuntia: float) -> void:
	puhe_t = maxf(puhe_t, sekuntia)


func _alusta() -> void:
	_mis.clear()
	_suu = null
	_runko = ch.get("body_mi")
	var n := KANAVAT.size()
	if _nyt.size() != n:
		_nyt.resize(n)
		_kohde.resize(n)
	_verkko = _runko.mesh if _runko != null else null  # myös epäonnistuessa: _process ei yritä joka ruutu uudelleen
	if _runko == null or not (_runko.mesh is ArrayMesh):
		return
	var r := _rungon_verkko(_lahde(_runko.mesh as ArrayMesh))
	if r.is_empty():
		return
	_runko.mesh = r.mesh
	_verkko = r.mesh
	_lisaa(_runko)
	var sk := _runko.get_parent() as Skeleton3D
	if sk != null and r.get("suu") != null:
		var vanha := sk.get_node_or_null("IlmeSuu")
		if vanha != null:
			sk.remove_child(vanha)
			vanha.queue_free()
		var luu := sk.find_bone("Head")
		if luu < 0:
			luu = sk.find_bone("head")
		if luu >= 0:
			var ba := BoneAttachment3D.new()
			ba.name = "IlmeSuu"
			sk.add_child(ba)
			ba.bone_idx = luu
			var suu := MeshInstance3D.new()
			suu.name = "Hampaat"
			suu.mesh = r.suu
			suu.transform = sk.get_bone_global_rest(luu).affine_inverse() * _runko.transform
			suu.layers = _runko.layers
			suu.visibility_range_end = 12.0  # hampaat eivät erotu kauempaa
			ba.add_child(suu)
			_lisaa(suu)
			_suu = suu
	for mi in _runko.get_parent().get_children():
		if not (mi is MeshInstance3D) or mi == _runko or not (mi as MeshInstance3D).visible:
			continue  # BoneAttachment3D (IlmeSuu) ei ole MeshInstance3D
		var nm := String(mi.name).to_lower()
		if nm.contains("eyebrow") or nm.contains("eyelashes"):
			var m := _lisan_verkko(_lahde((mi as MeshInstance3D).mesh as ArrayMesh), _runko.transform.affine_inverse() * (mi as MeshInstance3D).transform, r)
			if m != null:
				(mi as MeshInstance3D).mesh = m
				_lisaa(mi as MeshInstance3D)
	_vie()


## Ilmeverkon lähdeverkko (tai verkko itse, jos se ei ole tämän skriptin rakentama): uudelleenrakennus ei kasaa
## muotoavaimia muotoavainten päälle, ja takaisin vaihdettu ilmeverkko löytyy välimuistista. Tieto on taulussa eikä
## verkon metatiedoissa, koska verkon kopioijat (amatoori_asu.gd _inset_body) kopioivat metatiedot kopioon.
static func _lahde(m: ArrayMesh) -> ArrayMesh:
	if m != null and _lahteet.has(m.get_instance_id()):
		return _lahteet[m.get_instance_id()]
	return m


## Verkko ohjattavaksi: kartta kanavan indeksistä verkon muotoavaimeen (-1 = kanava ei liikuta tätä verkkoa).
func _lisaa(mi: MeshInstance3D) -> void:
	var nimet := KANAVAT.keys()
	var kartta := PackedInt32Array()
	kartta.resize(nimet.size())
	kartta.fill(-1)
	for j in mi.mesh.get_blend_shape_count():
		var i := nimet.find(String(mi.mesh.get_blend_shape_name(j)))
		if i >= 0:
			kartta[i] = j
	_mis.append([mi, kartta])


func _process(delta: float) -> void:
	if ch == null:
		return
	var runko: MeshInstance3D = ch.get("body_mi")
	if runko != _runko or (runko != null and runko.mesh != _verkko and runko.mesh is ArrayMesh):
		_alusta()  # restyle vaihtoi mallin tai asu (amatoori_asu.gd) rungon verkon
	var k := 1.0 - exp(-nopeus * delta)
	for i in _nyt.size():
		_nyt[i] = lerpf(_nyt[i], _kohde[i], k)
	if rapsytys:
		if _rapsy_vaihe < 0.0:
			_rapsy_odotus -= delta
			if _rapsy_odotus <= 0.0:
				_rapsy_vaihe = 0.0
		else:
			_rapsy_vaihe += delta
			# kiinni 0,07 s, kiinni pysyy 0,04 s, auki 0,13 s
			_rapsy = clampf(_rapsy_vaihe / 0.07, 0.0, 1.0) if _rapsy_vaihe < 0.11 else clampf(1.0 - (_rapsy_vaihe - 0.11) / 0.13, 0.0, 1.0)
			if _rapsy_vaihe >= 0.24:
				_rapsy_vaihe = -1.0
				_rapsy = 0.0
				_rapsy_odotus = randf_range(2.2, 5.5)
	else:
		_rapsy = 0.0
	if puhe_t > 0.0:
		puhe_t -= delta
		_puhe_vaihe += delta
	_vie()


func _vie() -> void:
	var nimet := KANAVAT.keys()
	var w := _nyt.duplicate()
	var iv := nimet.find("silma_v")
	var io := nimet.find("silma_o")
	w[iv] = maxf(w[iv], _rapsy)
	w[io] = maxf(w[io], _rapsy)
	if puhe_t > 0.0:
		# tavut: nopea avaus ja sulku, jonka korkeus vaihtelee hitaammin; välillä leveä, välillä suppu
		var a := (0.5 + 0.5 * sin(_puhe_vaihe * 31.0)) * (0.55 + 0.45 * sin(_puhe_vaihe * 7.3 + 1.0))
		var ia := nimet.find("suu_auki")
		w[ia] = maxf(w[ia], 0.06 + 0.3 * a)
		var il := nimet.find("suu_leve")
		w[il] = maxf(w[il], 0.35 * maxf(0.0, sin(_puhe_vaihe * 4.1)))
		var it := nimet.find("suu_torvi")
		w[it] = maxf(w[it], 0.4 * maxf(0.0, sin(_puhe_vaihe * 4.1 + PI)))
	for e: Array in _mis:
		var mi: MeshInstance3D = e[0]
		if is_instance_valid(mi):
			var kartta: PackedInt32Array = e[1]
			for i in w.size():
				if kartta[i] >= 0:
					mi.set_blend_shape_value(kartta[i], w[i])
	# Hampaat ja kieli näkyviin vasta, kun suu liikkuu: levossa huulten raosta näkyisi vaalea viiva, ja suljetun suun
	# takana niitä ei tarvita.
	if _suu != null and is_instance_valid(_suu):
		var auki := false
		for nimi: String in SUUN_KANAVAT:
			if w[nimet.find(nimi)] > 0.03:
				auki = true
				break
		_suu.visible = auki


static func _s16(x: int) -> int:
	return x - 65536 if x >= 32768 else x


## Ilmedata: pisteet (perusverkko, dm), UV-ruudukko ja kanavien siirrot tiheinä tauluina (dm) pisteittäin.
static func _lataa() -> Dictionary:
	if not _data.is_empty():
		return _data
	var f := FileAccess.open(DATA, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "ILM3":
		push_error("Ilmeet: " + DATA + " puuttuu tai on väärää muotoa (tools/blender/ilmeet_data.py)")
		return {}
	var n := f.get_32()
	var nuv := f.get_32()
	var nu := f.get_32()
	var pos := PackedVector3Array()
	pos.resize(n)
	for i in n:
		f.get_32()
		var x := f.get_float()
		var y := f.get_float()
		var z := f.get_float()
		pos[i] = Vector3(x, y, z)
	var grid := {}
	var uvs := PackedVector2Array()
	var uvk := PackedInt32Array()
	uvs.resize(nuv)
	uvk.resize(nuv)
	for i in nuv:
		var u := f.get_float()
		var v := f.get_float()
		uvs[i] = Vector2(u, v)
		uvk[i] = f.get_32()
		var key := Vector2i(roundi(u * Q), roundi(v * Q))
		if grid.has(key):
			(grid[key] as Array).append(i)
		else:
			grid[key] = [i]
	var yks := {}
	for i in nu:
		var ln := f.get_8()
		var nimi := f.get_buffer(ln).get_string_from_utf8()
		var m := f.get_32()
		var d := PackedVector3Array()
		d.resize(n)
		for j in m:
			var k := f.get_16()
			var dx := _s16(f.get_16())
			var dy := _s16(f.get_16())
			var dz := _s16(f.get_16())
			d[k] = Vector3(dx, dy, dz) * 0.001
		yks[nimi] = d
	var kan := []
	for nimi: String in KANAVAT:
		var d := PackedVector3Array()
		d.resize(n)
		var osat: Dictionary = KANAVAT[nimi]
		for y: String in osat:
			if not yks.has(y):
				push_error("Ilmeet: yksikkö puuttuu datasta: " + y)
				continue
			var src: PackedVector3Array = yks[y]
			var wt := float(osat[y])
			for k in n:
				d[k] += src[k] * wt
		kan.append(d)
	var sisa := PackedByteArray()
	sisa.resize(n)
	for i in f.get_32():
		sisa[f.get_16()] = 1
	var osat := {}
	for i in f.get_32():
		var ln := f.get_8()
		var nimi := f.get_buffer(ln).get_string_from_utf8()
		var ks := PackedInt32Array()
		var uv := PackedVector2Array()
		ks.resize(f.get_32())
		uv.resize(ks.size())
		for j in ks.size():
			ks[j] = f.get_16()
			var u := f.get_float()
			var v := f.get_float()
			uv[j] = Vector2(u, v)
		var tri := PackedInt32Array()
		tri.resize(f.get_32() * 3)
		for j in tri.size():
			tri[j] = f.get_16()
		osat[nimi] = {"k": ks, "uv": uv, "tri": tri}
	_data = {"n": n, "pos": pos, "grid": grid, "uvs": uvs, "uvk": uvk, "kanavat": kan, "sisa": sisa, "osat": osat}
	return _data


## Rungon pisteet -> ilmedatan piste (tai -1) UV:n mukaan.
static func _kartta(uv: PackedVector2Array) -> PackedInt32Array:
	var d := _lataa()
	var grid: Dictionary = d.grid
	var uvs: PackedVector2Array = d.uvs
	var uvk: PackedInt32Array = d.uvk
	var out := PackedInt32Array()
	out.resize(uv.size())
	out.fill(-1)
	for v in uv.size():
		var kx := roundi(uv[v].x * Q)
		var ky := roundi(uv[v].y * Q)
		var bd := UV_TOL
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var cell: Variant = grid.get(Vector2i(kx + dx, ky + dy))
				if cell == null:
					continue
				for i: int in cell:
					var dd := uvs[i].distance_to(uv[v])
					if dd < bd:
						bd = dd
						out[v] = uvk[i]
	return out


static func _kopioi(src: ArrayMesh, out: ArrayMesh) -> void:
	for m in src.get_meta_list():
		out.set_meta(m, src.get_meta(m))


static func _lods(src: ArrayMesh, s: int, vcount: int) -> Dictionary:
	var out := {}
	var sd: Dictionary = RenderingServer.mesh_get_surface(src.get_rid(), s)
	for lod: Dictionary in sd.get("lods", []):
		var data: PackedByteArray = lod.index_data
		var idx := PackedInt32Array()
		if vcount <= 65535:
			idx.resize(data.size() / 2)
			for i in idx.size():
				idx[i] = data.decode_u16(i * 2)
		else:
			idx = data.to_int32_array()
		out[float(lod.edge_length)] = idx
	return out


const _SAILYTA := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE)


## Rungon verkko muotoavaimilla. Palauttaa {mesh, rep (pisteen k paikka rungon avaruudessa), on (onko k rungossa), skaala}.
## Rungossa on useita pintoja (iho ja erikseen huulet): jokainen yhdistetään UV:n mukaan, ja normaalit lasketaan pintojen yli.
static func _rungon_verkko(src: ArrayMesh) -> Dictionary:
	var avain := "r%d" % src.get_instance_id()
	if _valimuisti.has(avain):
		return _valimuisti[avain]
	var d := _lataa()
	if d.is_empty():
		return {}
	var t0 := Time.get_ticks_msec()
	var n: int = d.n
	var pos: PackedVector3Array = d.pos
	var kan: Array = d.kanavat
	var sisa: PackedByteArray = d.sisa
	var pinnat := []
	var rep := PackedVector3Array()
	rep.resize(n)
	var on := PackedByteArray()
	on.resize(n)
	var osumia := 0
	var kolmioita := 0
	for sf in src.get_surface_count():
		var arr := src.surface_get_arrays(sf)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var kartta := PackedInt32Array()
		if arr[Mesh.ARRAY_TEX_UV] != null:
			kartta = _kartta(arr[Mesh.ARRAY_TEX_UV])
		else:
			kartta.resize(vs.size())
			kartta.fill(-1)
		for v in vs.size():
			var k := kartta[v]
			if k >= 0 and on[k] == 0:
				on[k] = 1
				rep[k] = vs[v]
				osumia += 1
		# Kolmiot, joissa on yhdistetty piste: normaalit lasketaan näistä uudelleen jokaiselle kanavalle.
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var kolmiot := PackedInt32Array()
		var i := 0
		while i < idx.size():
			if kartta[idx[i]] >= 0 or kartta[idx[i + 1]] >= 0 or kartta[idx[i + 2]] >= 0:
				kolmiot.append(idx[i])
				kolmiot.append(idx[i + 1])
				kolmiot.append(idx[i + 2])
			i += 3
		kolmioita += kolmiot.size() / 3
		pinnat.append({"arr": arr, "vs": vs, "kartta": kartta, "kolmiot": kolmiot})
	if osumia < 1000:
		push_warning("Ilmeet: vain %d pistettä löytyi UV:n mukaan, ilmeitä ei lisätä" % osumia)
		return {}
	# Mittakaava: s = rungon ja perusverkon hajonnan suhde yhdistetyissä pisteissä.
	var cg := Vector3.ZERO
	var cb := Vector3.ZERO
	for k in n:
		if on[k] == 1:
			cg += rep[k]
			cb += pos[k]
	cg /= osumia
	cb /= osumia
	var sg := 0.0
	var sb := 0.0
	for k in n:
		if on[k] == 1:
			sg += (rep[k] - cg).length_squared()
			sb += (pos[k] - cb).length_squared()
	var s := sqrt(sg / sb)
	var jaannos := 0.0
	for k in n:
		if on[k] == 1:
			jaannos += ((rep[k] - cg) - (pos[k] - cb) * s).length_squared()
	jaannos = sqrt(jaannos / osumia)
	var n0 := _normaalit(pinnat, n, PackedVector3Array(), 0.0)
	# Kiertosuunnan merkki verkon omista normaaleista: laskettu normaali samaan suuntaan kuin tallennettu.
	var sama := 0.0
	for p: Dictionary in pinnat:
		var ns: PackedVector3Array = p.arr[Mesh.ARRAY_NORMAL]
		var kartta: PackedInt32Array = p.kartta
		for v in kartta.size():
			if kartta[v] >= 0:
				sama += n0[kartta[v]].dot(ns[v])
	var merkki := 1.0 if sama >= 0.0 else -1.0
	var muodot := []  # pinta -> kanava -> taulut
	for p in pinnat:
		muodot.append([])
	for c in kan.size():
		var dk: PackedVector3Array = kan[c]
		var n1 := _normaalit(pinnat, n, dk, s)
		for pi in pinnat.size():
			var p: Dictionary = pinnat[pi]
			var vs: PackedVector3Array = p.vs
			var ns: PackedVector3Array = p.arr[Mesh.ARRAY_NORMAL]
			var kartta: PackedInt32Array = p.kartta
			var dv := vs.duplicate()
			var dn := ns.duplicate()
			for v in vs.size():
				var k := kartta[v]
				if k >= 0:
					dv[v] = vs[v] + dk[k] * s
					if n1[k].distance_squared_to(n0[k]) > 1e-8:
						dn[v] = (ns[v] + (n1[k] - n0[k]) * merkki).normalized()
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = dv
			a[Mesh.ARRAY_NORMAL] = dn
			if p.arr[Mesh.ARRAY_TANGENT] != null:
				a[Mesh.ARRAY_TANGENT] = p.arr[Mesh.ARRAY_TANGENT]
			(muodot[pi] as Array).append(a)
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for nimi: String in KANAVAT:
		out.add_blend_shape(nimi)
	var c1_bitit := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	var c1_maski := ~(Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	for pi in pinnat.size():
		var p: Dictionary = pinnat[pi]
		var arr: Array = p.arr
		var vs: PackedVector3Array = p.vs
		var kartta: PackedInt32Array = p.kartta
		# Suun sisäpinta varjostimelle: CUSTOM1.a (r, g, b = hyllynnän painot, character.gd _mpfb_jiggle_mesh)
		var c1 := PackedByteArray()
		if arr[Mesh.ARRAY_CUSTOM1] is PackedByteArray and (arr[Mesh.ARRAY_CUSTOM1] as PackedByteArray).size() == vs.size() * 4:
			c1 = arr[Mesh.ARRAY_CUSTOM1]
		else:
			c1.resize(vs.size() * 4)
		for v in vs.size():
			if kartta[v] >= 0 and sisa[kartta[v]] == 1:
				c1[v * 4 + 3] = 255
		arr[Mesh.ARRAY_CUSTOM1] = c1
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, muodot[pi], _lods(src, pi, vs.size()),
			(src.surface_get_format(pi) & _SAILYTA & c1_maski) | c1_bitit)
		out.surface_set_material(pi, src.surface_get_material(pi))
	_kopioi(src, out)
	_lahteet[out.get_instance_id()] = src
	print("ILMEET runko: %d pintaa, %d / %d pistettä, mittakaava %.4f, sovituksen jäännös %.1f mm, %d kolmiota, %d ms" % [pinnat.size(),
		osumia, n, s, jaannos * 1000.0, kolmioita, Time.get_ticks_msec() - t0])
	var r := {"mesh": out, "src": src, "rep": rep, "on": on, "skaala": s}
	r["suu"] = _suun_verkko(r)
	_valimuisti[avain] = r
	return r


## Pehmeät normaalit yhdistetyille pisteille (taulu n) kaikkien pintojen kolmioista: pinta-alalla painotettu summa,
## siirto dk * s lisättynä. Sauman ja pintojen rajan kaksoispisteet saavat saman normaalin (sama k).
static func _normaalit(pinnat: Array, n: int, dk: PackedVector3Array, s: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(n)
	var siirto := not dk.is_empty()
	for p: Dictionary in pinnat:
		var vs: PackedVector3Array = p.vs
		var kartta: PackedInt32Array = p.kartta
		var kolmiot: PackedInt32Array = p.kolmiot
		var i := 0
		while i < kolmiot.size():
			var a := kolmiot[i]
			var b := kolmiot[i + 1]
			var c := kolmiot[i + 2]
			var ka := kartta[a]
			var kb := kartta[b]
			var kc := kartta[c]
			var pa := vs[a]
			var pb := vs[b]
			var pc := vs[c]
			if siirto:
				if ka >= 0:
					pa += dk[ka] * s
				if kb >= 0:
					pb += dk[kb] * s
				if kc >= 0:
					pc += dk[kc] * s
			var fn := (pc - pa).cross(pb - pa)
			if ka >= 0:
				out[ka] += fn
			if kb >= 0:
				out[kb] += fn
			if kc >= 0:
				out[kc] += fn
			i += 3
	for k in n:
		out[k] = out[k].normalized()
	return out


## Hampaat (ikenineen) ja kieli: MakeHumanin assetit teeth_base ja tongue01 (CC0), joiden pisteet ja yksikkösiirrot
## ilmeet_data.py on laskenut perusverkon avaruuteen (pelin rungossa niitä ei ole). Paikka: perusverkon pisteet sovitetaan
## hahmon suun seutuun (mittakaava ja siirto suun ympäristön pisteistä, ei kiertoa), joten hampaat osuvat huulten taakse
## myös eri kokoisilla päillä. Kaksi pintaa: hampaat ja kieli. Rungon verkon avaruudessa. Muotoavaimia vain kanaville,
## jotka liikuttavat osia (suu_auki: alahampaat ja kieli seuraavat leukaa).
const SUUN_TEKSTUURIT := {
	"hampaat": ["res://assets/characters/mpfb/tex/teeth.png", Vector3(1.32, 1.22, 0.98), 0.35],
	"kieli": ["res://assets/characters/mpfb/tex/tongue01_diffuse.png", Vector3(1.0, 0.62, 0.62), 0.55],
}
const SUU_SHADER := "res://shaders/mpfb_suu.gdshader"


static func _suun_verkko(r: Dictionary) -> ArrayMesh:
	var d := _lataa()
	var n: int = d.n
	var pos: PackedVector3Array = d.pos
	var kan: Array = d.kanavat
	var osat: Dictionary = d.osat
	var rep: PackedVector3Array = r.rep
	var on: PackedByteArray = r.on
	var keski := Vector3(0.0, 6.65, 1.2)  # suun keskikohta perusverkossa (dm)
	var cg := Vector3.ZERO
	var cb := Vector3.ZERO
	var m := 0
	for k in n:
		if on[k] == 1 and pos[k].distance_to(keski) < 0.9:
			cg += rep[k]
			cb += pos[k]
			m += 1
	if m < 20:
		return null
	cg /= m
	cb /= m
	var yla := 0.0
	var ala := 0.0
	for k in n:
		if on[k] == 1 and pos[k].distance_to(keski) < 0.9:
			yla += (rep[k] - cg).dot(pos[k] - cb)
			ala += (pos[k] - cb).length_squared()
	var s := yla / ala
	var t := cg - cb * s
	# Kanavat, jotka liikuttavat suun osia
	var liikkuvat := PackedInt32Array()
	for c in kan.size():
		var dk: PackedVector3Array = kan[c]
		var liikkuu := false
		for nimi: String in osat:
			for k: int in osat[nimi].k:
				if dk[k] != Vector3.ZERO:
					liikkuu = true
					break
			if liikkuu:
				break
		if liikkuu:
			liikkuvat.append(c)
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var nimet := KANAVAT.keys()
	for c in liikkuvat:
		out.add_blend_shape(nimet[c])
	# Suussa ei ole varjoa: valo himmenee etuhampaista taaksepäin (mpfb_suu.gdshader: etu_z ja syvyysrajat), muuten
	# takahampaat, ikenet ja kielen tyvi loistavat suusta. Syvyys mitataan etuhampaiden etupinnasta.
	var zmax := -INF
	for nimi: String in osat:
		for k: int in osat[nimi].k:
			zmax = maxf(zmax, pos[k].z * s + t.z)
	var mk := s / 0.1  # pään mittakaava perusverkkoon nähden
	for nimi: String in osat:
		var ks: PackedInt32Array = osat[nimi].k
		var tri: PackedInt32Array = osat[nimi].tri
		var idx := PackedInt32Array()
		idx.resize(tri.size())
		var i := 0
		while i < tri.size():
			# obj: vastapäivään kierretty on etupuoli, Godot: myötäpäivään
			idx[i] = tri[i]
			idx[i + 1] = tri[i + 2]
			idx[i + 2] = tri[i + 1]
			i += 3
		var vs := PackedVector3Array()
		vs.resize(ks.size())
		for v in ks.size():
			vs[v] = pos[ks[v]] * s + t
		# Normaalit datan pisteittäin (k), jotta UV-sauman kaksoispisteet saavat saman normaalin
		var nk := {}
		i = 0
		while i < idx.size():
			var fn := (vs[idx[i + 2]] - vs[idx[i]]).cross(vs[idx[i + 1]] - vs[idx[i]])
			for j in 3:
				var k := ks[idx[i + j]]
				nk[k] = (nk.get(k, Vector3.ZERO) as Vector3) + fn
			i += 3
		var ns := PackedVector3Array()
		ns.resize(ks.size())
		for v in ks.size():
			ns[v] = (nk.get(ks[v], Vector3.UP) as Vector3).normalized()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_TEX_UV] = osat[nimi].uv
		arr[Mesh.ARRAY_INDEX] = idx
		var muodot := []
		for c in liikkuvat:
			var dk: PackedVector3Array = kan[c]
			var dv := vs.duplicate()
			for v in ks.size():
				dv[v] = vs[v] + dk[ks[v]] * s
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = dv
			a[Mesh.ARRAY_NORMAL] = ns
			muodot.append(a)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, muodot)
		var tx: Array = SUUN_TEKSTUURIT.get(nimi, SUUN_TEKSTUURIT.hampaat)
		var mat := ShaderMaterial.new()
		mat.shader = load(SUU_SHADER)
		mat.set_shader_parameter("albedo_tex", load(tx[0]))
		mat.set_shader_parameter("tint", tx[1])
		mat.set_shader_parameter("rough", tx[2])
		mat.set_shader_parameter("etu_z", zmax)
		mat.set_shader_parameter("syvyys_alku", 0.003 * mk)
		mat.set_shader_parameter("syvyys_loppu", 0.024 * mk)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


## Kulmakarvat ja ripset: piste seuraa rungon kolmea lähintä yhdistettyä pistettä (paino 1 / d²).
## xf = lisäverkon avaruus -> rungon verkon avaruus.
static func _lisan_verkko(src: ArrayMesh, xf: Transform3D, r: Dictionary) -> ArrayMesh:
	if src == null:
		return null
	var avain := "l%d_%d" % [src.get_instance_id(), (r.mesh as ArrayMesh).get_instance_id()]
	if _valimuisti.has(avain):
		return _valimuisti[avain].mesh
	var d := _lataa()
	var n: int = d.n
	var kan: Array = d.kanavat
	var rep: PackedVector3Array = r.rep
	var on: PackedByteArray = r.on
	var s: float = r.skaala
	var arr := src.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	# Ehdokkaat: rungon pisteet lisäverkon laatikossa (+4 cm)
	var box := AABB(xf * vs[0], Vector3.ZERO)
	for v in vs.size():
		box = box.expand(xf * vs[v])
	box = box.grow(0.04)
	var ehd := PackedInt32Array()
	for k in n:
		if on[k] == 1 and box.has_point(rep[k]):
			ehd.append(k)
	if ehd.size() < 3:
		return null
	var lahi := PackedInt32Array()
	lahi.resize(vs.size() * 3)
	var paino := PackedFloat32Array()
	paino.resize(vs.size() * 3)
	for v in vs.size():
		var p := xf * vs[v]
		var k0 := -1
		var k1 := -1
		var k2 := -1
		var d0 := INF
		var d1 := INF
		var d2 := INF
		for k in ehd:
			var dd := rep[k].distance_squared_to(p)
			if dd < d0:
				d2 = d1
				k2 = k1
				d1 = d0
				k1 = k0
				d0 = dd
				k0 = k
			elif dd < d1:
				d2 = d1
				k2 = k1
				d1 = dd
				k1 = k
			elif dd < d2:
				d2 = dd
				k2 = k
		var w0 := 1.0 / (d0 + 1e-8)
		var w1 := 1.0 / (d1 + 1e-8)
		var w2 := 1.0 / (d2 + 1e-8)
		var ws := w0 + w1 + w2
		lahi[v * 3] = k0
		lahi[v * 3 + 1] = k1
		lahi[v * 3 + 2] = k2
		paino[v * 3] = w0 / ws
		paino[v * 3 + 1] = w1 / ws
		paino[v * 3 + 2] = w2 / ws
	var inv := xf.basis.inverse()
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for nimi: String in KANAVAT:
		out.add_blend_shape(nimi)
	var muodot := []
	for c in kan.size():
		var dk: PackedVector3Array = kan[c]
		var dv := vs.duplicate()
		for v in vs.size():
			dv[v] = vs[v] + inv * ((dk[lahi[v * 3]] * paino[v * 3] + dk[lahi[v * 3 + 1]] * paino[v * 3 + 1] + dk[lahi[v * 3 + 2]] * paino[v * 3 + 2]) * s)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = dv
		if arr[Mesh.ARRAY_NORMAL] != null:
			a[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
		if arr[Mesh.ARRAY_TANGENT] != null:
			a[Mesh.ARRAY_TANGENT] = arr[Mesh.ARRAY_TANGENT]
		muodot.append(a)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, muodot, _lods(src, 0, vs.size()), src.surface_get_format(0) & _SAILYTA)
	out.surface_set_material(0, src.surface_get_material(0))
	_kopioi(src, out)
	_lahteet[out.get_instance_id()] = src
	_valimuisti[avain] = {"mesh": out, "src": src}
	return out
