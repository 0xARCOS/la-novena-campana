shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled, depth_draw_never;
#include "common.gdshaderinc"
uniform float dawn=0.0;
varying vec3 dir;
void vertex(){ dir=VERTEX; }
void fragment(){
 vec3 d=normalize(dir); float y=d.y;
 vec3 top=mix(vec3(0.006,0.035,0.06),vec3(0.03,0.0,0.004),g_corr);
 vec3 mid=mix(vec3(0.035,0.16,0.2),vec3(0.42,0.012,0.014),g_corr);
 top=mix(top,vec3(0.12,0.16,0.3),dawn); mid=mix(mid,vec3(0.95,0.5,0.25),dawn);
 vec3 c=mix(mid,top,smoothstep(0.0,0.65,y));
 vec2 p=d.xz/(abs(y)+0.18);
 float cl=vn(p*1.6+TIME*0.012)*0.6+vn(p*4.0-TIME*0.02)*0.4;
 float bands=smoothstep(0.5,0.54,cl)*0.5+smoothstep(0.62,0.66,cl)*0.5;
 vec3 m=normalize(vec3(0.22,0.42,-0.86)); float md=distance(d,m);
 float halo=exp(-md*3.2);
 vec3 mc=mix(vec3(0.75,0.95,0.86),vec3(1.0,0.16,0.1),smoothstep(0.35,1.0,g_corr));
 c=mix(c,mix(mid*1.9,mc*0.5,halo),bands*smoothstep(-0.05,0.2,y)*0.75);
 c+=mc*halo*0.22*(1.0-dawn);
 float disc=smoothstep(0.158,0.152,md); float cr=vn(d.xy*22.0);
 c=mix(c,mc*mix(0.72,1.05,smoothstep(0.42,0.5,cr)),disc*(1.0-dawn)*(1.0-bands*0.35));
 vec2 sg=floor(d.xy*170.0+d.z*60.0); float st=step(0.9975,h21(sg))*(1.0-bands)*smoothstep(0.1,0.4,y)*(1.0-g_corr);
 c+=vec3(0.7,0.9,1.0)*st*step(0.17,md);
 c=mix(g_fogc,c,smoothstep(-0.06,0.12,y));
 ALBEDO=c;
}
