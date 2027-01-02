extends RefCounted
## Santtu muistuttaa tarinasta (docs/tarinan-ohjaus.md): kun päätarina on seissyt pelivuorokauden, Santtu huikkaa pihalla
## tai soittaa kännykkään ja kertoo seuraavan askeleen ja syyn siihen. Enintään KERRAT kertaa samasta vaiheesta: joka
## jättää tarinan sikseen, saa olla rauhassa. Edistyminen on quests.gd edistys (tehdyt vaiheet ja kesken olevan vaiheen
## luvut), ja hetken valitsee main.gd _santtu_muistuttaa.

const HILJAA_MIN := 1440.0  # peliminuutteja ilman edistystä
const KERRAT := 2
const KLO := Vector2(8 * 60, 21 * 60)  # Santtu ei soittele yöllä

## Vaihe (quests.gd tavoite_vaihe) -> Santun sanat. Pituus enintään 110 merkkiä: puhekuplassa on kahdeksan riviä. Ilman
## riviä ei muistuteta: ensimmäinen ilta, päivän hommat (lappu kertoo ne) ja muuttoaamu.
const RIVIT := {
	"puhu:santtu": "Tuuppa tänne, mulla ois sulle asiaa.",
	"sauna": "Savusauna pitäs saaha kuntoon ennen muuta. Kysy, jos et tiijä, mistä alottaa.",
	"loylyt": "Sauna on kunnossa, eikä kukaan oo vielä lämmittäny. Halot on pinossa.",
	"m_kaisua": "Kaisuan isäntä kyseli taas apua. Hoija se, niin mopon avaimet on askelen lähempänä.",
	"m_niitto": "Kaisuan heinät on vielä kesken. Tee ne loppuun, niin mopon avaimet on lähempänä.",
	"m_karhous": "Kaisuan heinät on vielä kesken. Tee ne loppuun, niin mopon avaimet on lähempänä.",
	"m_paalaus": "Kaisuan heinät on vielä kesken. Tee ne loppuun, niin mopon avaimet on lähempänä.",
	"m_latoon": "Kaisuan paalit on vielä pellolla. Vie ne latoon ennenku sataa.",
	"m_paalikauppa": "Raijan lehmät oottaa paalia. Ei jätetä naapuria pulaan.",
	"t_alku": "Tuuppa tänne, mulla ois sulle asiaa.",
	"t_terva": "Tynnyrisauna on vielä kesken, ja terva puuttuu. Ku sauna on valmis, puhutaan mopon avaimista.",
	"t_laudat": "Tynnyrisauna on vielä kesken, ja laudat puuttuu. Ku sauna on valmis, puhutaan mopon avaimista.",
	"t_vanteet": "Tynnyrisauna on vielä kesken, ja vanteet on Kaisualla. Ku se on valmis, puhutaan mopon avaimista.",
	"t_kuljetus": "Tarvikkeet on kasassa. Pyyä Kaisuan isäntää viemään ne laavulle, niin päästään alottaan.",
	"t_korjaus": "Lupasin sen tynnyrisaunan kylälle kesäks. Ku se on korjattu, puhutaan mopon avaimista.",
	"t_loylyt": "Tynnyrisauna on valmis ja löylyt ottamatta. Mennään jo.",
	"avaimet": "Tuu käymään tässä. Mulla ois sulle ne mopon avaimet.",
	"siitari": "Ootko sää jo käyny Siitarissa? Siellä ne tietää, mitä kylällä tapahtuu.",
	"puhu:siitari": "Kylään ei kotiudu mökillä istumalla. Kysy Siitarista, missä täällä tanssitaan.",
	"lava": "Lavalla on illalla tanssit. Siellä sitä kylään kotiutuu, ei mökillä istumalla.",
	"v_tyokkari": "Käy siellä työkkärissä. Ei toisten nurkissa loputtomiin asuta, ja omaan kämppään tarvii rahaa.",
	"v_helena": "Aseman laiturilla kuulemma seisoo iltaisin joku matkalaukun kanssa. Kävisikkö kattomassa?",
	"puhu:nuoret": "Kylällä kysellään, kuka sää oot. Käy näyttämässä Zabukin mopopojille.",
	"kiihdytys": "Kylällä kysellään, kuka sää oot. Mopopojat uskoo vasta, ku häviää.",
	"v_talbot": "Amiksilla on Talbot levällään. Auta niitä, niin kylällä tiietään, kuka sää oot.",
	"v_turnajaiset": "Torilla ois ne mopoturnajaiset. Haasta sankkopääritari, niin kylällä tiietään, kuka sää oot.",
	"h_laituri": "Se Helena seisoo vieläki asemalla. Vie sille kylmää juotavaa ja kyyti saunalle.",
	"h_duetto": "Helena kuulemma istuu iltaisin yksin Siitarissa. Ei se karaoke oo ketään tappanu.",
	"h_valssi": "Vie se Helena joskus lavalle. Valssi ei paljo vaadi, ku ei talla varpaille.",
	"h_paapeli": "Koska sää tuot sen Helenan tänne mökille? Kahvit on keitetty.",
	"h_lupaus": "Helena on kuulemma lähössä Kajaaniin. Puhu sille ennenku juna menee.",
	"k_avain": "Sulla pitäs olla jo oma kämppä Vaalassa. Jonneki sen Helenanki pitää osata soittaa.",
	"k_muutto": "Sulla on avain, ja tavarat on vielä täällä. Tehään se muutto, mää tuon nojatuolin.",
	"k_kajaani": "Ootko sää käyny kämpällä? Helena kuulemma yrittää soittaa sinne.",
	"k7_toimeentulo": "Onko sulla siellä Kajaanissa jo töitä? Ilman palkkaa ei saa kämppääkään.",
	"k7_asunto": "Ei Kajaanissa hotellissa asuta. Kysy Helenalta kämppää, tai kato Valjuksen ilmoitustaulu.",
	"m8_raha": "Takuuvuokra ei tipu taivaasta. Täällä ois pihahommia, ja lisähommista mää maksan.",
	"m8_muutto": "Mitä sää vielä ootat? Kajaanin kämppä on tyhjillään, ja sää oot tehny sen eteen töitä.",
}

