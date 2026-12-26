global uniform vec3 g_lamp; global uniform float g_lamp_r; global uniform float g_corr;
global uniform float g_fogh; global uniform float g_fogd; global uniform float g_win;
global uniform float g_home; global uniform vec3 g_fogc; global uniform vec3 g_moonc; global uniform vec3 g_shadc;
float h21(vec2 p){ p=fract(p*vec2(123.34,345.45)); p+=dot(p,p+34.345); return fract(p.x*p.y); }
// Ruido suave: una lectura de assets/img/noise.png (64x64, repetible; sale de tools/noise.py).
global uniform sampler2D g_noise: filter_linear_mipmap, repeat_enable;
vec2 nuv(vec2 p){ vec2 i=floor(p),f=p-i; return (i+f*f*(3.0-2.0*f)+0.5)/64.0; }
float vn(vec2 p){ return texture(g_noise,nuv(p)).r; }
float vn0(vec2 p){ return textureLod(g_noise,nuv(p),0.0).r; } // sin mipmaps: para coordenadas con costura
vec3 fogmix(vec3 c, vec3 wp, vec3 cam, float t){
 float d=distance(wp,cam);
 float f=1.0-exp(-d*g_fogd);
 float n=vn(wp.xz*0.12+vec2(t*0.12,t*0.07));
 float h=smoothstep(g_fogh+5.0,g_fogh-3.0,wp.y+n*4.0)*(1.0-exp(-d*0.09));
 return mix(c,g_fogc*(0.85+0.4*n),clamp(max(f*0.96,h),0.0,1.0)); }
