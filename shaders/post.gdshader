// Única pasada a pantalla completa: distorsión, viñeta, grano y posterizado suave.
shader_type canvas_item;
uniform sampler2D scr:hint_screen_texture,filter_linear,repeat_disable;
uniform float tension=0.3; uniform float distort=0.0; uniform float bright=1.0; uniform float red=0.0; uniform float hide=0.0; uniform float black=0.0;
float h(vec2 p){ return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5); }
void fragment(){
 vec2 uv=SCREEN_UV; vec2 q=uv-0.5;
 uv+=distort*0.012*vec2(sin(uv.y*34.0+TIME*17.0),cos(uv.x*27.0+TIME*13.0));
 vec3 c=texture(scr,uv).rgb;
 if(distort>0.02){ c.r=texture(scr,uv+vec2(distort*0.009,0.0)).r; }
 c=pow(c,vec3(1.0/bright));
 float l=max(c.r,max(c.g,c.b)); float s=(floor(l*14.0)+smoothstep(0.35,0.65,fract(l*14.0)))/14.0; c*=mix(1.0,s/max(l,0.001),0.6);
 float v=dot(q,q)*2.0;
 c*=1.0-v*mix(0.35,0.8,tension);
 c=mix(c,vec3(0.5,0.0,0.01)*(0.5+l),smoothstep(0.35,1.1,v)*smoothstep(0.55,1.0,tension)*0.75);
 c+=(h(uv+fract(TIME))-0.5)*mix(0.022,0.06,tension);
 float blue=smoothstep(0.12,0.3,c.b-max(c.r,c.g*0.9)); vec3 flat_=mix(vec3(0.72,0.01,0.015)*(l>0.32?1.0:0.0)+c*0.35,vec3(0.25,0.55,1.0),blue); c=mix(c,flat_,red);
 float slit=smoothstep(0.10,0.07,abs(fract(UV.y*7.0)-0.5)); c=mix(c,c*slit,hide*0.93);
 COLOR=vec4(c*(1.0-black),1.0);
}
