extends RefCounted
## Koivupölkyn, tukin ja halon pinta (shaders/tuohi.gdshader): tuohi (tai manty(): kilpikaarna), vuosirenkaat ja halkaisupinta. Kappaleen oman
## Y-akselin pitää olla pölkyn akseli ja origon akselilla. Materiaalit jaetaan säteen ja siemenen mukaan.

static var _koivut := {}


static func manty(sade: float, siemen := 0) -> ShaderMaterial:
	return koivu(sade, siemen, true)


## Vuosia ulkona ollut männyn pölkky (istuimet, pilkkomispölkky): harmaantunut sahauspinta, maa = maan raja alapäästä (m).
static func vanha(sade: float, siemen := 0, harmaa := 1.0, maa := 0.0) -> ShaderMaterial:
	var avain := "vanha_%.3f_%d_%.2f_%.2f" % [sade, siemen, harmaa, maa]
	if not _koivut.has(avain):
		var m: ShaderMaterial = koivu(sade, siemen, true).duplicate()
		m.set_shader_parameter("harmaa", harmaa)
		m.set_shader_parameter("maa", maa)
		_koivut[avain] = m
	return _koivut[avain]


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
