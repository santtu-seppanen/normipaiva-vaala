extends Node
## Äänten soitto, autoload "Sfx". Äänitteet ja lisenssit: assets/sounds/LICENSE.md ja LICENSE_efektit.md. Mikä ääni
## kuuluu mihinkin: docs/aanet.md. Moottorit: moottori.gd, taustat: taustaaanet.gd, askeleet: alusta.gd.



var _streams := {}
const DIR := "res://assets/sounds/"
## Äänitteet: avain -> [tiedostot], silmukka?
const FILES := {
	"engine": [["car_engine.wav"], true],
	"bike_clunk": [["bike_clunk_0.ogg", "bike_clunk_1.ogg", "bike_clunk_2.ogg", "bike_clunk_3.ogg", "bike_clunk_4.ogg",
		"bike_clunk_5.ogg"], false],  # saman pyörän kolahdukset töyssyissä
	"breath": [["breath_0.ogg", "breath_1.ogg", "breath_2.ogg", "breath_3.ogg", "breath_4.ogg"], false],  # raskas hengitys
	"pant": [["pant_0.ogg", "pant_1.ogg", "pant_2.ogg"], false],  # nopea puuskutus
	"water": [["water.ogg"], true],
	"bell": [["bike_bell.ogg"], false],
	"dog": [["dog.wav"], false],
	"glass": [["glass_1.wav", "glass_2.ogg", "glass_3.ogg"], false],
	"punch": [["punch_0.ogg", "punch_1.ogg", "punch_2.ogg", "punch_3.ogg", "punch_4.ogg"], false],
	"punch_heavy": [["punch_heavy_0.ogg", "punch_heavy_1.ogg", "punch_heavy_2.ogg", "punch_heavy_3.ogg", "punch_heavy_4.ogg"], false],
	"step_grass": [["step_grass_0.ogg", "step_grass_1.ogg", "step_grass_2.ogg", "step_grass_3.ogg", "step_grass_4.ogg"], false],
	"step_hard": [["step_hard_0.ogg", "step_hard_1.ogg", "step_hard_2.ogg", "step_hard_3.ogg", "step_hard_4.ogg"], false],
	"step_wood": [["step_wood_0.ogg", "step_wood_1.ogg", "step_wood_2.ogg", "step_wood_3.ogg", "step_wood_4.ogg"], false],
	"coin": [["coins_1.ogg", "coins_2.ogg"], false],
	"door": [["door_open.ogg"], false],
	"door_close": [["door_close.ogg"], false],
	"cloth": [["cloth.ogg"], false],
	"bike_fall": [["bike_fall.ogg"], false],
	"alert": [["alert.ogg", "alert_2.ogg"], false],
	"register": [["register_1.ogg", "register_2.ogg"], false],
	"whoosh": [["swish_1.wav", "swish_3.wav", "swish_5.wav", "swish_8.wav", "swish_10.wav", "swish_12.wav"], false],
	"wind": [["wind.ogg"], true],
	"horn": [["horn.wav"], false],
	"pedal_squeak": [["pedal_squeak_0.ogg", "pedal_squeak_1.ogg", "pedal_squeak_2.ogg"], false],
	"pedal_creak": [["pedal_creak_0.ogg", "pedal_creak_1.ogg"], false],
	# Puukappale kolahtaa puuhun (halot, laudat, kannot, luukku): äänitetty puu, ei soiva kilahdus.
	"kivi": [["kivi.ogg"], false],  # kivi kolahtaa kiveen
	"puu": [["vasara_0.ogg", "vasara_1.ogg", "vasara_2.ogg", "vasara_3.ogg"], false],
	"body_fall": [["body_fall.ogg"], false],
	"grunt": [["grunt_0.wav", "grunt_1.wav", "grunt_2.wav"], false],
	"groan": [["groan_0.wav", "groan_1.wav"], false],
	"saw": [["saw_0.wav", "saw_1.wav", "saw_2.wav", "saw_3.wav", "saw_4.wav", "saw_5.wav", "saw_6.wav", "saw_7.wav"], false],
	"axe": [["axe_0.wav", "axe_1.wav", "axe_2.wav", "axe_3.wav", "axe_4.wav", "axe_5.wav"], false],
	"fart": [["fart_0.wav", "fart_1.wav", "fart_2.wav"], false],
	# Kaisuan työkoneet (syntetisoitu, tools/aanet/rakenna_tyokoneet.py): silmukat moottorin äänen päälle.
	"kone_niitto": [["kone_niitto.ogg"], true],
	"kone_karho": [["kone_karho.ogg"], true],
	"kone_maa": [["kone_maa.ogg"], true],
	"kone_kylvo": [["kone_kylvo.ogg"], true],
	"kone_puinti": [["kone_puinti.ogg"], true],
	"lintu_telkka": [["lintu_telkka.ogg"], false],  # syntetisoitu (tools/aanet/rakenna_linnut.py)
	# --- Äänitetyt efektit (tools/aanet/rakenna_efektit.py) ---
	# Moottorien kerrokset: soitetaan moottori.gd:n kautta.
	"auto_tyhja": [["auto_tyhja.ogg"], true],
	"auto_ajo": [["auto_ajo.ogg"], true],
	"auto_veto": [["auto_veto.ogg"], true],
	"mopo_tyhja": [["mopo_tyhja.ogg"], true],
	"mopo_ajo": [["mopo_ajo.ogg"], true],
	"mopo_veto": [["mopo_veto.ogg"], true],
	"muskelivene_tyhja": [["muskelivene_tyhja.ogg"], true],
	"muskelivene_ajo": [["muskelivene_ajo.ogg"], true],
	"bussi_tyhja": [["bussi_tyhja.ogg"], true],
	# Koneet: yksi silmukka, kierrokset sävelkorkeudella.
	"traktori": [["traktori.ogg"], true],
	"puimuri": [["puimuri.ogg"], true],
	"paalain": [["paalain.ogg"], true],
	"peramoottori": [["peramoottori.ogg"], true],
	"juna": [["juna.ogg"], true],
	"juna_sisalla": [["juna_sisalla.ogg"], true],
	"leikkuri": [["leikkuri.ogg"], true],
	"leikkuri_kuorma": [["leikkuri_kuorma.ogg"], true],
	"pumppu": [["pumppu.ogg"], true],
	"jaakone": [["jaakone.ogg"], true],
	"projektori": [["projektori.ogg"], true],
	# Askeleet alustan mukaan (alusta.gd).
	"askel_sora": [["askel_sora_0.ogg", "askel_sora_1.ogg", "askel_sora_2.ogg", "askel_sora_3.ogg", "askel_sora_4.ogg", "askel_sora_5.ogg", "askel_sora_6.ogg", "askel_sora_7.ogg", "askel_sora_8.ogg", "askel_sora_9.ogg"], false],
	"askel_laatta": [["askel_laatta_0.ogg", "askel_laatta_1.ogg", "askel_laatta_2.ogg", "askel_laatta_3.ogg", "askel_laatta_4.ogg", "askel_laatta_5.ogg", "askel_laatta_6.ogg", "askel_laatta_7.ogg"], false],
	"askel_laituri": [["askel_laituri_0.ogg", "askel_laituri_1.ogg", "askel_laituri_2.ogg", "askel_laituri_3.ogg", "askel_laituri_4.ogg", "askel_laituri_5.ogg", "askel_laituri_6.ogg", "askel_laituri_7.ogg"], false],
	"askel_metsa": [["askel_metsa_0.ogg", "askel_metsa_1.ogg", "askel_metsa_2.ogg", "askel_metsa_3.ogg", "askel_metsa_4.ogg", "askel_metsa_5.ogg", "askel_metsa_6.ogg", "askel_metsa_7.ogg"], false],
	"askel_nurmi": [["askel_nurmi_0.ogg", "askel_nurmi_1.ogg", "askel_nurmi_2.ogg", "askel_nurmi_3.ogg", "askel_nurmi_4.ogg", "askel_nurmi_5.ogg", "askel_nurmi_6.ogg", "askel_nurmi_7.ogg"], false],
	"askel_puu": [["askel_puu_0.ogg", "askel_puu_1.ogg", "askel_puu_2.ogg", "askel_puu_3.ogg", "askel_puu_4.ogg", "askel_puu_5.ogg", "askel_puu_6.ogg", "askel_puu_7.ogg"], false],
	"askel_vesi": [["askel_vesi_0.ogg", "askel_vesi_1.ogg", "askel_vesi_2.ogg", "askel_vesi_3.ogg", "askel_vesi_4.ogg", "askel_vesi_5.ogg", "askel_vesi_6.ogg", "askel_vesi_7.ogg"], false],
	# Taustat (taustaaanet.gd) ja paikalliset jatkuvat äänet.
	"tausta_kesailta_1": [["tausta_kesailta_1.ogg"], true],
	"tausta_kesailta_2": [["tausta_kesailta_2.ogg"], true],
	"tausta_metsa": [["tausta_metsa.ogg"], true],
	"tausta_ranta_1": [["tausta_ranta_1.ogg"], true],
	"tausta_ranta_2": [["tausta_ranta_2.ogg"], true],
	"tausta_ranta_vene": [["tausta_ranta_vene.ogg"], true],
	"tausta_koski": [["tausta_koski.ogg"], true],
	"tausta_yo_1": [["tausta_yo_1.ogg"], true],
	"tausta_yo_2": [["tausta_yo_2.ogg"], true],
	"tausta_kyla": [["tausta_kyla.ogg"], true],
	"tausta_kaupunki": [["tausta_kaupunki.ogg"], true],
	"tausta_kauppa": [["tausta_kauppa.ogg"], true],
	"tausta_baari": [["tausta_baari.ogg"], true],
	"tausta_kirjasto": [["tausta_kirjasto.ogg"], true],
	"sade": [["tausta_sade.ogg"], true],
	"jaakaappi": [["jaakaappi.ogg"], true],
	"puuhella": [["puuhella.ogg"], true],
	"nuotio": [["nuotio.ogg"], true],
	"ampiaiset": [["ampiaiset.ogg"], true],
	"hana_vesi": [["hana_vesi.ogg"], true],
	"suihku_hankaus": [["suihku_hankaus.ogg"], true],  # saippuoivat kädet (suihku_game.gd)
	"hevonen": [["hevonen.ogg"], true],
	# Kertaäänet.
	"auto_kaynnistys": [["auto_kaynnistys.ogg"], false],  # Ladan starttimoottori ja moottori käyntiin
	"auto_lahto": [["auto_lahto.ogg"], false],  # ovi kiinni, käynnistys ja lähtö (8 s)
	"muskelivene_kaynnistys": [["muskelivene_kaynnistys.ogg"], false],
	"autonovi": [["autonovi.ogg"], false],  # auton ovi kiinni
	"ukkonen": [["ukkonen.ogg"], false],  # kaukainen, 26 s
	"tolkki": [["tolkki_0.ogg", "tolkki_1.ogg", "tolkki_2.ogg", "tolkki_3.ogg"], false],  # tölkin avaus
	"korkki": [["korkki.ogg"], false],  # korkki poksahtaa
	"rasva_maisk": [["rasva_maisk_0.ogg", "rasva_maisk_1.ogg", "rasva_maisk_2.ogg"], false],  # Rasvanapin maistaminen, alle 0,4 s
	"rasva_maisk_pitka": [["rasva_maisk_pitka_0.ogg", "rasva_maisk_pitka_1.ogg"], false],  # sama pimeässä, alle 0,55 s
	"rasva_plop": [["rasva_plop_0.ogg", "rasva_plop_1.ogg", "rasva_plop_2.ogg"], false],  # sormi poksahtaa suusta
	# Naurut pimeästä (rasvanappi_game.gd NAURUT): [lyhyt tirskahdus, nauru], sama ääni kuin hahmon puheella
	"nauru_pekka": [["nauru_pekka_0.ogg", "nauru_pekka_1.ogg"], false],
	"nauru_arto": [["nauru_arto_0.ogg", "nauru_arto_1.ogg"], false],
	"nauru_sinikka": [["nauru_sinikka_0.ogg", "nauru_sinikka_1.ogg"], false],
	"nauru_raimo": [["nauru_raimo_0.ogg", "nauru_raimo_1.ogg"], false],
	"nauru_helena": [["nauru_helena_0.ogg", "nauru_helena_1.ogg"], false],
	"nauru_katja": [["nauru_katja_0.ogg", "nauru_katja_1.ogg"], false],
	"nauru_tero": [["nauru_tero_0.ogg", "nauru_tero_1.ogg"], false],
	"nauru_timo": [["nauru_timo_0.ogg", "nauru_timo_1.ogg"], false],
	"nauru_sari": [["nauru_sari_0.ogg", "nauru_sari_1.ogg"], false],
	"kaato": [["kaato.ogg"], false],  # pullosta lasiin
	"kilahdus": [["kilahdus_0.ogg", "kilahdus_1.ogg", "kilahdus_2.ogg", "kilahdus_3.ogg"], false],  # pullot kilahtavat
	"kulaus": [["kulaus_0.wav", "kulaus_1.wav", "kulaus_2.wav"], false],  # kalja kerralla alas (kippis.gd)
	"tulitikku": [["tulitikku_0.ogg", "tulitikku_1.ogg", "tulitikku_2.ogg"], false],  # raapaisu ja syttyminen
	"loyly": [["loyly.ogg"], false],  # vesi kiukaalle, 9 s
	"spray": [["spray_0.ogg", "spray_1.ogg", "spray_2.ogg"], false],  # maalipurkin suihkaus
	"paperi": [["paperi_0.ogg", "paperi_1.ogg", "paperi_2.ogg", "paperi_3.ogg"], false],  # sivun kääntö
	"paperi_taitto": [["paperi_taitto.ogg"], false],  # arkin taittelu
	"juna_torvi": [["juna_torvi_0.ogg", "juna_torvi_1.ogg"], false],
	"torvi": [["torvi.ogg"], false],  # auton torvi, lyhyet töräykset
	"torvi_ohi": [["torvi_ohi.ogg"], false],  # auto ohittaa torvi pohjassa
	"karhu": [["karhu.ogg"], false],
	"hirvi": [["hirvi_0.ogg", "hirvi_1.ogg"], false],
	"susi_ulvonta": [["susi_ulvonta_0.ogg", "susi_ulvonta_1.ogg", "susi_ulvonta_2.ogg"], false],  # kaukaa, 8-10 s
	"ampiainen": [["ampiainen.ogg"], false],  # yksi lähtee lentoon
	"koputus": [["koputus_0.ogg", "koputus_1.ogg"], false],  # oveen
	"molskahdus": [["molskahdus.ogg"], false],  # hyppy veteen
	"roiske": [["roiske.ogg"], false],  # roiskeita, 5 s
	"narina": [["narina.ogg"], false],  # vene hankaa laituria
	"hana_auki": [["hana_0.ogg"], false],
	"hana_kiinni": [["hana_1.ogg"], false],
	"vasara": [["vasara_0.ogg", "vasara_1.ogg", "vasara_2.ogg", "vasara_3.ogg"], false],  # puuhun
	"vasara_metalli": [["vasara_metalli_0.ogg", "vasara_metalli_1.ogg", "vasara_metalli_2.ogg", "vasara_metalli_3.ogg", "vasara_metalli_4.ogg", "vasara_metalli_5.ogg"], false],  # naulaan
	"halko": [["halko_0.ogg", "halko_1.ogg", "halko_2.ogg"], false],  # halko halkeaa
	"kela": [["kela_0.ogg", "kela_1.ogg"], false],  # onkikelan räikkä
	"airo": [["airo_0.ogg", "airo_1.ogg", "airo_2.ogg", "airo_3.ogg", "airo_4.ogg", "airo_5.ogg"], false],  # rauhallinen soutu
	"airo_kova": [["airo_kova_0.ogg", "airo_kova_1.ogg", "airo_kova_2.ogg", "airo_kova_3.ogg", "airo_kova_4.ogg"], false],  # kova soutu
	"aplodit": [["aplodit.ogg"], false],  # pieni porukka
	"aplodit_sali": [["aplodit_sali.ogg"], false],  # sali
	"yleiso": [["yleiso.ogg"], false],  # maali jalkapallokatsomossa
	"pingis": [["pingis_0.ogg", "pingis_1.ogg", "pingis_2.ogg", "pingis_3.ogg", "pingis_4.ogg", "pingis_5.ogg", "pingis_6.ogg", "pingis_7.ogg"], false],  # pallo mailaan ja pöytään
	# Golf (golf_game.gd): mallinnetut äänet, tools/aanet/rakenna_golf.py.
	"golf_lyonti": [["golf_lyonti_0.ogg", "golf_lyonti_1.ogg", "golf_lyonti_2.ogg", "golf_lyonti_3.ogg"], false],  # rautamaila ja turve
	"golf_ohut": [["golf_ohut_0.ogg", "golf_ohut_1.ogg"], false],  # huono osuma kilahtaa
	"golf_putti": [["golf_putti_0.ogg", "golf_putti_1.ogg", "golf_putti_2.ogg"], false],
	"golf_reika": [["golf_reika_0.ogg", "golf_reika_1.ogg"], false],  # pallo kahvipurkkiin
	"golf_nurmi": [["golf_nurmi_0.ogg", "golf_nurmi_1.ogg", "golf_nurmi_2.ogg"], false],  # pallo putoaa nurmelle
	"golf_viuhu": [["golf_viuhu_0.ogg", "golf_viuhu_1.ogg", "golf_viuhu_2.ogg"], false],
	"kirjoituskone": [["kirjoituskone_0.ogg", "kirjoituskone_1.ogg", "kirjoituskone_2.ogg", "kirjoituskone_3.ogg", "kirjoituskone_4.ogg", "kirjoituskone_5.ogg", "kirjoituskone_6.ogg", "kirjoituskone_7.ogg"], false],  # yksi lyönti
	"puhelin": [["puhelin.ogg"], false],  # metallikello, 4,4 s
	"linja_tuut": [["linja_tuut.ogg"], false],  # hälytysääni luurissa, 425 Hz, 1 s
	"oksa": [["oksa_0.ogg", "oksa_1.ogg", "oksa_2.ogg"], false],  # katkeaa
	"isku": [["isku_0.ogg", "isku_1.ogg", "isku_2.ogg", "isku_3.ogg"], false],  # nyrkki vartaloon
	"lintu_kuikka": [["lintu_kuikka.ogg"], false],  # kahden kuikan huuto
	"kaakkuri": [["kaakkuri_0.ogg", "kaakkuri_1.ogg", "kaakkuri_2.ogg"], false],
	"lintu_lokki": [["lintu_lokki.ogg"], false],  # yksi läheltä
	"lokit": [["lokit.ogg"], false],  # parvi rannalla
	"lintu_tiira": [["lintu_tiira_0.ogg", "lintu_tiira_1.ogg"], false],
	"lintu_saaksi": [["lintu_saaksi_0.ogg", "lintu_saaksi_1.ogg", "lintu_saaksi_2.ogg"], false],
	"korppi": [["korppi_0.ogg", "korppi_1.ogg", "korppi_2.ogg"], false],
	"kaki": [["kaki.ogg"], false],  # viisi kukuntaa
	"sorsa": [["sorsa.ogg"], false],
	"suihku": [["suihku.wav"], true],  # lennokin suihkumoottori (lennokki_game.gd), laskettu
	"rajahdys": [["rajahdys_0.wav", "rajahdys_1.wav", "rajahdys_2.wav"], false],  # kone maahan (lennokki_game.gd), laskettu
	"rajahdys_ilma": [["rajahdys_ilma_0.wav", "rajahdys_ilma_1.wav", "rajahdys_ilma_2.wav"], false],  # ammus ilmassa
	"haulikko": [["haulikko.ogg"], false],  # laukaus
	"haulikko_lataus": [["haulikko_lataus_0.ogg", "haulikko_lataus_1.ogg"], false],
	# Käyttöliittymä ja poiminta (soitetaan nappi()- ja viesti()-funktioilla): aitoja äänitteitä 90-luvun esineistä.
	"liike": [["nappi_liike_nauhuri_1.ogg", "nappi_liike_nauhuri_2.ogg", "nappi_liike_nauhuri_3.ogg", "nappi_liike_nauhuri_4.ogg"], false],  # kohdistin siirtyy: kasettinauhurin pikkunaksu
	"valinta": [["nappi_valinta_nappain_1.ogg", "nappi_valinta_nappain_2.ogg", "nappi_valinta_nappain_3.ogg", "nappi_valinta_nappain_4.ogg"], false],  # rivi tai nappi: raskas näppäin
	"puhe": [["nappi_puhe_kirjoituskone_1.ogg", "nappi_puhe_kirjoituskone_2.ogg", "nappi_puhe_kirjoituskone_3.ogg", "nappi_puhe_kirjoituskone_4.ogg"], false],  # vastaus keskustelussa: kirjoituskoneen lyönti
	"poiminta": [["nappi_poiminta_tasku_1.ogg", "nappi_poiminta_tasku_2.ogg", "nappi_poiminta_tasku_3.ogg"], false],  # tavara taskuun: kangas ja kolahdus
	"viesti": [["nappi_viesti_kirjoituskone_1.ogg", "nappi_viesti_kirjoituskone_2.ogg", "nappi_viesti_kirjoituskone_3.ogg"], false],  # ruutuviesti: kolme lyöntiä
	# Palauteäänet (soitetaan palaute()- ja aika()-funktioilla, ei play:llä): humppabändi, ysärikoneet ja pätkät pelin biiseistä.
	"onnistuminen": [["palaute_onnistuminen_biisi_1.ogg", "palaute_onnistuminen_biisi_2.ogg", "palaute_onnistuminen_biisi_3.ogg", "palaute_onnistuminen_humppa_1.ogg", "palaute_onnistuminen_humppa_2.ogg", "palaute_onnistuminen_humppa_3.ogg", "palaute_onnistuminen_ysari_1.ogg", "palaute_onnistuminen_ysari_2.ogg", "palaute_onnistuminen_ysari_3.ogg"], false],  # hyvä heitto, osuma, myynti, homma tehty
	"voitto": [["palaute_voitto_biisi_1.ogg", "palaute_voitto_biisi_2.ogg", "palaute_voitto_humppa_1.ogg", "palaute_voitto_humppa_2.ogg", "palaute_voitto_ysari_1.ogg", "palaute_voitto_ysari_2.ogg"], false],  # pelin voitto, pääpalkinto
	"virhe": [["palaute_virhe_biisi_1.ogg", "palaute_virhe_biisi_2.ogg", "palaute_virhe_biisi_3.ogg", "palaute_virhe_humppa_1.ogg", "palaute_virhe_humppa_2.ogg", "palaute_virhe_humppa_3.ogg", "palaute_virhe_ysari_1.ogg", "palaute_virhe_ysari_2.ogg", "palaute_virhe_ysari_3.ogg"], false],  # ohi, väärä valinta
	"havio": [["palaute_havio_biisi_1.ogg", "palaute_havio_biisi_2.ogg", "palaute_havio_humppa_1.ogg", "palaute_havio_humppa_2.ogg", "palaute_havio_ysari_1.ogg", "palaute_havio_ysari_2.ogg"], false],  # peli hävitty, jäi kiinni
	"idea": [["palaute_idea_biisi_1.ogg", "palaute_idea_biisi_2.ogg", "palaute_idea_humppa_1.ogg", "palaute_idea_humppa_2.ogg", "palaute_idea_humppa_3.ogg", "palaute_idea_ysari_1.ogg", "palaute_idea_ysari_2.ogg", "palaute_idea_ysari_3.ogg"], false],  # sivutehtävän ajatus
	"tehtava": [["palaute_tehtava_biisi_1.ogg", "palaute_tehtava_biisi_2.ogg", "palaute_tehtava_humppa_1.ogg", "palaute_tehtava_humppa_2.ogg", "palaute_tehtava_ysari_1.ogg", "palaute_tehtava_ysari_2.ogg"], false],  # päiväkirjan tehtävä tehty
	"legenda": [["palaute_legenda_biisi_1.ogg", "palaute_legenda_humppa_1.ogg", "palaute_legenda_humppa_2.ogg", "palaute_legenda_ysari_1.ogg", "palaute_legenda_ysari_2.ogg"], false],  # legendaarinen hetki tai loppu
	"luku": [["palaute_luku_biisi_1.ogg", "palaute_luku_humppa_1.ogg", "palaute_luku_ysari_1.ogg"], false],  # tarinan luku täynnä
	"paiva": [["palaute_paiva_biisi_1.ogg", "palaute_paiva_humppa_1.ogg", "palaute_paiva_ysari_1.ogg"], false],  # uusi aamu
	"vaara": [["palaute_vaara_haitari_1.ogg", "palaute_vaara_humppa_1.ogg", "palaute_vaara_humppa_2.ogg", "palaute_vaara_ysari_1.ogg", "palaute_vaara_ysari_2.ogg"], false],  # poliisi, susi, ratsia
	"aika": [["palaute_aika_humppa_1.ogg", "palaute_aika_ranne_1.ogg", "palaute_aika_ysari_1.ogg"], false],  # viimeiset sekunnit, sulkemisaika
	"huono_olo": [["palaute_huono_olo_biisi_1.ogg", "palaute_huono_olo_biisi_2.ogg", "palaute_huono_olo_humppa_1.ogg", "palaute_huono_olo_humppa_2.ogg", "palaute_huono_olo_ysari_1.ogg"], false],  # liikaa kaljaa, väsymys, nälkä, purema
	"mittari_ylos": [["palaute_mittari_haitari_1.ogg", "palaute_mittari_humppa_1.ogg", "palaute_mittari_ysari_1.ogg"], false],  # maine tai moraali nousee
	"mittari_alas": [["palaute_mittari_haitari_2.ogg", "palaute_mittari_humppa_2.ogg", "palaute_mittari_ysari_2.ogg"], false],  # ... laskee
}


