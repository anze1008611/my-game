shader_type spatial;
render_mode cull_disabled;
uniform vec3 col : source_color = vec3(.5);
uniform vec3 col2 : source_color = vec3(.4);
uniform float scale = 30.0;
uniform vec3 stretch = vec3(1.0);
uniform float bump = 0.4;
uniform float mixamt = 0.6;
uniform float rough = 0.95;
uniform float metal = 0.0;
uniform float sheen = 0.0;
uniform float soot = 0.0;
uniform float glow = 0.0;
uniform float back = 0.0;
uniform float lime = 0.0;
varying vec3 wp; varying vec3 wn;
float h(vec3 p){ p=fract(p*.3183099+.1); p*=17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float n3(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.-2.*f);
 return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fbm(vec3 p){ return n3(p)*.5+n3(p*2.1+3.)*.27+n3(p*4.3+7.)*.15+n3(p*8.7+1.)*.08; }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz); }
void fragment(){
 vec3 q=wp*scale*stretch; float n=fbm(q); float e=.35;
 vec3 g=vec3(fbm(q+vec3(e,0,0))-n,fbm(q+vec3(0,e,0))-n,fbm(q+vec3(0,0,e))-n)/e*stretch;
 vec3 N=normalize(NORMAL); vec3 gv=(VIEW_MATRIX*vec4(g,0.)).xyz; gv-=N*dot(gv,N); NORMAL=normalize(N-gv*bump);
 float big=fbm(wp*3.1+5.); vec3 c=mix(col,col2,clamp((n-.35)*2.2,0.,1.)*mixamt); c*=.80+.42*big;
 if(lime>0.){ float L=smoothstep(.50,.56,fbm(vec3(wp.x*.55,wp.y*.8,0.)+9.)+.10*(n-.5)+.05*clamp(wp.y-1.2,-1.,1.)); c=mix(c,vec3(.36,.32,.24)*(.75+.45*n),L*.85); }
 if(soot>0.){ float s=smoothstep(.62-soot*.5,.80-soot*.35,fbm(wp*9.+2.)+.12); c=mix(c,vec3(.012,.011,.013),s*.93); }
 float fr=pow(1.-clamp(dot(N,VIEW),0.,1.),3.); ALBEDO=c+sheen*fr*c; ROUGHNESS=rough; METALLIC=metal; SPECULAR=.3; EMISSION=c*glow; if(back>0.) BACKLIGHT=c*back;
}
