extends "res://scripts/rikos/osa.gd"
## Helena asemalaiturilla (vain aikuisille, koska sauna on yläosattomissa): illalla klo 18–21 Vaalan asemalaiturilla seisoo
## Helena (Cutscene.HELENA, punainen tuubitoppi ja shortsit) matkalaukkunsa vieressä. Kyyti Kajaanista jäi tulematta ja puhelin on
## tyhjä. Hän pyytää kyydin "johonki, missä on lämmintä ja kylmää juotavaa": pelaaja tuo K-Market Tervaportista kylmät
## (kuutonen tai Koskenkorva, ostettu pyynnön jälkeen; repun vanhat kaljat ovat lämpimiä), ja Helena nousee mopon
## takapenkille (mopo.gd set_passenger, sama istuma-asento kuin Santulla). Uiton saunalla (ovi "uittosauna") sauna-
## välikohtaus on Helenan kanssa (main.gd helena_vaalassa -> cutscene.gd sauna_guest = "helena"), ja sen jälkeen Helena
## kuivattelee loppupäivän Uiton laiturilla (_tick_uitto) eikä ole enää asemalla. Ilman kylmiä klo 21 Helena lähtee
## illan viimeisellä junalla.
## Osa käyttää rikos-osien rajapintaa kuten Pentti (osa.gd: puhe, logiikka, tapahtumat, aamu, tallennus, testi).
## Kehys: Helenan juuri laiturin pinnalla, -Z = kasvot. Laiturin akselit vaala.gd _build_station: along = radan suunta,
## across = asemarakennukselta raiteelle.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Cut := preload("res://scripts/cutscene.gd")

const AUKI := Vector2(18 * 60, 21 * 60)
const PUHE_R := 2.6
const NAKYY_R := 160.0
const HUUTO_R := 14.0
const HUUTO_VALI := 9.0
const LAUKKU := Vector3(0.44, 0.66, 0.26)  # kovakuorinen matkalaukku: leveys, korkeus (ilman pyöriä), syvyys
const LAUKKU_PYORA := 0.06  # pyörien korkeus: kuori alkaa tästä
const LAUKKU_SIVU := 0.65  # laukun keskipiste Helenan oikealla puolella (Helena kääntyy tulijaan: jalat eivät osu laukkuun)
const LAITURI_YLA := 0.275  # laiturilaatan yläpinta laiturin keskikohdan maanpinnasta (vaala.gd: laatta 0,55, keskellä)
const VALI_LAITURI := 11.0  # vähintään näin kaukana junaan nousun kohdasta (ovi "laituri", r 7)
## Takapenkin asento (mopo.gd make_passenger) Helenalle: reidet olivat satulassa 6,4 cm ja takakotelossa 4,4 cm
## (Asento.solids), joten ylemmäs ja vähän taakse. Kädet ja jalat ovat mopon kehyksessä, eivät siirry.
const KYYTI_NOSTO := 0.07
const KYYTI_TAAKSE := 0.04
## Helena nousee kyytiin vain, kun mopo on enintään näin kaukana pelaajasta: aseman oven edestä laiturin Helenalle on
## 1:1-Vaalassa ~65 m (testi helena_vaala), joten aseman piha kelpaa, satojen metrien päässä oleva mopo ei.
const KYYTI_R := 90.0
const SAUNA_MOPO_R := 40.0  # Helena saunaan vain, kun mopo on Uiton pihassa (enintään näin kaukana saunan ovesta)

const HELLO_EKA := "No moikka. Kaveri lupas hakea mut tästä Kajaaniin, eikä sitä kuulu. Ja puhelin on ihan tyhjä. Seison tässä laukun kanssa ku mikäki unohtunut matkatavara."
const HELLO_TAAS := "Taas mää tässä. Kyyti jätti taas tulematta. Ei kai sulla sattuis olemaan mopoa?"
const HELLO_ODOTTAA := "Joko? Kylmät Tervaportin K-Marketista. Mää ootan tässä, viimenen juna lähtee yheksältä."
const HELLO_KYLMAT := "Kilisekö se kassi? Kuulosti kylmältä."
const PYYNTO := "Kyytiä mää tarviin. Vie mut johonki, missä on lämmintä ja kylmää juotavaa. Mut kylmät ensin, en mää tyhjin käsin lähe. Tervaportin K-Marketista saa, ja yheksältä lähtee viimenen juna."
const LAMPIMAT := "Noi sun repun kaljat on haaleeta lientä. Kylmät mää sanoin, suoraan kaupan kylmiöstä."
const LAHE := "No niin! Laukku jää baariin säilöön, ja mää taakse. Lämmintä ja kylmää... Uiton sauna Uitontien päässä, ois siinä."
const EI := "No mee sitte. Mää jäätyn tähän laiturille."
const LINES := [
	"Mää oon Helena. Kajaanista, ku tiedät sen paikan. Paperitehdas, linna ja kaks baaria.",
	"Kaveri lupas tulla seittemältä. Nyt on puhelin tyhjä, eikä kukaan tiiä missä mää oon.",
	"Laukussa on bikinit ja kolme mekkoa. Ei yhtään järkevää vaatetta.",
	"Vaala on kaunis paikka. Hiljanen. Liian hiljanen, jos ei oo kyytiä.",
	"Tässä laiturilla tuulee. Ihan ku Oulujärvi puhaltais suoraan mekon läpi.",
	"Viimenen juna lähtee yheksältä. Jos mää en keksi muuta, mää istun siinä Ouluun asti.",
]
const HUUDOT := ["Hei! Sulla on mopo?", "Kylmää juotavaa ja lämmintä, siinä mun toiveet.", "Puhelin on tyhjä, ja kyyti jätti."]
const LAHTI := "Kaukaa kuuluu junan vihellys. Helena lähti illan viimeisellä junalla."
const PUDOTUS := "Helena hyppäsi kyydistä: \"Tää ei oo mikään sauna. Mää meen junalla.\""

## Luku 5 Helena (#169, docs/tarinarunko.md): ensimmäisen saunan jälkeen Helena jää viikoksi serkun luo Sahanrantaan
## eikä enää odota asemalla: iltaisin SIITARI_AUKI hän istuu Siitarissa (siitari_interior.gd set_helena). Vaiheet ovat
## tarinan lippuja: helena_laituri (sauna, +15), helena_duetto (karaoke, +10 tai yritys +5), helena_valssi (lava, +15),
## helena_paapeli (mökillä Santun luona, +10) ja helena_lupaus (Helena lähtee Kajaaniin: "Tuu sitte ku sulla on
## jotaki"). Lupaus vaatii vaiheet 1–4 ja mittarin helena >= LUPAUS_RAJA.
## Huumetie: Vaalan myynti (tapahtuma "myynti") kantautuu kylän kautta Helenalle (arvio "näkee"-ehdosta, V-257).
## Ensimmäisestä varoitus (−20, Helena sanoo sen seuraavalla kerralla), toisesta hän lähtee aikaisemmalla junalla.
## Takaisin vain velattomana ja KIRJE_PV päivän puhtaalla jaksolla: kirje Kajaanista (lupaus kirjeitse).
const SIITARI_AUKI := Vector2(18 * 60, 23 * 60)
const LUPAUS_RAJA := 45.0  # luvun 5 kertanousut 15+10/5+15+10 = 45–50 (katselmointi: 60 vaati Kiertotien vierailuja)
const KIRJE_PV := 14
const H_LAITURI := 15.0
const H_DUETTO := 10.0
const H_DUETTO_YRITYS := 5.0
const H_VAROITUS := -20.0
const DUETTO_HYVA := 0.5  # karaoken tulos, josta duetto on hyvä
const SIITARI_HELLO := [
	"Moi komistus. Serkku kattoo telkkaria, ja mää tulin kattoon, mitä Vaalan yöelämä tarjoaa. No, sut ainakin.",
	"Siinähän sää. Mää jo luulin, että sää lähit Ouluun ilman mua.",
	"Istu nyt. Täällä on niin hiljasta, että kuulen omat ajatukset.",
]
const SIITARI_LINES := [
	"Kajaanissa on mun sisko. Ja kampaamosta lupas paikan syksyksi. Pitää vaan päästä sinne.",
	"Serkku asuu Sahanrannassa. Sillä on kolme kissaa ja yks mielipide kaikesta.",
	"Mää en oo koskaan ollu tanssilavalla. Kajaanissa käydään vaan baarissa.",
	"Sun Santtu... onko se sun isä? Ei vai. No, joku se sulle on.",
	"Mää tykkään tästä paikasta. Kukaan ei kysy mitään, ja karaoke on aina auki.",
]
const DUETTO_KYSY := "Duetto? Mää oon laulanu vaan suihkussa. No... mennään! Mut sää aloitat."
const DUETTO_HYVA_T := "Helena halaa lavalla: \"Me ollaan hyviä! Seurue taputti ihan oikeesti.\""
const DUETTO_HUONO_T := "Helena nauraa: \"Me oltiin ihan kamalia. Tehään uudestaan joskus.\""
const VAROITUS := "Helena katsoo vakavana: \"Mää kuulin, mitä sää myyt niille teineille. Kylällä puhutaan. Mää oon nähny, mihin se johtaa. Yks kerta. Jos mää kuulen vielä, mää lähen.\""
const LAHTO_HUUME := "Kylällä kerrotaan, että Helena lähti aamujunalla Kajaaniin. Serkun mukaan hän sanoi: \"En mää jää kattoon, ku se myy sitä paskaa.\""
const KIRJE := "Postissa on kirje Kajaanista. Helena: \"Kuulin serkulta, että sää oot lopettanu sen touhun ja velatkin on maksettu. Mää en lupaa mitään. Mut tuu sitte ku sulla on jotaki.\""
const LUPAUS_HELLO := "Mää lähen huomenna Kajaaniin. Sisko soitti, kampaamo ottaa mut jo elokuussa. ... Tuutko sää perästä?"
const LUPAUS_VASTAUS := "Helena hymyilee: \"Tuu sitte ku sulla on jotaki. Asunto, työ, jotain. Mää ootan, mut en ikuisesti.\""
const LUPAUS_LAHTO := "Helena halaa pitkään ja lähtee serkulle pakkaamaan. Aamulla juna Kajaaniin."

const H_VALSSI := 15.0
const H_PAAPELI := 10.0
const LAVALLE_KYSY := "Lavalle? Mää en osaa tanssia valssia. ... Opeta sää. Mää hyppään mopon taakse, ku lähet."
const PAAPELI_KYSY := "Sun mökille? Missä se Santtu asuu? No, nähään sitte se kuuluisa Santtu. Mää tuun mopon taakse."
const VALSSI_T := "Helena nojaa olkapäähän valssin lopussa: \"Kukaan ei oo ennen opettanu mua tanssimaan.\" Hän lähtee kävellen serkulle."
const VALSSI_EI_T := "Helena: \"Ei sitte tanssittu. Mää lähen serkulle.\""
const PAAPELI_SAAPUU := [
	["Santtu", "Vai semmonen kyytiläinen. Päivää. Mää oon Santtu.", "santtu"],
	["Helena", "Helena. Kajaanista. Sää oot se, jolla on tynnyrisauna.", "muu"],
	["Santtu", "Lämmitin sen jo. Ku kuulin mopon, arvasin, ettei se tuu yksin.", "santtu"],
]
const PAAPELI_SANTTU := "Santtu saunan jälkeen kuistilla, kun Helena kuivattelee hiuksiaan: \"Tuo on liian hyvä sulle. Älä sössi.\""

