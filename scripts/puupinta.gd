extends RefCounted
## Koivupölkyn, tukin ja halon pinta (shaders/tuohi.gdshader): tuohi (tai manty(): kilpikaarna), vuosirenkaat ja halkaisupinta. Kappaleen oman
## Y-akselin pitää olla pölkyn akseli ja origon akselilla. Materiaalit jaetaan säteen ja siemenen mukaan.

static var _koivut := {}


static func manty(sade: float, siemen := 0) -> ShaderMaterial:
	return koivu(sade, siemen, true)


static func koivu(sade: float, siemen := 0, havu := false) -> ShaderMaterial:
	var avain := "%.3f_%d_%s" % [sade, siemen, havu]
	if not _koivut.has(avain):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/tuohi.gdshader")
		m.set_shader_parameter("sade", sade)
		m.set_shader_parameter("siemen", float(siemen) * 1.37)
		m.set_shader_parameter("havu", 1.0 if havu else 0.0)
		_koivut[avain] = m
	return _koivut[avain]
