"""Laulun karheus: erota laulu (Demucs) ja mittaa soinnillisten kohtien epäharmonisuus. karheus.py <wav> <alku> <loppu> [tallenna.wav]
Mittapuu: hyväksi kuultu Kauppa-auto 0,95 ja 7 %, hylätty rätisevä humppa 0,77 ja 28 %. Mallin polku: ympäristömuuttuja DEMUCS."""
import os, sys
import numpy as np, torch, soundfile as sf
from scipy.signal import resample_poly
torch.set_num_threads(int(os.environ.get("OMP_NUM_THREADS", 4)))
from demucs.states import load_model
from demucs.apply import apply_model
m = load_model(os.environ.get("DEMUCS", "mallit/demucs/955717e8-8726e21a.th")).eval()
def laulu(w, a, b):
    x = sf.read(w, dtype="float32", start=int(a * 48000), stop=int(b * 48000))[0]; x = resample_poly(x, 147, 160).astype("float32"); s = x.std()
    with torch.inference_mode(): y = apply_model(m, torch.tensor(x.T / s)[None], shifts=0, overlap=0.1)[0]
    return y[m.sources.index("vocals")].numpy().T * s
def karheus(v, sr=44100, n=2048, h=441):
    """Joka kehykselle soinnin harmonisuus (autokorrelaation huippu 80–500 Hz, 1 = puhdas sointi) ja taso."""
    x = v.mean(1); o = []
    for i in range(0, len(x) - n, h):
        y = x[i:i + n] * np.hanning(n); e = np.sqrt((y ** 2).mean()); A = np.fft.irfft(np.abs(np.fft.rfft(y, 2 * n)) ** 2)[:n]; W = np.fft.irfft(np.abs(np.fft.rfft(np.hanning(n), 2 * n)) ** 2)[:n]
        r = A / (W / W[0] + 1e-3) / (A[0] + 1e-12); o.append((r[88:551].max(), e))
    return np.array(o)
if __name__ == "__main__":
    a, b = float(sys.argv[2]), float(sys.argv[3]); v = laulu(sys.argv[1], a, b); k = karheus(v); t = a + np.arange(len(k)) * .01
    aani = k[:, 1] > .3 * np.percentile(k[:, 1], 90); print(sys.argv[1].split("/")[-1], "harmonisuus: mediaani %.2f, alin neljännes %.2f, karheita (<0,6) %.0f %%" % (np.median(k[aani, 0]), np.percentile(k[aani, 0], 25), 100 * (k[aani, 0] < .6).mean()))
    print("  sekunneittain:", " ".join("%d:%.2f" % (s, np.median(k[(t >= s) & (t < s + 1) & aani, 0])) for s in range(int(a), int(b)) if ((t >= s) & (t < s + 1) & aani).sum() > 20))
    if len(sys.argv) > 4: sf.write(sys.argv[4], v, 44100)