## Luku 6 (#169): Helenan vierailu omassa kämpässä (rikos/kamppa.gd). Siisti Kiertotie +5 (kerran päivässä),
## Gasthausin huone 0, aseman yläkerran laatikot -5.
const H_VIERAILU := 5.0
const KAMPPA_KYSY := "Sun kämppää? No näytä. Mää hyppään mopon taakse, ku lähet."
const VIERAILU := {
	"kiertotie": "Helena kiertää huoneen ja istuu: \"Siisti! Ja ikkunasta näkyy pihakoivu. Tänne mää voisin tulla useemminki.\"",
	"gasthaus": "Helena katsoo kukkatapettia: \"Vähän ankee, mut sun oma. Emäntä tuijotti mua portaissa ku varasta.\"",
	"asema": "Helena katsoo nurkan laatikoita pitkään: \"Mitä noissa on? ... Älä vastaa. Mää en tykkää tästä paikasta.\"",
}
## Luku 7 Kajaani (#170, docs/tarinarunko.md): lupauksen jälkeen, kun Kajaani on auki (lippu kajaani_auki), Helena asuu
## siskonsa luona ja istuu iltaisin TANELI_AUKI Pitkän Tanelin visapöydässä (taneli_interior.gd set_helena, main.gd
## _taneli_helena). Ensitapaaminen asettaa lipun helena_kajaani. Kolme iltaa tarinan lippuina:
## 1. helena_visa: pubivisa yhdessä ("Otetaanko visa yhdessä?", sama ilta): +10, alle kahden oikean +5.
## 2. helena_runo: lausunta Runoviikolla Helenan kuullen (hän seisoo yleisössä helena_visan jälkeen, rikos/runoviikko.gd):
##    onnistunut +10, muuten +5.
## 3. helena_ilmoitus: ilta linnan raunioilla (cutscene.gd helena_linna, vuokrailmoitus "Tämä vois olla meiän."), +10.
## Linnan kutsu muistaa päivän ja kellon; kutsuiltana klo LINNA_KLO jälkeen linnan kohde (kajaani.gd spots "linna")
## aloittaa välianimaation. Rikottu kutsu (päivä vaihtui ennen linnaa): -10 ja seuraavalla kerralla "Mää ootin tunnin."
## Huumetie Kajaanissa: myynti tai kuriirikeikka (tapahtumat "myynti", "kuriiri") seurustelun aikana -10 kerran päivässä
## ja repliikki seuraavalla tapaamisella; tie ei sulkeudu. Ilman Helenaa asunto löytyy Hotelli Valjuksen ilmoitustaululta,
## kun toimeentulo on löytynyt (lippu kajaani_ilmoitus).
const TANELI_AUKI := Vector2(18 * 60, 23 * 60)
const LINNA_KLO := 20 * 60
const PUHE_R_RUNO := 1.3  # Runoviikolla Helenan puhevihje vain lähellä (Hilkan vihje kauempaa, runoviikko.gd PUHE_R)
const H_VISA := 10.0
const H_VISA_HUONO := 5.0
const H_RUNO := 10.0
const H_RUNO_HUONO := 5.0
const H_ILMOITUS := 10.0
const H_RIKOTTU := -10.0
const H_HUUME_KAJ := -10.0
## Linnan illan paikka linnan kehyksessä (kajaani.gd LINNA_C, _lk_world: u kaakkoon, v koilliseen): itäosan pitkän huoneen
## (muurit v 5,0 ja -2,8) itäpäässä holvikaaren (u 8,5, v 1,0) edessä. Pari katsoo länteen (-u) iltaaurinkoon siltaa
## kohti; huone on auki länteen, ja muurit kulkevat auringon suuntaan, joten matala valo pääsee pihalle.
const LINNA_KIVET := 0.07  # mukulakivipiha (kajaani.gd _lk_cobbles h + 0,05, 0,8 m ruudukko) + vara jalkapohjille
const LINNA_U := 5.6
const LINNA_V := 2.4
const LINNA_TORNI := Vector2(-28.6, 0.4)  # länsitorni (Messeniuksen vankila, kajaani.gd LINNA_TOWERS)
const KAJ_EKA := "No siinähän sää! Mää jo luulin, että Vaala piti sut."
const KAJ_HELLO := [
	"Istu. Tää tuoli on varattu sulle, mää sanoin sille yhelle papalle.",
	"Kampaamossa oli tänään kolme permanenttia ja yks itkevä morsian. Nyt mää tarviin lonkeron.",
	"Sisko kysy, kuka se Vaalan poika on. Mää sanoin, että kohta näät.",
]
const KAJ_LINES := [
	"Siskon sohva on liian lyhyt. Jalat roikkuu yli joka yö.",
	"Kampaamon täti sano, että mulla on hyvät kädet. Mää en tiiä, oliko se kehu.",
	"Kajaanissa on enemmän baareja ku Vaalassa ihmisiä. Melekein.",
	"Linnan rauniot näkyy siskon ikkunasta, ku kurkottaa.",
	"Täällä kukaan ei tiiä, mitä Vaalassa tapahtu. Se on hyvä.",
]
const VISA_HELLO := "Tänä iltana on visa. Kolme kysymystä Kajaanista, ja mää tiiän ainaki kaks."
const VISA_ODOTTAA := "No mee hakemaan ne paperit visamestarilta. Mää mietin linnaa."
const VISA_KYSY := "Otetaanko visa yhdessä?"
const VISA_VASTAUS := "Mää tiiän linnan ja Leinon. Sää loput."
const VISA_HYVA := "Me ollaan Kajaanin paras joukkue. Melekein."
const VISA_HUONO := "Ens kerralla mää vastaan kaikkeen."
const RUNO_VIHJE := "Torstaina on Runoviikko Leinon patsaalla. Mää tuun kuunteleen, jos sää lausut."
const RUNO_HELLO := "Mää tulin kuunteleen. Mee nyt lausumaan, Hilkka oottaa."
const RUNO_HELLO_OHI := "Mää oon vieläki ihan pyörällä päästä."
const RUNO_HYVA := "Kukaan ei oo ennen lausunu mulle."
const RUNO_HUONO := "Vähän nuotin vierestä, mut rohkee."
const RUNO_LAUSU := "Kuuntele, ku mää lausun."
const LINNA_KYSY := "Lähetäänkö illalla linnalle? Siellä ei oo ketään."
const LINNA_KYLLA := "Lähetään."
const LINNA_SOVITTU := "Kaheksalta raunioilla. Sillan portaista alas, mää ootan sisäpihalla."
const LINNA_NYT := "Mennään sitte heti. Mää kävelen eellä."
const LINNA_MUISTA := "Kaheksalta linnalla, muistathan."
const LINNA_MESSENIUS := "Messenius istu tuolla vankina. Mää en jaksais viikkoakaan."
const LINNA_ILMOITUS := "Kato. Kaks huonetta ja keittiö. Tämä vois olla meiän."
const LINNA_OOTIN := "Mää ootin tunnin. Linnalla, yksin."
const ILMOITUS_HELLO := ["Mää soitin siihen numeroon. Kattomaan voi tulla ens viikolla.", "Meiän kämppä. Kuulostaa hassulta, eikö?",
	"Sisko sano, että kaks huonetta on liikaa kahelle. Mää sanoin, että kato ite."]
const HUUME_MYYNTI := "Mää kuulin, että sää myyt taas. Kajaani on pieni kaupunki, täällä puhutaan. Mää en jaksa sitä uuestaan."
const HUUME_KURIIRI := "Mitä sää kannat linja-autoasemalle? ... Älä vastaa. Mää en halua tietää."
const KAJ_EI := "Mee vaan. Mää istun tässä vielä yhen lonkeron verran."
const KAJ_EI_RUNO := "Mee vaan. Mää jään kuunteleen."
const VALJUS_KYSY := "Onko ilmoitustaululla vuokra-asuntoja?"
const VALJUS_VASTAUS := "Lehtikankaalla ois yksiö. Soita tuohon numeroon."
var visa_day := -1  # päivä, jona sovittiin visa yhdessä
var linna_day := -1  # linnan kutsun päivä (-1 = ei kutsua)
var linna_klo := -1  # kutsun kellonaika (min)
var linna_ootti := false  # rikottu kutsu: "Mää ootin tunnin." seuraavalla kerralla
var linna_ohi_day := -1  # ilta linnalla nähty: Helena ei enää Tanelissa samana iltana
var kaj_huume_day := -100  # Kajaanin huumetien haitta annettu (kerran päivässä)
var huume_kertomatta := ""  # "myynti" tai "kuriiri": Helena sanoo siitä seuraavalla tapaamisella
var _kaj_sanottu := 0
var _taneli_puhe := false  # Tanelin Helena puhuu (Sitting_Talking), takaisin istumaan keskustelun sulkeutuessa

var vierailu_day := -1
var kutsu := ""  # Siitarissa sovittu kyyti: "lava" tai "paapeli" (Helena nousee mopon taakse, kun lähdet Siitarista)
var kutsu_day := -1
var kyyti_kohde := ""  # kyydissä: "" (sauna asemalta), "lava" tai "paapeli"
var varoitukset := 0
var varoitus_kertomatta := false
var lahtenyt := false  # lähti huumetien takia (luku 5 ei valmistu ennen kirjettä)
var huume_day := -100  # viimeisin huumemyynti
var _sanottu := {}  # Siitarin repliikit

var tavattu := false
var saunat := 0  # saunakerrat Helenan kanssa
var pyynto_day := -1  # päivä, jona Helena pyysi kylmiä
var kylmat_day := -1  # päivä, jona kylmät ostettiin K-Marketista pyynnön jälkeen
var kylmat_laji := ""  # "kalja" (kuutonen) tai "kossu" (Koskenkorva)
var sauna_day := -1  # päivä, jona käytiin saunassa: ei enää asemalla
var lahti_day := -1  # päivä, jona Helena lähti junalla
var lupaus_day := -1  # lupauksen päivä: juna Kajaaniin lähtee vasta seuraavana aamuna (kamppa.gd helena_soittaa)
var kyydissa := false  # mopon takapenkillä
var _v: Dictionary = {}  # laiturin Helena ja laukku (mopo_trip.vaala:n lapsi) ja vaala-solmu "vl"
var _huuto_t := 0.0
var _deck: Array = []


func _init() -> void:
	talkers = ["helena"]


func paikalla() -> bool:
	return saunat == 0 and game._between(game.clock_min, AUKI) and sauna_day != game.day \
		and lahti_day != game.day and not kyydissa


func _t():
	return game.quests.tarina


## Luku 5: Helena istuu Siitarissa iltaisin ensimmäisen saunan jälkeen (ei saunapäivänä, ei lähdettyään eikä lupauksen
## jälkeen: silloin hän on jo Kajaanissa).
func siitarissa() -> bool:
	return saunat > 0 and not lahtenyt and not _t().lippu("helena_lupaus") and sauna_day != game.day \
		and game._between(game.clock_min, SIITARI_AUKI) and not kyydissa and lahti_day != game.day


## Luku 7: Helena asuu Kajaanissa (lupaus annettu ja Kajaani auki; vanha tallennus: näytös III).
func kajaanissa() -> bool:
	return _t().lippu("helena_lupaus") and (_t().lippu("kajaani_auki") or _t().naytos >= 3) and not lahtenyt


## Linnan kutsu tälle illalle (välianimaation jälkeen linna_day = -1).
func linna_kutsuttu() -> bool:
	return linna_day >= 0 and linna_day == game.day


## Kutsuiltana Helena on linnalla klo LINNA_KLO alkaen (tai heti, jos kutsu tuli myöhemmin).
func linna_auki() -> bool:
	return linna_kutsuttu() and game.clock_min >= maxf(LINNA_KLO, float(linna_klo))


## Helena Runoviikon yleisössä: pubivisan jälkeen, kun runoilta on käynnissä (ei kutsuiltana linnalla).
func runoviikossa() -> bool:
	var rv: Object = game.rikos_osa("runoviikko")
	return kajaanissa() and _t().lippu("helena_visa") and rv != null and rv.paikalla() and not linna_auki()


## Helena Pitkän Tanelin visapöydässä illalla: ei Runoviikolla, ei linnalla kutsuiltana eikä linnan illan jälkeen.
func tanelissa() -> bool:
	return kajaanissa() and game._between(game.clock_min, TANELI_AUKI) and not runoviikossa() and not linna_auki() \
		and linna_ohi_day != game.day


## Toimeentulo Kajaanista (luku 7 k7_toimeentulo): paperitehtaan vuoro, koju torilla tai pomon keikat.
func toimeentulo() -> bool:
	var t = _t()
	return t.lippu("tehdas_vuoro") or t.lippu("koju_paikka") or t.lippu("kuriiri_kamppa")


func lupaus_valmis() -> bool:
	var t = _t()
	return t.lippu("helena_laituri") and t.lippu("helena_duetto") and t.lippu("helena_valssi") and t.lippu("helena_paapeli") \
		and t.arvo("helena") >= LUPAUS_RAJA and not t.lippu("helena_lupaus")


## Karaokeduetto ohi (main.gd _start_karaoke duet): hyvä +10, yritys +5, kerran.
func duetto_ohi(score: float) -> String:
	var t = _t()
	var eka: bool = not t.lippu("helena_duetto")
	t.aseta_lippu("helena_duetto")
	if eka:
		t.muuta("helena", H_DUETTO if score >= DUETTO_HYVA else H_DUETTO_YRITYS, "laulettiin yhessä")
	game._save_game()
	return DUETTO_HYVA_T if score >= DUETTO_HYVA else DUETTO_HUONO_T


## Kylmät mukana: ostettu tänään pyynnön jälkeen ja vielä tallella (kalja tai Koskenkorva).
func kylmat() -> bool:
	if kylmat_day != game.day:
		return false
	return game.beers > 0 if kylmat_laji == "kalja" else game.viina_pullot > 0


## Laiturin paikka [paikka (vaala.gd:n kehys), along, across] tai [] (asemaa ei ole).
static func paikka(vl: Node3D) -> Array:
	var st = vl.data.get("keskusta", {}).get("asema")
	if st == null or vl.station_plat == Vector3.ZERO:
		return []
	var along := Vector2(st.along[0], st.along[1]).normalized()
	var pc := Vector2(vl.station_plat.x, vl.station_plat.z)
	var across := pc - Vector2(vl.station_back.x, vl.station_back.z)
	across = (across - along * across.dot(along)).normalized()  # rakennukselta raiteelle
	var half := 0.0
	for q in st.platform:
		half = maxf(half, absf((Vector2(q[0], q[1]) - pc).dot(along)))
	var bu := (Vector2(vl.station_board.x, vl.station_board.z) - pc).dot(along)
	# Junaan nousun kohdasta (ovi "laituri") pituussuunnassa sinne, missä tilaa on enemmän.
	var u := bu + VALI_LAITURI if half - bu > half + bu else bu - VALI_LAITURI
	u = clampf(u, -half + 2.5, half - 2.5)
	# Valaisinpylväät (vaala.gd: -PL/2 + 10,5 + 14k, 0,2 m keskiviivasta rakennukselle): ei pylvään kohdalle.
	for k in int(half * 2.0 / 14.0):
		var lx := -half + 10.5 + k * 14.0
		if absf(u - lx) < 1.5:
			u = lx + (1.5 if u >= lx else -1.5)
	var at := pc + along * u + across * 0.45  # keskiviivalta raiteelle päin: pylväsriviin 0,65 m, reunaan ~1 m
	var y: float = vl.h(pc.x, pc.y) + LAITURI_YLA
	return [Vector3(at.x, y, at.y), Vector3(along.x, 0, along.y), Vector3(across.x, 0, across.y)]


## Helena ja matkalaukku vl:ään laiturille. Kasvot rakennukselle päin (laiturille tulija), laukku oikealla.
func _rakenna(vl: Node3D) -> Dictionary:
	var pk := paikka(vl)
	if pk.is_empty():
		return {}
	var root := Node3D.new()
	root.name = "HelenaLaiturilla"
	vl.add_child(root)
	root.position = pk[0]
	var face: Vector3 = -(pk[2] as Vector3)  # rakennukselle päin
	root.rotation.y = B.yaw_to(face)
	var hl := Looks.make(root, Cut.HELENA)
	hl.play("Idle", 0.0)
	# Laukku Helenan oikealla puolella (-Z = kasvot, joten oikea on +X), kahva ylhäällä.
	var lk := matkalaukku(root)
	lk.position = Vector3(LAUKKU_SIVU, 0, 0.05)
	lk.rotation.y = deg_to_rad(-8.0)
	var body := StaticBody3D.new()
	root.add_child(body)
	body.add_child(B.box_shape(Vector3(0.55, 1.7, 0.4), Vector3(0, 0.85, 0)))
	body.add_child(B.box_shape(Vector3(LAUKKU.x, LAUKKU.y + LAUKKU_PYORA, LAUKKU.z), lk.position + Vector3(0, (LAUKKU.y + LAUKKU_PYORA) / 2.0, 0)))
	var kupla := B.bubble(hl, Vector3(0, 2.05, 0))
	return {"root": root, "helena": hl, "laukku": lk, "body": body, "kupla": kupla, "layer": body.collision_layer, "vl": vl}


