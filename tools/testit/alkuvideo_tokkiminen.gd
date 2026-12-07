extends SceneTree
## Alkuvideon tökkiminen (docs/kehitys.md): HOME=$TMPDIR/normipaiva_ajot/home godot --path . --script tools/testit/alkuvideo_tokkiminen.gd
## (oma HOME: ei koske pelaajan tallennukseen). käynnistää mainin alkuvideon kanssa ja mittaa ruutujen välit niin kauan kuin video soi
## (myös ruutu, jonka aikana video lakkasi soimasta). Lopuksi lataus valmis -> tulos.
var main: Node
var t_prev := 0
var gaps: Array[int] = []
var t0 := 0
var soi_ennen := false
var done := false
var video_alku := -1
func _initialize() -> void:
	load("res://scripts/main.gd").new_game_intro = true
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	t0 = Time.get_ticks_msec()
	t_prev = t0
func _process(_d: float) -> bool:
	var now := Time.get_ticks_msec()
	var v = main.get("_alkuvideo")
	var ok: bool = v != null and is_instance_valid(v)
	var soi: bool = ok and v._player.is_playing()
	if soi and video_alku < 0:
		video_alku = now
	if soi_ennen:  # ruutu alkoi videon soidessa
		gaps.append(now - t_prev)
		if now - t_prev > 100:
			print("TOKKIMINEN %d jumi %d ms (%.1f s videota), vaihe: %s" % [now, now - t_prev, (now - video_alku) / 1000.0, v.load_text if ok else "?"])
	soi_ennen = soi
	if ok and v.loaded and not done:
		done = true
		var g := gaps.duplicate()
		g.sort()
		var n50 := g.filter(func(x: int) -> bool: return x > 50).size()
		var s50 := 0
		for x in g:
			if x > 50: s50 += x
		print("TOKKIMINEN video alkoi %d ms, lataus valmis %d ms, ruutuja videon aikana %d, >50 ms %d (yht. %d ms), pisin %d ms" % [video_alku - t0, now - t0, g.size(), n50, s50, g[-1] if g.size() > 0 else 0])
		quit()
	t_prev = now
	if now - t0 > 150000:
		print("TOKKIMINEN aikaraja")
		quit()
	return false
