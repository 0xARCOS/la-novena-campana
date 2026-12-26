// Tela de la Viuda: UV.y dice cuánto cuelga suelta cada parte. La estela va hacia atrás al moverse.
uniform vec3 drag=vec3(0.0);
uniform float gust=1.0;
vec3 cloth(vec3 w, vec3 rest, float loose){
 float t=TIME; float l=loose*loose;
 vec3 o=vec3(sin(t*1.3+rest.y*2.6+rest.x*3.0),0.25*sin(t*1.9+rest.z*4.0),cos(t*1.1+rest.y*2.1+rest.z*3.0))*0.075*gust;
 o+=vec3(sin(t*4.1+rest.y*7.0+rest.x*5.0),0.0,cos(t*3.7+rest.y*6.0))*0.022*(gust+length(drag));
 return w+(o-drag*0.26)*l; }
