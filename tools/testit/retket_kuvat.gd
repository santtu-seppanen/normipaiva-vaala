extends "res://tools/testit/metsa_kuvat.gd"
## Retkikohteet (retki_*.gd) yksitellen pelin taivaassa ja valossa ilman pelimaailmaa: pelinäkymä tulopaikalta sekä kaksi yleiskuvaa.
## Ajo: aja.sh tscn tools/testit/retket_kuvat.tscn [-- --vain=lampi,raate]

const KOHTEET := ["lampi", "manamansalo", "pyhakoski", "raate", "kuhmo", "kajaani", "paltaniemi", "kalajoki", "hiidenportti", "hanhikivi"]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var vain := PackedStringArray()
	for a in args:
		if a.begins_with("--vain="):
			vain = a.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	_valo()
	_aika("paiva")
	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	for k: String in KOHTEET:
		if not vain.is_empty() and k not in vain:
			continue
		var r: Node3D = load("res://scripts/retki_%s.gd" % k).new()
		add_child(r)
		r.enter()
		await _ota(out, k + "_1_peli", 40)
		if load("res://tools/testit/kiertosuunta.gd").raportti(r) > 0:
			print("TESTI VIKA %s: pintoja väärin päin" % k)
		r.walker.controls_enabled = false
		cam.current = true
		cam.look_at_from_position(Vector3(-r.HALF.x * 0.8, 3.0, r.HALF.y * 1.05), Vector3(2.0, 1.0, -r.HALF.y * 0.5))
		await _ota(out, k + "_2_vasen", 12)
		cam.look_at_from_position(Vector3(r.HALF.x * 0.8, 2.2, r.HALF.y * 0.95), Vector3(-2.0, 1.0, -r.HALF.y * 0.4))
		await _ota(out, k + "_3_oikea", 12)
		r.leave()
		r.queue_free()
		await get_tree().process_frame
	print("TESTI retket_kuvat valmis")
	get_tree().quit()


func _ota(out: String, nimi: String, ruutuja: int) -> void:
	for i in ruutuja:
		await get_tree().process_frame
	await Ruutu.kuva(self, out.path_join("%s.png" % nimi))
	print("KUORMA %s piirtokutsuja %d, kolmioita %d tuhatta" % [nimi, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
