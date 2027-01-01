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
| K-marketin merkki | Kajaanin ja Vaalan K-market: keltainen kotelo, punainen MARKET, kaksi K-ruutua (ketjun merkki 1993–2002) | `kk_market(parent, korkeus, nimi)` |
| Ketjun oma merkki | S-market, K-rauta, Anttila, Osuuspankki, Alko, Veikkaus, VR … (`scripts/ketjumerkit.gd`) | `Ketjumerkit.kotelo`, `kilpi` tai `merkki` |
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

Otsikot, tekstitykset ja käsiala (päiväkirja, aamulappu, matkaopas, valikot, korkit) käyttävät koneen omaa fonttia (`B.sys_font`: Impact,
Bradley Hand, Segoe Print...). Jos koneessa ei ole yhtäkään niistä (selain aina, Linux usein), tilalle tulee pelin oma vastine
(`build.gd OMAT_FONTIT`), eikä teksti putoa tavalliseksi perusfontiksi.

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

## Kiinnitys

Kyltti ei leiju eikä tolppa mene tekstin edestä:

- **Seinä, otsalauta, muistokivi:** takapinta 5 mm pinnasta. Etäisyyden laskee `Kyltit.seinasta(n)` (levyn origo on keskellä, valolaatikon ja
  irtokirjainten takana), ei kiinteä 6–12 cm: silloin kyltti leijuu varjoineen seinän edessä. Listan tai ikkunan eteen Kajaanissa valinta `"irti"` (m).
  Pienennys aina `Kyltit.skaalaa`, ei `scale`.
- **Yksi tolppa** (kilpi, merkki): `Kyltit.tolppaan(n, säde)` siirtää levyn tolpan eteen kiinnikkeineen.
- **Kaksi jalkaa** (opastaulu, myös kallistettu): `Kyltit.jaloille(n, maan korkeus, puu)` paikan ja kierron asettamisen jälkeen. Yksipuolinen taulu
  tehdään valinnalla `"yksi": true`, jolloin takana ei ole tekstiä jalkojen takana.
- **Tasakatto:** kattokyltti jalkoineen reunakaiteen (0,6 m) päälle (`kajaani.gd _facade_sign` "katto").

Paikka valitaan niin kuin oikea kyltinasentaja:

- Kyltti mahtuu omalle seinälleen eikä ulkone kulman yli, ja se on umpinaisella seinällä: ei ikkunan, vesipellin, ovilipan tai pilarin päällä. Poikkeus
  on ikkunaan teipattu lappu (Vaalan LOPPUUNMYYNTI, PAPILLA), joka on puitteen edessä.
- Tolppa seisoo jalkakäytävän reunassa tai nurmella, ei ajoradalla, kävelyreittien risteyksessä eikä näyteikkunan edessä. Liikkeen oman ilmoituksen paikka on
  A-teline (`kajaani.gd _a_board`), ei pysyvä tolppa.
- Kyltin edessä ei ole puuta, pysäköityä autoa eikä katoksen pilaria.
- Koko on ihmisen mittakaavassa: polun opaste 1–2,5 m, ei neljää metriä.

Tarkistus: `--tarkista` ja `--paikat` (kohta Kuvat).

Kyltin teksti on sellainen, jonka paikan pitäjä olisi oikeasti maalannut: ei tekijän muistiinpanoja ("tarkistettava"). Legendat (Hanhikivi, Manamansalo)
kerrotaan yhä "sanotaan"-muodossa.

## Liikennemerkit

`scripts/liikennemerkit.gd` piirtää 90-luvun suomalaiset merkit: `merkki(parent, nimi, {"arvo", "koko"})`, `tolpassa(...)` ja `pysakki(...)`.
Nimet: `umpitie`, `taksi`, `kiertoliittyma`, `ohitus`, `suojatie`, `pysakointi`, `pysakki` (sininen kaukoliikenne), `paikallispysakki` (keltainen),
`korkeus`, `nopeus`, `stop`, `kolmio`. Kieltomerkkien pohja on keltainen kuten Suomessa, ja vuodesta 1994 reunassa on kapea keltainen viiva.

## Kuvat

- `tools/testit/kyltit_tyypit.tscn`: jokainen tyyppi seinällä, lähikuvat ja iltakuva.
- `tools/testit/kyltit_fontit.tscn`: kaikkien fonttien merkit etäisyyskentästä ja tavallisena. Uusi fontti ajetaan tästä läpi; rikkinäinen merkki
  (reikä, läiskä) korjataan `tools/kyltti_fontit.py`:llä, ja muutos kirjataan tiedostoon `assets/fontit/LISENSSIT.txt`.
