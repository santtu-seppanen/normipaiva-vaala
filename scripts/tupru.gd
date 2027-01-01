extends RefCounted
## Savun ja sumun täplä hiukkasille (korpikeittaja.gd pannun savu, ampiais_game.gd myrkkysuihku): pehmeä reuna ja kohinasta
## epätasainen tiheys, jotta savussa on hahtuvia eikä tasainen kiekko tai umpinainen pallo.

static var _kuva: ImageTexture


static func tekstuuri() -> ImageTexture:
	if _kuva != null:
		return _kuva
	const N := 64
	var kohina := FastNoiseLite.new()
	kohina.seed = 7
	kohina.frequency = 0.055
	var kuva := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var p := Vector2(x + 0.5, y + 0.5) / N * 2.0 - Vector2.ONE
			var reuna := smoothstep(1.0, 0.25, p.length() + kohina.get_noise_2d(x * 1.7 + 90.0, y * 1.7) * 0.35)
			var tiheys := clampf(0.62 + kohina.get_noise_2d(x, y) * 1.1, 0.12, 1.0)
			kuva.set_pixel(x, y, Color(1, 1, 1, reuna * tiheys * smoothstep(1.0, 0.85, p.length())))
	_kuva = ImageTexture.create_from_image(kuva)
	return _kuva


static var _aineet := {}


## Pukee hiukkaset savuksi, höyryksi tai pölyksi pallojen sijaan: kameraan kääntyvä pehmeä täplä (halkaisija m), joka syntyy
## läpinäkyvänä ja häipyy pois. Täplä ottaa valon ympäristöstä, joten savu on päivällä vaaleaa ja yöllä tummaa.
static func pue(p: CPUParticles3D, halkaisija: float, vari: Color) -> void:
	var avain := "%s %.2f" % [vari.to_html(), halkaisija]
	if not _aineet.has(avain):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = vari
		mat.albedo_texture = tekstuuri()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		mat.roughness = 1.0
		mat.backlight_enabled = true  # vastavalo kuultaa savun läpi
		mat.backlight = Color(0.5, 0.5, 0.5)
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true  # muuten koko ei vaikuta ja syntymättömät hiukkaset näkyvät (docs/kehitys.md Hiukkaset)
		mat.vertex_color_use_as_albedo = true
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # kameran läpi kulkeva täplä ei peitä kuvaa
		mat.distance_fade_min_distance = 0.15
		mat.distance_fade_max_distance = 0.9
		if not OS.has_feature("web"):  # häipyy maan ja seinän pinnassa eikä leikkaudu viivaksi; selaimessa syvyyden luku maksaisi liikaa
			mat.proximity_fade_enabled = true
			mat.proximity_fade_distance = minf(0.25, halkaisija * 0.3)
		_aineet[avain] = mat
	var q := QuadMesh.new()
	q.size = Vector2(halkaisija, halkaisija)
	q.material = _aineet[avain]
	p.mesh = q
	p.material_override = null
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.angle_min = 0.0
	p.angle_max = 360.0
	if p.color_ramp == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.0))
		g.set_color(1, Color(1, 1, 1, 0.0))
		g.add_point(0.05, Color(1, 1, 1, 1.0))
		g.add_point(0.45, Color(1, 1, 1, 0.7))
		p.color_ramp = g
