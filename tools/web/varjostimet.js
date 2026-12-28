// Varjostimet ennakkoon (tools/web/varjostimet_sivulle.py, docs/kehitys.md "Varjostimet ennakkoon"). Peli kääntää varjostimet
// yksi kerrallaan ja odottaa jokaista. Tämä antaa samat varjostimet selaimelle heti sivun auettua, jolloin ne kääntyvät
// rinnakkain taustalla, kun peliä haetaan ja maailma rakentuu. Kun peli pyytää samaa varjostinta merkilleen samalla
// lähdekoodilla, se saa valmiin; muut kääntyvät kuten ennenkin.
// Ilman rinnakkaista kääntämistä (Firefox) jono vain viivyttäisi peliä (mitattu 28.12.2026: lataus 83 s -> 119 s), joten
// silloin luetteloa ei käytetä. Laatu vaihtaa lähes joka varjostimen (main.gd _selaimen_laatu), joten sama koskee pelaajaa,
// joka on vaihtanut sen.
window.varjostimet = { tila: '', osumat: 0, ohi: 0, annettu: 0, yhteensa: 0, jono_ms: 0 };
(function (V) {
	const P = window.WebGL2RenderingContext && WebGL2RenderingContext.prototype;
	if (!P || !window.DecompressionStream) return;
	// Erän kesto: valikossa lyhyt, jottei se nyi. Kun peli varaa sivun pitkäksi aikaa (maailman rakennus), erä on neljäsosa siitä.
	const ERA_MS = 8, ERA_MAX = 200, ERA_OSUUS = 0.25;
	const JONO_MS = 12, JONO_KOE = 60;  // selain ei käännä taustalla, jos ohjelma vie alussa jonosta keskimäärin näin kauan
	const alku = {};
	for (const f of ['createShader', 'shaderSource', 'compileShader', 'getShaderParameter', 'attachShader', 'linkProgram', 'transformFeedbackVaryings'])
		alku[f] = P[f];
	let gl = null, lahteet = null;  // lahteet: pelin lähdekoodin tunniste -> järjestysnumero
	const valmiit = new Map();  // ohjelman avain -> selaimelle annetut ohjelmat
	const ohitetut = new Map();  // ohjelman avain -> montako kertaa peli ehti kääntää sen ennen jonoa

	// Lähdekoodin tunniste: 53-bittinen tiiviste ja pituus.
	V.tunniste = function (s) {
		let a = 0xdeadbeef, b = 0x41c6ce57;
		for (let i = 0; i < s.length; i++) {
			const c = s.charCodeAt(i);
			a = Math.imul(a ^ c, 2654435761); b = Math.imul(b ^ c, 1597334677);
		}
		a = Math.imul(a ^ (a >>> 16), 2246822507) ^ Math.imul(b ^ (b >>> 13), 3266489909);
		b = Math.imul(b ^ (b >>> 16), 2246822507) ^ Math.imul(a ^ (a >>> 13), 3266489909);
		return s.length + ':' + (4294967296 * (2097151 & b) + (a >>> 0)).toString(36);
	};
	const avain = (v, f, palaute) => v + ' ' + f + ' ' + (palaute ? JSON.stringify(palaute) : '');

	const laatu = (muuten) => { try { return localStorage.getItem('normipaiva_laatu') || muuten; } catch (e) { return muuten; } };

	async function aja() {
		const v = await fetch('varjostimet.bin?v=%s');
		if (!v.ok) return;
		const l = await new Response(v.body.pipeThrough(new DecompressionStream('gzip'))).json();
		const canvas = document.getElementById('canvas');
		gl = canvas && canvas.getContext('webgl2', l.asetukset);  // peli saa saman kontekstin, kun se pyytää omaansa
		if (!gl || !(gl.getExtension('KHR_parallel_shader_compile') || window.varjostimet_aina)) {  // aina: testit, ohjelmistopiirto
			V.tila = 'selain ei käännä rinnakkain';
			return;
		}
		if (laatu(l.laatu) !== l.laatu) { V.tila = 'eri laatu'; return; }
		V.tila = 'kääntyy';
		lahteet = new Map(l.tunnisteet);
		V.yhteensa = l.ohjelmat.length;
		const kaannetyt = [];
		const varjostin = (i, tyyppi) => {
			if (!kaannetyt[i]) {
				const s = kaannetyt[i] = alku.createShader.call(gl, tyyppi);
				alku.shaderSource.call(gl, s, l.lahteet[i].map((r) => l.rivit[r]).join('\n'));
				alku.compileShader.call(gl, s);
			}
			return kaannetyt[i];
		};
		let t = performance.now(), era = ERA_MS;
		for (const [v, f, palaute] of l.ohjelmat) {
			const a = avain(v, f, palaute), ohi = ohitetut.get(a) || 0;
			if (ohi) { ohitetut.set(a, ohi - 1); continue; }
			const p = gl.createProgram();
			alku.attachShader.call(gl, p, varjostin(v, gl.VERTEX_SHADER));
			alku.attachShader.call(gl, p, varjostin(f, gl.FRAGMENT_SHADER));
			if (palaute) alku.transformFeedbackVaryings.call(gl, p, palaute[0], palaute[1]);
			alku.linkProgram.call(gl, p);
			if (!valmiit.has(a)) valmiit.set(a, []);
			valmiit.get(a).push(p);
			V.annettu++;
			if (performance.now() - t > era) {
				if (V.annettu <= JONO_KOE) gl.getError();  // odottaa, että selain on ottanut jonon vastaan (ei käännöksen loppua)
				else gl.flush();
				const loppu = performance.now();
				V.jono_ms += loppu - t;
				if (!window.varjostimet_aina && V.annettu >= JONO_KOE && V.jono_ms > V.annettu * JONO_MS) { V.tila = 'selain ei käännä taustalla'; break; }
				await new Promise((r) => setTimeout(r, 0));
				t = performance.now();
				era = Math.min(ERA_MAX, Math.max(ERA_MS, (t - loppu) * ERA_OSUUS));
			}
		}
		for (const s of kaannetyt) if (s) gl.deleteShader(s);
		gl.flush();
	}

	// Pelin pyynnöt. Varjostinta ei käännetä vielä, kun sen lähdekoodi on luettelossa: ohjelma on ehkä jo valmiina.
	const kaanna = (g, s) => {
		if (!s._lykatty) return;
		s._lykatty = false;
		alku.shaderSource.call(g, s, s._teksti);
		alku.compileShader.call(g, s);
	};
	P.createShader = function (tyyppi) { const s = alku.createShader.call(this, tyyppi); if (s) s._tyyppi = tyyppi; return s; };
	P.shaderSource = function (s, teksti) {
		s._teksti = teksti;
		s._numero = this === gl && lahteet ? lahteet.get(V.tunniste(teksti)) : undefined;
		if (s._numero === undefined) alku.shaderSource.call(this, s, teksti);
	};
	P.compileShader = function (s) {
		if (s._numero === undefined) alku.compileShader.call(this, s);
		else s._lykatty = true;
	};
	P.getShaderParameter = function (s, mika) {
		return s._lykatty && mika === this.COMPILE_STATUS ? true : alku.getShaderParameter.call(this, s, mika);
	};
	P.attachShader = function (p, s) {
		p[s._tyyppi === this.VERTEX_SHADER ? '_v' : '_f'] = s;
		alku.attachShader.call(this, p, s);
	};
	P.transformFeedbackVaryings = function (p, nimet, tapa) {
		p._palaute = [nimet, tapa];
		alku.transformFeedbackVaryings.call(this, p, nimet, tapa);
	};
	P.linkProgram = function (p) {
		const v = p._v, f = p._f;
		p._v = p._f = null;
		if (this === gl && v && f && v._lykatty && f._lykatty) {
			const a = avain(v._numero, f._numero, p._palaute), q = (valmiit.get(a) || []).shift();
			if (!q) ohitetut.set(a, (ohitetut.get(a) || 0) + 1);
			if (q && this.getProgramParameter(q, this.LINK_STATUS)) {
				p._valmis = q;
				V.osumat++;
				return;
			}
		}
		V.ohi++;
		if (v) kaanna(this, v);
		if (f) kaanna(this, f);
		alku.linkProgram.call(this, p);
	};
	for (const f of ['deleteProgram', 'getActiveAttrib', 'getActiveUniform', 'getActiveUniformBlockName', 'getActiveUniformBlockParameter',
		'getActiveUniforms', 'getAttribLocation', 'getFragDataLocation', 'getProgramInfoLog', 'getProgramParameter', 'getTransformFeedbackVarying',
		'getUniform', 'getUniformBlockIndex', 'getUniformIndices', 'getUniformLocation', 'uniformBlockBinding', 'useProgram', 'validateProgram']) {
		const oma = P[f];
		P[f] = function (p, a, b) { return oma.call(this, p && p._valmis || p, a, b); };
	}
	aja().catch((e) => console.warn('varjostimet: ' + e));
})(window.varjostimet);
