extends RefCounted
## Tarina ja tehtävät (#132): tarinan luvut ja irralliset sivutehtävät yhdessä rekisterissä. Edistyminen luetaan
## pelin omasta tilasta (tilat.firsts-ensikerrat ja main.gd:n liput), joten vanhat tallennukset toimivat sellaisinaan.
## Päiväkirja (journal.gd) ei paljasta mitään etukäteen: luku näkyy vasta, kun siihen päästään, sen vaihe vasta kun
## vihje on kuultu (tai vaihe on tehty), ja sivutehtävä vasta, kun siitä on kuultu (known). Kerran tiedoksi tullut
## pysyy (tallennetaan).
##
## Ehdot merkkijonoina: "always", "first:avain" (tilat.firsts), "firstp:alku" (mikä tahansa ensikerta alkaen),
## "flag:nimi" (main.gd quest_flag), yhdistettynä "&" (ja) tai "|" (tai). Vihje: "auto" = tiedossa heti kun vaihe
## alkaa, "flag:nimi" = kun lippu on tosi, tai "puhuja|repliikki" = puhuja sanoo repliikin keskustelussa (main.gd
## _story_hint), jolloin vaihe merkitään kuulluksi.
##
## Luvut avautuvat järjestyksessä (Arki, Kaisua, Tynnyrisauna, Vaala). Jokaisella on näytös (tarina_tila.gd): luku on
## ohitettu, kun peli on jo myöhemmässä näytöksessä eikä lukua ole tehty (vanha tallennus tai etuajassa Vaalaan).
## Tulossa-luvulla ("tulossa") ei vielä ole vaiheita: se näkyy, mutta ei estä seuraavaa.

const TarinaTila := preload("res://scripts/tarina_tila.gd")
const Luottamus := preload("res://scripts/luottamus.gd")
const TynnyriSauna := preload("res://scripts/tynnyrisauna.gd")
## Luku 3 valmis (#166 asettaa lipun tynnyrisauna_tehty), joten väliaikaista "tehty"-oletusta ei enää tarvita. Vakio jää
## parametriksi (tynnyrisauna.gd korjattu, mopo_avaimet_ehto), jotta testit voivat kokeilla vanhaa käytöstä.
const TYNNYRI_VALIAIKAINEN := false
## Näytöksen 2 luvun paikalla näytöksessä 1 (mopo lukossa, #160).
const MOPO_LUKKO_RIVI := "Mopon avaimet on Santulla. Ne saa, kun Arki, Kaisua ja tynnyrisauna on tehty."
## Luku 2 Kaisua (#163): vapaaehtoinen lisäketju heinäketjun päälle ("|" sitoo löysemmin kuin "&", ks. check).
const KETJU_TOINEN := "first:maatila_kaisua_puinti&first:maatila_kaisua_kuivuri|first:maatila_kaisua_kynto&first:maatila_kaisua_kivet&first:maatila_kaisua_aestys&first:maatila_kaisua_kylvo"

