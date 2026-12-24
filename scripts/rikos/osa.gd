extends RefCounted
## Huumekaupan riskien osan pohja (scripts/rikos/*.gd: velka, valeostaja, epaluulo, yliannos, huijari, autovarkaus).
## main.gd lataa osat RIKOS_OSAT-listasta (_rikos_init) ja kysyy jokaiselta samoissa kohdissa: puhe, logiikka, tapahtumat,
## uusi päivä, tallennus, päiväkirja ja tappelun loppu. Osa perii tämän (extends "res://scripts/rikos/osa.gd", ei
## class_name) ja korvaa vain tarvitsemansa. Osa ei koske toisen osan tiedostoon: tieto kulkee game._rikos_event-kautta
## tai game.rikos_osa(nimi)-haulla. Luvut ovat pelin omia yksiköitä, eivät todellisia annoksia tai määriä.

var game: Node  # main.gd
var nimi := ""  # tiedoston nimi ilman .gd:tä (main.gd asettaa ennen setup()-kutsua)

## Puhujat, joiden puheen tämä osa hoitaa (hello, options, choose, juttu). Nimet ja värit ovat main.gd TALKERS-vakiossa.
## Osa asettaa listan _init():ssä (vakiota ei voi määritellä aliluokassa uudelleen).
var talkers: Array = []

var neittavalla := false  # tick pyörii Neittävällä myös ennen kuin Vaalan kartta on rakennettu (main.gd _neittava_logic)


## Kerran pelin alussa ennen tallennuksen latausta (maailma on jo rakennettu).
func setup() -> void:
	pass


## Joka ruutu ulkona Vaalassa (main.gd _vaala_logic): e = E painettu.
func tick(_e: bool) -> void:
	pass


## Joka ruutu Kajaanissa (main.gd tila "in_kajaani"): e = E painettu.
func tick_kajaani(_e: bool) -> void:
	pass


## Kajaanin kohteen E (kajaani.gd acted, main.gd _on_kajaani_acted): true = osa hoiti kohteen. Sama koukku saa myös
## Kajaanin sisätilojen kohdat etuliitteellä: "taneli_<kohta>" (Pitkä Taneli: tero, visa, tiski, ...; main.gd
## _on_taneli_acted) ja "linja_<kohta>" (linja-autoasema: tiski, kioski, taulu ja osien omat; _on_linja_acted).
## Kohteet "linna", "asema" ja muut kysytään osilta ennen pelin omaa viestiä.
func kajaani_acted(_kind: String) -> bool:
	return false


## Repun tavarat: [[kuvake, nimi], ...] (main.gd inventory_items).
func tavarat() -> Array:
	return []


## Tervehdys keskustelun alkuun; "" = ei omaa (seuraava osa tai pelin oma tervehdys).
func hello(_who: String) -> String:
	return ""


## Lisää keskusteluvalintoja listaan o (game._opt(id, teksti, ok, syy)). Valinnan id alkaa osan nimellä ("velka_maksa").
func options(_who: String, _o: Array) -> void:
	pass


## Valinta tehty: true = osa hoiti sen (keskustelu ei jatka pelin omiin valintoihin).
func choose(_id: String) -> bool:
	return false


## Tapahtuma game._rikos_event(ev, data): "myynti" {key, paikka: "vaala"},
## "otto" {key, pot}, "pidatys" {} (_rikos_loppu), "pubivisa" {oikein} (Pitkän Tanelin visa laskettu, main.gd
## _quiz_answer), "runo" {ok, oikein, quit} (Runoviikon lausunta, rikos/runoviikko.gd) sekä osien omat ("hylkasi",
## "epaluulo" {n}).
func on_event(_ev: String, _data: Dictionary) -> void:
	pass


## Päiväkirjan vaiheen edistyminen (quests.gd "progress", main.gd quest_progress): "" = ei tämän osan avain.
func progress(_key: String) -> String:
	return ""


## Uuden päivän alku (_new_day): palauttaa aamun ruutuviestin rivin (main.gd _morning_info, ei aamulappuun; "" = ei mitään).
## at_m = herätys mökillä.
func aamu(_at_m: bool) -> String:
	return ""


## Päiväkirjan Riskit-sivun osio: {"otsikko": String, "rivit": Array[String]} tai {} (ei mitään näytettävää).
## Ei saa muuttaa tilaa (journal_data kutsuu tallennusta).
func riskit() -> Dictionary:
	return {}


## Diilitappelu, jonka tämä osa aloitti (game._rikos_fight = self): palauttaa loppuviestin.
func fight_end(_won: bool) -> String:
	return ""


## Testikohtaus --scene=riskit --riski=<nimi> [--arg=...]: tulostaa tilasiirtymät ja "TESTI VIKA ...", jos kriteeri pettää.
func testi(_arg: String) -> void:
	pass


## Tallennus omaan ConfigFile-osioon "rikos_<nimi>"; latauksessa oletusarvot vanhoille tallennuksille.
func save_to(_cfg: ConfigFile) -> void:
	pass


func load_from(_cfg: ConfigFile) -> void:
	pass


## main.gd vapautuu (sulkeminen tai kohtauksen uudelleenlataus): pura viittaussilmukat (apuolio, joka viittaa takaisin
## osaan), muuten RefCounted-oliot eivät vapaudu ja Godot varoittaa vuodoista sulkiessa.
func vapauta() -> void:
	pass


## ConfigFile-sanakirjan arvot kokonaisluvuiksi .
static func _ints(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = int(d[k])
	return out
