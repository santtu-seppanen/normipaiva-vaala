# Kyltit

Kaikki pelin kyltit tehdään samalla kirjastolla (`scripts/kyltit.gd`): oikea levy, oikea pinta ja fontti, joka tulee pelin mukana. Aika on 90-luvun
Suomi: maalattua peltiä, emalia, puuta, opaaliakryylisiä valomainoksia, irtokirjaimia ja käsin kirjoitettuja lappuja. Ei digitulosteita, ei
nykyajan logoja.

## Kyltin tyyppi

| Tyyppi | Milloin | Kutsu |
|---|---|---|
| Kilpi | Tavallinen peltikyltti: aukioloajat, ohjeet, pysäkit, opastaulut | `B.sign_plate(...)` tai `Kyltit.levy(..., {"laji": Kyltit.PELTI})` |
| Emalikilpi | Vanha kadunnimi, talonumero, rautatien kyltti | `levy(..., {"laji": Kyltit.EMALI})` |
| Puukyltti | Laavu, sauna, satama, museo, kesäkahvila | `levy(..., {"laji": Kyltit.PUU})` |
| Valomainos | Kauppa, baari, apteekki, grilli; syttyy katuvalojen mukana (`scripts/valomainos.gd`) | `valolaatikko(...)` |
| Irtokirjaimet | Asema, virasto, hotelli, teatteri, kivi- ja tiiliseinä | `irtokirjaimet(...)` |
| Banderolli | Tapahtuma, tanssit, markkinat | `banderolli(...)` |
| Valokiekko | Pyöreä ulokekyltti (suutari, olut) | `kiekko(...)` |
| Juliste | Painettu juliste julistepylväässä tai seinällä | `juliste(...)` |
| Laatta | Muistolaatta, vanha rakennus | `laatta(...)` |
| Lappu | Oven tai ikkunan käsin kirjoitettu ilmoitus | `lappu(...)` |

- Kilpi on keskeltä paikallaan ja luettavissa molemmin puolin. Muiden takapinta on z = 0 ja etupuoli +Z, joten ne asetetaan suoraan seinän pintaan.
- Jokaisella juurella on metatiedot `width`, `height` (m) ja `kyltti` (teksti). Paikka lasketaan leveydestä, ei arvata.
- Fonttikoko on sama kuin ennen: 100 = 0,5 m korkea rivi.
- Pinta on varjostin `shaders/kyltti.gdshader`: reunaviiva, ruuvit, sateen valumat, emalin lohkeamat, puun saumat ja hilseily, akryylin putkivalo.
  `kuluma` 0 = uusi, 1 = vanha.
- Valitsin `hehku` (0,5–1) tekee kilvestä valaistun: tulostaulut, bussin linjanumero, ON AIR ja uloskäynti. Ulkona valolaatikko hoitaa tämän itse illalla.
- `B.sign_plate(vanhempi, teksti, pohja, väri, rivi, fonttikoko, reuna, fontti, valitsimet)` on sama kuin `levy`; minipelien kyltit tehdään sillä.

## Paikalleen asettaminen

- **Rako 5 mm** (`Kyltit.RAKO`): kirjaimet ja kuviot ovat vähintään 5 mm levyn pinnasta. Kajaanissa ja Vaalassa sijainti pyöristyy 1–2 mm:iin, ja
  ohuempi rako välkkyy tai katoaa (`docs/kehitys.md`, "Karttojen paikat ja sijainnin tarkkuus").
- **Pienennys `Kyltit.skaalaa(n, k)`:lla**, ei `n.scale`:lla: pelkkä `scale` kutistaa myös raon.
- **`"yksi": true`** jättää tekstin pois takaa: seinäkyltti ja kyltti, jonka takana on tolppa. **`Kyltit.tolppaan`** siirtää kyltin tolpan eteen.
- **Talon nimikyltti seinälle:** `Kyltit.esteet` kerää ikkunat, ovilipat ja parvekkeet kyltin tasoon ja `Kyltit.vaista` siirtää kyltin lähimpään vapaaseen
  kohtaan (Vaalassa `vaala.gd _sovita_kyltit`, Kajaanissa `kajaani.gd _vaista_ikkunat`). Loki kertoo, jos vapaata kohtaa ei ole.
- **Räystäs ja katos:** laske katon alapinta tai katoksen etureuna mallin mitoista. Kyltti on räystään alla tai sen etupuolella, ei puoliksi katon sisällä.
- **Puut:** `clear_trees_poly` poistaa puut kyltin edestä (nimikylteillä automaattisesti).
- **Pysäkin aikataulu** `Merkit.aikataulu(...)`: samat ajat kuin pelin busseilla (`main.gd BUSSIT`).

## Fontit