const Loput := preload("res://scripts/loput.gd")
const SivunBiisi := preload("res://scripts/sivun_biisi.gd")
var _tarvittaessa := OS.has_feature("web")  # selain: ääni ladataan ensimmäisellä soitolla, ei kaikkia käynnistyksessä


func _init() -> void:
	Loput.aloita()  # selaimen toinen paketti latautumaan heti, kun peli käynnistyy


func _ready() -> void:
	if not _tarvittaessa:
		for key in FILES:
			_lataa(key)


func _lataa(key: String) -> void:
	var list: Array = []
	for f in FILES[key][0]:
		if _tarvittaessa and not ResourceLoader.exists(DIR + f):
			# Latauksen aikana pyydetty ääni jäisi soittimeen pysyvästi tyhjäksi: kuuluu listaan ALKU (jaa_paketti.py).
			push_error("Ääni vielä hakematta (loput.pck): " + f)
			return
		var st: AudioStream = load(DIR + f)
		if st == null:
			continue
		if FILES[key][1]:
			_set_loop(st)
		list.append(st)
	if not list.is_empty():
		_streams[key] = list  # äänite korvaa syntetisoidun


## Suljettaessa soimassa olevat äänet pysäytetään ja irrotetaan, muuten äänipalvelin pitää äänitteen varattuna
## ("resources still in use at exit").
func _exit_tree() -> void:
	for c in get_children():
		if c is AudioStreamPlayer:
			c.stop()
			c.stream = null
	_aika_nayte = null
	_streams.clear()


