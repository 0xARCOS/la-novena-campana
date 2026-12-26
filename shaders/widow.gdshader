// La Viuda: igual que ink.gdshader, pero la trama va pegada a la tela y la tela se mueve.
// Cel de dos tonos + luz de linterna en bandas + niebla barata. Sin luces reales.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "common.gdshaderinc"
#include "cloth.gdshaderinc"
uniform float rim=0.0;
uniform float glow=1.0;
varying vec3 wp; varying vec3 wn; varying vec3 rp; varying float lo;
void vertex(){ rp=CUSTOM0.xyz; lo=UV.y; wp=cloth((MODEL_MATRIX*vec4(VERTEX,1.0)).xyz,rp,UV.y); wn=normalize(mat3(MODEL_MATRIX)*NORMAL);
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(wp,1.0); }
void fragment(){
 vec3 base=pow(COLOR.rgb,vec3(2.2)); float kind=UV.x;
 vec3 n=normalize(wn)*(FRONT_FACING?1.0:-1.0); if(!FRONT_FACING) base*=0.35; vec3 V=normalize(CAMERA_POSITION_WORLD-wp);
 vec3 a=abs(n); vec2 q=vec2(atan(rp.x,rp.z)*0.9,rp.y);
 float pat=vn0(q*vec2(3.4,1.5))*0.65+vn0(q*vec2(14.0,4.0))*0.35;
 base*=mix(0.62,1.18,smoothstep(0.38,0.56,pat));
 float ndl=dot(n,normalize(vec3(0.35,0.62,-0.7)));
 float lit=smoothstep(0.0,0.05,ndl+(pat-0.5)*0.25);
 vec3 c=base*mix(g_shadc,g_moonc,lit);
 float cd=distance(wp,CAMERA_POSITION_WORLD);
 float hatch=smoothstep(0.32,0.5,abs(fract((q.x+q.y)*3.2)-0.5))*(1.0-lit)*(1.0-smoothstep(5.0,14.0,cd));
 c*=1.0-hatch*0.38;
 vec3 L=g_lamp-wp; float ld=length(L); float at=clamp(1.0-ld/max(g_lamp_r,0.01),0.0,1.0);
 float face=smoothstep(-0.25,0.15,dot(n,L/max(ld,0.01)));
 float band=smoothstep(0.02,0.08,at)*0.22+smoothstep(0.3,0.36,at)*0.4+smoothstep(0.62,0.68,at)*0.75;
 c+=base*vec3(1.6,0.92,0.36)*band*face*step(0.1,g_lamp_r);
 if(kind>0.5&&kind<1.5) c=mix(vec3(0.012,0.012,0.016),mix(vec3(1.0,0.5,0.13),vec3(0.9,0.12,0.03),g_corr*0.55)*(0.75+0.35*pat),g_win);
 else if(kind<2.5&&kind>1.5) c=base*(1.5+0.4*sin(TIME*2.0+wp.x*3.0))*glow;
 else if(kind<3.5&&kind>2.5) c=vec3(1.0,0.03,0.02)*(0.9+0.12*sin(TIME*9.0)*sin(TIME*5.3))*glow;
 else if(kind<4.5&&kind>3.5) c+=base*vec3(1.05,0.55,0.2)*g_home*(0.86+0.08*sin(TIME*7.0)*sin(TIME*3.1));
 else if(kind<5.5&&kind>4.5) c=vec3(0.16,0.42,1.6)*glow;
 else if(kind<6.5&&kind>5.5) c=mix(vec3(0.02),vec3(1.5,0.8,0.25)*(0.85+0.2*sin(TIME*11.0+wp.x)*sin(TIME*6.7)),g_home);
 else if(kind>6.5) c=vec3(1.5,0.85,0.28)*(0.85+0.2*sin(TIME*11.0+wp.x)*sin(TIME*6.7))*glow;
 float fr=pow(1.0-max(dot(n,V),0.0),2.5);
 c+=mix(g_moonc*0.25,vec3(1.0,0.04,0.03),g_corr)*smoothstep(0.5,0.66,fr)*rim*(FRONT_FACING?1.0-0.85*min(lo,1.0):0.0);
 bool em=kind>0.5&&kind!=4.0;
 vec3 fc=fogmix(c,wp,CAMERA_POSITION_WORLD,TIME);
 ALBEDO=em?mix(c,fc,0.6):fc;
}
