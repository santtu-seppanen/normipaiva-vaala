"""Kajaanin keskusta (assets/kajaani/kartta.json ja maasto.bin) samoilla lähteillä kuin mökki ja Vaala.

Kajaani on 1:1 ilman tiivistyksiä: kehyksen origo on Kajaanin rautatieaseman (OSM 157295018) keskellä, x itään,
z etelään, metreinä (lon x 111 320 x cos(lat0), lat x 111 320 kuten mökin kartta.json). 90-luvun tila: OSM:n
nykyisistä kohteista pudotetaan vuoden 1999 jälkeen rakennetut (DROP_*-taulukot ja start_date), useamman 90-luvun
talon OSM-pohjat jaetaan (SPLITS) ja puretut palautetaan (puretut.json, kajaani_puretut.py), ks. docs/pelin-sisalto.md
"Kajaani".

Lähteet (ks. LUEMINUT.md):
- OSM-ote https://api.openstreetmap.org/api/0.6/map?bbox=27.712,64.214,27.756,64.234 (--osm), eteläkaista
  .../map?bbox=27.712,64.2115,27.756,64.2142 ja .../map?bbox=27.712,64.2080,27.756,64.2122 (--osm-lisa, 2026-12:
  Lehtikangas, Hoikankatu 35 ja Mantan Grilli) sekä vesialueiden
  relaatiot kokonaisina (--osm-lisa): relation/444013/full (Oulujärvi, johon Kajaaninjoen uoma kuuluu) ja
  relation/18103441/full (Kaupunginlampi). Kartan API palauttaa relaatiosta vain otteen sisällä olevat jäsenet.
- MML:n korkeusmalli 2 m, lehdet Q5214D, Q5214F, Q5223C, Q5223E (--lehdet).

Tuotos:
- maasto.bin: "KAJ1", nx, nz (u32), x0, z0, cell (f32), maanpinta nx*nz f32 (vesiruuduissa pohja 1,2 m pinnan
  alla), vedenpinta nx*nz f32 (-1000 = ei vettä lähellä), maankäyttö nx*nz u8 (CODES).
- kartta.json: tiet, radat, rakennukset, laiturit, parkit, kävelyalueet, puut, nimetyt paikat ja leikkiala.

Ajo: python3 tools/kartta/kajaani.py --lehdet <kansio> --osm <kajaani.osm> --osm-lisa <rel_444013.osm> <rel_18103441.osm>
Riippuvuudet: numpy, pillow, tifffile, imagecodecs, shapely (talojaot SPLITS; requirements.txt).
"""
import argparse
import json
import math
import os
import struct
import sys
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kartta import tm35  # noqa: E402
import kajaani_kujat  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "kajaani")

LAT0, LON0 = 64.2199934, 27.7385040  # Kajaanin rautatieasema (Nominatim, OSM 157295018)
M_PER_DEG = 111320.0
BBOX = (27.712, 64.2084, 27.756, 64.234)  # länsi, etelä, itä, pohjoinen (etelä 64.214 -> 64.2084 2026-12: Hoikankatu 35 ja
# Mantan Grilli Sudenpolku 15, kummastakin n. 150 m ruudukon reunaan)
CELL = 4.0
WATER_DEPTH = 1.2

CODES = {"forest": 0, "grass": 1, "yard": 2, "paved": 3, "water": 4, "rail": 5, "gravel": 6}