func _set_loop(st: AudioStream) -> void:
	if st is AudioStreamOggVorbis or st is AudioStreamMP3:
		st.loop = true
	elif st is AudioStreamWAV:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate)


func stream(sound: String, nro := -1) -> AudioStream:
	if _tarvittaessa and FILES.has(sound) and not _streams.has(sound):
		_lataa(sound)
	if not _streams.has(sound):
		push_warning("Ääntä ei löydy: " + sound)
		return null
	var kaikki: Array = _streams[sound]
	if kaikki.size() < 2:
		return kaikki[0]
	if nro >= 0:
		return kaikki[nro % kaikki.size()]
	# Ei samaa näytettä kahdesti peräkkäin (askeleet, vasara): toisto kuuluu heti konekivääriltä.
	var i := randi() % kaikki.size()
	if i == int(_viimeksi.get(sound, -1)):
		i = (i + 1 + randi() % (kaikki.size() - 1)) % kaikki.size()
	_viimeksi[sound] = i
	return kaikki[i]


var _viimeksi := {}  # avain -> viimeksi soitettu näyte (stream)


# --- Tunnusmusiikki ----------------------------------------------------------------
# Pelin biisi (esim. Sunolla tehty) tiedostoon assets/music/normipaiva.ogg/.mp3/.wav.
# Soi päävalikossa ja onnellisissa lopuissa; jos tiedostoa ei ole, mitään ei soi.