- `tools/testit/kyltit_kuvat.tscn --kartta=vaala|kajaani|neittava|mokki|retket|varuskunta`: kartan jokainen kyltti paikallaan numeroituina arkkeina. Loki kertoo tekstin,
  koon ja solmun sekä irralliset tekstit, joilla ei ole levyä. `--vain=<tekstin osa>[,...]` rajaa, `--isot` tallentaa myös täysikokoiset kuvat,
  `--osa=1/3` kuvaa joka kolmannen (osat voi ajaa rinnakkain, enintään kolme Godotia kerralla), `--kaikki` ottaa mukaan myös rekisterikilvet ja toistot ja
  `--peittaja` kertoo, mikä verkko on kyltin ja kameran välissä.
- `... --kartta=huoneet [--huone=siitari,kirjasto]`: sisätilojen kyltit huone kerrallaan (paikat `sisatilat_kuvat.gd`:stä). Kuvaa kolme huonetta
  kerrallaan, muuten muisti loppuu. Osa kuvista on kyltin takaa seinän sisältä: ne kuuluvat kaksipuolisille kylteille ja ovat muuten turhia.
- `... --tarkista --ei-yhdistelya`: mittaa kiinnityksen kolmioista ilman kuvia (`tools/testit/kyltti_tarkistus.gd`) ja tulostaa vain löydökset: LÄPI (jokin
  kulkee levyn etupuoliskon läpi), PEITTÄÄ (jokin tekstin edessä alle 1,2 m), IRTI (yli 3,5 cm lähimmästä pinnasta), IKKUNA (levyn takana lasi), OSIN TYHJÄN
  PÄÄLLÄ (seinäkyltti ulkonee seinän yli) ja YLI REUNAN (teksti ei mahdu). `--ei-yhdistelya` pitää kylttien osat erillään, muuten kartta yhdistää ne
  yhteiseen verkkoon ja mittaus hälyttää turhaan. Räystäässä tai katoksen reunassa riippuva kyltti saa ulota tyhjän päälle.
- `... --paikat`: yleiskuva silmän korkeudelta 5–14 m:n päästä ja mitat (alareunan korkeus, vapaa matka edessä, ajoradalla, maassa).

## Esikuvat

