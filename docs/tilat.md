# Päivittäiset tilat


Joka aamu arvotaan kolme tilaa kymmenestä, ja ne näkyvät HUD:n oikeassa yläkulmassa palkkeina (-1…+1, nolla
keskellä: punainen vasemmalle, vihreä oikealle). Kaikissa tiloissa **suurempi on parempi**: stressi, nälkä,
väsymys ja kipu alkavat -1:stä, ja niitä yritetään nostaa; muut alkavat 0:sta. Humalatila (0…1) säilyy yön yli
ja laskee yössä 0,2. Muut nollautuvat joka aamu.

Jokaisella tilalla on oma palkinto ja haitta, jotka ovat päällä heti, kun palkki ylittää rajan (**+0,5** tai
**−0,5**; humalatila 0,3–0,6 tai yli 0,8), ja lakkaavat, kun arvo palaa rajojen väliin. Vain päivän kolme tilaa
vaikuttavat; poikkeuksena humalan ohjaushaitta, joka on aina päällä kuten mopolla. Eilinen päivä ei vaikuta tähän päivään, paitsi humala: jos illalla humala on yli 0,8, tulee
**krapula-aamu** (vireys ja keskittyminen alkavat −0,3:sta). Aamun viesti kertoo tämän päivän tilat.

**Ensimmäinen ilta ja heippapäivä.** Uusi peli alkaa klo 19 (`main.gd ALKU_KELLO`), joten päivän 1 tilat elävät vain
illan; ensimmäinen yö (kerrossänky tai sammuminen mökillä) aloittaa päivän 2 normaalisti klo 8. Ensimmäisenä
hommapäivänä (heippalappu) Santtu on Vaalassa klo 12 asti: Santun hermot eivät kiristy sinä aikana mistään (hermotauko,
`main.gd _hommat_tick` ja `santun_hommat.gd add_hermo`: myös tulva, astiat ja läikkyminen), eikä nukkuminen hommat
kesken kiristä niitä tai anna arvostelua. Hermot alkavat, kun Santtu palaa klo 12.

| Tila | Palkinto (≥ +0,5) | Haitta (≤ −0,5) |
|---|---|---|
| Stressi | mummot suuttuvat hitaammin | (ei vaikutusta) |
| Nälkä | kävely, juoksu ja ajo +10 % | kävely, juoksu ja ajo −10 % |
| Väsymys | juoksu ja spurtti kuluttavat kuntoa 30 % hitaammin | kunto palautuu puolet hitaammin |
| Kipu | tappelussa 120 hp (tilanne ennen tappelun iskuja) | juoksu −15 %, hyppy matalampi |
| Stamina | juoksu rajumpi | juoksu ja spurtti eivät toimi |
| Vireys | tutka näkee kauemmas (320 → 450 m) | usva tihenee, näkyvyys puolittuu |
| Moraali | K-Marketin kassa −10 % | K-Marketin kassa +10 % |
| Keskittyminen | (ei vaikutusta) | (ei vaikutusta) |
| Kokemus | minipeleissä vakaampi käsi (humalan huojunta −0,15) | minipeleissä huojuntaa +0,15 |
| Humala | 0,3–0,6: tappelussa iskut +20 % | yli 0,8: mopon ja kävelyn ohjaus heittelee |

**Kova humala ja sammuminen (2026-12-08).** Palkki on täynnä 1,0:ssa, mutta juominen jatkaa ylihumalaan (`DayStats.yli`,
tallennus `ylihumala`; selviäminen vähentää ensin sitä). Kalja on +0,12 (palkki täyttyy noin 9. kaljalla), joten:

- **Kävely** (`on_foot.gd`): yli 0,8 horjahduksia sivulle, ohjaus laahaa ja kääntyy hetkittäin peilikuvaksi; yli 0,95
  hölkkä tai rinne kaataa 5–15 hölkkäsekunnin välein (pelaaja makaa 2,6 s). Juoksun huippu humalassa 3,6 m/s. Huojunta (`drunk_wobble.gd`)
  alkaa 0,5:stä ja on täysi 0,9:ssä.
- **Mopo** (`mopo.gd _drunk_inputs`): yli 0,6 kaasu laahaa, jarru tarttuu vasta painettuna pitäen ja silmät räpsähtävät
  kiinni (ohjaus jäätyy hetkeksi, ruutu pimenee); yli 0,8 kaatuu herkemmin. Veneessä (`muskelivene.gd`)
  ohjaus vaeltaa ja yli 0,3 nykii, täyteen humalaan asti pahenevasti (testi `tools/testit/vene_humala.tscn`).
- **Näkö** (`humala_fx.gd`): yli 0,5 kahtena näkeminen, ylihumalassa tunneli ja sykkivä reuna.
- **Varoitus** ylihumalassa 0,3 (noin 11. kalja): "Maailma pyörii ja reunat pimenee...", heti muiden
  viestien ohi. **Sammuminen** 0,6:ssa (noin 14. kalja) mihin aikaan tahansa
  (ulkona ja sisätiloissa), ei kohtauksissa eikä minipeleissä: ruutu pimenee 2,5 s ja päivä vaihtuu kuten nukkuessa; muualla kuin kotona tai
  mökillä taskusta katoaa 2–15 mk. Mökin pihalla herätään samasta kohdasta, laiturilta ja vedestä kuistille. Testi `scene kanni`.