const MUSIC_FILES: Array[String] = ["res://assets/music/normipaiva.mp3"]  # "Normipäivä Vaala": päävalikko ja lavabändi
const MUSIC_DB := -4.0
## Titty Twisterin kabinetin taustabiisi (kabinetti_show.gd): "Slow Stride" (isaiah658, CC0; docs/tekijanoikeudet.md).
const SONG_KABINETTI := "res://assets/music/slow_stride.ogg"
var _music: AudioStreamPlayer
var _music_tw: Tween
var _music_file := ""  # "" = tunnusmusiikki


func has_music() -> bool:
	for f in MUSIC_FILES:
		if ResourceLoader.exists(f):
			return true
	return false


## Tunnusmusiikki silmukkana (esim. mökin PA-kaiuttimille), null jos tiedostoa ei ole.
func music_stream() -> AudioStream:
	for f in MUSIC_FILES:
		if ResourceLoader.exists(f):
			var st: AudioStream = load(f)
			_set_loop(st)
			return st
	return null


const MUSIC_CHORUS := 25.0  # kertosäe alkaa (s): onnelliset loput soivat tästä


## Päävalikon tunnari. Selaimessa sen soittaa sivu (sivun_biisi.gd), jottei maailman rakennus valikon takana katko sitä.
func valikkobiisi(fade := 1.5) -> void:
	if not SivunBiisi.aloita(music_stream, MUSIC_DB, fade):
		music_play(fade)
	elif not Settings.changed.is_connected(_saada_sivun_biisi):
		Settings.changed.connect(_saada_sivun_biisi)


