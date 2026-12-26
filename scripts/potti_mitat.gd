extends RefCounted
## Potti-raha-automaatin mitat (m), symbolit ja painetun paneelin alueet: yhteiset koneelle (potti_kone.gd), pelille (hedelmapeli_game.gd)
## ja kuvien piirtäjälle (tools/potti_taide.gd). Paneelin koordinaatit: x keskeltä oikealle, v paneelin alareunasta ylös pitkin
## kallistettua pintaa. Konsolin koordinaatit: x keskeltä oikealle, s yläreunasta alas pitkin nappipintaa.

## Symbolit atlaksen järjestyksessä (3 x 3).
const SYMBOLIT := ["kirsikka", "sitruuna", "appelsiini", "luumu", "rypale", "meloni", "kello", "bar", "seiska"]

const PL := 0.54  # paneelin leveys
const PK := 0.55  # paneelin korkeus pintaa pitkin
const KS := 0.118  # konsolin nappipinnan pituus
const NAPPI := Vector2(0.046, 0.03)  # napin kansi

# Paneelin vyöhykkeet (v): rullat, punainen nauha, voittotaulu, otsikko.
const V_NAUHA := 0.19
const V_TAULU := 0.266
const V_OTSIKKO := 0.463

# Rullaikkunat.
const RULLA_X := [-0.108, -0.013, 0.082]
const RULLA_V := 0.098
const IKKUNA := Vector2(0.077, 0.114)
const RIVI := 0.0365  # rivien väli ikkunassa

## Linjat: rullien rivit (−1 ylä, 0 keski, 1 ala), nauhan paikka vasemmalla ja numeroruudun paikka oikealla (v keskiviivasta), väri.
const LINJAT := [
	{"rivit": [0, 0, 0], "nauha": 0.0, "ruutu": 0.0, "vari": Color(0.83, 0.11, 0.09)},
	{"rivit": [-1, -1, -1], "nauha": 0.024, "ruutu": 0.0255, "vari": Color(0.1, 0.52, 0.27)},
	{"rivit": [1, 1, 1], "nauha": -0.024, "ruutu": -0.0255, "vari": Color(0.1, 0.33, 0.66)},
	{"rivit": [-1, 0, 1], "nauha": 0.048, "ruutu": -0.051, "vari": Color(0.93, 0.76, 0.12)},
	{"rivit": [1, 0, -1], "nauha": -0.048, "ruutu": 0.051, "vari": Color(0.9, 0.45, 0.1)},
]
const NAUHA_X := Vector2(-0.263, -0.17)
const NAUHA_K := 0.015
const RUUTU_X := 0.136
const RUUTU_K := 0.017
const KOLIKKORAKO := Vector2(0.176, 0.1)

## Voittotaulu: rivit ylhäältä alas kahdessa palstassa.
const PALSTAT := [["seiska", "bar", "kello", "meloni", "rypale", "luumu"], ["appelsiini", "kirsikka", "sitruuna", "kirsikka2", "kirsikka1"]]
const PALSTA_X := [-0.262, -0.124]
const PALSTA_L := 0.13
const TAULU_YLA := 0.444
const TAULU_RIVI := 0.0275

# Näytöt ja tuplauksen valot (keskikohta x, v ja koko).
const NRO := Vector2(0.173, 0.428)
const NRO_K := Vector2(0.062, 0.04)
const PIENI := Vector2(0.115, 0.428)
const SUURI := Vector2(0.231, 0.428)
const VALO_K := Vector2(0.042, 0.03)
const VOITTO := Vector2(0.137, 0.366)
const PELIT := Vector2(0.137, 0.316)
const NAYTTO_K := Vector2(0.062, 0.026)

## Napit: konsolissa (x, s), voitonmaksu punaisessa nauhassa (x, v).
const NAPIT := {
	"l1": [Vector2(-0.205, 0.04), Color(0.86, 0.1, 0.07)],
	"l2": [Vector2(-0.127, 0.04), Color(0.09, 0.33, 0.75)],
	"l3": [Vector2(-0.049, 0.04), Color(0.08, 0.55, 0.26)],
	"pieni": [Vector2(0.031, 0.04), Color(0.95, 0.5, 0.06)],
	"suuri": [Vector2(0.109, 0.04), Color(0.97, 0.84, 0.13)],
	"pelaa": [Vector2(0.198, 0.077), Color(0.08, 0.6, 0.26)],
	"maksu": [Vector2(0.118, 0.228), Color(0.97, 0.82, 0.12)],
}

const PX := 2048.0 / PL  # painokuvan pikseliä metrillä
const KUVA := Vector2(2048.0, 2660.0)  # paneeli, konsoli ja nappien kannet allekkain
const KANNET_Y := (PK + KS) * PX + 4.0


## Paneelin piste painokuvassa (px).
static func paneeli_px(x: float, v: float) -> Vector2:
	return Vector2((x + PL / 2.0) * PX, (PK - v) * PX)


static func konsoli_px(x: float, s: float) -> Vector2:
	return Vector2((x + PL / 2.0) * PX, (PK + s) * PX)


## Napin kannen alue painokuvassa.
static func kansi_px(nappi: String) -> Rect2:
	var i := NAPIT.keys().find(nappi)
	return Rect2(Vector2(8.0 + i * (NAPPI.x * PX + 12.0), KANNET_Y), NAPPI * PX)


## Voittotaulun rivin alue (x, v alareuna, leveys, korkeus).
static func rivin_alue(palsta: int, i: int) -> Rect2:
	return Rect2(PALSTA_X[palsta], TAULU_YLA - (i + 1) * TAULU_RIVI, PALSTA_L, TAULU_RIVI)
