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
