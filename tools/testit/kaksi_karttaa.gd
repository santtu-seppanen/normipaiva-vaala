extends Node3D
## Kaksi karttaa (docs/kehitys.md "Kaksi karttaa: Neittävä ja Vaala"): rakentaa Neittävän ja Vaalan vaala.gd-instanssit
## erikseen ja tulostaa rakennusajat, päätien pituuden, ovet ja rajan B / lavan risteyksen luvut. Logiikkatesti.
## Ajo: tools/testit/aja.sh --ei-kuvia tscn tools/testit/kaksi_karttaa.tscn

const Vaala := preload("res://scripts/vaala.gd")
const Mokki := preload("res://scripts/mokki.gd")


func _ready() -> void:
	var vikoja := 0
	for alue in ["neittava", "vaala"]:
		var t0 := Time.get_ticks_msec()
		var v := Vaala.new(alue)
		add_child(v)
		v.ensure_built()
		var ids: Array = v.doors.map(func(d: Dictionary) -> String: return d.id)
		print("KK %s rakennettu %d ms, tie %d näytettä (s %.0f), ovet %s" % [alue, Time.get_ticks_msec() - t0, v.road.size(),
			v.road[-1][3], ids])
		if alue == "neittava":
			if v.lava_door != Vector3.ZERO or v.train != null:
				print("TESTI VIKA neittava: lava tai juna Neittävällä")
				vikoja += 1
			for bad in ["kmarket", "asema", "satama", "urheilutalo"]:
				if bad in ids:
					print("TESTI VIKA neittava: Vaalan ovi %s Neittävällä" % bad)
					vikoja += 1
			var b := Vector3(Vaala.RAJA_B.x, 0, Vaala.RAJA_B.y)
			print("KK raja B ajettava %s, real_sd %.1f, h %.1f" % [v.drivable(b.x, b.z), Mokki.real_sd(Vaala.RAJA_B), v.h(b.x, b.z)])
			if not v.drivable(b.x, b.z):
				print("TESTI VIKA neittava: raja B ei ajettavaa")
				vikoja += 1
		else:
			for want in ["kmarket", "asema", "satama"]:
				if not want in ids:
					print("TESTI VIKA vaala: ovi %s puuttuu" % want)
					vikoja += 1
			if v.lava_door == Vector3.ZERO:
				print("TESTI VIKA vaala: lavan ovi puuttuu")
				vikoja += 1
		v.queue_free()
		await get_tree().process_frame
	print("KK valmis, vikoja %d" % vikoja)
	get_tree().quit()
