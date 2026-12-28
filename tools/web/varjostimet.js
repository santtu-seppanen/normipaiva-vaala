// Varjostimet ennakkoon (tools/web/varjostimet_sivulle.py, docs/kehitys.md "Varjostimet ennakkoon"). Peli kääntää varjostimet
// yksi kerrallaan ja odottaa jokaista. Tämä antaa samat varjostimet selaimelle heti sivun auettua, jolloin ne kääntyvät
// rinnakkain taustalla, kun peliä haetaan ja maailma rakentuu. Kun peli pyytää samaa varjostinta merkilleen samalla
// lähdekoodilla, se saa valmiin; muut kääntyvät kuten ennenkin.
window.varjostimet = { tila: '', osumat: 0, ohi: 0, annettu: 0, yhteensa: 0 };
(function (V) {
	const P = window.WebGL2RenderingContext && WebGL2RenderingContext.prototype;
	if (!P || !window.DecompressionStream) return;
	const ERA_MS = 8;  // näin kauan kerrallaan, jottei valikko nyi
	const alku = {};
	for (const f of ['createShader', 'shaderSource', 'compileShader', 'getShaderParameter', 'attachShader', 'linkProgram', 'transformFeedbackVaryings'])
		alku[f] = P[f];
	let gl = null, lahteet = null;  // lahteet: tunniste -> järjestysnumero
	const valmiit = new Map();  // ohjelman avain -> selaimelle annetut ohjelmat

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

	async function aja() {
		const v = await fetch('varjostimet.bin?v=%s');
		if (!v.ok) return;
		const l = await new Response(v.body.pipeThrough(new DecompressionStream('gzip'))).json();
		const canvas = document.getElementById('canvas');
		gl = canvas && canvas.getContext('webgl2', l.asetukset);  // peli saa saman kontekstin, kun se pyytää omaansa
		if (!gl) return;
		lahteet = new Map(l.tunnisteet.map((t, i) => [t, i]));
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
		let t = performance.now();
		for (const [v, f, palaute] of l.ohjelmat) {
			const p = gl.createProgram(), a = avain(v, f, palaute);
			alku.attachShader.call(gl, p, varjostin(v, gl.VERTEX_SHADER));
			alku.attachShader.call(gl, p, varjostin(f, gl.FRAGMENT_SHADER));
			if (palaute) alku.transformFeedbackVaryings.call(gl, p, palaute[0], palaute[1]);
			alku.linkProgram.call(gl, p);
			if (!valmiit.has(a)) valmiit.set(a, []);
			valmiit.get(a).push(p);
			V.annettu++;
			if (performance.now() - t > ERA_MS) {
				gl.flush();
				await new Promise((r) => setTimeout(r, 0));
				t = performance.now();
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
			const q = (valmiit.get(avain(v._numero, f._numero, p._palaute)) || []).shift();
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
