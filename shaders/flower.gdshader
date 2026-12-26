shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "common.gdshaderinc"
global uniform float g_flower;
varying vec3 wp;
void vertex(){ float k=clamp(VERTEX.y-0.42,0.0,1.0); float o=mix(0.12,1.0,g_flower);
 VERTEX.xz*=mix(1.0,o,step(0.001,k)); VERTEX.y+=k*(1.0-o)*0.9; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec3 c=pow(COLOR.rgb,vec3(2.2)); if(UV.x>0.5) c*=mix(0.4,1.7,g_flower)*(0.85+0.15*sin(TIME*1.5+wp.x)); else c*=g_moonc*0.5;
 if(UV.x>1.5) c=mix(c,vec3(0.8,0.75,0.6),step(0.3,g_corr));
 ALBEDO=fogmix(mix(c,c*vec3(1.6,0.25,0.3),g_corr*step(0.5,UV.x)),wp,CAMERA_POSITION_WORLD,TIME); }