const CHAPTERS := [
	{"id": "luku2", "title": "1. Arki", "naytos": 1, "steps": [
		# Ensimmäinen ilta (prologi, arki.gd): Santulle puhuminen, illan askareet ja yö mökillä. Vaihe on tehty myös, kun
		# ensimmäinen yö on nukuttu (yo_1), vaikka pelaaja ohitti sen.
		{"id": "santtu", "text": "Puhu Santulle pihalla.", "done": "first:santtu|flag:yo_1", "hint": "auto"},
		# Luku 1 Arki (#161): ensimmäisen illan ohjeet, kolme ensikertaa, yö ja kolme hommapäivää. ei_esta = vaihe ei
		# estä seuraavia (saunavihje tulee hommien rinnalla); uusi = piilossa vanhassa tallennuksessa (lippu arki_vanha).
		{"id": "esittely", "text": "Kuuntele Santun ohjeet illaksi.", "done": "flag:ilta_esitelty|flag:yo_1",
			"hint": "auto", "uusi": true},
		{"id": "halko", "text": "Kanna halot pinosta nuotiolle.", "done": "first:arki_halko|flag:arki_vanha",
			"hint": "flag:ilta_auki", "ei_esta": true, "uusi": true},
		{"id": "kahvi", "text": "Keitä iltakahvit tuvan keittimellä.", "done": "first:arki_kahvi|flag:arki_vanha",
			"hint": "flag:ilta_auki", "ei_esta": true, "uusi": true},
		{"id": "kalja", "text": "Istu vieraan kannolle kalja kädessä.", "done": "first:arki_kalja|flag:arki_vanha",
			"hint": "flag:ilta_auki", "ei_esta": true, "uusi": true},
		# Hommapäivät edellyttävät öitä, joten hommat_3pv kattaa yön myös testien omilla ehdoilla.
		{"id": "yo", "text": "Nuku yö mökillä (kerrossänky tuvassa).", "done": "flag:yo_1|flag:hommat_3pv",
			"hint": "flag:ilta_auki", "ei_esta": true, "uusi": true},
		{"id": "hommat", "text": "Tee Santun pihahommia kolmena päivänä, kahtena hyvin (vähintään 3 tähteä).",
			"done": "flag:hommat_3pv", "ei_esta": true, "progress": "hommat_3pv",
			"hint": "santtu|Pihalla ois hommia, jos kiinnostaa. Kato lista, mitä tänään pitäis tehdä."},
		{"id": "sauna", "text": "Savusauna on retuperällä: korjaa se Santun neuvoilla.", "done": "flag:sauna_fixed",
			"hint": "santtu|Se savusauna on ihan retuperällä. Kiuas, lauteet, terva ja luukku pitäs laittaa kuntoon."},
		{"id": "loylyt", "text": "Lämmitä korjattu savusauna ja mene löylyihin.", "done": "first:savusauna_loylyt",
			"hint": "santtu|Nyt ku sauna on kunnossa, lämmitä se. Halot pinosta, ja anna savujen tuulettua ennen löylyä."},
		{"id": "kuisti", "text": "Syö oma ruoka (savustettu kala tai makkara) illalla klo 18 jälkeen mökillä Santun kanssa.",
			"done": "flag:ilta_kuisti", "hint": "flag:ilta_esitelty", "optional": true, "ei_esta": true, "uusi": true},
	]},
	# Luku 2 Kaisua (id luku7, #163): maatilan hommat (Kaisuan tila mökin naapurissa, Kaisuantie 38). Avautuu, kun Arki on
	# tehty: Santtu vinkkaa tilasta, ja isäntä esittelee työt vasta sitten (kaisua.gd avoinna). Työt kuittautuvat, kun
	# pelaaja on tehnyt ne itse (apumiehen ajama ei käy; kaisua.gd progress -> main.gd tilat.first("maatila_kaisua_<työ>")).
	# Pakolliset: heinäketju ja Raijan paalikauppa. Lisäpellot (m_ketju), ketjujen yksittäiset työt
	# ja talkooruoka ovat vapaaehtoisia (optional + ei_esta: näkyvät, mutta eivät estä).
	{"id": "luku7", "title": "2. Kaisua", "naytos": 1, "steps": [
		{"id": "m_kaisua", "text": "Kaisuan tilalla Neittävällä, mökiltä vähän länteen, kaivataan talkooapua. Käy isännän puheilla.",
			"done": "first:maatila_kaisua_isanta",
			"hint": "santtu|Kaisuan isäntä tossa tien varressa kaipais talkooapua. Traktori ja puimuri, kyllä sää pärjäät. Mökiltä länteen, KAISUA-kyltti tien varressa."},
		{"id": "m_niitto", "text": "Niitä nurmea traktorin sivuniittokoneella (neljäsosa pellosta riittää).", "tilat": "niitto", "done": "first:maatila_kaisua_niitto", "hint": "auto"},
		{"id": "m_karhous", "text": "Karhota niitetty heinä karhoille.", "tilat": "karhous", "done": "first:maatila_kaisua_karhous", "hint": "auto"},
		{"id": "m_paalaus", "text": "Paalaa karhot pyöröpaalaimella.", "tilat": "paalaus", "done": "first:maatila_kaisua_paalaus", "hint": "auto"},
		{"id": "m_latoon", "text": "Vie paalit etukuormaajan piikillä latoon.", "tilat": "latoon", "done": "first:maatila_kaisua_latoon", "hint": "auto"},
		{"id": "m_paalikauppa", "text": "Vie Kaisuan naapurin Raijan paalitilaus lehmille.", "done": "first:maatila_kaisua_paalikauppa",
			"hint": "auto", "ei_esta": true},
		{"id": "m_talkooruoka", "text": "Syö emännän talkooruokaa.", "done": "flag:emanta_totuus|flag:emanta_valhe", "hint": "auto",
			"optional": true, "ei_esta": true},
		{"id": "m_puinti", "text": "Vilja: pui kypsä ohra puimurilla.", "tilat": "puinti", "done": "first:maatila_kaisua_puinti", "hint": "auto",
			"optional": true, "ei_esta": true},
		{"id": "m_kuivuri", "text": "Vilja: vie vilja kuivurin suppilolle.", "tilat": "kuivuri", "done": "first:maatila_kaisua_kuivuri", "hint": "auto",
			"optional": true, "ei_esta": true},
		{"id": "m_kynto", "text": "Kevättyöt: kynnä sänki kääntöauralla.", "tilat": "kynto", "done": "first:maatila_kaisua_kynto", "hint": "auto",
			"optional": true, "ei_esta": true},
		{"id": "m_kivet", "text": "Kevättyöt: kerää kynnöstä nousseet kivet kasaan.", "tilat": "kivet", "done": "first:maatila_kaisua_kivet",
			"hint": "auto", "optional": true, "ei_esta": true},
		{"id": "m_aestys", "text": "Kevättyöt: äestä kynnös.", "tilat": "aestys", "done": "first:maatila_kaisua_aestys", "hint": "auto",
			"optional": true, "ei_esta": true},
		{"id": "m_kylvo", "text": "Kevättyöt: kylvä ohra konevajan siemenillä.", "tilat": "kylvo", "done": "first:maatila_kaisua_kylvo", "hint": "auto",
			"optional": true, "ei_esta": true},
		{"id": "m_lennokki", "text": "Utajärviset lähettää lennokkeja omalta lentokentältään Kaisuan ylle: ammu vähintään toinen alas isännän tykillä (Kotipellon laita, 9–21), muuten ne vievät lehtisensä Vaalaan.",
			"done": "first:maatila_kaisua_lennokki", "hint": "flag:kaisua_lennokit", "optional": true, "ei_esta": true},
		{"id": "m_ketju", "text": "Lisähommat muilla pelloilla: vilja (puinti ja kuivuri) tai kevättyöt (kyntö, kivet, äestys ja kylvö). Lisäpalkkaa ja mainetta.",
			"done": KETJU_TOINEN, "hint": "auto", "optional": true, "ei_esta": true},
	]},
	# Luku 3 Tynnyrisauna (docs/tarinarunko.md, #164–#166). Santun vihje avaa keräyksen (tynnyrisauna.gd): terva, laudat ja
	# vanteet kerätään missä järjestyksessä tahansa (ei_esta), sitten Kaisuan isäntä vie ne traktorilla laavulle. Korjaus on
	# #165 (lippu tynnyrisauna_korjattu) ja ensilöylyt #166 (lippu tynnyrisauna_tehty), joka on avainehdon luku 3.
	# varkaus_jatkuu: avaimet varastettiin kesken luvun, joten se jatkuu näytöksessä 2 ohittamatta (jatkuu, V-242).
	{"id": "luku_tynnyri", "title": "3. Tynnyrisauna", "naytos": 1, "varkaus_jatkuu": true, "steps": [
		{"id": "t_alku", "text": "Keskimmäisen laavun tynnyrisauna on lahonnut. Santtu lupasi sen kylälle, mutta selkä ei kestä: korjaa se itse.",
			"done": "flag:tynnyri_kuultu", "hint": "santtu|" + TynnyriSauna.SANTTU_VIHJE},
		{"id": "t_terva", "text": "Polta metsän tervahaudassa 20 litraa tervaa saunalle (ei myyntiin). Santtu merkkaa haudan karttaan.", "done": "flag:tynnyri_terva",
			"hint": "auto", "ei_esta": true, "progress": "tynnyri_terva"},
		{"id": "t_laudat", "text": "Sahaa mökin sahapukilla 12 lautaa.", "done": "flag:tynnyri_laudat", "hint": "auto", "ei_esta": true,
			"progress": "tynnyri_laudat"},
		{"id": "t_vanteet", "text": "Hae tynnyrinvanteet Kaisuan konevajasta isännältä.", "done": "flag:kaisua_vanteet", "hint": "auto",
			"ei_esta": true},
		{"id": "t_kuljetus", "text": "Pyydä Kaisuan isäntää viemään tavarat traktorilla Keskimmäisen laavulle.",
			"done": "flag:tynnyri_kuljetettu", "hint": "auto"},
		{"id": "t_korjaus", "text": "Korjaa tynnyrisauna laavulla.", "done": "flag:tynnyrisauna_korjattu", "hint": "auto"},
		{"id": "t_loylyt", "text": "Ensimmäiset löylyt korjatussa tynnyrisaunassa Santun kanssa.", "done": "flag:tynnyrisauna_tehty",
			"hint": "auto"},
	]},
	# Luku 4 Vaala (docs/tarinarunko.md, #169): kaikki olemassa olevaa Vaalan sisältöä. Siitari ensin (Santun vihje). Muut
	# ovat kahdessa osassa (docs/tarinan-ohjaus.md): 1 kylä tutuksi, 2 nimi poikien silmissä, jossa kolmesta riittää kaksi.
	# Osan sisällä järjestys on vapaa (ei_esta), ja etuajassa tehty kelpaa. Työkkärin kortti (rehellisen tien lanka Kajaaniin) ja
	# elokuvapäivien uusi peli ovat tämän luvun uusia repliikkejä (main.gd _tyokkari_jonota, _start_vvaala). Elokuvapäivät
	# ovat vain 28 päivän jakson lopussa (main.gd _vvaala_paiva), joten vaihe on valinnainen eikä estä lukua.
	{"id": "luku3", "title": "4. Vaala", "naytos": 2, "osat": {
		1: {"huomio": "Ensin pitää saada kylä tutuksi."},
		2: {"riittaa": 2, "huomio": "Kylä on tuttu. Vielä pitäis saada nimeä poikien silmissä: kiihdytys, Talbot tai turnajaiset, kaksi riittää",
			"vinkki": "Kiihdytyksestä, Talbotista ja turnajaisista riittää kaksi."},
	}, "steps": [
		{"id": "siitari", "text": "Pihan mopolla Vaalaan, Hotelli-Ravintola Siitariin.", "done": "first:siitari",
			"hint": "santtu|Pihan mopolla pääsee Vaalaan. Siitarissa on karaoke ja tanssilattia, kannattaa käydä."},
		{"id": "lava", "text": "Oulujärven lavalle tansseihin, niemen kärkeen.", "done": "first:lava", "ei_esta": true,
			"hint": "siitari|Oulujärven lavalla on tanssit, niemen kärjessä Pahalahdentien päässä. Siellä se nuoriso on."},
		{"id": "v_tyokkari", "text": "Työkkärin jonoon päivällä. Virkailijalla voi olla jotain muutakin kuin lomakkeita.",
			"done": "flag:tyokkari_kortti", "hint": "auto", "ei_esta": true},
		{"id": "v_helena", "text": "Aseman laiturilla seisoo iltaisin joku matkalaukun kanssa.", "done": "first:helena_tavattu",
			"hint": "auto", "ei_esta": true},
		{"id": "kiihdytys", "text": "Voita Zabukin mopopojat kiihdytyksessä.", "done": "first:mopokisa_voitto", "ei_esta": true, "osa": 2,
			"hint": "nuoret|Zabukin pihalla mopopojat haastaa kaikki kiihdytykseen. Pakoputki-Pete on nopein."},
		{"id": "v_talbot", "text": "Amisten Talbot Horizon Teollisuustiellä: korjaa ja maalaa se poikien kanssa.",
			"done": "first:talbot_maalattu", "hint": "auto", "ei_esta": true, "osa": 2},
		{"id": "v_turnajaiset", "text": "Pappa-Tunturi-turnajaiset: haasta Vaalan sankkopääritari.", "done": "first:turnajaiset",
			"hint": "auto", "ei_esta": true, "osa": 2},
		{"id": "v_elokuva", "text": "Valentin Vaalan elokuvapäivät Veturitallilla (kesäkuun lopussa, klo 13–17).",
			"done": "flag:uusi_peli", "hint": "auto", "ei_esta": true, "optional": true, "osa": 2},
	]},
	# Luku 5 Helena (docs/tarinarunko.md, #169, rikos/helena.gd): laiturilta seurusteluksi. Saunan jälkeen Helena istuu
	# Siitarissa iltaisin 18–23; duetto ja lupaus siellä. Lupaus vaatii vaiheet 1–4 ja mittarin helena >= 60.
	{"id": "luku_helena", "title": "5. Helena", "naytos": 2, "steps": [
		{"id": "h_laituri", "text": "Helena asemalaiturilla: kylmät ja kyyti Uiton saunalle.", "done": "flag:helena_laituri|first:helena_sauna",
			"hint": "auto"},
		{"id": "h_duetto", "text": "Helena istuu iltaisin Siitarissa. Duetto karaokessa?", "done": "flag:helena_duetto",
			"hint": "auto", "ei_esta": true},
		{"id": "h_valssi", "text": "Lavalle Helenan kanssa: valssi.", "done": "flag:helena_valssi", "hint": "auto", "ei_esta": true},
		{"id": "h_paapeli", "text": "Helena mopon takana Paapeliin: Santtu tapaa hänet.", "done": "flag:helena_paapeli",
			"hint": "auto", "ei_esta": true},
		{"id": "h_lupaus", "text": "Helena lähtee Kajaaniin. Mitä sää lupaat?", "done": "flag:helena_lupaus", "hint": "auto"},
	]},
	# Luku 6 Oma kämppä (docs/tarinarunko.md, #169, rikos/kamppa.gd): kolme kämppää, muuttopäivä, kalusteet ja Helenan
	# soitto Kajaanista (lippu kajaani_auki = näytös III). Kämpän voi vuokrata jo luvun 5 aikana (luku 4 tehty riittää).
	{"id": "luku_kamppa", "title": "6. Oma kämppä", "naytos": 2, "steps": [
		{"id": "k_avain", "text": "Oma kämppä Vaalasta: Santtu tai Kaisuan emäntä suosittelee, Gasthausin emäntä ei kysele, mopopojilla on omansa.",
			"done": "flag:kamppa_avain", "hint": "auto"},
		{"id": "k_muutto", "text": "Muuttopäivä: tavarat kämppään ja Santun nojatuoli.", "done": "flag:kamppa_muutto", "hint": "auto"},
		{"id": "k_kalusteet", "text": "Sänky Santun vintiltä, jääkaappi ja pöytä K-Marketin ilmoitustaululta.", "done": "flag:kamppa_kalusteet",
			"hint": "auto", "ei_esta": true, "optional": true},
		{"id": "k_kajaani", "text": "Kämpän puhelin soi. Kajaanista?", "done": "flag:kajaani_auki", "hint": "auto"},
	]},
	# Luku 7 Kajaani (docs/tarinarunko.md, #170): näytös III. Neljä tietä vapaassa järjestyksessä: rehellinen (paperitehtaan
	# sijaisuus, rikos/paperitehdas.gd), harmaa (Korpi-Kallen serkun koju Kauppatorilla, rikos/koju.gd), huume (pomon
	# kuriirikeikat Vaalan apteekilta Kajaanin linja-autoaseman lokeroon, rikos/kuriiri.gd) ja Helena (kolme iltaa,
	# rikos/helena.gd). Luku on tehty, kun toimeentulo (yksi teistä) ja asunto (Helenan vuokrailmoitus, Valjuksen
	# ilmoitustaulu tai pomon kämppä) on löytynyt. Luku 8 Muutto lukee samat liput.
	{"id": "luku_kajaani", "title": "7. Kajaani", "naytos": 3, "steps": [
		{"id": "k7_tehdas", "text": "Paperitehdas ottaa sijaisia: kaksi suositusta kolmesta (Santtu, Kaisuan isäntä, työkkärin kortti ja kertausharjoitus), sitten Pitkän Tanelin Tero puhuu työnjohtajalle.",
			"done": "flag:tehdas_palkattu", "hint": "auto", "ei_esta": true, "optional": true, "progress": "tehdas_suositukset"},
		{"id": "k7_koju", "text": "Korpi-Kallen serkku pitää kojua Kajaanin Kauppatorilla. Tavaroista ei kysellä.",
			"done": "flag:koju_paikka", "hint": "flag:serkku_vinkki|flag:serkku_tavattu", "ei_esta": true, "optional": true,
			"progress": "koju_paivat"},
		{"id": "k7_kuriiri", "text": "Pomon keikat: paketti Vaalan apteekin takaovelta Kajaanin linja-autoaseman säilytyslokeroon.",
			"done": "flag:kuriiri_kamppa", "hint": "flag:kuriiri_kuultu", "ei_esta": true, "optional": true, "progress": "kuriiri"},
		{"id": "k7_helena", "text": "Helena Kajaanissa: pubivisa Pitkässä Tanelissa, Runoviikko Leinon patsaalla ja ilta linnan raunioilla.",
			"done": "flag:helena_ilmoitus", "hint": "auto", "ei_esta": true, "optional": true, "progress": "helena_illat"},
		{"id": "k7_toimeentulo", "text": "Toimeentulo Kajaanista: vuoro paperitehtaalla, oma pöytä torilla tai pomon keikat.",
			"done": "flag:tehdas_vuoro|flag:koju_paikka|flag:kuriiri_kamppa", "hint": "auto", "ei_esta": true},
		{"id": "k7_asunto", "text": "Asunto Kajaanista: kaks huonetta ja keittiö.",
			"done": "flag:helena_ilmoitus|flag:kajaani_ilmoitus|flag:kuriiri_kamppa", "hint": "auto"},
	]},
	{"id": "luku_muutto", "title": "8. Muutto", "naytos": 3, "steps": [
		{"id": "m8_raha", "text": "Muuttoraha kokoon: 200 mk takuuseen ja ensimmäiseen vuokraan.", "done": "flag:muuttoraha",
			"hint": "auto", "ei_esta": true, "progress": "muuttoraha"},
		{"id": "m8_muutto", "text": "Muuta Kajaanin kämpän ovelta. Tästä ei ole paluuta.", "done": "flag:muutettu|flag:loppu_nahty",
			"hint": "auto", "progress": "kamppa_osoite"},
		{"id": "m8_aamu", "text": "Muuttopäivän aamu.", "done": "flag:loppu_nahty", "hint": "auto"},
	]},
	# Sivujuoni Laavun porukka (rikos/porukka.gd): rinnakkainen luku ei ole pääpolulla eikä estä muita lukuja. Näkyy, kun
	# savu laavulta on huomattu tai Joni ja Esa on tavattu (open), ja jää näkyviin tehtynä.
	{"id": "luku_porukka", "title": "Laavun porukka", "naytos": 2, "parallel": true, "open": "flag:porukka_savu|flag:porukka_tavattu", "steps": [
		{"id": "p_kohtaaminen", "text": "Keskimmäisen laavulta nousee savua. Katso, kuka tynnyrisaunaa lämmittää.",
			"done": "flag:porukka_tavattu", "hint": "auto"},
		{"id": "p_loyly", "text": "Kestä löylykisassa kauemmin tai pyöritä helikopterikisassa paremmin kuin Joni tai Esa.", "done": "flag:porukka_loyly", "hint": "auto"},
		{"id": "p_haave", "text": "Joni lyö päivisin jotain Kaisuan Kotipellon laidalla. Kysy, mitä.", "done": "flag:golf_haave", "hint": "auto"},
		{"id": "p_isanta", "text": "Kaisuan isännän niittokone löysi Jonin pallon. Puhu isännälle.", "done": "flag:golf_isanta", "hint": "auto"},
		{"id": "p_pallot", "text": "Kerää Jonin pallot Kotipellolta. Esa on merkannut ne risuilla ja punaisella nauhalla.", "done": "flag:golf_pallot",
			"hint": "auto", "progress": "golf_pallot"},
		{"id": "p_kesanto", "text": "Vie pallot Kaisuan isännälle.", "done": "flag:golf_kesanto", "hint": "auto"},
		{"id": "p_purkit", "text": "Kysy Santulta kolme tyhjää kahvipurkkia. Ne ovat reikiä.", "done": "flag:golf_purkit", "hint": "auto"},
		{"id": "p_talkoot", "text": "Vie purkit Jonille päivällä: talkoot kesannolla.", "done": "flag:golf_rata", "hint": "auto"},
		{"id": "p_kierros", "text": "Pelaa ensimmäinen kierros Neittävä Golfissa Jonin ja Esan kanssa.", "done": "flag:golf_kierros", "hint": "auto"},
		{"id": "p_yovahti", "text": "Susi kulkee laavun ja Kaisuan väliä. Valvo yö laavulla Esan kanssa (illalla klo 20 alkaen).", "done": "flag:yovahti_tehty",
			"hint": "auto", "progress": "yovahti"},
		{"id": "p_open_kutsu", "text": "Jonilla on suunnitelma, jossa on banderolli. Kysy klubitalolla tai odota kutsua.", "done": "flag:open_kutsu", "hint": "auto"},
		{"id": "p_open", "text": "Pelaa Neittävän Open: ilmoittaudu Jonille klubitalolla klo 9–16.", "done": "flag:open_pelattu", "hint": "auto"},
		{"id": "p_tuparit_kutsu", "text": "Kun sulla on oma kämppä Vaalassa, kutsu Joni ja Esa tupareihin: soita kämpän puhelimella Kaisualle tai kysy laavulla.",
			"done": "flag:tuparit_kutsu", "hint": "auto"},
		{"id": "p_tuparit", "text": "Hae Joni laavulta mopolla kämpälle (klo 15–21) ja pidä tuparit. Esa tulee omia aikojaan.", "done": "flag:tuparit_pidetty", "hint": "auto"},
	]},
]