# 90-luvun Kajaani: vuoden 1999 jälkeen rakennetut tai muuten väärät rakennukset pois (OSM-tunniste: syy).
# Täydennetään esikuvien mukaan (docs/pelin-sisalto.md "Kajaani").
DROP_BUILDINGS = {
    # 2026-12: Harjukujan 2010-luvun alue (#130), ilmakuvat 2001 ja 2021 päällekkäin pohjien kanssa; Puistolantie
    # 19–23, Harjukatu 2 ja 8 olivat jo 2001.
    708908032: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708908033: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708908034: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708908035: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708908036: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708908037: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708908038: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708908039: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708908040: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708908041: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708515421: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708515422: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708515423: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708515424: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708515436: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708515437: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708515438: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708515439: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708515440: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    708515441: "Harjukuja (Puistola), 2010-luvun pientaloalue: Kajaanin WMS-ilmakuvassa 2001 pohjalla niittyä, 2021 talo",
    # 2026: ilmakuvavertailu 2001/2021 (scratchpad tyokalut2/kasvi.py ja ilmarivi.py, silmämääräisesti tarkistettu).
    398676290: "Kainuun uusi keskussairaala (Sotkamontie 13), valmistui 2022; ilmakuva 2001: metsää",
    643050650: "Kauppakatu 31: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    643078098: "Osmonkatu 4: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    643078099: "Osmonkatu 4: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    643078100: "Osmonkatu 4: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    670307936: "Vuorikatu 5: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    706889995: "Lönnrotinkatu 1c: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825963833: "Hunajakuja 9: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825963834: "Hunajakuja 7: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825963836: "Hunajakuja 5: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825963838: "Hunajakuja 1: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825963839: "Pihkapolku 2: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828126161: "Vuorikatu 5: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828528715: "Metsäpellontie 2: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828528717: "Karoliinantie 2: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828528718: "Karoliinantie 6: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828528719: "Karoliinantie 6: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828528727: "Karoliinantie 14: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828528728: "Karoliinantie 16: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538760: "Uitontie 5: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538761: "Uitontie 5: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538762: "Ahtelantie 2: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538763: "Ahtelantie 4a: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538764: "Ahtelantie 4b: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538765: "Ahtelantie 6: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538766: "Uitontie 5: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538767: "Uitontie 5: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538768: "Ahtelantie 6: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538769: "Uitontie 3a: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538770: "Uitontie 3b: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538772: "Uitontie 5: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538773: "Ahtelantie 8a: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538774: "Ahtelantie 8b: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538775: "Ahtelantie 6: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538777: "Uitontie 3a: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538778: "Uitontie 1: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538796: "Ahtelantie 5b: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538804: "Ahtelantie 3a: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538805: "Ahtelantie 3a: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828538869: "Poikkipolku 15a: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828540779: "Linnantaustie 23: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    828540780: "Linnantaustie 21: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1058223481: "Ahtelantie 4a: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1058223483: "Ahtelantie 5b: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1058223484: "Uitontie 3b: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1058223488: "Uitontie 6: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1058223489: "Uitontie 6: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1058223491: "Karoliinantie 14: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1058223492: "Metsäpellontie 2: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512210590: "Ketunpolku 2: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211339: "Linnantaustie 23: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211685: "Ahtelantie 2: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211686: "Ahtelantie 8a: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211687: "Ahtelantie 3: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211692: "Ahtelantie 7: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211693: "Karoliinantie 2: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211696: "Karoliinantie 4: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211977: "Ahtelantie 8b: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1544521954: "nimetön: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1544521955: "nimetön: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1544521956: "nimetön: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1544521957: "nimetön: Kajaanin WMS-ilmakuvassa 2001 pohjan kohdalla metsää tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    # 2026-12 eteläkaista (Lehtikangas, BBOX etelä 64.2119): Kajaanin WMS 2001 keskusta ja 2021, silmämääräisesti
    # (scratchpad laajennus/arkit): pohjan kohdalla 2001 puita tai nurmea, 2021 talo.
    828196482: "Kuntokatu 13 (jäähallin laajennus): ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512210593: "Kuntokatu 13: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1544521801: "nimetön (Sotkamontie): ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    398676298: "Sotkamontie 13 (uusi keskussairaala): ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    398676294: "Sotkamontie 13 (uusi keskussairaala): ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    398676297: "Sotkamontie 13 (uusi keskussairaala): ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    398676286: "Sotkamontie 13 pysäköintitalo (2001 pintaparkki): ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1311878662: "nimetön (Hoikankadun liittymä): ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512210640: "Hakakatu 4: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825143763: "Hoikankatu 38: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825143764: "Hoikankatu 38, päiväkoti Pikkutassu: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825143819: "Nurmikatu 35: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1544521838: "nimetön (Lehtikankaantie): ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211505: "Vartiokatu 19: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211509: "Vartiokatu 19: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211218: "Lehtikankaantie 26: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211422: "Mäntykatu 5: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211222: "Mäntykatu 6: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211359: "Laitakatu 17: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211150: "Torikatu 6: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211406: "Torikatu 8: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211399: "Kangaskatu 2: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211606: "Karankakatu 22: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825963788: "Karankakatu 24: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1423064418: "Sivukatu 35: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825963780: "Sivukatu 35: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825963806: "Hunajakuja 11: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1512211599: "Hunajakuja 11: ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    825963847: "Hunajakuja 10 (2001 paikalla isompi purettu talo): ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1423064425: "Hunajakuja 10 (2001 paikalla isompi purettu talo): ilmakuva 2001 puita tai nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1473832795: "Kaarnakatu 19: ilmakuvissa 2001 ja 2021 puita (2021 jälkeen rakennettu)",
    1473832794: "Kaarnakatu 19: ilmakuvissa 2001 ja 2021 puita (2021 jälkeen rakennettu)",
    1473832793: "Kaarnakatu 4: ilmakuvissa 2001 ja 2021 puita (2021 jälkeen rakennettu)",
    1320831553: "Kaarnakatu 5: ilmakuva 2001 nurmea, 2021 hiekkaa",
    1544521644: "nimetön (Lehtikangas): ilmakuva 2001 nurmea, 2021 talo (2001 jälkeen rakennettu)",
    1544521643: "nimetön (Lehtikangas): ilmakuvissa 2001 ja 2021 ei taloa",
    1311878658: "Käpykatu 4: ilmakuva 2001 puita, 2021 talo (2001 jälkeen rakennettu)",
    827696810: "Raatikeskus (Kauppakatu 30), avattu 2021",
    953685013: "Raatikeskuksen parkkihalli, 2021",
    336869005: "Vesiliikuntakeskus Kaukavesi (Jokikatu 5), 2013",
    121260111: "Prisma (Veturitie 1), 2000-luku: 90-luvulla ratapihaa (VARMISTA vuosi)",
    121260113: "ABC-katos (Veturitie 1), 2000-luku",
    1109034010: "Sammonkaaren kerrostalo (Sammonkatu 14), 2020-luku: 90-luvulla linja-autoasema",
    826153646: "Sammonkaaren pikkurakennus (Sammonkatu 14), 2020-luku: 90-luvulla linja-autoaseman piha",
    # 90-luvun pohjat 2026: vuosi lähteestä (KAKE = Kajaanin kulttuuriympäristöselvitys 2017, rakennusvuosiluettelo),
    # tai vanhoista laserkeilauksista (MML 2011 ruutu Q5223C3 ja 2020 kaikki ruudut: talon pohjassa ei ole
    # yli 2,5 m:n pintaa) ja Kajaanin WMS:n ilmakuvista 1987 ja 2001.
    580159368: "BioRex (Kauppakatu 38), avattu 2004 (fi.wikipedia Bio Rex; KAKE H8 2011); ilmakuva 2001: pysäköinti",
    580159369: "7-kerroksinen asuintalo (OSM), 2020-luku: laser 2011 ja 2020 vain 4,5 m (vanha matala talo -369)",
    243279760: "Pohjolankatu 37, 6-kerroksinen, 2010-luku: laser 2011 ei taloa (2020 22 m); ilmakuvat 1987 ja 2001: parkki",
    1339100488: "Kaukametsän musiikkiopisto (Koskikatu 2), 1998 (KAKE H5); peli on vuosilta 1990–97",
    1323522356: "Kajaanin paloasema (Vimpelinlaakso), rakennettu 2023–24 (Yle 2023); laser 2020: tyhjä kenttä",
    1544521856: "paloaseman ja kaupungin varikon talo, 2023–24 (Yle 2023); laser 2020 ja ilmakuva 1987: ei taloa",
    1544521857: "paloaseman ja kaupungin varikon talo, 2023–24 (Yle 2023); laser 2020: vain puita",
    1544521858: "paloaseman ja kaupungin varikon talo, 2023–24 (Yle 2023); laser 2020 ja ilmakuva 1987: ei taloa",
    824870998: "uusi Kainuun keskussairaala (Sotkamontie 13), valmistui 2021; ilmakuva 1987: metsää",
    532271568: "Ilmarintie 2a: laser 2011 ei taloa, 2020 on (rakennettu 2011–2020)",
    1058223485: "Ilmarintie 4: laser 2011 ei taloa, 2020 on (rakennettu 2011–2020)",
    828528696: "Jauhokalliontien talo: laser 2011 ei taloa, 2020 on (rakennettu 2011–2020)",
    708515472: "Suksikatu 1 (omakotitalo): laser 2011 ei taloa, 2020 on (rakennettu 2011–2020)",
    1544521015: "Kauppakatu 23–25:n pihatalo: laser 2011 ei taloa, 2020 on (rakennettu 2011–2020)",
    1420091753: "pikkurakennus Kauppakatu 26:n ja Wuoren välisessä aukossa: 90-luvulla paikalla talo -26 (puretut.json)",
    1375620169: "McDonald's (Kasarminkatu 2b): laser 2020 ei taloa (rakennettu 2020 jälkeen)",
    1375620170: "Kasarminkatu 2b:n pikkutalo: laser 2020 ei taloa (rakennettu 2020 jälkeen)",
    1423090184: "Ainonkatu 6: laser 2020 ei taloa (rakennettu 2020 jälkeen)",
    1544515949: "Ainonkadun asuintalo: laser 2020 ei taloa (rakennettu 2020 jälkeen)",
    825143759: "Savonkatu 10: laser 2020 ei taloa (rakennettu 2020 jälkeen)",
    1544521874: "Sotkamontien liiketalo: laser 2020 ei taloa (rakennettu 2020 jälkeen)",
    1544521855: "laser 2020 ei taloa (rakennettu 2020 jälkeen)",
    828763328: "Kivitie 16: laser 2020 ei taloa (rakennettu 2020 jälkeen)",
    828763381: "Kivitien talo: laser 2020 ei taloa (rakennettu 2020 jälkeen)",
}
# 90-luvun talojaot (OSM-tunniste: seinä ja osat): nykyinen OSM-pohja kattaa useamman 90-luvun talon (1989 kuvat ja
# laserkeilaukset 2011, 2016 ja 2020: eri korkeudet, julkisivun porras). Osa on pohjan ja suorakaiteiden leikkaus;
# suorakaide (s0, s1, t0, t1) on seinän kehyksessä: s metreinä seinää pitkin OSM-solmusta "a" solmuun "b", t metreinä
# talon sisään. Osat leikataan järjestyksessä (myöhempi ei mene aiemman päälle), loppu jää OSM-tunnisteelle.
SPLITS = {
    # Kauppakatu 20 (Valjus): Koivukoskenkadun kulmasta s 0–71 hotelli 14,5–15 m (julkisivun porras OSM:ssä s 71),
    # s 72–97 Suomen Yhdyspankki 12,8–15,7 m (syvyys s 72–85 12 m, s 85–97 24 m), s 97–109 City Bingo 8 m
    # (syvyys 22 m) ja Lönnrotinkadun siipi 11,4 m (laser 2011; kuva Yhdyspankki 1989: Bingo, SYP ja Valjus rivissä).
    706391238: {"a": 6637674751, "b": 6637674756, "osat": [
        {"id": -201, "name": "Suomen Yhdyspankki", "rect": [(71.5, 85.0, -5.0, 12.5), (85.0, 97.0, -5.0, 24.5)]},
        {"id": -202, "name": "City Bingo", "rect": [(97.0, 130.0, -5.0, 22.5)]},
        {"id": -203, "name": "", "rect": [(88.0, 130.0, 22.5, 70.0)]},
    ]},
    # Kauppakatu 24: Koivukoskenkadun kulman Texman-talo s 0–17,5 ja syvyys 14,5 m, aumakatto 9–11 m (laser 2011–2020;
    # kuvat Wuoren kirjakauppa ja Hotelli Valjus 1989, ilmakuva 2001: tiilikatto). Wuoren osa 7–8 m jää OSM-tunnisteelle.
    233176822: {"a": 2415292337, "b": 2415292352, "osat": [
        {"id": -241, "name": "Texman", "rect": [(-5.0, 17.5, -5.0, 14.5)]},
    ]},
    # Kauppakatu 26: Kauppakadun siipi (Kirkkokadun kulmasta s 3,5–38, syvyys 15,5 m) on 13 m eli 1989 kuvien valkoinen
    # 4-kerroksinen nauhaikkunatalo (laser 2011–2020); kulman 3,5 m ja Kirkkokadun siipi ovat 4–7 m (osa -261).
    37901712: {"a": 444825326, "b": 444825331, "osat": [
        {"id": -261, "name": "", "rect": [(-60.0, 3.5, -10.0, 200.0), (3.5, 100.0, 15.5, 200.0)]},
    ]},
    # Kaupungintalo (Pohjolankatu 13): Kauppakadun ja Pohjolankadun kulman vanha puinen kaupungintalo, nykyinen
    # kaupunginteatteri (OSM-piste Kauppakatu 14), on OSM:ssä samaa pohjaa. Ilmakuvassa 1987 (Kajaanin WMS) kulma on
    # harjakattoinen puutalo: Kauppakadun siipi (kulmasta s 0–42,5, syvyys 16,9 m) ja Pohjolankadun siipi (s 0–14,3,
    # syvyys 39,5 m); rajat OSM-solmujen kohdalla, ettei pohjaan jää porrastuksia (aumakatto). Loppu on tasakattoinen
    # kaupungintalo. s Pohjolankadun kulmasta Kauppakatua pitkin.
    # Kajaanin lyseo (Urho Kekkosen katu 1 / Väinämöisenkatu 6): OSM-pohja on koko koulukortteli. Ilmakuvat 1974 ja
    # 1987: koillissiipi on vanha lyseo (1925, aumakatto), muut siivet tasakattoisia laajennuksia. s solmusta
    # 9723527906 (pohjoiskulma) solmuun 9723527897 koillisseinää pitkin, siiven syvyys 24 m.
    1058190719: {"a": 9723527906, "b": 9723527897, "osat": [
        {"id": -191, "name": "Kajaanin lyseo", "rect": [(-5.0, 95.0, -5.0, 24.0)]},
    ]},
    # Pääkirjasto (1985): laser 2016 seinän 1360269447 -> 1360269435 kehyksessä (s pitkin, t sisään): siivet 6 m,
    # keskisali s 16–58, t 12– 11 m tasakatto, s 42–56, t 26–38,5 korkea osa pulpettikatolla 12 -> 15 m (korkein t 38,
    # julkisivu t 42 on 11 m:n osaa; käyttäjän kuvat: korkea osa vetäytyy julkisivusta), t 11–17, s 18–46 kalteva
    # lasikatto 9 -> 13 m (kajaani.gd _kirjasto_katot).
    121529266: {"a": 1360269447, "b": 1360269435, "osat": [
        {"id": -1216, "name": "Pääkirjaston sali", "rect": [(42.0, 56.0, 26.0, 38.5)]},
        {"id": -1217, "name": "Pääkirjaston lasikatto", "rect": [(16.0, 46.0, 11.0, 17.5)]},
        {"id": -1215, "name": "Pääkirjasto", "rect": [(16.0, 58.0, 11.0, 60.0)]},
    ]},
    # Monitasoiset massat laserista 2020 (2026, scratchpad laserjako.py: korkean osan suorakaide pisimmän seinän kehyksessä,
    # 2 m ruudukon suurin yhtenäinen alue keskikorkeuden yläpuolella). Rajat ovat likimääräisiä.
    689887136: {"a": 6472182106, "b": 6472182107, "osat": [{"id": -6891, "name": "", "tyyli": True, "rect": [(-1.0, 25.0, 4.0, 10.0)]}]},  # Linnankatu 12: korkea osa 16.7 m, muu 7.7 m
    643101576: {"a": 6052749431, "b": 6052749432, "osat": [{"id": -6411, "name": "", "tyyli": True, "rect": [(18.0, 54.0, 2.0, 16.0)]}]},  # Pohjolankatu 18: korkea osa 14.4 m, muu 9.9 m
    643101575: {"a": 6052749423, "b": 6052749424, "osat": [{"id": -6412, "name": "", "tyyli": True, "rect": [(0.0, 30.0, 0.0, 16.0)]}]},  # Pohjolankatu 20: korkea osa 11.9 m, muu 8.2 m
    580159370: {"a": 11805455906, "b": 5554563231, "osat": [{"id": -5802, "name": "", "tyyli": True, "rect": [(53.0, 67.0, -5.0, 35.0)]}]},  # Pohjolankatu 35: korkea osa 13.3 m, muu 8.1 m
    643081158: {"a": 2507050955, "b": 6052605236, "osat": [{"id": -6431, "name": "", "tyyli": True, "rect": [(18.0, 34.0, 0.0, 16.0)]}]},  # Välikatu 21: korkea osa 16.6 m, muu 10.3 m
    571430612: {"a": 5491862882, "b": 5491862883, "osat": [
        {"id": -611, "name": "Kajaanin kaupunginteatteri", "rect": [(-5.0, 50.0, -5.0, 16.9), (-5.0, 14.3, 16.9, 39.5)]},
    ]},
}
# Purkujen jälkeen tehdyt parkit (OSM-tunniste: syy); talot palautetaan puretut.json:sta (kajaani_puretut.py).
DROP_PARKINGS = {
    37896116: "Pekka Heikkisen leipomon tontti (Välikatu 7), parkki purun 2021 jälkeen",
    953685013: "Raatikeskuksen pysäköintihalli (Kauppakatu 30), 2021; 90-luvulla 1971 liiketalo",
}
# Raatihuoneentorin kävelyalue tehtiin 1998–2000 (Raatihuoneen torin yleissuunnitelma 1997, toteutus 1998 ja 2000;
# keskustan yleissuunnitelma 2011, ortokuva 1987): ennen sitä tori oli asfalttinen pysäköintikenttä ja Kauppakatu ja
# Linnankatu torin kohdalla ajokatuja. 1990–97 asu: kävelykadut ajokaduiksi, aukio parkiksi, aukion polut pois.
PEDESTRIAN_90S = {22990642: "Kauppakatu", 706819935: "Kauppakatu", 22990644: "Linnankatu", 706819934: "Linnankatu"}
SQUARE_TO_PARKING = {41674483: "Raatihuoneentori"}
DROP_WAYS_90S = {706819932, 706819933}  # Raatihuoneentorin 2000-luvun kävelypolut
# Kauppakatu 26:n ja Wuoren välisen aukon piha-ajo ja polku: aukossa oli 90-luvulla talo (puretut.json -26, -126).
DROP_WAYS_90S |= {233176823, 233176825}
# Nimen osat, joiden rakennukset ovat 2000-luvulta (varmistettu lähteistä, ks. docs).
DROP_NAMES = []

