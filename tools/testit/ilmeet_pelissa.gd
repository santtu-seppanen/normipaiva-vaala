extends Node
## Kasvojen ilmeet oikeassa pelissä (scripts/ilmeet.gd, docs/ilmeet.md "Pelissä"): mökin pihalla Santun puhekupla ja
## keskusteluikkuna, pelaajan oma repliikki, nimetty sivuhahmo keskustelussa ilman hahmoa (avain) ja HUD-viesti.
## Ajetaan pelin kohtauksena: tools/testit/aja.sh scene ilmeet_peli
## Tulostaa ILMEPELI-rivit; TESTI VIKA -rivi = testi epäonnistuu. Kuvat: pelin kamera ja lähikuva kasvoista.

const Ilmeet := preload("res://scripts/ilmeet.gd")
const Looks := preload("res://scripts/looks.gd")
const Ratsia := preload("res://scripts/ratsia.gd")

var main: Node3D
var path := ""
var lahi: Camera3D
var pelikamera: Camera3D


func _vika(s: String) -> void:
	print("TESTI VIKA ilmeet_peli: ", s)


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _g(c: Node3D, b: String) -> Vector3:
	return c.to_global(c.bone_position(b))


func _etu(c: Node3D) -> Vector3:
	var f := _g(c, "ball_l") - _g(c, "foot_l")
	f.y = 0
	return f.normalized()


func _kuva(nimi: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % nimi))


## Lähikuva hahmon kasvoista omalla kameralla, sitten takaisin pelin kameraan.
## alas: kamera tähtää näin paljon pään alle (m), jolloin kasvot nousevat ruudun yläosaan keskusteluikkunan yläpuolelle.
func _lahikuva(c: Node3D, nimi: String, dist := 1.1, alas := 0.0) -> void:
	var paa := _g(c, "Head") - Vector3(0, alas, 0)
	lahi.fov = 22.0
	lahi.look_at_from_position(paa + _etu(c).rotated(Vector3.UP, deg_to_rad(14.0)) * dist, paa)
	lahi.current = true
	await _kuva(nimi)
	if is_instance_valid(pelikamera):
		pelikamera.current = true