## Sivutehtävät: id, otsikko, kuvaus (kun tiedossa), tiedossa-ehto, valmis-ehto ja valinnainen edistymisavain
## (main.gd quest_progress). Idea: pelaajan ajatus tai huomio, joka näytetään, kun tehtävä tulee tiedoksi, jotta tehtävä
## ei ilmesty päiväkirjaan tyhjästä (main.gd _quest_ideas).
const SIDE := [
	{"id": "pontikka", "title": "Pontikkaa kuusikossa", "text": "Joku keittää mökin metsässä pontikkaa. Pannun savun näkee ilmasta: etsi keittäjä ja osta pullo.",
		"known": "flag:pontikka_found|first:korpikalle", "done": "first:korpikalle",
		"idea": "Ilmakuvassa kuusikosta nousi savua. Joku keittää siellä pontikkaa!"},
	{"id": "drooni", "title": "Mökki ilmasta", "text": "RC-helikopterilla ilmakuvat mökin kohteista.",
		"known": "first:drooni", "done": "flag:drone_all", "progress": "drooni",
		"idea": "Kopteri lentää! Tällä sais koko kylän ilmasta. Kuvat talteen."},
	{"id": "hanhikiven_rajakivi", "title": "Hanhikiven rajakivi", "text": "Pyhäjoen Hanhikivestä sanotaan, että se oli ennen rajamerkki ja joku siirsi sen. Kukaan ei tiedä, kuka.",
		"known": "first:hanhikivi_legenda", "done": "first:hanhikivi_loppu",
		"idea": "Taksikuski jutteli Hanhikivestä Pyhäjoella. Kajaanin Pitkän Tanelin Kapteenilta voisi kysyä lisää."},
	{"id": "manamansalon_kirkko", "title": "Manamansalon muistokirkko", "text": "Manamansalon sanotaan olleen metsästäjien hautausmaasaari, ja Kainuun ensimmäinen kirkko sanotaan rakennetun sinne 1559.",
		"known": "first:manamansalo_legenda", "done": "first:manamansalo_loppu",
		"idea": "Taksikuski kertoi Manamansalon kuolemansaaresta. Oppaalta kirkolla voisi kysyä lisää."},
	# Retkien legendat (#250, retket.gd): tiedoksi perillä ensimmäisestä kohdasta, edistyminen main.gd quest_progress.
	{"id": "kuvakirkko", "title": "Kuvakirkon maalaukset", "text": "Paltaniemen kirkon maalauksista etsitään kuusi yksityiskohtaa. Suntio lainaa kiikarin ja neuvoo, mistä katsoa.",
		"known": "first:kuvakirkko_suntio|firstp:kuvakirkko_", "done": "first:kuvakirkko_valmis", "progress": "kuvakirkko",
		"idea": "Kuvakirkon katto on täynnä maalauksia. Suntiolta saa lainaksi kiikarin ja esitteen, jossa on kuusi etsittävää."},
	{"id": "karhut", "title": "Kuhmon karhukuva", "text": "Kuhmon karhukätkössä odotetaan hämärässä ja kuvataan karhua. Hyvä kuva tarvitaan.",
		"known": "first:karhut_opas|first:karhut_kuva", "done": "first:karhut_kuva", "progress": "karhut",
		"idea": "Kätkön opas sanoo, että karhu tulee hämärissä. Kamera valmiiksi ja hiljaa."},
	{"id": "hiidenportti", "title": "Hiidenportin rotko", "text": "Sotkamon Hiidenportin rotkon seinämää pitkin pääsee ylälavalle, jos pito riittää.",
		"known": "first:hiidenportti_kyltti|first:hiidenportti_ylos", "done": "first:hiidenportti_ylos", "progress": "hiidenportti",
		"idea": "Infotaulun mukaan rotkon seinämältä näkee koko laakson. Ylälavalle siis."},
	{"id": "pyhakoski", "title": "Pyhäkosken tarinat", "text": "Pyhäkosken voimalaitoskylästä kerrotaan kolme tarinaa: voimalaitos, kioski ja tanssipaikan portaat.",
		"known": "first:pyhakoski_voimala|first:pyhakoski_kioski|first:pyhakoski_portaat|first:pyhakoski_valmis", "done": "first:pyhakoski_valmis",
		"progress": "pyhakoski", "idea": "Pyhäkoskella jokaisella on tarina. Kuuntele kaikki kolme."},
	{"id": "messenius", "title": "Kajaanin linna ja Messenius", "text": "Kajaanin linnan rauniot, tervavene ja Messeniuksen vankeus: kolme tarinaa joen saarelta.",
		"known": "first:messenius_rauniot|first:messenius_tervavene|first:messenius_tarina|first:messenius_valmis", "done": "first:messenius_valmis",
		"progress": "messenius", "idea": "Kajaanin linnasta on jäljellä rauniot ja tarinat. Kolme niitä sanotaan olevan."},
	{"id": "raate", "title": "Raatteen Portti", "text": "Suomussalmen Raatteentie: portti, tie ja muistokivi. Hiljainen paikka, kolme kohtaa.",
		"known": "first:raate_portti|first:raate_tie|first:raate_kivi|first:raate_valmis", "done": "first:raate_valmis",
		"progress": "raate", "idea": "Raatteentiellä on hiljaista. Portti, tie ja muistokivi, kaikki kolme kannattaa käydä."},
	{"id": "kalajoki", "title": "Kalajoen rantafutis", "text": "Kalajoen Hiekkasärkillä pelataan juhannuksena rantajalkapalloturnaus. Muulloin kentällä voi harjoitella.",
		"known": "first:kalajoki_sarkat|first:kalajoki_jarjestaja|first:kalajoki_valmis", "done": "first:kalajoki_valmis", "progress": "kalajoki",
		"idea": "Järjestäjän mukaan juhannusturnauksen voittaja muistetaan Särkillä vuosia. Juhannuksena takaisin.",
		"idea_juhannus": "Järjestäjän mukaan juhannusturnauksen voittaja muistetaan Särkillä vuosia. Turnaus on tänään."},
	{"id": "kalalampi", "title": "Teeriniemen kalalampi", "text": "Teeriniemen leirintäalueen lammessa on istutettua kalaa. Lupa tiskiltä, vuokraonki ja madot kuuluvat hintaan.",
		"known": "first:kalalupa|first:lampi_saalis", "done": "first:lampi_saalis",
		"idea": "Kalalupa taskussa. Lampi on täynnä istukkaita, kai sieltä joku tarttuu."},
	{"id": "kertausharjoitus", "title": "Kertausharjoitus", "text": "Hoikankankaan varuskunnassa kerrataan arkisin klo 8–16 KASARMI 1:n takakentällä: rynnäkkökivääriammunta (300 m ja 150 m makuulta, 50 m pystystä) ja sulkeiset.",
		"known": "first:ammunta_ilmoittautui|first:sulkeiset_ilmoittautui", "done": "first:ammunta_lapi", "progress": "kertausharjoitus",
		"idea": "Kertaus on kuin luokkakokous, mutta kypärä päässä. Ammunta läpi, ja sulkeisissa kantapäät yhteen."},
	{"id": "pubivisa", "title": "Pitkän Tanelin pubivisa", "text": "Kajaanin Pitkässä Tanelissa illan pubivisa: kolme kysymystä Kajaanista ja Kainuusta. Kaikki oikein, niin visajuoma on talon piikkiin.",
		"known": "first:pubivisa|first:pubivisa_kaikki", "done": "first:pubivisa_kaikki",
		"idea": "Pubivisassa kysytään Kajaanista. Ensi kerralla kaikki oikein, niin juoma on talon."},
	{"id": "uintikisa", "title": "Ponkkarilta uimakisaan", "text": "Vaalan nuoret uivat iltapäivisin kilpaa ponkkarilta Oulujokeen. Hyppy ajallaan ja viisikymmentä metriä kahta vastaan.",
		"known": "first:uintikilpailu|first:uinti_voitto", "done": "first:uinti_voitto",
		"idea": "Ne nuoret luulee olevansa nopeita. Vielä mää ne voitan."},
	{"id": "vvaala", "title": "Valentin Vaalan elokuvapäivät", "text": "Vaalan Veturitallilla näytetään vanhoja arkistoelokuvia ja soitetaan 78-levyjä kesäkuun lopun päivinä klo 13–17.",
		"known": "first:vvaala_ovi|first:valentin_vaala", "done": "first:valentin_vaala",
		"idea": "Veturitallin ovessa elokuvapäivien aikataulu. Mykkäelokuva ja levymusiikkia, siihen on mentävä."},
	{"id": "hanttihommat", "title": "Hanttihommat", "text": "Vaalassa: kesäduuni työkkärin kautta aamulla 8–12, pullonkeräys aamulla 6–11 ja hengailu Zabukin kioskilla illalla 18–23.",
		"known": "first:kesaduuni|first:tyokkari|first:pullonkeraus|first:kioski_hengailu",
		"done": "first:kesaduuni&first:tyokkari&first:pullonkeraus&first:kioski_hengailu", "progress": "hanttihommat",
		"idea": "Rahaa saa muutenkin kuin kaupoilla. Hanttihommia riittää, kun herää aamulla."},
	{"id": "korkit", "title": "Korkkikansio", "text": "Jokaisesta avatusta pullosta jää korkki. Kesäkorkit ja virhepainokset ovat harvinaisia: kansioon kaikki merkit ja tasot.",
		"known": "first:korkki", "done": "flag:korkit_kaikki", "progress": "korkit",
		"idea": "Tää korkki on harvinainen... vai onko? Kansio alkaa tästä."},
	{"id": "tekemiset", "title": "Kylän tekemisiä", "text": "Rönttösten leivonta mökin keittiössä. Vaalassa Siitarin hedelmäpeli ja pajatso, muskelivene satamasta, lintubongaus Sahanrannassa ja juhannuskokko.",
		"known": "first:lintubongaus|first:ronttonen|first:hedelmapeli|first:pajatso|first:muskelivene|first:juhannuskokko",
		"done": "first:lintubongaus&first:ronttonen&first:hedelmapeli&first:pajatso&first:muskelivene&first:juhannuskokko",
		"progress": "tekemiset", "idea": "Kylällä on kaikenlaista pientä tekemistä. Kokeilenpa kaikkea kerran."},
	# Salaiset: tiedoksi vasta, kun on kerran tehty (ei paljasteta etukäteen).
	{"id": "rasvanappi", "title": "Rasvanappi", "text": "Makasiinin takaovella punainen lamppu. Salasana luukulle, ja pimeässä tökätään peppuun ja arvataan nimi.",
		"known": "first:rasvanappi", "done": "first:rasvanappi",
		"idea": "Tästä ei puhuta K-Marketissa. Päiväkirjaan se silti menee."},
	{"id": "rakaleima", "title": "Rakaleiman kopio", "text": "Lavan pihalla mopon selässä istuvalla Markolla on tuore leima kädessä. Oikein päin ja tarpeeksi tumma kopio kelpaa portsarille.",
		"known": "first:rakaleima|first:rakaleima_kopio", "done": "first:rakaleima_kopio",
		"idea": "Leiman voi painaa omaan käteen, kunhan muistaa, että se tulee peilikuvana."},
	{"id": "tappelut", "title": "Nyrkit puhuu", "text": "Juntit, laavun valtaajat, lavan pihan järkkäri ja Siitarin riitapukarit. Joskus asiat ratkaistaan nyrkein.",
		"known": "firstp:tappelu_", "done": "first:tappelu_voitto",
		"idea": "Ei tämä ollut viimeinen kerta. Seuraavalla kerralla voitetaan."},
	{"id": "tervahauta", "title": "Tervahauta", "text": "Metsässä mökin itäpuolella kannot, turpeet ja lapio odottavat Santun isoisän haudalla. Santtu merkkaa paikan karttaan. Hauta kasataan, peitetään turpeella, sytytetään ja vahditaan kolme vuorokautta: ei liian kuumaksi eikä sammumaan. Santtu ostaa tervan.",
		"known": "first:tervahauta|flag:terva_merkitty", "done": "first:tervahauta_valmis",
		"idea": "Metsässä kasa kantoja ja turpeita. Santun isoisä poltti tervaa näin. Santtu varmaan neuvoo."},
	{"id": "teatteri", "title": "Ensi-ilta", "text": "Kajaanin kaupunginteatterissa Kauppakatu 14:ssä on ensi-ilta, ja lavamies puuttuu. Inspisientti kuiskaa vihjeet: oikea köysi oikealla hetkellä, rekvisiitta oikeaan kulissiin ja ukkospelti, kun myrsky nousee.",
		"known": "first:teatteri|first:juoru_teatteri", "done": "first:teatteri_valmis",
		"idea": "Kauppakadun puuteatterin vitriinissä on ensi-illan juliste. Illalla takaovella tupakoi huolestunut inspisientti."},
	{"id": "kajaus", "title": "Aamun toivekonsertti", "text": "Radio Kajauksen studiossa Kauppakatu 21:ssä tarvitaan aamuisin juontajaa. Kuuntelijat soittavat toiveita: levy kortistosta, terveiset mikkiin ja seuraava kappale soimaan ilman hiljaisuutta. Kotimaista soitetaan.",
		"known": "first:kajaus|first:juoru_kajaus", "done": "first:kajaus_valmis",
		"idea": "Radio Kajauksen ovessa lukee TOIVEKONSERTTI. Puhelinnumero on liimattu lasiin."},
	{"id": "jaahalli", "title": "Jäänhoitaja", "text": "Kajaanin jäähallissa Hokki pelaa iltaisin. Jäänhoitaja Kauko päästää erätauolla koneen rattiin: jää hoidetaan laidasta laitaan ilman raitoja ja kolahduksia, ja kone ajetaan portista takaisin ennen kuin erätauko loppuu.",
		"known": "first:jaahalli|first:juoru_jaahalli", "done": "first:jaahalli_valmis",
		"idea": "Jäähallin ovella lukee HOKKI kotona. Kauko kuulemma etsii apukuskia jäänhoitokoneeseen."},
	{"id": "perho", "title": "Perhokalastaja", "text": "Linnanvirran rannalla linnan rauniot ylävirrassa. Kajaanin perhokalastajien Reijo antaa sitoa oman perhon: koukku, lanka ja sulka sopivat yhteen, ja kala nousee, kun perho ajelehtii oikein. Saa taimen omalla perholla.",
		"known": "first:perho", "done": "first:perho_taimen",
		"idea": "Linnan alapuolella virrassa seisoo kahluuhousuisia. Rannalla on pöytä ja perhorasia."},
	{"id": "megamanta", "title": "Mega Manta -haaste", "text": "Kajaanin Lehtikankaalla Mantan Grillin luukulta saa Mega Manta -haasteen: minuutti aikaa ja tulinen kastike. Jääkäri Heikkisen kaksi Mega Mantaa on taululla.",
		"known": "first:megamanta_kuultu|first:megamanta_haaste|first:juoru_megamanta", "done": "first:megamanta_ennatys",
		"idea": "Kaksi Mega Mantaa tulisella. Kyllä sen voittaa, kun juo limua välissä."},
	{"id": "raahe", "title": "Pitkän Tanelin Tero", "text": "Kajaanin Pitkässä Tanelissa paperitehtaan Tero haastaa kädenvääntöön.",
		"known": "first:raahe", "done": "first:tero_voitto",
		"idea": "Tiskin takana Tero kääntää hihat. Kädenvääntöön ois haastajaa."},
	{"id": "santtu5", "title": "Viisi tähteä Santulta", "text": "Santtu arvostelee päivän hommat. Täydet tähdet tarvitaan.",
		"known": "firstp:homma_|flag:heippalappu", "done": "flag:santtu_5",
		"idea": "Santtu kattoo päivän hommat tarkkaan ja antaa tähtiä. Viis tähteä, se ois jotain."},
	{"id": "viinakatkot", "title": "Neittävän viinakätköt", "text": "Mökin metsissä, Ranta-Rosvon ympärillä ja Keskimmäisen tynnyrisaunan lähellä on vanhoja viinakätköjä.",
		"known": "first:viinakatko", "done": "flag:viina_all", "progress": "viinakatkot",
		"idea": "Lokikirjassa on muitakin nimiä. Mökin metsissä on näitä kätköjä enemmänkin."},
	{"id": "asemakatkot", "title": "Aseman rahakätköt", "text": "Odotussalin juopot ja narkkarit tietää kätköjen paikat hörppyä vastaan.",
		"known": "first:asema_horppy|first:asema_katko", "done": "flag:asema_all", "progress": "asemakatkot",
		"idea": "Odotussalin porukka tietää kätköjen paikat. Hörppy auttaa muistamaan."},
	{"id": "era", "title": "Eräjorma", "text": "Kalaa järvestä ja riistaa metsästä mökin savustimeen.",
		"known": "first:kalastus|first:metsastys", "done": "first:savustus_onnistui",
		"idea": "Saalis! Mökin savustimessa kalasta ja riistasta tulis herkkua."},
	{"id": "tikkamestari", "title": "Tikkamestari", "text": "Paapelin pihan männyissä darts-taulu ja suomalainen mökkitikka. Santtu on kova heittämään: voita se molemmissa.",
		"known": "first:tikka|first:mokkitikka", "done": "first:tikka_voitto&first:mokkitikka_voitto", "progress": "tikka",
		"idea": "Santtu heittää tikkaa ku ammattilainen. Kerran se on voitettava, dartsissa ja mökkitikassa."},
	{"id": "pingis", "title": "Pihapingismestari", "text": "Santtu on pihapingismestari. Voita hänet.",
		"known": "first:pingis_poyta|first:pingis", "done": "first:pingis_voitto",
		"idea": "Santtu pelaa pingistä ku vanha mestari. Kerran se on voitettava."},
	{"id": "pummi", "title": "Pummilla lavalle", "text": "Porukka aidan takana tietää reitin lavalle ilman lippua.",
		"known": "first:nuoret_kalja|first:pummi_lava", "done": "first:pummi_lava",
		"idea": "Porukka aidan takana kuiskaa: lavalle pääsee ilman lippua, ku tietää reitin."},
	{"id": "pentti", "title": "Pentin kyydissä",
		"text": "Pentti ja tuunattu pakettiauto PENTIN BANGBUS pe–la klo 19–23 Vaalan Zabukin parkissa. Penkit on lämpimät ja musiikki kovalla. Joka kolmas kyyti on Pentin kiertue.",
		"known": "first:pentti_tavattu", "done": "first:pentti_kyyti",
		"idea": "Viiksimies nahkaliivissä huutelee viikonloppuiltaisin kaupan pihassa pakettiautonsa vierestä. Lämpimät penkit?"},
	{"id": "pilluralli", "title": "Pilluralli",
		"text": "Kajaanin nuoret ajelee iltaisin tuunatuilla autoilla Kauppakatua ja kokoontuu Raatihuoneentorin parkkiin. Hae pojille kymppikassi kaupasta, niin pääset takapenkille kierrokselle.",
		"known": "first:pilluralli_tavattu", "done": "first:pilluralli_kyyti",
		"idea": "Raatihuoneentorin parkista jumputtaa basso. Tuunattuja autoja ja nuorisoa, joka ei vielä saa ostaa kaljaa."},
	{"id": "kolmio_vaala", "title": "Kolmiomittaus Vaalassa",
		"text": "Sytkäri-mätsi Katjan kanssa, mutta osoitetta ei kerrota. Mittaa lisää, Timo ajaa Sivikillä toiselle puolelle kylää. Tero ja Timo tuo ruusut ja kermavaahdon, sää mansikat.",
		"known": "first:kolmio_tavattu_vaala|first:kolmio_vaala", "done": "flag:ending_katja",
		"idea": "Hevari-Tero ja Sivikki-Timo aseman pihassa Sytkärin kanssa. Kolmiomittaus Sivikillä?"},
	{"id": "helena", "title": "Helena asemalaiturilla",
		"text": "Iltaisin klo 18–21 Vaalan asemalaiturilla odottaa Helena matkalaukun kanssa: kyyti Kajaaniin jäi tulematta. Kylmät K-Market Tervaportista, niin hän nousee mopon taakse, ja Uiton saunassa on lämmintä. Yheksältä lähtee viimenen juna.",
		"known": "first:helena_tavattu", "done": "first:helena_sauna",
		"idea": "Punaisiin pukeutunut nainen laiturilla matkalaukun vieressä. Kyyti jätti, puhelin tyhjä. Lämmintä ja kylmää juotavaa, se sanoi."},
	{"id": "kansanpirtin_lattia", "title": "Kansanpirtin lattia",
		"text": "Kino Sisun sali oli ennen Kainuun Kansanpirtin tanssisali. Takarivin pariskunta tapasi sen lattialla, ja kerrotaan, että Olavi Virtakin lauloi siellä. Koneenkäyttäjä on flunssassa: isäntä tarvitsee kopissa apua kelojen vaihtoon.",
		"known": "first:sisu_pariskunta|first:sisu_kelanvaihto", "done": "first:sisu_pariskunta&first:sisu_kelanvaihto",
		"idea": "Kino Sisun lattia on vanha tanssilattia. Takarivin pariskunta muistaa, miltä täällä näytti viiskytluvulla."},
	{"id": "hyvastit", "title": "Asemalaiturin hyvästit",
		"text": "Sunnuntai-iltana Kajaanin asemalaiturilla Tiina odottaa Oulun junaa (20.35), ja Jussi saattaa. Tiina unohti repun Asemanbaariin, ja kahvitkin sieltä saa.",
		"known": "first:hyvastit_tavattu", "done": "first:hyvastit_loppu",
		"idea": "Kajaanin laiturilla kaksi nuorta ja matkalaukku. Toinen lähtee, toinen jää."},
	{"id": "runoviikko", "title": "Runoviikko",
		"text": "Torstaina ja juhannusaattona klo 17–21 Eino Leinon patsaalla on Runoviikon runoilta. Opettaja Hilkka antaa runon, josta puuttuu sana: lausu ja valitse sana, joka soi ja tarkoittaa jotain.",
		"known": "first:runoviikko_tavattu", "done": "first:runoviikko_lausunta",
		"idea": "Leinon patsaalla Rantapuistossa banderolli: RUNOVIIKKO. Joku lausuu runoja mikrofoniin."},
	{"id": "bandikamppa", "title": "Bändikämppä",
		"text": "Nurmikadun nuorisotilassa treenaa Routasielu, mutta rumpali Make on ranne kipsissä ja lauantaina on keikka. Soita bändille läpimeno.",
		"known": "first:bandi_tavattu", "done": "first:bandi_treeni",
		"idea": "Nurmikadulta kuuluu bassoa ja kitaraa, mutta ei rumpuja."},
	{"id": "getaway", "title": "Getaway-video",
		"text": "Hanki videokamera ja teline (Kajaanin Kauppatorin torikoju tai Vaalan Reiska), valeasu ja asenna kamera mopoon. Kuvaa getaway-video Kajaanissa ja Vaalassa niin, ettei poliisi tunnista.",
		"known": "first:getaway_kimmo", "done": "first:getaway_kasetti_kajaani&first:getaway_kasetti_vaala",
		"idea": "Kajaanin torilla on koju, jossa myydään käytettyjä videokameroita."},
	{"id": "spray", "title": "Töhryt linnan muurissa",
		"text": "Linnasaaren nurmella penkillä Hilma-mummo harmittelee: teinit spraymaalaavat linnan raunioita. Mene sanomaan niille, että lopettavat, ja kerro Hilmalle.",
		"known": "first:spray_hilma", "done": "first:spray_pulla|first:spray_kokeilu",  # kokeilu sulkee tehtävän ilman pullaa
		"idea": "Linnan raunioilta kuuluu purkin kalinaa ja suhinaa iltapäivisin."},
	{"id": "tunneli", "title": "Tunnelivoimala",
		"text": "Ämmäkosken voimalan ovella vahtimestari tietää, mitä kaupungin alla on: uusi kalliotunneli. Kuuntele koko tarina.",
		"known": "first:tunneli_vahtimestari", "done": "first:tunneli_kuultu",
		"idea": "Ämmäkosken alapuolella joki kuohuu, vaikka koski on jo takana."},
	{"id": "haka", "title": "Haka kotiottelussa",
		"text": "Lauantaina klo 15 Kajaanin Haka pelaa kotiottelun Liikuntapuistossa. Makkaraa ja kahvia katsomon päädystä, ja yli lentävä pallo kannattaa viedä rajamiehelle.",
		"known": "first:haka_fani", "done": "first:haka_pallo",
		"idea": "Lauantaina Liikuntapuistosta kuuluu vihellys ja kuulutus."},
	{"id": "lomamiehet", "title": "Lomamiehet",
		"text": "Perjantai-iltapäivänä Kajaanin asemalaiturilla odottaa Kainuun prikaatin lomalaisia Oulun junaa (17.20). Alokas Kemppaisen baretti on hukassa, eikä ilman sitä lähdetä lomalle.",
		"known": "first:lomamies_tavattu", "done": "first:lomamies_palautus",
		"idea": "Asemalaiturilla vihreitä barettejä ja kantolaukkuja. Yhdeltä puuttuu baretti."},
	# Iltakivat (main.gd KOLMIO_KIVAT, tilat.first("kiva_<nimi>") aamulla): kaikki seitsemän koettu. Sivikki-disko vain Vaalassa.
]

