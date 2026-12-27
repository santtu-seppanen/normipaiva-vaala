extends RefCounted
## Selainversion toinen paketti (tools/web/jaa_paketti.py): äänet, alkuvideo ja myöhemmin tarvittavat hahmot ja kuvat
## haetaan taustalla, kun peli on jo käynnissä, ja liitetään peliin ennen kuin peli alkaa (main.gd). Haku on sivun
## omassa säikeessä (window.loput), koska säikeetön peli jumittaa sivun maailman rakennuksen ajaksi. Muualla kuin
## selaimessa ja jakamattomassa paketissa kaikki on heti paikallaan.

const POLKU := "/tmp/loput.pck"  # selaimen muistissa oleva tiedosto, ei tallennu levylle

static var _odottaa := OS.has_feature("web") and bool(JavaScriptBridge.eval("!!window.loput", true))


## Puuttuvatko loput tiedostot vielä?
static func puuttuu() -> bool:
	return _odottaa


static func aloita() -> void:
	if _odottaa:
		JavaScriptBridge.eval("window.loput.hae()", true)


## Odottaa, että kaikki on haettu, ja liittää paketin. nayta(osuus 0..1) joka ruudussa (saa jäädä
## odottamaan: main.gd _keskeyta).
static func odota(puu: SceneTree, nayta: Callable) -> void:
	aloita()
	while _odottaa:
		if str(JavaScriptBridge.eval("window.loput.tila", true)) == "haettu":
			JavaScriptBridge.eval("window.loput.liita('%s')" % POLKU, true)
			if not ProjectSettings.load_resource_pack(POLKU):
				push_error("loput.pck ei auennut: äänet ja osa hahmoista puuttuu")
			_odottaa = false
			return
		await nayta.call(float(JavaScriptBridge.eval("window.loput.saatu / window.loput.koko", true)))
		await puu.process_frame