ROAD_W = {"motorway": 14, "trunk": 12, "trunk_link": 7, "primary": 11, "primary_link": 7, "secondary": 10,
          "secondary_link": 7, "tertiary": 9, "tertiary_link": 6, "unclassified": 6.5, "residential": 7,
          "living_street": 6, "service": 4.5, "pedestrian": 6, "track": 3.0, "cycleway": 3.0, "footway": 2.5,
          "path": 1.8, "steps": 2.2, "bridleway": 2.0, "corridor": 0}


def local(lat, lon):
    return ((lon - LON0) * math.cos(LAT0 * math.pi / 180.0) * M_PER_DEG, -(lat - LAT0) * M_PER_DEG)


class Data:
    def __init__(self):
        self.node, self.node_tag, self.way, self.rel = {}, {}, {}, {}

    def read(self, path):
        cur = None
        for ev, el in ET.iterparse(path, events=("start", "end")):
            if ev == "end":
                if el.tag in ("node", "way", "relation"):
                    cur = None
                    el.clear()
                continue
            t = el.tag
            if t == "node":
                nid = el.get("id")
                self.node[nid] = local(float(el.get("lat")), float(el.get("lon")))
                cur = ("n", nid)
            elif t == "way":
                cur = ("w", el.get("id"))
                self.way.setdefault(cur[1], {"id": cur[1], "nd": [], "tag": {}})
                self.way[cur[1]]["nd"] = []
            elif t == "relation":
                cur = ("r", el.get("id"))
                self.rel[cur[1]] = {"id": cur[1], "mem": [], "tag": {}}
            elif t == "nd" and cur and cur[0] == "w":
                self.way[cur[1]]["nd"].append(el.get("ref"))
            elif t == "member" and cur and cur[0] == "r":
                self.rel[cur[1]]["mem"].append((el.get("type"), el.get("ref"), el.get("role")))
            elif t == "tag" and cur:
                k, v = el.get("k"), el.get("v")
                if cur[0] == "n":
                    self.node_tag.setdefault(cur[1], {})[k] = v
                elif cur[0] == "w":
                    self.way[cur[1]]["tag"][k] = v
                else:
                    self.rel[cur[1]]["tag"][k] = v

    def pts(self, ids):
        return [self.node[i] for i in ids if i in self.node]

    def rings(self, r, role):
        segs = [list(self.way[m[1]]["nd"]) for m in r["mem"]
                if m[0] == "way" and m[1] in self.way and ((m[2] == "inner") == (role == "inner"))]
        out = []
        while segs:
            ring = segs.pop(0)
            grew = True
            while ring[0] != ring[-1] and grew:
                grew = False
                for i, s in enumerate(segs):
                    if s[0] == ring[-1]:
                        ring += s[1:]
                    elif s[-1] == ring[-1]:
                        ring += s[::-1][1:]
                    elif s[-1] == ring[0]:
                        ring = s[:-1] + ring
                    elif s[0] == ring[0]:
                        ring = s[::-1][:-1] + ring
                    else:
                        continue
                    segs.pop(i)
                    grew = True
                    break
            if ring[0] == ring[-1] and len(ring) > 3:
                out.append(ring)
        return out


