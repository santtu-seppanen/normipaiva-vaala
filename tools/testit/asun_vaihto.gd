extends Node3D
## Asun vaihto paikallaan (character.gd restyle): kengät pois ja takaisin, saunaan, uimaan ja talviasuun. Vaihdon jälkeen hahmolla on
## animaatio, vartalo ja oikeat kengät (shoe_mi osoittaa näkyvään verkkoon tai on null). Rakennus, joka katkeaa vanhaan viitteeseen, jättää
## hahmon ilman animaatiota: skriptivirhe ja TESTI VIKA. Ajo: tools/testit/aja.sh tscn tools/testit/asun_vaihto.tscn
## [--vartalot=m_norm,f_old] (vain jalkapohjat näillä vartaloilla)

const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const Pose := preload("res://scripts/pose.gd")

const RAJA := 0.0035  # jalan alin kohta saa poiketa lattiasta tai lenkkarin alimmasta kohdasta samassa liikkeessä (m)

var vikoja := 0
var vartalot: Array = Mpfb.SOLE.keys()


func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.1, -3.2), Vector3(0, 0.9, 0))
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-40, 160, 0)
	var sarjat := {
		"pelaaja": [Looks.player("farkut"), Cutscene.sauna_look(Looks.player("farkut")), Looks.player("hiihtohaalari"), Looks.player("tyovaatteet"),
			Cutscene.sauna_look(Looks.player("tyovaatteet")), Looks.player("tuulipuku")],
		"santtu": [Mokki.SANTTU_LOOK, Cutscene.sauna_look(Mokki.SANTTU_LOOK), Mokki.SANTTU_LOOK],
		"sinikka": [Looks.sinikka_seura(), Looks.sinikka_bikini(), Looks.SINIKKA, Looks.sinikka_bikini()],
	}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vartalot="):
			vartalot = Array(a.trim_prefix("--vartalot=").split(","))
			sarjat.clear()
	for nimi: String in sarjat:
		var ch: Node3D = null
		for i in (sarjat[nimi] as Array).size():
			var look: Dictionary = sarjat[nimi][i]
			if ch == null:
				ch = Looks.make(self, look)
			else:
				ch.restyle(look)
			ch.play("Walk", 0.0)
			for k in 3:
				await get_tree().process_frame
			_tarkista(ch, "%s %d (%s)" % [nimi, i, "paljain jaloin" if look.get("barefoot", false) else ch.shoe_type], look)
		if ch != null:
			ch.queue_free()
	await _jalkapohjat()
	print("TESTI valmis" if vikoja == 0 else "TESTI VIKA asun vaihdossa %d vikaa" % vikoja)
	get_tree().quit()


func _tarkista(ch: Node3D, nimi: String, look: Dictionary) -> void:
	var viat := []
	if not is_instance_valid(ch.anim) or not (ch.anim as AnimationPlayer).is_playing():
		viat.append("ei animaatiota")
	if not is_instance_valid(ch.body_mi) or not ch.model.is_ancestor_of(ch.body_mi):
		viat.append("vartalo puuttuu")
	var kenka: Variant = ch.shoe_mi
	if typeof(kenka) == TYPE_OBJECT and not is_instance_valid(kenka):
		viat.append("kenkä osoittaa poistettuun osaan")
	elif kenka != null and not ch.model.is_ancestor_of(kenka):
		viat.append("kenkä ei ole tämän mallin osa")
	if (ch.shoe_type == "paljas" or look.get("barefoot", false)) and kenka != null and is_instance_valid(kenka) and (kenka as Node3D).is_visible_in_tree():
		viat.append("kengät jalassa paljain jaloin")
	print("ASU %s: %s" % [nimi, "kunnossa" if viat.is_empty() else ", ".join(viat)])
	for v: String in viat:
		vikoja += 1
		print("TESTI VIKA asun vaihto %s: %s" % [nimi, v])


## Paljas jalka lattiassa: joka vartalotyypin alin kohta seistessä, kävellessä, juostessa ja kyykyssä lenkkarilla ja paljain jaloin.
## Paljas jalka on yhtä lähellä lattiaa kuin lenkkari (Mpfb.SOLE ja PALJAS_DROP); seistessä kumpikin on lattiassa. POHJA-rivin
## lopussa on mallin nosto, jolla alin kohta olisi tasan lattiassa.
const LIIKKEET := {"": "Idle", "Walk": "Walk", "Jog": "Jog_Fwd", "Sprint": "Sprint", "Crouch": "Crouch_Idle"}


func _jalkapohjat() -> void:
	for kind: String in vartalot:
		var lenkkari := {}
		for kenka: String in ["lenkkari", "paljas"]:
			var ch: Node3D = Looks.make(self, {"model": "female" if kind.begins_with("f_") else "male", "mpfb_kind": kind, "shoe": kenka,
				"pants": Color(0.2, 0.22, 0.3), "shirt": Color(0.5, 0.5, 0.52), "shorts_y": 0.45})
			var rivi := []
			var nostot := []
			for avain: String in LIIKKEET:
				ch.play(LIIKKEET[avain], 0.0, 0.0 if avain == "" else 1.0)
				var pituus: float = ch.anim.current_animation_length
				var lo := INF
				var n := 2 if avain == "" else 10
				for k in n:
					ch.anim.seek(pituus * k / n, true)
					await get_tree().process_frame
					for lr: String in ["_l", "_r"]:
						for v: Vector3 in Pose.limb_points(ch, self, ["foot" + lr, "ball" + lr]):
							lo = minf(lo, v.y)
				lo /= ch.model.scale.y
				rivi.append("%s %.1f" % [LIIKKEET[avain], lo * 1000.0])
				nostot.append("\"%s\": %.3f" % [avain, ch.model.position.y / ch.model.scale.y - lo])
				if kenka == "lenkkari":
					lenkkari[avain] = lo
				if absf(lo) > RAJA and (avain == "" or absf(lo - float(lenkkari[avain])) > RAJA):
					vikoja += 1
					print("TESTI VIKA %s %s %s: %.1f mm lattiasta (lenkkari %.1f)" % [kenka, kind, LIIKKEET[avain], lo * 1000.0,
						float(lenkkari[avain]) * 1000.0])
			print("POHJA %s %s: %s mm; {%s}" % [kind, kenka, ", ".join(rivi), ", ".join(nostot)])
			ch.queue_free()
			await get_tree().process_frame