Toimintojen vaikutukset tiloihin:

| Toiminto | Vaikutus |
|---|---|
| Aika ulkona, myös Kajaanin kaduilla jalan ja mopolla | nälkä −, kipu + (hellittää), humala − |
| Liikkuminen | nälkä − (enemmän kuin paikallaan) |
| Sprintti (juoksu) | väsymys −, stamina − |
| Tauko (paikallaan yli 3 s) | väsymys +, stamina + |
| Paikallaan yli 10 s | kokemus − |
| Oma kirppispöytä: kauppoja tehty | moraali + (vähän) |
| Oma kirppispöytä: kaljakauppa tiskin alta jäi kiinni | stressi −−, moraali − |
| Nuotio laavulla, tuli kodassa | stressi ++, vireys + |
| Luonnossa paikallaan (metsä, niitty, räme) | vireys + |
| Selvin päin / humala yli 0,5 | vireys + / vireys − |
| Nälkä tai väsymys alle −0,5 | vireys − |
| Nälkä ja väsymys molemmat päivän tiloissa ja alle −0,5 | stamina − |
| Stressi alle −0,5 | keskittyminen − |
| Humala yli 0,7 | kokemus + |
| Jahti (poliisi) | stressi − |
| Kalja (leikkurin korjaus, Raahe 3, mökkibileet) | humala +, kipu +, stamina +, nälkä +, moraali −, keskittyminen − |
| Syöminen (paistettu makkara, kettukarkki) | nälkä +, stamina + |
| Kalja T:llä (yksi kannossa olevista) | kuten kalja yllä |
| Syöminen T:llä: korvapuusti / lihapiirakka | nälkä +0,25 ja stressi + / nälkä +0,4 (ja stamina puolet nälän muutoksesta) |
| Syöminen T:llä: suklaa / marjat (1 l) | nälkä +0,2, stressi +, moraali + / nälkä +0,15, vireys + |
| Syöminen T:llä: kantarellit voissa / herkkutatit pannulla (paistettu litra) | nälkä +0,35, stressi +, moraali + / nälkä +0,4, stressi +, moraali + |
| Syöminen T:llä: sappitatti pannullisessa | stressi −, moraali − (ei ravintoa, loput pannulliset roskiin) |
| Sienten paisto kesäkeittiössä | stressi +, kello +15 min |
| Marjojen perkaus Vaalan marjanostajan pöydällä | stressi +, kello +10 min |
| Toripäivä omalla marjapöydällä (Kajaani) | stamina −, moraali + (jos myi), kello +20 min ja 8 min ostajaa kohti |
| Syöminen T:llä: savukala / savuriista / karrella | nälkä +0,5, stressi +, moraali + / nälkä +0,6, stressi +, moraali + / nälkä +0,25 |
| Syöminen Gasthausissa (kalakeitto / kukkoleipä / talkkuna / rieska) | nälkä täyteen, stamina puolet nälän muutoksesta, stressi + ja moraali + (kevyempi talkkunalla ja rieskalla) |
| Tappelu | stressi −, kipu −−, stamina −, moraali −, nälkä − |
| Koiran purema / kettukarkin osuma | kipu −− / kipu − |
| Haavan hoito (Santtu) | kipu ++ |
| Sivutehtävä (Santun hommat) | moraali +, stressi +, keskittyminen ++ |
| Jalkapallo pojille | moraali +0,1…0,5, kokemus +0,4…0,6 ensimmäisellä kerralla, muuten +0,1…0,3 |
| Kalja pojille / pojan kivi osuu | moraali − / kipu − |
| Kodan tarina | stressi + |
| Nuotion tai kodan tulen sytytys | stressi + |
| Kirjastoauton lainan lukeminen (kerran päivässä) / Santun varaus jäi autoon | stressi +, moraali +, kello +30 min / stressi − |
| Valentin Vaalan elokuva / rönttösten leivonta / muskeliveneajelu / muikkusaalis verkot ehjinä | stressi + |
| Urheilutalon limsa / tanssi Marilynissa / Kajaanin baarissa olo | stressi + / stressi +, moraali + / stressi + (hitaasti, kuten Siitarissa) |
| Maken kuristus Titty Twisterissä: tanssijan ensimmäinen pelastus | stressi +, moraali + |
| Titty Twisterin kabinetti: jää hetkeksi / kiitä ja lähde | stressi +0,15, kello +60 min / stressi +0,05, kello +30 min (mielihyvä +8 jäädessä) |
| Siitarin pitsahaaste jäi kesken | stressi − |
| Lintujen katselu tornista (kerran päivässä) | vireys +, stressi + |
| Sahaus ja halkominen (per pölkky) | stamina −, väsymys −, stressi + |
| Marjojen tai sienten poiminta | väsymys −, stamina −, vireys +, kello +7–20 min; ilman hyttysmyrkkyä stressi − (suolla kaksinkertainen) |
| Nurmikon leikkuu (leikatessa) | väsymys −, nälkä − |
| Mummot suuttuvat | moraali − |
| Tappelun voitto | moraali +, kokemus + (tappelun miinusten päälle) |
| Kädenvääntö Raahessa: voitto / häviö | moraali + / moraali − |
| Marjojen tai sienten myynti | moraali + |
| Sappitatteja myytävissä tateissa (Toivo, Eila, torin asiakas huomaa) | moraali − |
| Mökki: savusauna / palju (kerran päivässä) | stressi ++, väsymys ++, kipu +, vireys + / stressi ++, kipu +, stamina + |
| Mökki: kala laiturilta / tikan täysosuma (kerran päivässä) | moraali +, stressi + / moraali +, keskittyminen + |
| Mökki: kuistin ilta Santun kanssa (ensimmäinen oma ruoka klo 18–04, kerran, #161) | moraali + (vähän) |
| Mökki: metsästys saaliin kanssa / hirvi ammuttu | moraali + (0,05 per saalis), stressi + / moraali −−, stressi −− |
| Mökki: savustus valmis | stressi + |
| Mökki: pihapingis | stamina −, nälkä −; kerran päivässä voitto: moraali +, keskittyminen +, stressi + / häviö: stressi +, moraali −; Esc kesken: ei muutoksia |
| Mökin piha (paikallaan) | kuten nuotio: stressi ++, vireys + |
| Lava: leiman kopiointi teinin kädestä (räkäleima): onnistuu / teini huomaa | stressi − / stressi −, moraali −, maine −1 |
| Mökki: kiukaan tai paljun kamiinan sytytys (kerran päivässä kumpikin) | stressi + |
| Mökki: Santun homma tehty / kaikki hommat tehty | moraali +, stressi + / moraali ++, stressi + |
| Mökki: peukaloon vasaralla / ampiaisen pisto / tikkailta putoaminen | kipu − / kipu − / kipu −−, stressi − |
| Mökki: sanko läikkyi / häkää savusaunassa | stressi −, moraali − / kipu −, vireys −, stressi − |
| Mökki: Santun häätö | moraali −−, stressi −− |
| Mökin sisällä olo | stressi +, vireys + (hitaasti), nälkä − |
| Mökin sisällä (kerran päivässä): suodatinkahvi / takka / TV | vireys ++, stressi + / stressi + / stressi +, kokemus − |
| Mökin sisällä (kerran päivässä): suihku (minipeli) / sisäsauna | vireys + pestyjen kohtien mukaan, stressi +; kuuma vesi kipu +, pallit pesemättä moraali − / stressi ++, väsymys ++, kipu + |
| Nukkuminen mökillä | väsymys +++ (ennen päivän tulosta), aamulla stressi − (Santtu on mökillä) |
| Iltakahvit Santulle (ensimmäinen ilta) | moraali + (kuten kahvihomma) |
| Pekan kyyti mökille (ensimmäinen kerta) | kokemus + |
| Poliisilta pakoon | stressi + |
| Kolmiomittaus: väärä ovi | moraali − (vähän) |
| Kolmiomittaus: onnellinen loppu (Rasvanappi naisen luona ja aamukahvit) | moraali +, stressi +, vireys +, kokemus + (ensikerrat) |
| Kertausharjoitus: ammunta läpi / rike, sulkeiset läpi / uusinta | moraali +, kokemus + (ensikerta) / moraali − |
| WASTED | moraali −−, stressi −− |
| Mantan Grilli (linja-autoasema): makkaraperunat, lihapiirakka, hampurilainen, ranskalaiset, höyrynakit | nälkä + (0,25–0,6), moraali + ja stressi + (vähän) |
| Linja-autoaseman kioski: kahvi / kahvi ja munkki / Iltalehti | vireys (kahvi siirtää iltaa) / nälkä + (vähän) / moraali + (vähän) |
| Ensimmäinen kerta (sahaus, halkominen, pontikka, Raahe, tappelut, myynti `hs_ensimyynti`, junamatka `juna`, bussimatka `bussi`, bussilippu `bussilippu`, linja-autoasema `linja_autoasema`, Kajaani `kajaani`, linnan rauniot `kajaanin_linna`…) | kokemus + |

**Kehittäjille:** kun peliin tulee uusi toiminto, määritä sille vaikutukset tiloihin (`tilat.add(...)`, `_drink()`,
`_eat()`, `_task_done()`, `_task_failed()`, `tilat.first(...)` main.gd:ssä) ja lisää ne tähän taulukkoon. Kirjaa vain
vaikutukset, jotka poikkeavat nollasta. Jos arvoja ei ole annettu, päättele ne toiminnon luonteesta.