## Kovakuorinen matkalaukku: pyörät, kuoren pystyurat, vetoketju keskellä, kulmasuojat, kantokahva ja ulosvedetty
## teleskooppikahva. Sävytys: vaaleampi yläkansi, tummempi pohja. Juuri pyörien alla maassa, +Z = selkäpuoli (kahvat).
static func matkalaukku(parent: Node3D, veto_ylhaalla := true) -> Node3D:
	var lk := Node3D.new()
	lk.name = "Matkalaukku"
	parent.add_child(lk)
	var shell := Color(0.12, 0.47, 0.52)  # petrooli
	var dark := shell.darkened(0.35)
	var light := shell.lightened(0.22)
	var y0 := LAUKKU_PYORA
	var w := LAUKKU.x
	var hgt := LAUKKU.y
	var d := LAUKKU.z
	B.mesh(lk, B.boxm(Vector3(w, hgt * 0.8, d)), Vector3(0, y0 + hgt * 0.5, 0), shell)
	B.mesh(lk, B.boxm(Vector3(w - 0.01, hgt * 0.1, d - 0.01)), Vector3(0, y0 + hgt * 0.95, 0), light)  # yläreuna vaalea
	B.mesh(lk, B.boxm(Vector3(w - 0.01, hgt * 0.1, d - 0.01)), Vector3(0, y0 + hgt * 0.05, 0), dark)   # pohja tumma
	# Vetoketjun kaista kuoren puolivälissä syvyyssuunnassa (kiertää sivut ja kannen).
	var zip := Color(0.08, 0.08, 0.09)
	for s in [-1.0, 1.0]:
		B.mesh(lk, B.boxm(Vector3(0.012, hgt * 0.98, 0.03)), Vector3(s * (w / 2.0 + 0.004), y0 + hgt / 2.0, 0), zip)
	B.mesh(lk, B.boxm(Vector3(w * 0.98, 0.012, 0.03)), Vector3(0, y0 + hgt + 0.004, 0), zip)
	# Kuoren pystyurat etupuolella (vaaleat harjanteet).
	for k in 3:
		var x := (k - 1) * w * 0.27
		B.mesh(lk, B.boxm(Vector3(0.035, hgt * 0.86, 0.012)), Vector3(x, y0 + hgt / 2.0, -d / 2.0 - 0.004), light)
	# Kulmasuojat (musta kumi) ja pyörät (neljä kääntyvää, harmaa haarukka).
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for sy in [0.0, 1.0]:
				B.mesh(lk, B.boxm(Vector3(0.05, 0.05, 0.05)), Vector3(sx * (w / 2.0 - 0.02), y0 + 0.02 + sy * (hgt - 0.04), sz * (d / 2.0 - 0.02)), zip)
			B.mesh(lk, B.boxm(Vector3(0.03, 0.03, 0.04)), Vector3(sx * (w / 2.0 - 0.05), y0 - 0.012, sz * (d / 2.0 - 0.05)), Color(0.55, 0.56, 0.58))
			B.mesh(lk, B.cyl(0.024, 0.024, 0.022, 12), Vector3(sx * (w / 2.0 - 0.05), 0.024, sz * (d / 2.0 - 0.05)), Color(0.1, 0.1, 0.1), Vector3(0, 0, 90))
	# Kantokahva kannella ja teleskooppikahva selkäpuolella (kaksi putkea ja ote).
	var metal := Color(0.72, 0.73, 0.76)
	B.mesh(lk, B.boxm(Vector3(0.14, 0.025, 0.03)), Vector3(0, y0 + hgt + 0.035, 0), zip)
	for s in [-1.0, 1.0]:
		B.mesh(lk, B.boxm(Vector3(0.015, 0.03, 0.02)), Vector3(s * 0.065, y0 + hgt + 0.015, 0), zip)
		if veto_ylhaalla:
			B.mesh(lk, B.cyl(0.011, 0.011, 0.42, 8), Vector3(s * 0.12, y0 + hgt + 0.21 - 0.08, d / 2.0 - 0.03), metal)
	B.mesh(lk, B.boxm(Vector3(0.28, 0.035, 0.04)), Vector3(0, y0 + hgt + (0.34 if veto_ylhaalla else 0.012), d / 2.0 - 0.03), zip)
	# Nimilappu sivukahvassa (punainen, Helenan väri).
	B.mesh(lk, B.boxm(Vector3(0.012, 0.07, 0.05)), Vector3(-w / 2.0 - 0.012, y0 + hgt * 0.62, 0.06), Color(0.82, 0.05, 0.12))
	return lk


func _nayta(on: bool) -> void:
	if _v.is_empty() or not is_instance_valid(_v.root):
		return
	var root: Node3D = _v.root
	if root.visible == on:
		return
	root.visible = on
	root.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	(_v.body as StaticBody3D).collision_layer = int(_v.layer) if on else 0


func tick(_e: bool) -> void:
	var mt: Node = game.mopo_trip
	if kyydissa:
		_tick_kyyti(mt)
	elif kutsu != "" and kutsu_day == game.day:
		_tick_kutsu(mt)
	elif kutsu != "":
		kutsu = ""
	_tick_seis(mt)
	_tick_uitto(mt)
	_tick_lahto(mt)
	# Viimeinen juna klo 21: pyyntö jäi täyttämättä (tai kylmät tuotiin myöhässä).
	if pyynto_day == game.day and lahti_day != game.day and sauna_day != game.day and not kyydissa \
			and not game._between(game.clock_min, AUKI) and game.clock_min >= AUKI.y:
		lahti_day = game.day
		if mt != null and mt.active and mt.alue == "vaala":
			game._queue_message(LAHTI, 4.0)
			if not _v.is_empty() and is_instance_valid(_v.root) and (_v.root as Node3D).visible:
				_lahde(mt, (_v.root as Node3D).global_position)
	if mt == null or not mt.active or mt.vaala == null or not mt.vaala.built or mt.alue != "vaala":
		_nayta(false)
		return
	var vl: Node3D = mt.vaala
	if not _v.is_empty() and (not is_instance_valid(_v.root) or _v.vl != vl):
		_v = {}
	var walk: Node3D = mt.on_foot if mt.on_foot != null else mt.mopo
	var on := paikalla()
	var nakyy := false
	if on:
		var pk: Array = [] if not _v.is_empty() else paikka(vl)
		var spot: Vector3 = (_v.root as Node3D).global_position if not _v.is_empty() else (vl.to_global(pk[0]) if not pk.is_empty() else Vector3.INF)
		nakyy = spot != Vector3.INF and Vector2(walk.global_position.x - spot.x, walk.global_position.z - spot.z).length() < NAKYY_R
	if nakyy and _v.is_empty():
		_v = _rakenna(vl)
	_nayta(nakyy and not _v.is_empty())
	if nakyy and not _v.is_empty():
		_puhe(walk, mt.on_foot != null)


## Helena lähtee kävellen eikä katoa silmien edestä (V-645): asemalta klo 21 ja pelaajan vierestä lavan valssin ja kämppävierailun
## jälkeen. Hän kulkee poispäin katua pitkin (vaala.gd drivable, muuten maasto_ok) ja häviää vasta kaukana.
const LAHTO_V := 1.35  # m/s
const LAHTO_KAUAS := 55.0
const LAHTO_MAX := 120.0  # s: viimeistään tässä ajassa pois, vaikka pelaaja kulkisi vierellä
var _lahto: Node3D
var _lahto_t := 0.0
var _lahto_arvio := 0.0  # seuraava suunnan arvio
var _lahto_pyynto := false  # lähtee, kun pelaaja on taas ulkona Vaalassa


## reitti = pisteet (vaalan kehyksessä), jotka kuljetaan ensin suoraan, esim. laiturilta rantaan; yaw = suunta alussa.
func _lahde(mt: Node, paikka_g: Vector3, look: Dictionary = Cut.HELENA, reitti: Array[Vector3] = [], yaw := INF) -> void:
	if is_instance_valid(_lahto):
		_lahto.queue_free()
	var vl: Node3D = mt.vaala
	_lahto = Looks.make(vl, look)
	_lahto.name = "HelenaLahtee"
	_lahto.position = vl.to_local(paikka_g)
	var w: Node3D = mt.on_foot if mt.on_foot != null else mt.mopo
	var pois := _lahto.global_position - w.global_position
	_lahto.rotation.y = B.yaw_to(Vector3(pois.x, 0, pois.z)) if Vector2(pois.x, pois.z).length() > 0.3 else 0.0
	if yaw != INF:
		_lahto.rotation.y = yaw
	_lahto.set_meta("reitti", reitti.duplicate())
	_lahto.play("Walk", 0.2, LAHTO_V / 1.6)
	_lahto_t = 0.0
	_lahto_arvio = 0.0


func _tick_lahto(mt: Node) -> void:
	if mt == null or not mt.active or mt.alue != "vaala" or mt.vaala == null or not mt.vaala.built:
		if is_instance_valid(_lahto):
			_lahto.queue_free()
		_lahto = null
		return
	var vl: Node3D = mt.vaala
	var w: Node3D = mt.on_foot if mt.on_foot != null else mt.mopo
	if _lahto_pyynto and game.state == "ulkona" and not game.cutscene.busy:
		var o: Vector3 = vl.to_local(w.global_position)
		for a: float in [0.9, -0.9, 1.6, -1.6, 2.4, -2.4, 0.0, PI]:  # vapaa kohta pelaajan vieressä, mieluiten kuvassa
			var d := -w.global_basis.z.rotated(Vector3.UP, a) * 2.2
			if _kay(vl, o.x + d.x, o.z + d.z):
				_lahto_pyynto = false
				_lahde(mt, vl.to_global(Vector3(o.x + d.x, vl.h(o.x + d.x, o.z + d.z), o.z + d.z)))
				break
	if not is_instance_valid(_lahto):
		return
	var dt: float = game.get_process_delta_time()
	_lahto_t += dt
	_lahto_arvio -= dt
	var p := _lahto.position
	if _lahto_t > LAHTO_MAX or Vector2(_lahto.global_position.x - w.global_position.x, _lahto.global_position.z - w.global_position.z).length() > LAHTO_KAUAS:
		_lahto.queue_free()
		_lahto = null
		return
	var reitti: Array = _lahto.get_meta("reitti", [])
	if not reitti.is_empty():  # laituri ja luiska: suoraan pisteestä toiseen, pelaajan ohi kapealla kannella vastakkaista laitaa
		var kohti: Vector3 = reitti[0]
		var suunta := Vector3(kohti.x - p.x, 0, kohti.z - p.z)
		if suunta.length() < 0.5:
			reitti.remove_at(0)
			return
		var o: Vector3 = vl.to_local(w.global_position) - p
		if Vector2(o.x, o.z).length() < 3.0 and o.dot(suunta) > 0.0:
			var sivu := suunta.normalized().cross(Vector3.UP)
			kohti -= sivu * (0.4 if o.dot(sivu) > 0.0 else -0.4)
		_lahto.rotation.y = lerp_angle(_lahto.rotation.y, B.yaw_to(Vector3(kohti.x - p.x, 0, kohti.z - p.z)), minf(1.0, dt * 5.0))
		_lahto.position = p.move_toward(kohti, LAHTO_V * dt)
		return
	if _lahto_arvio <= 0.0:
		_lahto_arvio = 0.8
		# Suunta pidetään, kunnes tie loppuu tai Helena jää paikalleen: muuten kaksi yhtä hyvää suuntaa vuorottelevat.
		var ed: Vector3 = _lahto.get_meta("ed", Vector3.INF)
		if not _lahto.has_meta("suunta") or _vapaa(vl, p, float(_lahto.get_meta("suunta")), 6.0) < 6.0 or ed.distance_to(p) < 0.4:
			_lahto.set_meta("suunta", _lahtosuunta(vl, p, _lahto.rotation.y, vl.to_local(w.global_position)))
		_lahto.set_meta("ed", p)
	var yaw: float = lerp_angle(_lahto.rotation.y, float(_lahto.get_meta("suunta")), minf(1.0, dt * 3.0))
	_lahto.rotation.y = yaw
	var f := Vector3(-sin(yaw), 0, -cos(yaw)) * LAHTO_V * dt
	if _kay(vl, p.x + f.x, p.z + f.z):
		p += f
	p.y = lerpf(p.y, vl.h(p.x, p.z), minf(1.0, dt * 10.0))
	_lahto.position = p


## Käveltävä kohta: ei vettä eikä rakennusta (maasto_ok) eikä raiteita.
func _kay(vl: Node3D, x: float, z: float) -> bool:
	return vl.maasto_ok(x, z) and not vl._near_rail(Vector2(x, z), 2.2)


## Vapaa matka suuntaan yaw (m), enintään raja, puolen metrin askelin.
func _vapaa(vl: Node3D, p: Vector3, yaw: float, raja: float) -> float:
	var m := 0.5
	while m <= raja:
		if not _kay(vl, p.x - sin(yaw) * m, p.z - cos(yaw) * m):
			return m - 0.5
		m += 0.5
	return raja


## Kulkusuunta: mihin pääsee pisimmälle (enintään 24 m), pienellä käännöksellä ja poispäin pelaajasta. Maasto kadun sijaan lyhentää.
func _lahtosuunta(vl: Node3D, p: Vector3, yaw: float, pelaaja: Vector3) -> float:
	var paras := yaw + PI
	var bd := -INF
	var pois := Vector2(p.x - pelaaja.x, p.z - pelaaja.z).normalized()
	for i in 24:
		var a := wrapf(i * TAU / 24.0, -PI, PI)
		var d := Vector2(-sin(yaw + a), -cos(yaw + a))
		var vapaa := 0.0
		var pit := 0.0
		if _vapaa(vl, p, yaw + a, 2.0) < 2.0:
			continue
		for m in range(1, 13):
			var q := Vector2(p.x, p.z) + d * (m * 2.0)
			if not _kay(vl, q.x, q.y):
				break
			pit = m * 2.0
			vapaa += 2.0 if vl.drivable(q.x, q.y) else 0.7
		if pit < 2.0:
			continue
		var hyva := vapaa - absf(a) * 3.0 + d.dot(pois) * 9.0
		if hyva > bd:
			bd = hyva
			paras = yaw + a
	return paras


