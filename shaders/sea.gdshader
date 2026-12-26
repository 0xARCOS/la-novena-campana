shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "common.gdshaderinc"
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
 vec2 p=wp.xz*0.035; float br=0.5+0.5*sin(TIME*0.8);
 float n=vn(p+TIME*0.03)*0.55+vn(p*2.3-TIME*0.05)*0.3+vn(p*5.1+TIME*0.04)*0.15;
 float s=smoothstep(0.42,0.46,n)*0.5+smoothstep(0.56,0.6,n)*0.5;
 vec3 c=mix(g_fogc*0.55,mix(g_moonc*0.33,vec3(0.5,0.02,0.02),g_corr),s*(0.75+0.25*br));
 float d=distance(wp,CAMERA_POSITION_WORLD);
 ALBEDO=mix(c,g_fogc,1.0-exp(-d*g_fogd*0.75))+COLD*wave(wp)*(0.10+0.22*s);
}
