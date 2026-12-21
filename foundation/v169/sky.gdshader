shader_type spatial;
render_mode unshaded, cull_disabled;
float hash2(vec2 p){
 vec3 q=fract(vec3(p.xyx)*0.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float clouds(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.0-2.0*f);
 return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1)),f.x),f.y);
}
void fragment(){
 vec2 p=UV*vec2(12.0,17.0)+vec2(TIME*0.024,0.0);
 float n=clouds(p)*0.56+clouds(p*2.4)*0.27+clouds(p*5.1)*0.12+clouds(p*12.0)*0.05;
 vec3 sea=mix(vec3(0.04,0.58,0.75),vec3(0.31,0.88,0.86),n);
 ALBEDO=mix(sea,vec3(0.75,0.94,0.95),smoothstep(0.49,0.76,n)*0.61);
}