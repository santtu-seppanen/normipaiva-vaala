# Normipäivä Vaalassa

3D-peli Vaalan Neittävästä: pelaaja asuu Paapelin mökillä. Tee Santun hommia, lämmitä savusauna,
aja mopolla Vaalaan Siitariin, lavatansseihin ja K-Marketille, ja kokeile retkiä taksilla.

## Pelaa

Lataa peli tai kokeile alkua (Paapeli) selaimessa: **<https://normipaiva.koskasoft.com/>**

| | Asennus | Zip |
|---|---|---|
| Windows | [asennusohjelma](https://github.com/santtu-seppanen/normipaiva-vaala/releases/latest/download/Normipaiva-Windows-asennus.exe) | [zip](https://github.com/santtu-seppanen/normipaiva-vaala/releases/latest/download/Normipaiva-Windows.zip) |
| Mac | [dmg](https://github.com/santtu-seppanen/normipaiva-vaala/releases/latest/download/Normipaiva-Mac.dmg) | [zip](https://github.com/santtu-seppanen/normipaiva-vaala/releases/latest/download/Normipaiva-Mac.zip) |
| Linux | [AppImage](https://github.com/santtu-seppanen/normipaiva-vaala/releases/latest/download/Normipaiva-Linux.AppImage) | [zip](https://github.com/santtu-seppanen/normipaiva-vaala/releases/latest/download/Normipaiva-Linux.zip) |

Testaajille: [uusin kehitysversio (Latest)](https://github.com/santtu-seppanen/normipaiva-vaala/releases/tag/latest).

Peliä ei ole allekirjoitettu. Windows: *Lisätietoja → Suorita silti*. Mac: *Järjestelmäasetukset → Tietosuoja ja suojaus → Avaa silti*.
Sivu on GitHub Pagesissa (`.github/workflows/pages.yml`), DNS Cloudflaressa. Lähdekoodista: avaa `project.godot` Godot 4.7:llä tai aja `godot --path .`.

## Lyhyesti

- Paapelin mökki ja Vaala OpenStreetMapista: Santun hommat, savusauna, kalastus, metsästys ja marjastus.
- Mopolla Vaalaan: Siitari, Zabukin pihan kiihdytykset, Oulujärven lava, K-Market Tervaportti, asema ja satama.
- Kymmeniä minipelejä: sahaus, kalastus, kädenveto, karaoke, tikat, pingis, Street Fighter -tappelut…
- Junalla tai linja-autolla Vaalasta 90-luvun Kajaaniin: karttatarkka keskusta, asema, tori, linnan rauniot, Pitkä Taneli
  ja linja-autoasema (Matkahuolto, Mantan Grilli, bussit pihalla) sekä iltaisin pilluralli tuunatuilla autoilla.
- Retket taksilla (Kajaani, Kuhmo, Hanhikivi, Kalajoki ym.), sivutehtävät ja onnelliset loput Normipäiväkirjassa (O).

## Ohjaus lyhyesti

| | |
|---|---|
| W A S D | liiku ja ohjaa |
| E | toiminto (puhu, osta, ovet) |
| F | mopon selkään / pois |
| Shift | juoksu / spurtti |
| T | syö ja juo |
| I / M / O | reppu / kartta / päiväkirja |
| Esc | valikko |

Kaikki näppäimet, minipelit ja kosketusohjaus: [docs/ohjaus.md](docs/ohjaus.md).

## Dokumentaatio

- [Pelin sisältö](docs/pelin-sisalto.md): kaikki paikat, tehtävät ja legendat (juonipaljastuksia!)
- [Päivittäiset tilat](docs/tilat.md): HUD:n tilat, palkinnot, haitat ja toimintojen vaikutukset
- [Ohjaus](docs/ohjaus.md)
- [Kehitys](docs/kehitys.md): Godot-käynnistys, kääntyvyys, testikohtaukset ja karttadata
- [Ääninäyttely](docs/aaninayttely.md): miten välianimaatioiden puhe on tehty
- [Tekijänoikeudet ja lisenssit](docs/tekijanoikeudet.md)

## Kehittäjälle

Godot **4.7** (CI: 4.7.2). Avaa `project.godot` editorissa tai aja `godot --path .`. Skriptit ladataan
`preload`:lla (ei `class_name`), ja `tools/testit/kaantyyko.sh` tarkistaa, että peli kääntyy ilman editoria.
Lisää: [docs/kehitys.md](docs/kehitys.md) ja [CLAUDE.md](CLAUDE.md).

## Tekijänoikeudet

Koodi ja maisema on tehty tätä peliä varten. Kartat © OpenStreetMap-tekijät (ODbL), korkeudet © Maanmittauslaitos
(CC BY 4.0), hahmot Quaternius (CC0), äänet CC0, CC BY ja CC BY-SA ja musiikki CC BY / Public Domain. Täydet tiedot:
[docs/tekijanoikeudet.md](docs/tekijanoikeudet.md).
