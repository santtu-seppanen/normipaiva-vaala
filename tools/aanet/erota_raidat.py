"""Erottaa pelin biiseistä laulun, basson, rummut ja muut soittimet Demucsilla (htdemucs).

Käyttö: RAIDAT=kansio/ python3 tools/aanet/erota_raidat.py [vaala pihalla rasva ysari alku]
Tarvitsee: pip install demucs soundfile, ffmpeg. sovitin.py ja rakenna_humppa.py lukevat raidat samasta kansiosta.
"""
import os
import subprocess
import sys

import numpy as np
import soundfile as sf
import torch
from demucs.apply import apply_model
from demucs.pretrained import get_model

JUURI = os.environ.get("PELI", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
RAIDAT = os.environ.get("RAIDAT", "raidat/")
SR = 44100
BIISIT = {
    "vaala": "normipaiva.mp3",
    "pihalla": "tanssit/pihalla_tavataan.mp3",
    "rasva": "tanssit/rasvanappi.mp3",
    "ysari": "kuulokkeet/00_Normipaiva_90s.mp3",
    "alku": "normipaiva_alkuperainen.mp3",
}


def erota(malli, nimi):
    komento = ["ffmpeg", "-v", "error", "-i", os.path.join(JUURI, "assets/music", BIISIT[nimi]),
               "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"]
    x = np.frombuffer(subprocess.run(komento, capture_output=True, check=True).stdout, np.float32)
    w = torch.from_numpy(x.reshape(-1, 2).T.copy())
    r = w.mean(0)
    with torch.no_grad():
        o = apply_model(malli, ((w - r.mean()) / r.std())[None], shifts=0, split=True, overlap=.15)[0]
    o = o * r.std() + r.mean()
    for i, osa in enumerate(malli.sources):
        sf.write(os.path.join(RAIDAT, f"{nimi}_{osa}.wav"), o[i].T.numpy(), SR, subtype="FLOAT")


if __name__ == "__main__":
    os.makedirs(RAIDAT, exist_ok=True)
    m = get_model("htdemucs")
    m.eval()
    for n in sys.argv[1:] or BIISIT:
        erota(m, n)
        print(n)
