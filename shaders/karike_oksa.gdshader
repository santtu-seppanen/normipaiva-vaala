shader_type spatial;
// Metsään kaatunut oksa (aluskasvit.gd): kaarna valokuvasta harmaantuneena, päällä jäkälää. Kutistuu maahan ennen rajaa kuten varvut.

uniform sampler2D kaarna : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float kauas = 18.0;

varying vec3 wpos;
varying float yla;

void vertex() {
	vec3 juuri = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX *= 1.0 - smoothstep(kauas * 0.72, kauas, distance(juuri, CAMERA_POSITION_WORLD));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	yla = NORMAL.y;
}

void fragment() {
	vec3 c = texture(kaarna, UV).rgb;
	c = mix(vec3(dot(c, vec3(0.33))), c, 0.45) * 1.1;
	float j = smoothstep(0.55, 0.7, texture(noise_tex, wpos.xz * 1.3 + wpos.y).r) * smoothstep(0.0, 0.8, yla);
	ALBEDO = mix(c, vec3(0.45, 0.5, 0.4), j * 0.6);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
