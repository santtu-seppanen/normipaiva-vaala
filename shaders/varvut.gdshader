shader_type spatial;
render_mode cull_disabled;
// Metsän aluskasvillisuus (aluskasvit.gd): ristikkäiset kortit ja saniaisen lehdet samasta kuvakartasta (assets/luonto/varvut.webp).
// INSTANCE_CUSTOM: x, y = ruudun paikka kartassa, z = sävy (0,5 = kuvan oma), w = tuulen vaihe. Kasvit kutistuvat maahan ennen
// rajaa (kauas), joten ne eivät ilmesty näkyviin.

uniform sampler2D kartta : source_color, filter_linear_mipmap, repeat_disable;
uniform float kauas = 18.0;

varying float v_korkeus;
varying float v_savy;

void vertex() {
	vec3 juuri = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float d = distance(juuri, CAMERA_POSITION_WORLD);
	float koko = 1.0 - smoothstep(kauas * 0.72, kauas, d);
	v_korkeus = clamp(VERTEX.y / 0.4, 0.0, 1.0);
	v_savy = INSTANCE_CUSTOM.z;
	VERTEX *= koko;
	float heilu = sin(TIME * 1.7 + INSTANCE_CUSTOM.w * 6.283) * 0.012 + sin(TIME * 3.1 + INSTANCE_CUSTOM.w * 17.0) * 0.005;
	VERTEX.xz += vec2(heilu, heilu * 0.6) * v_korkeus;
	UV += INSTANCE_CUSTOM.xy;
}

void fragment() {
	vec4 t = texture(kartta, UV);
	vec2 px = UV * 1024.0;
	float taso = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = clamp(t.a * (1.0 + taso * 0.35), 0.0, 1.0);  // ohuet varret eivät häviä pienennetyssä kuvassa
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	vec3 savy = mix(vec3(1.04, 0.93, 0.78), vec3(0.84, 0.96, 0.92), v_savy);
	vec3 vari = mix(vec3(dot(t.rgb, vec3(0.3, 0.6, 0.1))), t.rgb, 0.74);  // metsänpohja on murrettua vihreää, ei nurmen kirkasta
	vec3 k = savy * mix(0.45, 1.0, smoothstep(0.0, 0.5, v_korkeus));  // tyvet varjossa
	ALBEDO = vari * (OUTPUT_IS_SRGB ? pow(k, vec3(1.0 / 2.2)) : k);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	// Valo kuten maahan: pystyt kortit eivät välky kameran ja auringon mukaan.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
