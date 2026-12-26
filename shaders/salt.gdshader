shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, fog_disabled, depth_draw_opaque;
uniform float fade=1.0;
varying vec3 wn; varying vec3 wp;
void vertex(){ wn=normalize(mat3(MODEL_MATRIX)*NORMAL); wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ float f=1.0-abs(dot(normalize(wn),normalize(CAMERA_POSITION_WORLD-wp)));
 float dark=step(0.5,UV.x)*step(UV.x,1.5);
 ALBEDO=mix(vec3(0.75,0.86,0.84)*(0.5+f),vec3(0.01),dark); ALPHA=mix(smoothstep(0.05,0.75,f)*0.75+0.16,0.9,dark)*fade; }