var known := {}  # sivutehtävä -> päivä, jolloin tuli tiedoksi
var heard := {}  # tarinan vaihe -> true (vihje kuultu)
var done_day := {}  # tehtävä tai vaihe -> päivä, jolloin valmistui (päiväkirjaan)
var luvut := {}  # tehdyt luvut (id -> true) update_done:n luku-ääntä varten; ei tallenneta, alkutilanne kirjataan hiljaa
var primed := false  # alkutilanne kirjattu hiljaa: idea näytetään vain sen jälkeen tiedoksi tulleille
var tarina := TarinaTila.new()  # näytös, liput ja mittarit (#157)


func _init() -> void:
	tarina.aseta_lippu("arki_161")  # uusi peli: luku 1 Arki uusin vaihein, ei vanhan tallennuksen siirtoa (_siirra_arki)
	tarina.aseta_lippu("prologi_iv")  # uusi peli: ensimmäinen ilta prologina, ei vanhan tallennuksen siirtoa (siirra_prologi)


## Ehto: firsts = tilat.firsts, flag = Callable(nimi) -> bool.
static func check(cond: String, firsts: Array, flag: Callable) -> bool:
	if cond == "always":
		return true
	if "|" in cond:
		for c in cond.split("|"):
			if check(c, firsts, flag):
				return true
		return false
	if "&" in cond:
		for c in cond.split("&"):
			if not check(c, firsts, flag):
				return false
		return true
	var kind := cond.get_slice(":", 0)
	var arg := cond.get_slice(":", 1)
	match kind:
		"first":
			return arg in firsts
		"firstp":
			for f in firsts:
				if String(f).begins_with(arg):
					return true
			return false
		"flag":
			return flag.call(arg)
	return false


