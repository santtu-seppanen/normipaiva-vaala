extends Node3D
## Minipelien omat huoneet (scripts/*_game.gd) kuvina ilman muuta maailmaa: pelin oma kamera ja lisäkuvat huoneen osista
## (docs/sisatilat.md). Ajo: tools/testit/aja.sh tscn tools/testit/minihuoneet_kuvat.tscn [--vain=salibandy,kajaus]
## Kuvat <huone>_peli.png (pelin kamera) ja <huone>_<n>.png (HUONEET-taulun kamerat ilman pelin mittareita). Rivi HUONE: rakennuksen
## kesto, solmut, meshit ja valot. --lapi ajaa lisäksi jokaiselle huoneen hahmolle läpimenotarkistuksen (Asento.solids: hahmo vastaan
## kalusteet, lattia ja muut hahmot aloitusasennossa); rivi LAPIMENOT kertoo määrän ja jokainen läpimeno on rivillä "LÄPI ... -> ...".

const B := preload("res://scripts/build.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Asento := preload("res://tools/testit/asento.gd")
## Huone -> [skripti, kamerat [mistä, mihin]].
const HUONEET := {
	"salibandy": ["salibandy_game", [[Vector3(0, 3.2, 12.0), Vector3(0, 1.8, -6.0)], [Vector3(-1.5, 1.8, -3.2), Vector3(-2.5, 1.2, -8.5)],
		[Vector3(-6.0, 2.2, -2.0), Vector3(-12.0, 1.4, -8.0)], [Vector3(7.0, 2.0, 0.5), Vector3(13.0, 1.4, 0.6)], [Vector3(8.0, 1.3, 2.4), Vector3(10.2, 0.4, 0.0)],
		[Vector3(4.6, 1.9, -3.8), Vector3(9.4, 1.1, -8.5)], [Vector3(-7.0, 2.1, 2.6), Vector3(-13.0, 0.9, 0.2)], [Vector3(-3.0, 1.1, 8.0), Vector3(0.6, 0.25, 5.5)],
		[Vector3(-12.2, 5.2, 7.8), Vector3(5.0, 0.8, -6.5)], [Vector3(2.5, 2.4, -1.0), Vector3(0.0, 3.6, -8.5)]]],
	"karolineburg": ["karolineburg_game", [[Vector3(0, 2.6, 4.3), Vector3(0, 1.3, -4.6)], [Vector3(-1.0, 1.9, -1.4), Vector3(-2.2, 2.0, -4.6)],
		[Vector3(-3.2, 1.8, -0.6), Vector3(-6.3, 1.4, -3.6)], [Vector3(-2.3, 1.7, 2.7), Vector3(-3.6, 0.75, 0.7)], [Vector3(3.9, 1.75, -1.2), Vector3(6.6, 0.95, 0.3)],
		[Vector3(3.2, 1.8, -0.4), Vector3(7.0, 1.4, -3.5)], [Vector3(-2.0, 1.9, 3.0), Vector3(-7.0, 1.4, 1.2)], [Vector3(-6.2, 1.25, 2.3), Vector3(-5.15, 0.55, 0.9)],
		[Vector3(1.2, 1.3, -1.0), Vector3(0.3, 0.8, -2.2)], [Vector3(3.6, 1.7, -2.4), Vector3(4.4, 2.0, -4.6)], [Vector3(-1.3, 0.6, 3.6), Vector3(-3.0, 0.3, 0.9)]]],
	# Radio Kajauksen studio 5,0 x 4,2 x 2,7 m (x -2,5..2,5, z -2,1..2,1; pöytä takaseinällä z < -1,36, hylly oikealla x > 2,1, juontaja
	# tuolissa (0,1, -0,85)). Kamerat vähintään 0,3 m seinistä ja kalusteista: yleiskuvat oven ja ikkunan puolelta, pöydän vasen ja
	# oikea pää, mikseri, ikkunaseinä ja torinäkymä, levyhylly kaukaa ja läheltä sekä oviseinä.
	"kajaus": ["kajaus_game", [[Vector3(2.0, 1.9, 1.7), Vector3(-0.8, 0.9, -1.5)], [Vector3(-1.9, 1.0, 1.2), Vector3(0.9, 1.5, -1.3)],
		[Vector3(-0.95, 1.7, -0.45), Vector3(-0.9, 0.82, -1.75)], [Vector3(1.25, 1.65, -0.5), Vector3(1.0, 0.85, -1.75)],
		[Vector3(-0.55, 1.35, -0.9), Vector3(-0.12, 0.82, -1.68)], [Vector3(1.6, 1.5, 0.5), Vector3(-2.5, 1.35, -0.1)],
		[Vector3(-1.0, 1.6, 0.9), Vector3(-2.5, 1.5, -0.5)], [Vector3(0.5, 1.35, 0.9), Vector3(2.5, 0.95, -0.15)],
		[Vector3(1.45, 1.2, 0.25), Vector3(2.4, 0.9, -0.2)], [Vector3(-1.2, 1.55, -0.9), Vector3(0.3, 1.1, 2.1)]]],
	# Kaupunginteatterin näyttämö (x ±9,85, takaseinä z -7,35, näyttämön reuna z 2,4, sivunäyttämöt |x| > 5,6). Rakennetaan _teatteri():ssa:
	# ensin pelin oma kamera tiloittain (<huone>_peli_<tila>.png), sitten nämä kamerat [mistä, mihin, tila]. 0 näyttämö katsomosta, 1 uuni,
	# 2 pöytä, 3 ikkuna ja ovi, 4 ryijy ja kello, 5 kulissin takapuoli, 6 köysirivi, 7 köydet läheltä, 8 inspisientin pöytä, 9 rekvisiittapöytä,
	# 10 ukkospelti, 11 vasen ja 12 oikea sivunäyttämö, 13 näyttämön lattia, 14 katsomo näyttämöltä, 15 metsä katsomosta, 16 metsä läheltä,
	# 17 esirippu, 18 vasen sivunäyttämö polulta, 19 näyttämön etureuna katsomosta, 20 kädet köydellä, 21 käsi ukkospellin kahvassa,
	# 22 kahvipannu kädessä, 23 näyttämöaukon yläosa ja teatterin kyltti.
	"teatteri": ["teatteri_game", [[Vector3(0, 2.2, 5.6), Vector3(0, 1.9, -4.5), "tupa"], [Vector3(-1.7, 1.7, -1.2), Vector3(-3.4, 1.2, -4.2), "tupa"],
		[Vector3(1.1, 1.6, -1.1), Vector3(0.1, 0.65, -3.1), "tupa"], [Vector3(1.7, 1.7, -1.0), Vector3(3.3, 1.6, -4.7), "tupa"],
		[Vector3(-0.6, 1.9, -1.6), Vector3(-0.6, 2.2, -4.7), "tupa"], [Vector3(-4.4, 2.2, -7.0), Vector3(1.2, 2.1, -4.8), "tupa"],
		[Vector3(7.0, 1.8, -0.7), Vector3(7.9, 1.2, -3.1), "tupa"], [Vector3(8.0, 1.5, -2.0), Vector3(8.3, 1.15, -3.1), "tupa"],
		[Vector3(7.0, 1.75, -1.7), Vector3(8.3, 1.05, -0.65), "tupa"], [Vector3(-6.6, 1.7, -1.9), Vector3(-7.45, 0.8, -3.1), "tupa"],
		[Vector3(-7.3, 1.7, -1.0), Vector3(-9.3, 1.6, -2.3), "tupa"], [Vector3(-5.9, 2.6, 0.8), Vector3(-8.6, 0.9, -4.4), "tupa"],
		[Vector3(5.9, 2.6, 0.8), Vector3(8.6, 0.9, -4.4), "tupa"], [Vector3(-2.5, 1.6, 1.2), Vector3(-1.0, 0.0, -1.6), "tupa"],
		[Vector3(0, 1.9, -2.2), Vector3(0, 0.0, 6.0), "tupa"], [Vector3(0, 2.2, 5.6), Vector3(0, 1.9, -4.5), "metsa"],
		[Vector3(-1.6, 1.6, -1.6), Vector3(-3.6, 1.7, -4.9), "metsa"], [Vector3(-1.6, 1.8, 3.6), Vector3(-0.4, 2.2, 0.4), "esirippu"],
		[Vector3(-6.4, 1.7, -2.4), Vector3(-9.4, 1.1, -5.6), "tupa"], [Vector3(0.0, 0.6, 6.0), Vector3(-0.6, -0.2, 2.4), "tupa"],
		[Vector3(7.9, 1.6, -1.9), Vector3(8.8, 1.4, -3.05), "veto"], [Vector3(-7.9, 1.1, -1.5), Vector3(-9.0, 0.85, -2.2), "ravistus"],
		[Vector3(-6.3, 1.2, -0.7), Vector3(-6.3, 0.85, -2.2), "kanto"],
		[Vector3(0.6, 4.6, 6.6), Vector3(0, 5.15, 1.2), "tupa"]]],
	# Kajaanin jäähalli (halli x -38..54, z -35..29, katto 12; kaukalo ±30 x ±15, katsomo z -17,2..-24,4, aitiot z 15..18, talli x 54):
	# 0 yleiskuva katsomosta (vrt. Ylen kuva 13-3-9538659), 1 katsomo aitioiden puolelta, 2 penkkirivit läheltä, 3 laita ja mainokset,
	# 4 vaihtoaitiot jäältä, 5 aitiot päädystä, 6 katto ja ristikot, 7 portti ja kone, 8 jään pinta matalalta, 9 länsipääty,
	# 10 talli, 11 tulostaulu, 12 ja 13 pelin ajokameran korkeus kahteen suuntaan, 14 kannattajat ja kaide, 15 ja 16 kuljettaja kahdesta suunnasta, 17 Kauko.
	"jaahalli": ["jaahalli_game", [[Vector3(-21, 7.4, -23.0), Vector3(8, 0.5, 6)], [Vector3(-24, 4.6, 12.0), Vector3(10, 3.0, -21)],
		[Vector3(-7.0, 3.4, -14.2), Vector3(-10.5, 2.2, -19.5)], [Vector3(-2.0, 1.7, -10.5), Vector3(-6.5, 0.9, -15.0)], [Vector3(1.0, 2.6, 9.5), Vector3(6.0, 0.9, 17.0)],
		[Vector3(-15.0, 3.0, 19.5), Vector3(-3.0, 0.7, 16.0)], [Vector3(-12, 3.0, 6), Vector3(6, 11.6, -6)], [Vector3(21.0, 3.2, -5.0), Vector3(32.5, 1.3, 1.0)],
		[Vector3(8.0, 1.3, 4.0), Vector3(-10.0, 0.0, -3.0)], [Vector3(-8.0, 3.2, 2.0), Vector3(-38.0, 5.0, -2.0)], [Vector3(35.0, 3.6, 2.0), Vector3(54.0, 1.6, 0.0)],
		[Vector3(7.0, 4.5, 8.0), Vector3(0.0, 8.5, 0.0)], [Vector3(8.8, 9.2, 7.0), Vector3(-8.0, 0.6, 7.0)], [Vector3(-14.8, 9.2, -8.0), Vector3(2.0, 0.6, -8.0)],
		[Vector3(15.0, 3.4, -11.0), Vector3(20.5, 3.2, -22.0)], [Vector3(31.0, 2.5, 2.4), Vector3(32.4, 1.2, 0.5)], [Vector3(30.2, 1.9, 0.5), Vector3(32.4, 1.2, 0.5)],
		[Vector3(28.6, 1.8, 0.8), Vector3(31.6, 1.0, 3.2)]]],
	# Baari (sisämitat x, z = ±3,4, katto 2,9; palkit y > 2,74): 0–3 nurkista (jokainen seinä), 4 hyllyt ja hanat, 5 tiskin takaa,
	# 6 vääntöpöytä läheltä, 7 pöydän jalka ja jakkarat, 8 pelikoneiden seinä, 9 katuikkuna ja tikkanurkka.
	"baari": ["bar_game", [[Vector3(2.9, 2.25, 2.9), Vector3(-1.2, 0.9, -1.6)], [Vector3(-2.8, 2.25, 3.0), Vector3(1.4, 0.9, -1.4)],
		[Vector3(-2.9, 2.3, -2.95), Vector3(1.8, 0.8, 2.6)], [Vector3(2.3, 2.3, -1.75), Vector3(-2.0, 0.9, 1.5)], [Vector3(-1.1, 1.6, -1.5), Vector3(-1.1, 1.5, -3.4)],
		[Vector3(1.25, 1.75, -3.0), Vector3(-2.6, 0.8, -3.02)], [Vector3(1.05, 1.3, 0.05), Vector3(0.0, 0.86, 0.0)], [Vector3(-1.15, 0.5, 0.9), Vector3(0.0, 0.42, 0.0)],
		[Vector3(0.75, 1.5, -0.6), Vector3(3.4, 1.05, -0.55)], [Vector3(-0.6, 1.5, 1.3), Vector3(-2.0, 1.25, 3.4)]]],
	# Mökin tiskiallas (tiski_game.gd; origo = altaan keskikohta työtason pinnassa, pelaaja +Z:ssa, laattaseinä z -0,37, kuivauskaappi
	# y 0,5..1,12): 0 pelin katse kuivauskaappiin, 1 koko työtaso kauempaa, 2 vasen pää (pullo ja sieni), 3 oikea pää (likaiset astiat),
	# 4 hana, 5 allas ylhäältä, 6 välitila ja kaapin alaosa vasemmalta, 7 tason etureuna, 8 oikea seinä kaapin vieressä, 9 vasen seinä.
	"tiski": ["tiski_game", [[Vector3(0.06, 0.46, 0.86), Vector3(0.0, 0.78, -0.215)], [Vector3(0.05, 0.75, 1.25), Vector3(0.05, 0.25, -0.3)],
		[Vector3(-0.15, 0.36, 0.34), Vector3(-0.58, 0.06, -0.18)], [Vector3(0.2, 0.42, 0.42), Vector3(0.66, 0.05, -0.16)],
		[Vector3(0.24, 0.3, 0.14), Vector3(0.0, 0.14, -0.24)], [Vector3(0.02, 0.42, 0.12), Vector3(0.0, -0.1, -0.01)],
		[Vector3(-0.1, 0.32, 0.42), Vector3(-0.62, 0.34, -0.37)], [Vector3(0.5, 0.18, 0.85), Vector3(0.05, -0.08, 0.2)],
		[Vector3(0.45, 0.55, 0.75), Vector3(1.05, 0.55, -0.37)], [Vector3(-0.2, 0.6, 0.75), Vector3(-0.95, 0.6, -0.37)]]],
	# Vaalihuone (kunnantalon sali x -6,6..6,0, z -5,9..2,8, katto 3,2; CanvasLayer-peli omassa SubViewportissa, kuvat pelin omalla
	# kameralla): 0–1 yleiskuvat etunurkista, 2 ikkunaseinä, 3 ikkuna läheltä, 4 oviseinä, 5 oikea seinä, 6 etuseinä lautakunnan
	# takana, 7 lautakunnan pöytä, 8 pöydän tavarat, 9 kopit, 10 uurna, 11 katto ja valaisimet, 12 lippu ja takanurkka.
	"vaalihuone": ["vaalihuone_game", [[Vector3(-5.9, 2.7, 2.3), Vector3(1.5, 0.8, -3.2)], [Vector3(5.4, 2.6, 2.2), Vector3(-2.0, 0.9, -3.5)],
		[Vector3(-2.4, 1.7, -1.8), Vector3(-2.4, 1.9, -5.9)], [Vector3(-1.3, 1.6, -4.4), Vector3(-0.3, 1.9, -5.9)], [Vector3(-2.5, 1.7, -2.4), Vector3(-6.6, 1.2, -2.7)],
		[Vector3(1.0, 1.7, -2.3), Vector3(6.0, 1.3, -2.3)], [Vector3(-0.3, 1.7, -3.2), Vector3(-0.3, 1.2, 2.8)], [Vector3(2.1, 1.75, -1.5), Vector3(-0.2, 0.9, 0.2)],
		[Vector3(0.6, 1.45, -0.9), Vector3(0.5, 0.8, 0.05)], [Vector3(1.0, 1.8, -2.4), Vector3(2.7, 1.2, -5.2)], [Vector3(2.3, 1.5, -2.2), Vector3(3.45, 0.95, -0.95)],
		[Vector3(-4.5, 1.2, 1.8), Vector3(2.0, 3.2, -4.0)], [Vector3(3.6, 1.7, -2.6), Vector3(5.4, 1.4, -5.5)]]],
	# Sotilaskodin linjasto ja sali (x -6,15..2,65, z -7,4..1,55, katto 2,9; linjasto z -0,36..0,36, henkilökunta z 0,66, jono tiskin
	# edestä ovelle (-5,6, -2,6)). 0 koko huone salin nurkasta, 1 linjasto edestä, 2 linjasto takaa (henkilökunnan puoli), 3 takaseinä,
	# 4 vitriini, 5 kahvisäiliö, 6 ikkunaseinä (+X), 7 oviseinä (-X), 8 sali, 9 kioskinurkka takaseinän oikeassa päässä, 10 tiskin
	# etulevy ja tarjotinkisko matalalta, 11 katto ja valaisimet.
	"sotku": ["sotku_game", [[Vector3(-5.2, 2.3, -6.6), Vector3(-0.5, 1.0, 0.5)], [Vector3(-0.4, 1.6, -3.4), Vector3(-0.4, 1.1, 0.3)],
		[Vector3(2.2, 1.7, 0.75), Vector3(-2.0, 0.9, 0.2)], [Vector3(-0.5, 1.7, -1.6), Vector3(-0.5, 1.6, 1.55)],
		[Vector3(-0.2, 1.45, -1.25), Vector3(-0.15, 1.05, 0.0)], [Vector3(0.75, 1.5, -1.0), Vector3(0.98, 1.2, 0.05)],
		[Vector3(-1.0, 1.6, -2.4), Vector3(2.65, 1.4, -2.2)], [Vector3(-2.0, 1.7, -3.0), Vector3(-6.15, 1.2, -3.0)],
		[Vector3(-1.5, 1.8, -1.6), Vector3(-1.8, 0.8, -7.0)], [Vector3(-3.0, 1.6, -2.2), Vector3(-4.6, 1.2, 1.55)],
		[Vector3(-3.4, 1.0, -1.6), Vector3(-0.6, 0.75, -0.3)], [Vector3(1.8, 1.2, -4.5), Vector3(-2.5, 2.9, -0.5)]]],
	# Naisen keittiö ja kuisti (kolmio_kohtaus.gd: oma 3D-maailma SubViewportissa, rakennetaan _kolmio():ssa). --vain=keittio ajaa kaikki
	# nämä rivit. Kolmas alkio = [tila, rivi, ojennettuja lahjoja, väärän oven asukas, ovi auki 0..1]. Kamerat lavastuksen omissa mitoissa
	# [mistä, mihin] ilman hahmoja tai [mistä, mihin, true] hahmojen kanssa. Keittiö (naisen_koti.gd: x ±2,7, z -1,55..3,6, katto 2,6):
	# 0 yleiskuva, 1–2 takanurkat, 3 liesi ja työtaso, 4 ikkuna ja allas, 5 jääkaappi, 6 kattaus, 7 ruusut ja kupit, 8 etuseinä,
	# 9 oikea seinä (ovi, puusohva) ja 10 vasen seinä (kello, astiakaappi), 11 tuolit ja matto, 12 katto ja boordi, 13 astiakaappi.
	# Kuisti (julkisivu z = 0, kynnys y = 0,5): 0 koko julkisivu, 1 ovi, 2 lahjapöytä, 3 vasen ja 4 oikea ikkuna, 5 lamppu ja numero,
	# 6 portaat ja kaide, 7 eteinen ovelta, 8 eteisen takaseinä, 9 eteisen oikea seinä, 10 piha viistosta, 11 polku ja nurmi,
	# 12 katos ja amppeli, 13 eteisen vasen seinä (naulakko), 14 räystäs ja katto kaukaa.
	"keittio": ["kolmio_kohtaus", [[Vector3(0, 2.3, 3.3), Vector3(0, 0.9, -0.6), true], [Vector3(-2.2, 1.6, 2.4), Vector3(2.0, 1.0, -1.4)],
		[Vector3(2.2, 1.6, 2.4), Vector3(-2.0, 1.0, -1.4)], [Vector3(1.4, 1.5, 0.1), Vector3(2.2, 1.15, -1.55)], [Vector3(0.0, 1.5, 0.1), Vector3(0.0, 1.35, -1.55)],
		[Vector3(-1.3, 1.5, 0.2), Vector3(-2.2, 1.05, -1.55)], [Vector3(0.0, 1.45, 1.95), Vector3(0.0, 0.8, 0.7)], [Vector3(-0.85, 1.08, 1.5), Vector3(-0.95, 0.9, 0.65)],
		[Vector3(0, 1.6, -0.5), Vector3(0, 1.0, 3.6)], [Vector3(-1.0, 1.5, 1.9), Vector3(2.7, 1.1, 0.4)], [Vector3(1.0, 1.5, 1.9), Vector3(-2.7, 1.1, 0.6)],
		[Vector3(2.0, 0.9, 2.8), Vector3(0.5, 0.4, 1.1)], [Vector3(0, 1.2, 2.6), Vector3(1.6, 2.6, -1.5)], [Vector3(-0.9, 1.4, 2.6), Vector3(-2.7, 1.0, 1.2)]], ["aamu", 3, 0, 0, 1.0]],
	"kuisti": ["kolmio_kohtaus", [[Vector3(0, 1.7, 6.8), Vector3(0, 1.6, 0), true], [Vector3(0.1, 1.6, 2.7), Vector3(0.0, 1.55, 0.0)],
		[Vector3(-2.5, 1.5, 2.5), Vector3(-1.45, 0.7, 0.75)], [Vector3(-3.3, 1.7, 2.6), Vector3(-2.3, 1.75, 0.0)], [Vector3(3.3, 1.7, 2.6), Vector3(2.3, 1.75, 0.0)],
		[Vector3(0.2, 2.2, 1.9), Vector3(0.0, 2.4, 0.0)], [Vector3(2.7, 1.0, 2.3), Vector3(0.3, 0.45, 0.5)], [Vector3(0.05, 2.0, 0.6), Vector3(0.0, 1.4, -2.7)],
		[Vector3(0.5, 1.9, -0.35), Vector3(-0.5, 1.35, -2.65)], [Vector3(-0.3, 1.9, -0.45), Vector3(1.45, 1.3, -1.8)], [Vector3(-4.6, 2.4, 6.2), Vector3(0, 1.2, 0.5), true],
		[Vector3(1.6, 1.3, 4.6), Vector3(0.0, 0.0, 2.4)], [Vector3(-1.9, 1.5, 2.6), Vector3(-0.6, 2.7, 0.6)], [Vector3(1.2, 1.9, -0.6), Vector3(-0.75, 1.5, -1.9)],
		[Vector3(5.5, 2.2, 9.0), Vector3(0, 2.4, 0)]], ["ovi", 1, 0, 0, 1.0]],
	"kuisti_kiinni": ["kolmio_kohtaus", [[Vector3(0.1, 1.6, 2.7), Vector3(0.0, 1.55, 0.0)]], ["ovi", 0, 0, 0, 0.0]],
	"kuisti_lahjat": ["kolmio_kohtaus", [[Vector3(-2.5, 1.5, 2.5), Vector3(-1.45, 0.7, 0.75), true]], ["ovi", 5, 3, 0, 1.0]],
	"kuisti_vaara": ["kolmio_kohtaus", [[Vector3(0.1, 1.6, 2.7), Vector3(0.0, 1.55, 0.0), true]], ["vaara", 2, 0, 0, 1.0]],
	"kuisti_vaara1": ["kolmio_kohtaus", [], ["vaara", 1, 0, 1, 1.0]],
	"kuisti_vaara2": ["kolmio_kohtaus", [], ["vaara", 1, 0, 2, 1.0]],
	# Vaalan kirkon sali (suvivirsi_game.gd: oma 3D-maailma SubViewportissa, kamerat _lavastus():ssa pelin kameralla ilman mittareita). Sali
	# x ±6, z ±9, alttari z -8,3: 0 sali takaa, 1 alttariseinä, 2 urut, 3 saarnatuoli, kuoro ja virsitaulu, 4 penkit viistosta, 5 vasen sivu
	# ja ikkunanauha, 6 oikea seinä, 7 katto, 8 takaseinä, 9 kaide ja lattia, 10 tyhjä penkki läheltä, 11 alttaripöytä läheltä,
	# 12 soittopöytä, 13 penkit ylhäältä, 14 seurakunta takaa läheltä.
	"suvivirsi": ["suvivirsi_game", [[Vector3(0.0, 2.6, 8.2), Vector3(0.0, 2.1, -9.0)], [Vector3(0.3, 1.8, -3.9), Vector3(0.1, 1.75, -9.0)],
		[Vector3(1.9, 1.8, -4.0), Vector3(4.1, 1.75, -8.4)], [Vector3(-1.2, 1.7, -3.2), Vector3(-3.9, 1.35, -8.6)], [Vector3(0.0, 1.7, 2.8), Vector3(-3.6, 0.45, -1.0)],
		[Vector3(3.4, 1.8, 1.6), Vector3(-6.0, 3.1, -3.4)], [Vector3(-3.4, 2.0, 1.6), Vector3(6.0, 2.4, -3.2)], [Vector3(0.0, 1.5, 4.4), Vector3(0.0, 5.7, -3.2)],
		[Vector3(-1.5, 2.2, -4.0), Vector3(0.8, 1.9, 9.0)], [Vector3(0.0, 1.5, -3.4), Vector3(0.0, 0.3, -6.9)], [Vector3(0.1, 1.15, 2.1), Vector3(2.2, 0.45, 0.8)],
		[Vector3(0.9, 1.75, -6.9), Vector3(0.0, 1.25, -8.35)], [Vector3(2.7, 1.55, -6.3), Vector3(4.1, 1.0, -7.5)], [Vector3(0.2, 4.2, 1.2), Vector3(-1.6, 0.3, -2.2)],
		[Vector3(2.4, 1.25, 1.75), Vector3(3.0, 0.75, -0.6)]]],
	# Paltaniemen kuvakirkko (retki_paltaniemi.gd), rakennetaan _paltaniemi():ssa: ensin pelin kamera kuudessa kävelypaikassa (peli_<paikka>),
	# sitten 0 yleiskuva ovelta, 1 alttari, 2–4 maalaukset, 5 saarnastuoli, 6 penkki päädystä, 7 penkit käytävältä, 8 vasen ja 9 oikea
	# sivuseinä, 10 kuoriaita, 11 ikkuna, 12 ylhäältä, 13 lattia ja matto, 14 penkin hylly takaa.
	"paltaniemi": ["retki_paltaniemi", [[Vector3(2.6, 3.4, 6.4), Vector3(-0.6, 1.0, -4.5)], [Vector3(0.0, 1.7, -2.2), Vector3(0.0, 1.35, -5.9)],
		[Vector3(-4.6, 3.2, -2.6), Vector3(-4.6, 2.35, -5.7)], [Vector3(0.0, 3.2, -2.4), Vector3(0.0, 2.35, -5.7)], [Vector3(4.6, 3.2, -2.6), Vector3(4.6, 2.35, -5.7)],
		[Vector3(4.6, 2.2, -0.9), Vector3(7.2, 1.7, -2.9)], [Vector3(-1.0, 1.3, 2.6), Vector3(-3.0, 0.55, 1.9)], [Vector3(0.0, 1.4, 5.0), Vector3(0.0, 0.7, -3.0)],
		[Vector3(1.0, 3.2, 1.6), Vector3(-8.0, 1.9, -0.6)], [Vector3(-1.0, 3.2, 1.6), Vector3(8.0, 1.9, 0.2)], [Vector3(-0.6, 1.9, -1.8), Vector3(-1.7, 1.4, -4.3)],
		[Vector3(-5.6, 2.2, -3.4), Vector3(-6.6, 2.2, -5.9)], [Vector3(0.0, 13.0, 2.0), Vector3(0.0, 0.0, -0.4)], [Vector3(0.4, 1.7, 3.6), Vector3(0.0, 0.0, 1.0)],
		[Vector3(3.2, 1.5, 4.0), Vector3(3.6, 0.7, 2.1)]]],
	# Kirjastoauto (korin sisätila x -1,72..2,17, z -0,24..2,2, katto 2,09; hylly z -0,2..0,04, tiski x -1,25..-0,35, Maire tiskin takana,
	# Hilja hyllyn edessä; kuvissa sama arvonta, seed_value 7): 0 yleiskuva takanurkasta, 1 tiski, 2 hylly läheltä, 3 hyllyn oikea pää,
	# 4 katto ja yläikkunat, 5 ohjaamon suunta, 6 käytävän toinen kylki (pelaajan selän takana), 7 lattia, 8 tiskin takaseinä, 9 Mairen jalat tiskin takana.
	"kirjastoauto": ["kirjastoauto_game", [[Vector3(1.95, 1.75, 1.75), Vector3(-0.9, 0.8, -0.1)], [Vector3(-0.35, 1.45, 1.15), Vector3(-0.85, 0.85, 0.1)],
		[Vector3(0.05, 1.3, 0.75), Vector3(0.05, 1.12, -0.1)], [Vector3(0.7, 1.4, 1.5), Vector3(1.75, 1.05, -0.1)], [Vector3(0.3, 1.0, 1.75), Vector3(0.4, 2.1, 0.2)],
		[Vector3(0.7, 1.45, 1.5), Vector3(-1.7, 1.15, 0.5)], [Vector3(0.2, 1.5, 0.3), Vector3(0.2, 1.05, 2.2)], [Vector3(1.0, 1.55, 1.6), Vector3(0.2, 0.0, 0.7)],
		[Vector3(-0.3, 1.5, 0.75), Vector3(-1.3, 1.45, -0.5)], [Vector3(-1.6, 1.9, 0.3), Vector3(-0.8, 0.3, -0.1)]]],
	"kipina": ["kipina_game", [[Vector3(-0.15, 1.45, 1.55), Vector3(-0.95, 0.2, 0.85)]]],
	# Puolijoukkueteltta tuli kaminassa (kipina_game.gd, oma lavastus _stage; keskisalko origossa, ovi +Z, kulmat r 2,5, seinä 1,05 m, huippu
	# 2,85 m, kamina (0, 0, 0,36), pelaaja (-0,5, 0, 0,78), nukkujat 95..275 astetta). Kolmas alkio = pelin muuttujat ennen kuvia (tasainen
	# tuli). 0 yleiskuva ovelta, 1 perältä ovelle, 2 katto ja huippu, 3 kamina edestä, 4 kamina oikealta, 5 sytytyslaatikko, 6 halkopino,
	# 7 vasemman puolen ja 8 oikean puolen nukkujat, 9 vasen seinä ja räystäs, 10 lyhty ja salko, 11 oikea etuseinä ja helma, 12 vasen
	# etuseinä, 13 piippu ja katon läpivienti, 14 ylhäältä.
	"teltta": ["kipina_game", [[Vector3(0.0, 1.45, 1.55), Vector3(0.0, 0.75, -1.5)], [Vector3(0.9, 1.4, -1.35), Vector3(-0.1, 0.55, 1.7)],
		[Vector3(0.9, 0.7, 1.1), Vector3(0.0, 2.6, -0.2)], [Vector3(0.45, 0.95, 1.4), Vector3(0.0, 0.5, 0.36)],
		[Vector3(1.15, 0.8, 0.05), Vector3(0.0, 0.48, 0.32)], [Vector3(-0.55, 1.0, 1.75), Vector3(-0.95, 0.3, 0.95)],
		[Vector3(1.15, 0.9, 1.6), Vector3(0.8, 0.15, 0.62)], [Vector3(0.1, 1.35, -0.2), Vector3(-1.9, 0.2, -0.7)],
		[Vector3(-0.1, 1.45, -0.2), Vector3(1.45, 0.15, -1.2)], [Vector3(-0.5, 1.2, -0.7), Vector3(-2.3, 1.0, -0.9)],
		[Vector3(-0.6, 1.5, -0.95), Vector3(-0.05, 1.7, -0.03)], [Vector3(1.1, 0.75, 0.9), Vector3(2.1, 0.35, 1.2)],
		[Vector3(-0.5, 1.1, 1.0), Vector3(-1.9, 0.6, 1.3)], [Vector3(0.7, 1.7, 1.2), Vector3(0.0, 2.35, 0.2)],
		[Vector3(0.05, 2.35, 0.9), Vector3(0.0, 0.0, -0.3)]],
		{"auto_rumors": false, "_phase": "tend", "_lit": true, "_fuel": 0.6, "_temp": 55.0, "_air": 0.6}],
	# Naisen olohuone (rasvanappi_hall.gd _build_living) ja sitä käyttävät pelit sekä makasiinin takahuone (sama skripti, ei saa muuttua):
	# rakennetaan _olohuone():ssa, kamerat hallin omissa mitoissa (x 0..12, z 0..7, seinä 2,6 m).
	"olohuone": ["", [[Vector3(6.0, 1.7, 6.6), Vector3(6.0, 1.2, 0.0)], [Vector3(3.2, 1.5, 3.6), Vector3(1.4, 0.9, 0.0)],
		[Vector3(5.2, 1.5, 3.4), Vector3(5.3, 0.9, 0.0)], [Vector3(7.6, 1.5, 3.4), Vector3(8.0, 1.3, 0.0)], [Vector3(8.6, 1.6, 4.0), Vector3(11.4, 1.0, 0.9)],
		[Vector3(5.5, 1.6, 2.4), Vector3(9.4, 0.6, 6.3)], [Vector3(5.6, 1.6, 2.6), Vector3(2.4, 0.5, 6.6)], [Vector3(4.2, 1.5, 3.2), Vector3(0.0, 1.0, 3.9)],
		[Vector3(7.4, 1.5, 5.2), Vector3(12.0, 1.3, 3.4)], [Vector3(1.2, 2.3, 6.4), Vector3(9.0, 0.4, 1.6)], [Vector3(10.9, 2.3, 6.5), Vector3(3.0, 0.4, 1.4)],
		[Vector3(2.6, 1.1, 2.0), Vector3(1.3, 0.75, 0.3)], [Vector3(6.9, 0.9, 5.2), Vector3(6.0, 0.35, 6.4)]]],
	"olohuone_oletus": ["", [[Vector3(6.0, 1.7, 6.6), Vector3(6.0, 1.2, 0.0)], [Vector3(10.9, 2.3, 6.5), Vector3(3.0, 0.4, 1.4)]]],
	"olohuone_rasva": ["", []],
	"olohuone_lettu": ["", [[Vector3(6.0, 2.6, 7.4), Vector3(6.0, 0.9, 2.6)]]],
	"olohuone_tuppi": ["", [[Vector3(6.0, 2.6, 7.4), Vector3(6.0, 0.9, 2.6)]]],
	"olohuone_karaoke": ["", [[Vector3(6.0, 2.6, 7.4), Vector3(6.0, 0.9, 2.6)]]],
	"makasiini": ["", [[Vector3(6.0, 1.7, 6.6), Vector3(6.0, 1.2, 0.0)], [Vector3(1.2, 2.3, 6.4), Vector3(9.0, 0.4, 1.6)], [Vector3(10.9, 2.3, 6.5), Vector3(3.0, 0.4, 1.4)]]],
}
## Olohuoneen paikka kuvissa: pelissä halli on Vaalassa noin 4 km origosta, jossa sijainti pyöristyy 0,2 mm:iin (kauempana ohuet kerrokset eri
## solmuissa välkkyvät). Läpimenotarkistus (--lapi) ajetaan origossa, jotta mitat ovat tarkkoja.
const OLOHUONE_PAIKKA := Vector3(2950, 40, -2840)

var _out := "user://minihuoneet"
var _lapi := false
var _aurinko: DirectionalLight3D


func _ready() -> void:
	var vain: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.substr(7).split(",")
		elif a == "--lapi":
			_lapi = true
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	_env()
	_aja.call_deferred(vain)


## Pelin päivänvalo (main.gd: taivas, iltapäivän aurinko, SSAO), sama kuin sisatilat_kuvat.gd:ssä.
func _env() -> void:
	var sky := Sky.new()
	sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 145, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	_aurinko = sun


func _aja(vain: PackedStringArray) -> void:
	for id: String in HUONEET:
		if HUONEET[id][0] == "kolmio_kohtaus":
			if vain.is_empty() or id in vain or "keittio" in vain:
				await _kolmio(id)
			continue
		if not vain.is_empty() and not id in vain:
			continue
		if id == "teatteri":
			await _teatteri(id)
			continue
		if id.begins_with("olohuone") or id == "makasiini":
			await _olohuone(id)
			continue
		if id == "paltaniemi":
			await _paltaniemi(id)
			continue
		var t0 := Time.get_ticks_msec()
		var g: Node = load("res://scripts/%s.gd" % HUONEET[id][0]).new()
		if id == "kirjastoauto":
			g.seed_value = 7  # sama arvonta (selkien värit, Hiljan paikka) ennen- ja jälkeen-kuvissa
		add_child(g)
		if HUONEET[id].size() > 2:  # pelin tila kuviin (esim. teltan kaminassa tuli)
			for k: String in HUONEET[id][2]:
				g.set(k, HUONEET[id][2][k])
		var ms := Time.get_ticks_msec() - t0
		var luvut := [0, 0, 0]
		_laske(g, luvut)
		print("HUONE %s: %d ms, solmuja %d, meshejä %d, valoja %d" % [id, ms, luvut[0], luvut[1], luvut[2]])
		for i in 12:
			await get_tree().process_frame
		await Ruutu.kuva(self, "%s/%s_peli.png" % [_out, id])
		print("kuva ", id, "_peli")
		if _lapi:
			var hahmot := []
			Asento._chars(g, hahmot)
			var lapi := 0
			var tarkistettu := 0
			for c: Node3D in hahmot:
				if c.is_visible_in_tree():
					lapi += Asento.solids(c, self, 2.0)
					tarkistettu += 1
			print("LAPIMENOT %s: %d läpimenoa, hahmoja %d" % [id, lapi, tarkistettu])
		var kamerat: Array = HUONEET[id][1]
		# Peli, joka on itse CanvasLayer ja piirtää huoneen omaan SubViewportiinsa (own_world_3d, esim. sotku_game.gd): lisäkamera
		# pelin omaan 3D-maailmaan (_stage); pelin oma taso jää näkyviin (siinä on SubViewport), mittarit piiloon.
		var lava: Node3D = g if g is Node3D else (g.get("_stage") as Node3D)
		if id == "suvivirsi":  # pelin omalla kameralla (sama kuvakulma ja valotus kuin pelissä)
			await _lavastus(id, g, kamerat)
		elif lava != null and not kamerat.is_empty():
			g.process_mode = Node.PROCESS_MODE_DISABLED
			for l: Node in g.find_children("*", "CanvasLayer", true, false):
				(l as CanvasLayer).visible = false
			var cam := Camera3D.new()
			cam.fov = 60.0
			if id == "tiski":  # peli käyttää omaa ympäristöään ja näkyvyyskerrostaan
				cam.environment = g._cam.environment
				cam.cull_mask = g.LAYER
			elif g is Node3D and g.get("_env") is Environment:
				cam.environment = g.get("_env")  # pelin oma sisävalo (esim. jaahalli_game.gd)
			if g is Node3D:
				add_child(cam)
			else:
				lava.add_child(cam)
			for k in kamerat.size():
				cam.look_at_from_position(kamerat[k][0], kamerat[k][1], Vector3.UP)
				cam.make_current()
				for i in 2:
					await get_tree().process_frame
				await Ruutu.kuva(self, "%s/%s_%d.png" % [_out, id, k])
				print("kuva ", id, "_", k)
			cam.queue_free()
		g.queue_free()
		for i in 3:
			await get_tree().process_frame
	print("VALMIS")
	get_tree().quit()


## Naisen keittiö ja kuisti (kolmio_kohtaus.gd, Vaalan kohde kuten pelissä). Lavastus on CanvasLayerin SubViewportissa omassa
## 3D-maailmassaan, joten lisäkamerat asetetaan lavastuksen (_stage) lapsiksi. Kuvat: <id>_peli.png (pelin kamera ja tekstilaatikko),
## <id>_peli_ilman.png (ilman tekstejä) ja <id>_<n>.png (HUONEET-taulun kamerat; hahmot piilossa, ellei kamerassa ole true).
func _kolmio(id: String) -> void:
	var kolmio: GDScript = load("res://scripts/kolmiomittaus.gd")
	var info: Dictionary = kolmio.SITES["vaala"]
	var v: Array = HUONEET[id][2]
	var t0 := Time.get_ticks_msec()
	var ui: Node = load("res://scripts/kolmio_kohtaus.gd").new()
	ui.mode = v[0]
	ui.site = "vaala"
	ui.woman = info.woman
	ui.friends = info.friends
	ui.gifts = info.gifts
	ui.resident = kolmio.WRONG_DOORS["vaala"][v[3]]
	ui.stats = "Mittauksia 3  ·  Ympyröitä 3  ·  Vääriä ovia 1"
	ui.auto = false
	add_child(ui)
	ui._line = v[1]; ui._given = v[2]; ui._door = v[4]; ui._door_to = v[4]; ui._line_t = 9.0
	var ms := Time.get_ticks_msec() - t0
	var luvut := [0, 0, 0]
	_laske(ui._stage, luvut)
	print("HUONE %s: %d ms, solmuja %d, meshejä %d, valoja %d" % [id, ms, luvut[0], luvut[1], luvut[2]])
	for i in 30:
		await get_tree().process_frame
	await Ruutu.kuva(self, "%s/%s_peli.png" % [_out, id])
	print("kuva ", id, "_peli")
	ui._view.visible = false
	for i in 2:
		await get_tree().process_frame
	await Ruutu.kuva(self, "%s/%s_peli_ilman.png" % [_out, id])
	print("kuva ", id, "_peli_ilman")
	if _lapi:
		var lapi := 0
		for nimi: String in ui._people:
			lapi += Asento.solids(ui._people[nimi], ui._stage, 2.0)
		print("LAPIMENOT %s: %d läpimenoa, hahmoja %d" % [id, lapi, ui._people.size()])
	var kamerat: Array = HUONEET[id][1]
	if not kamerat.is_empty():
		var cam := Camera3D.new()
		cam.fov = 60.0
		ui._stage.add_child(cam)
		for k in kamerat.size():
			var mista: Vector3 = kamerat[k][0]
			cam.transform = Transform3D(Basis.looking_at(kamerat[k][1] - mista, Vector3.UP), mista)  # lavastuksen kehyksessä
			cam.make_current()
			var hahmot: bool = kamerat[k].size() > 2 and kamerat[k][2]
			for nimi: String in ui._people:
				(ui._people[nimi] as Node3D).visible = hahmot
			for nimi: String in ui._props:  # käsissä pidettävät lahjat hahmojen mukana; pöydälle lasketut jäävät näkyviin
				(ui._props[nimi] as Node3D).visible = hahmot or v[2] > 0
			for i in 3:
				await get_tree().process_frame
			await Ruutu.kuva(self, "%s/%s_%d.png" % [_out, id, k])
			print("kuva ", id, "_", k)
		cam.queue_free()
	ui.queue_free()
	for i in 3:
		await get_tree().process_frame


## Vaalan kirkon sali: lavastus on pelin SubViewportissa omassa maailmassaan, joten lisäkuvat otetaan pelin omalla kameralla (cam())
## mittarit piilotettuina. Kuvat <id>_peli_ilman.png ja <id>_<n>.png.
func _lavastus(id: String, g: Node, kamerat: Array) -> void:
	g.set_hud(false)
	g.set_process(false)
	for k in range(-1, kamerat.size()):
		if k >= 0:
			(g.cam() as Camera3D).look_at_from_position(kamerat[k][0], kamerat[k][1])
		for i in 3:
			await get_tree().process_frame
		var nimi := "%s_%s" % [id, "peli_ilman" if k < 0 else str(k)]
		await Ruutu.kuva(self, "%s/%s.png" % [_out, nimi])
		print("kuva ", nimi)


## Paltaniemen kuvakirkko (retkikohde): sama paikka kuin pelissä (main.gd RETKI_INT_POS), sisään enter():illä. Pelin kamera seuraa
## kävelijää, joten pelikuvat otetaan kuudesta kävelypaikasta; lisäkamerat huoneen omissa mitoissa ilman kävelijää.
func _paltaniemi(id: String) -> void:
	var t0 := Time.get_ticks_msec()
	var g: Node3D = load("res://scripts/%s.gd" % HUONEET[id][0]).new()
	g.position = Vector3(0, 0, -8000)
	add_child(g)
	g.enter()
	var ms := Time.get_ticks_msec() - t0
	var luvut := [0, 0, 0]
	_laske(g, luvut)
	print("HUONE %s: %d ms, solmuja %d, meshejä %d, valoja %d" % [id, ms, luvut[0], luvut[1], luvut[2]])
	for i in 12:
		await get_tree().process_frame
	for paikka: Array in [["ovi", g.walker.position], ["maalaukset", g.spots.maalaukset[0]], ["suntio", g.spots.suntio[0] + Vector3(0.6, 0, 0.3)],
			["puutarha", Vector3(4.6, 0, -3.2)], ["kaytava", Vector3(0, 0, 1.1)], ["takana", Vector3(-3.0, 0, 3.6)]]:
		g.walker.position = paikka[1]
		for i in 4:
			await get_tree().process_frame
		await Ruutu.kuva(self, "%s/%s_peli_%s.png" % [_out, id, paikka[0]])
		print("kuva ", id, "_peli_", paikka[0])
		if _lapi:
			print("LAPIMENOT %s (kävelijä, %s): %d läpimenoa" % [id, paikka[0], Asento.solids(g.walker._body, self, 2.0)])
	if _lapi:
		print("LAPIMENOT %s (suntio): %d läpimenoa" % [id, Asento.solids(g._verger, self, 2.0)])
	g.walker.visible = false
	g.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	cam.fov = 60.0
	g.add_child(cam)
	var kamerat: Array = HUONEET[id][1]
	for k in kamerat.size():
		var mista: Vector3 = kamerat[k][0]
		cam.transform = Transform3D(Basis.looking_at(kamerat[k][1] - mista, Vector3.UP), mista)
		cam.make_current()
		for i in 2:
			await get_tree().process_frame
		await Ruutu.kuva(self, "%s/%s_%d.png" % [_out, id, k])
		print("kuva ", id, "_", k)
	g.queue_free()
	for i in 3:
		await get_tree().process_frame


## Kaupunginteatterin lavamies (teatteri_game.gd). Tilat: esirippu (alku, köysi 4), tupa (1. näytös, ukkospelti), poyta (esineen valinta),
## metsa (2. näytös kuun kanssa, köysi 1), kumarrus (näyttelijät rivissä). Kuvat <id>_peli_<tila>.png pelin kamerasta ilman mittareita.
## --lapi: lavamies joka asemalla ja polulla juosten, näyttelijät odotuspaikoilla ja lavalla sekä inspisientti (Asento.solids).
func _teatteri(id: String) -> void:
	var t0 := Time.get_ticks_msec()
	var g: Node3D = load("res://scripts/teatteri_game.gd").new()
	g.bot = true
	g.seed_i = 3
	add_child(g)
	var ms := Time.get_ticks_msec() - t0
	var luvut := [0, 0, 0]
	_laske(g, luvut)
	print("HUONE %s: %d ms, solmuja %d, meshejä %d, valoja %d" % [id, ms, luvut[0], luvut[1], luvut[2]])
	for i in 12:
		await get_tree().process_frame
	await Ruutu.kuva(self, "%s/%s_peli.png" % [_out, id])
	print("kuva ", id, "_peli")
	g._hud.visible = false
	for tila: String in ["esirippu", "tupa", "poyta", "metsa", "kumarrus"]:
		await _teatteri_tila(g, tila)
		await Ruutu.kuva(self, "%s/%s_peli_%s.png" % [_out, id, tila])
		print("kuva ", id, "_peli_", tila)
	if _lapi:
		await _teatteri_lapi(g, id)
	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	var kamerat: Array = HUONEET[id][1]
	var nyt := ""
	for k in kamerat.size():
		if kamerat[k][2] != nyt:
			nyt = kamerat[k][2]
			await _teatteri_tila(g, nyt)
		cam.look_at_from_position(kamerat[k][0], kamerat[k][1], Vector3.UP)
		cam.make_current()
		for i in 2:
			await get_tree().process_frame
		await Ruutu.kuva(self, "%s/%s_%d.png" % [_out, id, k])
		print("kuva ", id, "_", k)
	cam.queue_free()
	g.queue_free()
	for i in 3:
		await get_tree().process_frame


func _teatteri_tila(g: Node3D, tila: String) -> void:
	var asema: String = {"esirippu": "koysi3", "tupa": "ukkonen", "poyta": "poyta", "metsa": "koysi0", "kumarrus": "koysi3",
		"veto": "koysi3", "ravistus": "ukkonen", "kanto": "anna_L"}[tila]
	var alhaalla: Array = {"esirippu": [true, false, false, true], "metsa": [false, true, true, false]}.get(tila, [true, false, false, false])
	g._st = "loppu" if tila == "kumarrus" else "esitys"
	g._kumarrukset = 1 if tila == "kumarrus" else 0
	g._choosing = tila == "poyta"
	g._line = 5
	g._walk.clear()
	g._furniture.visible = tila != "metsa"
	for i in 4:
		g._fly_down[i] = alhaalla[i]
		g._fly_y[i] = float(g._fly_base[i]) + (0.0 if alhaalla[i] else 6.2)
	var paikat: Dictionary = {"tupa": {"hilma": Vector3(-0.8, 0, -2.0), "matti": Vector3(-2.1, 0, -1.7)},
		"metsa": {"hilma": Vector3(-1.0, 0, -2.0), "neuvos": Vector3(1.0, 0, -1.9), "matti": g.WAIT_SPOT["L"]},
		"kumarrus": {"matti": Vector3(-1.35, 0, -0.75), "hilma": Vector3(0, 0, -0.75), "neuvos": Vector3(1.35, 0, -0.75)}}.get(tila,
		{"hilma": Vector3(-0.8, 0, -2.0)})
	for n: String in g._actors:
		var a: Node3D = g._actors[n]
		a.visible = paikat.has(n)
		if a.visible:
			a.position = paikat[n]
			a.rotation.y = PI
			a.play("Idle", 0.0)
	g._s = g.station_s(asema)
	g._place_player(0.0)
	g._pl.clear_ik()
	g._busy_kind = {"veto": "koysi", "ravistus": "ukkonen"}.get(tila, "")
	g._busy_rope = 3 if tila == "veto" else -1
	g._busy = 0.6
	if tila == "kanto":
		g._carry["pl"] = g._props["pannu"]
	elif g._carry.has("pl"):
		g._carry.erase("pl")
		g._props["pannu"].position = g._prop_home["pannu"]
	for i in 30:
		g._animate(0.2)
	g._frame_cam(1.0)
	g._cam.current = true
	for i in 4:
		await get_tree().process_frame


## Lähikuva lavamiehen otteesta omalla kameralla (peli ei piirrä sitä läheltä).
func _teatteri_lahikuva(nimi: String, paikka: Vector3, kohde: Vector3) -> void:
	var vanha := get_viewport().get_camera_3d()
	var c := Camera3D.new()
	add_child(c)
	c.fov = 50.0
	c.look_at_from_position(paikka, kohde)
	c.make_current()
	for i in 3:
		await get_tree().process_frame
	await Ruutu.kuva(self, "%s/teatteri_%s.png" % [_out, nimi])
	print("kuva teatteri_", nimi)
	c.queue_free()
	if is_instance_valid(vanha):
		vanha.make_current()


func _teatteri_lapi(g: Node3D, id: String) -> void:
	var luku := [0, 0]  # läpimenot, tarkistetut asennot
	var tarkista := func(a: Node3D, mita: String) -> void:
		var k := Asento.solids(a, self, 1.2)
		if k > 0:
			print("  LAPI-PAIKKA %s: %d (%s)" % [mita, k, a.position.snapped(Vector3.ONE * 0.01)])
		luku[0] += k
		luku[1] += 1
	for tila: String in ["tupa", "metsa"]:
		await _teatteri_tila(g, tila)
		for st: Dictionary in g._stations:
			g._s = st.s
			g._dir = 0
			g._place_player(0.0)
			for i in 2:
				await get_tree().process_frame
			tarkista.call(g._pl, "%s asema %s" % [tila, st.id])
		for nimi: String in g._actors:
			g._actors[nimi].visible = false
		for nimi: String in g._actors:
			for p: Vector3 in [g.WAIT_SPOT["L"], g.WAIT_SPOT["R"], g.OFF_SPOT["L"], g.OFF_SPOT["R"], Vector3(-2.1, 0, -1.7), Vector3(1.4, 0, -1.8)]:
				if nimi != "matti" and absf(p.x) > 5.0 and p != g.WAIT_SPOT["R"]:
					continue
				var a: Node3D = g._actors[nimi]
				a.visible = true
				a.position = p
				a.rotation.y = PI
				a.play("Idle", 0.0)
				for i in 2:
					await get_tree().process_frame
				tarkista.call(a, "%s %s" % [tila, nimi])
			g._actors[nimi].visible = false
		tarkista.call(g._dir_node, tila + " inspisientti")
	# Köysien veto kahdessa vaiheessa.
	for koysi in 4:
		for vaihe: float in [1.1, 0.9, 0.35]:  # ylhäällä, alhaalla, ote liukuu ylös
			g._s = g.station_s("koysi%d" % koysi)
			g._place_player(0.0)
			g._busy_kind = "koysi"
			g._busy_rope = koysi
			g._busy = vaihe
			g._animate(0.5)
			for i in 20:
				await get_tree().process_frame
			tarkista.call(g._pl, "köyden %d veto %.2f" % [koysi + 1, vaihe])
			var valit := []  # ranteen vaakaetäisyys köyden keskilinjasta: otteessa noin 0,08 m (V-811)
			for luu: String in ["hand_r", "hand_l"]:
				var r: Vector3 = g.to_local(g._pl.to_global(g._pl.bone_position(luu)))
				valit.append(Vector2(r.x - g.ROPE_X[koysi], r.z - (g.RAIL_Z - 0.1)).length())
			print("OTE köysi %d vaihe %.2f: oikea ranne %.2f m, vasen %.2f m köydestä" % [koysi + 1, vaihe, valit[0], valit[1]])
			if maxf(valit[0], valit[1]) > 0.13:
				print("TESTI VIKA teatteri: käsi ei yllä köyteen %d (%.2f m)" % [koysi + 1, maxf(valit[0], valit[1])])
			if koysi == 1:
				await _teatteri_lahikuva("ote_koysi_%d" % roundi(vaihe * 100.0), Vector3(g.ROPE_X[koysi] - 1.25, 1.75, -1.75), Vector3(g.ROPE_X[koysi], 1.35, -2.95))
	g._s = g.station_s("ukkonen")
	g._place_player(0.0)
	g._busy_kind = "ukkonen"
	g._busy = 0.6
	g._animate(0.5)
	for i in 3:
		await get_tree().process_frame
	for luu: String in ["hand_r", "hand_l"]:
		var tanko: Vector3 = g._sheet.to_global(Vector3(0.05, -2.25, 0.0))
		var ranne: Vector3 = g._pl.to_global(g._pl.bone_position(luu))
		var vali := Vector2(ranne.x - tanko.x, ranne.y - tanko.y).length()  # tanko on z:n suuntainen
		print("OTE ukkospelti %s: ranne %.2f m tangosta" % [luu, vali])
		if vali > 0.13:
			print("TESTI VIKA teatteri: %s ei yllä ukkospellin tankoon (%.2f m)" % [luu, vali])
	tarkista.call(g._pl, "ukkospellin ravistus")
	await _teatteri_lahikuva("ote_ukkospelti", Vector3(-8.0, 1.75, -0.9), Vector3(-9.0, 1.15, -2.2))
	g._pl.clear_grip("_r")
	g._pl.clear_grip("_l")
	g._askel = Vector3.ZERO
	g._busy_kind = ""
	g._pl.clear_ik()
	# Juoksu takakautta: polku 0,45 metrin välein molempiin suuntiin.
	for suunta: int in [1, -1]:
		var s := 0.0
		while s < float(g._path_len[-1]):
			g._s = s
			g._dir = suunta
			g._place_player(0.0)
			for i in (20 if s == 0.0 else 2):  # alussa odotetaan, että siirtymä seisonnasta juoksuun on ohi
				await get_tree().process_frame
			tarkista.call(g._pl, "juoksu %d s %.2f" % [suunta, s])
			s += 0.45
	g._dir = 0
	print("LAPIMENOT %s: %d läpimenoa, asentoja %d" % [id, luku[0], luku[1]])


func _laske(n: Node, luvut: Array) -> void:
	luvut[0] += 1
	if n is MeshInstance3D:
		luvut[1] += 1
	elif n is Light3D:
		luvut[2] += 1
	for c in n.get_children():
		_laske(c, luvut)


## Olohuoneen kalusteiden pohja esteitä (rasvanappi_game.gd OBST) vasten: jokainen huoneen verkon kärki kontaajan korkeudella
## (0,06…0,9 m) on jonkin esteen sisällä tai seinän vieressä (alle 0,2 m; kontaajan keskipiste ei pääse 0,43 m lähemmäs seinää).
## Näin näkyvä kaluste ja törmäys vastaavat toisiaan. Ylitys yli 3 cm on vika; pehmeäksi merkityt osat (matto, jukkapalmun lehdet) ohitetaan.
func _esteet(id: String, hall: Node3D, obst: Array, room: Vector2) -> void:
	var pahin := {}  # esteen numero -> [ylitys m, paikka]
	var kaanto := hall.global_transform.affine_inverse()
	for mi: MeshInstance3D in hall.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or _pehmea(mi, hall):
			continue
		var x := kaanto * mi.global_transform
		for v: Vector3 in mi.mesh.get_faces():
			var p := x * v
			if p.y < 0.06 or p.y > 0.9:
				continue
			if p.x < 0.2 or p.z < 0.2 or p.x > room.x - 0.2 or p.z > room.y - 0.2:
				continue
			var lahin := -1
			var matka := 1e9
			for i in obst.size():
				var r: Rect2 = obst[i]
				var d := Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.z, p.z - r.end.y), 0.0)).length()
				if d < matka:
					matka = d
					lahin = i
			if matka > float((pahin.get(lahin, [0.0]) as Array)[0]):
				pahin[lahin] = [matka, p]
	var vikoja := 0
	for i: int in pahin:
		var m: float = pahin[i][0]
		if m > 0.03:
			vikoja += 1
			print("TESTI VIKA %s: kaluste ylittää esteen %d %.3f m kohdassa %s" % [id, i, m, pahin[i][1]])
		elif m > 0.001:
			print("  este %d: ylitys %.3f m kohdassa %s (sallittu alle 0,03)" % [i, m, pahin[i][1]])
	print("ESTEET %s: %d ylitystä, esteitä %d" % [id, vikoja, obst.size()])


