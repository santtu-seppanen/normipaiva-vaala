extends Node
## Tekee karhun verkon ja karvakuvion peliin (assets/animals/karhu.res, karvat.res) Blenderin tuloksesta:
##   blender --background --python tools/blender/karhu.py -- <kansio>
##   godot --path . --resolution 320x180 tools/karhu_verkko.tscn -- <kansio>/karhu.json


func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var v3 := func(a: Array) -> PackedVector3Array:
		var o := PackedVector3Array()
		for i in range(0, a.size(), 3):
			o.append(Vector3(a[i], a[i + 1], a[i + 2]))
		return o
	var p: PackedVector3Array = v3.call(d.p)
	var suunta: PackedVector3Array = v3.call(d.suunta)
	var varit := PackedColorArray()
	var tang := PackedFloat32Array()
	var lepo := PackedFloat32Array()
	for i in p.size():
		varit.append(Color(d.vari[i * 3], d.vari[i * 3 + 1], d.vari[i * 3 + 2], d.pituus[i]))
		tang.append_array([suunta[i].x, suunta[i].y, suunta[i].z, 1.0])
		lepo.append_array([p[i].x, p[i].y, p[i].z, 0.0])
	# Godotin etupinta on myötäpäivään: kolmio käännetään normaalien mukaan.
	var n: PackedVector3Array = v3.call(d.n)
	var kol := PackedInt32Array()
	for i in range(0, d.kolmiot.size(), 3):
		var a := int(d.kolmiot[i])
		var b := int(d.kolmiot[i + 1])
		var c := int(d.kolmiot[i + 2])
		if (p[b] - p[a]).cross(p[c] - p[a]).dot(n[a] + n[b] + n[c]) > 0.0:
			kol.append_array([a, c, b])
		else:
			kol.append_array([a, b, c])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = p
	ar[Mesh.ARRAY_NORMAL] = n
	ar[Mesh.ARRAY_TANGENT] = tang
	ar[Mesh.ARRAY_COLOR] = varit
	ar[Mesh.ARRAY_CUSTOM0] = lepo
	ar[Mesh.ARRAY_BONES] = PackedInt32Array(d.luu)
	ar[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(d.paino)
	ar[Mesh.ARRAY_INDEX] = kol
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var luut := []
	for l: Array in d.luut:
		luut.append([l[0], l[1], Vector3(l[2][0], l[2][1], l[2][2])])
	m.set_meta("luut", luut)
	print("KARHU verkko ", ResourceSaver.save(m, "res://assets/animals/karhu.res", ResourceSaver.FLAG_COMPRESS))
	print("KARHU karvat ", ResourceSaver.save(_karvat(), "res://assets/animals/karvat.res", ResourceSaver.FLAG_COMPRESS))
	get_tree().quit()


## Karvakuvio: 64³ toistuva tilavuus. r = karvan pituus (pisteitä satunnaisissa paikoissa, pisin keskellä), g = karvan sävy, b = pehmeä kohina.
func _karvat() -> ImageTexture3D:
	const N := 64
	const RUUTU := 4  # yksi karva 4 x 4 x 4 ruudun kopissa
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var k := N / RUUTU
	var pisteet := []
	for i in k * k * k:
		pisteet.append([Vector3(rng.randf(), rng.randf(), rng.randf()), pow(rng.randf(), 0.55), rng.randf()])
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.07
	var kuvat: Array[Image] = noise.get_seamless_image_3d(N, N, N)
	var tulos: Array[Image] = []
	for z in N:
		var img := Image.create(N, N, false, Image.FORMAT_RGB8)
		for y in N:
			for x in N:
				var q := Vector3(x + 0.5, y + 0.5, z + 0.5) / RUUTU
				var c := Vector3i(q.floor())
				var paras := 0.0
				var savy := 0.0
				for dz in range(-1, 2):
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							var s := c + Vector3i(dx, dy, dz)
							var pt: Array = pisteet[posmod(s.x, k) + k * (posmod(s.y, k) + k * posmod(s.z, k))]
							var e := q.distance_to(Vector3(s) + (pt[0] as Vector3))
							var h: float = float(pt[1]) * clampf(1.0 - e / 0.78, 0.0, 1.0) * 1.7
							if h > paras:
								paras = h
								savy = pt[2]
				img.set_pixel(x, y, Color(minf(paras, 1.0), savy, kuvat[z].get_pixel(x, y).r))
		tulos.append(img)
	# Pienennökset (mipmap) käsin: puolitetaan joka suuntaan.
	var kaikki: Array[Image] = tulos.duplicate()
	var taso := tulos
	var koko := N
	while koko > 1:
		koko /= 2
		var uusi: Array[Image] = []
		for z in koko:
			var a: Image = taso[z * 2].duplicate()
			var b: Image = taso[z * 2 + 1].duplicate()
			var o := Image.create(koko, koko, false, Image.FORMAT_RGB8)
			for y in koko:
				for x in koko:
					var s := Color(0, 0, 0)
					for i in 4:
						s += a.get_pixel(x * 2 + i % 2, y * 2 + i / 2) + b.get_pixel(x * 2 + i % 2, y * 2 + i / 2)
					o.set_pixel(x, y, Color(s.r / 8.0, s.g / 8.0, s.b / 8.0))
			uusi.append(o)
		kaikki.append_array(uusi)
		taso = uusi
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, N, N, N, true, kaikki)
	return t
