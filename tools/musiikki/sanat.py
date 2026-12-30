"""Kuinka selvästi laulu erottuu: puheentunnistus (Whisper large-v3-turbo) ja kuinka moni säe löytyy siitä.
Käyttö: python sanat.py biisit.json <whisper-kansio> <biisi_oN.wav...>"""
import json, re, sys, time
from pathlib import Path
import soundfile as sf, torch
from scipy.signal import resample_poly
from transformers import WhisperForConditionalGeneration, WhisperProcessor
torch.set_num_threads(4)
RAJA = 0.4  # säe on kuultu, jos enintään 40 % sen merkeistä on väärin (tunnistus tekee laulussa itsekin virheitä)


def norm(t):
    return re.sub(r"[^a-zåäö]", "", t.lower())


def paras_kohta(sae, teksti):
    """Säkeen pienin merkkivirhe missä tahansa tekstin kohdassa (Sellers)."""
    d = [0] * (len(teksti) + 1)
    for i, x in enumerate(sae, 1):
        e, d[0] = d[0], i
        for j, y in enumerate(teksti, 1):
            e, d[j] = d[j], min(d[j] + 1, d[j - 1] + 1, e + (x != y))
    return min(d) / len(sae)


def tunnista(polku, pr, mo, pala=16):
    a, sr = sf.read(polku, dtype="float32", always_2d=True); a = resample_poly(a.mean(1), 16000, sr).astype("float32")
    osat = [a[i:i + (pala + 8) * 16000] for i in range(0, max(1, len(a) - 32000), pala * 16000)]  # 8 s limitystä: säe mahtuu aina kokonaan johonkin palaan
    f = pr(osat, sampling_rate=16000, return_tensors="pt").input_features.to(torch.bfloat16)
    with torch.inference_mode():
        g = mo.generate(f, language="fi", task="transcribe", num_beams=1, max_new_tokens=220, no_repeat_ngram_size=6)
    return pr.batch_decode(g, skip_special_tokens=True)


if __name__ == "__main__":
    pr = WhisperProcessor.from_pretrained(sys.argv[2]); mo = WhisperForConditionalGeneration.from_pretrained(sys.argv[2], dtype=torch.bfloat16).eval()
    sanat = {q["nimi"]: q["lyrics"] for q in json.loads(Path(sys.argv[1]).read_text())}
    for w in map(Path, sys.argv[3:]):
        t0 = time.time(); osat = tunnista(w, pr, mo); t = norm("".join(osat))
        s = list(dict.fromkeys(r.strip() for r in sanat[w.stem.rsplit("_o", 1)[0]].split("\n") if len(norm(r)) > 8 and not r.startswith("[")))
        v = [(paras_kohta(norm(r), t), r) for r in s]; ohi = ["%s (%.0f %%)" % (r, 100 * e) for e, r in v if e > RAJA]
        print(f"{w.stem}: {len(s) - len(ohi)}/{len(s)} säettä kuultu, keskivirhe {100 * sum(e for e, _ in v) / len(v):.0f} % ({time.time() - t0:.0f} s)", flush=True)
        print("   ei kuultu:", "; ".join(ohi) or "-"); w.with_suffix(".txt").write_text("\n".join(osat))
