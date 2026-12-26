shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "common.gdshaderinc"
#include "cloth.gdshaderinc"
varying vec3 wp;
void vertex(){ vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float d=distance(w,CAMERA_POSITION_WORLD);
 w+=normalize(mat3(MODEL_MATRIX)*NORMAL)*clamp(d*0.0042,0.006,0.11); w=cloth(w,CUSTOM0.xyz,UV.y); wp=w;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(w,1.0); }
void fragment(){ ALBEDO=fogmix(vec3(0.004,0.006,0.009),wp,CAMERA_POSITION_WORLD,TIME); }