def r1(v):
    return round(v, 1)


def pl(p):
    return [[r1(q[0]), r1(q[1])] for q in p]


# Vanha linja-autoasema (Kauko Tiihonen 1968, purettiin 2018), Sammonkatu 14: Sammonkadun, Lönnrotinkadun ja
# Sotkamontien välinen LA-tontti (kortteli 17, kaavaselostus Sammonkaari 2020). Yksikerroksinen halli Sammonkadun
# varressa, julkisivu ja laiturit lounaaseen asfalttipihalle (ilmakuva 2018). Mitat lasketaan Sammonkadun vinosta
# osuudesta: s = matka Lönnrotinkadun risteyksestä kaakkoon kadun suuntaan, t = etäisyys kadun keskilinjasta
# lounaaseen. Halli s 30..94, t 11..24 (64 x 13 m, kaavan rakennusoikeus 1000 k-m2, I krs); piha t 8..76 ja
# ajoliittymä Lönnrotinkadulle t 32..44.
BUS_SAMMON = 22990638  # Sammonkatu, päättyy Lönnrotinkadun risteykseen
BUS_ID = -17  # oma tunniste (kortteli 17); pelissä kajaani.gd BUS_ID


def bus_station(d):
    w = d.way.get(str(BUS_SAMMON)) or d.way.get(BUS_SAMMON)
    if w is None:
        return None
    p = d.pts(w["nd"])
    j = p[-1]
    # Vinon osuuden suunta: janoja taaksepäin risteyksestä niin kauan kuin jana poikkeaa ensimmäisestä alle 15 astetta;
    # suunta on risteyksestä viimeiseen suoran osuuden pisteeseen.
    e0 = None
    end = j
    k = len(p) - 2
    while k >= 0:
        dx, dz = p[k][0] - p[k + 1][0], p[k][1] - p[k + 1][1]
        ln = math.hypot(dx, dz)
        if ln > 0.5:
            u = (dx / ln, dz / ln)
            if e0 is None:
                e0 = u
            elif e0[0] * u[0] + e0[1] * u[1] < math.cos(math.radians(15.0)):
                break
            end = p[k]
        k -= 1
    ln = math.hypot(end[0] - j[0], end[1] - j[1])
    e = ((end[0] - j[0]) / ln, (end[1] - j[1]) / ln)
    # Lounas on Sammonkadun oikea puoli kaakkoon kuljettaessa (x itään, z etelään).
    n = (-e[1], e[0])
    if n[0] > 0.0:
        n = (-n[0], -n[1])

    def at(s_, t_):
        return (j[0] + e[0] * s_ + n[0] * t_, j[1] + e[1] * s_ + n[1] * t_)
    hall = [at(30, 11), at(94, 11), at(94, 24), at(30, 24)]
    # Piha ja ajoliittymä Lönnrotinkadulle hallin luoteispään edestä (ilmakuvassa väistämisvelvollisuusmerkki).
    yard = [at(25, 8), at(125, 8), at(125, 76), at(40, 76), at(25, 62), at(25, 44), at(4, 44), at(4, 32), at(25, 32)]
    return {"hall": hall, "yard": yard}


# --- Talojen korkeudet laserkeilauksesta ----------------------------------------------------------------------
# MML:n laserkeilausaineisto (automaattisesti luokiteltu, CC BY 4.0), Kajaani kesä 2020 (Swissphoto, harvennettu,
# noin 0,6 pistettä/m2), ruudut Q5214D4, Q5214F2, Q5223C3 ja Q5223E1 Kapsin peilistä. Luokat: 2 maanpinta, 3–5
# kasvillisuus korkeuden mukaan; katot ovat korkeusluokissa, joten talon pisteet poimitaan OSM-pohjan sisältä
# (pohjaa kavennettu 0,75 m, ettei räystäs ja seinänvierustan puut sekoitu; vain yksikaikuiset pulssit, jolloin
# puiden latvukset jäävät pois; alle 120 m2 talolla yli 9 m korkeus hylätään). Talolle lasketaan räystään ja harjan
# korkeus (N2000, sama kuin korkeusmalli) ja kattotyyppi pelin _obb-kehyksessä (ax = pisimmän seinän suunta):
# tasakatto, harjakatto tai aumakatto ja harjan suunta (0 = ax, 1 = ay); "unknown", jos katto ei erotu (vain räystäs).
LASER_RES = 0.5  # rasterin ruutu (m)
LASER_MIN_PTS = 6


def split_buildings(d, buildings):
    """SPLITS: OSM-pohja osiin. Osa = pohja ∩ suorakaiteet seinän (a -> b) kehyksessä, miinus aiemmat osat; loppu jää
    alkuperäiselle tunnisteelle. Kiertosuunta pysyy alkuperäisen pohjan mukaisena."""
    from shapely.geometry import Polygon
    from shapely.geometry.polygon import orient
    from shapely.ops import unary_union

    def biggest(g):
        # Avaus suorin kulmin: leikkauksen alle 0,4 m:n suikaleet (pohjan pyöristys 0,1 m) pois.
        g = g.buffer(-0.2, join_style=2).buffer(0.2, join_style=2)
        gs = [g] if g.geom_type == "Polygon" else [q for q in getattr(g, "geoms", []) if q.geom_type == "Polygon"]
        gs = sorted(gs, key=lambda q: -q.area)
        for q in gs[1:]:
            if q.area > 2.0:
                print("talojako: %.0f m2 pala jää pois" % q.area)
        return gs[0] if gs else None

    def ring(g, orig):
        # Alkuperäisen pohjan solmut, jotka ovat uuden reunan suoralla, palautetaan: seinäjako (ja sen mukana
        # FACADE_SIGNS-kylttien paikka seinän keskeltä) pysyy ennallaan.
        q = [tuple(p) for p in list(orient(g, sign).exterior.coords)[:-1]]
        out_ = []
        for k in range(len(q)):
            a_, b_ = np.array(q[k]), np.array(q[(k + 1) % len(q)])
            out_.append(q[k])
            ab = b_ - a_
            L2 = float(ab @ ab)
            mids = []
            for o_ in orig:
                t_ = float((np.array(o_) - a_) @ ab) / L2 if L2 > 0 else 0.0
                if 0.02 < t_ < 0.98 and np.linalg.norm(a_ + ab * t_ - np.array(o_)) < 0.08:
                    mids.append((t_, tuple(o_)))
            out_ += [m[1] for m in sorted(mids)]
        return pl(out_)
    out = []
    for b in buildings:
        sp = SPLITS.get(b["id"])
        if sp is None:
            out.append(b)
            continue
        a, c = d.node[str(sp["a"])], d.node[str(sp["b"])]
        ln = math.hypot(c[0] - a[0], c[1] - a[1])
        u = ((c[0] - a[0]) / ln, (c[1] - a[1]) / ln)
        poly = Polygon(b["pts"]).buffer(0)
        n = (-u[1], u[0])
        if (poly.centroid.x - a[0]) * n[0] + (poly.centroid.y - a[1]) * n[1] < 0:
            n = (u[1], -u[0])  # t kasvaa talon sisään

        def rect(s0, s1, t0, t1):
            return Polygon([(a[0] + u[0] * s + n[0] * t, a[1] + u[1] * s + n[1] * t) for s, t in ((s0, t0), (s1, t0), (s1, t1), (s0, t1))])
        sign = 1.0 if area(b["pts"]) > 0 else -1.0
        taken = None
        for o in sp["osat"]:
            g = poly.intersection(unary_union([rect(*q) for q in o["rect"]]))
            if taken is not None:
                g = g.difference(taken)
            g = biggest(g)
            if g is None or g.area < 4.0:
                print("talojako %d: osa %d tyhjä" % (b["id"], o["id"]))
                continue
            g = g.simplify(0.05)
            taken = g if taken is None else taken.union(g)
            part = dict(b, id=o["id"], name=o["name"], pts=ring(g, b["pts"]))
            if o.get("tyyli"):  # saman talon osa: väri ja tyyli alkuperäiseltä (kajaani.gd _hash01)
                part["tyyli"] = b["id"]
            out.append(part)
            print("talojako %d -> %d %s: %.0f m2" % (b["id"], o["id"], o["name"], g.area))
        rest = biggest(poly.difference(taken)) if taken is not None else poly
        b["pts"] = ring(rest.simplify(0.05), b["pts"])
        out.append(b)
    return out


