"""Kuinka selvästi laulu erottuu: puheentunnistus (Whisper large-v3-turbo) ja vertailu sanoihin. Käyttö: python sanat.py biisit.json <whisper-kansio> <wav...>"""
import json, re, sys, time
from pathlib import Path
import soundfile as sf, torch
from scipy.signal import resample_poly
from transformers import WhisperForConditionalGeneration, WhisperProcessor
torch.set_num_threads(4)
M = sys.argv[2]
pr = WhisperProcessor.from_pretrained(M); mo = WhisperForConditionalGeneration.from_pretrained(M, dtype=torch.bfloat16).eval()
def norm(t): return re.sub(r"[^a-zåäö ]", " ", re.sub(r"\[[^\]]*\]", " ", t.lower()).replace("\n", " ")).split()
def etaisyys(a, b):
    d = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        e, d[0] = d[0], i
        for j, y in enumerate(b, 1): e, d[j] = d[j], min(d[j] + 1, d[j - 1] + 1, e + (x != y))
    return d[-1]
def tunnista(polku):
    a, sr = sf.read(polku, dtype="float32", always_2d=True); a = resample_poly(a.mean(1), 16000, sr).astype("float32")
    osat = [a[i:i + 480000] for i in range(0, max(1, len(a) - 16000), 480000)]
    f = pr(osat, sampling_rate=16000, return_tensors="pt").input_features.to(torch.bfloat16)
    with torch.inference_mode(): g = mo.generate(f, language="fi", task="transcribe", num_beams=1, max_new_tokens=200)
    return " ".join(pr.batch_decode(g, skip_special_tokens=True))
if __name__ == "__main__":
    sanat = {q["nimi"]: q["lyrics"] for q in json.loads(Path(sys.argv[1]).read_text())}
    for w in sys.argv[3:]:
        t0 = time.time(); t = tunnista(w); s = next(v for k, v in sanat.items() if Path(w).stem.rsplit("_o", 1)[0] == k)
        A, B = "".join(norm(s)), "".join(norm(t))
        print(f"{Path(w).stem}: merkkivirhe {100 * etaisyys(A, B) / len(A):.0f} % ({time.time() - t0:.0f} s)\n   {t.strip()}", flush=True)
        Path(w).with_suffix(".txt").write_text(t)