## Näytös nousee jo käydyistä paikoista: Kajaani = 3, Vaala (Siitari, lava, kiihdytys) = 2. Ei laske eikä kirjoita levylle,
## joten sama sääntö hoitaa uudet ja vanhat tallennukset (ajetaan latauksessa, update_done:ssa ja build:ssa).
func sync(firsts: Array, flag: Callable) -> void:
	_siirra_arki(firsts)
	siirra_prologi(firsts, false, false)
	if check("first:kajaani|flag:kajaani_auki", firsts, flag):  # luku 6 (#169): Helenan soitto avaa Kajaanin
		tarina.nosta_naytos(3)
	elif check("first:siitari|first:lava|first:mopokisa_voitto", firsts, flag):
		tarina.nosta_naytos(2)
	# Luku 3 ohitettu (vanha tallennus, käyty jo Vaalassa): tynnyrisauna on korjattu ilman pelaajaa, muuten se jäisi rikki eikä
	# laavun porukka (rikos/porukka.gd) tulisi koskaan. Santtu tarjoaa ensilöylyjä pihavalikossa. Varastetulla mopolla luku jatkuu.
	if tarina.naytos >= 2 and not tarina.lippu("mopo_varastettu") and not heard.has("t_alku") and not tarina.lippu("tynnyrisauna_korjattu"):
		tarina.aseta_lippu("tynnyrisauna_korjattu")


