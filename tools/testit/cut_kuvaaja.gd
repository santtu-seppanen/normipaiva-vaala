extends Node
## Välianimaation kuvasarja: cutscene.gd _begin lisää tämän, kun ympäristössä on CUT_KUVAT=<kansio>. Kuva CUT_VALI sekunnin
## välein (oletus 2,5) kohtauksen omalla kellolla, tiedosto <kohtaus>_<nn>_<sekunnit>.png. Kohtauksen nimi tulee kutsupinosta.
## Tauolla (cutscene.test_pysayta) otetaan vain yksi kuva. OHITA: ei kuvata.
## Ajuri: tools/testit/cutscenet.gd, koontiarkki: tools/testit/cut_arkki.sh.

const Ruutu := preload("res://tools/testit/ruutu.gd")
const OHITA := ["sauna_relax", "pentti_ride", "pentti_tour", "kehys_alku"]

var cs: Node
var nimi := ""
var _tyot: Array[int] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if nimi in OHITA:
		queue_free()
		return
	_aja()


## Ajuri (cutscenet.gd) antaa kohtauksen oman nimen metatiedossa: samaa funktiota ajetaan monella sisällöllä.
func _nimi() -> String:
	return String(cs.get_meta("cut_nimi", nimi))


func _aja() -> void:
	var dir := OS.get_environment("CUT_KUVAT")
	DirAccess.make_dir_recursive_absolute(dir)
	var vali := float(OS.get_environment("CUT_VALI")) if OS.has_environment("CUT_VALI") else 2.5
	var t0: float = cs._now_ms()
	var seuraava := 0.8
	var n := 0
	var tauko := ""
	while is_instance_valid(cs) and cs.busy:
		var t: float = (cs._now_ms() - t0) / 1000.0
		if t >= seuraava and not (cs.test_odottaa != "" and cs.test_odottaa == tauko):
			tauko = cs.test_odottaa
			var im: Image = await Ruutu.otos(self)
			# Tallennus säikeessä: pääsäikeessä se pysäyttäisi ruudun, ja kohtauksen kello jäisi odotuksista jälkeen.
			# Lambda pitää kuvan elossa (Callable ei kasvata RefCountedin viitettä).
			var polku := dir.path_join("%s_%02d_%04.1f.png" % [_nimi(), n, t])
			_tyot.append(WorkerThreadPool.add_task(func() -> void: im.save_png(polku)))
			n += 1
			seuraava = t + vali
		await get_tree().process_frame
	for id: int in _tyot:
		WorkerThreadPool.wait_for_task_completion(id)
	print("CUT %s: %.1f s, %d kuvaa" % [_nimi(), (cs._now_ms() - t0) / 1000.0, n])
	queue_free()