var paalla := true  # testiajossa pois (main.gd), paitsi omassa testissä
var merkki := ""  # tarinan tila viimeksi (quests.gd edistys)
var alkoi := -1.0  # peliminuutit, joista tarina on seissyt; muistutus alkaa laskun alusta
var kerrat := {}  # vaihe -> montako kertaa muistutettu


func paivita(m: String, nyt: float) -> void:
	if m != merkki or alkoi < 0.0 or nyt < alkoi:
		merkki = m
		alkoi = nyt


## Onko aika muistuttaa tästä vaiheesta: nyt = pelin alusta kuluneet minuutit, klo = kellonaika minuutteina.
func aika(vaihe: String, nyt: float, klo: float) -> bool:
	return paalla and RIVIT.has(vaihe) and alkoi >= 0.0 and nyt - alkoi >= HILJAA_MIN and klo >= KLO.x and klo < KLO.y \
		and int(kerrat.get(vaihe, 0)) < KERRAT


func sanottu(vaihe: String, nyt: float) -> void:
	kerrat[vaihe] = int(kerrat.get(vaihe, 0)) + 1
	alkoi = nyt


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("santtu_muistutus", "merkki", merkki)
	cfg.set_value("santtu_muistutus", "alkoi", alkoi)
	cfg.set_value("santtu_muistutus", "kerrat", kerrat)


## Vanhassa tallennuksessa ei ole osiota: lasku alkaa latauksesta.
func load_from(cfg: ConfigFile) -> void:
	merkki = cfg.get_value("santtu_muistutus", "merkki", "")
	alkoi = cfg.get_value("santtu_muistutus", "alkoi", -1.0)
	kerrat = Dictionary(cfg.get_value("santtu_muistutus", "kerrat", {})).duplicate()