## Vanhan tallennuksen siirto lukuun 1 Arki (#161), kerran (lippu arki_161 puuttuu; uusi peli asettaa sen _init:ssä):
## Santun tavannut ei näe esittelyä eikä uusia rivejä (arki_vanha), tehty luku pysyy tehtynä (hommat_ok) ja tehtyjä
## löylyjä ei keskustella uudelleen (loylyt_juttu). Vanhan luvun ehto: Santtu, homma, sauna korjattu ja löylyt; löylyt
## vaativat korjatun saunan, joten first:savusauna_loylyt kattaa korjauksen (mökin tila ei ole vielä ladattu).
func _siirra_arki(firsts: Array) -> void:
	if tarina.lippu("arki_161"):
		return
	tarina.aseta_lippu("arki_161")
	if "santtu" in firsts or tarina.lippu("santtu_saanto"):
		tarina.aseta_lippu("arki_vanha")
		tarina.aseta_lippu("ilta_esitelty")
	if check("first:santtu&firstp:homma_&first:savusauna_loylyt", firsts, func(_n: String) -> bool: return false):
		tarina.aseta_lippu("hommat_ok")
	if "savusauna_loylyt" in firsts:
		tarina.aseta_lippu("loylyt_juttu")


## Prologin (ensimmäinen ilta) kertasiirto vanhalle tallennukselle (lippu prologi_iv puuttuu; uusi peli asettaa sen
## _init:ssä): Santun tavannut, myöhempi päivä, nukuttu yö tai vanha Arki = ilta jo eletty (yo_1, heippalappu, ohjeet).
## sync kutsuu ilman päivää (vanha_peli false, lopullinen false), jolloin lippua ei aseteta ennen kuin main.gd:n
## _load_game on kutsunut tätä päivän ja öiden kanssa. Kesken ensimmäisen illan tallennettu peli jää uudelle polulle.
func siirra_prologi(firsts: Array, vanha_peli: bool, lopullinen := true) -> void:
	if tarina.lippu("prologi_iv"):
		return
	if vanha_peli or "santtu" in firsts or tarina.lippu("arki_vanha"):
		for l in ["yo_1", "heippalappu", "ilta_auki", "ilta_esitelty"]:
			tarina.aseta_lippu(l)
		tarina.aseta_lippu("prologi_iv")
	elif lopullinen:
		tarina.aseta_lippu("prologi_iv")


## Hommapäivät (#161 K5): päivä = eri r.day, sen viimeisin arvio; ok = vähintään 3 päivää, joista vähintään 2 hyvää (>= 3★).
## Häätö (1★) on päivä (K7).
static func hommat_ehto(reviews: Array) -> Dictionary:
	var paiva := {}
	for r in reviews:
		paiva[int(r.day)] = int(r.stars)
	var hyvat := 0
	for d in paiva:
		if paiva[d] >= 3:
			hyvat += 1
	return {"paivat": paiva.size(), "hyvat": hyvat, "ok": paiva.size() >= 3 and hyvat >= 2}


## Mopon avainten ehto (#160): luvut 1–3 tehty ("ok"), muuten "luvut". Luottamusta ei vaadita: pihahommat eivät portita
## tarinaa luvun 1 jälkeen. Tynnyrisauna lasketaan tehdyksi, kun valiaikainen.
func mopo_avaimet_ehto(firsts: Array, flag: Callable, valiaikainen := TYNNYRI_VALIAIKAINEN) -> String:
	for ch in CHAPTERS:
		if ch.id in ["luku2", "luku7"] and not luku_tehty(ch, firsts, flag):
			return "luvut"
	if not (valiaikainen or tarina.lippu("tynnyrisauna_tehty")):
		return "luvut"
	return "ok"


## Onko luku tehty: tarina-luku oman ehtonsa mukaan, muuten kaikki pakolliset vaiheet. Tulossa-luku ei ole koskaan tehty.
func luku_tehty(ch: Dictionary, firsts: Array, flag: Callable) -> bool:
	if ch.get("tulossa", false):
		return false
	if ch.get("story", false):
		return check(ch.done, firsts, flag)
	if ch.has("osat"):
		for osa: int in ch.osat:
			if not osa_tehty(ch, osa, firsts, flag):
				return false
		return true
	for st in ch.steps:
		if not st.get("optional", false) and not check(st.done, firsts, flag):
			return false
	return true


## Luvun osa (luvun "osat", vaiheen "osa", oletus 1) on tehty, kun sen pakolliset vaiheet on tehty tai niistä "riittaa" kpl.
func osa_tehty(ch: Dictionary, osa: int, firsts: Array, flag: Callable) -> bool:
	var m := _osan_maara(ch, osa, firsts, flag)
	return m[0] >= m[1]


## Osan tehdyt pakolliset vaiheet ja montako niistä tarvitaan: [tehty, riittaa].
func _osan_maara(ch: Dictionary, osa: int, firsts: Array, flag: Callable) -> Array[int]:
	var vaiheet: Array = ch.steps.filter(func(st: Dictionary) -> bool: return int(st.get("osa", 1)) == osa and not st.get("optional", false))
	var tehty := vaiheet.filter(func(st: Dictionary) -> bool: return check(st.done, firsts, flag)).size()
	return [tehty, int(ch.get("osat", {}).get(osa, {}).get("riittaa", vaiheet.size()))]


## Vaiheen osa on auki, kun aiemmat osat on tehty.
func _osa_auki(ch: Dictionary, st: Dictionary, firsts: Array, flag: Callable) -> bool:
	for osa: int in ch.get("osat", {}):
		if osa < int(st.get("osa", 1)) and not osa_tehty(ch, osa, firsts, flag):
			return false
	return true


## Päätarinan tila yhtenä merkkijonona (santtu_muistutus.gd): tehtyjen vaiheiden määrä ja avointen vaiheiden luvut.
## Muuttuu, kun tarina etenee. Muuttorahan luku on lompakko, joka elää koko ajan, joten sitä ei lasketa.
func edistys(firsts: Array, flag: Callable, progress: Callable) -> String:
	var n := 0
	for ch in CHAPTERS:
		if not ch.get("parallel", false):
			n += ch.get("steps", []).filter(func(st: Dictionary) -> bool: return check(st.done, firsts, flag)).size()
	var osat := PackedStringArray([str(n)])
	for a in open_steps(firsts, flag):
		if a[1].has("progress") and a[1].progress != "muuttoraha" and not a[0].get("parallel", false):
			osat.append(progress.call(a[1].progress))
	return "|".join(osat)


## Luvun nykyisen osan huomio päiväkirjaan: miksi ja montako riittää ("" = luvussa ei ole osia tai se on tehty).
func _osan_huomio(ch: Dictionary, firsts: Array, flag: Callable) -> String:
	for osa: int in ch.get("osat", {}):
		if not osa_tehty(ch, osa, firsts, flag):
			var o: Dictionary = ch.osat[osa]
			return o.get("huomio", "") + (" (%d / %d)." % _osan_maara(ch, osa, firsts, flag) if o.has("riittaa") else "")
	return ""


## Ohitettu: peli on jo luvun näytöksen jälkeen, eikä lukua tehty eikä se jatku. Ei tallennettu merkintä.
func ohitettu(ch: Dictionary, firsts: Array, flag: Callable) -> bool:
	return int(ch.get("naytos", 1)) < tarina.naytos and not luku_tehty(ch, firsts, flag) and not jatkuu(ch, firsts, flag)


## Jatkuu myöhemmän näytöksen rinnalla (V-242, #166): avaimet varastettiin, kun luku oli jo aloitettu (ensimmäisen
## vaiheen vihje kuultu; luku 3: main.gd _tynnyri_auki). Ei ohitettu, mutta ei pääpolkua eikä estä seuraavia lukuja.
func jatkuu(ch: Dictionary, firsts: Array, flag: Callable) -> bool:
	return ch.get("varkaus_jatkuu", false) and tarina.lippu("mopo_varastettu") and heard.has(ch.steps[0].id) \
		and int(ch.get("naytos", 1)) < tarina.naytos and not luku_tehty(ch, firsts, flag)


## Rinnakkainen luku (parallel) näkyy päiväkirjassa: oma ehto (open) ja näytös.
func rinnakkain_auki(ch: Dictionary, firsts: Array, flag: Callable) -> bool:
	return int(ch.get("naytos", 1)) <= tarina.naytos and check(ch.open, firsts, flag)


## Tarinan nykyinen avoin vaihe: [luku, vaihe] tai [] (story-luku: ei vaihevihjeitä).
func active_step(firsts: Array, flag: Callable) -> Array:
	for ch in CHAPTERS:
		if int(ch.get("naytos", 1)) > tarina.naytos:
			return []  # mopo lukossa (#160): myöhemmän näytöksen vihjeitä ei anneta
		if ch.get("parallel", false) or ch.get("tulossa", false) or ohitettu(ch, firsts, flag) or jatkuu(ch, firsts, flag):
			continue  # jatkuva luku (V-242): vaiheet avautuvat omilla ehdoillaan, pääpolku on seuraavassa luvussa
		if check(ch.get("done", ""), firsts, flag) and ch.get("story", false):
			continue
		if ch.get("story", false):
			return []
		if ch.has("osat") and luku_tehty(ch, firsts, flag):
			continue  # osasta riitti osa vaiheista
		for st in ch.steps:
			if not st.get("ei_esta", false) and not check(st.done, firsts, flag):
				return [ch, st]
		for st in ch.steps:  # estävät tehty: luku jatkuu pakollisesta ei_esta-vaiheesta (hommat), ei seuraavaan lukuun
			if not st.get("optional", false) and not check(st.done, firsts, flag) and _osa_auki(ch, st, firsts, flag):
				return [ch, st]
	return []


## Avoimet vaiheet: pääpolun vaihe ja avatun rinnakkaisen luvun ensimmäinen tekemätön pakollinen vaihe.
## Aktiivisen luvun tekemättömät ei_esta-vaiheet (#161), jotka ovat ennen aktiivista estävää vaihetta, tulevat
## vaihejärjestyksessä ennen sitä (hommavihje ennen saunavihjettä).
func open_steps(firsts: Array, flag: Callable) -> Array:
	var out: Array = []
	var a := active_step(firsts, flag)
	if not a.is_empty():
		var esta: bool = not a[1].get("ei_esta", false)
		for st in a[0].steps:
			if esta and st.id == a[1].id:
				break
			if st.get("ei_esta", false) and not check(st.done, firsts, flag) and _osa_auki(a[0], st, firsts, flag):
				out.append([a[0], st])
		if esta:
			out.append(a)
	for ch in CHAPTERS:
		if not ch.get("parallel", false) or not rinnakkain_auki(ch, firsts, flag):
			continue
		for st in ch.steps:
			if st.get("optional", false) or check(st.done, firsts, flag):
				continue
			out.append([ch, st])
			break
	return out