Fontit ovat kansiossa `assets/fontit` (vapaat lisenssit, `docs/tekijanoikeudet.md`), ja `Kyltit.fontti(nimi)` antaa ne etäisyyskenttäfonttina: teksti
on terävä läheltä ja kaukaa, eikä koneen omilla fonteilla ole väliä.

| Nimi | Käyttö |
|---|---|
| `virallinen` | Viranomaiset, opasteet, kadunnimet, pysäkit (Helvetican tapainen) |
| `lihava` | Valomainokset ja hinnat |
| `funkis` | Asemat, teatterit, 50-luvun talot |
| `cooper` | Grillit, kahvilat ja kioskit |
| `kapea` | Pitkät tekstit ja luettelot |
| `sivellin`, `neon` | Kukkakaupat, kampaamot, baarien neonit |
| `antiikva` | Apteekki, museo, ravintola, muistolaatat |
| `sapluuna` | Varuskunta |
| `tussi`, `kasin` | Laput ja ilmoitukset |
| `naytto` | Numeronäytöt |

## Liikennemerkit

`scripts/liikennemerkit.gd` piirtää 90-luvun suomalaiset merkit: `merkki(parent, nimi, {"arvo", "koko"})`, `tolpassa(...)` ja `pysakki(...)`.
Nimet: `umpitie`, `taksi`, `kiertoliittyma`, `ohitus`, `suojatie`, `pysakointi`, `pysakki` (sininen kaukoliikenne), `paikallispysakki` (keltainen),
`korkeus`, `nopeus`, `stop`, `kolmio`. Kieltomerkkien pohja on keltainen kuten Suomessa, ja vuodesta 1994 reunassa on kapea keltainen viiva.

## Kuvat

- `tools/testit/kyltit_tyypit.tscn`: jokainen tyyppi seinällä, lähikuvat ja iltakuva.
- `tools/testit/kyltit_kuvat.tscn --kartta=vaala|kajaani|neittava|mokki`: kartan jokainen kyltti paikallaan numeroituina arkkeina. Loki kertoo tekstin,
  koon ja solmun sekä irralliset tekstit, joilla ei ole levyä. `--vain=<tekstin osa>[,...]` rajaa, `--isot` tallentaa myös täysikokoiset kuvat,
  `--osa=1/3` kuvaa joka kolmannen (osat voi ajaa rinnakkain, enintään kolme Godotia kerralla), `--kaikki` ottaa mukaan myös rekisterikilvet ja toistot ja
  `--peittaja` kertoo, mikä verkko on kyltin ja kameran välissä.

## Esikuvat

- Kadunnimet ja osoitenumerot: [Kunnan osoitteistamisohje](https://sulkava.fi/wp-content/uploads/2019/02/Kunnan-osoitteistamisohje.pdf)
- Liikennemerkit: [Suomen liikennemerkit](https://fi.wikipedia.org/wiki/Suomen_liikennemerkit), [Road signs in Finland](https://en.wikipedia.org/wiki/Road_signs_in_Finland),
  [tieliikenneasetus 182/1982](https://www.edilex.fi/smur/19820182)
- Katukuva ja mainoskyltit: Kalevan kuvagalleriat [90-luvun Oulu](https://www.kaleva.fi/galleriat/90-luvun-oulu-naytti-toisenlaiselta-viinijuhlia-po/2501065) ja
  [Oulun Isokatu 90-luvulla](https://www.kaleva.fi/galleriat/vanhat-kuvat-tallainen-oli-oulun-isokatu-90-luvull/3449470),
  [Signs in Finland](https://commons.wikimedia.org/wiki/Category:Signs_in_Finland) (kuvia ei kopioida peliin)

## Tekemättä (haara `wip-kyltit`)

- Karttojen kyltit on vaihdettu kirjastoon, mutta niitä ei ole katsottu kuvista: aja `kyltit_kuvat.tscn` jokaiselle kartalle (vaala, kajaani, neittava,
  mokki), katso arkit ja korjaa. Lokin `IRRALLINEN`-rivit ovat tekstejä ilman levyä.
- `kyltit_kuvat.gd` laittaa Kajaanin kohtaan y -4000. Siirrä se pelin paikkaan (`main.gd` `KAJAANI_POS`), koska kaukana origosta sijainti pyöristyy 2 mm:iin
  ja teksti voi kadota levyn sisään. Tarkista tekstin väli levyyn myös OpenGL:llä.
- Kajaanin tori on peilattu (`kajaani.gd`, tekstit käännetään takaisin `Label3D`-solmuina): tarkista, että torin kyltit ovat oikein päin.
- V-650: kadunnimikyltti väistää nyt lehdenjaon kylttiä (`_lehti_kyltti`), mutta korjausta ei ole katsottu kuvasta.
- Sisätilojen kyltit on katsottu Siitarista, Dominosta, Kino Sisusta ja bändikämpästä. Muut huoneet ovat katsomatta.
