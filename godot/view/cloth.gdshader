shader_type spatial;
render_mode cull_disabled;
// 布、毛毡、木头、砖都用这一个：花纹来自立体噪声，跟着“没弯曲时的位置”走，动起来不会流动。
uniform sampler3D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 col : source_color = vec3(.5);
uniform vec3 col2 : source_color = vec3(.4);
uniform float scale = 30.0;
uniform vec3 stretch = vec3(1.0);
uniform float bump = 0.4;
uniform float mixamt = 0.6;
uniform float rough = 0.95;
uniform float metal = 0.0;
uniform float sheen = 0.0;
uniform float glow = 0.0;
uniform float back = 0.0;
uniform float lime = 0.0;    // 墙上的白灰
uniform float soot = 0.0;    // 锅底灰：0 没有，1 全黑
uniform float wet = 0.0;     // 湿：变深、变亮
uniform float hem = 0.0;     // 下摆随风
uniform vec3 sway = vec3(0.0);
varying vec3 rp;
void vertex(){
	rp = vec3(UV, UV2.x);
	if(hem > 0.){ VERTEX += sway * hem * smoothstep(0., 1., -rp.y) * (1. + .3*sin(rp.x*9. + TIME*3.)); }
}
void fragment(){
	vec4 n4 = texture(noise, rp * scale * stretch * .125); float n = n4.a; vec3 g = (n4.rgb * 2. - 1.) * stretch;
	float big = texture(noise, rp * .39 + .37).a;
	vec3 N = normalize(NORMAL); vec3 gv = (VIEW_MATRIX * vec4(g, 0.)).xyz; gv -= N * dot(gv, N);
	float w = wet * smoothstep(.25, .6, big + wet * .45);
	NORMAL = normalize(N - gv * bump * (1. - .55 * w));
	vec3 c = mix(col, col2, clamp((n - .35) * 2.2, 0., 1.) * mixamt); c *= .80 + .42 * big;
	c *= .82 + .36 * COLOR.b; c *= 1. + .10 * COLOR.r;
	if(lime > 0.){ float L = smoothstep(.50, .54, texture(noise, vec3(rp.x * .07, rp.y * .10, .3)).a + .16 * (big - .5) + .06 * (n - .5) + .045 * clamp(rp.y - 1.1, -1.5, 1.5)); c = mix(c, vec3(.40, .36, .28) * (.72 + .5 * n), L * lime); }
	if(soot > 0.){ float s = smoothstep(.62 - soot * .5, .80 - soot * .35, texture(noise, rp * 1.1 + .2).a + .12); c = mix(c, vec3(.016, .014, .016) * (1. + 1.2 * COLOR.r), s * .93); }
	c *= mix(1., .42, w);
	float fr = pow(1. - clamp(dot(N, VIEW), 0., 1.), 3.);
	ALBEDO = c + sheen * (1. - .8 * w) * (1. - .75 * COLOR.r) * fr * c; ROUGHNESS = mix(rough, .30, w); METALLIC = metal; SPECULAR = mix(.3, .6, w) * (1. - .92 * COLOR.r); EMISSION = c * glow;
	if(back > 0.) BACKLIGHT = c * back;
}