def obb(pts):
    best, ang = 0.0, 0.0
    for i in range(len(pts)):
        ex, ez = pts[(i + 1) % len(pts)][0] - pts[i][0], pts[(i + 1) % len(pts)][1] - pts[i][1]
        ln = math.hypot(ex, ez)
        if ln > best:
            best, ang = ln, math.atan2(ez, ex)
    ax = (math.cos(ang), math.sin(ang))
    ay = (-ax[1], ax[0])
    us = [p[0] * ax[0] + p[1] * ax[1] for p in pts]
    vs = [p[0] * ay[0] + p[1] * ay[1] for p in pts]
    cu, cv = (min(us) + max(us)) / 2.0, (min(vs) + max(vs)) / 2.0
    return {"c": (ax[0] * cu + ay[0] * cv, ax[1] * cu + ay[1] * cv), "ax": ax, "ay": ay,
            "hx": (max(us) - min(us)) / 2.0, "hy": (max(vs) - min(vs)) / 2.0}


def laser_heights(folder, buildings, bounds, ground_at):
    import glob
    import laspy
    x0, z0, x1, z1 = bounds
    # TM35 -> paikallinen: toisen asteen sovitus 9 x 9 pisteen verkosta (pelkkä affiininen jää 0,4 m, koska kehyksen
    # pituusasteen mittakaava on vakio cos(lat0)).
    src, dst = [], []
    e0, n0 = tm35(LAT0, LON0)

    def terms(e, n):
        de, dn = (e - e0) / 1000.0, (n - n0) / 1000.0
        return [np.ones_like(de), de, dn, de * de, de * dn, dn * dn]
    for i in range(9):
        for j in range(9):
            x = x0 + (x1 - x0) * i / 8.0
            z = z0 + (z1 - z0) * j / 8.0
            lat = LAT0 - z / M_PER_DEG
            lon = LON0 + x / (math.cos(LAT0 * math.pi / 180.0) * M_PER_DEG)
            e, n = tm35(lat, lon)
            src.append([float(t) for t in terms(np.float64(e), np.float64(n))])
            dst.append((x, z))
    A = np.array(src)
    D = np.array(dst)
    coef, res, *_ = np.linalg.lstsq(A, D, rcond=None)
    err = float(np.abs(A @ coef - D).max())
    xs, zs, hs = [], [], []
    files = sorted(glob.glob(os.path.join(folder, "*.laz")))
    for f in files:
        las = laspy.read(f)
        c = np.asarray(las.classification)
        # Vain yksikaikuiset pulssit: katto palauttaa yhden kaiun, puu useita (luokassa 5 yksikaikuisia vain 19 %).
        keep = (c != 2) & (c != 7) & (np.asarray(las.number_of_returns) == 1)
        e = np.asarray(las.x)[keep]
        n = np.asarray(las.y)[keep]
        z = np.asarray(las.z)[keep]
        loc = np.stack(terms(e, n), axis=1) @ coef
        inb = (loc[:, 0] >= x0) & (loc[:, 0] < x1) & (loc[:, 1] >= z0) & (loc[:, 1] < z1)
        xs.append(loc[inb, 0])
        zs.append(loc[inb, 1])
        hs.append(z[inb])
    px_ = np.concatenate(xs)
    pz_ = np.concatenate(zs)
    ph_ = np.concatenate(hs)
    print("laser: %d tiedostoa, %d muuta kuin maanpistettä alueella, sovitusvirhe %.3f m" % (len(files), len(px_), err))
    # Talojen tunnisteet rasteriin (iso ensin, pienet päälle), reunat nollaan 0,75 m sisään.
    W = int((x1 - x0) / LASER_RES) + 1
    H = int((z1 - z0) / LASER_RES) + 1
    img = Image.new("I", (W, H), 0)
    dr = ImageDraw.Draw(img)
    order = sorted(range(len(buildings)), key=lambda k: -abs(area(buildings[k]["pts"])))
    for k in order:
        q = [((p[0] - x0) / LASER_RES, (p[1] - z0) / LASER_RES) for p in buildings[k]["pts"]]
        if len(q) >= 3:
            dr.polygon(q, fill=k + 1)
    for k in order:
        q = [((p[0] - x0) / LASER_RES, (p[1] - z0) / LASER_RES) for p in buildings[k]["pts"]]
        if len(q) >= 3:
            dr.line(q + q[:1], fill=0, width=3)
    ras = np.array(img, dtype=np.int32)
    ix = ((px_ - x0) / LASER_RES).astype(np.int64)
    iz = ((pz_ - z0) / LASER_RES).astype(np.int64)
    bid = ras[np.clip(iz, 0, H - 1), np.clip(ix, 0, W - 1)]
    sel = bid > 0
    bid, px_, pz_, ph_ = bid[sel], px_[sel], pz_[sel], ph_[sel]
    srt = np.argsort(bid, kind="stable")
    bid, px_, pz_, ph_ = bid[srt], px_[srt], pz_[srt], ph_[srt]
    cuts = np.flatnonzero(np.diff(bid)) + 1
    starts = np.concatenate([[0], cuts])
    ends = np.concatenate([cuts, [len(bid)]])
    stats = {"flat": 0, "gable": 0, "hip": 0, "unknown": 0}
    for s0, s1 in zip(starts, ends):
        b = buildings[int(bid[s0]) - 1]
        pts = b["pts"]
        g = min(ground_at(p[0], p[1]) for p in pts)
        z = ph_[s0:s1]
        m = z > g + 1.5  # maata ja matalaa kasvillisuutta pois
        if int(m.sum()) < LASER_MIN_PTS:
            continue
        x, zz, z = px_[s0:s1][m], pz_[s0:s1][m], z[m]
        # Pieni talo ison vieressä tai puun alla saa naapurin katon tai latvuksen: korkeus ei kelpaa.
        if abs(area(pts)) < 120.0 and float(np.percentile(z, 60)) - g > 9.0:
            continue
        o = obb(pts)
        u = (x - o["c"][0]) * o["ax"][0] + (zz - o["c"][1]) * o["ax"][1]
        v = (x - o["c"][0]) * o["ay"][0] + (zz - o["c"][1]) * o["ay"][1]
        hx, hy = max(o["hx"], 1.0), max(o["hy"], 1.0)
        top = float(np.percentile(z, 92))
        # Harjan suunta: kumpi etäisyys keskilinjasta selittää korkeuden paremmin (korrelaatio -|v| vs -|u|).
        def corr(t):
            if t.std() < 1e-6 or z.std() < 1e-6:
                return 0.0
            return float(np.corrcoef(-t, z)[0, 1])
        cv, cu = corr(np.abs(v) / hy), corr(np.abs(u) / hx)
        ridge_ax = 0 if cv >= cu else 1
        across, along = (np.abs(v), np.abs(u)) if ridge_ax == 0 else (np.abs(u), np.abs(v))
        h_across, h_along = (hy, hx) if ridge_ax == 0 else (hx, hy)
        eave_pts = z[across > h_across - 1.5]
        eave = float(np.percentile(eave_pts, 30)) if len(eave_pts) >= 3 else float(np.percentile(z, 15))
        ridge_pts = z[across < 1.2]
        ridge = float(np.percentile(ridge_pts, 90)) if len(ridge_pts) >= 3 else top
        rise = ridge - eave
        # Harjakatto vain, jos molemmat lappeet laskevat harjalta ja ovat yhtä korkealla (porrastettu talo, jonka
        # korkeampi osa on toisella puolella, korreloi myös, mutta vain toinen puoli laskee).
        sx_ = v if ridge_ax == 0 else u
        sym = False
        fits = []
        for side in (sx_ > 0.0, sx_ < 0.0):
            msk = side & (np.abs(sx_) < h_across - 0.3)
            if int(msk.sum()) >= 4 and float(np.ptp(np.abs(sx_[msk]))) > 1.0:
                bb, aa = np.polyfit(np.abs(sx_[msk]), z[msk], 1)
                fits.append((float(aa), float(bb)))
        if len(fits) == 2:
            sym = fits[0][1] < -0.08 and fits[1][1] < -0.08 and abs(fits[0][0] - fits[1][0]) < max(1.0, 0.6 * rise)
        best = max(cv, cu)
        roof = "flat"
        need = 0.55 if h_across > 8.0 else 0.3  # leveä talo: harjan pitää selittää korkeus selvästi (monimuotoiset katot)
        if sym and ((rise > 0.9 and best > need) or (rise > 0.45 and best > 0.6)):  # loiva katto: selvä korrelaatio
            # Aumakatto: harjan päätyjen kohdalla katto on lähellä räystästä (harjakatossa päätykolmio on korkea).
            # Kummankin päädyn pitää olla matala: liittyvä matalampi siipi toisessa päässä (Kansanpirtti) ei ole aumaa.
            # Harvennetussa 2020-aineistossa päätykaistalle osuu vain muutama piste: alle 2 pisteen pääty ei ratkaise.
            sal = u if ridge_ax == 0 else v
            roof = "gable"
            ends = [z[(end * sal > h_along - 2.0) & (across < h_across * 0.4)] for end in (1.0, -1.0)]
            ends = [e for e in ends if len(e) >= 2]
            if ends and sum(len(e) for e in ends) >= 3 and all(float(np.median(e)) < eave + 0.45 * rise for e in ends):
                roof = "hip"
        if roof == "flat" and rise > 1.5 and best < 0.2 and abs(area(pts)) < 300.0:
            # Epäselvä pientalo: korkeus ei laske harjalta (reunoille ulottuvat puut, liittyvä talo). Räystäs laserista,
            # kattotyyppi pelin arviona. Iso talo (monta korkeutta) on tasakatto p60:llä alla.
            roof = "unknown"
            eave = float(np.percentile(z, 30))
            ridge = float(np.percentile(z, 90))
        elif roof == "flat":
            eave = float(np.percentile(z, 60))  # porrastetussa talossa välikorkeus; tasakatolla laitteet eivät nosta
            ridge = eave
        stats[roof] += 1
        b["ez"] = round(eave, 1)
        b["rz"] = round(max(ridge, eave), 1)
        b["lroof"] = roof
        b["lridge"] = ridge_ax
        b["ln"] = int(len(z))
    print("laser: korkeus %d talolle / %d, katot %s" % (sum(stats.values()), len(buildings), stats))


