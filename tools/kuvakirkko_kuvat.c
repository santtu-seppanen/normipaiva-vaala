/* Paltaniemen kuvakirkon maalaukset valokuvista tekstuureiksi (assets/paltaniemi/m_*.jpg, tools/kuvakirkko_kuvat.sh ajaa tämän).
   kuvat <kuva.ppm> <ulos.ppm> <leveys> <korkeus> <8 lukua: YV YO AO AV lähteen pikseleinä> [valinnat]
     valo=<ppm>,<8 lukua>  toinen kuva samasta maalauksesta: siitä otetaan tasainen valaistus (matalat taajuudet), kuvasta yksityiskohdat
     maski=x,y,x,y,...     monikulmio (0..1 ulostulossa), jonka ulkopuoli on valkoista lautaa; voi olla useita
     reuna=<px>            maskin reunan pehmennys
     valko=0               ei valkotasapainoa (alttaritaulu)
     poista=x0,y0,x1,y1,r  ohut naru pois (0..1 ulostulossa)
     tumma=<0..1>          valkean kynnys: tätä vaaleampi harmaa on puhdasta lautaa
     kirkasta=x,y,rx,ry,g  varjot auki pehmeässä soikiossa (0..1 ulostulossa), g = gamma (alle 1)
   Kuva suoristetaan homografialla, laudoituksen valkoiseen sovitetaan toisen asteen pinta kanavittain ja kuva jaetaan sillä: tulos on
   heijastuskerroin valkoiseen lautaan nähden, ja peli kertoo sillä oman lautapintansa. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { int w, h; float *d; } Kuva;

static float lin(float s) { return s <= 0.04045f ? s / 12.92f : powf((s + 0.055f) / 1.055f, 2.4f); }
static float srgb(float l) { return l <= 0.0031308f ? l * 12.92f : 1.055f * powf(l, 1.0f / 2.4f) - 0.055f; }

static Kuva lue(const char *p) {
	Kuva k; int m;
	FILE *f = fopen(p, "rb");
	if (!f || fscanf(f, "P6 %d %d %d", &k.w, &k.h, &m) != 3) { fprintf(stderr, "ei aukea: %s\n", p); exit(1); }
	fgetc(f);
	size_t n = (size_t)k.w * k.h * 3;
	unsigned char *b = malloc(n);
	if (fread(b, 1, n, f) != n) { fprintf(stderr, "kesken: %s\n", p); exit(1); }
	fclose(f);
	k.d = malloc(n * sizeof(float));
	for (size_t i = 0; i < n; i++) k.d[i] = lin(b[i] / 255.0f);
	free(b);
	return k;
}

static int ratkaise(double *a, double *b, int n) { /* Gauss, a n*n */
	for (int i = 0; i < n; i++) {
		int p = i;
		for (int r = i + 1; r < n; r++) if (fabs(a[r * n + i]) > fabs(a[p * n + i])) p = r;
		if (fabs(a[p * n + i]) < 1e-14) return 0;
		for (int c = 0; c < n; c++) { double t = a[i * n + c]; a[i * n + c] = a[p * n + c]; a[p * n + c] = t; }
		double t = b[i]; b[i] = b[p]; b[p] = t;
		for (int r = 0; r < n; r++) if (r != i) {
			double k = a[r * n + i] / a[i * n + i];
			for (int c = i; c < n; c++) a[r * n + c] -= k * a[i * n + c];
			b[r] -= k * b[i];
		}
	}
	for (int i = 0; i < n; i++) b[i] /= a[i * n + i];
	return 1;
}

/* Homografia yksikköneliöstä (0,0)(1,0)(1,1)(0,1) lähteen nelikulmioon. */
static void homografia(const double *q, double *h) {
	double u[4] = {0, 1, 1, 0}, v[4] = {0, 0, 1, 1}, a[64] = {0};
	for (int i = 0; i < 4; i++) {
		double x = q[2 * i], y = q[2 * i + 1];
		double r1[8] = {u[i], v[i], 1, 0, 0, 0, -u[i] * x, -v[i] * x}, r2[8] = {0, 0, 0, u[i], v[i], 1, -u[i] * y, -v[i] * y};
		memcpy(a + 16 * i, r1, sizeof r1); memcpy(a + 16 * i + 8, r2, sizeof r2);
		h[2 * i] = x; h[2 * i + 1] = y;
	}
	ratkaise(a, h, 8);
}