## Kyydin aikana pelaaja nousi selästä (mopo parkissa, kyytiläinen piilossa, mopo.gd set_rider_visible): Helena seisoo
## mopon vasemmalla puolella kasvot pelaajaan (pelaaja nousee oikealle, main.gd _mopo_dismount +X) (V-20). Laiturilta
## kyytiin noussut Helena istuu parkissa olevan mopon takana (näkyvä kyytiläinen), joten silloin ei seisovaa.
var _seis: Node3D


func _tick_seis(mt: Node) -> void:
	var pitaa: bool = kyydissa and mt != null and mt.active and mt.on_foot != null and mt.mopo != null \
		and mt.mopo._passenger_look == Cut.HELENA and (mt.mopo as Node3D).is_visible_in_tree() \
		and mt.mopo._passenger != null and not mt.mopo._passenger.visible  # laiturilta kyytiin: istuu parkissa mopon takana
	if not pitaa:
		if _seis != null:
			if is_instance_valid(_seis):
				_seis.queue_free()
			_seis = null
		return
	var m: Node3D = mt.mopo
	if _seis == null or not is_instance_valid(_seis) or _seis.get_parent() != m.get_parent():
		if _seis != null and is_instance_valid(_seis):
			_seis.queue_free()
		_seis = Looks.make(m.get_parent(), Cut.HELENA)
		_seis.name = "HelenaMopolla"
		_seis.play("Idle", 0.2)
	var side := Vector3(m.global_transform.basis.x.x, 0, m.global_transform.basis.x.z).normalized()
	_seis.global_position = Vector3(m.global_position.x, m.global_position.y, m.global_position.z) - side * 0.95
	var w: Vector3 = (mt.on_foot as Node3D).global_position - _seis.global_position
	if Vector2(w.x, w.z).length() > 0.3:
		_seis.global_rotation = Vector3(0, B.yaw_to(Vector3(w.x, 0, w.z)), 0)


## Saunan jälkeen (sauna_ohi) Helena kuivattelee loppupäivän Uiton laiturilla (V-20): laukun bikinit, paljaat jalat. Hän
## seisoo laiturin päässä pelastusrenkaan puolella pollaririvin ja rengaspylvään välissä (penkki ja tikkaat jäävät
## vapaiksi) ja kääntyy tulijaan. Laiturin kehys vaala.gd _build_uitto: +Z = järvelle (uitto_dir), +X = tikkaiden puoli,
## uitto_pier_end = laiturin pää kannen pinnalla. Hahmon juuri kannella, -Z = kasvot.
const UITTO_PAASTA := 1.85  # laiturin päästä rantaan: pollarit 1,3 m (r 0,1), rengaspylväs 2,4 m, penkki 0,3–0,7 m
const UITTO_SIVU := 0.1  # keskiviivalta renkaan puolelle (-X; kansi 1,7 m leveä, pollarit ja rengaspylväs 0,71–0,73 m;
## 0,45:llä rengas peitti hänet rannalta katsottuna, kuva 10b)
const UITTO_HEI := "Mää jään serkulle Sahanrantaan. Huomisesta iltasin mää oon Siitarissa."
var _uitto: Node3D
var _uitto_kupla: Label3D
var _uitto_sanottu := false
var uitto_pois_day := -1  # päivä, jona Helena lähti laiturilta serkulleen
const UITTO_LAHTO := 8.5  # m: kun hyvästit on sanottu ja pelaaja on näin kaukana, Helena lähtee
const UITTO_ILTA := 22.0 * 60.0  # viimeistään tähän aikaan laiturilta pois


## Laukun bikinit ("Laukussa on bikinit ja kolme mekkoa"): tuubitopin punainen, paljaat jalat (kuten Looks.sinikka_bikini).
static func uitto_look() -> Dictionary:
	var look: Dictionary = Cut.HELENA.duplicate()
	look.merge({"string_bikini": true, "shoe": "paljas", "shoes": Color(0.84, 0.62, 0.5), "shine": 0.7,
		"shirt": Color(0.82, 0.03, 0.12), "pants": Color(0.82, 0.03, 0.12)}, true)  # punaiset bikinit (arkiasun toppi on raidallinen)
	for k in ["tube_y", "sleeve_x", "shorts_y", "asu", "raita"]:
		look.erase(k)
	return look


## Helena Uiton laiturilla: saunapäivänä saunan jälkeen, kunnes hän lähtee serkulleen (ei, jos hän lähti huumetien takia).
func uitolla() -> bool:
	return saunat > 0 and sauna_day == game.day and uitto_pois_day != game.day and not kyydissa and not lahtenyt


func _tick_uitto(mt: Node) -> void:
	var vl: Node3D = null
	if mt != null and mt.active and mt.alue == "vaala" and mt.vaala != null and mt.vaala.built and uitolla() \
			and mt.vaala.uitto_pier_end != Vector3.ZERO:
		vl = mt.vaala
	var walk: Node3D = null
	var at := Vector3.ZERO
	if vl != null:
		walk = mt.on_foot if mt.on_foot != null else mt.mopo
		var d := Vector3(vl.uitto_dir.x, 0, vl.uitto_dir.y).normalized()  # rannalta järvelle (laiturin +Z)
		var side := Vector3(d.z, 0, -d.x)  # laiturin +X: tikkaiden puoli
		at = vl.uitto_pier_end - d * UITTO_PAASTA - side * UITTO_SIVU
		var g: Vector3 = vl.to_global(at)
		if walk == null or Vector2(walk.global_position.x - g.x, walk.global_position.z - g.z).length() >= NAKYY_R:
			vl = null
	if vl == null:
		if _uitto != null:
			if is_instance_valid(_uitto):
				_uitto.queue_free()
			_uitto = null
		return
	if _uitto == null or not is_instance_valid(_uitto) or _uitto.get_parent() != vl:
		if _uitto != null and is_instance_valid(_uitto):
			_uitto.queue_free()
		_uitto = Looks.make(vl, uitto_look())
		_uitto.name = "HelenaUitolla"
		_uitto.position = at
		_uitto.rotation.y = B.yaw_to(Vector3(-vl.uitto_dir.x, 0, -vl.uitto_dir.y))  # kasvot rantaan
		_uitto.play("Idle", 0.0)
		_uitto_kupla = B.bubble(_uitto, Vector3(0, 2.05, 0))
		_uitto_sanottu = false
	var to := walk.global_position - _uitto.global_position
	to.y = 0.0
	if to.length() < 10.0 and to.length() > 0.3:
		_uitto.global_rotation.y = lerp_angle(_uitto.global_rotation.y, B.yaw_to(to), 0.06)
	if to.length() < 6.0 and not _uitto_sanottu:
		_uitto_sanottu = true
		_uitto_kupla.text = UITTO_HEI
	elif to.length() > 10.0 and _uitto_kupla.text != "":
		_uitto_kupla.text = ""
	# Hyvästien jälkeen (tai myöhään illalla) laituria pitkin rantaan ja siitä serkulle, ei katoamista päivän vaihtuessa (V-645).
	if (_uitto_sanottu and to.length() > UITTO_LAHTO) or game.clock_min >= UITTO_ILTA:
		uitto_pois_day = game.day
		_lahde(mt, _uitto.global_position, uitto_look(), vl.uitto_ranta, _uitto.rotation.y)
		_uitto.queue_free()
		_uitto = null


## Siitarissa sovittu kyyti: kun pelaaja on Siitarista ulkona mopon selässä Vaalassa, Helena istuu takana.
func _tick_kutsu(mt: Node) -> void:
	if mt == null or not mt.active or mt.alue != "vaala" or mt.mopo == null or mt.on_foot != null or game._santtu_riding:
		return
	if game.state == "in_siitari" or game.state == "cutscene":
		return
	kyydissa = true
	kyyti_kohde = kutsu
	kutsu = ""
	mt.mopo.set_passenger(Cut.HELENA, KYYTI_NOSTO, KYYTI_TAAKSE)
	game._show_message("Helena hyppää mopon taakse: \"%s\"" % {"lava": "Lavalle! Mää pidän kiinni.",
		"paapeli": "Paapeli, täältä tullaan. Älä aja ojaan.", "kamppa": "Näytä se sun kämppä. Mää pidän kiinni."}.get(kyyti_kohde, "Mennään!"), 3.5)


## Kyydissä: mopo pois Vaalan kartalta tai kyytiläinen vaihtui (mopo kotiin, Santtu) = Helena jää pois.
func _tick_kyyti(mt: Node) -> void:
	var alue_ok: bool = mt != null and (mt.alue == "vaala" or (kyyti_kohde == "paapeli" and mt.alue == "neittava"))
	var ok: bool = mt != null and mt.active and alue_ok and mt.mopo != null and mt.mopo._passenger_look == Cut.HELENA
	if ok:
		return
	kyydissa = false
	kyyti_kohde = ""
	lahti_day = game.day
	if mt != null and mt.mopo != null and mt.mopo._passenger_look == Cut.HELENA:
		mt.mopo.set_passenger({})
	game._queue_message(PUDOTUS, 4.0)


## Kyydissä tietyllä kohteella (main.gd: lava, Paapeli).
func kyydissa_kohde(k: String) -> bool:
	return kyydissa and kyyti_kohde == k


## Kunnan raja (mopo_trip.raja_kielto): Helenan kanssa Neittävälle pääsee vain, kun hänet on kutsuttu Paapeliin (luvun 5
## vaihe h_paapeli). "" = saa ylittää.
func raja_kielto() -> String:
	if not kyydissa or kyyti_kohde == "paapeli":
		return ""
	match kyyti_kohde:
		"lava":
			return "Helena haluaa lavalle, ei Neittävälle: Pahalahdentien päähän."
		"kamppa":
			return "Helena haluaa nähdä sun kämpän, ei Neittävälle."
	return "Helena haluaa Uiton saunaan, ei Neittävälle: Uitontien päähän."


func _pois_kyydista() -> void:
	kyydissa = false
	kyyti_kohde = ""
	var mt: Node = game.mopo_trip
	if mt != null and mt.mopo != null and mt.mopo._passenger_look == Cut.HELENA:
		mt.mopo.set_passenger({})


## Lavan jälkeen (main.gd _on_lava_finished): tanssittu (score >= 0) = valssi, +15 kerran. Helena kävelee serkulle.
func valssi_ohi(score: float) -> String:
	_pois_kyydista()
	_lahto_pyynto = true
	lahti_day = game.day  # ei enää Siitarissa tänä iltana
	if score < 0.0:
		return VALSSI_EI_T
	if not _t().lippu("helena_valssi"):
		_t().aseta_lippu("helena_valssi")
		_t().muuta("helena", H_VALSSI, "valssi lavalla")
	game._save_game()
	return VALSSI_T


## Vierailu kämpässä (main.gd _kamppa_ovi, luku 6): Helena istuu ja kommentoi; mittari kämpän mukaan kerran päivässä.
func kamppa_vierailu(k: String) -> String:
	_pois_kyydista()
	_lahto_pyynto = true
	lahti_day = game.day
	if vierailu_day != game.day:
		vierailu_day = game.day
		var d: float = {"kiertotie": H_VIERAILU, "asema": -H_VIERAILU}.get(k, 0.0)
		if d != 0.0:
			_t().muuta("helena", d, "viihty mun kämpällä" if d > 0.0 else "ei tykänny kämpästä")
		_t().aseta_lippu("helena_kamppa")
		game._save_game()
	return str(VIERAILU.get(k, VIERAILU.gasthaus))


## Paapelin vierailu ohi (main.gd _helena_paapeli): Santtu tapasi Helenan, +10 ja luottamus +5, kerran.
func paapeli_ohi() -> String:
	_pois_kyydista()
	lahti_day = game.day
	if not _t().lippu("helena_paapeli"):
		_t().aseta_lippu("helena_paapeli")
		_t().muuta("helena", H_PAAPELI, "Santtu tapas Helenan")
		_t().muuta("luottamus", 5.0, "toin Helenan kahville")
	game._save_game()
	return PAAPELI_SANTTU


## Helena kääntyy tulijaan, huikkaa joskus ja tarjoaa juttelua PUHE_R:n päässä.
func _puhe(walk: Node3D, on_foot: bool) -> void:
	var p: Node3D = _v.helena
	if game._talk_box.is_open():
		return
	var to := walk.global_position - p.global_position
	to.y = 0.0
	if to.length() < 10.0:
		p.global_rotation.y = lerp_angle(p.global_rotation.y, B.yaw_to(to), 0.06)
	_huuto_t -= game.get_process_delta_time()
	var kupla: Label3D = _v.kupla
	if to.length() < HUUTO_R and _huuto_t <= 0.0 and pyynto_day != game.day:
		_huuto_t = HUUTO_VALI
		kupla.text = HUUDOT[randi() % HUUDOT.size()]
	elif _huuto_t < HUUTO_VALI - 3.5 or to.length() >= HUUTO_R:
		kupla.text = ""
	if game._hint.text != "":
		return
	if to.length() < PUHE_R:
		game._talk_hint("helena", p, on_foot)


# --- Puhe -----------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	if who != "helena":
		return ""
	var eka := not tavattu
	tavattu = true
	game.tilat.first("helena_tavattu", 0.0)  # päiväkirjan sivutehtävä tiedoksi (quests.gd "helena")
	if game.state in ["in_taneli", "in_kajaani"] and kajaanissa():
		return _kajaani_hello()
	if not _v.is_empty() and is_instance_valid(_v.helena):
		(_v.helena as Node3D).play("Idle_Talking", 0.3)
		(_v.kupla as Label3D).text = ""
	if game.state == "in_siitari":
		return _siitari_hello()
	if pyynto_day == game.day:
		return HELLO_KYLMAT if kylmat() else HELLO_ODOTTAA
	return HELLO_EKA if eka or saunat == 0 else HELLO_TAAS


