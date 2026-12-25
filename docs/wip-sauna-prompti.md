# VÄLIAIKAINEN: ohje saunahuoneiden viimeistelyyn

Tämä tiedosto kuuluu vain haaraan `wip-naisen-sauna`. Poista se ennen PR:ää. Alla oleva teksti annetaan mallille sellaisenaan.

---

Tee Normipäivä-pelin (Godot 4, GDScript) kaksi saunahuonetta samalle graafiselle tasolle kuin pelin muut sisätilat. Kyse on vain
huoneista: pinnoille materiaali, kalusteille oikea muoto, seiniin ikkuna, ovi ja listat. Työ on aloitettu haarassa `wip-naisen-sauna`.

## Säännöt

- Muuta vain huonetta. Älä koske hahmoihin, vaatteisiin, asentoihin, animaatioihin, pyyhkeisiin, höyryyn, kameraan, pelin vakioihin,
  esteisiin tai repliikkeihin. Huoneen muutos ei saa muuttaa sitä, mitä hahmoista näkyy.
- Tarkista työ kuvista, joissa ei ole hahmoja (`saunahuone_kuvat.tscn`, alla).
- Ei `class_name`-luokkia: `const X := preload("res://scripts/x.gd")`. Sisennys sarkaimilla, kommentit ja dokumentit suomeksi.
- Käytä kirjastoja: `scripts/saunahuone.gd` (saunan osat), `sisustus.gd` (S), `kalusteet.gd` (K), `muoto.gd` ja `build.gd` (B).
  Kalusteen juuri on lattiassa ja etupuoli on +Z. Seinäesineen takapinta on z = 0. `S.aseta(huone, kaluste, paikka, etu)` sijoittaa sen.
- Godot muuttaa itsestään kymmeniä `.import`-tiedostoja. Palauta ne (`git checkout -- $(git diff --name-only -- '*.import')`) äläkä käytä
  `git add -A`, vaan lisää tiedostot nimeltä. Uusien skriptien ja varjostimien `.uid`-tiedostot kuuluvat mukaan.
- Commit-viestit suomeksi ja ilman tekoälyn allekirjoituksia.
- Sano rehellisesti, mikä jäi huonoksi. Jokainen avoin vika riviksi `docs/avoimet-viat.md`:hen (tarkista vapaa V-numero uusimmasta mainista).

## Osa 1: naisen sauna (aloitettu)

Tiedosto `scripts/loyly_game.gd`: `_build`, `_build_huone`, `_build_kiuas`, `_bench`, `_lautapinta`. Huone on 90-luvun kerrostalon
sähkösauna: x 0…2,8, korkeus 2,25, z 0…2,4 (metriä). Lauteet ovat takaseinällä z = 0, kiuas kohdassa (0,42, 0, 1,55), ovi oikealla
seinällä x = 2,8.

Valmiina koodissa: kuusipaneeli ja laattalattia omalla varjostimella (`shaders/sauna_pinta.gdshader`), lattiakaivo, ikkuna, ovi, listat,
lauteiden puupinta, selkänoja, sähkökiuas kivineen ja suojakaiteineen, kiulu, mittarit, tiimalasi, valaisin, venttiili ja selkäharja.

Tee tässä järjestyksessä:

1. Aja huoneen testi ja katso kaikki yhdeksän kuvaa suurennettuina. Vertaa niitä mainin versioon (vaihe "Testit", kohta 5).
   Korjaa, mikä näyttää väärältä: leijuvat osat, raot, välkkyvät pinnat, liian tumma tai puhki palanut kohta.
2. Tee oikeaan seinään oikea oviaukko. Pakenevat hahmot kävelevät ulos suoraa linjaa z = 1,17 (`_pako_reitti`: `BENCH_D + 0.55`), mutta
   seinä on umpinainen, ja oven karmi on kohdassa z 1,02…1,08. Testi antaa siksi pakovaiheessa 4 läpimenoa (jalat seinään ja karmiin). Mainin
   vanhassa huoneessa sama vika on lievempi (1 läpimeno, 1,3 cm).
   - Aukko: `Saunahuone.seina(h, a, b, seina, [[z0, z1, 0.0, 1.95]])`. Hahmo tarvitsee tilaa noin 0,3 m linjan molemmin puolin, joten
     aukon pitää kattaa vähintään z 0,87…1,47. Lähtökohta: aukko z 0,86…1,58 eli `OVI_Z := 1.22`.
   - Alalaude ulottuu kohtaan z 1,04 ja x 2,76, joten sen pää jää aukon reunan eteen. Upota siksi karmi seinän paksuuteen (x yli 2,8).
     Nyt `Saunahuone.lasiovi` työntyy 4,5 cm huoneeseen ja osuisi lauteeseen.
   - Ovilehti auki ulospäin pois reitiltä. Aukon taakse tumma tai laatoitettu pesuhuoneen seinä ja lattia, jotta aukosta ei näy tyhjää.
   Älä muuta `_pako_reitti`-funktiota. Tavoite: `LAPIMENOT sauna pako: 0`.
