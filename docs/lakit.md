# Päähineet (`scripts/lakit.gd`)

Virkalakit, pipot, karvalakit ja muut hatut ovat kaarevia verkkoja (`docs/muoto.md`), jotka mitoitetaan hahmon päähän: `_sovita`
ottaa pään ympärysmitan (`Looks.head_band`), laskee kallistuksen ja painaa tukan reunan sisään (`Looks.tuck_hair`). Verkko
lasketaan kerran lajia ja pään kokoa kohden.

| Funktio | Päähine | Missä |
|---|---|---|
| `koppalakki(c, "poliisi")` | poliisin koppalakki: hopeinen seppele ja punainen leijonakilpi, punos, kiiltävä lippa | moporatsia, Roivainen, patsastemppu |
| `koppalakki(c, "nimismies" / "soittokunta" / "kapteeni")` | samat osat eri väreissä: kultapunos, sotilassoittokunnan harmaa ja kokardi, laivan valkoinen ja ankkuri | nimismies, soittokunta, Pitkä Taneli |
| `koppalakki(c, "laskumies")` | matala pullea kipparin lakki ilman merkkiä (`pehmea`) | Laskumies-patsas |
| `suikka(c, "metalli")` | vanha poliisin suikka: pitkittäinen painauma, vaaleansininen tere S-mutkalla edessä, leukahihna ja nappi, metallimerkki | moporatsian tarkastava konstaapeli |
| `suikka(c, "kangas")` | uudempi suikka ilman hihnaa: kangasmerkki, jossa sinivalkoinen kokardi, seppele ja leijonakilpi | getaway-partio |
| `karvalakki(c, turkis, kangas, merkki)` | läpät nostettuina ja nyörillä sidottuina; merkki "poliisi" lisää seppeleen | penkkarit |
| `pipo(c, väri, valinnat)` | neulottu resori ja tupsu, valintana raita, käänteen väri tai ilman tupsua | Janttu, penkkarit, spraykohtauksen Jani |
| `kokinhattu`, `kaksikolkka`, `kypara`, `kenttalakki` | kokki, tsaari, varusmiehet | pitsa, keisarin kyyti, varuskunta |
| `olkihattu`, `huopahattu` | lierihattu punotuista oljista ja mummon huopahattu (`Looks.add_glam`, `Looks.add_felt_hat`) | Sinikka, mummot, sulku, Karolineburg, teatteri |
| `latsa` | Jonin tweed-lätsä: kahdeksan kiilaa, laki valuu lyhyen lipan päälle | laavun Joni ([porukan-varusteet.md](porukan-varusteet.md)) |
| `erahattu` | Esan kulunut huopahattu: nahkapunos, metson sulka ja perho | laavun Esa |

- **Kallistus:** pään luu on noin yhdeksän astetta etukenossa, joten suora hattu tarvitsee `_sovita`:n kallistukseksi 9. Lipallinen
  lakki istuu hieman eteen (5).
- **Tukka:** reunan alla tukka kapenee kohti päätä ja levenee vasta reunan alapuolella, joten pitkäkään tukka ei tule reunan läpi.
  Hattu puetaan permanentin jälkeen (`Looks.add_perm` merkitsee hahmon metaan "permis", jolloin huopahattu istuu kiharoiden päällä).
- **Kustannus:** noin 5 ms hahmoa kohti, kun verkko on jo laskettu (soittokunta, sotilaat). `_tuck_hair` ohittaa vaatteet, jotka eivät yllä leukaan.
- **Testi:** `tools/testit/aja.sh tscn tools/testit/lakit_kuvat.tscn [--laji=suikka]` kuvaa jokaisen päähineen neljässä päässä (lyhyt tukka,
  jakaus, pitkä tukka, kalju) edestä, sivulta, takaa ja ylhäältä ja tarkistaa, ettei pää tai tukka tule kuvun läpi. `--laji=` rajaa nimen
  alun mukaan; lajit voi ajaa rinnakkain.

Poliisin suikat on tehty käyttäjän kahdesta valokuvasta (2026-12-22), muiden esikuvat ovat `docs/tekijanoikeudet.md`:ssä.