func _siitari_hello() -> String:
	if varoitus_kertomatta:
		varoitus_kertomatta = false
		return VAROITUS
	if lupaus_valmis():
		return LUPAUS_HELLO
	return SIITARI_HELLO[game.day % SIITARI_HELLO.size()]


func options(who: String, o: Array) -> void:
	if who == "valjus":
		_valjus_options(o)
		return
	if who != "helena":
		return
	if game.state in ["in_taneli", "in_kajaani"] and kajaanissa():
		_kajaani_options(o)
		return
	if game.state == "in_siitari":
		if lupaus_valmis():
			o.append(game._opt("helena_lupaa", "Mä tuun perästä. Lupaan.", true, "", true))
		var hinta: float = game.KARAOKE_PRICE
		o.append(game._opt("helena_duetto", "Lauletaanko duetto? (%s mk)" % game._eur(hinta), game.money >= hinta, "Rahat ei riitä",
			not _t().lippu("helena_duetto")))
		var santtu: bool = game._santtu_riding
		if kutsu_day != game.day or kutsu == "":
			o.append(game._opt("helena_lavalle", "Lähetäänkö lavalle?", not santtu, "Santtu istuu jo mopon takana",
				not _t().lippu("helena_valssi")))
			if not _t().lippu("helena_paapeli"):
				o.append(game._opt("helena_paapeliin", "Tuu käymään Paapelissa. Santtu lämmittää saunan.", not santtu,
					"Santtu istuu jo mopon takana", true))
			if game.rikos_osa("kamppa").koti():
				o.append(game._opt("helena_kamppaan", "Tuu kattomaan mun kämppää.", not santtu, "Santtu istuu jo mopon takana",
					vierailu_day != game.day))
		o.append(game._opt("helena_sjuttu", "Mitä kuuluu?"))
		o.append(game._opt("helena_ei", "Pitää mennä."))
		return
	if pyynto_day != game.day:
		o.append(game._opt("helena_kyyti", "Tarviitko kyytiä?", true, "", true))
	else:
		var syy := ""
		if game._santtu_riding:
			syy = "Santtu istuu jo mopon takana"
		elif not kylmat():
			syy = "Kylmät puuttuu: K-Market Tervaportti"
		elif not mopo_lahella():
			syy = "Mopo on liian kaukana: tuo se aseman pihaan"
		o.append(game._opt("helena_lahe", "Kylmät on kassissa. Hyppää mopon taakse!", syy == "", syy, true))
		if syy != "" and kylmat_day != game.day and (game.beers > 0 or game.viina_pullot > 0):
			o.append(game._opt("helena_lampimat", "Repussa ois %s..." % ("kaljaa" if game.beers > 0 else "viinaa")))
	o.append(game._opt("helena_juttu", "Mistä sää oot?"))
	o.append(game._opt("helena_ei", "Pitää mennä."))


func seuraava_repliikki() -> String:
	if _deck.is_empty():
		_deck = range(LINES.size())
		_deck.shuffle()
	return LINES[_deck.pop_front()]


func choose(id: String) -> bool:
	if not id.begins_with("helena_"):
		return false
	match id:
		"helena_kyyti":
			pyynto_day = game.day
			game.tilat.first("helena_pyynto", 0.0)
			game._talk_box.reply(PYYNTO, game._talk_options(), "Tuo kylmät K-Market Tervaportista ennen klo 21.")
		"helena_lampimat":
			game._talk_box.reply(LAMPIMAT, game._talk_options(), "")
		"helena_juttu":
			game._talk_box.reply(seuraava_repliikki(), game._talk_options(), "")
		"helena_ei":
			var ei := KAJ_EI if game.state in ["in_siitari", "in_taneli"] else EI
			if game.state == "in_kajaani" and kajaanissa():
				ei = KAJ_EI_RUNO
			game._talk_box.reply(ei, [game._opt("lopeta", "Lopeta")], "")
		"helena_visa", "helena_linna", "helena_kjuttu", "helena_lausu", "helena_valjus":
			_kajaani_choose(id)
		"helena_lahe":
			_kyytiin()
		"helena_lavalle", "helena_paapeliin", "helena_kamppaan":
			kutsu = {"helena_lavalle": "lava", "helena_paapeliin": "paapeli", "helena_kamppaan": "kamppa"}[id]
			kutsu_day = game.day
			game._talk_box.reply({"lava": LAVALLE_KYSY, "paapeli": PAAPELI_KYSY, "kamppa": KAMPPA_KYSY}[kutsu], [game._opt("lopeta", "Lopeta")],
				"Helena nousee mopon taakse, kun lähdet Siitarista." + {"lava": " Lava on niemen kärjessä Pahalahdentien päässä.",
				"paapeli": " Paapeliin Vuolijoentietä.", "kamppa": " Aja kämpän ovelle."}[kutsu])
		"helena_sjuttu":
			var i: int = _sanottu.get("i", game.day) % SIITARI_LINES.size()
			_sanottu["i"] = i + 1
			game._talk_box.reply(SIITARI_LINES[i], game._talk_options(), "")
		"helena_duetto":
			game._talk_box.reply(DUETTO_KYSY, [], "")
			game._talk_box.close()
			game.money -= game.KARAOKE_PRICE
			game._start_karaoke(true)
		"helena_lupaa":
			lupaa()
			game._talk_box.reply(LUPAUS_VASTAUS, [game._opt("lopeta", "Lopeta")], "Helena odottaa Kajaanissa.")
			game._talk_box.closed.connect(_lupaus_halaus.call_deferred, CONNECT_ONE_SHOT)
	return true


## Kylmät Helenalle (kuutonen tai pullo saunalle mukaan) ja Helena mopon takapenkille. Laiturin Helena piiloon.
func _kyytiin() -> void:
	if kylmat_laji == "kalja":
		game.beers -= mini(game.beers, 6)
		game.walker_out.set_carrying(game.beers > 0)
	else:
		game.viina_pullot -= 1
	kyydissa = true
	game.mopo_trip.mopo.set_passenger(Cut.HELENA, KYYTI_NOSTO, KYYTI_TAAKSE)
	_nayta(false)
	game._talk_box.close()
	game.tilat.first("helena_kyyti", 0.0)
	game._show_message("Helena: \"%s\"\nHelena odottaa mopon takana: Uiton saunalle Uitontien päähän." % LAHE, 5.0)


## Mopo (jalan ollessa parkissa) enintään KYYTI_R:n päässä pelaajasta: Helena ei nouse kaukana olevan mopon taakse.
## Pelaaja on puhuessaan Helenan vieressä, joten etäisyys pelaajasta = etäisyys Helenasta.
func mopo_lahella() -> bool:
	var mt: Node = game.mopo_trip
	if mt == null or mt.mopo == null:
		return false
	var walk: Node3D = mt.on_foot if mt.on_foot != null else mt.mopo
	return walk.global_position.distance_to(mt.mopo.global_position) <= KYYTI_R


## Uiton sauna alkaa (main.gd _uitto_sauna): Helena mukaan, jos hän on kyydissä ja mopo on Uiton pihassa.
func saunaan() -> bool:
	if not kyydissa or kyyti_kohde != "":
		return false
	var mt: Node = game.mopo_trip
	if mt == null or mt.mopo == null or mt.vaala == null or mt.alue != "vaala":
		return false
	var ud: Vector3 = mt.vaala.to_global(mt.vaala.uitto_door)
	return Vector2(mt.mopo.global_position.x - ud.x, mt.mopo.global_position.z - ud.z).length() <= SAUNA_MOPO_R


## Saunan jälkeen: Helena jää Uiton laiturille loppupäiväksi (_tick_uitto), ei enää asemalla tänään. Päiväkirjan tehtävä valmis.
func sauna_ohi() -> void:
	kyydissa = false
	sauna_day = game.day
	saunat += 1
	var mt: Node = game.mopo_trip
	if mt != null and mt.mopo != null and mt.mopo._passenger_look == Cut.HELENA:
		mt.mopo.set_passenger({})
	if game._once_today("helena_sauna"):
		game.tilat.add("moraali", 0.2)
		game.tilat.add("stressi", 0.15)
	game.tilat.first("helena_sauna", 0.4)
	if not _t().lippu("helena_laituri"):  # luku 5 vaihe 1
		_t().aseta_lippu("helena_laituri")
		_t().muuta("helena", H_LAITURI, "kyyti laiturilta saunalle")
	game._queue_message("Helena jäi Uiton laiturille kuivattelemaan: \"Kiitti kyydistä, komistus. Kaveri saa nyt ootella.\"", 4.5)


## Lupauksen jälkeen Siitarin tanssilattialla: halaus (cutscene.gd helena_lupaus), sitten Helena lähtee pakkaamaan. Muualla
## (kirje, huijauskoodi, jo ulkona) vain viesti.
func _lupaus_halaus() -> void:
	if game.state != "in_siitari" or game.cutscene.busy:
		game._queue_message(LUPAUS_LAHTO, 4.0)
		return
	var si: Node3D = game.siitari_int
	game.state = "cutscene"
	si.busy = true
	si.walker.controls_enabled = false
	if si.helena != null:  # kohtauksessa on oma Helena: pöydässä istunut pois
		si.helena.visible = false
	game._hud.visible = false
	game._hint.text = ""
	if not si.walker in game.cutscene.hide_nodes:
		game.cutscene.hide_nodes.append(si.walker)
	game.cutscene.helena_lupaus(si.to_global(si.DANCE), si.global_basis * Vector3(0, 0, 1), Looks.player(), func() -> void:
		game.cutscene.hide_nodes.erase(si.walker)
		game.state = "in_siitari"
		si.busy = false
		si.walker.visible = true
		si.walker.controls_enabled = true
		si.walker.activate()
		si.block_interact()
		game._hud.visible = true
		game._queue_message(LUPAUS_LAHTO, 4.0))


## Lupaus: seurustelu virallista, Helena lähtee Kajaaniin ja odottaa siellä (päiväkirja, Kajaanin avautuminen).
func lupaa() -> void:
	lupaus_day = game.day
	_t().aseta_lippu("helena_lupaus")
	game.tilat.first("helena_lupaus", 0.5)
	game._save_game()


## Huijauskoodi `kajaani` (main.gd _cheat_kajaani): luku 5 ohitetaan kuin lupaus olisi annettu, joten Helena odottaa Kajaanissa
## eikä seiso Vaalan laiturilla. Huumeiden takia lähtenyt Helena ei palaa koodilla (kirje kuten muutenkin).
func koodi_kajaaniin() -> void:
	if lahtenyt or _t().lippu("helena_lupaus"):
		return
	tavattu = true
	saunat = maxi(saunat, 1)
	_t().aseta("helena", maxf(_t().arvo("helena"), LUPAUS_RAJA))
	lupaa()


## Huumemyynti Vaalassa seurustelun aikana: varoitus, sitten lähtö. Luku 7: Kajaanissa (lupauksen jälkeen) myynti tai
## kuriirikeikka maksaa -10 kerran päivässä, ja Helena sanoo siitä seuraavalla tapaamisella (laji "myynti" tai "kuriiri").
func _huumetie(laji := "myynti") -> void:
	huume_day = game.day
	if kajaanissa():
		if kaj_huume_day != game.day:
			kaj_huume_day = game.day
			_t().muuta("helena", H_HUUME_KAJ, "haisin apteekille")
			huume_kertomatta = laji
			game._save_game()
		return
	if saunat == 0 or lahtenyt or _t().lippu("helena_lupaus"):
		return
	varoitukset += 1
	if varoitukset == 1:
		varoitus_kertomatta = true
		_t().muuta("helena", H_VAROITUS, "kuuli, mitä myyn")
	else:
		lahtenyt = true
		varoitus_kertomatta = false
		game._queue_message(LAHTO_HUUME, 6.0)
	game._save_game()


func on_event(ev: String, data: Dictionary) -> void:
	if ev == "myynti":
		_huumetie()
		return
	if ev == "kuriiri":  # luku 7: pomon kuriirikeikka (rikos/kuriiri.gd)
		_huumetie("kuriiri")
		return
	if ev == "pubivisa":
		_visa_ohi(int(data.get("oikein", 0)))
		return
	if ev == "runo":
		_runo_ohi(bool(data.get("ok", false)), bool(data.get("quit", false)))
		return
	# Vaalan K-Market (main.gd _on_vaala_shop_exited): kylmät pyynnön jälkeen ennen viimeistä junaa.
	if ev == "vaala_osto" and pyynto_day == game.day and lahti_day != game.day and sauna_day != game.day:
		if data.get("kalja", false):
			kylmat_day = game.day
			kylmat_laji = "kalja"
		elif int(data.get("pullot", 0)) > 0:
			kylmat_day = game.day
			kylmat_laji = "kossu"


## Mopo jäi alle, kun Helena oli kyydissä (main.gd _on_mopo_killed): aamun viesti (aamu) kertoo hänestä.
const KOLARI := "Helena selvisi kolarista säikähdyksellä. Se soitti sulle kyydin ja jatkoi matkaa."
var _kolari := false


func kolari() -> void:
	_kolari = kyydissa


