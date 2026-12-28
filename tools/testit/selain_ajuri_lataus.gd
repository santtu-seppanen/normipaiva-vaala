extends Node
## selain_mittaus.py:n ajuri: pelkkä uuden pelin lataus ja pihan ensimmäiset ruudut. Tulostaa myös, montako varjostinta peli sai
## valmiina (tools/web/varjostimet.js: osumat ja ohi).

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var m: Node
	while true:
		await get_tree().process_frame
		m = get_tree().current_scene
		if m != null and "ladattu" in m and m.ladattu:
			break
	print("MITTA ladattu, varjostimet ennakkoon: %s" % JavaScriptBridge.eval("JSON.stringify(window.varjostimet || {})", true))
	get_tree().paused = false
	var osat := []
	for i in 12:
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		osat.append(Time.get_ticks_msec() - t)
	print("MITTA alku: 0 ms, pisin %d, ruudut %s" % [osat.max(), osat])
	print("MITTA LOPPU")