## Vinkkinapin lisäohjeet: mistä ja millä näppäimillä vaihe hoituu (kun vaiheen teksti ei sitä kerro).
const NEUVOT := {
	"esittely": "Jututa Santtua pihalla.",
	"hommat": "Päivän lista on lapussa. Kun se on tehty, nuku yö.",
	"sauna": "Jututa Santtua ja korjaa savusaunan kiuas, lauteet, terva ja luukku.",
	"loylyt": "Halot haetaan pinosta. Anna savujen tuulettua ennen löylyä.",
	"m_niitto": "Peruuta traktorilla niittokoneen eteen konevajan suulla, [Q] kytkee ja [E] laskee koneen töihin.",
	"m_karhous": "Kytke karhotin ([Q]), aja niitetylle saralle ja laske se ([E]).",
	"m_paalaus": "Kytke paalain ([Q]) ja aja karhoja pitkin ([E] laskee). Sateella ei paalata.",
	"m_latoon": "Nosta paali piikkiin ja vie latoon ([E]).",
	"m_paalikauppa": "Kysy isännältä, tarviiko naapuri paaleja. Ota paali ladosta piikillä Raijalle.",
	# Näytökset II ja III: missä ja milloin. Tavoite ei ole koko ajan ruudulla, joten vinkin pitää riittää yksinään.
	"siitari": "Auki klo 11–02, merkki on kartassa ([M]).",
	"lava": "Tanssit klo 20–01, Pahalahdentien päässä.",
	"kiihdytys": "Tutkan Z on Zabuki.",
	"v_tyokkari": "Työkkäri on Siitarin lähellä.",
	"v_helena": "Klo 18–21.",
	"v_talbot": "Vaalantietä itään, auto-osaston piha. Puhu Masalle.",
	"v_turnajaiset": "Vaalan torilla klo 12–22.",
	"h_laituri": "Vaalan asema klo 18–21. Kylmät saa K-Marketista.",
	"h_duetto": "Klo 18–23.",
	"h_valssi": "Hae Helena Siitarista klo 18–23, lava aukeaa klo 20.",
	"h_paapeli": "Hae Helena Siitarista klo 18–23.",
	"h_lupaus": "Siitari klo 18–23.",
	"k7_toimeentulo": "Päivävuoro alkaa klo 7–11, kojupäivä klo 9–16. Tehtaan portti on Kajaanin kartassa ([M]).",
	"k7_asunto": "Kysy Helenalta, katso Valjuksen ilmoitustaulu tai tee pomon keikat loppuun.",
}

const PUHUJAT := {"santtu": "Santtua", "siitari": "Siitarin väkeä", "nuoret": "mopopoikia Zabukin pihalla"}


## Milloin vaiheen voi tehdä (minuutteja keskiyöstä; loppu ennen alkua = yli puolenyön). Puuttuu = milloin vain. Ajat ovat
## paikkojen omat: main.gd OPEN_HOURS, rikos/helena.gd AUKI ja SIITARI_AUKI, turnajaiset.gd, paperitehdas.gd, koju.gd.
## Työkkärin jonossa saa seistä aina, mutta sitä tarjotaan virka-aikaan. "puhu:<puhuja>" = kuulematon vihje.
const AUKI := {
	"siitari": Vector2(660, 120), "puhu:siitari": Vector2(660, 120), "lava": Vector2(1200, 60),
	"v_tyokkari": Vector2(480, 960), "v_helena": Vector2(1080, 1260), "v_turnajaiset": Vector2(720, 1320),
	"h_laituri": Vector2(1080, 1260), "h_duetto": Vector2(1080, 1380), "h_valssi": Vector2(1080, 1380),
	"h_paapeli": Vector2(1080, 1380), "h_lupaus": Vector2(1080, 1380),
	"k7_toimeentulo": Vector2(420, 960), "k7_asunto": Vector2(1080, 1380),
}
const ILMAN_KELLOA := ["k7_asunto"]  # Helena illalla, mutta ilmoitustaulu milloin vain: kelloa ei kirjoiteta tavoitteeseen
const MATKA_MIN := 60.0  # tavoite vaihtuu näin paljon ennen aukeamista: mökiltä Vaalaan ajaa noin pelitunnin
const LOPPU_MIN := 30.0  # eikä sitä enää tarjota näin vähän ennen sulkemista


## Kenelle pitää ensin puhua: vaiheen kuulemattoman vihjeen kertoja (TAVOITE_PUHU) tai "".
func _puhuja(st: Dictionary) -> String:
	var h: String = st.get("hint", "")
	return h.get_slice("|", 0) if "|" in h and not heard.has(st.id) and TAVOITE_PUHU.has(h.get_slice("|", 0)) else ""


func _avain(st: Dictionary) -> String:
	var p := _puhuja(st)
	return st.id if p == "" else "puhu:" + p


## Pääpolun avoimet pakolliset vaiheet järjestyksessä.
func _paavaiheet(firsts: Array, flag: Callable, ohita: Array = []) -> Array:
	return open_steps(firsts, flag).filter(func(a: Array) -> bool:
		return not a[0].get("parallel", false) and not a[1].get("optional", false) and not a[1].id in ohita
		).map(func(a: Array) -> Dictionary: return a[1])


## Monesta avoimesta vaiheesta se, jonka voi tehdä nyt (docs/tarinan-ohjaus.md): ensin lyhimmän aikaa auki oleva, sitten
## ne, jotka voi tehdä milloin vain, ja jos mikään ei ole auki, seuraavaksi aukeava. Luvun estävä vaihe on vasta muiden
## jälkeen. Tasatilanteessa luettelon järjestys. klo < 0 = kelloa ei katsota.
func _valitse(vaiheet: Array, klo: float) -> Dictionary:
	if vaiheet.is_empty():
		return {}
	var paras: Dictionary = vaiheet[0]
	var pienin := INF
	for st: Dictionary in vaiheet:
		var arvo := 1440.0
		var a: Vector2 = AUKI.get(_avain(st), Vector2.ZERO)
		if klo >= 0.0 and a != Vector2.ZERO:
			var kesto := fposmod(a.y - a.x, 1440.0)
			arvo = kesto if fposmod(klo - a.x + MATKA_MIN, 1440.0) < kesto + MATKA_MIN - LOPPU_MIN \
				else 10000.0 + fposmod(a.x - klo, 1440.0)
		if klo >= 0.0 and not st.get("ei_esta", false):
			arvo += 5000.0
		if arvo < pienin:
			pienin = arvo
			paras = st
	return paras


## Vinkkinappi: mitä tehdä seuraavaksi, että päätarina etenee. Pääpolun avoin pakollinen vaihe, jonka voi tehdä nyt.
## Vihjettä ei merkitä kuulluksi. ohita = vaiheet, joita ei nyt voi tehdä (päivän hommat jo tehty). klo = main.gd clock_min.
func seuraava_vinkki(firsts: Array, flag: Callable, ohita: Array = [], klo := -1.0) -> String:
	var st := _valitse(_paavaiheet(firsts, flag, ohita), klo)
	if not st.is_empty():
		var h: String = st.get("hint", "")
		var lisa := ""  # osasta riittää osa vaiheista: muutkin käyvät
		for ch in CHAPTERS:
			if ch.has("osat") and st in ch.steps:
				lisa = " " + ch.osat.get(int(st.get("osa", 1)), {}).get("vinkki", "")
		if "|" in h and not heard.has(st.id):
			return ("Käy jututtamassa %s." % PUHUJAT.get(h.get_slice("|", 0), h.get_slice("|", 0)) + lisa).strip_edges()
		return (st.text + " " + NEUVOT.get(st.id, "") + lisa).strip_edges()
	if not ohita.is_empty() and not active_step(firsts, flag).is_empty():
		return "Tämän päivän hommat on tehty. Nuku yö, aamulla jatketaan."
	if tarina.naytos == 1 and mopo_avaimet_ehto(firsts, flag) == "ok":
		return "Jututa Santtua: mopon avaimet odottaa."
	return "Päätarinassa ei ole nyt mitään tekemättä."


## Ruudun tavoiterivi (main.gd _update_hud): tarinan seuraava askel lyhyesti, aina yksi. Jokaisella pääpolun pakollisella
## vaiheella on teksti (testi tarina_ruutu). Kuulematon vihje = mene puhumaan (TAVOITE_PUHU).
const TAVOITE := {
	"santtu": "Puhu Santulle", "esittely": "Puhu Santulle", "halko": "Kanna halot nuotiolle", "kahvi": "Keitä iltakahvit ja vie Santulle",
	"kalja": "Istu vieraan kannolle kalja kädessä", "yo": "Nuku yö tuvassa", "hommat": "Tee Santun pihahommat",
	"sauna": "Korjaa savusauna", "loylyt": "Lämmitä savusauna ja mene löylyihin",
	"m_kaisua": "Käy Kaisuan isännän puheilla", "m_niitto": "Niitä Kaisuan heinäpelto", "m_karhous": "Karhota heinä Kaisualla",
	"m_paalaus": "Paalaa heinä Kaisualla", "m_latoon": "Vie paalit Kaisuan latoon", "m_paalikauppa": "Vie Raijalle paali lehmille",
	"t_alku": "Puhu Santulle", "t_terva": "Polta 20 l tervaa tervahaudalla", "t_laudat": "Sahaa 12 lautaa mökin sahapukilla",
	"t_vanteet": "Hae tynnyrinvanteet Kaisualta", "t_kuljetus": "Pyydä Kaisuan isännältä kuljetus laavulle",
	"t_korjaus": "Korjaa tynnyrisauna laavulla", "t_loylyt": "Tynnyrisaunan ensilöylyt Santun kanssa",
	"siitari": "Aja mopolla Siitariin Vaalaan", "lava": "Mene tansseihin Oulujärven lavalle",
	"kiihdytys": "Voita mopopojat Zabukin kiihdytyksessä", "v_tyokkari": "Mene Vaalan työkkärin jonoon",
	"v_helena": "Käy Vaalan aseman laiturilla", "v_talbot": "Korjaa ja maalaa amisten Talbot", "v_turnajaiset": "Haasta sankkopääritari turnajaisiin",
	"h_laituri": "Tapaa Helena Vaalan aseman laiturilla", "h_duetto": "Laula Helenan kanssa Siitarissa",
	"h_valssi": "Vie Helena lavalle valssille", "h_paapeli": "Vie Helena mopolla Paapeliin", "h_lupaus": "Puhu Helenalle ennen lähtöä",
	"k_avain": "Hanki oma kämppä Vaalasta", "k_muutto": "Muuta omaan kämppään", "k_kajaani": "Vastaa kämpän puhelimeen",
	"k7_toimeentulo": "Hanki toimeentulo Kajaanista", "k7_asunto": "Etsi asunto Kajaanista",
	"m8_raha": "Kerää 200 mk muuttorahaa", "m8_muutto": "Muuta Kajaanin kämppään", "m8_aamu": "Herää uuteen kotiin",
}
const TAVOITE_PUHU := {"santtu": "Puhu Santulle", "siitari": "Puhu Siitarin väelle", "nuoret": "Puhu mopopojille Zabukin pihalla"}


## Mitä tavoiterivi ja tavoitteen merkki (tavoite_paikka.gd) tarkoittavat: vaiheen id, "puhu:<puhuja>", "hommat" (päivän
## lista kesken), "yo", "avaimet" tai "" (ei avointa askelta). lista = päivän hommalista luvussa 1 [käynnissä, tehty, kaikki].
func tavoite_vaihe(firsts: Array, flag: Callable, lista: Array = [false, 0, 0], klo := -1.0) -> String:
	var avoimet := _paavaiheet(firsts, flag)
	var hommat: bool = avoimet.any(func(st: Dictionary) -> bool: return st.id == "hommat")
	if hommat and lista[0] and int(lista[1]) < int(lista[2]):
		return "hommat"
	var st := _valitse(avoimet.filter(func(v: Dictionary) -> bool: return v.id != "hommat"), klo)
	if not st.is_empty():
		return _avain(st)
	if hommat:
		return "yo"  # päivän lista on tehty (tai lappu tulee vasta aamulla)
	return "avaimet" if tarina.naytos == 1 and mopo_avaimet_ehto(firsts, flag) == "ok" else ""


