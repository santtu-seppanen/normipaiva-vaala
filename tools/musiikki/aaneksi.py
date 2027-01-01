"""Savella.py:n musiikkitokenit ääneksi suorittimella (DiT ja äänen purku): <kansio>/*.json -> .wav (48 kHz stereo).
Käyttö: python aaneksi.py <kansio> <mallit> [--luonnos]. Purku on täydellä tarkkuudella (f32). --luonnos purkaa bf16:lla noin
kaksi kertaa nopeammin, mutta kohina on vain n. 30 dB musiikin alla ja kuuluu rätinänä: ei peliin meneviin biiseihin."""
import json, sys, time
from pathlib import Path
import numpy as np, torch, soundfile as sf
import nopea  # noqa: F401  nopea tilapäivitys ennen mallin latausta
from acemusic.backend.pytorch.dit import AceMusicFlashDiT
from acemusic.backend.pytorch.audio_decoder import AceMusicFlashAudioDecoder
torch.set_num_threads(4)
kansio, mallit = Path(sys.argv[1]), Path(sys.argv[2])
dit = AceMusicFlashDiT(mallit / "dit", "cpu"); dek = AceMusicFlashAudioDecoder(mallit / "decoder", "cpu")
dek.model.to(memory_format=torch.channels_last)
dek.chunk = 192  # verkko on pelkkää konvoluutiota: isompi pala = vähemmän limityksen laskemista kahdesti
print("mallit ladattu", flush=True)
for p in sorted(kansio.glob("*.json")):
    if p.with_suffix(".wav").exists(): continue
    d = json.loads(p.read_text()); t0 = time.time()
    with torch.inference_mode():
        lat, m = dit.generate(d["music_tokens"], d["condition"], torch.zeros(0, 128), seed=d["seed"], redo=0, steps=15, scale=1.0, sampler="ab3", full_context=True)
        t1 = time.time(); np.save(p.with_suffix(".npy"), lat.float().numpy())
        with torch.autocast("cpu", torch.bfloat16, enabled="--luonnos" in sys.argv): a = dek.decode(lat).float().numpy()
    sf.write(p.with_suffix(".wav"), a, 48000, subtype="FLOAT")
    print(f"{p.stem}: {len(a) / 48000:.1f} s ääntä, DiT {t1 - t0:.0f} s, dekooderi {time.time() - t1:.0f} s, huippu {np.abs(a).max():.2f}", flush=True)
