extends RefCounted
## Children of the Lake Oulujarvi -biisit (Suno, @oulujarviofficial; docs/tekijanoikeudet.md, assets/music/oulujarvi/):
## soivat Kajaanin yökerhoissa (baarimusiikki.gd) ja ovat laulettavina karaokessa (karaoke_game.gd menu_for).
## "file" = koko kappale, "karaoke" = säestys ilman laulua (Demucs) ensimmäisen kertosäkeen loppuun.
## "lines" = karaokeraidan sanat riveittäin [[sana tai sanapari, alku s, loppu s], ...]: ajat kohdistettu lauluraitaan
## (wav2vec2-suomi), lähekkäiset sanat (alle 0,45 s) samassa nuotissa. "savel" = nuottien [alku, loppu] puolisävelaskelina
## lauluraidasta "laulu" (librosa pyin), siirretty laulupelin näkyvälle alueelle (laulu_game.gd ALA..YLA).

const DIR := "res://assets/music/oulujarvi/"
const SONGS := [
	{
		"key": "seppo", "title": "Seppo on kova mies", "kuvaus": "Ysäri ei mee pois. Oikea säestys, laulajana sinä.",
		"file": DIR + "seppo_on_kova_mies.mp3", "karaoke": DIR + "seppo_on_kova_mies_karaoke.mp3",
		"laulu": DIR + "seppo_on_kova_mies_laulu.mp3",
		"savel": [
			[-1, 0], [0, 1], [3, -2], [2, 0], [0, -1], [0, 3], [3, 3], [5, 5], [5, 5], [3, 3], [3, 4], [-1, 0],
			[0, 2], [0, 0], [0, 0], [0, 3], [3, 3], [0, 0], [3, 3], [3, 2], [0, 0], [3, 3], [3, 5], [5, 5],
			[5, 5], [7, 3], [2, -3], [-4, -5], [3, 3], [2, 0], [0, 0], [7, 7], [5, 3], [2, 2], [0, 0], [0, -5],
			[7, 5], [5, 5], [2, 0], [0, 0], [7, 7], [5, 5], [3, 2], [0, 0], [0, 0], [0, -1], [-1, -1],
		],
		"lines": [
			[["Kulmakioski", 4.04, 4.88]],
			[["Limppari", 5.00, 5.46], ["kädessä", 5.54, 6.20]],
			[["Seppo nojaa", 6.28, 7.00]],
			[["Katse", 7.04, 7.48], ["aurinkolasien", 7.64, 8.70], ["takana", 8.76, 9.20]],
			[["Vanha Corolla", 9.28, 10.16]],
			[["Mutta bassot", 10.44, 11.08], ["tärisee", 11.16, 11.80]],
			[["Koko lähiö", 11.94, 12.78], ["jo tietää", 12.90, 13.62]],
			[["Kuka häärää", 13.80, 14.48], ["täällä", 14.54, 14.98]],
			[["Flanellipaita", 16.00, 16.90]],
			[["Alla verkkariraidat", 17.22, 18.78]],
			[["Taskussa", 18.88, 19.32], ["kolikoita", 19.42, 20.24]],
			[["Ei kortteja", 20.38, 21.20], ["lainkaan", 21.28, 21.94]],
			[["Peliautomaatin", 22.04, 23.32], ["äärellä", 23.44, 23.98], ["naurua", 24.12, 24.74]],
			[["Häviöö", 25.00, 25.64]],
			[["Seppo sanoo:", 25.76, 26.48], ["”Tänään vielä", 26.56, 27.14], ["käännetään", 27.26, 27.84], ["tää show”", 27.90, 28.70]],
			[["Seppo", 30.26, 30.74], ["on kova", 30.76, 31.34], ["mies", 31.40, 31.68]],
			[["Ysäri", 31.84, 32.30], ["ei mee", 32.56, 33.08], ["pois", 33.34, 33.66]],
			[["Se elää", 33.86, 34.38], ["joka biitis", 34.42, 35.10]],
			[["Jokas juomas", 35.22, 35.88]],
			[["Jokas nois", 35.94, 36.58]],
			[["Seppo on kova", 36.66, 37.32], ["mies", 37.40, 37.68]],
			[["Koko kylä", 37.76, 38.42], ["sen", 38.48, 38.78], ["jo näki", 38.94, 39.60]],
			[["Kun se astu", 40.02, 40.66], ["sisään", 40.74, 41.16]],
			[["Aika pysähty", 41.22, 42.02], ["vähäkski", 42.26, 42.96]],
		],
	},
	{
		"key": "kaduilla", "title": "Kajaanin kaduilla", "kuvaus": "Kaksi sivikkiä ja subbari. Oikea säestys, laulajana sinä.",
		"file": DIR + "kajaanin_kaduilla.mp3", "karaoke": DIR + "kajaanin_kaduilla_karaoke.mp3",
		"laulu": DIR + "kajaanin_kaduilla_laulu.mp3",
		"savel": [
			[3, 0], [-2, 0], [2, 3], [1, -4], [-2, 0], [0, -2], [-1, 0], [0, 0], [0, 1], [0, 1], [0, 0], [0, 3],
			[3, -2], [0, 0], [-2, 0], [-2, 0], [-4, -4], [3, 2], [3, 5], [-5, 3], [2, -5], [0, -5], [3, -4], [3, 3],
			[3, -4], [3, 1], [0, 2], [2, 1], [-1, 0], [-5, -5], [-5, 0], [3, -4], [-4, -4], [5, 5], [3, 2], [0, 0],
			[-4, -4], [5, 7], [2, 2], [2, 3], [3, 2],
		],
		"lines": [
			[["Kajaanin", 6.14, 6.70], ["kaduilla", 6.76, 7.46], ["kaksi sivikkiä", 8.20, 9.32], ["viilettää,", 9.46, 10.84]],
			[["Pojat kaahaa,", 12.96, 14.52], ["Opo ja", 14.64, 14.94], ["Uffe", 15.14, 15.52], ["menossa", 15.66, 16.34], ["määrittelemättä.", 16.70, 18.44]],
			[["Vinoparkissa", 18.98, 19.86], ["välillä,", 20.00, 20.54], ["rinki", 22.08, 22.56], ["täydellisesti,", 22.68, 23.86]],
			[["Ysärin", 26.04, 26.54], ["bassot", 26.62, 27.30], ["täysillä", 27.46, 28.36], ["subbareiden", 28.68, 29.98], ["läpi", 30.14, 30.48], ["sykkii.", 30.76, 31.76]],
			[["Vegalainin", 32.20, 33.32], ["subbari,", 33.46, 34.16], ["katto", 34.28, 34.78], ["pehmenee,", 34.92, 35.66]],
			[["Autot", 36.20, 36.58], ["värisee,", 36.74, 37.28], ["ysäri", 37.66, 38.10], ["raikaa", 38.20, 38.90], ["täysillä", 39.04, 39.76], ["ei loppu", 39.88, 40.56], ["näy.", 40.70, 40.96]],
			[["sivikki", 41.10, 41.58], ["kiitää,", 41.72, 42.44], ["soundit", 42.76, 43.30], ["kaupungin", 43.38, 44.16], ["valloittaa,", 44.22, 45.62]],
			[["Kajaanin", 46.08, 46.64], ["yössä", 46.68, 48.24], ["ysäri", 49.24, 49.68], ["voimaa", 49.80, 50.70], ["antaa", 50.82, 51.28], ["kiihtyvää.", 51.46, 53.04]],
		],
	},
]


static func hae(key: String) -> Dictionary:
	for sg: Dictionary in SONGS:
		if sg.key == key:
			return sg
	return {}