## Tavoiterivin teksti. Kun paikka on kiinni, perässä on aukeamisaika: "Käy aseman laiturilla (klo 18)".
func tavoite(firsts: Array, flag: Callable, lista: Array = [false, 0, 0], klo := -1.0) -> String:
	var v := tavoite_vaihe(firsts, flag, lista, klo)
	match v:
		"":
			return ""
		"hommat":
			return "Santun pihahommat %d / %d" % [lista[1], lista[2]]
		"avaimet":
			return "Kysy Santulta mopon avaimia"
	var t: String = TAVOITE_PUHU[v.trim_prefix("puhu:")] if v.begins_with("puhu:") else TAVOITE.get(v, "")
	var a: Vector2 = AUKI.get(v, Vector2.ZERO)
	if klo >= 0.0 and a != Vector2.ZERO and not v in ILMAN_KELLOA and fposmod(klo - a.x, 1440.0) >= fposmod(a.y - a.x, 1440.0):
		t += " (klo %d)" % int(a.x / 60.0)
	return t


## Vihjeen kuuleminen keskustelussa: palauttaa repliikin, jos puhujalla on avoimen vaiheen vihje.
## Ensin kuulematon vihje (luku 1: hommavihjeen jälkeen saunavihje, V-231), muuten ensimmäinen toistona. ohita = vaiheet,
## joiden vihje ei nyt sovi (päivän hommat jo tehty).
func hint_for(who: String, firsts: Array, flag: Callable, ohita: Array = []) -> String:
	var toisto := ""
	for a in open_steps(firsts, flag):
		if a[1].id in ohita:
			continue
		var h: String = a[1].get("hint", "")
		if h.get_slice("|", 0) != who or not "|" in h:
			continue
		if heard.has(a[1].id):
			if toisto == "":
				toisto = h.get_slice("|", 1)
			continue
		heard[a[1].id] = true
		return h.get_slice("|", 1)
	return toisto


## Onko puhujalla kertomaton tarinavihje (hint_for ilman kuulluksi merkitsemistä).
func has_unheard_hint(who: String, firsts: Array, flag: Callable) -> bool:
	for a in open_steps(firsts, flag):
		var h: String = a[1].get("hint", "")
		if "|" in h and h.get_slice("|", 0) == who and not heard.has(a[1].id):
			return true
	return false


## Uudet tiedoksi tulleet sivutehtävät (niiden idea näytetään). Ensimmäinen kutsu uuden pelin tai latauksen jälkeen
## kirjaa jo täyttyneet hiljaa.
func newly_known(firsts: Array, flag: Callable, day: int) -> Array:
	var out: Array = []
	for q in SIDE:
		if known.has(q.id) or not check(q.known, firsts, flag):
			continue
		known[q.id] = day
		if primed:
			out.append(q)
	primed = true
	return out


## Valmistumispäivät kirjataan heti (main.gd _quest_ideas puolen sekunnin välein), ei vasta päiväkirjaa avattaessa.
## Palauttaa palauteäänen nimen: "luku" (luku tuli täyteen), "tehtava" (näkyvän luvun vaihe tai sivutehtävä) tai "".
## Uuden pelin ja latauksen jälkeinen ensimmäinen kutsu on hiljaa (primed).
func update_done(firsts: Array, flag: Callable, day: int, story_rows: Array = []) -> String:
	sync(firsts, flag)
	var aani := ""
	var auki := true  # tarina on edennyt tähän lukuun asti (kuten build: prev_done)
	for r in story_rows:
		if r[1] and not done_day.has(story_key(r[0])):
			done_day[story_key(r[0])] = day
	for ch in CHAPTERS:
		var rinn: bool = ch.get("parallel", false)
		auki = auki and (rinn or int(ch.get("naytos", 1)) <= tarina.naytos)
		var nakyy := rinnakkain_auki(ch, firsts, flag) if rinn else auki
		for st in ch.get("steps", []):
			if not done_day.has(st.id) and check(st.done, firsts, flag):
				done_day[st.id] = day
				if nakyy and aani == "":
					aani = "tehtava"
		var tehty := luku_tehty(ch, firsts, flag)
		if tehty and not luvut.has(ch.id):
			luvut[ch.id] = true
			if nakyy:
				aani = "luku"
		if rinn:
			continue
		auki = auki and (tehty or ch.get("tulossa", false) or ohitettu(ch, firsts, flag) or jatkuu(ch, firsts, flag))
	for q in SIDE:
		if not done_day.has(q.id) and known.has(q.id) and check(q.done, firsts, flag):
			done_day[q.id] = day
			if aani == "":
				aani = "tehtava"
	return aani if primed else ""


## Luvun 1 rivien avain valmistumispäivälle: teksti ilman lukuja (edistymisluvut vaihtuvat).
static func story_key(text: String) -> String:
	var out := ""
	for c in text:
		if not c.is_valid_int():
			out += c
	return "luku1:" + out.strip_edges()


## Luvun näkyvät vaiheet riveinä [teksti, tehty, päivä] (build); kirjaa samalla automaattivihjeet kuulluiksi.
func _vaiherivit(ch: Dictionary, ohi: bool, firsts: Array, flag: Callable, progress: Callable, day: int) -> Array:
	var rows: Array = []
	var open := true
	for st in ch.steps:
		if st.get("uusi", false) and check("flag:arki_vanha", firsts, flag):
			continue  # vanha tallennus (#161): luvun 1 uudet vaiheet eivät näy
		var d := check(st.done, firsts, flag)
		if d and not done_day.has(st.id):
			done_day[st.id] = day
		var h: String = st.get("hint", "")
		# Lipulla vihjattu vaihe (luvun 5 legendat) näkyy heti kuultuna, vaikka aiempi vaihe olisi kesken.
		var by_flag := h.begins_with("flag:")
		if by_flag and not check(h, firsts, flag):
			continue  # ei näy ennen lippua, ei edes tehtynä (#161 K3)
		if not d and not ohi and ((open and h == "auto") or by_flag) and _osa_auki(ch, st, firsts, flag):
			heard[st.id] = true
		var rinn: bool = st.get("rinnakkain", false)  # Kaisua: tilan vinkki näkyy kuultuna heti
		if d or ((open or by_flag or rinn) and heard.has(st.id)):
			var t: String = st.text
			if not d and st.has("progress"):
				t += "  (%s)" % progress.call(st.progress)
			rows.append([t, d, done_day.get(st.id, 0) if d else 0])
		if not d and not st.get("optional", false) and not st.get("ei_esta", false):
			open = false
	return rows


## Päiväkirjan sisältö. story_rows = story-luvun rivit [teksti, tehty] (main.gd antaa tyhjän: story.gd on poistettu), progress = Callable(avain) -> String, day = nykyinen päivä.
func build(firsts: Array, flag: Callable, story_rows: Array, progress: Callable, day: int) -> Dictionary:
	sync(firsts, flag)
	var chapters: Array = []
	var prev_done := true
	var kesken_id := ""
	var kesken := ""  # tarinarivin luku: ensimmäinen näkyvä, jota ei ole tehty, ohitettu eikä merkitty tulossa
	for ch in CHAPTERS:
		if not prev_done or ch.get("parallel", false):
			continue
		if int(ch.get("naytos", 1)) > tarina.naytos:
			# Mopo lukossa (#160): luku näkyy otsikkona ja lukkorivinä, myöhempiä ei.
			chapters.append({"title": ch.title, "rows": [[MOPO_LUKKO_RIVI, false, 0]], "done": false})
			kesken_id = ch.id if kesken_id == "" else kesken_id
			prev_done = false
			break
		var rows: Array = []
		var ch_done := luku_tehty(ch, firsts, flag)
		var ohi := ohitettu(ch, firsts, flag)
		var jat := jatkuu(ch, firsts, flag)  # V-242: kesken varastetuilla avaimilla jäänyt luku näkyy, ei estä seuraavaa
		var tulossa: bool = ch.get("tulossa", false)
		if tulossa:
			if not ohi:
				rows.append(["Tästä lisää myöhemmin.", false, 0])
		elif ch.get("story", false):
			for r in story_rows:
				if r[1] and not done_day.has(story_key(r[0])):
					done_day[story_key(r[0])] = day
				rows.append([r[0], r[1], done_day.get(story_key(r[0]), 0) if r[1] else 0])
		else:
			rows = _vaiherivit(ch, ohi, firsts, flag, progress, day)
		var entry := {"title": ch.title + ("  (ohitettu)" if ohi else ""), "rows": rows, "done": ch_done}
		if not ohi and not rows.is_empty():
			entry["huomio"] = _osan_huomio(ch, firsts, flag)
		if ch.has("ilme"):
			entry["ilme"] = int(progress.call(ch.ilme))
		chapters.append(entry)
		if kesken == "" and not ch_done and not ohi and not tulossa and not jat:
			kesken = ch.title
			kesken_id = ch.id
		prev_done = ch_done or ohi or tulossa or jat
	for ch in CHAPTERS:  # rinnakkaiset luvut pääpolun jälkeen
		if ch.get("parallel", false) and rinnakkain_auki(ch, firsts, flag):
			chapters.append({"title": ch.title, "rows": _vaiherivit(ch, false, firsts, flag, progress, day), "done": luku_tehty(ch, firsts, flag)})
	var more := prev_done  # kaikki luvut tehty: tarina jatkuu myöhemmin
	var side: Array = []
	for q in SIDE:
		if not known.has(q.id) and check(q.known, firsts, flag):
			known[q.id] = day
		if not known.has(q.id):
			continue
		var d := check(q.done, firsts, flag)
		if d and not done_day.has(q.id):
			done_day[q.id] = day
		var p: String = progress.call(q.progress) if q.has("progress") else ""
		side.append({"id": q.id, "title": q.title, "text": q.text, "done": d, "progress": p, "day": known[q.id],
			"done_day": done_day.get(q.id, 0) if d else 0})
	var rivi := [tarina.naytos_nimi()]
	if kesken != "":
		rivi.append(kesken)
	rivi.append(Luottamus.rivi(tarina.arvo("luottamus")))  # sävy sanoin, ei lukua (#158)
	return {"chapters": chapters, "more": more, "side": side, "kesken": kesken, "kesken_id": kesken_id, "tarina_rivi": " · ".join(PackedStringArray(rivi))}


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("tehtavat", "tiedossa", known)
	cfg.set_value("tehtavat", "kuultu", heard)
	cfg.set_value("tehtavat", "valmis", done_day)
	tarina.save_to(cfg)


func load_from(cfg: ConfigFile) -> void:
	known = cfg.get_value("tehtavat", "tiedossa", {})
	heard = cfg.get_value("tehtavat", "kuultu", {})
	done_day = cfg.get_value("tehtavat", "valmis", {})
	luvut = {}
	primed = false
	tarina.load_from(cfg)  # vanha tallennus: oletukset, näytös johdetaan sync:ssä (main.gd _load_game)
