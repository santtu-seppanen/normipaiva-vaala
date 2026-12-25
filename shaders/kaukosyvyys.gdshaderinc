// Syvyys (z / w) aivan kaukorajan vieressä: d = pisteen ja keskus = koko kohteen etäisyys kamerasta (m). Lähempi osa jää
// kauemman eteen. Vulkan ja Metal (käänteinen z, 32-bittinen liukuluku): kaukoraja on 0, ja sen vieressä riittää tarkkuutta.
// OpenGL (selain): kaukoraja on -1 ja syvyyspuskuri 24-bittinen, joten arvo 0 olisi aivan kameran edessä ja 1e-7 katoaisi
// pyöristykseen (V-736). Siellä kohteen osat (keskus ± 700 m) jaetaan välille 0,2–8 * 1e-5: 0,1 m:n lähirajalla kaikki alle
// noin 600 m:n päässä oleva jää varmasti eteen.
float kaukosyvyys(float d, float keskus) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return CLIP_SPACE_FAR + mix(8e-5, 2e-6, clamp((d - keskus) / 1400.0 + 0.5, 0.0, 1.0));
#else
	return 0.0001 / max(d, 1.0);
#endif
}
