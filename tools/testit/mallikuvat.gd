extends Node3D
## Pienten esinemallien lähikuvat valoisassa studiossa (kökköjen mallien läpikäynti V-930…V-947): jokainen malli vinosti edestä,
## sivulta, takaa ja ylhäältä. Kamera lasketaan mallin mitoista, joten uusi malli tarvitsee vain rivin MALLIT-taulukkoon.
## Tulostaa mitat, kolmiomäärän ja rakennusajan. Ajo: tools/testit/aja.sh tscn tools/testit/mallikuvat.tscn [--malli=haulikko,…]

const B := preload("res://scripts/build.gd")
const Omat := preload("res://scripts/omat_tyokalut.gd")
const Tv := preload("res://scripts/tervahauta_valineet.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")
const Kala := preload("res://scripts/kala3d.gd")
const Vapa := preload("res://scripts/vapa.gd")
const Soittimet := preload("res://scripts/soittimet.gd")
const Mankka := preload("res://scripts/mankka.gd")
const Piha := preload("res://scripts/pihaesineet.gd")
const Maisema := preload("res://scripts/keisarin_maisema.gd")
const KaisuaKoneet := preload("res://scripts/kaisua_koneet.gd")
const Kajaani := preload("res://scripts/kajaani.gd")
const Humppa := preload("res://scripts/humppa_band.gd")
const Pumppu := preload("res://scripts/pumppu_malli.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Tori := preload("res://scripts/torin_tavarat.gd")
const OmaKadet := preload("res://scripts/oma_kadet.gd")
const Torikioski := preload("res://scripts/torikioski.gd")
const Rulla := preload("res://scripts/rikos/temppu_rulla.gd")
const Kartio := preload("res://scripts/liikennekartio.gd")
const Patsas := preload("res://scripts/rikos/temppu_patsas.gd")
const Looks := preload("res://scripts/looks.gd")
const KajPatsaat := preload("res://scripts/kajaani_patsaat.gd")
const Loppu := preload("res://scripts/loppukuvat.gd")
const Linnut := preload("res://scripts/lintumallit.gd")
const Tutka := preload("res://scripts/tutkapistooli.gd")
const Koju := preload("res://scripts/kojun_tavarat.gd")
const Ratsia := preload("res://scripts/ratsia.gd")
const Pose := preload("res://scripts/pose.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Kappeli := preload("res://scripts/ralli_kappeli.gd")
const Train := preload("res://scripts/train.gd")
const OmaAuto := preload("res://scripts/rikos/oma_auto.gd")

# Suunnat kohteesta kameraan. "omat" = mallin omat lähikuvat: [nimi, kameran suunta, kohde, leveys m].
const SUUNNAT := {"vino": Vector3(-0.75, 0.55, -1.0), "kylki": Vector3(-1, 0.12, 0), "taka": Vector3(0.8, 0.6, 1.0), "paalta": Vector3(0.05, 1, 0.12)}

var vikoja := 0
var out := "user://mallikuvat"
var _cam: Camera3D


## Lettukisan annos: lautanen, viiden letun pino (päällimmäisestä yksi kolmannes syöty), kerma ja hillo.
func _lettu() -> Node3D:
	var n := Pikku.lettulautanen()
	for i in 5:
		var l := Node3D.new()
		l.position.y = 0.021 + 0.009 * (i + 0.5)
		l.rotation.y = i * 1.3
		n.add_child(l)
		for k in 3 if i < 4 else 2:
			var m := MeshInstance3D.new()
			m.mesh = Pikku.lettusektori(i % Pikku.LETTULAJEJA, k, 0.12)
			l.add_child(m)
	var ke := Pikku.kermanokare()
	ke.position.y = 0.021 + 0.045
	n.add_child(ke)
	return n


func _mallit() -> Dictionary:
	return {
		"haulikko": [Omat.haulikko, [["lukko", Vector3(-1, 0.35, 0.25), Vector3(0, -0.02, 0.03), 0.24], ["liipaisin", Vector3(1, -0.1, 0.3), Vector3(0, -0.03, 0.06), 0.2],
			["suu", Vector3(-0.5, 0.35, -1), Vector3(0, 0, -0.66), 0.12], ["silma", Vector3(0, 0.16, 1), Vector3(0, 0.0, -0.1), 0.3]]],
		"haulikko_auki": [_auki, [["pesat", Vector3(-0.35, 0.75, 1), Vector3(0, 0, -0.01), 0.16]]],
		"patruuna": [Omat.patruuna, []],
		"patruuna_ammuttu": [Omat.patruuna.bind(true), []],
		"sorkkarauta": [Omat.sorkkarauta, [["kynsi", Vector3(-0.8, 0.7, -0.6), Vector3(0, 0.49, -0.04), 0.16], ["taltta", Vector3(-0.8, 0.1, 0.8), Vector3(0, -0.03, 0), 0.12]]],
		"kasiharja": [Omat.kasiharja, [["jouhet", Vector3(-0.8, 0.3, -0.9), Vector3(0, 0.39, -0.02), 0.2]]],
		"vasara": [OmaKadet.tee_tyokalu.bind("vasara"), []],
		"avain": [OmaKadet.tee_tyokalu.bind("avain"), []],
		"pensseli": [OmaKadet.tee_tyokalu.bind("pensseli"), []],
		"onkivapa": [_solmuun.bind(Vapa.onki), [["kahva", Vector3(0.4, 0.2, -1), Vector3(0, 0.3, 0), 0.6], ["tyvi", Vector3(0.4, 0.3, -1), Vector3(0, 0.1, 0), 0.32]]],
		"perhovapa": [_solmuun.bind(Vapa.perho), [["kahva", Vector3(-1.0, 0.25, -0.6), Vector3(0, 0.15, -0.02), 0.36], ["lenkki", Vector3(-1.0, 0.25, -0.6), Vector3(0, 0.72, 0), 0.16], ["tyvi", Vector3(-1.0, 0.25, -0.6), Vector3(0, 0.05, 0), 0.5]]],
		"trumpetti": [Soittimet.trumpetti, [["mannat", Vector3(1.0, 0.5, -0.2), Vector3(-0.015, -0.02, -0.21), 0.26]]],
		"pasuuna": [Soittimet.pasuuna, []],
		"baritoni": [Soittimet.baritoni.bind(false, Vector3(0, 0.445, 0.13)), [["mannat", Vector3(0.5, 0.3, -1.0), Vector3(-0.03, 0.03, -0.05), 0.5]]],
		"tuuba": [Soittimet.baritoni.bind(true, Vector3(0, 0.445, 0.16)), []],
		"klarinetti": [Soittimet.klarinetti.bind(Vector3(0, 0.25, 0.12), Vector3(0, -0.2, -0.12)), []],
		"saksofoni": [Soittimet.saksofoni, []],
		"haitari": [_haitari, [["koskettimet", Vector3(0.6, 0.2, -1.0), Vector3(0.28, 0.05, 0), 0.4], ["bassot", Vector3(-1.0, 0.2, -0.5), Vector3(-0.2, 0, 0), 0.5]]],
		"rummut": [_rummut, []],
		"lautanen": [Soittimet.lautanen.bind(0.25), []],
		"lettulautanen": [Pikku.lettulautanen, []],
		"lettu": [_lettu, [["reuna", Vector3(0.4, 0.35, 1), Vector3(0, 0.02, 0.05), 0.2]]],
		"hillopurkki": [Pikku.hillopurkki, [["etu", Vector3(0.1, 0.3, 1), Vector3(0, 0.05, 0), 0.16]]],
		"kahvikoju": [Torikioski.kahvikoju, [["kaukaa", Vector3(0.8, 0.25, 1), Vector3(0, 1.2, 0), 12.0], ["kaukaa_takaa", Vector3(0.9, 0.2, -1), Vector3(0, 1.2, 0), 12.0]]],
		"torigrilli": [Torikioski.grilli, [["kaukaa", Vector3(0.8, 0.25, 1), Vector3(0, 1.2, 0), 12.0]]],
		"kahvimuki": [Pikku.kahvimuki, []],
		"heittokoho": [Pikku.heittokoho, []],
		"lusikka": [Pikku.lusikkauistin.bind(false), []],
		"lusikka_kupari": [Pikku.lusikkauistin.bind(true), []],
		"spray": [Pikku.spraypurkki.bind(Color(0.95, 0.2, 0.55)), [["etiketti", Vector3(0.3, 0.15, 1), Vector3(0, 0.01, 0), 0.13]]],
		"lapio": [Tv.lapio, [["tera", Vector3(0.4, 0.3, 1), Vector3(0, 0.95, 0), 0.5], ["selka", Vector3(-0.4, 0.3, -1), Vector3(0, 0.9, 0), 0.6], ["kahva", Vector3(0.5, 0.3, 1), Vector3(0, 0.08, 0), 0.35]]],
		"soihtu": [Tv.soihtu, [["karki", Vector3(0.4, 0.3, 1), Vector3(0, 0.27, 0), 0.4]]],
		"tervatynnyri": [Tv.tynnyri, [["suu", Vector3(0.3, 0.9, 1), Vector3(0, 0.2, 0), 0.8]]],
		"tervatynnyri_kansi": [Tv.tynnyri.bind(0.215, true), []],
		"tervakouru": [Tv.kouru.bind(1.2), []],
		"palanut_kasa": [Tv.palanut_kasa, [["lahi", Vector3(0.3, 0.45, 1), Vector3(0, 0.2, 0.3), 1.6]]],
		"kannykka": [Pikku.kannykka, [["etu", Vector3(0.25, 0.15, 1), Vector3(0, 0.005, 0), 0.21], ["napit", Vector3(-0.2, -0.1, 1), Vector3(0, -0.015, 0.01), 0.09], ["selka", Vector3(-0.4, 0.3, -1), Vector3(0, 0.005, 0), 0.21]]],
		"ruusu": [Pikku.ruusu, [["kukka", Vector3(0.4, 0.7, 1), Vector3(0, 0.235, 0), 0.13], ["sivu", Vector3(1, 0.05, 0.4), Vector3(0, 0.22, 0), 0.14]]],
		"haarukka": [Pikku.haarukka, [["piikit", Vector3(0.6, 0.6, -0.5), Vector3(0, 0, -0.12), 0.11]]],
		"lettupala": [Pikku.lettupala, []],
		"postilaatikko": [Piha.postilaatikko.bind("14"), [["etu", Vector3(0.35, 0.25, 1), Vector3(0, 1.17, 0.15), 0.6], ["selka", Vector3(-0.8, 0.4, -1), Vector3(0, 1.15, 0.1), 0.7], ["kaukaa", Vector3(0.5, 0.3, 1), Vector3(0, 1.15, 0.1), 1.3]]],
		"puomi": [Piha.puomi.bind(4, -0.05), [["kone", Vector3(0.7, 0.35, 1), Vector3(0, 0.7, 0.1), 1.6], ["paa", Vector3(0.6, 0.4, 1), Vector3(3.0, 0.7, 0.27), 1.2], ["paino", Vector3(-1, 0.5, 0.7), Vector3(-0.3, 0.95, 0.2), 0.9]]],
		"kokko": [_kokko, [["lahi", Vector3(0.5, 0.2, 1), Vector3(0, 1.0, 0.8), 1.6]]],
		"pahvimuki": [Piha.pahvimuki, [["kansi", Vector3(0.3, 0.9, 1), Vector3(0, 0.04, 0), 0.12]]],
		"koivupolkky": [_polkky, []],
		"kanto": [_kantokivi.bind(true), []],
		"kivi": [_kantokivi.bind(false), []],
		"kivi2": [_solmuun.bind(Piha.luonnonkivi.bind(0.45, 7)), []],
		"kivi3": [_solmuun.bind(Piha.luonnonkivi.bind(0.3, 23)), []],
		"puimuri": [_puimuri, [["oikea", Vector3(1, 0.12, 0.0), Vector3(0, 1.9, 0.6), 5.2], ["vasen", Vector3(-1, 0.12, 0.0), Vector3(0, 1.9, 0.6), 5.2], ["etu", Vector3(-0.55, 0.4, -1), Vector3(0, 1.6, -0.8), 5.6],
			["perasta", Vector3(0.6, 0.45, 1), Vector3(0, 1.9, 2.0), 5.0], ["poyta", Vector3(-0.8, 0.5, -1), Vector3(-1.2, 0.8, -2.4), 2.6], ["tasanne", Vector3(-0.7, 0.45, -1), Vector3(0, 2.8, -0.7), 2.0],
			["hihnat", Vector3(-1, 0.1, 0.25), Vector3(-0.9, 1.7, 1.5), 2.6], ["sailio", Vector3(0.7, 1.0, -0.6), Vector3(0, 3.3, 1.6), 3.0], ["paaty", Vector3(-1, 0.25, -0.35), Vector3(-2.2, 0.8, -2.5), 1.8],
			["suu", Vector3(-1, -0.1, 0.8), Vector3(-0.95, 3.7, 4.6), 2.4]]],
		"paalain": [_paalain, [["vasen", Vector3(-1, 0.15, 0), Vector3(0, 1.0, 1.7), 3.2], ["etu", Vector3(0.5, 0.4, -1), Vector3(0, 0.9, 1.6), 2.6], ["taka", Vector3(0.6, 0.35, 1), Vector3(0, 1.0, 2.6), 2.8],
			["noukin", Vector3(0.5, 0.25, -1), Vector3(0, 0.4, 1.8), 1.7]]],
		"niittokone": [_tyokone.bind("niittokone"), [["runko", Vector3(-0.6, 0.45, -1), Vector3(0.15, 0.7, 0.4), 2.2], ["runko_taka", Vector3(-0.6, 0.6, 1), Vector3(0.4, 0.6, 0.8), 2.2], ["lautaset", Vector3(0.2, 0.1, 1), Vector3(1.6, 0.15, 0.9), 1.6]]],
		"aura": [_tyokone.bind("aura"), [["siivet", Vector3(1, 0.35, -0.55), Vector3(1.2, 0.3, 2.0), 3.0], ["siivet_taka", Vector3(0.4, 0.3, 1), Vector3(1.4, 0.4, 2.4), 3.0], ["pukki", Vector3(-0.8, 0.5, -1), Vector3(0.1, 0.8, 0.4), 2.2], ["maapuoli", Vector3(-1, 0.25, 0.1), Vector3(0.8, 0.6, 1.8), 3.6]]],
		"aes": [_tyokone.bind("aes"), [["piikit", Vector3(-1, 0.25, 0.35), Vector3(-2.0, 0.45, 1.4), 2.4], ["hara", Vector3(-0.5, 0.35, 1), Vector3(-1.4, 0.45, 2.2), 1.7]]],
		"kylvokone": [_tyokone.bind("kylvokone"), [["vantaat", Vector3(0.5, 0.15, 1), Vector3(1.5, 0.5, 1.2), 1.8], ["etu", Vector3(-0.4, 0.3, -1), Vector3(0, 0.8, 0.6), 3.0]]],
		"perakarry": [_tyokone.bind("perakarry"), [["aisa", Vector3(-0.7, 0.4, -1), Vector3(0, 0.7, 1.0), 2.6], ["taka", Vector3(-0.5, 0.25, 1), Vector3(0, 1.0, 5.6), 3.6], ["teli", Vector3(1, 0.1, 0.15), Vector3(1, 0.7, 4.3), 2.8]]],
		"karhotin": [_tyokone.bind("karhotin"), [["etu", Vector3(0.7, 0.45, -1), Vector3(0, 0.6, 1.4), 4.6], ["taka", Vector3(-0.5, 0.45, 1), Vector3(0, 0.6, 1.8), 4.8],
			["ylha", Vector3(0.02, 1, 0.02), Vector3(0, 0.5, 1.6), 6.4], ["roottori", Vector3(1, 0.35, 0.5), Vector3(1.75, 0.5, 1.75), 2.6], ["piikit", Vector3(1, 0.3, 0.15), Vector3(2.7, 0.3, 1.75), 0.9],
			["keha", Vector3(-0.8, 0.5, -1), Vector3(0, 0.8, 0.3), 1.7]]],
		"paalain_auki": [_paalain.bind(-1.2), [["taka", Vector3(0.8, 0.2, 1), Vector3(0, 1.5, 2.8), 3.6]]],
		"pumppu": [_solmuun.bind(Pumppu.rakenna), []],
		"hautausmaa": [_hautausmaa, [["piha", Vector3(-0.3, 0.8, 1), Vector3(0, 0, 15), 50.0]]],
		"kartio-ote": [_kartio_ote, [["edesta", Vector3(0.3, 0.12, -1), Vector3(0, 1.25, -0.25), 0.62], ["sivu", Vector3(-1, 0.25, -0.35), Vector3(0, 1.25, -0.3), 0.62],
			["sivu_o", Vector3(1, 0.25, -0.35), Vector3(0, 1.25, -0.3), 0.62], ["ylha", Vector3(0.1, 1, -0.25), Vector3(0, 1.15, -0.35), 0.62]]],
		"patsasnosto": [_patsasnosto, []],
		"putkaistuja": [_putkaistuja, []],
		"tutka": [_tutka, []],
		"kuikka": [_lintu.bind("kuikka"), []],
		"lokki": [_lintu.bind("lokki"), [["alta", Vector3(0.2, -1, 0.35), Vector3.ZERO, 1.1]]],
		"tiira": [_lintu.bind("tiira"), [["alta", Vector3(0.2, -1, 0.35), Vector3.ZERO, 0.8]]],
		"telkka-ui": [_lintu.bind("telkka", true), []],
		"telkka": [_lintu.bind("telkka"), []],
		"saaksi": [_lintu.bind("saaksi"), [["alta", Vector3(0.2, -1, 0.35), Vector3.ZERO, 1.5]]],
		"tutka-ote": [_tutka.bind(true), []],
		"julistepylvas": [preload("res://scripts/julistepylvas.gd").tee, [["lahi", Vector3(0.35, 0.05, 1), Vector3(0, 1.5, 0), 1.0], ["katto", Vector3(0.35, 0.5, 1), Vector3(0, 2.7, 0), 1.3], ["jalka", Vector3(0.9, 0.35, 1), Vector3(0, 0.4, 0), 1.3], ["koko", Vector3(0.5, 0.1, 1), Vector3(0, 1.45, 0), 3.3]]],
		"kahvikuppi": [Pikku.kahvikuppi, [["ylha", Vector3(0.3, 0.8, 1), Vector3(0, 0.03, 0), 0.19]]],
		"leivoslautanen": [Pikku.leivoslautanen, []],
		"pulla": [Pikku.pulla, []],
		"setelinippu": [Pikku.setelinippu, []],
		"peltitynnyri": [Pikku.peltitynnyri, []],
		"koju-elokuvat": [Koju.elokuvapino, [["selat", Vector3(0.1, 0.25, 1), Vector3(0, 0.07, 0.05), 0.24]]],
		"koju-elokuva": [Koju.elokuva.bind(2), [["kansi", Vector3(0.1, 0.15, 1), Vector3(0, 0.055, 0), 0.24]]],
		"koju-vhs": [Koju.vhs, []],
		"koju-vhsc": [Koju.vhsc.bind(2), [["paalta2", Vector3(0.1, 1, 0.5), Vector3(0, 0.04, 0), 0.12]]],
		"koju-pelti": [Koju.peltiteline, []],
		"koju-liina": [Koju.liina.bind(1.4, 0.7, 0.77, 0.34, Color(0.80, 0.70, 0.50), Color(0.58, 0.14, 0.12)), [["kulma", Vector3(0.8, 0.35, 1), Vector3(0.6, 0.62, 0.3), 0.8]]],
		"koju-helma": [Koju.helma.bind(2.0, 0.78, Color(0.12, 0.20, 0.45)), []],
		"koju-pilotit": [Koju.pilottilasit, [["edesta", Vector3(0.3, 0.35, 1), Vector3(0, 0.025, -0.03), 0.2]]],
		"koju-viikset": [Koju.viiksikortti, [["edesta", Vector3(0.1, 0.5, 1), Vector3(0, 0.05, -0.02), 0.14]]],
		"koju-huppari": [Koju.huppari, [["edesta", Vector3(0.3, 0.7, 1), Vector3(0, 0.05, 0), 0.45]]],
		"koju-levyt": [Koju.levylaatikko, [["edesta", Vector3(0.3, 0.45, 1), Vector3(0, 0.18, 0), 0.5]]],
		"koju-autoradio0": [Koju.autoradio.bind(0), [["etu", Vector3(0.15, 0.25, 1), Vector3(0, 0.0275, 0.08), 0.22]]],
		"koju-autoradio1": [Koju.autoradio.bind(1), [["etu", Vector3(0.15, 0.25, 1), Vector3(0, 0.0275, 0.08), 0.22]]],
		"koju-autoradio2": [Koju.autoradio.bind(2), [["etu", Vector3(0.15, 0.25, 1), Vector3(0, 0.0275, 0.08), 0.22]]],
		"koju-kasetit": [Koju.kasettipino, [["etu", Vector3(0.15, 0.45, 1), Vector3(0, 0.05, 0.02), 0.16]]],
		"koju-kasettilaatikko": [Koju.kasettilaatikko, [["etu", Vector3(0.15, 0.8, 1), Vector3(0, 0.05, 0), 0.34]]],
		"koju-kauko": [Koju.kaukosaadin, [["paalta2", Vector3(0.1, 1, 0.5), Vector3(0, 0.01, 0), 0.18]]],
		"koju-lamppu": [Koju.poytalamppu, [["kupu", Vector3(0.5, -0.2, 1), Vector3(0, 0.27, 0.1), 0.24]]],
		"koju-tyotaso": [Koju.tyotaso, []],
		"koju-teippi": [Koju.teippirulla, []],
		"ristikkosilta": [_silta, [["paaty", Vector3(-0.35, 0.12, 1), Vector3(-24, 6.0, 0), 26.0], ["kannelta", Vector3(-1, 0.03, 0.0), Vector3(-20, 9.5, 0), 9.0]]],
		"raatihuoneen_kello": [_kello, [["edesta", Vector3(0.2, 0.05, 1), Vector3.ZERO, 0.6]]],
		"viirit": [_viirit, [["lahi", Vector3(0.25, 0.1, 1), Vector3(0, 2.7, 0), 3.0]]],
		"rullalauta": [_rulla.bind(-1), [["pohja", Vector3(0.35, -1, 0.3), Vector3(0, 0.08, 0), 0.9], ["trukki", Vector3(1, -0.35, 0.5), Vector3(0, 0.05, 0.2), 0.3]]],
		"rengas": [_rulla.bind(1), [["matala", Vector3(0.4, 0.35, 1), Vector3(0, 0.1, 0), 0.75]]],
		"totsa": [_solmuun.bind(Kartio.luo), [["tyvi", Vector3(0.4, 0.4, 1), Vector3(0, 0.05, 0), 0.4]]],
		"kappeli": [_kappeli, [["kuva", Vector3(-0.62, 0.02, 1), Vector3(0, 3.6, 3.0), 17.0], ["ovi", Vector3(0.15, 0.05, 1), Vector3(0, 2.2, 7.0), 7.0], ["siipi", Vector3(1, 0.25, -0.5), Vector3(0, 2.5, -4.0), 16.0],
			["raystas", Vector3(-0.7, 0.1, 1), Vector3(-3.0, 3.0, 5.5), 4.0]]],
		"kioski_kahvi": [_kioski.bind("kahvi"), [["edesta", Vector3(0.35, 0.25, 1), Vector3(0, 1.4, 0.6), 3.4], ["luukku", Vector3(-0.2, 0.25, 1), Vector3(0, 1.35, 1.0), 1.7]]],
		"kioski_grilli": [_kioski.bind("grilli"), [["edesta", Vector3(0.45, 0.2, 1), Vector3(0, 1.4, 0.6), 4.0], ["luukku", Vector3(0.3, 0.12, 1), Vector3(0.3, 1.35, 1.0), 2.2], ["perasta", Vector3(0.8, 0.4, -1), Vector3(0, 1.3, -0.4), 4.2]]],
		"tori_mansikka0": [Tori.tavara.bind("mansikka", 0), []],
		"tori_mustikka0": [Tori.tavara.bind("mustikka", 0), []],
		"tori_puolukka0": [Tori.tavara.bind("puolukka", 0), []],
		"tori_herne0": [Tori.tavara.bind("herne", 0), []],
		"tori_peruna0": [Tori.tavara.bind("peruna", 0), []],
		"tori_kala0": [Tori.tavara.bind("kala", 0), []],
		"tori_kala1": [Tori.tavara.bind("kala", 1), []],
		"tori_kala2": [Tori.tavara.bind("kala", 2), []],
		"tori_vihannes0": [Tori.tavara.bind("vihannes", 0), []],
		"tori_vihannes1": [Tori.tavara.bind("vihannes", 1), []],
		"tori_vihannes2": [Tori.tavara.bind("vihannes", 2), []],
		"tori_leipa0": [Tori.tavara.bind("leipa", 0), []],
		"tori_leipa1": [Tori.tavara.bind("leipa", 1), []],
		"tori_leipa2": [Tori.tavara.bind("leipa", 2), []],
		"tori_kasityo0": [Tori.tavara.bind("kasityo", 0), []],
		"tori_kasityo1": [Tori.tavara.bind("kasityo", 1), []],
		"tori_kasityo2": [Tori.tavara.bind("kasityo", 2), []],
		"tori_sakki": [Tori.perunasakki, []],
		"tori_ruukku": [Tori.kukkaruukku, [["kukat", Vector3(0.3, 0.6, 1), Vector3(0, 0.55, 0.2), 0.6]]],
		"tori_kukkateline": [Tori.kukkateline.bind(5.0), [["lahi", Vector3(0.3, 0.4, 1), Vector3(0, 0.6, 0.6), 0.9]]],
		"tori_vaaterekki": [Tori.vaaterekki.bind(3.0), [["lahi", Vector3(0.9, 0.3, 1), Vector3(-0.3, 1.4, 0), 1.0]]],
		"tori_poyta": [Tori.myyntipoyta.bind(3.0, 1.4, 0.89, true), []],
		"tori_poyta2": [Tori.myyntipoyta.bind(2.6, 0.96, 0.82), []],
		"tori_lippu": [Tori.lippulappu, []],
		"tori_katos": [Tori.raitakatos.bind(3.12, 1.7, Color(0.62, 0.08, 0.08)), []],
		"tori_penkki": [Tori.penkki, [["paaty", Vector3(1, 0.2, 0.5), Vector3(0.7, 0.45, 0), 1.1]]],
		"koju_mansikka": [_koju.bind("mansikka"), []],
		"koju_peruna": [_koju.bind("peruna"), []],
		"koju_kala": [_koju.bind("kala"), []],
		"koju_vihannes": [_koju.bind("vihannes"), []],
		"koju_leipa": [_koju.bind("leipa"), []],
		"koju_kasityo": [_koju.bind("kasityo"), []],
		"teltta_kukat": [_teltta.bind(true), [["edesta", Vector3(0.45, 0.2, 1), Vector3(0, 1.0, 0.6), 4.6]]],
		"teltta_vaatteet": [_teltta.bind(false), [["edesta", Vector3(0.45, 0.2, 1), Vector3(0, 1.2, 0.6), 4.6]]],
		"mankka": [Mankka.mankka, [["etu", Vector3(0.1, 0.1, 1), Vector3(0, 0.1, 0.06), 0.5], ["lahi", Vector3(0.2, 0.35, 1), Vector3(0, 0.11, 0.06), 0.24], ["ylha", Vector3(-0.3, 0.9, 0.7), Vector3(0, 0.2, 0), 0.5]]],
		"treenivahvistin": [Mankka.treenivahvistin, [["etu", Vector3(1, 0.25, 0.35), Vector3(0.07, -0.14, 0), 0.4], ["nupit", Vector3(1, 0.5, 0.2), Vector3(0.08, -0.06, 0), 0.22]]],
		"tervaspuu": [Pikku.tervaspuu.bind(0.62, 0.09, 1), []],
		"tervaspuu3": [Pikku.tervaspuu.bind(0.62, 0.09, 3), []],
		"turve": [Pikku.turve.bind(Vector3(0.62, 0.1, 0.42), 0), []],
		"kalalaatikko": [Pikku.kalalaatikko, []],
		"muikku": [Kala.kevyt.bind("muikku", 0.2), []],
		"ahven": [Kala.kevyt.bind("ahven", 0.24), []],
		"kiiski": [Kala.kevyt.bind("kiiski", 0.15), []],
	}


static func _auki() -> Node3D:
	var n := Omat.haulikko()
	(n.get_node("piiput") as Node3D).rotation.x = Omat.AUKI
	(n.get_node("vipu") as Node3D).rotation.y = -0.5
	return n


func _ready() -> void:
	var vain := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--malli="):
			vain = Array(a.trim_prefix("--malli=").split(","))
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.64, 0.68, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var taivas := Sky.new()
	taivas.sky_material = ProceduralSkyMaterial.new()
	env.sky = taivas
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -145, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8.0
	add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 24.0
	_cam.near = 0.01
	add_child(_cam)
	_cam.current = true
	var mallit := _mallit()
	for nimi: String in mallit:
		if not vain.is_empty() and nimi not in vain:
			continue
		var auki := Muoto.avoimia
		var t0 := Time.get_ticks_usec()
		var n: Node3D = await (mallit[nimi][0] as Callable).call()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		if n.get_parent() == null:  # hahmollinen malli on jo puussa (_kartio_ote): luut vaativat sen
			add_child(n)
		var raja := AABB()
		var eka := true
		var kolmioita := 0
		for mi: GeometryInstance3D in ([n] if n is GeometryInstance3D else []) + n.find_children("*", "GeometryInstance3D", true, false):
			var r := mi.global_transform * mi.get_aabb()
			raja = r if eka else raja.merge(r)
			eka = false
			var verkko: Mesh = mi.mesh if mi is MeshInstance3D else (mi.multimesh.mesh if mi is MultiMeshInstance3D else null)
			for i in (verkko.get_surface_count() if verkko != null else 0):
				kolmioita += int(verkko.surface_get_array_index_len(i) if verkko is ArrayMesh and verkko.surface_get_array_index_len(i) > 0 else verkko.surface_get_arrays(i)[0].size()) / 3 * (mi.multimesh.instance_count if mi is MultiMeshInstance3D else 1)
		print("MALLI %s: koko %.3f x %.3f x %.3f m, %d kolmiota, %.0f ms" % [nimi, raja.size.x, raja.size.y, raja.size.z, kolmioita, ms])
		if Muoto.avoimia > auki:
			vikoja += 1
			print("TESTI VIKA mallikuvat: %s: %d päätyä jäi auki (Muoto.kansi)" % [nimi, Muoto.avoimia - auki])
		if raja.size.length() < 0.001:
			vikoja += 1
			print("TESTI VIKA mallikuvat: %s on tyhjä" % nimi)
		var c := raja.get_center()
		var sade := raja.size.length() / 2.0
		for s: String in SUUNNAT:
			# Mallin nurkat kameran kehyksessä: koko malli mahtuu ruutuun pienin reunoin.
			var b := Basis.looking_at(-(SUUNNAT[s] as Vector3), Vector3.UP if s != "paalta" else Vector3.FORWARD).inverse()
			var puoli := Vector2.ZERO
			for k in 8:
				var q := b * (raja.get_endpoint(k) - c)
				puoli = puoli.max(Vector2(absf(q.x), absf(q.y)))
			await _kuva("%s_%s" % [nimi, s], c, SUUNNAT[s], maxf(puoli.y, puoli.x * 9.0 / 16.0) * 1.12 / tan(deg_to_rad(12.0)) + sade * 0.5)
		for o: Array in mallit[nimi][1]:
			await _kuva("%s_%s" % [nimi, o[0]], o[2], o[1], float(o[3]) / 2.0 / tan(deg_to_rad(12.0)) * 0.75)
		n.queue_free()
		await get_tree().process_frame
	print("MALLIKUVAT vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _kuva(nimi: String, kohde: Vector3, suunta: Vector3, matka: float) -> void:
	_cam.look_at_from_position(kohde + suunta.normalized() * matka, kohde, Vector3.UP if absf(suunta.normalized().y) < 0.98 else Vector3.FORWARD)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))


## Rullalautailutempun lauta (-1) tai este (temppu_rulla.gd ESTEET).
func _rulla(este: int) -> Node3D:
	var n := Node3D.new()
	var r = Rulla.new(null)
	if este < 0:
		r._lauta(n)
	else:
		r._este(n, este)
	return n


## Koko hautausmaan piha tasaisella maalla: kappeli, hautakivirivit ja hiekka-alueet.
func _hautausmaa() -> Node3D:
	var n := Node3D.new()
	var siirto := Node3D.new()
	siirto.position = Vector3(-Kappeli.PAIKKA.x, 0, -Kappeli.PAIKKA.y)
	n.add_child(siirto)
	Kappeli.rakenna(siirto, func(_x: float, _z: float) -> float: return 0.0, B.mat(Color(0.6, 0.54, 0.45)))
	return n


## Konstaapelin hattukepponen (temppu_patsas.gd): molemmat kädet kartion kyljissä; läpimenot tarkistetaan (Asento.solids).
func _kartio_ote() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var ch: Node3D = Looks.make(n, Looks.player())
	ch.play("Idle")
	for i in 20:
		await get_tree().process_frame
	var tip := Patsas.KANTO
	var totsa: Node3D = Kartio.luo(n, Patsas.TOTSA_H, Patsas.TOTSA_U0, Patsas.TOTSA_U1, Patsas.TOTSA_LEVY)
	totsa.position = tip - Vector3(0, Patsas.TOTSA_H, 0)
	for i in 10:
		for lr: String in ["_l", "_r"]:
			Patsas.tartu_kartioon(ch, lr, ch.to_global(tip), Patsas.OTE_KANTO)
		await get_tree().process_frame
	var lapi: int = Asento.solids(ch, n, 2.0)
	print("MALLI kartio-ote: läpimenoja %d" % lapi)
	if lapi > 0:
		vikoja += 1
		print("TESTI VIKA mallikuvat: kartio-ote: %d läpimenoa" % lapi)
	return n


## Patsaan hatutuksen nosto (temppu_patsas.gd) oikean patsaan vieressä: --malli=patsasnosto [--u=0.3,0.5]. Läpimenot tötsään ja
## patsaaseen joka vaiheessa; kuvassa viimeinen vaihe.
func _patsasnosto() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var pat := Node3D.new()
	n.add_child(pat)
	KajPatsaat.lonnrot(pat)
	var p: Patsas = Patsas.new(null)
	var lava: Dictionary = pat.get_meta("lava")
	p._p = {"pat": pat, "fig": pat.get_node("Patsas_lonnrot"), "half": float(lava.half), "top": float(lava.top), "laatta": float(lava.laatta),
		"sx": float(lava.puoli), "mitattu": false, "totsa": null}
	p._mittaa()
	var hy: Node3D = Looks.make(n, Looks.player())
	hy.play("Idle", 0.0)
	var o := {"vaihe": "nosto", "u": 0.0, "nojaus": 0.0, "hyppaaja": hy, "totsa": p._totsa(n), "lt": 0.0, "kasi": "_l" if signf((hy.bone_position("upperarm_l") as Vector3).x) == p._p.sx else "_r"}
	for i in 20:
		await get_tree().process_frame
	hy.global_transform = p._seisonta(0.0)
	o["nojaus_max"] = p._laske_nojaus(hy, o.kasi)
	print("MALLI patsasnosto: nojaus %.2f" % o.nojaus_max)
	var vaiheet := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--u="):
			vaiheet = Array(a.trim_prefix("--u=").split(",")).map(func(q: String) -> float: return float(q))
	if vaiheet.is_empty():
		vaiheet = range(21).map(func(i: int) -> float: return i * 0.05)
	for u: float in vaiheet:
		o.u = u
		o.nojaus = float(o.nojaus_max) * smoothstep(0.3, 0.7, u)
		for i in 3:
			p._hahmo_paikalleen(o)
			await get_tree().process_frame
		var tip: Vector3 = (o.totsa as Node3D).global_position + Vector3(0, Patsas.TOTSA_H, 0)
		var g: Dictionary = Patsas.kartio_ote(hy, o.kasi, hy.to_local(tip), (hy.global_basis.inverse() * Vector3.UP).normalized(), p._otekohta, p._otekierto)
		var lapi: int = Asento.solids(hy, n, 2.0, [o.totsa, pat])
		print("MALLI patsasnosto %d %%: läpimenoja %d, vinous %.2f, ranne %.3f m tavoitteesta" % [roundi(u * 100.0), lapi, g.vino, hy.bone_position("hand" + str(o.kasi)).distance_to(g.ranne)])
		if lapi > 0:
			vikoja += 1
			print("TESTI VIKA mallikuvat: patsasnosto %d %%: %d läpimenoa" % [roundi(u * 100.0), lapi])
		if vaiheet.size() < 21 or roundi(u * 100.0) % 20 == 0:
			var c := hy.to_global((hy.bone_position("hand" + str(o.kasi)) as Vector3))
			for s: Array in [["a", Vector3(0.9, 0.2, 1)], ["b", Vector3(-1, 0.35, 0.3)]]:
				await _kuva("patsasnosto_%03d%s" % [roundi(u * 100.0), s[0]], c, s[1], 0.75 / 2.0 / tan(deg_to_rad(12.0)))
	return n


## Lintubongauksen lintu (lintumallit.gd); ui = telkkä uimassa.
func _lintu(laji: String, ui := false) -> Node3D:
	var n := Node3D.new()
	var o := Linnut.luo(n, laji)
	Linnut.siivet(o, 0.12, -0.2)
	if laji == "telkka":
		Linnut.uimaan(o, ui)
	return n


## Tutkapistooli yksin ja poliisin käsissä: tähtää ja kupeella (läpimenot).
func _tutka(poliisi := false) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	if not poliisi:
		Tutka.nayta(Tutka.luo(n), 68)
		return n
	var i := 0
	for tahtaa: bool in [true, false]:
		var ch: Node3D = Ratsia.konstaapeli(n)
		ch.position.x = i * 1.4
		ch.play("Idle", 0.0)
		for k in 5:
			await get_tree().process_frame
		var g: Node3D = Tutka.luo(ch)
		Tutka.nayta(g, 68)
		Tutka.ota(ch, g, tahtaa)
		for k in 5:
			await get_tree().process_frame
		print("MALLI tutka %s: läpimenoja %d" % ["tähtää" if tahtaa else "kupeella", Asento.solids(ch, n)])
		for s: Array in [["edesta", Vector3(-0.5, 0.15, -1)], ["eteen", Vector3(0.35, -0.15, -1)], ["oikea", Vector3(1, 0.2, -0.25)], ["takaa", Vector3(-0.35, 0.5, 1)], ["ylha", Vector3(0.1, 1, -0.3)]]:
			await _kuva("tutka_%d_%s" % [i, s[0]], g.global_position + Vector3(0, 0.05, 0), s[1], (1.0 if tahtaa else 1.3) / 2.0 / tan(deg_to_rad(12.0)))
		i += 1
	return n


## Putkassa istuja (loppukuvat.gd _putka): kädet polvilla läheltä.
func _putkaistuja() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	B.mesh(n, B.boxm(Vector3(1.4, 0.495, 0.68)), Vector3(0, 0.2475, -0.16), Color(0.4, 0.45, 0.5))
	var me: Node3D = Looks.make(n, Looks.player())
	me.play("Sitting_Idle", 0.0)
	Pose.nojaa_eteen(me, 0.5)
	Pose.seat(me, Vector3(0, 0, 1), Vector3(0, 0.495, 0))
	Pose.feet_to_floor(me, 0.0, Vector3(0, 0, 1))
	for i in 3:
		await get_tree().process_frame
	Loppu.kadet_polville(me, n)
	for i in 3:
		await get_tree().process_frame
	print("MALLI putkaistuja: läpimenoja %d" % Asento.solids(me, n))
	for lr: String in ["_l", "_r"]:
		await _kuva("putkaistuja_kasi" + lr, me.to_global(me.bone_position("hand" + lr)), Vector3(0.5, 0.6, 1), 0.4 / 2.0 / tan(deg_to_rad(12.0)))
	return n


## Rautatiesilta (train.gd): kaksi jännettä, vedenpinta y = 0.
func _silta() -> Node3D:
	var n := Node3D.new()
	Train.build_truss(n, Vector3(-32, 8, 0), Vector3(32, 8, 0), 0.0)
	return n


## Raatihuoneen seinäkello (kajaani.gd) harmaata seinälevyä vasten, taulu +Z:aan päin.
func _kello() -> Node3D:
	var n := Node3D.new()
	B.mesh(n, B.boxm(Vector3(0.8, 0.8, 0.02)), Vector3(0, 0, -0.01), Color(0.78, 0.66, 0.42))
	var bx := {}
	for k in ["paint", "white", "dark"]:
		bx[k] = SurfaceTool.new()
		(bx[k] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var kaj: Node = Kajaani.new()
	kaj._rh_wall_clock(bx, Vector3.ZERO, Vector3(0, 0, 1))
	kaj.free()
	for k: String in bx:
		var mi := MeshInstance3D.new()
		mi.mesh = (bx[k] as SurfaceTool).commit()
		mi.material_override = B.mat({"paint": Color(0.45, 0.33, 0.2), "white": Color(0.94, 0.93, 0.89), "dark": Color(0.08, 0.08, 0.09)}[k])
		n.add_child(mi)
	return n


class TasainenMaa extends Node3D:
	func h(_x: float, _z: float) -> float:
		return 0.0


## Autokaupan viirinauha (rikos/oma_auto.gd) tasaisella maalla.
func _viirit() -> Node3D:
	var n := Node3D.new()
	var maa := TasainenMaa.new()
	OmaAuto.new()._viirit(n, maa, Vector2(-4, 0), Vector2(4, 0))
	maa.free()
	return n


## Hautausmaan kappeli ilman hautoja ja hiekka-alueita, kuisti +Z:aan päin.
func _kappeli() -> Node3D:
	var n := Node3D.new()
	var k: Node3D = Kappeli.rakenna(n, func(_x: float, _z: float) -> float: return 0.0, null, false)
	k.transform = Transform3D.IDENTITY
	return n


## Malli, jonka tekijä lisää sen annettuun solmuun.
func _solmuun(tee: Callable) -> Node3D:
	var n := Node3D.new()
	tee.call(n)
	return n


## Humppabändin koko rumpusetti (kalvon nimi, telineet ja symbaalit) ilman rumpalia ja kapuloita, samalla funktiolla kuin bändissä.
func _rummut() -> Node3D:
	var bandi: Node3D = Humppa.new()
	bandi.set_process(false)
	add_child(bandi)
	bandi._add_drums(Vector3.ZERO, {"model": "male"})
	var m: Dictionary = bandi._members[-1]
	var n: Node3D = m.kit
	(m.ch as Node3D).get_parent().remove_child(m.ch)
	(m.ch as Node3D).queue_free()
	for k: Node3D in m.sticks:
		if is_instance_valid(k) and k.get_parent() != null:
			k.visible = false
	n.get_parent().remove_child(n)
	bandi.queue_free()
	return n


## Harmonikka palje auki soittoasennossa (humppa_band.gd siirtää bassopuolta samoin).
func _haitari() -> Node3D:
	var n: Node3D = Soittimet.haitari()
	(n.get_node("palje") as Node3D).scale.x = 0.9
	(n.get_node("basso") as Node3D).position.x = 0.145 - 0.306 * 0.9 - 0.05
	return n


func _kokko() -> Node3D:
	var n := Node3D.new()
	Piha.kokko(n, func(_a: float, _r: float) -> float: return 0.0)
	return n


func _polkky() -> Node3D:
	var n := Node3D.new()
	n.add_child(Piha.koivupolkky(0.17, 0.62, 2))
	return n


func _kantokivi(kanto: bool) -> Node3D:
	var n := Node3D.new()
	if kanto:
		Maisema.kanto(n, 0.3, 30)
	else:
		Maisema.kivi(n, 0.4, 40)
	return n


static func _puimuri() -> Node3D:
	var n := Node3D.new()
	KaisuaKoneet.puimuri(n)
	return n


## Kaisuan työkone sellaisena kuin se on pihassa (kaisua_koneet.gd implement).
func _tyokone(id: String) -> Node3D:
	var n := Node3D.new()
	KaisuaKoneet.implement(n, id)
	return n


func _paalain(kulma := 0.0) -> Node3D:
	var n := Node3D.new()
	var osat: Dictionary = KaisuaKoneet._paalain(n)
	(osat.gate as Node3D).rotation.x = kulma
	return n


## Torin pöytä tai teltta kokonaan tavaroineen samalla funktiolla kuin torilla (kajaani.gd).
func _koju(tavara: String) -> Node3D:
	var n := Node3D.new()
	var tori: Node3D = Kajaani.new()
	tori._market_stall(n, tavara, _arpa())
	tori.free()
	return n


## Kioski kylttineen ja myyjineen. Hahmo tarvitsee puun, joten solmu käy puussa rakennuksen ajan.
func _kioski(laji: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var tori: Node3D = Kajaani.new()
	tori._tori_kiosk(n, laji)
	remove_child(n)
	return n


func _teltta(kukat: bool) -> Node3D:
	var n := Node3D.new()
	var tori: Node3D = Kajaani.new()
	tori._tori_tent(n, 5.0, kukat, _arpa())
	tori.free()
	return n


func _arpa() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	return r