- Kadunnimet ja osoitenumerot: [Kunnan osoitteistamisohje](https://sulkava.fi/wp-content/uploads/2019/02/Kunnan-osoitteistamisohje.pdf)
- Liikennemerkit: [Suomen liikennemerkit](https://fi.wikipedia.org/wiki/Suomen_liikennemerkit), [Road signs in Finland](https://en.wikipedia.org/wiki/Road_signs_in_Finland),
  [tieliikenneasetus 182/1982](https://www.edilex.fi/smur/19820182)
- K-ryhmän ketjujen merkit: [Keskon vuosikertomus 1995](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1995/fkesko.pdf), s. 9, ja
  [K-Market, Logot](https://fi.wikipedia.org/wiki/K-Market). Vuosina 1993–2002 ketju oli KK Market; "K-market" ilman K-ruutuja on vuodelta 2002.
  Merkki on piirretty itse, kuvatiedostoa ei ole kopioitu. Sisätilan värit (otsalista, hyllynreunat, KASSA, OLUET, myyjän paita) ovat arvio
  ketjun väreistä, sisäkuvaa ei löytynyt.
- Katukuva ja mainoskyltit: Kalevan kuvagalleriat [90-luvun Oulu](https://www.kaleva.fi/galleriat/90-luvun-oulu-naytti-toisenlaiselta-viinijuhlia-po/2501065) ja
  [Oulun Isokatu 90-luvulla](https://www.kaleva.fi/galleriat/vanhat-kuvat-tallainen-oli-oulun-isokatu-90-luvull/3449470),
  [Signs in Finland](https://commons.wikimedia.org/wiki/Category:Signs_in_Finland) (kuvia ei kopioida peliin)

## Ketjujen ja yritysten merkit

Oikean ketjun kyltissä on ketjun oma merkki 90-luvun asussa, ei nimeä pelin fontilla. Merkit piirretään itse monikulmioista (`scripts/ketjumerkit.gd`,
mitat lähteen kuvasta), kuvatiedostoja ei kopioida. `Ketjumerkit.kotelo` on valomainos, `kilpi` pelti- tai emalikilpi ja `merkki` pelkkä merkki
(`syv` = kohokirjainten syvyys, `vari` = yksivärinen). Kaikki merkit vierekkäin: `tools/testit/aja.sh tscn tools/testit/ketjumerkit_kuvat.tscn`.

| Merkki | Asu 90-luvulla | Missä pelissä | Lähde |
|---|---|---|---|
| S-market | sininen kaksiraitainen vino S ja vino MARKET | Vaala, katto ja ovi | [SOK 1994](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1994/fsok.pdf), s. 30, ja [SOK 1996](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1996/fsok.pdf), s. 4 ja 47 |
| K-rauta | keltainen, sininen ja valkoinen vino ruutu, musta K-RAUTA | Vaalan K-raudan pylväs | [Kesko 1996](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1996/fkesko.pdf), s. 7, ja [K-Rauta](https://fi.wikipedia.org/wiki/K-Rauta) |
| K-ruutu | sininen ruutu, punainen yläraita, vihreä alaraita | pylväs, muovikassit | [Kesko 1995](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1995/fkesko.pdf), s. 9 |
| Anttila | taiteltu punavalkoinen A turkoosissa ruudussa, pyöreät punaiset kirjaimet | Kajaani, seinä ja katto | [Kesko 1996](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1996/fkesko.pdf), s. 21 |
| Osuuspankki | oranssi ympyrä, valkoiset o ja p samassa varressa | Vaalan osuuspankki | [Osuuspankkiryhmä 1997](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1997/fokoryhm.pdf), kansi |
| Veikkaus | punainen kolmio sinisen pallon päällä, musta varjo | kaupan kuponkipiste | [Veikkaus 1996](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1996/fveikkau.pdf), kansi |
| Tapiola | valkoinen puu vihreässä ympyrässä | Kalevan talo, Vaala | [Tapiola 1996](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1996/ftapiola.pdf) |
| Enso | vihreä EG-merkki (Stora Enso syntyi vasta 1998) | Kalevan talo, Vaala | [Enso-Gutzeit 1995](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1995/fenso_gu.pdf), [Enso 1996](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1996/fenso.pdf) |
| RAY | punainen apila | pajatsojen kyltit | [RAY 1996](https://web.lib.aalto.fi/fi/old/yrityspalvelin/pdf/1996/fraha_au.pdf), s. 34 |
| VR | kaksiviivainen yhteen kirjoitettu VR (1985–2009) | junat, aseman juliste | [VR-Yhtymä](https://fi.wikipedia.org/wiki/VR-Yhtymä) |
| Alko | tummanpunainen kaunokirjoitus ja pikari ympyrässä (1990-luvulta vuoteen 2007) | kaupan Alko-hylly | [Alko](https://fi.wikipedia.org/wiki/Alko) |

- Ennallaan, koska asu tulee 1989 kuvasta: Vaatehuone, Instrumentarium, Yhdyspankki, Pepsi, Hotelli Valjus.
- Lähdettä ei löytynyt (V-738): Otto-automaatti, Matkahuolto ja puhelinkopit.

## Tilanne

- Kaikkien karttojen kyltit (Vaala, Neittävä, mökki, golf, Kajaani, retkikohteet, varuskunta) on kuvattu, mitattu ja korjattu 2026-12-25
  (`--tarkista`, `--paikat`). Hyväksytyt löydökset: Vaalan LOPPUUNMYYNTI-laput ikkunassa, räystäästä riippuvat OULUJÄRVEN LAVA ja UITON SAUNA,
  K-RAUTA-pylvään tolpat mainoksen sisällä, MATKAHUOLTO-merkin rengasta leveämpi palkki, ROSIS CLUB markiisin helmassa ja MARILYN-neon tummalla
  pellillä.
- Kaikkien huoneiden kyltit on kuvattu ja korjattu 2026-12-25 (`--kartta=huoneet`). Usein toistuneet viat: teksti levyä leveämpi
  (`S.sovita` korjaa), otsikko rivien päällä (korkeudet lasketaan teksteistä, ks. `Ravintola.liitutaulu`) ja pienennetyn levyn teksti levyn
  pinnassa (`Kyltit.skaalaa` eikä `scale`).
- Kauppa-auton ja kirjastoauton kyltit katsotaan niiden omista testeistä (`--scene=mokkikauppaauto`, `--scene=kirjastoauto`): auto on piilossa,
  kun se ei ole paikalla.
