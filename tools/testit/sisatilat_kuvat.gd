extends Node3D
## Pelin sisätilat (scripts/*_interior.gd) kuvina ilman muuta maailmaa, kaikki samoilla kameroilla ja samassa valossa, jotta niitä
## voi verrata toisiinsa ja kämppiin (kamppa_interior.gd), jotka ovat tason mitta (docs/sisatilat.md).
## Ajo: tools/testit/aja.sh tscn tools/testit/sisatilat_kuvat.tscn [--vain=siitari,asema] [--lahi]
## Kuvat <paikka>_<nimi>.png: yla (koko huone ylhäältä), peli_<n> (pelikamera, kävelijä kohdan vieressä), silma_v, silma_k ja
## silma_o (etuseinältä silmän korkeudelta vasemmalle, keskelle ja oikealle). --lahi: lisäksi lähikuvat (LAHIKUVAT tai jokainen
## kohta). --erittely: rivit ERITTELY kertovat, missä huoneen osissa meshit ovat.
## Rivi KULKU: kävelijän kapselilla täytetään lattia sisääntulopaikasta 15 cm:n ruuduin; jokaisen toimintopisteen (spots tai skriptin
## *_SPOT-vakiot, DOOR ja ENTRY) viereen (alle 1 m) pitää päästä. Rivi SISATILA: rakennuksen kesto, solmut, meshit ja valot. Viat: TESTI VIKA (kohtaan ei pääse kävellen, sisätila ei rakennu).

