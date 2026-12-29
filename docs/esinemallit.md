# Esinemallit

Pelin käsiesineet, laitteet ja torien tavarat, jotka tehtiin uusiksi joulukuussa 2026 (V-929–V-944, V-947). Aiemmin ne olivat
muutamasta laatikosta ja lieriöstä koottuja. Jokaisella on oikea esikuva; lähteet ovat tiedostossa [tekijanoikeudet.md](tekijanoikeudet.md).

## Mistä mikin löytyy

| Tiedosto | Mallit | Missä pelissä |
|---|---|---|
| `omat_tyokalut.gd` | rinnakkaispiippuinen taittohaulikko ja patruunat, vasara, jakoavain, sorkkarauta, pensseli, käsiharja | metsästys, laituri, rännin putsaus, tynnyri |
| `pikkuesineet.gd` | kahvimuki, pahvimuki, koho, lusikkauistimet, spraypurkki, kalalaatikko, tervaspuu, turve, matkapuhelin, ruusu, haarukka, lettupala, lettu kolmanneksina, kermanokare, lautanen, hillopurkki | pihatyöt, rantaonki, spraymaalarit, muikku, tervahauta, välianimaatiot, teatteri, lettukisa |
| `soittimet.gd` | trumpetti, pasuuna, baritoni, tuuba, klarinetti, saksofoni, haitari, soittokunnan rummut ja lautanen | humppabändi, sotilassoittokunta |
| `tervahauta_valineet.gd` | lapio, soihtu, tervatynnyri, kouru, palanut kasa | tervahauta |
| `mankka.gd` | kaksoiskasettimankka ja treenivahvistin | tuparit, Kalan koju, Kalajoki |
| `pihaesineet.gd` | postilaatikko, varuskunnan puomi, juhannuskokko, koivupölkky, kanto, kivi | omakotitalo, varuskunta, Vaala, Neittävä, tynnyrikohtaus |
| `torin_tavarat.gd` | marjat, herneet, perunat, kalat, vihannekset, leivät, käsityöt, kukat, vaaterekki, raitakatos, myyntipöytä, penkki | Kajaanin ja Vaalan tori |
| `torikioski.gd` | kahvikoju ja grilli; kojut ovat onttoja, ja myyjä seisoo luukun takana. Laudat ovat kiinni toisissaan (avoin rako näkyy kaukaa katkoviivana) | Kajaanin tori |
| `satokoneet.gd` | leikkuupuimuri ja pyöröpaalain | Kaisuan tila |

Muodot tehdään `muoto.gd`:n välineillä (sorvi, putki, loft, levy, hila), ja jokaisesta esineestä tulee yksi verkko, joka tehdään kerran
ja jaetaan (`pikkuesineet.gd _osa`). Torin irtotavara (marjat, perunat, kukat) piirretään jaettuna MultiMeshinä 30 metriin asti.

## Yksityiskohtia

- **Haulikko** taittuu ladattaessa: hylsyt nousevat piipuista ja uudet patruunat työnnetään sisään. Kädet ovat pelaajan omat (`oma_kadet.gd`).
- **Kiikari** (`lintu_game.gd`): omat kädet pitävät porrokiikaria, ja sormet on sovitettu putkien pintaan.
- **Puimurin kela** on ohjattu: piikit osoittavat aina alas, vaikka kela pyörii (`kaisua_ajoneuvo.gd`, `bats`).
- **Puimurin ja paalaimen rakennus** on jaettu eriin (`satokoneet.gd esivaiheet`, enintään noin 40 ms kerrallaan), koska tila rakennetaan
  päävalikon takana ruutu kerrallaan (`kaisua.gd build_vaiheittain`). Verkot vievät kerran noin 180 ms enemmän kuin vanhat.
- **Kivi** (`pihaesineet.gd luonnonkivi`): jään pyöristämä lohkare, jossa on graniitin rakeet, jäkälä ja päällä sammal (`luonnonkivi.gdshader`).
  Sama kivi on tynnyrimäessä ja keisarin kyydin tiellä.
- **Vaalan tori** käyttää samoja tavaroita kuin Kajaanin tori.

- **Kuski** istuu puimurissa ja traktorissa mitattuna: pakara painuu 1–2 cm pehmusteeseen, kengänpohjat ovat lattiassa ja sormet
  ratin kehän ympärillä (`kaisua_ajoneuvo.gd kuski`, `ote.gd tartu`).

## Kuvat ja testit

Kaikki mallit yksinään kuvaa `mallikuvat` (ks. [kehitys.md](kehitys.md)). Uusi malli lisätään sen luetteloon samalla, kun se tehdään.
Kun ajettava kone muuttuu, aja myös `kuskit_kuvat`: se mittaa lantion, jalkapohjat ja kädet oikeisiin pintoihin, tarkistaa läpimenot ja
kuvaa kuskin joka suunnasta.
