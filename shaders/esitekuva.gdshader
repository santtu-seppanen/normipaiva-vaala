shader_type canvas_item;
// Monistetun esitteen mustavalkoinen valokuva (kuvakirkko_esite.gd): maalauksen rajaus harmaana, jyrkkänä ja rasteripisteinä.
// Piirtoväri: r = rajauksen tummin ja g = vaalein sävy, joiden väli venytetään koko asteikolle.

uniform float rasteri = 4.2;  // pisteen väli kuvapisteinä
uniform vec3 muste : source_color = vec3(0.13, 0.12, 0.14);
uniform vec3 paperi : source_color = vec3(0.95, 0.93, 0.86);
varying vec2 px;
varying flat vec2 savyt;

void vertex() {
	px = VERTEX;
	savyt = COLOR.rg;
}

void fragment() {
	float v = dot(texture(TEXTURE, UV).rgb, vec3(0.32, 0.52, 0.16));
	v = mix(0.02, 0.98, smoothstep(savyt.x, savyt.y, v));
	vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * px / rasteri;
	float piste = 0.5 + 0.25 * (cos(q.x * 6.2832) + cos(q.y * 6.2832));
	v = clamp(v + (piste - 0.5) * 0.34, 0.0, 1.0);
	COLOR = vec4(mix(muste, paperi, v), 1.0);
}
