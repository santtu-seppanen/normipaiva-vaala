# Ääninäyttely: miten välianimaatioiden puhe on tehty

Välianimaatioiden repliikit on tehty puhekoneella, ei oikeilla näyttelijöillä. Tässä on koko tekotapa, jotta uusia
repliikkejä voi tehdä samoilla äänillä. Muut puheet (kadun kuplat, keskustelut) on tehty vanhemmalla puhemallilla:
`docs/kehitys.md` (Puheäänet). Ääniefektit: `docs/aanet.md`.

## Lyhyesti

1. Jokaiselle hahmolle on tehty **malliääni** sanallisesta kuvauksesta (esim. "suomalainen metsämies, matala rauhallinen
   ääni"). Kukaan oikea ihminen ei ole mallina.
2. Jokaisesta repliikistä tehdään 3–5 **ottoa** hahmon malliäänellä. Repliikin **ohje** kertoo puhetavan: huutaa, nauraa,
   kuiskaa, puhuu puhelimeen.
3. Suomen **puheentunnistus** kuuntelee otot ja valitsee selvimmän.
4. Valittu otto leikataan, sen voimakkuus tasataan ja se tallennetaan peliin mp3-tiedostona.
5. Kohtaukset **kuvataan videoksi**, ja videosta mitataan, kuuluuko repliikki ja osuuko se oikeaan kohtaan.
6. **Ihminen kuuntelee ja hyväksyy** äänet ennen mainiin vientiä. Kone mittaa vain selvyyden, ei näyttelemistä.

## Ohjelmat ja mallit

| Mikä | Mihin | Lisenssi |
|---|---|---|
| [VoxCPM2](https://huggingface.co/openbmb/VoxCPM2) (OpenBMB, noin 5 Gt) | puhe | Apache 2.0 |
| [wav2vec2-large-xlsr-53-finnish](https://huggingface.co/jonatasgrosman/wav2vec2-large-xlsr-53-finnish) (1,3 Gt) | puheentunnistus: ottojen valinta | Apache 2.0 |
| ffmpeg | leikkaus, voimakkuus, mp3 | ei mukana pelissä |

Mallit eivät ole repossa eivätkä pelissä, vain valmiit äänet. Käytetyt versiot: Python 3.13, `voxcpm` 2.0.3, `torch` 2.11
(2.16 on paketille liian uusi). Asennus:

```bash
python3.13 -m venv ~/voxcpm && ~/voxcpm/bin/pip install voxcpm "torch==2.11.*" "torchaudio==2.11.*" soundfile librosa scipy
```

Mallit latautuvat ensimmäisellä ajolla Hugging Facesta. Jos ne ovat jo levyllä: `VOXCPM_MALLI=<kansio> ASR_MALLI=<kansio>`.

M1 Pro -Macilla yksi otto vie noin 20 sekuntia ja puhemalli noin 10 Gt muistia. Aja vain yhtä puhemallia kerrallaan: kaksi
täytti 32 Gt:n koneen muistin.

## Tiedostot

| Tiedosto | Sisältö |
|---|---|
| `tools/aanet/nayttele.py` | työkalu: `roolit`, `tee`, `vie`, `puuttuu` |
| `tools/aanet/roolit.json` | hahmojen äänet: kuvaus englanniksi, mallilause ja siemen |
| `tools/aanet/nayttelijat/<ryhmä>.flac` | hahmon valittu malliääni |
| `tools/aanet/repliikit/<kohtaus>.json` | repliikit ja puhetavan ohjeet |
| `tools/aanet/kuuluvuus.py` | mittaa pelin videosta, missä kohdassa repliikit kuuluvat |
| `assets/aanet/<ryhmä>/<tiiviste>.mp3` | pelin äänet; tiiviste = repliikin tekstin SHA-1:n 12 ensimmäistä merkkiä |
| `assets/aanet/hakemisto.json` | mikä tiiviste on mikä repliikki |

`<ryhmä>` on hahmon nimi pienillä kirjaimilla ilman ääkkösiä: "Kaisuan isäntä" on `kaisuan_isanta` (`audio.gd aaniryhma`).

## Uusi repliikki

Komennoissa `P=~/voxcpm/bin/python` ja `OTOT` on jokin kansio repon ulkopuolella.

1. **Lisää rivi listaan** `tools/aanet/repliikit/<kohtaus>.json`:

   ```json
   {"kuka": "santtu", "teksti": "Junan alle! JUNAN!", "puhe": "Junan alle! Junan!",
    "ohje": "speaking loudly on the telephone, shocked, shouting the last word"}
   ```

   - `teksti` on täsmälleen pelin repliikki ilman "Nimi: " -alkua. Tiedoston nimi lasketaan siitä, joten kun pelin teksti
     muuttuu, muuta myös lista ja tee ääni uudelleen.
   - `ohje` on englanniksi: tunne, voimakkuus ja tilanne. Kirjoita, miten sanotaan, älä mitä sanotaan.
   - `puhe` tarvitaan vain, kun mallille annetaan eri teksti: isot kirjaimet, alun kolme pistettä, numerot ja lyhenteet.
   - `otto` pakottaa tietyn oton, jos ihminen valitsi toisen kuin kone.
2. **Tee otot:** `$P tools/aanet/nayttele.py tee OTOT <kohtaus>`. Valmiit otot ohitetaan, joten ajon voi keskeyttää ja jatkaa.
   Lokissa on jokaisen oton virhe ja se, mitä puheentunnistus kuuli.
3. **Lisää ottoja epäselville:** `OTOT=12 RIITTAA=0.12 $P tools/aanet/nayttele.py tee OTOT <kohtaus>` tekee uusia vain
   riveille, joiden paras otto on yhä yli 12 % pielessä.
4. **Vie peliin:** `$P tools/aanet/nayttele.py vie OTOT <kohtaus>` ja sitten `godot --headless --import`. Lisää gitiin myös
   uudet `.mp3.import`-tiedostot.
5. **Tarkista:** `$P tools/aanet/nayttele.py puuttuu` listaa rivit, joilta ääni puuttuu.
6. **Kokeile pelissä ja kuuntele** (alla), ja vie mainiin vasta, kun ihminen on hyväksynyt äänet.

## Uusi hahmo

1. Lisää hahmo `tools/aanet/roolit.json`:iin: `kuvaus` (ikä, äänen korkeus ja sävy, luonne), `naytelause` ja `siemen`.
2. `$P tools/aanet/nayttele.py roolit OTOT <ryhmä>` tekee 3–4 ehdokasta kansioon `OTOT/roolit/`.
3. Valitse ehdokas ja tallenna se. Suodatin poistaa taustakohinan, joka muuten kopioituisi jokaiseen repliikkiin:

   ```bash
   ffmpeg -i OTOT/roolit/<ryhmä>_<otto>.wav -af "highpass=f=60,afftdn=nr=24:nf=-38:tn=1" -ac 1 -ar 48000 -sample_fmt s16 tools/aanet/nayttelijat/<ryhmä>.flac
   ```
4. Lisää valitun oton numero `siemen`-lukuun, jotta tiedoista näkee, mikä otto on käytössä.

Malliääni ratkaisee paljon: jokainen repliikki perii sen korkeuden, rytmin ja kohinan. Siksi mallilauseen pitää olla
rauhallista puhetta, ja huudot ja naurut tulevat repliikin ohjeesta.

## Mitä kone tekee otolle

- **Valinta:** pienin merkkivirhe (puheentunnistuksen teksti verrattuna repliikkiin) ja pieni sakko, jos kesto on kaukana
  luonnollisesta (`pisteet`).
- **Leikkaus:** hiljaisuus pois alusta ja lopusta, reunoihin 15 ms häivytys (`rajaa`).
- **Voimakkuus:** −21 LUFS kuten muillakin puheilla ja huiput pehmeästi alle −1,2 dB (`vie_mp3`).
- **Tallennus:** mono, 44,1 kHz, 96 kbit/s mp3.

## Miten puhe soi pelissä

- **Kuka puhuu:** kuplan ja tekstityksen "Nimi: " -alku valitsee puhujan oman kansion (`audio.gd aaniryhma`), jos siellä on
  repliikin ääni. Muuten puhujan kertoo `bubble.voice` tai `Sfx.speak(ryhmä, teksti)`. Puuttuva ääni on hiljaisuutta.
- **Kesto:** kuva odottaa puheen loppuun: `cutscene.gd _say_wait` ja `_puhekesto`, matkoilla `matkakohtaus.gd` kuvan `aani` ja
  `sanoo` (tekstityksen lainaus ääneen).
- **Suu ja ilme** seuraavat puhetta (`Sfx.puhe_alkoi`, `ilmeet.gd`).
- **Puhelin:** `Sfx.speak(..., puhelin = true)` soittaa väylällä "Puhelu", jossa on puhelimen kapea kaista. Hälytysääni
  `linja_tuut` on laskettu skriptillä `tools/aanet/rakenna_linja.py`: 425 Hz, 1 s ääntä ja 4 s taukoa kuten Suomessa.
- **Muut äänet eivät hiljene** puheen ajaksi (käyttäjän päätös 2026-12-26: eivät ne hiljene oikeassakaan maailmassa).
- Kertojan tekstit, äänitehosteet (`*pirr pirr*`) ja laulun sanat (♪) jäävät tekstiksi.

## Tarkistus pelissä

```bash
tools/testit/aja.sh --video scene cutscenet --cut=sato,talkoot
ffmpeg -i <tuloskansio>/cutscenet.avi -ac 1 -ar 16000 peli.wav
~/voxcpm/bin/python tools/aanet/kuuluvuus.py peli.wav tools/aanet/repliikit/paapeli.json
```

`kuuluvuus.py` etsii jokaisen repliikin videon äänestä ja kertoo, milloin se soi, kuinka kovaa puhe on muihin ääniin
verrattuna ja saako siitä selvää. `KEVYT=1` jättää puheentunnistuksen pois. "EI SOI" on oikein, jos kohtaus ei ole videolla.
Katso lisäksi kuvat repliikkien kohdalta: oikea teksti ja oikea puhuja. Muut kohtaukset: `scene kohtauskuvat`
(`KOHTAUS=savusauna,ensiloylyt,...`), `scene pidatys` ja `scene alkuvideo`. Testien pikakelaus nopeuttaa kuvaa mutta ei puhetta,
joten kelatussa kohdassa repliikit menevät päällekkäin vain testissä.

## Opittua

- **Lyhyet repliikit ja nauru ovat vaikeimpia.** "Joo..." tai "Hahhah haa!" voi vaatia yli kymmenen ottoa, ja puheentunnistus
  arvioi ne huonosti: kuuntele ne aina itse.
- **Innokas malliääni nousee liian korkeaksi.** Jonin ensimmäiset ehdokkaat olivat noin 240 Hz, vaikka kuvauksessa oli
  miehen ääni. Rauhallinen mallilause ja "low baritone voice" laskivat äänen 139 Hz:iin.
- **Isot kirjaimet** kirjoitetaan `puhe`-kenttään pienellä ja huuto ohjeeseen, ettei malli tulkitse sanaa lyhenteeksi.
- **Virheprosentti ei kerro näyttelemisestä.** Alle 10 % on yleensä selvää puhetta, mutta sävy pitää kuunnella.
- **Murre toimii**, kun se on kirjoitettu niin kuin sanotaan ("Mää en nukkunu koko yönä").

## Mitä on tehty

| Kohtaukset | Repliikit | Lista | Mainissa |
|---|---|---|---|
| Alkuvideo | 4 | `alkuvideo.json` | 2026-12-26 |
| Paapeli (puhelut, kuisti, maatila, saunat, pidätys) | 79 | `paapeli.json` | 2026-12-26 |
| Vaala (muutto, junat, bussit, Pentin kyyti ja kiertue) | 16 | `vaala.json` | 2026-12-26 |
| Kajaani (taksit, linna, avaimet, loppukohtaukset) | 26 | `kajaani.json` | 2026-12-26 |
| Loput (retkien taksit, laavun porukka, Neittävä Golf ja Open, yövahti, tuparit, kolmiomittaus) | 182 | `loput.json` | 2026-12-26 |
| Rasvanapin maistaminen (minipeli; naurut `rakenna_nauru.py`) | 10 | `rasvanappi.json` | 2026-12-26 |

Kaikki välianimaatioiden puhutut repliikit ovat nyt ääninä; kertojan tekstit jäävät teksteiksi. Lisenssit: `docs/tekijanoikeudet.md`.