func aamu(_at_m: bool) -> String:
	var kolari_viesti := KOLARI if _kolari else ""
	_kolari = false
	# Kirje Kajaanista: velaton ja KIRJE_PV päivää ilman huumekauppaa.
	if lahtenyt and game.day - huume_day >= KIRJE_PV and _t().arvo("velka") <= 0.0:
		lahtenyt = false
		varoitukset = 0
		lupaa()
		return KIRJE
	# Luku 7: linnan kutsu jäi (päivä vaihtui ennen iltaa linnalla): -10 ja "Mää ootin tunnin." seuraavalla kerralla.
	if linna_day >= 0 and linna_day < game.day:
		linna_day = -1
		linna_klo = -1
		linna_ootti = true
		_t().muuta("helena", H_RIKOTTU, "ootti linnalla turhaan")
	kutsu = ""
	if kyydissa:
		kyydissa = false
		kyyti_kohde = ""
		var mt: Node = game.mopo_trip
		if mt != null and mt.mopo != null and mt.mopo._passenger_look == Cut.HELENA:
			mt.mopo.set_passenger({})
	return kolari_viesti


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_helena", "tila", {"tavattu": 1 if tavattu else 0, "saunat": saunat, "pyynto_day": pyynto_day,
		"kylmat_day": kylmat_day, "kalja": 1 if kylmat_laji == "kalja" else 0, "sauna_day": sauna_day, "uitto_pois_day": uitto_pois_day, "lahti_day": lahti_day,
		"lupaus_day": lupaus_day,
		"varoitukset": varoitukset, "varoitus_kertomatta": 1 if varoitus_kertomatta else 0, "lahtenyt": 1 if lahtenyt else 0,
		"huume_day": huume_day})
	# Luku 7 (Kajaani): omat avaimet, vanhoissa tallennuksissa oletukset (load_from).
	cfg.set_value("rikos_helena", "kajaani", {"visa_day": visa_day, "linna_day": linna_day, "linna_klo": linna_klo,
		"linna_ootti": 1 if linna_ootti else 0, "linna_ohi_day": linna_ohi_day, "kaj_huume_day": kaj_huume_day,
		"huume": ["", "myynti", "kuriiri"].find(huume_kertomatta)})


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_helena", "tila", {}))
	tavattu = d.get("tavattu", 0) == 1
	saunat = d.get("saunat", 0)
	pyynto_day = d.get("pyynto_day", -1)
	kylmat_day = d.get("kylmat_day", -1)
	kylmat_laji = "kalja" if d.get("kalja", 1) == 1 else "kossu"
	sauna_day = d.get("sauna_day", -1)
	uitto_pois_day = d.get("uitto_pois_day", -1)
	lahti_day = d.get("lahti_day", -1)
	lupaus_day = d.get("lupaus_day", -1)
	varoitukset = d.get("varoitukset", 0)
	varoitus_kertomatta = d.get("varoitus_kertomatta", 0) == 1
	lahtenyt = d.get("lahtenyt", 0) == 1
	huume_day = d.get("huume_day", -100)
	kyydissa = false
	var kj := _ints(cfg.get_value("rikos_helena", "kajaani", {}))
	visa_day = kj.get("visa_day", -1)
	linna_day = kj.get("linna_day", -1)
	linna_klo = kj.get("linna_klo", -1)
	linna_ootti = kj.get("linna_ootti", 0) == 1
	linna_ohi_day = kj.get("linna_ohi_day", -1)
	kaj_huume_day = kj.get("kaj_huume_day", -100)
	huume_kertomatta = ["", "myynti", "kuriiri"][clampi(kj.get("huume", 0), 0, 2)]
	_taneli_puhe = false


# --- Luku 7: Helena Kajaanissa -----------------------------------------------------------------------------------

func _kajaani_hello() -> String:
	var t = _t()
	if not t.lippu("helena_kajaani"):
		t.aseta_lippu("helena_kajaani")
		game.tilat.first("helena_kajaani", 0.3)
		game._save_game()
		return _istuen(KAJ_EKA)
	if linna_ootti:
		linna_ootti = false
		return _istuen(LINNA_OOTIN)
	if huume_kertomatta != "":
		var h := HUUME_KURIIRI if huume_kertomatta == "kuriiri" else HUUME_MYYNTI
		huume_kertomatta = ""
		return _istuen(h)
	if game.state == "in_kajaani":  # Runoviikko: Helena yleisössä
		if t.lippu("helena_runo") and not t.lippu("helena_ilmoitus") and not linna_kutsuttu():
			return LINNA_KYSY
		return RUNO_HELLO_OHI if t.lippu("helena_runo") else RUNO_HELLO
	if t.lippu("helena_ilmoitus"):
		return _istuen(ILMOITUS_HELLO[game.day % ILMOITUS_HELLO.size()])
	if linna_kutsuttu():
		return _istuen(LINNA_MUISTA)
	if t.lippu("helena_runo"):
		return _istuen(LINNA_KYSY)
	if t.lippu("helena_visa"):
		return _istuen(RUNO_VIHJE)
	if visa_day == game.day:
		return _istuen(VISA_ODOTTAA)
	return _istuen(VISA_HELLO if game.day % 2 == 0 else KAJ_HELLO[game.day % KAJ_HELLO.size()])


## Tanelin Helena puhuu istuen (Sitting_Talking) ja palaa Sitting_Idleen, kun keskustelu sulkeutuu.
func _istuen(line: String) -> String:
	if game.state != "in_taneli" or game.taneli_int == null or game.taneli_int.helena == null:
		return line
	var hn: Node3D = game.taneli_int.helena
	hn.play("Sitting_Talking", 0.3)
	if not _taneli_puhe:
		_taneli_puhe = true
		game._talk_box.closed.connect(func() -> void:
			_taneli_puhe = false
			if is_instance_valid(hn) and hn.current() == "Sitting_Talking":
				hn.play("Sitting_Idle", 0.3), CONNECT_ONE_SHOT)
	return line


func _kajaani_options(o: Array) -> void:
	var t = _t()
	var taneli: bool = game.state == "in_taneli"
	if taneli:
		var laskettu: bool = int(game._taneli.get("quiz", -1)) >= 0
		if visa_day != game.day:
			o.append(game._opt("helena_visa", VISA_KYSY, not laskettu, "Tämän illan visa on jo laskettu: huomenna uusiks",
				not t.lippu("helena_visa")))
	elif game.rikos_osa("runoviikko") != null and game.rikos_osa("runoviikko").paikalla():
		o.append(game._opt("helena_lausu", RUNO_LAUSU, true, "", not t.lippu("helena_runo")))
	if t.lippu("helena_runo") and not t.lippu("helena_ilmoitus") and not linna_kutsuttu():
		o.append(game._opt("helena_linna", LINNA_KYLLA, linna_ohi_day != game.day, "Ilta linnalla on jo nähty", true))
	o.append(game._opt("helena_kjuttu", "Mitä kuuluu?"))
	o.append(game._opt("helena_ei", "Pitää mennä."))


func _valjus_options(o: Array) -> void:
	var t = _t()
	if not (t.lippu("kajaani_auki") or t.naytos >= 3) or t.lippu("helena_ilmoitus") or t.lippu("kajaani_ilmoitus"):
		return
	var ok := toimeentulo()
	o.append(game._opt("helena_valjus", VALJUS_KYSY, ok, "Ensin työ: vuokranantaja kysyy, millä maksat", ok))


func _kajaani_choose(id: String) -> void:
	var t = _t()
	match id:
		"helena_visa":
			visa_day = game.day
			game._talk_box.reply(_istuen(VISA_VASTAUS), game._talk_options(), "Visapaperit visamestarilta pöydän päästä. Helena vastaa linnasta ja Leinosta.")
		"helena_lausu":
			game._talk_box.close()
			var rv: Object = game.rikos_osa("runoviikko")
			if rv != null:
				rv.lausu.call_deferred()
		"helena_linna":
			linna_day = game.day
			linna_klo = int(game.clock_min)
			game._save_game()
			var nyt := linna_auki()
			game._talk_box.reply(_istuen(LINNA_NYT if nyt else LINNA_SOVITTU), [game._opt("lopeta", "Lopeta")],
				"Linnan rauniot Linnansillan alla%s. Helena lähtee edeltä." % ("" if nyt else ", klo 20 jälkeen"))
		"helena_kjuttu":
			var i := _kaj_sanottu % KAJ_LINES.size()
			_kaj_sanottu += 1
			game._talk_box.reply(_istuen(KAJ_LINES[(i + game.day) % KAJ_LINES.size()]), game._talk_options(), "")
		"helena_valjus":
			t.aseta_lippu("kajaani_ilmoitus")
			game.tilat.first("kajaani_ilmoitus", 0.3)
			game._save_game()
			game._talk_box.reply(VALJUS_VASTAUS, game._talk_options(), "Asunto Kajaanista: Lehtikankaan yksiö, %s." % game.rikos_osa("muutto_kajaani").osoite())


## Pubivisa laskettu (main.gd _quiz_answer): sovittu visa yhdessä ja Helena paikalla = ilta 1. Helena vastaa puhekuplassa
## heti; Runoviikon vihje viestinä, kun visan ikkuna sulkeutuu.
func _visa_ohi(oikein: int) -> void:
	if game.state != "in_taneli" or visa_day != game.day or not tanelissa():
		return
	var t = _t()
	var eka: bool = not t.lippu("helena_visa")
	var line := VISA_HYVA if oikein >= 2 else VISA_HUONO
	if eka:
		t.aseta_lippu("helena_visa")
		t.muuta("helena", H_VISA if oikein >= 2 else H_VISA_HUONO, "pubivisa yhessä")
		game.tilat.first("helena_visa", 0.3)
		game._save_game()
	if game.taneli_int != null and game.taneli_int.helena != null:
		game.taneli_int.say(game.taneli_int.helena, line, 6.0)
	var msg := "Helena: \"%s\"" % line + ("\n\"%s\"" % RUNO_VIHJE if eka else "")
	if game._talk_box.is_open():
		game._talk_box.closed.connect(func() -> void: game._queue_message(msg, 6.0), CONNECT_ONE_SHOT)
	else:
		game._queue_message(msg, 6.0)


## Runoviikon lausunta (rikos/runoviikko.gd _lausuttu): Helena yleisössä = ilta 2.
func _runo_ohi(ok: bool, quit: bool) -> void:
	var rv: Object = game.rikos_osa("runoviikko")
	var hn: Node3D = rv.helena_node() if rv != null else null
	var kuuli := runoviikossa() or (kajaanissa() and hn != null and hn.visible)  # lausunta alkoi Helenan kuullen
	if quit or not kuuli:
		return
	var t = _t()
	var line := RUNO_HYVA if ok else RUNO_HUONO
	if not t.lippu("helena_runo"):
		t.aseta_lippu("helena_runo")
		t.muuta("helena", H_RUNO if ok else H_RUNO_HUONO, "lausuin runon")
		game.tilat.first("helena_runo", 0.3)
		game._save_game()
	game._queue_message("Helena taputtaa yleisössä: \"%s\"" % line, 5.0)


## Kajaanin kohteet: Tanelin visapöydän Helena ja linnan rauniot kutsuiltana.
func kajaani_acted(kind: String) -> bool:
	match kind:
		"taneli_helena":
			var ti: Node3D = game.taneli_int
			if ti != null and ti.helena != null and ti.helena.visible:
				game._talk_open("helena", ti.helena)
			return true
		"linna":
			if not linna_kutsuttu() or not kajaanissa():
				return false
			if not linna_auki():
				game._show_message("Helena sano kaheksalta. Kello on vasta %s." % game._hhmm(game.clock_min), 3.0)
				return true
			_linna_ilta()
			return true
	return false


## Kajaanin kadulla: Runoviikon yleisön Helena (puhevihje lähellä, ennen Hilkkaa: helena on RIKOS_OSAT-listassa ensin) ja
## linnan kohteen vihje kutsuiltana.
func tick_kajaani(_e: bool) -> void:
	var k: Node3D = game.kajaani
	_linnan_helena(k)
	if k == null or not k.built or k.busy or k.riding or game._talk_box.is_open() or game._hint.text != "":
		return
	if linna_kutsuttu() and kajaanissa() and k.spot == "linna":
		game._hint.text = "[E] Helena odottaa linnan raunioilla" if linna_auki() else \
			"Helena tulee raunioille kaheksalta (kello on %s)" % game._hhmm(game.clock_min)
		return
	if not runoviikossa():
		return
	var rv: Object = game.rikos_osa("runoviikko")
	var hn: Node3D = rv.helena_node()
	if hn == null or not hn.is_visible_in_tree():
		return
	var to: Vector3 = k.walker.global_position - hn.global_position
	if Vector2(to.x, to.z).length() < PUHE_R_RUNO:
		game._talk_hint("helena", hn, true)


func tavarat() -> Array:
	if _t().lippu("helena_ilmoitus"):
		return [["esite", "Vuokrailmoitus", "Lehtileike Helenalta: kaks huonetta ja keittiö. \"Tämä vois olla meiän.\""]]
	return []


func progress(key: String) -> String:
	if key != "helena_illat":
		return ""
	var n := 0
	for f in ["helena_visa", "helena_runo", "helena_ilmoitus"]:
		if _t().lippu(f):
			n += 1
	return "illat %d / 3" % n


## Linnan illan paikat (cutscene.gd helena_linna): "at" parin keskellä maan pinnalla, "fwd" katse (länteen, -u),
## "kohde" länsitorni (Messeniuksen vankila), "tolppa" lipputangon juuri, "maa" maan pinta (törmäyspinnasta, muuten korkeusmallista) ja "aurinko"
## vaakasuunta aurinkoon. Linnan kehys kajaani.gd:n _lk_world-funktiosta.
func linna_paikat() -> Dictionary:
	var k: Node3D = game.kajaani
	var o: Vector2 = k._lk_world(0.0, 0.0)
	var au: Vector2 = (k._lk_world(1.0, 0.0) - o).normalized()
	var av: Vector2 = (k._lk_world(0.0, 1.0) - o).normalized()
	var c: Vector2 = k._lk_world(LINNA_U, LINNA_V)
	var tw: Vector2 = k._lk_world(LINNA_TORNI.x, LINNA_TORNI.y)
	var cs: Node = game.cutscene
	var kt: Transform3D = k.global_transform  # kehys ja h() ovat Kajaanin paikallisia (main.gd KAJAANI_POS)
	var maa := func(p: Vector3) -> Vector3:
		var l: Vector3 = kt.affine_inverse() * p
		var y0: float = (kt * Vector3(l.x, k.h(l.x, l.z), l.z)).y
		# Sisäpihan mukulakivet (kajaani.gd _lk_cobbles: h + 0,05, ilman törmäystä) ovat törmäyspinnan yllä.
		return Vector3(p.x, maxf(cs._maa(p, y0), y0 + LINNA_KIVET), p.z)
	var suunta := func(v: Vector2) -> Vector3: return (kt.basis * Vector3(v.x, 0, v.y)).normalized()
	# Aurinko lännestä luoteesta (pelin iltapäivän suunta -u, vähän +v:hen; main.gd _day_rhythm klo 20).
	var aur: Vector3 = suunta.call(-au * 0.96 + av * 0.28)
	var lt: Vector2 = k._lk_world(2.5, 1.0)  # lipputanko ilman törmäystä (kajaani.gd _build_ruins): kamera ei sen taakse
	return {"at": maa.call(kt * Vector3(c.x, 0, c.y)), "fwd": suunta.call(-au), "tolppa": kt * Vector3(lt.x, 0, lt.y),
		"kohde": kt * Vector3(tw.x, k.h(tw.x, tw.y) + 3.0, tw.y), "maa": maa, "aurinko": aur}