static float cub(float t) { t = fabsf(t); return t < 1 ? 1.5f * t * t * t - 2.5f * t * t + 1 : t < 2 ? -0.5f * t * t * t + 2.5f * t * t - 4 * t + 2 : 0; }

static Kuva suorista(Kuva s, const double *q, int w, int h) {
	double m[8]; homografia(q, m);
	Kuva o = {w, h, calloc((size_t)w * h * 3, sizeof(float))};
	/* Pienennettäessä otetaan alinäytteitä */
	double kx = hypot(q[2] - q[0], q[3] - q[1]) / w, ky = hypot(q[6] - q[0], q[7] - q[1]) / h;
	int n = (int)ceil(fmax(1.0, fmax(kx, ky)));
	for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) for (int j = 0; j < n; j++) for (int i = 0; i < n; i++) {
		double u = (x + (i + 0.5) / n) / w, v = (y + (j + 0.5) / n) / h, d = m[6] * u + m[7] * v + 1;
		float sx = (m[0] * u + m[1] * v + m[2]) / d - 0.5f, sy = (m[3] * u + m[4] * v + m[5]) / d - 0.5f;
		int ix = floorf(sx), iy = floorf(sy);
		float c[3] = {0, 0, 0};
		for (int b = -1; b <= 2; b++) for (int a = -1; a <= 2; a++) {
			int px = ix + a, py = iy + b;
			px = px < 0 ? 0 : px >= s.w ? s.w - 1 : px; py = py < 0 ? 0 : py >= s.h ? s.h - 1 : py;
			float wt = cub(sx - (ix + a)) * cub(sy - (iy + b));
			for (int k = 0; k < 3; k++) c[k] += wt * s.d[3 * ((size_t)py * s.w + px) + k];
		}
		for (int k = 0; k < 3; k++) o.d[3 * ((size_t)y * w + x) + k] += fmaxf(c[k], 0) / (n * n);
	}
	return o;
}

static void sumenna(float *d, int w, int h, int ch, float sigma) { /* kolme laatikkosumennusta */
	int r = (int)(sigma * 1.0f + 0.5f); if (r < 1) return;
	int m = w > h ? w : h; float *t = malloc(m * sizeof(float));
	for (int kerta = 0; kerta < 3; kerta++) for (int suunta = 0; suunta < 2; suunta++) {
		int n = suunta ? h : w, e = suunta ? w : h;
		for (int j = 0; j < e; j++) for (int c = 0; c < ch; c++) {
			#define P(i) d[ch * (suunta ? (size_t)(i) * w + j : (size_t)j * w + (i)) + c]
			for (int i = 0; i < n; i++) t[i] = P(i);
			double s = 0; for (int i = -r; i <= r; i++) s += t[i < 0 ? 0 : i >= n ? n - 1 : i];
			for (int i = 0; i < n; i++) { P(i) = s / (2 * r + 1); int a = i - r, b = i + r + 1; s += t[b >= n ? n - 1 : b] - t[a < 0 ? 0 : a]; }
			#undef P
		}
	}
	free(t);
}

static int luvut(const char *s, double *o, int max) { int n = 0; char *e; while (n < max && *s) { o[n++] = strtod(s, &e); s = *e == ',' ? e + 1 : e; if (e == s && !*e) break; } return n; }

static int sisalla(const double *p, int n, double x, double y) {
	int c = 0;
	for (int i = 0, j = n - 1; i < n; j = i++)
		if ((p[2 * i + 1] > y) != (p[2 * j + 1] > y) && x < (p[2 * j] - p[2 * i]) * (y - p[2 * i + 1]) / (p[2 * j + 1] - p[2 * i + 1]) + p[2 * i]) c = !c;
	return c;
}