func _saada_sivun_biisi() -> void:
	SivunBiisi.saada(MUSIC_DB)


## Aloittaa (tai jatkaa) musiikin häivyttäen sisään; from = aloituskohta sekunteina. file = muu biisi kuin
## tunnusmusiikki (esim. SONG_KABINETTI); toinen biisi vaihtaa soittimen sisällön. stream = valmis ääni (esim.
## lavabändin syntetisoima humppa, humppa_synth.gd), file on silloin sen tunniste.
func music_play(fade := 1.5, from := 0.0, file := "", stream: AudioStream = null) -> void:
	SivunBiisi.lopeta(0.3)
	if _music != null and file != _music_file:
		_music.stop()
		_music.queue_free()
		_music = null
	if _music == null:
		_music_file = file
		var st: AudioStream = music_stream()
		if stream != null:
			st = stream
		elif file != "":
			st = null
			if ResourceLoader.exists(file):
				st = preload("res://scripts/tuonti.gd").aani(file)
				_set_loop(st)
		if st != null:
			_music = AudioStreamPlayer.new()
			_music.bus = "Music"
			_music.stream = st
			_music.process_mode = Node.PROCESS_MODE_ALWAYS  # soi myös valikon tauon aikana
			add_child(_music)
	if _music == null:
		return
	_music.stream_paused = false  # uusi kappale soi, vaikka edellinen jäi minipelin taukoon
	if _music_tw != null:
		_music_tw.kill()
	if not _music.playing:
		_music.volume_db = -40.0
		_music.play(from)
	_music_tw = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_music_tw.tween_property(_music, "volume_db", MUSIC_DB, fade)
	if OS.get_cmdline_user_args().has("--music-debug"):
		print("MUSIC play ", _music.stream.resource_path)


## Musiikki seisoo minipelin tauolla (menu.gd): muuten diskotanssin kappale karkaisi askelista.
func music_tauko(on: bool) -> void:
	if _music != null:
		_music.stream_paused = on


## Soivan musiikin kohta sekunteina (äänilaitteen viive huomioituna, rytmipelien tahti) tai -1, jos ei soi.
func music_pos() -> float:
	if _music == null or not _music.playing:
		return -1.0
	return _music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


## Soivan musiikin voimakkuus suhteessa tavalliseen (MUSIC_DB + db) häivyttäen: kabinetti_show.gd hiljentää lähikohtauksessa.
func music_duck(db: float, fade := 1.0) -> void:
	if _music == null or not _music.playing:
		return
	if _music_tw != null:
		_music_tw.kill()
	_music_tw = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_music_tw.tween_property(_music, "volume_db", MUSIC_DB + db, fade)


## Häivyttää musiikin pois ja pysäyttää sen.
func music_stop(fade := 1.5) -> void:
	SivunBiisi.lopeta(fade)
	if _music == null or not _music.playing:
		return
	if _music_tw != null:
		_music_tw.kill()
	_music_tw = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_music_tw.tween_property(_music, "volume_db", -40.0, fade)
	_music_tw.tween_callback(_music.stop)


