# Kasettibiisien teko

Walkmanin omat biisit (`docs/kasettibiisit.md`) on tehty tekoälymallilla **ACE-Music V1 Flash** (Hugging Face:
`ACE-Music/ACE-Music-V1-Flash`) tavallisella suorittimella ilman näytönohjainta. Malli valittiin avoimista malleista, koska
se laulaa suomea selvästi, sen lisenssi sallii käytön pelissä ja se mahtuu 16 Gt:n muistiin. Mallin tekijä:
[ACE Music](https://acemusic.ai) (ACE Music v1 Flash Community License). `nopea.py` korvaa transformers-kirjaston
(Apache 2.0) kolme funktiota omilla versioilla.

| Tiedosto | Mitä tekee |
|---|---|
| `biisit.json` | biisien nimet, sanat, tyylikuvaukset, tempot ja siemenet |
| `saveltaja.py`, `*.abc` | biisin "Vielä yksi juttu" itse kirjoitettu sävelmä: mallin nuotti ja nuottilehti (`*_lehti.abc`) |
| `savella.py` | kielimalli: suunnitelma, nuotit ja musiikkitokenit, monta biisiä yhdessä erässä |
| `aaneksi.py` | musiikkitokenit ääneksi (.wav, 48 kHz stereo) |
| `nopea.py`, `delta.c` | mallin hitaimmat kohdat nopeasti suorittimella, sama tulos |
| `sanat.py` | puheentunnistus: kuinka moni säe erottuu |
| `karheus.py` | laulun puhtaus: erottaa laulun (Demucs) ja mittaa, rikkoutuuko ääni |
| `savel.py` | pysyykö laulu kirjoitetussa sävelmässä (vain biisit, joilla on `.abc`) |

## Ajo

Tarvitaan Python 3.12, gcc, noin 15 Gt levyä ja suoritin, jossa on AVX-512 (AMX bf16 nopeuttaa paljon). Mallin ajokoodi
(`acemusic`-paketti) on mallin Hugging Face Spacessa.

```
hf download ACE-Music/ACE-Music-V1-Flash --local-dir mallit/flash
hf download openai/whisper-large-v3-turbo --local-dir mallit/whisper
hf download --repo-type space ACE-Music/ACE-Music-V1-Flash --local-dir koodi
export PYTHONPATH=koodi:tools/musiikki MALLOC_MMAP_THRESHOLD_=17179869184 MALLOC_TRIM_THRESHOLD_=17179869184
python tools/musiikki/savella.py tools/musiikki/biisit.json otot --mallit mallit/flash [--otto 2] [--vain korpi_kalle]
python tools/musiikki/aaneksi.py otot mallit/flash
python tools/musiikki/sanat.py tools/musiikki/biisit.json mallit/whisper otot/*.wav
```

`savella.py … --tarkista` vertaa välimuistin kanssa laskettua askelta koko jonon laskentaan (viiden parhaan tokenin pitää
olla samat). Mallin oma suoritinversio epäonnistuu tässä: se unohtaa edelliset tokenit.

Kentät: `caption` on toive, jonka malli kirjoittaa uusiksi omin sanoin (pois jätetyn humpan "cheerful male lead" muuttui rämäkäksi kuoroksi, ja laulu
rikkoutui). `kuvaus` menee mallille sellaisenaan. Nimet kirjoitetaan sanoihin niin kuin ne
äännetään: Zabuki on "Sabuki" ("Tsabukin" laulettiin "Hamukin"). `nuotti` on tiedosto, jonka sävelmää malli noudattaa.

`otot/*.json` ovat pelissä olevien biisien sävellykset (suunnitelma, nuotti ja musiikkitokenit). Äänen voi tehdä niistä uudelleen `aaneksi.py`:llä
ilman uutta sävellystä.

`karheus.py` ja `savel.py` tarvitsevat lisäksi Demucsin (`pip install demucs`, malli `htdemucs`, MIT-lisenssi) ja `savel.py` ajetaan niin:
`python tools/musiikki/savel.py otot/viela_yksi_juttu.wav tools/musiikki/viela_yksi_juttu.abc 130 FC 7 38`.