int main(int c, char **v) {
	if (c < 13) { fprintf(stderr, "kuvat in.ppm out.ppm w h 8*piste [valinnat]\n"); return 1; }
	int w = atoi(v[3]), h = atoi(v[4]);
	double q[8]; for (int i = 0; i < 8; i++) q[i] = atof(v[5 + i]);
	Kuva o = suorista(lue(v[1]), q, w, h);
	size_t n = (size_t)w * h;
	float reuna = 10, tumma = 0.82f; int valko = 1;
	float *mk = NULL;
	for (int a = 13; a < c; a++) {
		if (!strncmp(v[a], "reuna=", 6)) reuna = atof(v[a] + 6);
		else if (!strncmp(v[a], "valko=", 6)) valko = atoi(v[a] + 6);
		else if (!strncmp(v[a], "tumma=", 6)) tumma = atof(v[a] + 6);
		else if (!strncmp(v[a], "poista=", 7)) { /* ohut naru pois: x0,y0,x1,y1,puolileveys (0..1): arvo narun kummaltakin puolelta */
			double p[5]; luvut(v[a] + 7, p, 5);
			double dx = (p[2] - p[0]) * w, dy = (p[3] - p[1]) * h, l = hypot(dx, dy), nx = -dy / l, ny = dx / l, r = p[4] * w;
			for (double t = 0; t <= l; t += 0.5) for (double e = -r; e <= r; e += 0.5) {
				int x = p[0] * w + dx * t / l + nx * e, y = p[1] * h + dy * t / l + ny * e;
				int ax = p[0] * w + dx * t / l - nx * (r + 3), ay = p[1] * h + dy * t / l - ny * (r + 3), bx = p[0] * w + dx * t / l + nx * (r + 3), by = p[1] * h + dy * t / l + ny * (r + 3);
				if (x < 0 || y < 0 || x >= w || y >= h || ax < 0 || ay < 0 || ax >= w || ay >= h || bx < 0 || by < 0 || bx >= w || by >= h) continue;
				float u = (e + r) / (2 * r);
				for (int k = 0; k < 3; k++) o.d[3 * ((size_t)y * w + x) + k] = o.d[3 * ((size_t)ay * w + ax) + k] * (1 - u) + o.d[3 * ((size_t)by * w + bx) + k] * u;
			}
		} else if (!strncmp(v[a], "maski=", 6)) {
			double p[128]; int m = luvut(v[a] + 6, p, 128) / 2;
			if (!mk) mk = calloc(n, sizeof(float));
			for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) if (sisalla(p, m, (x + 0.5) / w, (y + 0.5) / h)) mk[(size_t)y * w + x] = 1;
		} else if (!strncmp(v[a], "valo=", 5)) {
			char *pilkku = strchr(v[a], ','); *pilkku = 0;
			double r[8]; luvut(pilkku + 1, r, 8);
			Kuva b = suorista(lue(v[a] + 5), r, w, h);
			float *x = malloc(n * 3 * sizeof(float)); memcpy(x, o.d, n * 3 * sizeof(float));
			sumenna(x, w, h, 3, w / 60.0f); sumenna(b.d, w, h, 3, w / 60.0f);
			for (size_t i = 0; i < n * 3; i++) o.d[i] *= fminf((b.d[i] + 0.004f) / (x[i] + 0.004f), 30.0f);
		}
	}
	if (valko) { /* valkoisen laudan pinta: log(kanava) = toisen asteen polynomi, valkoiset pikselit haetaan toistaen */
		float *mask = malloc(n * sizeof(float)), *s = malloc(n * 3 * sizeof(float));
		memcpy(s, o.d, n * 3 * sizeof(float)); sumenna(s, w, h, 3, 1.5f);
		float *hist = malloc(n * sizeof(float));
		for (size_t i = 0; i < n; i++) { hist[i] = (s[3 * i] + s[3 * i + 1] + s[3 * i + 2]) / 3; }
		double co[3][6]; float yla = 0; for (size_t i = 0; i < n; i++) yla += hist[i] / n;
		for (int k = 0; k < 3; k++) { memset(co[k], 0, sizeof co[k]); co[k][0] = log(yla * 1.2); }
		for (int kerta = 0; kerta < 12; kerta++) {
			for (size_t i = 0; i < n; i++) {
				double x = (double)(i % w) / w * 2 - 1, y = (double)(i / w) / h * 2 - 1, b[6] = {1, x, y, x * x, x * y, y * y};
				float ma = 0, mi = 9; for (int k = 0; k < 3; k++) { double e = 0; for (int t = 0; t < 6; t++) e += co[k][t] * b[t]; float r = s[3 * i + k] / expf(e); ma = fmaxf(ma, r); mi = fminf(mi, r); }
				mask[i] = mi > (kerta < 4 ? 0.9f : 0.86f) && ma - mi < (kerta < 3 ? 0.6f : 0.2f) && ma < 1.6f ? 1 : 0;
				if (kerta == 0) mask[i] = hist[i] > yla;
			}
			for (int k = 0; k < 3; k++) {
				double A[36] = {0}, B[6] = {0};
				for (size_t i = 0; i < n; i += 3) if (mask[i] > 0) {
					double x = (double)(i % w) / w * 2 - 1, y = (double)(i / w) / h * 2 - 1, b[6] = {1, x, y, x * x, x * y, y * y}, l = log(s[3 * i + k] + 1e-4);
					for (int r = 0; r < 6; r++) { B[r] += b[r] * l; for (int t = 0; t < 6; t++) A[r * 6 + t] += b[r] * b[t]; }
				}
				for (int r = 0; r < 6; r++) A[r * 6 + r] += 1e-3;
				if (ratkaise(A, B, 6)) memcpy(co[k], B, sizeof B);
			}
		}
		double osuus = 0; for (size_t i = 0; i < n; i++) osuus += mask[i] / n;
		fprintf(stderr, "valkoista %.0f %%\n", 100 * osuus);
		for (size_t i = 0; i < n; i++) {
			double x = (double)(i % w) / w * 2 - 1, y = (double)(i / w) / h * 2 - 1, b[6] = {1, x, y, x * x, x * y, y * y};
			float r[3], ma = 0, mi = 9;
			for (int k = 0; k < 3; k++) { double e = 0; for (int t = 0; t < 6; t++) e += co[k][t] * b[t]; r[k] = fminf(o.d[3 * i + k] / expf(e), 1.0f); ma = fmaxf(ma, r[k]); mi = fminf(mi, r[k]); }
			/* Vaalea harmaa = lauta: nostetaan valkoiseen, jotta kuvan omat lautasaumat eivät toistu pelin lautojen päällä */
			float vaal = fminf(1, fmaxf(0, (mi - tumma) / (0.97f - tumma))) * fminf(1, fmaxf(0, 1 - (ma - mi - 0.05f) / 0.12f));
			for (int k = 0; k < 3; k++) o.d[3 * i + k] = r[k] + (1 - r[k]) * vaal;
		}
	}
	if (mk) { sumenna(mk, w, h, 1, reuna / 3); for (size_t i = 0; i < n; i++) { float a = fminf(1, fmaxf(0, mk[i] * 2 - 1)); a = a * a * (3 - 2 * a); for (int k = 0; k < 3; k++) o.d[3 * i + k] = 1 + (o.d[3 * i + k] - 1) * a; } }
	for (int a = 13; a < c; a++) if (!strncmp(v[a], "kirkasta=", 9)) {
		double p[5]; luvut(v[a] + 9, p, 5);
		for (size_t i = 0; i < n; i++) {
			double dx = ((i % w + 0.5) / w - p[0]) / p[2], dy = ((i / w + 0.5) / h - p[1]) / p[3], r = sqrt(dx * dx + dy * dy);
			float m = fminf(1, fmaxf(0, (1.0 - r) / 0.4)); m = m * m * (3 - 2 * m);
			float l = fmaxf(o.d[3 * i], fmaxf(o.d[3 * i + 1], o.d[3 * i + 2])) + 1e-4f, u = 1 + (powf(l, p[4]) / l - 1) * m;
			for (int k = 0; k < 3; k++) o.d[3 * i + k] *= u;
		}
	}
	FILE *f = fopen(v[2], "wb"); fprintf(f, "P6\n%d %d\n255\n", w, h);
	for (size_t i = 0; i < n * 3; i++) fputc((int)(255 * srgb(fminf(1, fmaxf(0, o.d[i]))) + 0.5f), f);
	fclose(f);
	return 0;
}