## Ei-sijainnillinen ääni (HUD-tyyppiset, pelaajan omat).
## Kertaääni ja sen kesto sekunteina (pitch huomioiden): hengityksen tahdistus (on_foot.gd) jatkaa seuraavalla vasta,
## kun edellinen on soinut.
func play_len(sound: String, volume_db := 0.0, pitch := 1.0) -> float:
	var st := stream(sound)
	if st == null:
		return 0.0
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = st
	p.volume_db = volume_db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return st.get_length() / maxf(pitch, 0.01)


## Kertaääni. Silmukaksi merkitty äänite (esim. "water", jota käytetään myös jatkuvana) ei pääty itsestään,
## joten se hiljennetään ja pysäytetään loop_secs sekunnin kuluttua.
func play(sound: String, volume_db := 0.0, pitch := 1.0, loop_secs := 1.8) -> void:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = stream(sound)
	p.volume_db = volume_db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	_limit_loop(p, sound, loop_secs)


## Kertaäänenä soitettu silmukka hiljenee ja pysähtyy loop_secs sekunnin kuluttua (muuten se soisi ikuisesti).
func _limit_loop(p: Node, sound: String, loop_secs: float) -> void:
	if not (FILES.has(sound) and FILES[sound][1]):
		return
	var tw := p.create_tween()
	tw.tween_interval(maxf(0.0, loop_secs - 0.4))
	tw.tween_property(p, "volume_db", -40.0, 0.4)
	tw.tween_callback(p.queue_free)


# --- Palauteäänet ------------------------------------------------------------------
# Äänet, jotka eivät kuulu ympäristöstä (docs/aanet.md Palauteäänet). Ne ovat pieniä sävelmiä, joten kaksi yhtä aikaa olisi
# sekamelska: soi yksi kerrallaan. Tasot ovat tiedostoissa, kutsussa vain poikkeama (usein toistuva tai hiljainen paikka).

## Tärkeysjärjestys: yhtä tärkeä tai tärkeämpi katkaisee soivan, vähemmän tärkeä jää pois (tai odottaa, PALAUTE_JONO).
const PALAUTE_TASO := {"mittari_ylos": 0, "mittari_alas": 0, "aika": 1, "huono_olo": 1, "idea": 1, "onnistuminen": 2, "virhe": 2,
	"paiva": 2, "tehtava": 3, "voitto": 4, "havio": 4, "vaara": 4, "legenda": 5, "luku": 6}
## Tarinan äänet eivät katkaise soivaa vaan odottavat vuoroaan (homma tehty -> onnistuminen ja puolen sekunnin päästä tehtävä).
const PALAUTE_JONO := ["idea", "tehtava", "legenda", "luku"]
const PALAUTE_RIITTAA := ["voitto", "legenda", "luku"]  # näiden perään ei enää "tehtävä valmis" -ääntä
const PALAUTE_ODOTUS_MS := 9000  # vanhentunut odottaja jää pois
const PALAUTE_SAMA_MS := 60  # tämän sisällä tulleet ovat samaa tapahtumaa: vain tärkein kuuluu
const PALAUTE_PUHE_DB := -5.0  # hahmo puhuu: jingle jää repliikin alle

var _palaute: AudioStreamPlayer
var _palaute_nimi := ""
var _palaute_ms := 0  # alkoi
var _palaute_odottaa := []  # [nimi, db, ms]


## Palauteääni tilanteen nimellä (FILES: onnistuminen, voitto, virhe...). db = poikkeama tavallisesta tasosta.
func palaute(kohta: String, db := 0.0, nayte: AudioStream = null) -> void:
	var nyt := Time.get_ticks_msec()
	if _palaute != null:
		var uusi: int = PALAUTE_TASO[kohta]
		var soiva: int = PALAUTE_TASO[_palaute_nimi]
		var sama := nyt - _palaute_ms < PALAUTE_SAMA_MS
		if (sama and kohta == _palaute_nimi) or (soiva > uusi and (sama or not kohta in PALAUTE_JONO)):
			return
		if not sama and soiva > 0 and kohta in PALAUTE_JONO:
			# Odottamaan jää vain tärkein.
			if (kohta == "tehtava" and _palaute_nimi in PALAUTE_RIITTAA) \
					or (not _palaute_odottaa.is_empty() and PALAUTE_TASO[_palaute_odottaa[0]] > uusi):
				return
			_palaute_odottaa = [kohta, db, nyt]
			return
		_palaute_pois(0.0 if sama else 0.06)
	var p := AudioStreamPlayer.new()
	p.bus = "Palaute"
	p.stream = nayte if nayte != null else stream(kohta)
	p.volume_db = db + (PALAUTE_PUHE_DB if _voice_player != null and _voice_player.playing else 0.0)
	add_child(p)
	p.finished.connect(_palaute_loppui.bind(p))
	_palaute = p
	_palaute_nimi = kohta
	_palaute_ms = nyt
	p.play()


## Soiva palauteääni hiljenee häivyttäen (napsahtamatta) ja vapautuu.
func _palaute_pois(haivytys: float) -> void:
	var p := _palaute
	_palaute = null
	if haivytys <= 0.0:
		p.queue_free()
		p.stop()
		return
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", -50.0, haivytys)
	tw.tween_callback(p.queue_free)


func _palaute_loppui(p: AudioStreamPlayer) -> void:
	p.queue_free()
	if p != _palaute:
		return
	_palaute = null
	var o := _palaute_odottaa
	_palaute_odottaa = []
	if o.is_empty() or (o[0] == "tehtava" and _palaute_nimi in PALAUTE_RIITTAA):
		return
	if Time.get_ticks_msec() - int(o[2]) < PALAUTE_ODOTUS_MS:
		palaute(o[0], o[1])


# --- Käyttöliittymä ja poiminta ------------------------------------------------------
# Pienet äänet valikoissa, keskusteluissa ja käsissä (docs/aanet.md). Soivat myös tauolla. Yhdestä tapahtumasta kuuluu yksi:
# "ota pulla" -vastaus soittaa vain poiminnan, ei sekä vastausta että poimintaa.

const NAPPI_TASO := {"viesti": 0, "liike": 1, "puhe": 2, "valinta": 2, "poiminta": 3}
const NAPPI_SAMA_MS := 120  # tämän ajan vähemmän tärkeä jää pois (hiiri osuu uuden valikon riviin heti valinnan jälkeen)
const VIESTI_VALI_MS := 1500  # ruutuviestien naputus korkeintaan näin usein
const VIESTI_TAUKO_MS := 700  # koko ajan päivittyvä viesti (laskuri) naputtaa vain alussa

var _nappi: AudioStreamPlayer
var _nappi_nimi := "viesti"
var _nappi_ms := -100000
var _nappi_ruutu := -1
var _viesti_ms := -100000  # soi viimeksi
var _viesti_kutsu_ms := -100000
var _viesti_tulossa := false