func run() -> void:
	main.mokki.ensure_built()
	for i in 40:
		await get_tree().process_frame
	lahi = Camera3D.new()
	main.add_child(lahi)
	pelikamera = get_viewport().get_camera_3d()
	var santtu: Node3D = main.mokki.santtu
	var w: Node3D = main._active_walker()
	var ilm: Node = santtu.get_node_or_null("Ilmeet")
	print("ILMEPELI tila %s, Santtu näkyy %s, kasvot %s, pelaajan kasvot %s" % [main.state, santtu.is_visible_in_tree(), ilm != null,
		Ilmeet.etsi("pelaaja") != null])
	if ilm == null or ilm.kuka != "santtu":
		_vika("Santulla ei ole kasvoja pelissä")
		return
	if not santtu.is_visible_in_tree():
		_vika("Santtu ei ole pihalla, kohtausta ei voi ajaa")
		return
	# Pelaaja Santun eteen, kuten juttelemaan tultaessa.
	w.global_position = santtu.global_position + _etu(santtu) * 1.7
	for i in 20:
		await get_tree().process_frame

	# 1) Santun kupla pihalla (mokki.say): suu liikkuu ja naururepliikki tuo hymyn.
	main.mokki.say("Hah hah! No terve, sinähän se oot. Tervetuloa mökille!", 6.0)
	await _odota(0.5)
	var suu0 := 1.0
	var suu1 := 0.0
	for i in 30:
		await get_tree().process_frame
		suu0 = minf(suu0, ilm.arvo("suu_auki"))
		suu1 = maxf(suu1, ilm.arvo("suu_auki"))
	print("ILMEPELI kupla: puhe_t %.2f, suu %.2f..%.2f, hymy %.2f" % [ilm.puhe_t, suu0, suu1, ilm.arvo("hymy")])
	if ilm.puhe_t <= 0.0 or suu1 - suu0 < 0.1:
		_vika("Santun suu ei liiku pihan kuplan aikana")
	if ilm.arvo("hymy") < 0.4:
		_vika("naururepliikki ei tuonut hymyä pelissä (%.2f)" % ilm.arvo("hymy"))
	ilm.rapsytys = false
	await _kuva("1_kupla_peli")
	await _lahikuva(santtu, "1_kupla_lahi")
	ilm.rapsytys = true
	main.mokki.say("", 0.0)
	ilm.puhe_t = 0.0
	ilm._hetki_t = 0.0
	Sfx.stop_speech()
	await _odota(1.0)

	# 2) Keskusteluikkuna (main.gd _talk_open): puhuja on Santun solmu, hämmästys repliikistä.
	main._talk_open("santtu", santtu, "Mitä ihmettä?! Tulitko sinä mopolla tänne asti?")
	await _odota(0.7)
	print("ILMEPELI ikkuna: puhe_t %.2f, suu %.2f, kulmat_ylos %.2f" % [ilm.puhe_t, ilm.arvo("suu_auki"), ilm.arvo("kulmat_ylos")])
	if ilm.puhe_t <= 0.0:
		_vika("keskusteluikkuna ei saanut Santtua puhumaan pelissä")
	if ilm.arvo("kulmat_ylos") < 0.4:
		_vika("hämmästys ei tullut keskusteluikkunan repliikistä (%.2f)" % ilm.arvo("kulmat_ylos"))
	ilm.rapsytys = false
	await _kuva("2_ikkuna_peli")
	await _lahikuva(santtu, "2_ikkuna_lahi", 1.5, 0.16)
	ilm.rapsytys = true
	main._talk_box.close()  # sulkeminen (Esc) pysäyttää puhujan suun, vaikka repliikki olisi kesken
	await get_tree().process_frame
	if ilm.puhe_t > 0.0:
		_vika("Santun puhe jatkuu, vaikka keskusteluikkuna suljettiin (%.2f)" % ilm.puhe_t)
	await _odota(1.0)

	# 3) Pelaajan oma repliikki (ääniryhmä pelaaja, kuten välianimaation tekstitys): pelaajan hahmo puhuu.
	Sfx.speak("pelaaja", "Auts! Nyt sattuu ihan oikeasti.")
	await _odota(0.6)
	var pil: Node = Ilmeet.etsi("pelaaja")
	if pil == null:
		_vika("pelaajan hahmolla ei ole kasvoja pelissä")
	else:
		print("ILMEPELI pelaaja: puhe_t %.2f, silmät %.2f, hahmo kävelijän alla %s" % [pil.puhe_t, pil.arvo("silma_v"),
			w.is_ancestor_of(pil.ch)])
		if pil.puhe_t <= 0.0 or pil.arvo("silma_v") < 0.4:
			_vika("pelaajan repliikki ei liikuta pelaajan kasvoja")
		pil.rapsytys = false
		await _lahikuva(pil.ch, "3_pelaaja_lahi")
		pil.rapsytys = true
	if ilm.puhe_t > 0.0:
		_vika("Santtu puhuu pelaajan repliikin")
	Sfx.stop_speech()
	await _odota(1.0)

	# 4) Nimetty sivuhahmo: keskustelu avataan ilman hahmoa kuten tutkaratsiassa (_talk_open("poliisi", null)), ja puhuja
	# löytyy keskusteluavaimesta (ilmeet.gd PUHUJAT). Santtu seisoo vieressä eikä saa puhua.
	var roi: Node3D = Looks.make(main, Ratsia.COP)
	roi.global_position = santtu.global_position + _etu(santtu).rotated(Vector3.UP, deg_to_rad(80.0)) * 2.2
	roi.rotation.y = santtu.global_rotation.y
	roi.restart("Idle", 0.0, 0.0)
	for i in 10:
		await get_tree().process_frame
	var ril: Node = roi.get_node_or_null("Ilmeet")
	if ril == null or ril.kuka != "roivainen":
		_vika("Roivaisella ei ole kasvoja pelissä")
	else:
		main._talk_open("poliisi", null, "Hah hah! Vai että mopolla. Ajokortti ja rekisteriote.")
		await _odota(0.7)
		print("ILMEPELI avain poliisi: puhe_t %.2f, suu %.2f, hymy %.2f, Santtu puhe_t %.2f" % [ril.puhe_t, ril.arvo("suu_auki"),
			ril.arvo("hymy"), ilm.puhe_t])
		if ril.puhe_t <= 0.0:
			_vika("keskusteluavain poliisi ei saanut Roivaista puhumaan pelissä")
		if ilm.puhe_t > 0.0:
			_vika("Santtu puhuu konstaapelin repliikin")
		ril.rapsytys = false
		await _lahikuva(roi, "4_avain_roivainen", 1.5, 0.16)
		ril.rapsytys = true
		main._talk_box.close()
		await get_tree().process_frame
		if ril.puhe_t > 0.0:
			_vika("Roivaisen puhe jatkuu, vaikka keskusteluikkuna suljettiin (%.2f)" % ril.puhe_t)
	await _odota(1.0)

	# 5) HUD-viesti (main.gd _show_message): "Santtu: ..." liikuttaa Santun suuta, tavallinen viesti ei kenenkään.
	# Santtu voi jutella pihalla omiaan (mokki.gd _santtu_chatter), joten katsotaan sanottua tekstiä, ei pelkkää puhetta.
	main._show_message("Polttoaine vähissä.", 2.0)
	await _odota(0.3)
	for e: Node in [ilm, ril]:
		if e != null and e.puhe_t > 0.0 and String(e._sanottu).contains("Polttoaine"):
			_vika("tavallinen HUD-viesti sai hahmon %s puhumaan" % e.kuka)
	main._show_message("Santtu: \"Ei se mitään, huomenna uusi yritys.\"", 3.0)
	await _odota(0.5)
	print("ILMEPELI viesti: Santtu puhe_t %.2f, suu %.2f, sanoo '%s'" % [ilm.puhe_t, ilm.arvo("suu_auki"), ilm._sanottu])
	if ilm.puhe_t <= 0.0 or not String(ilm._sanottu).begins_with("Ei se mitään"):
		_vika("HUD-viesti \"Santtu: ...\" ei saanut Santtua puhumaan")
	if ril != null and ril.puhe_t > 0.0:
		_vika("Roivainen puhuu Santun HUD-viestin")
	roi.queue_free()
	print("ILMEPELI valmis")
