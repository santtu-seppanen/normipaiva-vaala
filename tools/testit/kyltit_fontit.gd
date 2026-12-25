extends Node
## Kylttien fonttien merkit: etäisyyskenttäfontti (kyltit.gd fontti) rikkoo merkin, jonka ääriviivat menevät päällekkäin tai kiertävät väärin
## päin, ja liian karkea kenttä tekee kirjaimeen pieniä reikiä. Piirtää jokaisen merkin kahdesti, etäisyyskentästä ja tavallisena, ja vertaa
## mustien osien ja valkoisten reikien lukumäärät (piirrot ovat vajaan pikselin eri kohdassa, joten pikseleitä ei voi verrata suoraan).
## Ajo: tools/testit/aja.sh tscn tools/testit/kyltit_fontit.tscn [--kentta=<msdf_size>,<msdf_pixel_range>]. Rikkinäinen merkki: rivi TESTI VIKA ja kuva fontti_<nimi>.png
## (yläosa etäisyyskentästä, alaosa tavallinen).

const Kyltit := preload("res://scripts/kyltit.gd")
const MERKIT := "abcdefghijklmnopqrstuvwxyzåäöABCDEFGHIJKLMNOPQRSTUVWXYZÅÄÖ0123456789&%·–-/!?€:.,+°()\"'´*"
const RUUTU := Vector2i(80, 96)
const RIVISSA := 20
const KOKO := 48


func _ready() -> void:
	var out := ""
	var kentta_arvot := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("/") or a.contains(":/"):
			out = a
		elif a.begins_with("--kentta="):
			kentta_arvot = a.trim_prefix("--kentta=").split(",")
	var riveja := ceili(MERKIT.length() / float(RIVISSA))
	var vp := SubViewport.new()
	vp.size = Vector2i(RUUTU.x * RIVISSA, RUUTU.y * riveja * 2)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var tausta := ColorRect.new()
	tausta.size = vp.size
	vp.add_child(tausta)
	var rikki := 0
	for nimi: String in Kyltit.FONTIT:
		var kentta: FontFile = Kyltit.fontti(nimi)
		if kentta_arvot.size() == 2:
			kentta = kentta.duplicate()
			kentta.msdf_size = int(kentta_arvot[0])
			kentta.msdf_pixel_range = int(kentta_arvot[1])
		var tavallinen: FontFile = load("res://assets/fontit/%s.woff2" % nimi).duplicate()
		tavallinen.multichannel_signed_distance_field = false
		tavallinen.hinting = TextServer.HINTING_NONE
		tavallinen.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		tavallinen.fallbacks = [ThemeDB.fallback_font]
		var laput: Array[Label] = []
		for i in MERKIT.length():
			for k in 2:
				var l := Label.new()
				l.text = MERKIT[i]
				l.add_theme_font_override("font", tavallinen if k == 1 else kentta)
				l.add_theme_font_size_override("font_size", KOKO)
				l.add_theme_color_override("font_color", Color.BLACK)
				l.position = Vector2(RUUTU.x * (i % RIVISSA) + 14, RUUTU.y * (i / RIVISSA + k * riveja) + 8)
				vp.add_child(l)
				laput.append(l)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_L8)
		var d := im.get_data()
		var w := im.get_width()
		var viat := ""
		for i in MERKIT.length():
			var a0 := RUUTU * Vector2i(i % RIVISSA, i / RIVISSA)
			var eri := _osat(d, w, a0)
			var oikea := _osat(d, w, a0 + Vector2i(0, RUUTU.y * riveja))
			if eri != oikea:
				viat += "%s(%d osaa %d reikää, oikein %d ja %d) " % [MERKIT[i], eri.x, eri.y - 1, oikea.x, oikea.y - 1]
				rikki += 1
		if viat != "":
			print("TESTI VIKA fontti %s, rikkinäiset merkit: %s" % [nimi, viat])
		if out != "":
			im.save_png("%s/fontti_%s.png" % [out, nimi])
		for l in laput:
			l.free()
	print("KYLTTIFONTIT %d fonttia, %d merkkiä kussakin, rikki %d" % [Kyltit.FONTIT.size(), MERKIT.length(), rikki])
	get_tree().quit()


## Mustien ja valkoisten yhtenäisten alueiden määrät ruudussa (x mustat, y valkoiset taustoineen; alle 6 pikselin alueita ei lasketa).
func _osat(d: PackedByteArray, w: int, a: Vector2i) -> Vector2i:
	var n := Vector2i.ZERO
	var nahty := PackedByteArray()
	nahty.resize(RUUTU.x * RUUTU.y)
	for alku in nahty.size():
		if nahty[alku]:
			continue
		var musta := d[(a.y + alku / RUUTU.x) * w + a.x + alku % RUUTU.x] < 128
		var pino := PackedInt32Array([alku])
		nahty[alku] = 1
		var koko := 0
		while not pino.is_empty():
			var q := pino[pino.size() - 1]
			pino.remove_at(pino.size() - 1)
			koko += 1
			var qx := q % RUUTU.x
			for r: int in [q - 1 if qx > 0 else -1, q + 1 if qx < RUUTU.x - 1 else -1, q - RUUTU.x, q + RUUTU.x]:
				if r >= 0 and r < nahty.size() and nahty[r] == 0 and (d[(a.y + r / RUUTU.x) * w + a.x + r % RUUTU.x] < 128) == musta:
					nahty[r] = 1
					pino.append(r)
		if koko >= 6:
			n += Vector2i(1, 0) if musta else Vector2i(0, 1)
	return n