## Käyttöliittymän tai poiminnan ääni: liike, valinta, puhe, poiminta (viesti: viesti()). db = poikkeama tavallisesta tasosta.
func nappi(kohta: String, db := 0.0, pitch := 1.0) -> void:
	var nyt := Time.get_ticks_msec()
	var ruutu := Engine.get_process_frames()
	var ero: int = NAPPI_TASO[kohta] - NAPPI_TASO[_nappi_nimi]
	if (ero < 0 and nyt - _nappi_ms < NAPPI_SAMA_MS) or (ero == 0 and ruutu == _nappi_ruutu):
		return
	if ruutu == _nappi_ruutu and is_instance_valid(_nappi):
		_nappi.stop()
		_nappi.queue_free()
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.stream = stream(kohta)
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	_nappi = p
	_nappi_nimi = kohta
	_nappi_ms = nyt
	_nappi_ruutu = ruutu


## Ruutuviesti tuli näkyviin (main.gd _show_message). Ratkaistaan ruudun lopussa: jos samalla tapahtumalla on jo oma ääni
## (palaute, poiminta, vastaus), viesti on hiljaa.
func viesti() -> void:
	var nyt := Time.get_ticks_msec()
	var jatkuva := nyt - _viesti_kutsu_ms < VIESTI_TAUKO_MS
	_viesti_kutsu_ms = nyt
	if jatkuva or _viesti_tulossa or nyt - _viesti_ms < VIESTI_VALI_MS:
		return
	_viesti_tulossa = true
	_viesti_soi.call_deferred()


func _viesti_soi() -> void:
	_viesti_tulossa = false
	if _palaute != null or Time.get_ticks_msec() - _nappi_ms < NAPPI_SAMA_MS:
		return
	_viesti_ms = Time.get_ticks_msec()
	nappi("viesti", PALAUTE_PUHE_DB if _voice_player != null and _voice_player.playing else 0.0)


## Minipelin viimeiset sekunnit: kutsutaan joka ruudussa jäljellä olevalla ajalla (s). Kiihtyvä ääni alkaa niin, että se
## loppuu ajan loppuessa.
var _aika_nayte: AudioStream
var _aika_ed := 0.0
var _aika_soi := false


func aika(jaljella: float) -> void:
	if _aika_nayte == null or jaljella > _aika_ed + 1.0:  # uusi peli
		_aika_nayte = stream("aika")
		_aika_soi = false
	_aika_ed = jaljella
	if not _aika_soi and jaljella <= _aika_nayte.get_length() and jaljella > 0.5:
		_aika_soi = true
		palaute("aika", 0.0, _aika_nayte)


## Sijainnillinen ääni, joka seuraa annettua solmua.
func play_on(node: Node3D, sound: String, volume_db := 0.0, pitch := 1.0, loop_secs := 1.8) -> AudioStreamPlayer3D:
	var p := soitin3d(stream(sound), volume_db, pitch)
	node.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	_limit_loop(p, sound, loop_secs)
	return p


## Sijainnillinen ääni kiinteään pisteeseen.
func play_at(pos: Vector3, sound: String, volume_db := 0.0, pitch := 1.0, loop_secs := 1.8) -> void:
	var p := soitin3d(stream(sound), volume_db, pitch)
	get_tree().current_scene.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
	_limit_loop(p, sound, loop_secs)


## Jatkuva silmukka solmussa (moottori). Äänenvoimakkuutta ja sävelkorkeutta säädetään kutsujassa.
func loop_on(node: Node3D, sound: String, volume_db := 0.0) -> AudioStreamPlayer3D:
	var p := soitin3d(stream(sound), volume_db, 1.0)
	node.add_child(p)
	if p.is_inside_tree():
		p.play()
	else:
		p.autoplay = true  # solmu rakennetaan puun ulkopuolella (taustarakennus.gd): soi, kun se liitetään
	return p


## Puhekupla-höpötys: kutsujat antavat puhujan äänen nimen (voice) ja repliikin; ääni on syntetisoitu puhe (speak).
func babble(_node: Node3D, voice: String, text: String) -> void:
	speak("muu", text)


## Puheäänet: assets/aanet/<ryhmä>/<repliikin tiiviste>.mp3, ryhmä "muu" tai hahmon oma ryhmä (muut hahmot, puhuja valitaan
## tekstistä tools/aanet/puheaani.py:ssä). Äänet tekee Chatterbox-puhemalli hahmon malliäänellä (puheaani.py).
## Tiedosto haetaan repliikin tekstin SHA-1:stä; puuttuva repliikki on hiljainen. Uusi repliikki katkaisee edellisen.
## `--aanisynteesi`-lipulla ajettaessa (tools/aanet/syntetisoi.sh, vain macOS) jokainen vastaan tuleva repliikki saa
## väliaikaisen `say`-äänen ja kirjautuu assets/aanet/hakemisto.json:iin; puheaani.py tekee ne lopullisiksi. Ks.
## docs/kehitys.md Puheäänet.
const VOICE_DIR := "res://assets/aanet/"
var _voice_player: AudioStreamPlayer
var _voice_index := {}
var _last_spoken := ""
var _last_spoken_ms := 0


static func voice_key(text: String) -> String:
	return text.strip_edges().sha1_text().substr(0, 12)


## Repliikin ryhmä ja puhdas teksti: "Nimi: repliikki" -> pelkkä repliikki; Santun nimi valitsee Santun äänen
## (kupla ja babble antavat saman tekstin).
func _voice_target(group: String, text: String) -> Array:
	text = text.strip_edges()
	var colon := text.find(": ")
	if colon > 0 and colon <= 24 and text.unicode_at(0) != 0x2A and not text.substr(0, colon).contains(" 0"):
		var oma := aaniryhma(text.substr(0, colon))
		text = text.substr(colon + 2).strip_edges()
		if text.length() > 2 and text.begins_with("\"") and text.ends_with("\""):
			text = text.substr(1, text.length() - 2)  # Nimi: "repliikki"
		if group == "muu" and ResourceLoader.exists("%s%s/%s.mp3" % [VOICE_DIR, oma, voice_key(text)]):
			group = oma  # nimetyllä puhujalla on oma ääni
	return [group, text]


## Hahmon nimi äänikansion nimeksi: "Mäkelän isäntä" -> "makelan_isanta". Pelaajan nimet kuplissa: "Sankari" ja "Sinä";
## pelkkä "Isäntä" on Kaisuan isäntä (Neittävän golf). Sulkeissa oleva tarkenne jää pois: "Joni (jostain takaa)".
static func aaniryhma(nimi: String) -> String:
	var n := nimi.get_slice(" (", 0).strip_edges().to_lower().replace("ä", "a").replace("ö", "o").replace("å", "a").replace(" ", "_")
	return {"sankari": "pelaaja", "sina": "pelaaja", "kalle": "korpi-kalle", "isanta": "kaisuan_isanta"}.get(n, n)