static func _pehmea(n: Node, juuri: Node) -> bool:
	var k := n
	while k != null and k != juuri:
		if k.has_meta("pehmea"):
			return true
		k = k.get_parent()
	return false


## Naisen olohuone (rasvanappi_hall.gd) ja sitä käyttävät pelit. id: "olohuone" (pelkkä huone pelin väreissä, kolmiomittaus.gd
## RASVA_RULES), "olohuone_oletus" (oletusvärit), "makasiini" (takahuone, tyyli tyhjä), "olohuone_rasva" (Rasvanappi: esittely, pimeä,
## valot, oma näkymä), "olohuone_lettu", "olohuone_tuppi" ja "olohuone_karaoke" (iltakivat). Kuvat hallin omalla ympäristöllä ja
## näkyvyyskerroksella (LAYER), kuten pelissä; lisäkamerat hallin omissa mitoissa.
func _olohuone(id: String) -> void:
	var hall_s: GDScript = load("res://scripts/rasvanappi_hall.gd")
	var rasva: GDScript = load("res://scripts/rasvanappi_game.gd")
	var kolmio: GDScript = load("res://scripts/kolmiomittaus.gd")
	var looks: GDScript = load("res://scripts/looks.gd")
	var tyyli: Dictionary = (kolmio.RASVA_RULES["vaala"] as Dictionary).get("style", {})
	var juuri := Node3D.new()
	add_child(juuri)
	var ankkuri := Node3D.new()
	juuri.add_child(ankkuri)
	ankkuri.position = Vector3.ZERO if _lapi else OLOHUONE_PAIKKA
	var ihmiset := [{"id": "pelaaja", "name": "Sinä", "look": looks.player()}, {"id": "tero", "name": "Tero", "look": rasva.real_look("tero")},
		{"id": "timo", "name": "Timo", "look": rasva.real_look("timo")}, {"id": "katja", "name": "Katja", "look": rasva.real_look("katja")}]
	var t0 := Time.get_ticks_msec()
	var g: Node = null
	var hall: Node3D = null
	match id:
		"olohuone", "olohuone_oletus", "makasiini":
			hall = hall_s.new()
			hall.room = rasva.ROOM
			hall.door_y = rasva.DOOR_Y
			hall.style = tyyli if id == "olohuone" else ({"olohuone": true} if id == "olohuone_oletus" else {})
			juuri.add_child(hall)
			hall.top_level = true
			hall.global_transform = Transform3D(Basis(), ankkuri.global_position + Vector3(0, 250, 0))
			hall.build(rasva.OBST, [], {}, _aurinko)
			hall.cam.current = true
		"olohuone_rasva":
			g = rasva.new()
			g.people = kolmio.RASVA_PEOPLE["vaala"]
			g.rules = (kolmio.RASVA_RULES["vaala"] as Dictionary).duplicate(true)
			g.anchor = ankkuri
			g.sun = _aurinko
			add_child(g)
			hall = g._hall
		"olohuone_tuppi":
			g = load("res://scripts/tuppi_game.gd").new()
			g.anchor = ankkuri
			g.sun = _aurinko
			g.style = tyyli
			g.lines = kolmio.TUPPI_LINES["vaala"]
			g.seats = [ihmiset[0], ihmiset[1], ihmiset[3], ihmiset[2]]
			add_child(g)
			hall = g._hall
		_:
			g = load("res://scripts/%s.gd" % ("lettu_game" if id == "olohuone_lettu" else "ilta_karaoke")).new()
			g.anchor = ankkuri
			g.sun = _aurinko
			g.style = tyyli
			g.lines = (kolmio.LETTU_LINES if id == "olohuone_lettu" else kolmio.KARAOKE_LINES)["vaala"]
			g.people = ihmiset
			add_child(g)
			hall = g._hall
	var ms := Time.get_ticks_msec() - t0
	var luvut := [0, 0, 0]
	_laske(hall, luvut)
	print("HUONE %s: %d ms, solmuja %d, meshejä %d, valoja %d" % [id, ms, luvut[0], luvut[1], luvut[2]])
	for i in 12:
		await get_tree().process_frame
	await Ruutu.kuva(self, "%s/%s_peli.png" % [_out, id])
	print("kuva ", id, "_peli")
	if id == "olohuone_lettu":  # kisa kesken: tekoäly syö kaikkien puolesta (kolmannekset irtoavat, haarukka suulle, nainen tuo lisää)
		g.auto = true
		var alussa := (g._stacks[0] as Array).size() * 3
		var syoty := 0
		for i in 3000:
			await get_tree().process_frame
			syoty = 0
			for e: Dictionary in g._eaters:
				syoty += int(e.get("bites", 0))
			if syoty >= 9:
				break
		await Ruutu.kuva(self, "%s/%s_kesken.png" % [_out, id])
		print("kuva ", id, "_kesken")
		var jaljella := 0
		for l: Node3D in g._stacks[0]:
			jaljella += l.get_child_count()
		if syoty < 9 or jaljella >= alussa:
			print("TESTI VIKA lettukisa: haukkuja %d, pelaajan paloja %d / %d" % [syoty, jaljella, alussa])
	if _lapi:
		var hahmot := []
		Asento._chars(hall, hahmot)
		var lapi := 0
		var tarkistettu := 0
		for c: Node3D in hahmot:
			if c.is_visible_in_tree():
				lapi += Asento.solids(c, self, 2.0)
				tarkistettu += 1
		print("LAPIMENOT %s: %d läpimenoa, hahmoja %d" % [id, lapi, tarkistettu])
		if id == "olohuone" or id == "olohuone_oletus":
			_esteet(id, hall, rasva.OBST, rasva.ROOM)
	if g != null:
		g.process_mode = Node.PROCESS_MODE_DISABLED
		if g is CanvasLayer:
			(g as CanvasLayer).visible = false
		for l: Node in g.find_children("*", "CanvasLayer", true, false):
			(l as CanvasLayer).visible = false
	if id == "olohuone_rasva":
		# Pelin vaiheet ilman mittareita: esittelyrivi, pelikamera valoissa ja pimeässä (kattolamppu pois, pelaajan näkövalo) ja oma näkymä.
		hall.crawl_start()
		var paikat := [Vector2(3.0, 2.0), Vector2(6.5, 2.4), Vector2(10.0, 3.6), Vector2(6.0, 4.8), Vector2(3.0, 5.0)]
		var oma: int = hall.crawlers.size() - 1  # pelaajan konttaaja on viimeinen
		var omap := Vector2(4.75, 3.5)
		for i in oma:
			hall.place(i, paikat[i], 0.6 * i, 0.0, false)
		hall.place(oma, omap, 0.0, 0.0, false)
		hall.cam.current = true
		for vaihe: Array in [["valot", 1.0], ["pimea", 0.0]]:
			hall.set_lit(vaihe[1])
			hall.set_sight(omap, 2.6)
			for i in 3:
				await get_tree().process_frame
			await Ruutu.kuva(self, "%s/%s_%s.png" % [_out, id, vaihe[0]])
			print("kuva ", id, "_", vaihe[0])
		hall.set_fps(true)
		for kulma: float in [0.0, PI * 0.5, PI, -PI * 0.5]:
			hall.place(oma, omap, kulma, 0.0, false)
			for vaihe: Array in [["valot", 1.0], ["pimea", 0.0]]:
				hall.set_lit(vaihe[1])
				for i in 3:
					await get_tree().process_frame
				var nimi := "%s_fps%d_%s" % [id, roundi(rad_to_deg(kulma)), vaihe[0]]
				await Ruutu.kuva(self, "%s/%s.png" % [_out, nimi])
				print("kuva ", nimi)
		hall.set_fps(false)
		hall.set_lit(1.0)
	var kamerat: Array = HUONEET[id][1]
	if not kamerat.is_empty():
		var cam := Camera3D.new()
		cam.fov = 60.0
		cam.cull_mask = hall_s.LAYER | hall_s.CH_LAYER
		cam.environment = hall._env
		hall.add_child(cam)
		for k in kamerat.size():
			var mista: Vector3 = kamerat[k][0]
			cam.transform = Transform3D(Basis.looking_at(kamerat[k][1] - mista, Vector3.UP), mista)  # hallin kehyksessä
			cam.make_current()
			for i in 2:
				await get_tree().process_frame
			await Ruutu.kuva(self, "%s/%s_%d.png" % [_out, id, k])
			print("kuva ", id, "_", k)
		cam.queue_free()
	if g != null:
		g.queue_free()
	if is_instance_valid(hall):
		hall.queue_free()
	juuri.queue_free()
	for i in 3:
		await get_tree().process_frame