const B := preload("res://scripts/build.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Walker := preload("res://scripts/player_walker.gd")
const CAM_OFFSET := Vector3(0, 10, 5.5)  # player_walker.gd
## Kuvataan samalla etäisyydellä origosta kuin pelissä (main.gd *_INT_POS): kaukana sijainti pyöristyy, ja ohuet kerrokset voivat jäädä
## toistensa taakse. --origo: samat kuvat origossa; kuvien ero näyttää liian ohuet kerrokset.
const PELIPAIKKA := Vector3(-2000, 0, 3600)
## Paikka -> [skripti, puolikas (x, z), asetukset ennen puuhun lisäämistä]. Puolikas = kuvattavan alueen koko.
const PAIKAT := {
	"kiertotie": ["kamppa_interior", Vector2(3.0, 2.6), {"variant": "kiertotie"}],
	"gasthaus": ["kamppa_interior", Vector2(2.4, 2.4), {"variant": "gasthaus"}],
	"siitari": ["siitari_interior", Vector2(8.0, 5.5), {}],
	"hotelli": ["siitari_interior", Vector2(9.0, 6.0), {}, Vector3(0, 0, -30)],  # Siitarin hotelli samassa taskussa
	"apteekki": ["apteekki_interior", Vector2(6.0, 4.5), {}],
	"urheilutalo": ["urheilutalo_interior", Vector2(13.0, 8.5), {}],
	"asema": ["station_interior", Vector2(7.0, 4.5), {}],
	"kauppa": ["shop_interior", Vector2(12.0, 9.0), {"vaala": true}],
	"taneli": ["taneli_interior", Vector2(8.0, 5.0), {}],
	"takasali": ["taneli_interior", Vector2(7.0, 4.5), {}, Vector3(30, 0, 0)],  # Tanelin karaokepuoli samassa taskussa
	"kirjasto": ["kirjasto_interior", Vector2(10.0, 6.5), {}],
	"atkluokka": ["kirjasto_interior", Vector2(4.5, 3.2), {}, Vector3(0, 0, -30)],  # kirjaston ATK-luokka samassa taskussa
	"taidemuseo": ["taidemuseo_interior", Vector2(8.0, 5.0), {}],
	"valjus": ["hotelli_valjus_interior", Vector2(9.0, 5.5), {}],
	"linja": ["linja_autoasema_interior", Vector2(9.0, 5.5), {}],
	"kasarmi": ["kasarmi_interior", Vector2(10.0, 4.7), {}, Vector3(0, 0, -3.5)],
	"sisu": ["kino_sisu_interior", Vector2(9.0, 7.0), {}],
	"kalevala": ["kino_kalevala_interior", Vector2(8.0, 7.0), {}],
	"bandi": ["bandikamppa_interior", Vector2(4.5, 3.6), {}],
	"domino": ["kajaani_baari_interior", Vector2(7.5, 4.6), {"kind": "domino"}],
	"marilyn": ["kajaani_baari_interior", Vector2(7.5, 4.6), {"kind": "marilyn"}],
	"kymppi": ["kajaani_baari_interior", Vector2(7.5, 4.6), {"kind": "kympin_paikka"}],
	"titty": ["kajaani_baari_interior", Vector2(7.5, 4.6), {"kind": "titty_twister"}],
	"asemanbaari": ["kajaani_baari_interior", Vector2(7.5, 4.6), {"kind": "asemanbaari"}],
}

## Kävely näppäimellä: [alku, näppäin, z-raja, jonka kävelijä alittaa].
const KAVELYT := {"kasarmi": [Vector3(0.1, 0, 0.2), "forward", -2.2]}

## Omat lähikuvat [mistä, mihin] paikoille, joissa kalusteet peittäisivät oletuskameran (--lahi).
const LAHIKUVAT := {
	"kirjasto": [[Vector3(-4.6, 1.9, 4.2), Vector3(-3.0, 1.0, 1.4)], [Vector3(-3.4, 1.9, -0.6), Vector3(-3.3, 1.0, 1.6)], [Vector3(-6.6, 1.7, -1.4), Vector3(-9.8, 1.1, -2.2)],
		[Vector3(1.6, 1.6, 0.95), Vector3(3.2, 1.1, -0.4)], [Vector3(-0.6, 1.5, -4.6), Vector3(-6.4, 0.9, -5.9)], [Vector3(-7.2, 1.7, -3.9), Vector3(-10.0, 0.9, -5.2)], [Vector3(6.6, 1.6, -4.2), Vector3(6.6, 1.1, -6.4)],
		[Vector3(7.2, 1.7, -2.0), Vector3(9.8, 0.8, -3.7)], [Vector3(2.6, 1.9, 6.3), Vector3(3.4, 0.4, 4.4)], [Vector3(7.0, 1.5, 6.1), Vector3(8.4, 0.7, 4.2)], [Vector3(5.7, 1.45, -5.65), Vector3(5.6, 1.33, -6.3)]],
	"atkluokka": [[Vector3(0.0, 1.7, 0.2), Vector3(0.2, 1.4, -3.0)], [Vector3(1.5, 1.35, 1.2), Vector3(0.7, 0.95, 0.0)], [Vector3(-1.9, 1.6, -0.9), Vector3(-4.3, 1.0, -1.5)], [Vector3(-3.4, 1.8, 2.8), Vector3(0.0, 0.8, 0.0)]],
	"taneli": [
		[Vector3(0.4, 1.8, -1.6), Vector3(0.2, 1.2, -5.0)],  # tiski
		[Vector3(-3.4, 1.8, -5.0), Vector3(1.5, 1.1, -3.4)],  # tiskin takaa
		[Vector3(-5.2, 1.7, -2.4), Vector3(-8.2, 1.3, -4.6)],  # lasikaappi
		[Vector3(-5.4, 1.7, 2.6), Vector3(-9.0, 1.4, 4.4)],  # ulko-ovi
		[Vector3(-0.4, 1.8, 4.6), Vector3(-2.0, 0.8, 1.8)],  # visapöytä
		[Vector3(3.0, 1.7, 3.4), Vector3(4.8, 0.8, 1.2)],  # kädenväännön pöytä
		[Vector3(4.9, 1.7, -0.6), Vector3(8.8, 1.5, -2.6)],  # oikea seinä
		[Vector3(-4.4, 1.7, 0.2), Vector3(-8.9, 1.6, -0.8)],  # vasen seinä
	],
	"takasali": [
		[Vector3(-1.8, 1.7, 0.6), Vector3(-6.4, 1.3, 2.8)],  # lava
		[Vector3(-0.8, 1.7, -0.8), Vector3(1.5, 1.2, -4.0)],  # tiski
		[Vector3(3.6, 1.7, -0.8), Vector3(6.9, 1.6, 0.4)],  # oikea seinä
		[Vector3(4.6, 1.7, 3.2), Vector3(2.2, 0.8, 1.0)],  # pöytä
	],
	"domino": [
		[Vector3(0.2, 1.7, -1.2), Vector3(-0.2, 1.3, -4.4)],  # tiski
		[Vector3(-3.0, 1.8, -4.2), Vector3(1.2, 1.0, -2.0)],  # tiskin takaa
		[Vector3(-4.8, 1.6, -0.6), Vector3(-7.3, 1.1, -1.8)],  # jukeboksi
		[Vector3(-4.4, 1.6, 0.6), Vector3(-7.4, 1.4, 1.6)],  # ikkuna ja penkki
		[Vector3(4.6, 1.6, 0.6), Vector3(7.4, 1.5, -1.0)],  # pajatso ja tikkataulu
		[Vector3(4.6, 1.6, -1.8), Vector3(6.6, 1.2, -4.5)],  # vessan ovi
	],
	"marilyn": [
		[Vector3(0.2, 1.7, -1.2), Vector3(-0.2, 1.3, -4.4)],  # tiski
		[Vector3(-4.2, 1.7, -0.9), Vector3(-6.9, 1.2, -2.5)],  # DJ
		[Vector3(-3.6, 1.6, 1.4), Vector3(-7.4, 1.6, 1.4)],  # ikkunat
		[Vector3(2.6, 1.6, 1.2), Vector3(4.8, 0.8, -0.7)],  # sohva
		[Vector3(4.4, 1.7, 0.6), Vector3(7.4, 1.4, 1.6)],  # narikka
	],
	"kymppi": [
		[Vector3(0.2, 1.7, -1.2), Vector3(-0.2, 1.3, -4.4)],  # tiski
		[Vector3(3.2, 1.7, -1.4), Vector3(4.6, 2.1, -4.4)],  # telkkari
		[Vector3(4.4, 1.6, -0.6), Vector3(7.4, 1.5, -2.6)],  # ikkuna ja pajatso
		[Vector3(4.2, 1.6, 2.6), Vector3(7.4, 1.4, 1.6)],  # ikkuna ja naulakko
		[Vector3(-3.6, 1.6, 2.8), Vector3(-7.2, 1.0, 1.4)],  # seinäpenkki
		[Vector3(-1.2, 1.7, 2.6), Vector3(-2.6, 0.8, 0.2)],  # kantapöytä
	],
	"asemanbaari": [
		[Vector3(0.2, 1.7, -1.2), Vector3(-0.2, 1.3, -4.4)],  # tiski
		[Vector3(-4.0, 1.7, -1.0), Vector3(-6.2, 1.3, -4.2)],  # karaokenurkka
		[Vector3(3.4, 1.7, -0.8), Vector3(5.2, 1.4, -4.4)],  # odotusnurkka ja uuni
		[Vector3(-3.4, 1.6, 2.6), Vector3(-7.4, 1.3, 2.0)],  # laiturin ovi ja ikkuna
		[Vector3(-0.6, 1.5, 3.2), Vector3(-2.2, 0.75, 1.6)],  # repun tuoli
		[Vector3(3.2, 1.6, 3.6), Vector3(1.4, 0.8, 1.2)],  # isoisä ja varusmies
		[Vector3(4.2, 1.6, 2.8), Vector3(7.4, 1.4, 2.0)],  # kadun ovi ja naulakko
	],
	"titty": [
		[Vector3(0.2, 1.7, -1.2), Vector3(-0.2, 1.3, -4.4)],  # tiski
		[Vector3(4.2, 1.6, 2.6), Vector3(6.6, 0.8, 0.9)],  # pöytä seinällä
		[Vector3(2.6, 1.7, 3.8), Vector3(0.8, 0.8, 1.6)],  # porukan pöytä
	],
	"taidemuseo": [
		[Vector3(-0.4, 1.7, -2.2), Vector3(0.0, 1.6, -6.0)],  # pääseinän taulut
		[Vector3(-4.0, 1.7, -3.2), Vector3(-6.0, 1.1, -5.2)],  # pronssiveistos
		[Vector3(3.8, 1.7, -3.4), Vector3(5.6, 1.2, -5.2)],  # kipsiveistos ja piirturi
		[Vector3(-3.6, 1.7, -0.2), Vector3(-7.0, 1.4, -0.4)],  # sivuseinän taulut ja ikkunat
		[Vector3(-3.3, 1.8, 5.6), Vector3(-3.6, 0.95, 3.9)],  # tiskin takaa
		[Vector3(-4.0, 1.7, 2.2), Vector3(-6.2, 1.2, 4.2)],  # korttiteline ja aulan seinä
		[Vector3(0.7, 1.55, 4.5), Vector3(0.6, 0.8, 3.3)],  # avajaiskahvit
		[Vector3(3.2, 1.7, -0.3), Vector3(6.4, 1.1, -1.4)],  # putka
		[Vector3(5.3, 1.6, 0.0), Vector3(6.6, 0.8, -1.6)],  # putkan penkki
		[Vector3(4.4, 1.6, 2.9), Vector3(7.0, 1.5, 2.6)],  # oikean seinän taulut
	],
	"sisu": [
		[Vector3(5.6, 1.75, 0.0), Vector3(-6.0, 2.4, 0.0)],  # sali takaa kankaalle
		[Vector3(-3.0, 1.7, 0.9), Vector3(-6.6, 1.6, 3.6)],  # lava, kaiutin ja sivuverho
		[Vector3(0.0, 1.5, 0.0), Vector3(1.6, 0.5, 2.4)],  # riviistuimet läheltä
		[Vector3(1.2, 1.7, 0.2), Vector3(-2.2, 2.2, -6.9)],  # ikkunat, vitriinit ja pilasterit
		[Vector3(0.5, 1.7, 4.4), Vector3(0.4, 0.9, 6.3)],  # lipputiski
		[Vector3(1.0, 1.75, 6.75), Vector3(0.2, 0.95, 6.0)],  # lipputiskin takaa
		[Vector3(0.5, 1.7, -4.6), Vector3(0.6, 1.2, -6.8)],  # kahvio
		[Vector3(0.9, 1.45, -5.5), Vector3(0.75, 1.1, -6.4)],  # kahvion tiski läheltä
		[Vector3(3.6, 1.7, 1.4), Vector3(6.4, 1.6, 1.5)],  # narikka ja ovi
		[Vector3(3.8, 1.7, -2.2), Vector3(6.4, 1.8, -2.4)],  # julisteet parven alla
		[Vector3(1.0, 2.0, -3.4), Vector3(4.4, 1.6, -6.6)],  # portaat
		[Vector3(1.5, 3.4, 3.2), Vector3(7.2, 3.4, 0.6)],  # parvi ja koppi salista
		[Vector3(7.0, 4.75, 5.8), Vector3(7.8, 3.4, 3.0)],  # parven istuimet
		[Vector3(8.6, 4.75, 0.1), Vector3(7.6, 4.2, 1.2)],  # projektori A
		[Vector3(8.65, 4.6, 0.6), Vector3(7.4, 4.3, -0.9)],  # projektori B ja kytkimet
	],
	"kalevala": [
		[Vector3(0.0, 1.8, 6.2), Vector3(0.0, 1.8, -6.0)],  # sali takaa kankaalle
		[Vector3(2.6, 1.7, -3.2), Vector3(6.6, 0.9, -5.0)],  # piano ja sivuverho
		[Vector3(0.0, 1.5, 0.8), Vector3(1.8, 0.4, -0.6)],  # tuolit läheltä
		[Vector3(1.25, 1.65, 3.0), Vector3(0.0, 1.15, 3.4)],  # projektori filmin puolelta
		[Vector3(-1.2, 1.7, 4.4), Vector3(0.0, 1.2, 3.4)],  # projektori takaa
		[Vector3(1.0, 1.0, 4.4), Vector3(0.0, 0.4, 3.4)],  # kärryn alahylly
		[Vector3(-4.6, 1.7, 6.6), Vector3(-5.2, 0.8, 5.3)],  # lippupöytä
		[Vector3(-5.9, 1.4, 4.7), Vector3(-5.2, 0.85, 5.35)],  # lippupöydän tavarat
		[Vector3(-4.4, 1.7, 3.4), Vector3(-7.9, 1.5, 4.6)],  # julisteet
		[Vector3(-4.8, 1.7, 0.6), Vector3(-7.9, 1.6, 1.6)],  # ilmoitustaulu ja naulakot
		[Vector3(4.4, 1.7, 2.0), Vector3(7.9, 1.4, 3.6)],  # käytävän ovi
	],
	"bandi": [
		[Vector3(0.6, 1.7, 1.0), Vector3(0.0, 0.8, -2.2)],  # rummut
		[Vector3(1.5, 1.6, -1.5), Vector3(0.2, 0.8, -2.5)],  # rummut sivulta
		[Vector3(-0.4, 1.7, 0.4), Vector3(-2.6, 0.7, -2.8)],  # vahvistimet
		[Vector3(-1.2, 1.7, 2.4), Vector3(-3.4, 0.6, 0.6)],  # sohva
		[Vector3(2.2, 1.7, 1.6), Vector3(4.4, 1.4, 1.6)],  # varauslista
		[Vector3(2.0, 1.7, -0.6), Vector3(4.2, 1.0, -2.4)],  # mikserihylly
		[Vector3(-1.4, 1.6, 1.1), Vector3(-0.7, 1.1, -0.9)],  # soittajat edestä
		[Vector3(1.6, 1.7, 0.6), Vector3(3.3, 1.2, 3.4)],  # ovi
		[Vector3(-3.0, 1.05, 1.85), Vector3(-3.6, 0.62, 1.45)],  # rumpalin kipsi
	],
	"valjus": [
		[Vector3(-4.0, 1.75, -1.7), Vector3(-4.0, 1.5, -5.0)],  # vastaanotto ja avaintaulu
		[Vector3(-2.7, 1.6, -2.9), Vector3(-4.0, 1.1, -3.9)],  # tiskin tavarat
		[Vector3(-3.6, 1.8, -2.9), Vector3(-6.4, 0.4, 0.4)],  # sohvaryhmä
		[Vector3(-6.4, 1.6, -2.6), Vector3(-8.2, 0.7, -4.7)],  # matkatavarakärry
		[Vector3(-5.6, 1.7, 2.8), Vector3(-8.9, 1.3, 1.6)],  # ikkuna, naulakko ja sateenvarjot
		[Vector3(-0.6, 1.7, -1.4), Vector3(2.4, 1.3, -1.6)],  # puhelin ja senkki
		[Vector3(-0.3, 1.7, 2.6), Vector3(2.5, 1.4, 1.6)],  # oviaukko huoneeseen
		[Vector3(5.6, 1.8, -1.2), Vector3(6.1, 0.6, -4.9)],  # vuode
		[Vector3(6.4, 1.5, -3.1), Vector3(7.4, 0.8, -5.2)],  # yöpöytä
		[Vector3(5.2, 1.7, -2.9), Vector3(3.2, 1.0, -4.6)],  # vaatekaappi
		[Vector3(5.0, 1.5, -1.2), Vector3(2.7, 0.8, -1.4)],  # televisio
		[Vector3(6.6, 1.7, -0.3), Vector3(8.8, 1.1, -0.9)],  # kirjoituspöytä
		[Vector3(5.6, 1.7, 2.6), Vector3(8.4, 0.6, 4.4)],  # lukunurkka
	],
	"linja": [
		[Vector3(0.0, 1.7, -2.0), Vector3(0.0, 1.5, -5.0)],  # Matkahuollon tiski
		[Vector3(-1.2, 1.75, -4.75), Vector3(0.4, 1.0, -4.2)],  # tiskin takaa
		[Vector3(5.6, 1.7, -2.6), Vector3(5.6, 1.9, -5.3)],  # lähtevien taulu
		[Vector3(-5.6, 1.7, -1.4), Vector3(-7.6, 1.3, -1.7)],  # kioski
		[Vector3(-6.7, 1.6, -0.6), Vector3(-7.5, 1.05, -1.4)],  # kioskin tiski läheltä
		[Vector3(-6.6, 1.7, 0.2), Vector3(-8.6, 0.6, 0.8)],  # jäätelöarkku
		[Vector3(-6.0, 1.7, 3.6), Vector3(-8.8, 1.1, 3.4)],  # passikuvat
		[Vector3(1.0, 1.7, 2.6), Vector3(-0.8, 0.5, 0.2)],  # tuolirivi ja mummo
		[Vector3(0.8, 1.7, -2.6), Vector3(2.4, 0.5, -0.4)],  # tuolirivi ja varusmies
		[Vector3(6.4, 1.7, -2.9), Vector3(8.6, 1.1, -3.0)],  # lokerot
		[Vector3(6.4, 1.7, 2.2), Vector3(8.8, 1.3, 2.8)],  # WC, puhelimet ja vaaka
		[Vector3(-4.6, 1.7, -3.2), Vector3(-5.2, 1.7, -5.3)],  # ilmoitustaulu
	],
	"siitari": [
		[Vector3(-1.6, 1.7, -1.2), Vector3(-4.6, 1.2, -4.6)],  # tiski
		[Vector3(-5.6, 1.75, -4.75), Vector3(-3.4, 1.1, -2.4)],  # tiskin takaa saliin
		[Vector3(-3.0, 1.7, 1.2), Vector3(-7.4, 1.4, 3.6)],  # lava
		[Vector3(-4.6, 1.6, -0.6), Vector3(-7.9, 1.7, -1.0)],  # tikkataulu ja ikkunat
		[Vector3(0.4, 1.7, 4.6), Vector3(3.2, 0.7, 2.4)],  # seurueen pöydät
		[Vector3(5.4, 1.7, -0.4), Vector3(3.6, 0.75, -1.9)],  # korttipöytä
		[Vector3(4.6, 1.7, 2.6), Vector3(7.8, 1.1, 0.8)],  # seinäpenkki
		[Vector3(3.6, 1.6, -1.2), Vector3(4.2, 1.3, -5.3)],  # pelit takaseinällä
		[Vector3(-0.6, 1.2, 1.1), Vector3(0.6, 0.6, 0.1)],  # tuoli ja pöytä
	],
	"hotelli": [
		[Vector3(4.6, 1.8, -0.4), Vector3(5.8, 1.4, -5.0)],  # vastaanotto
		[Vector3(5.6, 1.7, -4.9), Vector3(4.9, 1.1, -3.0)],  # tiskin takaa
		[Vector3(1.2, 1.7, 0.2), Vector3(5.2, 0.5, 2.6)],  # nojatuolit
		[Vector3(3.4, 1.7, 1.2), Vector3(-0.4, 1.3, 2.6)],  # oviaukko ja puhelin
		[Vector3(4.2, 1.7, -1.4), Vector3(1.6, 1.2, -5.8)],  # ovet 10 ja 11
		[Vector3(-3.0, 1.7, -0.4), Vector3(-6.2, 1.1, -5.6)],  # ikkuna ja sänky
		[Vector3(-4.4, 1.7, -0.6), Vector3(-8.4, 0.9, -0.8)],  # patja
		[Vector3(-5.4, 1.7, 1.0), Vector3(-8.0, 0.3, 3.8)],  # vahvistin ja kitara
		[Vector3(-4.4, 1.5, 1.8), Vector3(-2.2, 0.1, 3.6)],  # ovi ja kitara lattialla
		[Vector3(-3.6, 1.4, -2.6), Vector3(-2.2, 0.4, -4.6)],  # telkkari
	],
	"urheilutalo": [
		[Vector3(-6.2, 2.1, -5.2), Vector3(-6.2, 1.0, -7.3)],  # DJ-pöytä
		[Vector3(-8.6, 1.7, -4.6), Vector3(-11.6, 1.6, -8.4)],  # puolapuut ja kaiutin
		[Vector3(9.6, 1.9, -4.4), Vector3(11.8, 1.1, -5.6)],  # kahvion tiski
		[Vector3(10.0, 1.9, -2.2), Vector3(12.8, 1.4, -5.0)],  # kahvion hinnasto ja termos
		[Vector3(-9.2, 1.8, 1.6), Vector3(-12.6, 2.7, -0.3)],  # kori ja ilmoitustaulu
		[Vector3(9.4, 1.8, 4.6), Vector3(12.9, 1.3, 3.2)],  # ovi ja naulakot
		[Vector3(-9.0, 1.9, 5.2), Vector3(-12.2, 0.5, 7.2)],  # patjat ja penkki
		[Vector3(-3.4, 2.2, 5.0), Vector3(-1.0, 3.6, -6.0)],  # peilipallo, valot ja tulostaulu
	],
	"kasarmi": [
		[Vector3(0.0, 2.3, 1.6), Vector3(0.0, 0.7, -3.5)],  # tupa ovelta
		[Vector3(0.4, 1.6, -0.9), Vector3(2.2, 0.8, 0.3)],  # kerrossänky
		[Vector3(0.6, 1.6, -0.5), Vector3(-1.4, 1.1, 1.9)],  # vaatekaapit
		[Vector3(0.9, 1.55, -1.9), Vector3(0.0, 0.8, -3.8)],  # pöytä
		[Vector3(0.6, 1.6, -2.1), Vector3(2.9, 0.9, -3.9)],  # varustehylly
		[Vector3(-0.6, 1.6, -2.5), Vector3(-2.9, 0.8, -4.3)],  # siivousvälineet
		[Vector3(-3.4, 1.7, 4.5), Vector3(-5.9, 0.9, 2.3)],  # aseteline
		[Vector3(4.2, 1.7, 4.4), Vector3(2.2, 0.9, 2.3)],  # päivystäjä
		[Vector3(6.2, 1.7, 4.4), Vector3(9.8, 1.2, 3.1)],  # ulko-ovi
		[Vector3(-7.4, 1.7, 4.4), Vector3(-9.9, 0.7, 3.5)],  # kenkähuolto
	],
	"kauppa": [
		[Vector3(9.0, 1.7, 1.0), Vector3(11.6, 1.2, 1.7)],  # Veikkaus
		[Vector3(5.6, 1.9, 7.6), Vector3(8.6, 0.9, 4.6)],  # kassa
		[Vector3(-3.0, 1.6, 2.6), Vector3(-6.5, 0.9, -1.2)],  # hyllyjen päädyt ja kyljet
		[Vector3(4.4, 1.6, -4.6), Vector3(3.0, 1.0, -8.6)],  # maitokaappi
		[Vector3(9.2, 1.7, -3.2), Vector3(11.4, 0.8, -5.6)],  # hedelmät
		[Vector3(-8.4, 1.6, 4.4), Vector3(-11.6, 1.0, 2.6)],  # pullonpalautus
		[Vector3(-5.4, 1.6, 5.4), Vector3(-6.0, 0.9, 8.4)],  # tarvikkeet ja viinihylly
		[Vector3(3.9, 1.6, 5.4), Vector3(4.3, 0.9, 8.4)],  # leivät ja karkit
		[Vector3(-8.6, 1.6, 5.2), Vector3(-10.4, 0.7, 7.0)],  # grilliallas
	],
}

var _out := ""
var _cam: Camera3D
var _keskus := Vector3.ZERO  # paikan keskipiste taskussa (PAIKAT-rivin neljäs arvo)
var _lahi := false


var _viat := 0
var clock_min := 640.0  # huoneiden kellot ja ikkunoiden taivas lukevat tämän kuten main.gd:stä


var _erittely_on := false


## Mistä meshit tulevat (--erittely): sisätilan suorat lapset, joissa on eniten meshejä, ja erillisten meshien materiaalit.
func _erittely(s: Node) -> void:
	var rivit := []
	var omat := {}
	for c in s.get_children():
		var n := c.find_children("*", "MeshInstance3D", true, false).size()
		if c is MeshInstance3D:
			n += 1
		if n > 1:
			rivit.append([n, String(c.name)])
		elif c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var k := "%s / %s" % [mi.mesh.get_class() if mi.mesh != null else "-", mi.material_override.get_class() if mi.material_override != null else "-"]
			omat[k] = int(omat.get(k, 0)) + 1
	rivit.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in rivit.slice(0, 40):
		print("ERITTELY %d %s" % [r[0], r[1]])
	print("ERITTELY yksittäiset %s" % [omat])


func _ready() -> void:
	var vain: PackedStringArray = []
	_out = "user://sisatilat"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.substr(7).split(",")
		elif a == "--lahi":
			_lahi = true
		elif a == "--erittely":
			_erittely_on = true
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	position = Vector3.ZERO if "--origo" in OS.get_cmdline_user_args() else PELIPAIKKA
	_env()
	_cam = Camera3D.new()
	_cam.top_level = true
	add_child(_cam)
	_aja.call_deferred(vain)


## Pelin päivävalo sisätilassa (main.gd: taivas, iltapäivän aurinko, SSAO).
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


func _snap(nimi: String, pos: Vector3, at: Vector3, fov := 60.0) -> void:
	_cam.fov = fov
	_cam.global_position = position + pos + _keskus
	_cam.look_at(position + at + _keskus, Vector3.UP)
	_cam.current = true
	for i in 2:
		await get_tree().process_frame
	await Ruutu.kuva(self, "%s/%s.png" % [_out, nimi])
	print("kuva ", nimi)


func _aja(vain: PackedStringArray) -> void:
	for id: String in PAIKAT:
		if not vain.is_empty() and not id in vain:
			continue
		await _paikka(id)
	print("SISATILAT %s: %d vikaa" % ["OK" if _viat == 0 else "VIKA", _viat])
	get_tree().quit(0 if _viat == 0 else 1)


## Toimintopisteet: id -> paikka.
func _kohdat(s: Node3D, h: Vector2) -> Dictionary:
	var out := {}
	var sp: Variant = s.get("spots")
	if sp is Dictionary:
		for k: String in sp:
			var p: Variant = sp[k][0] if sp[k] is Array else sp[k]
			if p is Vector3:
				out[k] = p
	else:
		var vakiot: Dictionary = (s.get_script() as Script).get_script_constant_map()
		for k: String in vakiot:
			if vakiot[k] is Vector3 and (k.ends_with("_SPOT") or k in ["DOOR", "ENTRY", "QUEUE_FRONT"]):
				out[k] = vakiot[k]
	for k: String in out.keys():  # samassa taskussa voi olla toinen tila (Siitari ja hotelli)
		out[k] -= _keskus
		if absf(out[k].x) > h.x + 1.0 or absf(out[k].z) > h.y + 1.0:
			out.erase(k)
	return out


## Pääseekö kävelijä jokaiselle toimintopisteelle? Täyttö sisääntulopaikasta törmäyskappaleiden välistä.
func _kulku(id: String, s: Node3D, h: Vector2) -> void:
	var w: CharacterBody3D = s.get("walker") as CharacterBody3D
	var kohdat := _kohdat(s, h)
	if w == null or kohdat.is_empty():
		print("KULKU %s: ei tarkistettu (ei kävelijää tai kohtia)" % id)
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	var muoto: CollisionShape3D = w.find_children("*", "CollisionShape3D", true, false)[0]
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = muoto.shape
	q.collision_mask = w.collision_mask
	q.exclude = [w.get_rid()]
	var tila := get_world_3d().direct_space_state
	const R := 0.15
	var rajat: Array = w.get("bounds") if w.get("bounds") is Array else []
	var vapaa := func(c: Vector2i) -> bool:
		if absf(c.x * R) > h.x + 0.5 or absf(c.y * R) > h.y + 0.5:
			return false
		# Kävelyalueen rajat (player_walker.gd _keep_in_bounds): kävelijä pysyy säteensä verran kutistettujen alueiden sisällä.
		var p := Vector2(_keskus.x + c.x * R, _keskus.z + c.y * R)
		if not rajat.is_empty() and not rajat.any(func(r: Rect2) -> bool: return r.grow(0.02 - Walker.BOUND_MARGIN).has_point(p)):
			return false
		q.transform = Transform3D(Basis.IDENTITY, s.to_global(_keskus + Vector3(c.x * R, 0.06, c.y * R)) + muoto.position)
		return tila.intersect_shape(q, 1).is_empty()
	var alku := Vector2i(roundi((w.position.x - _keskus.x) / R), roundi((w.position.z - _keskus.z) / R))
	if absf(alku.x * R) > h.x + 0.5 or absf(alku.y * R) > h.y + 0.5:  # sivuhuone samassa taskussa: aloitetaan sen ovelta
		var ovi: Vector3 = kohdat.values()[0]
		alku = Vector2i(roundi(ovi.x / R), roundi(ovi.z / R))
	var nahty := {alku: true}
	var jono: Array[Vector2i] = [alku]
	while not jono.is_empty():
		var c: Vector2i = jono.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not nahty.has(c + d) and vapaa.call(c + d):
				nahty[c + d] = true
				jono.append(c + d)
	var puuttuu: Array[String] = []
	for k: String in kohdat:
		var p: Vector3 = kohdat[k]
		var paras := INF
		for c: Vector2i in nahty:
			paras = minf(paras, Vector2(c.x * R - p.x, c.y * R - p.z).length())
		if paras > 1.0:
			puuttuu.append("%s (%.1f m)" % [k, paras])
	print("KULKU %s: %d / %d kohtaa, lattiaa %.0f m2%s" % [id, kohdat.size() - puuttuu.size(), kohdat.size(), nahty.size() * R * R,
		"" if puuttuu.is_empty() else ", ei pääse: " + ", ".join(puuttuu)])
	if not puuttuu.is_empty():
		_viat += 1
		print("TESTI VIKA kulku %s" % id)
	if KAVELYT.has(id):
		await _kavely(id, w)


## Oikea kävely näppäimellä ovesta läpi: kävelijä alkupisteestä, näppäin pohjassa 1,2 s, ja tavoiterajan (z) pitää alittua.
func _kavely(id: String, w: CharacterBody3D) -> void:
	var e: Array = KAVELYT[id]
	var vanha := w.position
	w.position = e[0]
	w.controls_enabled = true
	Input.action_press(e[1])
	for i in 72:
		await get_tree().physics_frame
	Input.action_release(e[1])
	print("KAVELY %s: %s -> %s" % [id, e[0], w.position])
	if w.position.z > float(e[2]):
		_viat += 1
		print("TESTI VIKA kavely %s: ovesta ei pääse läpi" % id)
	w.position = vanha


func _paikka(id: String) -> void:
	var e: Array = PAIKAT[id]
	var t0 := Time.get_ticks_msec()
	var s: Node3D = load("res://scripts/%s.gd" % e[0]).new()
	for k: String in e[2]:
		s.set(k, e[2][k])
	add_child(s)
	if s.has_method("set_kalusteet"):
		s.set_kalusteet({"sanky": true, "poyta": true, "jaakaappi": true, "nojatuoli": true})
	if s.has_method("ensure_built"):
		s.ensure_built()
	var rak := Time.get_ticks_msec() - t0
	_keskus = e[3] if e.size() > 3 else Vector3.ZERO
	if s.has_method("enter"):
		if id == "hotelli":
			s.enter_hotel()
		elif id == "asema":
			s.enter("Vaala")
		else:
			s.enter()
	if id == "asema":  # lähtötaulut täyttää pelissä main.gd (_asema_board, _linja_board): testissä samanlaiset rivit
		s.set_board("LÄHTEVÄT JUNAT\n11.42  Kajaani (Kontiomäki)  1\n15.05  Kajaani (Kontiomäki)  1\n21.18  Kajaani (Kontiomäki)  1")
	elif s.has_method("set_board"):
		s.set_board("14.10  Oulu (Vaala)       1\n14.35  Sotkamo            3\n15.05  Kuhmo              2\n15.40  Iisalmi            4\n16.20  Suomussalmi        3\n17.00  Oulu (Vaala)       1\n18.15  Sotkamo            2")
	for i in 6:
		await get_tree().process_frame
	var valot := s.find_children("*", "Light3D", true, false).size()
	print("SISATILA %s: rakennus %d ms, kaikkiaan %d ms, solmuja %d, meshejä %d, valoja %d" % [id, rak, Time.get_ticks_msec() - t0,
		s.find_children("*", "", true, false).size(), s.find_children("*", "MeshInstance3D", true, false).size(), valot])
	if _erittely_on:
		_erittely(s)
	var h: Vector2 = e[1]
	await _kulku(id, s, h)
	await _snap(id + "_yla", Vector3(0, maxf(h.x * 1.05, h.y * 1.7) + 2.5, h.y + 3.0), Vector3(0, 0.4, 0.2), 62.0)
	# Pelikamera: enintään kolme kohtaa mahdollisimman kaukana toisistaan.
	var kohdat: Array[Vector3] = []
	if s.get("spots") is Dictionary:
		var kaikki := _kohdat(s, h)
		for k: String in kaikki:
			var p: Vector3 = kaikki[k]
			var lahella := false
			for q in kohdat:
				lahella = lahella or Vector2(q.x - p.x, q.z - p.z).length() < (1.2 if _lahi else h.x * 0.55)
			if not lahella:
				kohdat.append(p)
	if kohdat.is_empty():
		kohdat = [Vector3(-h.x * 0.5, 0, 0), Vector3(h.x * 0.5, 0, 0)]
	for i in kohdat.size():
		if i < 3:
			await _snap("%s_peli_%d" % [id, i], kohdat[i] + CAM_OFFSET, kohdat[i] + Vector3.UP * 0.8)
	var w: Variant = s.get("walker")
	if w is Node3D:
		w.visible = false
	for k: Array in [["silma_v", -0.75, -0.9], ["silma_k", 0.0, 0.0], ["silma_o", 0.75, 0.9]]:
		await _snap("%s_%s" % [id, k[0]], Vector3(k[1] * h.x * 0.35, 1.75, h.y - 0.35), Vector3(k[2] * h.x, 1.0, -h.y * 0.75), 68.0)
	if _lahi and LAHIKUVAT.has(id):
		var omat: Array = LAHIKUVAT[id]
		for i in omat.size():
			await _snap("%s_lahi_%d" % [id, i], omat[i][0], omat[i][1], 60.0)
	elif _lahi:
		for i in kohdat.size():
			var p := kohdat[i]
			await _snap("%s_lahi_%d" % [id, i], Vector3(p.x * 0.8, 1.7, minf(p.z + 2.6, h.y - 0.2)), Vector3(p.x, 0.9, p.z - 0.8), 55.0)
	s.queue_free()
	for i in 3:
		await get_tree().process_frame
