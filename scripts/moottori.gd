extends RefCounted
## Moottoriäänet kerroksina: sama ajoneuvo äänitettynä tyhjäkäynnillä, ajossa ja kovilla kierroksilla. Kerrokset soivat
## yhtä aikaa samassa soittimessa (AudioStreamSynchronized), ja kierrosten mukaan kuuluu niistä sopivin, joten ääni ei
## vingu nopeutettuna tyhjäkäyntinä. Tiedostot on hidastettu valmiiksi peruskierroksille (rakenna_efektit.py `hidas`):
## pitch_scale 1,0 = tyhjäkäynti ja kaikki kerrokset nousevat samalla kertoimella.
##
## Käyttö: `var p := Moottori.soitin(self, "auto", -6.0)` (oma auto, ei paikkaa) tai `Moottori.silmukka(node, "auto", -4.0)`
## (3D), ja joka ruutu `Moottori.kierrokset(p, r)` tai `Moottori.aja(p, nopeus, kaasu, delta)`.

## laji -> [[ääni, kierrokset suhteessa tyhjäkäyntiin, joilla se on äänitetty], ...]
const KERROKSET := {
	"auto": [["auto_tyhja", 1.0], ["auto_ajo", 1.93], ["auto_veto", 2.62]],
	"mopo": [["mopo_tyhja", 1.0], ["mopo_ajo", 2.54], ["mopo_veto", 4.23]],
	"vene": [["muskelivene_tyhja", 1.0], ["muskelivene_ajo", 2.58]],
	"bussi": [["bussi_tyhja", 1.0]],
	"leikkuri": [["leikkuri", 1.0], ["leikkuri_kuorma", 1.0]],  # kerrokset kuorman mukaan (kuorma)
}
## Vaihteisto: nopeudet (m/s), joilla vaihdetaan ylös, ja kierrokset vaihtohetkellä.
const VAIHTEET := {
	"auto": [[4.5, 9.0, 15.0, 30.0], 2.75],
	"mopo": [[3.5, 7.0, 13.0], 4.4],
	"vene": [[14.0], 3.0],
	"bussi": [[3.0, 6.5, 11.0, 24.0], 1.95],
}
const VAIHTO_ALAS := 0.62  # alas, kun nopeus putoaa tähän osaan edellisen vaihteen rajasta


static func virta(laji: String) -> AudioStream:
	var st := AudioStreamSynchronized.new()
	var k: Array = KERROKSET[laji]
	st.stream_count = k.size()
	for i in k.size():
		st.set_sync_stream(i, Sfx.stream(k[i][0]))
	if laji == "leikkuri":
		_teho(st, 1, 0.0)
	else:
		_kerrokset(st, laji, 1.0)
	return st


## Sijainniton soitin (pelaajan oma ajoneuvo). Ei soi vielä: kutsuja käynnistää play():lla.
static func soitin(node: Node, laji: String, volume_db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = virta(laji)
	p.bus = "SFX"
	p.volume_db = volume_db
	p.set_meta("moottori", laji)
	node.add_child(p)
	return p


## Sijainnillinen moottori solmussa, soi heti (kuten Sfx.loop_on).
static func silmukka(node: Node3D, laji: String, volume_db := 0.0) -> AudioStreamPlayer3D:
	var p := Sfx.soitin3d(virta(laji), volume_db, 1.0)
	p.set_meta("moottori", laji)
	p.autoplay = true  # solmu voi olla vielä irti puusta (Kajaanin rakennus taustalla): soi, kun se liitetään
	node.add_child(p)
	if p.is_inside_tree() and not p.playing:
		p.play()
	return p


## Vaihtaa soittimen moottorin toiseksi (mopo.gd: mopon selästä autoon ja takaisin). Jatkaa soimista, jos soi.
static func vaihda(p: Node, laji: String) -> void:
	if p.get_meta("moottori", "") == laji:
		return
	var soi: bool = p.playing
	p.stream = virta(laji)
	p.set_meta("moottori", laji)
	p.set_meta("vaihde", 0)
	p.set_meta("r", 1.0)
	if soi:
		p.play()


## Kierrokset r suhteessa tyhjäkäyntiin (1 = tyhjäkäynti): sävelkorkeus ja kerrosten voimakkuudet.
static func kierrokset(p: Node, r: float) -> void:
	r = maxf(r, 0.4)
	p.pitch_scale = r * float(p.get_meta("saato", 1.0))  # yksilön viritys (traffic_car.gd): sama äänite, eri auto
	_kerrokset(p.stream, p.get_meta("moottori"), r)


## Kierrokset nopeudesta (m/s) ja kaasusta (0..1) vaihteiston läpi: ylös kiihdytettäessä, pykälä alas hidastettaessa.
## Palauttaa kierrokset (testit ja mittarit).
static func aja(p: Node, nopeus: float, kaasu: float, delta: float) -> float:
	var vl: Array = VAIHTEET[p.get_meta("moottori")]
	var rajat: Array = vl[0]
	var v := absf(nopeus)
	var g: int = p.get_meta("vaihde", 0)
	if g < rajat.size() - 1 and v > float(rajat[g]):
		g += 1
	elif g > 0 and v < float(rajat[g - 1]) * VAIHTO_ALAS:
		g -= 1
	p.set_meta("vaihde", g)
	var kohde := maxf(1.0 + 0.35 * kaasu, float(vl[1]) * v / float(rajat[g]) * lerpf(0.92, 1.0, kaasu)) if v > 0.4 else 1.0 + 0.5 * kaasu
	var r: float = p.get_meta("r", 1.0)
	r = lerpf(r, kohde, 1.0 - exp(-(9.0 if kohde > r else 6.0) * delta))
	p.set_meta("r", r)
	kierrokset(p, r)
	return r


## Kahden kerroksen moottori kuorman mukaan (0 = vapaalla, 1 = täysi kuorma); sävelkorkeuden säätää kutsuja.
static func kuorma(p: Node, k: float) -> void:
	_teho(p.stream, 0, cos(k * PI / 2.0))
	_teho(p.stream, 1, sin(k * PI / 2.0))


## Kerrosten voimakkuudet: kahden lähimmän äänityksen välillä tehon säilyttävä häivytys kierrosten logaritmin mukaan.
static func _kerrokset(st: AudioStream, laji: String, r: float) -> void:
	var k: Array = KERROKSET[laji]
	for i in k.size():
		var w := 1.0
		if i > 0 and r < float(k[i][1]):
			w = clampf(log(r / float(k[i - 1][1])) / log(float(k[i][1]) / float(k[i - 1][1])), 0.0, 1.0)
		elif i < k.size() - 1 and r > float(k[i][1]):
			w = clampf(log(float(k[i + 1][1]) / r) / log(float(k[i + 1][1]) / float(k[i][1])), 0.0, 1.0)
		_teho(st, i, sin(w * PI / 2.0))


static func _teho(st: AudioStream, i: int, v: float) -> void:
	(st as AudioStreamSynchronized).set_sync_stream_volume(i, linear_to_db(maxf(v, 0.0001)))