## Helena odottaa linnan pihalla kutsuiltana (V-648) E-kohdan vieressä kasvot tulijaan päin; kohtauksessa siirrytään pihan keskelle.
var _linna_he: Node3D


func _linnan_helena(k: Node3D) -> void:
	var on := is_instance_valid(_linna_he)
	if k == null or not k.built or not linna_auki() or not kajaanissa():
		if on:
			_linna_he.queue_free()
			_linna_he = null
		return
	if on:
		return
	var p := linna_paikat()
	var kohta: Vector3 = k.to_global(k.spots["linna"][0])
	var piha: Vector3 = p.at - kohta
	piha.y = 0.0
	piha = piha.normalized()
	_linna_he = Looks.make(k, Cut.HELENA)
	_linna_he.name = "HelenaLinnalla"
	_linna_he.play("Idle", 0.0)
	_linna_he.global_position = p.maa.call(kohta + piha * 1.8)
	_linna_he.global_rotation = Vector3(0, B.yaw_to(-piha), 0)


## Ilta linnalla: kävelijä piiloon, välianimaatio, sitten ilmoitus repussa ja takaisin kadulle.
func _linna_ilta() -> void:
	var k: Node3D = game.kajaani
	game.state = "cutscene"
	k.busy = true
	k.walker.controls_enabled = false
	game._hud.visible = false
	game._hint.text = ""
	if not k.walker in game.cutscene.hide_nodes:
		game.cutscene.hide_nodes.append(k.walker)
	if is_instance_valid(_linna_he):  # kohtauksessa on oma Helena
		_linna_he.queue_free()
		_linna_he = null
	game.cutscene.helena_linna(linna_paikat(), Looks.player(), func() -> void:
		game.cutscene.hide_nodes.erase(k.walker)
		_linna_ohi())


func _linna_ohi() -> void:
	var k: Node3D = game.kajaani
	game.state = "in_kajaani"
	k.busy = false
	k.walker.visible = true
	k.walker.controls_enabled = true
	k.walker.activate_camera()
	k.block_interact()
	game._hud.visible = true
	linna_day = -1
	linna_klo = -1
	linna_ohi_day = game.day
	var t = _t()
	if not t.lippu("helena_ilmoitus"):
		t.aseta_lippu("helena_ilmoitus")
		t.muuta("helena", H_ILMOITUS, "ilta linnan raunioilla")
	if game.tilat.first("helena_linna", 0.5):
		game.tilat.add("moraali", 0.2)
	game._save_game()
	game._queue_message("Helena antoi vuokrailmoituksen: kaks huonetta ja keittiö, %s. Asunto Kajaanista löytyi." % game.rikos_osa("muutto_kajaani").osoite(), 5.0)


# --- Testi: --scene=helena_vaala -------------------------------------------------
## Uiton laiturilta lähtö (V-645): pelaaja käy Helenan luona ja palaa rantaan. Helena kävelee kannella ja luiskalla rantaan ja siitä
## maastoa poispäin: jalat pinnassa koko matkan, ei veteen eikä katoamista lähietäisyydeltä.
func _testi_uitolta(mt: Node3D, vl: Node3D) -> void:
	if mt.on_foot == null:
		_vika("pelaaja ei ole jalan Uiton laiturilla")
		return
	var kello: float = game.clock_min
	var pelaaja: Node3D = mt.on_foot
	var hp: Vector3 = _uitto.global_position
	var rantaan: Vector3 = (vl.to_global(vl.uitto_ranta[3]) - hp)
	pelaaja.global_position = hp + Vector3(rantaan.x, 0, rantaan.z).normalized() * 3.0 + Vector3(0, 0.1, 0)
	await _tf(20, kello)
	if not _uitto_sanottu:
		_vika("Helena ei hyvästellyt Uiton laiturilla")
	var sivu := Vector3(rantaan.x, 0, rantaan.z).normalized().cross(Vector3.UP)
	pelaaja.global_position = vl.to_global(vl.uitto_ranta[3]) + sivu * 4.0 + Vector3(0, 0.3, 0)
	await _tf(5, kello)
	if not is_instance_valid(_lahto) or uitolla():
		_vika("Helena ei lähtenyt Uiton laiturilta, kun pelaaja palasi rantaan (%.1f m)" % pelaaja.global_position.distance_to(hp))
		return
	var hahmo: Node3D = _lahto
	var tila := hahmo.get_world_3d().direct_space_state
	var pahin := 0.0
	var vedessa := 0
	var kuvat := {1.2: "10c_helena_lahtee_laiturilta", 9.0: "10d_helena_laiturilla", 20.0: "10e_helena_rannalla"}
	var viime := hahmo.global_position
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(hahmo) and not hahmo.is_queued_for_deletion() and Time.get_ticks_msec() - t0 < 60000:
		viime = hahmo.global_position
		var s := PhysicsRayQueryParameters3D.create(viime + Vector3(0, 1.2, 0), viime - Vector3(0, 2.0, 0))
		var osuma := tila.intersect_ray(s)
		if not osuma.is_empty():
			pahin = maxf(pahin, absf(viime.y - osuma.position.y))
		var l := vl.to_local(viime)
		if (hahmo.get_meta("reitti") as Array).is_empty() and not vl.maasto_ok(l.x, l.z):
			vedessa += 1
		for k: float in kuvat.keys():
			if _lahto_t >= k:
				var eteen := -hahmo.global_basis.z
				await _lahikuva(kuvat[k], viime + eteen * 4.0 + eteen.cross(Vector3.UP) * 1.6 + Vector3(0, 1.6, 0), viime + Vector3(0, 0.9, 0))
				kuvat.erase(k)
				break
		if _lahto_t > 24.0:
			break
		await _tf(1, kello)
	var matka := Vector2(viime.x - hp.x, viime.z - hp.z).length()
	print("HELENA Uitolta: %.0f s, %.1f m laiturin päästä, jalkojen rako enintään %.3f m, kielletyssä kohdassa %d ruutua" % [_lahto_t, matka, pahin, vedessa])
	if matka < 15.0:
		_vika("Helena jäi Uiton laiturille (%.1f m)" % matka)
	if pahin > 0.12:
		_vika("Helena leijuu tai uppoaa lähtiessään Uitolta (%.3f m)" % pahin)
	if vedessa > 0:
		_vika("Helena kävelee veteen tai rakennukseen lähtiessään Uitolta")
	if uitto_pois_day != game.day:
		_vika("Uitolta lähtöä ei merkitty päivälle")



var _vikoja := 0


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA helena: " + t)


## n ruutua; kello pidetään kc:ssä, paitsi välikohtauksen aikana.
func _tf(n: int, kc := -1.0) -> void:
	for i in n:
		if kc >= 0.0 and game.state != "cutscene" and not game.cutscene.busy:
			game.clock_min = kc
		await game.get_tree().process_frame


func _out() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7)
	return "user://helena.png"


func _kuva(suffix: String) -> void:
	var path := _out().replace(".png", "_%s.png" % suffix)
	await load("res://tools/testit/ruutu.gd").kuva(game, path)
	print("HELENA kuva " + path)


## Lähikuva omalla kameralla: from -> at (maailman kehys).
func _lahikuva(suffix: String, from: Vector3, at: Vector3, fov := 45.0) -> void:
	var prev: Camera3D = game.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	game.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, at)
	cam.make_current()
	await _tf(3)
	await _kuva(suffix)
	cam.queue_free()
	if prev != null:
		prev.make_current()


## Asento.views (edestä, päädyistä, ylhäältä, takaa ja läpimenotarkistus) omalla kameralla.
func _asento(prefix: String, center: Vector3, size: float, front: Vector3, check := true) -> void:
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var prev: Camera3D = game.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	game.add_child(cam)
	cam.fov = 40.0
	cam.make_current()
	await Asento.views(cam, _out().get_base_dir(), prefix, center, size, front, check)
	cam.queue_free()
	if prev != null:
		prev.make_current()


func _ids() -> Array:
	return game._talk_options().map(func(o: Dictionary) -> String: return o.id)


func _enabled(id: String) -> bool:
	for o: Dictionary in game._talk_options():
		if o.id == id:
			return o.enabled
	return false


## Häiriöt pois heti alussa: ratsia, liikenne ja humala (kello pidetään _tf:llä, päivä vaihdetaan vain käsin).
func _rauhoita(mt: Node) -> void:
	if game._ratsia != null and is_instance_valid(game._ratsia):
		game._ratsia.queue_free()
	for car in mt._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	game.tilat.values["humala"] = 0.0