def area(p):
    a = 0.0
    for i in range(len(p)):
        x0, z0 = p[i]
        x1, z1 = p[(i + 1) % len(p)]
        a += x0 * z1 - x1 * z0
    return a / 2.0


def centroid(p):
    return (sum(q[0] for q in p) / len(p), sum(q[1] for q in p) / len(p))


def inside(p, x, z):
    c = False
    j = len(p) - 1
    for i in range(len(p)):
        if (p[i][1] > z) != (p[j][1] > z) and x < (p[j][0] - p[i][0]) * (z - p[i][1]) / (p[j][1] - p[i][1]) + p[i][0]:
            c = not c
        j = i
    return c


def year(s):
    try:
        return int(str(s)[:4])
    except ValueError:
        return None


class Dem:
    """MML-lehtien mosaiikki numpy-taulukkona (tifffile), näytteistys paikallisesta kehyksestä."""

    def __init__(self, folder, sheets):
        import tifffile
        self.sheets = []
        for s in sheets:
            with tifffile.TiffFile(os.path.join(folder, s + ".tif")) as tf:
                pg = tf.pages[0]
                tie = pg.tags["ModelTiepointTag"].value
                arr = pg.asarray().astype(np.float32)
                self.sheets.append((tie[3], tie[4], arr))
                print("lehti %s E %d N %d %s" % (s, tie[3], tie[4], arr.shape))

    def at(self, e, n):
        for e0, n0, a in self.sheets:
            fi, fj = (e - e0 - 1.0) / 2.0, (n0 - 1.0 - n) / 2.0
            i, j = math.floor(fi), math.floor(fj)
            if 0 <= i < a.shape[1] - 1 and 0 <= j < a.shape[0] - 1:
                tx, ty = fi - i, fj - j
                v = (a[j, i] * (1 - tx) + a[j, i + 1] * tx) * (1 - ty) + (a[j + 1, i] * (1 - tx) + a[j + 1, i + 1] * tx) * ty
                if v > -100:
                    return float(v)
        # Lehtien sauma (2 m kaista viimeisen ja seuraavan lehden ensimmäisen pikselin välissä): kummankaan lehden
        # sisäalue ei kelpaa, joten ennen tuli NaN ja koko kartan keskiarvo (146,2 m sarake x 156 ja rivi z -272,
        # laservertailu 2026). Nyt reunapikseleistä rajattu interpolointi kaikista lehdistä, joiden reunalla piste on.
        vals = []
        for e0, n0, a in self.sheets:
            fi, fj = (e - e0 - 1.0) / 2.0, (n0 - 1.0 - n) / 2.0
            if -1.0 <= fi <= a.shape[1] and -1.0 <= fj <= a.shape[0]:
                i = min(max(int(round(fi)), 0), a.shape[1] - 1)
                j = min(max(int(round(fj)), 0), a.shape[0] - 1)
                if a[j, i] > -100:
                    vals.append(float(a[j, i]))
        if vals:
            return sum(vals) / len(vals)
        return float("nan")

    def local(self, x, z):
        lat = LAT0 - z / M_PER_DEG
        lon = LON0 + x / (math.cos(LAT0 * math.pi / 180.0) * M_PER_DEG)
        e, n = tm35(lat, lon)
        return self.at(e, n)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lehdet", required=True)
    ap.add_argument("--osm", required=True)
    ap.add_argument("--osm-lisa", nargs="*", default=[])
    ap.add_argument("--sheets", nargs="+", default=["Q5214D", "Q5214F", "Q5223C", "Q5223E"])
    ap.add_argument("--laser", default="", help="kansio, jossa laserkeilauksen .laz-ruudut (talojen korkeudet)")
    ap.add_argument("--laser-vanha", default="", help="kansio, jossa purkuja edeltävän laserin ruudut (puretut talot)")
    ap.add_argument("--sailyta", default="", help="kansio, jossa edellinen kartta.json ja maasto.bin: samat talot ja vanhan "
                    "ruudukon maasto pidetään sellaisinaan (laajennus ei muuta jo tarkistettua aluetta)")
    a = ap.parse_args()

    d = Data()
    for p in [a.osm] + a.osm_lisa:
        d.read(p)
    print("solmuja %d, teitä %d, relaatioita %d" % (len(d.node), len(d.way), len(d.rel)))

    x0, z0 = local(BBOX[3], BBOX[0])
    x1, z1 = local(BBOX[1], BBOX[2])
    x0, z0 = math.ceil(x0 / CELL) * CELL, math.ceil(z0 / CELL) * CELL
    nx = int((x1 - x0) / CELL)
    nz = int((z1 - z0) / CELL)
    print("ruudukko %d x %d (%g m), x %.0f..%.0f, z %.0f..%.0f" % (nx, nz, CELL, x0, x0 + (nx - 1) * CELL, z0, z0 + (nz - 1) * CELL))

    # --- Maankäyttö rasterina (PIL, ruutu = näytepiste) ----------------------------------------------------
    img = Image.new("L", (nx, nz), CODES["yard"])
    dr = ImageDraw.Draw(img)

    def px(p):
        return [((q[0] - x0) / CELL, (q[1] - z0) / CELL) for q in p]

    def fill(p, code):
        if len(p) >= 3:
            dr.polygon(px(p), fill=code)

    def area_code(t):
        if t.get("natural") in ("wood", "scrub") or t.get("landuse") == "forest":
            return "forest"
        if t.get("landuse") in ("grass", "meadow", "cemetery", "flowerbed", "recreation_ground", "village_green") \
                or t.get("leisure") in ("park", "garden", "playground") or t.get("natural") in ("shrubbery", "grassland"):
            return "grass"
        if t.get("leisure") in ("pitch", "track", "stadium"):
            return "gravel"
        if t.get("landuse") in ("commercial", "retail", "industrial") or t.get("amenity") in ("parking", "marketplace") \
                or t.get("highway") == "pedestrian" or t.get("area:highway") or t.get("place") == "square":
            return "paved"
        if t.get("landuse") == "railway":
            return "rail"
        return None

    # Järjestys: laajat ensin, tarkemmat päälle (iso ala ensin).
    areas = []
    for w in d.way.values():
        t = w["tag"]
        if len(w["nd"]) > 3 and w["nd"][0] == w["nd"][-1]:
            c = area_code(t)
            if c:
                areas.append((abs(area(d.pts(w["nd"]))), c, d.pts(w["nd"])))
    for r in d.rel.values():
        if r["tag"].get("type") != "multipolygon":
            continue
        c = area_code(r["tag"])
        if c:
            for ring in r["rings_o"] if "rings_o" in r else d.rings(r, "outer"):
                areas.append((abs(area(d.pts(ring))), c, d.pts(ring)))
    for _, c, p in sorted(areas, key=lambda e: -e[0]):
        fill(p, CODES[c])
    bus = bus_station(d)
    if bus:
        fill(bus["yard"], CODES["paved"])

    # Vedet: ulkorenkaat vedeksi, sisärenkaat (saaret) takaisin maaksi.
    water_polys = []
    for w in d.way.values():
        t = w["tag"]
        if (t.get("natural") == "water" or t.get("waterway") == "riverbank") and w["nd"][0] == w["nd"][-1]:
            water_polys.append(("outer", d.pts(w["nd"]), t.get("name", "")))
    for r in d.rel.values():
        t = r["tag"]
        if t.get("type") == "multipolygon" and (t.get("natural") == "water" or t.get("water")):
            for role in ("outer", "inner"):
                for ring in d.rings(r, role):
                    p = d.pts(ring)
                    xs = [q[0] for q in p]
                    zs = [q[1] for q in p]
                    if max(xs) < x0 - 200 or min(xs) > x1 + 200 or max(zs) < z0 - 200 or min(zs) > z1 + 200:
                        continue
                    water_polys.append((role, p, t.get("name", "")))
    for role, p, _ in sorted(water_polys, key=lambda e: e[0] != "outer"):
        fill(p, CODES["water"] if role == "outer" else CODES["grass"])

    # Radat: ratapiha soraksi 5 m leveydeltä.
    for w in d.way.values():
        t = w["tag"]
        if t.get("railway") == "rail" and t.get("bridge") != "yes":
            dr.line(px(d.pts(w["nd"])), fill=CODES["rail"], width=max(1, int(round(5.0 / CELL))))

    codes = np.array(img, dtype=np.uint8)

    # --- Korkeudet -----------------------------------------------------------------------------------------
    dem = Dem(a.lehdet, a.sheets)
    h = np.zeros((nz, nx), dtype=np.float32)
    for j in range(nz):
        z = z0 + j * CELL
        for i in range(nx):
            h[j, i] = dem.local(x0 + i * CELL, z)
    bad = np.isnan(h)
    if bad.any():
        h[bad] = np.nanmean(h)
        print("korkeusmallin aukkoja %d" % int(bad.sum()))
    water = codes == CODES["water"]
    # Vedenpinta: mallin tasoitettu pinta vesiruuduissa (koskissa ja padoilla porras on oikea), mediaani 5 x 5
    # vesinaapureista; rannan maaruutuihin lähimmän vesiruudun pinta (pinta jatkuu hieman rannan alle).
    wl = np.full((nz, nx), -1000.0, dtype=np.float32)
    js, is_ = np.nonzero(water)
    for j, i in zip(js, is_):
        jj = slice(max(0, j - 2), j + 3)
        ii = slice(max(0, i - 2), i + 3)
        blk = h[jj, ii][water[jj, ii]]
        wl[j, i] = float(np.median(blk))
    for _ in range(2):
        nb = wl.copy()
        for dj, di in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)):
            sh = np.roll(np.roll(wl, dj, 0), di, 1)
            nb = np.where((nb < -999) & (sh > -999), sh, nb)
        wl = nb
    ground = h.copy()
    ground[water] = wl[water] - WATER_DEPTH
    # Ranta: vesiruudun naapuri ei saa olla pinnan alla (muuten maa kuultaa veden läpi tai vesi tulvii kadulle).
    shore = (~water) & (wl > -999)
    ground[shore] = np.maximum(ground[shore], wl[shore] + 0.15)
    # Linja-autoaseman piha oli tasainen asfalttikenttä: korkeusmallissa (2020-luku) on uudisrakennuksen kaivanto.
    # Pihan ja hallin ruuduille taso, joka sovitetaan pienimmän neliösumman mukaan mallin pisteisiin (kuopat pois),
    # ja yhden ruudun reunus puoliksi tasoon.
    if bus:
        mimg = Image.new("L", (nx, nz), 0)
        mdr = ImageDraw.Draw(mimg)
        mdr.polygon(px(bus["yard"]), fill=255)
        mdr.polygon(px(bus["hall"]), fill=255)
        mask = np.array(mimg) > 0
        js, is_ = np.nonzero(mask)
        hv = h[js, is_]
        ok = hv > float(np.median(hv)) - 0.6
        A = np.stack([np.ones(int(ok.sum())), is_[ok] * CELL, js[ok] * CELL], axis=1)
        coef, *_ = np.linalg.lstsq(A, hv[ok], rcond=None)
        jj, ii = np.mgrid[0:nz, 0:nx]
        plane = (coef[0] + coef[1] * ii * CELL + coef[2] * jj * CELL).astype(np.float32)
        rim = np.zeros_like(mask)
        for dj, di in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)):
            rim |= np.roll(np.roll(mask, dj, 0), di, 1)
        rim &= ~mask & ~water
        ground[rim] = (ground[rim] + plane[rim]) / 2.0
        ground[mask] = plane[mask]
        print("linja-autoaseman piha: %d ruutua tasoon %.2f..%.2f m" % (int(mask.sum()), float(plane[mask].min()), float(plane[mask].max())))

    # Laajennus (2026-12, --sailyta): vanhan ruudukon rivit edellisestä leivoksesta. Nykyinen koodi ei toista vanhaa
    # leivosta tarkalleen (lehtisaumat luetaan nyt korkeusmallista, kajaani_saumat.py korjasi ne naapureista), joten
    # tarkistettu alue pidetään ennallaan ja vain uudet rivit tulevat tästä ajosta.
    if a.sailyta:
        raw = open(os.path.join(a.sailyta, "maasto.bin"), "rb").read()
        onx, onz, ox0, oz0, _ = struct.unpack("<IIfff", raw[4:24])
        assert (onx, ox0, oz0) == (nx, x0, z0) and onz <= nz, "vanha ruudukko ei ole uuden alkuosa"
        on = onx * onz
        ground[:onz] = np.frombuffer(raw[24:24 + 4 * on], "<f4").reshape(onz, onx)
        wl[:onz] = np.frombuffer(raw[24 + 4 * on:24 + 8 * on], "<f4").reshape(onz, onx)
        print("säilytetty maasto: %d / %d riviä edellisestä leivoksesta" % (onz, nz))
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "maasto.bin"), "wb") as fh:
        fh.write(b"KAJ1")
        fh.write(struct.pack("<IIfff", nx, nz, x0, z0, CELL))
        fh.write(ground.astype("<f4").tobytes())
        fh.write(wl.astype("<f4").tobytes())
        fh.write(codes.tobytes())

    # --- Kohteet --------------------------------------------------------------------------------------------
    def in_box(p, m=0.0):
        return any(x0 - m <= q[0] <= x1 + m and z0 - m <= q[1] <= z1 + m for q in p)

    roads, rails, buildings, platforms, parkings, squares, barriers, dropped = [], [], [], [], [], [], [], []
    for w in d.way.values():
        t = w["tag"]
        p = d.pts(w["nd"])
        if len(p) < 2 or not in_box(p, 50):
            continue
        hw = t.get("highway")
        if int(w["id"]) in DROP_WAYS_90S:
            continue
        if int(w["id"]) in PEDESTRIAN_90S and hw == "pedestrian":
            hw = "residential"
        if hw in ROAD_W and ROAD_W[hw] > 0 and t.get("area") != "yes" and t.get("tunnel") not in ("yes", "building_passage"):
            w_m = ROAD_W[hw]
            try:
                w_m = float(t.get("width", w_m))
            except ValueError:
                pass
            roads.append({"id": int(w["id"]), "type": hw, "name": t.get("name", ""), "w": w_m,
                          "bridge": 1 if t.get("bridge") in ("yes", "viaduct") else 0, "layer": int(t.get("layer", 0) or 0)
                          if str(t.get("layer", "0")).lstrip("-").isdigit() else 0,
                          "foot": 1 if hw in ("footway", "cycleway", "path", "steps", "pedestrian", "track", "bridleway") else 0,
                          "pts": pl(p)})
        elif int(w["id"]) in SQUARE_TO_PARKING:
            parkings.append({"id": int(w["id"]), "pts": pl(p)})
        elif hw == "pedestrian" and t.get("area") == "yes" or t.get("place") == "square" or t.get("amenity") == "marketplace":
            squares.append({"id": int(w["id"]), "name": t.get("name", ""), "market": 1 if t.get("amenity") == "marketplace" else 0,
                            "pts": pl(p)})
        if t.get("railway") == "rail":
            rails.append({"id": int(w["id"]), "service": t.get("service", ""), "bridge": 1 if t.get("bridge") == "yes" else 0,
                          "name": t.get("name", ""), "pts": pl(p)})
        if t.get("railway") == "platform" or (t.get("public_transport") == "platform" and t.get("train") == "yes"):
            platforms.append({"id": int(w["id"]), "ref": t.get("ref", ""), "closed": 1 if w["nd"][0] == w["nd"][-1] else 0, "pts": pl(p)})
        if t.get("amenity") == "parking" and w["nd"][0] == w["nd"][-1] and t.get("parking") != "underground" \
                and int(w["id"]) not in DROP_PARKINGS:
            parkings.append({"id": int(w["id"]), "pts": pl(p)})
        if t.get("barrier") in ("fence", "wall", "hedge", "retaining_wall"):
            barriers.append({"type": t["barrier"], "pts": pl(p)})
        if "building" in t and w["nd"][0] == w["nd"][-1] and len(p) >= 4:
            if t["building"] in ("roof", "canopy") and t.get("name") is None:
                kind = "roof"
            else:
                kind = t["building"]
            y = year(t.get("start_date", ""))
            reason = DROP_BUILDINGS.get(int(w["id"]))
            if reason is None and y is not None and y > 1999:
                reason = "start_date %d" % y
            name = t.get("name", "")
            if reason is None and any(s in name for s in DROP_NAMES):
                reason = "nimi " + name
            if reason:
                dropped.append([int(w["id"]), name, reason, pl(p[:-1])])  # pohja: kajaani_puut.py rajaa katon pois
                continue
            lv = t.get("building:levels")
            try:
                lv = float(lv) if lv else 0
            except ValueError:
                lv = 0
            ht = 0.0
            try:
                ht = float(t.get("height", "0").replace("m", ""))
            except ValueError:
                pass
            buildings.append({"id": int(w["id"]), "type": kind, "name": name, "levels": lv, "height": ht,
                              "roof": t.get("roof:shape", ""), "amenity": t.get("amenity", ""), "shop": t.get("shop", ""),
                              "addr": (t.get("addr:street", "") + " " + t.get("addr:housenumber", "")).strip(),
                              "pts": pl(p[:-1])})
    if bus:
        buildings.append({"id": BUS_ID, "type": "bus_station", "name": "Linja-autoasema", "levels": 1, "height": 0.0,
                          "roof": "flat", "amenity": "bus_station", "shop": "", "addr": "Sammonkatu 14", "pts": pl(bus["hall"])})
        parkings.append({"id": BUS_ID, "bus": 1, "pts": pl(bus["yard"] + bus["yard"][:1])})
    buildings = split_buildings(d, buildings)

    def ground_at(x, z):
        fx = min(max((x - x0) / CELL, 0.0), nx - 1.001)
        fz = min(max((z - z0) / CELL, 0.0), nz - 1.001)
        i, j = int(fx), int(fz)
        u, w = fx - i, fz - j
        return float((ground[j, i] * (1 - u) + ground[j, i + 1] * u) * (1 - w) + (ground[j + 1, i] * (1 - u) + ground[j + 1, i + 1] * u) * w)
    if a.laser:
        laser_heights(a.laser, [b for b in buildings if b["id"] != BUS_ID], (x0, z0, x1, z1), ground_at)
    # Puretut 90-luvun talot (tools/kartta/kajaani_puretut.py): pohja purkua edeltävästä laserista, korkeudet ja
    # kattotyyppi samasta (--laser-vanha) kuten muilla taloilla. Ennen vanhinta laseria puretut ("laser": "ei", pohja
    # ilmakuvasta 1987): räystäs kuvasta mitatusta korkeudesta ("korkeus" m maasta), tasakatto.
    pur = os.path.join(OUT, "puretut.json")
    if os.path.exists(pur):
        restored, old = [], []
        for r in json.load(open(pur))["buildings"]:
            rb = {"id": int(r["id"]), "type": r.get("type", "yes"), "name": r["name"], "levels": 0, "height": 0.0, "roof": "",
                  "amenity": "", "shop": "", "addr": r["addr"], "pts": r["pts"]}
            if r.get("laser", "vanha") == "ei":
                g = min(ground_at(p[0], p[1]) for p in r["pts"])
                rb.update({"ez": round(g + float(r["korkeus"]), 1), "rz": round(g + float(r["korkeus"]), 1), "lroof": "flat",
                           "lridge": 0, "ln": 0})
            else:
                old.append(rb)
            restored.append(rb)
        if a.laser_vanha:
            laser_heights(a.laser_vanha, old, (x0, z0, x1, z1), ground_at)
        buildings += restored
        print("puretut talot palautettu: %s" % ", ".join("%s %s" % (b["addr"], b.get("lroof", "")) for b in restored))
    if a.sailyta:  # samat talot edellisestä leivoksesta (laserkorkeudet ja jaot ennallaan), uudet tästä ajosta
        prev = {b["id"]: b for b in json.load(open(os.path.join(a.sailyta, "kartta.json"), encoding="utf-8"))["buildings"]}
        n_keep = sum(1 for b in buildings if b["id"] in prev)
        buildings = [prev.get(b["id"], b) for b in buildings]
        print("säilytetty talot: %d, uudet %d" % (n_keep, len(buildings) - n_keep))
    buildings, roads = kajaani_kujat.korjaa(buildings, roads)  # Luotikujan ja City-käytävän korttelit kantakartasta
    # Puut ja nimetyt pisteet (nimiä ei näytetä peliin sellaisenaan: nykyiset liikkeet eivät ole 90-luvulta).
    trees, pois = [], []
    for nid, t in d.node_tag.items():
        q = d.node.get(nid)
        if q is None or not (x0 <= q[0] <= x1 and z0 <= q[1] <= z1):
            continue
        if t.get("natural") == "tree":
            trees.append([r1(q[0]), r1(q[1])])
        elif t.get("name") and (t.get("tourism") or t.get("historic") or t.get("amenity") in ("place_of_worship", "townhall", "theatre")):
            pois.append({"name": t["name"], "kind": t.get("tourism") or t.get("historic") or t.get("amenity"), "p": [r1(q[0]), r1(q[1])]})
    # Rakennusten ulkopuoliset nimetyt rakennukset (rauniot: Kajaanin linna on building=ruins).
    station = next((b for b in buildings if b["type"] == "train_station"), None)
    out = {
        "source": "OpenStreetMap (ODbL) ja MML korkeusmalli 2 m (CC BY 4.0, lehdet %s). Origo Kajaanin rautatieasema "
                  "%.7f N %.7f E; x itaan, z etelaan, metreja. Tehty: tools/kartta/kajaani.py." % (" ".join(a.sheets), LAT0, LON0),
        "origin": [LAT0, LON0], "grid": [x0, z0, CELL, nx, nz],
        "station_id": station["id"] if station else 0,
        "roads": roads, "rails": rails, "buildings": buildings, "platforms": platforms, "parkings": parkings,
        "squares": squares, "barriers": barriers, "trees": trees, "pois": pois, "dropped": dropped,
    }
    with open(os.path.join(OUT, "kartta.json"), "w", encoding="utf-8", newline="") as fh:
        json.dump(out, fh, ensure_ascii=False, separators=(",", ":"))
    # Kartan kuva (tutka ja paperikartta, scripts/minimap.gd ja paper_map.gd): 1 px = 1 m ruudukon alueelta.
    pal = np.array([[120, 160, 96], [160, 200, 120], [214, 206, 178], [186, 182, 172], [110, 160, 210], [160, 150, 140],
                    [210, 186, 140]], np.uint8)
    W, H = int((nx - 1) * CELL), int((nz - 1) * CELL)
    base = Image.fromarray(pal[codes]).resize((W, H), Image.NEAREST)
    md = ImageDraw.Draw(base)

    def mp(p):
        return [(q[0] - x0, q[1] - z0) for q in p]
    for r in sorted(roads, key=lambda e: e["w"]):
        col = (255, 250, 236) if not r["foot"] else (232, 222, 200)
        if not r["foot"]:
            md.line(mp(r["pts"]), fill=(120, 110, 96), width=max(1, int(round(r["w"]))) + 2)
        md.line(mp(r["pts"]), fill=col, width=max(1, int(round(r["w"]))))
    for b in buildings:
        md.polygon(mp(b["pts"]), fill=(176, 104, 88), outline=(110, 60, 50))
    for r in rails:
        md.line(mp(r["pts"]), fill=(50, 44, 40), width=3)
    for p in platforms:
        md.line(mp(p["pts"]), fill=(120, 120, 120), width=4)
    base.save(os.path.join(OUT, "kartta.png"))

    cnt = {k: len(v) for k, v in out.items() if isinstance(v, list)}
    print("kohteet", cnt)
    print("vesiruutuja %d, vedenpinta %.2f..%.2f" % (int(water.sum()), float(wl[water].min()), float(wl[water].max())))
    print("kirjoitettu", OUT)


if __name__ == "__main__":
    main()
