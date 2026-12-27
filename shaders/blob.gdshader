// Mancha de contacto bajo la Viuda y el Niño. Dos tonos, como el resto. Bruna no lleva.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
global uniform float g_fogd;
uniform float fade=1.0;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ float r=length(UV-0.5)*2.0;
 ALBEDO=vec3(0.004,0.006,0.009);
 ALPHA=(0.40*(1.0-smoothstep(0.60,0.67,r))+0.42*(1.0-smoothstep(0.86,1.0,r)))*fade*exp(-distance(wp,CAMERA_POSITION_WORLD)*g_fogd*1.5); }