func testi(_arg: String) -> void:
	_vikoja = 0
	game.clock_min = 17 * 60
	if paikalla():
		_vika("paikalla klo 17")
	game.clock_min = 18 * 60 + 30
	if not paikalla():
		_vika("ei paikalla klo 18.30")
	game.clock_min = 21 * 60 + 10
	if paikalla():
		_vika("paikalla klo 21.10")
	var kc := 18.5 * 60.0
	game.clock_min = kc
	game.mokki.ensure_built()
	game._start_mopo()
	await _tf(10, kc)
	var mt: Node3D = game.mopo_trip
	var vl: Node3D = mt.vaala
	var pk := paikka(vl)
	if pk.is_empty():
		_vika("Vaalassa ei asemaa (vaala.gd station_plat)")
		print("HELENA testi valmis, %d vikaa" % _vikoja)
		return
	_rauhoita(mt)
	var mp: CharacterBody3D = mt.mopo
	var out: Vector3 = (pk[2] as Vector3)
	# Mopo aseman pihaan (oven eteen), pelaaja jalan laiturille.
	var sd: Vector3 = vl.station_door
	mt.siirra("vaala", sd + (sd - vl.station_plat).normalized() * 4.0, B.yaw_to(vl.station_plat - sd))
	await _tf(40, kc)
	_rauhoita(mt)
	print("HELENA alue %s, laituri %s, Helena %s, along %s, across %s" % [mt.alue, vl.station_plat, pk[0], pk[1], pk[2]])
	# Laiturin leveys ja Helenan väli reunoihin (across-suunnassa).
	var st = vl.data.keskusta.asema
	var pc := Vector2(vl.station_plat.x, vl.station_plat.z)
	var amin := INF
	var amax := -INF
	for q in st.platform:
		var a := (Vector2(q[0], q[1]) - pc).dot(Vector2(out.x, out.z))
		amin = minf(amin, a)
		amax = maxf(amax, a)
	var ha := (Vector2(pk[0].x, pk[0].z) - pc).dot(Vector2(out.x, out.z))
	print("HELENA laiturin leveys %.2f m (%.2f...%.2f), Helena %.2f, väli raidereunaan %.2f m, rakennuksen reunaan %.2f m" % [
		amax - amin, amin, amax, ha, amax - ha, ha - amin])
	if amax - ha < 1.0 or ha - amin < 1.0:
		_vika("Helena liian lähellä laiturin reunaa")
	game._mopo_dismount()
	await _tf(5, kc)
	var walk: Node3D = mt.on_foot
	var hpos: Vector3 = vl.to_global(pk[0])
	var tulo: Vector3 = (pk[1] as Vector3) * (-signf((Vector2(pk[0].x, pk[0].z) - Vector2(vl.station_board.x, vl.station_board.z)).dot(Vector2(pk[1].x, pk[1].z))))
	walk.global_position = hpos + vl.global_basis * (tulo * 7.0) + Vector3(0, 0.3, 0)  # laiturilla junaan nousun puolelta
	walk.global_rotation.y = B.yaw_to(hpos - walk.global_position)
	await _tf(30, kc)
	if _v.is_empty() or not (_v.root as Node3D).visible:
		_vika("Helena ei näy laiturilla klo 18.30")
		print("HELENA testi valmis, %d vikaa" % _vikoja)
		return
	var hl: Node3D = _v.helena
	var lk: Node3D = _v.laukku
	# Laiturin pinta säteellä Helenan ja laukun kohdalla: jalat ja pyörät pinnalla, ei maan sisässä.
	var space: PhysicsDirectSpaceState3D = hl.get_world_3d().direct_space_state
	for it in [["Helena", hl.global_position], ["laukku", lk.global_position]]:
		var p0: Vector3 = it[1]
		var rq := PhysicsRayQueryParameters3D.create(p0 + Vector3(0, 1.5, 0), p0 - Vector3(0, 2.0, 0))
		rq.exclude = [(_v.body as StaticBody3D).get_rid()]
		var hit := space.intersect_ray(rq)
		var top: float = hit.position.y if not hit.is_empty() else NAN
		print("HELENA %s pohja y %.3f, laiturin pinta %.3f, rako %.3f" % [it[0], p0.y, top, p0.y - top])
		if hit.is_empty() or absf(p0.y - top) > 0.03:
			_vika("%s ei ole laiturin pinnalla (rako %.3f)" % [it[0], p0.y - top])
	# Jalkapohjat paistetusta verkosta (pose.gd limb_points): alin piste vs. laiturin pinta.
	var Pose: GDScript = load("res://scripts/pose.gd")
	if DisplayServer.get_name() != "headless":
		for side in ["l", "r"]:
			var pts: PackedVector3Array = Pose.limb_points(hl, game, ["foot_" + side, "ball_" + side])
			var lo := INF
			for q in pts:
				lo = minf(lo, q.y)
			print("HELENA jalkapohja %s alin %.3f, juuri %.3f, ero %.3f" % [side, lo, hl.global_position.y, lo - hl.global_position.y])
			if pts.size() > 0 and lo - hl.global_position.y < -0.03:
				_vika("jalkaterä %s laiturin sisässä (%.3f)" % [side, lo - hl.global_position.y])
	await _kuva("1_asema_pelikamera")
	var face: Vector3 = -hl.global_basis.z
	await _lahikuva("2_asema_yleis", hpos - face * -14.0 + Vector3(0, 5.0, 0) + vl.global_basis * (pk[1] as Vector3) * 6.0, hpos + Vector3(0, 1.0, 0), 50.0)
	await _asento("helena_laituri", hpos + Vector3(0, 0.9, 0), 1.9, face)
	# Ylhäältä katoksen alta (Asento.views ylhäältä osuu katokseen).
	await _lahikuva("2_ylhaalta", hpos + Vector3(0, 2.6, 0) - face * 0.3, hpos + Vector3(0, 0.5, 0), 80.0)
	var lp: Vector3 = lk.global_position
	await _lahikuva("3_laukku", lp + face * 1.2 + hl.global_basis.x * 0.9 + Vector3(0, 0.9, 0), lp + Vector3(0, 0.45, 0), 40.0)
	await _lahikuva("3_laukku_taka", lp - face * 1.3 + hl.global_basis.x * 0.6 + Vector3(0, 1.0, 0), lp + Vector3(0, 0.5, 0), 40.0)
	# Juttelu: pelaaja Helenan eteen.
	walk.global_position = hpos + face * 1.8 + Vector3(0, 0.3, 0)
	await _tf(15, kc)
	await _kuva("4_vihje")
	game._talk_open("helena", hl)
	await _tf(3, kc)
	print("HELENA valinnat %s" % [_ids()])
	if not "helena_tavattu" in game.tilat.firsts:
		_vika("päiväkirjan tehtävä ei tullut tiedoksi (first:helena_tavattu)")
	if not "helena_kyyti" in _ids():
		_vika("valinta helena_kyyti puuttuu")
	await _kuva("5_dialogi")
	game._talk_choose("helena_kyyti")
	await _tf(3, kc)
	await _kuva("5_dialogi_pyynto")
	if pyynto_day != game.day:
		_vika("pyyntö ei kirjautunut")
	# Ilman kylmiä ei kyytiä; repun vanhat kaljat ovat lämpimiä.
	game.beers = 6
	game.viina_pullot = 0
	print("HELENA ilman kylmiä: valinnat %s, lähe %s" % [_ids(), _enabled("helena_lahe")])
	if not "helena_lahe" in _ids() or _enabled("helena_lahe"):
		_vika("kyyti tarjolla ilman kylmiä (tai valinta puuttuu)")
	if not "helena_lampimat" in _ids():
		_vika("lämpimien kaljojen valinta puuttuu")
	game._talk_box.close()
	await _tf(5, kc)
	# K-Market Tervaportti: kuutonen ostetaan oikeaa reittiä (sisään ja ulos).
	game._enter_vaala_shop("kmarket")
	await _tf(5, kc)
	game._on_vaala_shop_exited(true)
	await _tf(10, kc)
	print("HELENA kaupan jälkeen: kylmät %s (%s), kaljaa %d, tila %s" % [kylmat(), kylmat_laji, game.beers, game.state])
	if not kylmat():
		_vika("kylmät ei kirjautunut kaupasta")
	walk = mt.on_foot
	walk.global_position = hpos + face * 1.8 + Vector3(0, 0.3, 0)
	await _tf(10, kc)
	game._talk_open("helena", hl)
	await _tf(3, kc)
	print("HELENA mopo %.1f m pelaajasta" % walk.global_position.distance_to(mp.global_position))
	if not _enabled("helena_lahe"):
		_vika("kyyti ei tarjolla kylmien kanssa")
	# Mopo kaukana (satoja metrejä): Helena ei nouse kyytiin, valinnalla syy.
	var mp0: Vector3 = mp.global_position
	mp.global_position = mp0 + Vector3(200.0, 0, 0)
	print("HELENA mopo kaukana: lähe %s" % _enabled("helena_lahe"))
	if _enabled("helena_lahe"):
		_vika("kyyti tarjolla, vaikka mopo on 200 m päässä")
	mp.global_position = mp0
	await _kuva("6_dialogi_kylmat")
	game._talk_choose("helena_lahe")
	await _tf(5, kc)
	print("HELENA kyydissä %s, takana %s, laiturilla näkyy %s, kaljaa %d" % [kyydissa, mp._passenger_look == Cut.HELENA,
		(_v.root as Node3D).visible, game.beers])
	if not kyydissa or mp._passenger_look != Cut.HELENA:
		_vika("Helena ei noussut mopon taakse")
	if (_v.root as Node3D).visible:
		_vika("Helena näkyy yhä laiturilla")
	if _seis != null:
		_vika("seisova Helena mopon vieressä, vaikka Helena istuu parkissa olevan mopon takana (V-20)")
	# Mopon selkään: Helena takana. Kuvat pelikameralta ja asento edestä, päädyistä ja ylhäältä.
	walk.global_position = mp.global_position + mp.global_basis.x * 1.1 + Vector3(0, 0.3, 0)
	await _tf(3, kc)
	game._mopo_remount()
	await _tf(30, kc)
	if mp._passenger == null or not mp._passenger.visible:
		_vika("kyytiläinen ei näy mopon selässä")
	if _seis != null:
		_vika("seisova Helena jäi mopon viereen selkään noustessa (V-20)")
	# Selästä pois kyydin aikana: kyytiläinen piiloon, Helena seisoo mopon vieressä (V-20); takaisin selkään.
	game._mopo_dismount()
	await _tf(4, kc)
	var sh: Node3D = _seis
	if sh == null or not is_instance_valid(sh) or not sh.is_visible_in_tree() or (mp._passenger != null and mp._passenger.visible) \
			or Vector2(sh.global_position.x - mp.global_position.x, sh.global_position.z - mp.global_position.z).length() > 1.3:
		_vika("Helena ei seiso mopon vieressä, kun pelaaja on jalan (V-20)")
	else:
		print("HELENA OK seisoo mopon vieressä %.2f m" % sh.global_position.distance_to(mp.global_position))
		await _lahikuva("6b_helena_mopolla", mp.global_position - mp.global_basis.z * 3.4 + mp.global_basis.x * 1.2 + Vector3(0, 1.5, 0),
			mp.global_position + Vector3(0, 0.9, 0), 50.0)
	walk.global_position = mp.global_position + mp.global_basis.x * 1.1 + Vector3(0, 0.3, 0)
	await _tf(3, kc)
	game._mopo_remount()
	await _tf(10, kc)
	if _seis != null or mp._passenger == null or not mp._passenger.visible:
		_vika("Helena ei palannut kyytiin selkään noustessa (V-20)")
	await _kuva("7_kyyti_pelikamera")
	var mf: Vector3 = -mp.global_basis.z
	# Läpimenot vain Helenalle (oma osa): kuskin vanha ajoasento (jalat tankissa) ei kuulu tähän. Kuskin rivi "-> hahmo"
	# olisi Helenan kädet kuskin vyötäröllä (tarkoituksellinen ote), joten Helena tarkistetaan A-puolena.
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var nl: int = Asento.solids(mp._passenger, game.get_tree().current_scene)
	print("HELENA kyyti läpimenoja %d" % nl)
	await _asento("helena_kyyti", mp.global_position + Vector3(0, 0.9, 0.0) + mp.global_basis.z * 0.3, 2.2, mf, false)
	# Uitolle: mopo saunan pihaan, kuva perillä, jalan ovelle.
	var ud: Vector3 = vl.uitto_door
	var uout: Vector3 = Vector3.FORWARD
	for d: Dictionary in vl.doors:
		if d.id == "uittosauna":
			uout = d.out
	var upark: Vector3 = ud + uout * 9.0
	upark.y = vl.h(upark.x, upark.z)
	mt.siirra("vaala", upark, B.yaw_to(-uout))
	await _tf(40, kc)
	_rauhoita(mt)
	if not kyydissa:
		_vika("Helena putosi kyydistä matkalla Uitolle")
	# Sauna Helenan kanssa vain, kun mopo on Uiton pihassa.
	var up0: Vector3 = mp.global_position
	mp.global_position = up0 + Vector3(300.0, 0, 0)
	var kaukana := saunaan()
	mp.global_position = up0
	print("HELENA saunaan: mopo pihassa %s, mopo 300 m päässä %s" % [saunaan(), kaukana])
	if kaukana or not saunaan():
		_vika("saunaan() ei katso mopon etäisyyttä Uiton ovelle")
	await _kuva("8_uitto_perilla")
	game._mopo_dismount()
	await _tf(5, kc)
	mt.on_foot.global_position = vl.to_global(ud) + Vector3(0, 0.3, 0)
	await _tf(5, kc)
	var day0: int = game.day
	game._on_vaala_door("uittosauna")
	await _tf(2)
	print("HELENA sauna: vieras '%s', helena_vaalassa %s" % [game.cutscene.sauna_guest, game.helena_vaalassa])
	if game.cutscene.sauna_guest != "helena":
		_vika("saunan vieras ei ole Helena")
	game.cutscene.test_hold = true
	var t0 := Time.get_ticks_msec()
	var shot1 := false
	while Time.get_ticks_msec() - t0 < 16000:
		await _tf(1)
		if not shot1 and Time.get_ticks_msec() - t0 > 6000:
			shot1 = true
			await _kuva("9_sauna_tulo")
	await _kuva("9_sauna")
	game.cutscene.test_hold = false
	t0 = Time.get_ticks_msec()
	while game.cutscene.busy and Time.get_ticks_msec() - t0 < 60000:
		await _tf(1)
	await _tf(30, kc)
	await _kuva("10_saunan_jalkeen")
	print("HELENA saunan jälkeen: päivä %d -> %d, helena_vaalassa %s, sauna_day %d, kyydissä %s, takana %s, valmis %s" % [
		day0, game.day, game.helena_vaalassa, sauna_day, kyydissa, not mp._passenger_look.is_empty(), "helena_sauna" in game.tilat.firsts])
	if game.helena_vaalassa:
		_vika("helena_vaalassa jäi päälle saunan jälkeen")
	if sauna_day != game.day or kyydissa or not mp._passenger_look.is_empty():
		_vika("sauna ei päättänyt kyytiä")
	if not "helena_sauna" in game.tilat.firsts:
		_vika("päiväkirjan tehtävä ei valmistunut (first:helena_sauna)")
	# Saunan jälkeen Helena kuivattelee Uiton laiturilla bikineissä (V-20): näkyy, seisoo kannen pinnalla, ei läpimenoja.
	await _tf(5, kc)
	if _uitto == null or not is_instance_valid(_uitto) or not _uitto.is_visible_in_tree():
		_vika("Helena ei näy Uiton laiturilla saunan jälkeen (V-20)")
	else:
		var hp: Vector3 = _uitto.global_position
		# Kannen pinta säteellä (laiturin StaticBody, vaala.gd _build_uitto), ei laskettuna samasta pisteestä.
		var kq := PhysicsRayQueryParameters3D.create(hp + Vector3(0, 1.5, 0), hp - Vector3(0, 2.0, 0))
		var kh := _uitto.get_world_3d().direct_space_state.intersect_ray(kq)
		var kansi: float = hp.y - kh.position.y if not kh.is_empty() else NAN
		var nu: int = Asento.solids(_uitto, game.get_tree().current_scene)
		var wp: Vector3 = (mt.on_foot as Node3D).global_position if mt.on_foot != null else mp.global_position
		print("HELENA OK Uiton laiturilla: %.1f m pelaajasta, kannesta %.3f m, läpimenoja %d" % [hp.distance_to(wp), kansi, nu])
		if is_nan(kansi) or absf(kansi) > 0.03:
			_vika("Uiton Helena ei seiso laiturin kannella (%.3f m)" % kansi)
		if nu > 0:
			_vika("Uiton laiturin Helenalla läpimenoja %d" % nu)
		await _lahikuva("10b_helena_uitolla", hp - _uitto.global_basis.z * 3.2 + Vector3(0, 1.5, 0), hp + Vector3(0, 1.0, 0))
		await _testi_uitolta(mt, vl)
	# Saunan jälkeen ei enää asemalla; seuraavana iltana Helena on Siitarissa (luku 5, tarina_helena testaa enemmän).
	game.clock_min = 19 * 60
	if paikalla():
		_vika("asemalla vielä saunan jälkeen samana päivänä")
	game.day += 1
	if paikalla() or not siitarissa():
		_vika("seuraavana iltana ei Siitarissa (asemalla %s, Siitarissa %s)" % [paikalla(), siitarissa()])
	# Myöhässä: pyyntö kuultu, mutta klo 21 Helena lähtee junalla; myöhemmät kylmät eivät kelpaa.
	pyynto_day = game.day
	game.clock_min = 21 * 60 + 5
	await _tf(5, 21 * 60 + 5)
	print("HELENA klo 21.05: lähti %s, paikalla %s" % [lahti_day == game.day, paikalla()])
	if lahti_day != game.day:
		_vika("Helena ei lähtenyt junalla klo 21")
	if _uitto != null:
		_vika("Helena jäi Uiton laiturille seuraavana päivänä (V-20)")
	on_event("vaala_osto", {"kalja": true, "pullot": 0})
	if kylmat_day == game.day:
		_vika("myöhässä tuodut kylmät kelpasivat")
	# Kyytiläinen katoaa (mopo kotiin tai kartta vaihtuu): Helena jää pois kyydistä.
	kyydissa = true
	mp.set_passenger({})
	_tick_kyyti(mt)
	if kyydissa:
		_vika("kyyti ei päättynyt, kun kyytiläinen katosi")
	# Tallennus edestakaisin.
	var cfg := ConfigFile.new()
	save_to(cfg)
	var s0 := saunat
	saunat = 0
	tavattu = false
	load_from(cfg)
	if saunat != s0 or not tavattu or lahti_day != game.day:
		_vika("tallennus ei palauttanut tilaa")
	print("HELENA testi valmis, %d vikaa" % _vikoja)