3. Testi mittaa paon vain yhdestä hetkestä (30 ruutua lähdön jälkeen). Lisää testiin mittaus myös silloin, kun hahmo on oven kohdalla.
   Katso ovi kuvasta `huone_2`.

## Osa 2: mökin pesuhuone ja sauna (aloittamatta)

Tiedosto `scripts/mokki_interior.gd`, funktio `_build_bath_sauna`. Mökin muut huoneet ovat valmiit (`scripts/mokkikoti.gd`): älä muuta niitä.

- Säilytä kaikki törmäykset (`_col`, `_solid`), `SPOTS`, `SAUNA`, `WASH`, `SAUNA_DOOR`, `wc_node` metatietoineen, solmujen nimet
  (`Suihkulasi`, `Pyyhenaulakko`) ja lauteiden mitat: välianimaatio lukee ne funktiosta `sauna_layout`.
- Sauna: seinät `Saunahuone.paneeli`, lauteet rimoista (`Saunahuone.lautapuu`), kivet `Saunahuone.kivikeko`, kiulu `Saunahuone.kiulu`,
  mittarit ja valaisin. Kiuas on puukiuas savupiippuineen (0,6 x 0,75 x 0,55, keskikohta 1,4, 0, -1,0), ei sähkökiuas.
  Kattoa ei ole, koska kamera katsoo ylhäältä.
- Pesuhuone: suihkun hana, letku ja käsisuihku oikean muotoisina, lattiakaivo (`Saunahuone.lattiakaivo`), listat ja penkin muoto.

## Testit

Aseta `GODOT` osoittamaan Godotiin, jos se ei ole polussa. Uusien tiedostojen jälkeen aja kerran `godot --headless --path . --import`.

1. `tools/testit/aja.sh kaantyy`: tulos `OK: peli kääntyy ja käynnistyy ilman luokkalistaa.`
2. `tools/testit/aja.sh tscn tools/testit/saunahuone_kuvat.tscn`: kuvat `huone_0`…`huone_8` ilman hahmoja sekä LAPIMENOT-rivit.
   Tavoite `aja: OK` ja 0 läpimenoa kaikissa kolmessa vaiheessa.
3. `tools/testit/aja.sh tscn tools/testit/loyly_kuvat.tscn`: pelin oma testi, tuloksen pitää olla `aja: OK`.
4. Osa 2: `tools/testit/aja.sh tscn tools/testit/mokki_sisa_kuvat.tscn --lapi` (rivit SAAVUTETTAVUUS ja LAPIMENOT, molemmissa 0 vikaa)
   ja `tools/testit/aja.sh scene mokkisisalla` (0 skriptivirhettä).
5. Ennen-kuvat: `git worktree add ../normi-ennen origin/main`, kopioi sinne `tools/testit/saunahuone_kuvat.gd` ja `.tscn`, aja `--import` ja
   sama testi. Poista lopuksi: `git worktree remove --force ../normi-ennen`.

## Lopuksi

1. `docs/sisatilat.md`: poista rivi "Naisen sauna" listasta "Tekemättömät huoneet", lisää sauna valmiiden taulukkoon ja
   `scripts/saunahuone.gd` kirjastojen taulukkoon. Mökin rivistä pois "(pesuhuone ja sauna rajattu pois)", jos osa 2 on tehty.
2. `docs/avoimet-viat.md`: poista rivi V-685.
3. Poista `docs/wip-sauna-prompti.md`.
4. Yhdistä uusin main, aja testit uudelleen ja näytä ennen- ja jälkeen-kuvat käyttäjälle ennen PR:ää.