## Repliikin äänitiedoston kesto sekunteina (0, jos ääntä ei ole): välianimaatiot pitävät repliikin kohdan sitä pitempänä.
func voice_length(group: String, text: String) -> float:
	var t := _voice_target(group, text)
	var path := "%s%s/%s.mp3" % [VOICE_DIR, t[0], voice_key(t[1])]
	return (load(path) as AudioStream).get_length() if ResourceLoader.exists(path) else 0.0


## Repliikki alkoi (läpäisi alla olevan suodatuksen): kesto = äänitiedoston pituus sekunteina tai 0, jos ääntä ei ole.
## puhuja = kutsujan vihje siitä, kuka puhuu: hahmo, sen kääre tai paikka maailmassa (puhekuplan paikka); ilman vihjettä
## repliikin "Nimi: " -etuliitteen nimi (String) tai null. Päähahmojen kasvot kuuntelevat tätä (ilmeet.gd: suu liikkuu ja ilme tulee repliikistä).
signal puhe_alkoi(ryhma: String, teksti: String, kesto: float, puhuja: Variant)
const PUHE_BUS := "Puhe"  # repliikkien oma väylä (SFX:n alla): sen huipputasosta suun liike (puhe_taso)
const PUHELU_BUS := "Puhelu"  # puhelimessa puhuvan ääni (Puheen alla)


## puhelin = ääni kuuluu puhelimen luurista (väylä "Puhelu": kapea kaista).
func speak(group: String, text: String, puhuja: Variant = null, puhelin := false) -> void:
	var tgt := _voice_target(group, text)
	# "Nimi: " -etuliite kertoo puhujan, jos kutsuja ei kerro (puhelu, kerrontarivi): vihjeeksi kasvoille.
	var raaka := text.strip_edges()
	if puhuja == null and tgt[1] != raaka:
		puhuja = raaka.substr(0, raaka.find(": "))
	group = tgt[0]
	text = tgt[1]
	if text.length() < 3 or text.begins_with("*"):
		return  # äänitehosteet ("*pirr pirr*") eivät ole puhetta
	if text.contains("♪"):
		puhe_alkoi.emit(group, text, 0.0, puhuja)  # laulun sanoja ei lueta ääneen, mutta laulajan suu liikkuu
		return
	var now := Time.get_ticks_msec()
	if text == _last_spoken and now - _last_spoken_ms < 800:
		return  # sama repliikki kuplasta ja babblesta yhtä aikaa
	_last_spoken = text
	_last_spoken_ms = now
	var path := "%s%s/%s.mp3" % [VOICE_DIR, group, voice_key(text)]
	var kesto := 0.0
	if ResourceLoader.exists(path):
		if _voice_player == null:
			_voice_player = AudioStreamPlayer.new()
			_voice_player.volume_db = 2.0
			add_child(_voice_player)
		_voice_player.bus = _puhelu_bus() if puhelin else _puhe_bus()
		_voice_player.stream = load(path)
		_voice_player.play()
		kesto = _voice_player.stream.get_length()
	elif OS.get_cmdline_user_args().has("--aanisynteesi"):
		_synthesize(group, text, path)
	puhe_alkoi.emit(group, text, kesto, puhuja)


## Repliikkien väylä: lähettää SFX:ään (voimakkuus ja mykistys kuten ennen), mutta sen oma huipputaso kertoo puheen
## voimakkuuden muista äänistä erillään.
func _puhe_bus() -> String:
	if AudioServer.get_bus_index(PUHE_BUS) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, PUHE_BUS)
		AudioServer.set_bus_send(i, "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master")
	return PUHE_BUS


## Puhelimen luuri: 300-3400 Hz, hieman säröä.
func _puhelu_bus() -> String:
	if AudioServer.get_bus_index(PUHELU_BUS) < 0:
		var kohde := _puhe_bus()
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, PUHELU_BUS)
		AudioServer.set_bus_send(i, kohde)
		AudioServer.set_bus_volume_db(i, 6.5)  # kapea kaista vie tehosta noin 10 dB
		var yli := AudioEffectHighPassFilter.new()
		yli.cutoff_hz = 380.0
		yli.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(i, yli)
		var ali := AudioEffectLowPassFilter.new()
		ali.cutoff_hz = 3200.0
		ali.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(i, ali)
		var saro := AudioEffectDistortion.new()
		saro.mode = AudioEffectDistortion.MODE_OVERDRIVE
		saro.drive = 0.12
		AudioServer.add_bus_effect(i, saro)
	return PUHELU_BUS


## Soiko repliikin ääni juuri nyt.
func puhe_soi() -> bool:
	return _voice_player != null and _voice_player.playing


## Soivan repliikin hetkellinen voimakkuus 0..1 (Puhe-väylän huippu: -45 dB = 0, -8 dB = 1). 0, jos ääni ei soi tai
## äänilaite ei miksaa (testit ilman ääntä): kutsuja käyttää silloin omaa tahtiaan.
func puhe_taso() -> float:
	var i := AudioServer.get_bus_index(PUHE_BUS)
	if i < 0 or not puhe_soi():
		return 0.0
	var db := maxf(AudioServer.get_bus_peak_volume_left_db(i, 0), AudioServer.get_bus_peak_volume_right_db(i, 0))
	return clampf(inverse_lerp(-45.0, -8.0, db), 0.0, 1.0)


## Katkaisee repliikin äänen. puhuja = hahmo tai sen kääre, jonka puhe loppui (keskusteluikkuna suljettiin): sen suu
## pysähtyy, vaikka repliikillä ei olisi ääntä (ilmeet.gd).
signal puhe_katkesi(puhuja: Variant)


func stop_speech(puhuja: Variant = null) -> void:
	if _voice_player != null:
		_voice_player.stop()
	puhe_katkesi.emit(puhuja)


func _synthesize(group: String, text: String, path: String) -> void:
	var out := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(out) or _voice_index.has(path):
		return
	var tool := ProjectSettings.globalize_path("res://tools/aanet/syntetisoi.sh")
	var rc := OS.execute(tool, [group, text, out])
	if rc != 0:
		push_warning("puhesynteesi epäonnistui (%d): %s" % [rc, text])
		return
	_voice_index[path] = true
	var idx_path := ProjectSettings.globalize_path(VOICE_DIR + "hakemisto.json")
	var all: Dictionary = {}
	if FileAccess.file_exists(idx_path):
		all = JSON.parse_string(FileAccess.get_file_as_string(idx_path))
	all["%s/%s" % [group, voice_key(text)]] = text
	var f := FileAccess.open(idx_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(all, "\t", true))
	f.close()


func soitin3d(s: AudioStream, volume_db: float, pitch: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.unit_size = 12.0
	p.max_distance = 120.0
	return p
