extends RefCounted
## Walkmanin omat kasettibiisit (docs/kasettibiisit.md): sanat tehty tätä peliä varten pelin paikoista ja hahmoista, musiikki ja
## laulu tehty tekoälymallilla (tools/musiikki/). Esittäjät ovat keksittyjä. Soivat vain Walkmanissa (headphones.gd kasetit()).

const DIR := "res://assets/music/kasetit/"
const VARI := Color(0.2, 0.72, 0.68)  # etiketin väri kasettikotelossa
const SONGS := [
	{"file": DIR + "tunturi_kulkee.mp3", "title": "Tunturi kulkee", "artist": "Kaasukahva"},
	{"file": DIR + "zabukin_valot.mp3", "title": "Zabukin valot", "artist": "Neonmaija"},
	{"file": DIR + "savusaunahumppa.mp3", "title": "Savusaunahumppa", "artist": "Räppänän Pojat"},
	{"file": DIR + "kauppa_auto.mp3", "title": "Kauppa-auto tulee", "artist": "Katiska Soundi"},
	{"file": DIR + "vaalasta_jaalankaan.mp3", "title": "Vaalasta Jaalankaan", "artist": "Paalisade"},
	{"file": DIR + "leima_paperiin.mp3", "title": "Leima paperiin", "artist": "MC Leimasin"},
	{"file": DIR + "laiturin_paassa.mp3", "title": "Laiturin päässä", "artist": "Eeva Usva"},
	{"file": DIR + "viimeinen_juna.mp3", "title": "Viimeinen juna Kajaaniin", "artist": "Ratapölkky"},
	{"file": DIR + "korpi_kalle.mp3", "title": "Korpi-Kalle", "artist": "Kuusenkerkkä"},
	{"file": DIR + "radiosta_kulta.mp3", "title": "Radiosta kulta", "artist": "Antenni ja Säröt"},
	{"file": DIR + "ihan_normipaivaa.mp3", "title": "Ihan normipäivää", "artist": "Paapelin Isännät"},
	{"file": DIR + "viela_yksi_juttu.mp3", "title": "Vielä yksi juttu", "artist": "Huutomerkit"},
	{"file": DIR + "joni_ja_esa.mp3", "title": "Joni puhuu, Esa ei", "artist": "Laavun Porukka"},
	{"file": DIR + "klonkku.mp3", "title": "Klonkkukunkku", "artist": "Katja ja Kellopojat"},
]
