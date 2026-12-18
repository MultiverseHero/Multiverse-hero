shader_type spatial;
uniform vec3 base_color : source_color;
varying vec2 ground;
varying float vertical;
void vertex(){
 vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 vec3 n=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
 vertical=1.0-step(0.65,n.y);
 ground=vertical>0.5 ? vec2(n.z>n.x ? wp.x : wp.z,wp.y) : wp.xz;
}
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
 vec2 p=ground;
 float grain=clouds(p*7.5);
 float stroke=clouds(p*vec2(1.8,3.4)+grain*0.3);
 float wear=0.55*clouds(p*0.73)+0.3*stroke+0.15*grain;
 vec2 edge=min(UV,1.0-UV);
 float seam=1.0-smoothstep(0.0,0.035,min(edge.x,edge.y));
 float moss=smoothstep(6.3,8.1,length(p)+wear-0.5)*smoothstep(0.47,0.74,wear);
 ALBEDO=mix(base_color*(0.76+0.27*wear+0.066*stroke-0.12*seam),vec3(0.43,0.55,0.21),moss*0.78);
 if(vertical>0.5){
  vec2 block=fract(vec2((p.x+3.2)/1.28+0.5*mod(floor(p.y*2.0),2.0),p.y*2.0));
  vec2 border=min(block,1.0-block)*vec2(1.28,0.5);
  float joint=1.0-smoothstep(0.0,0.043,min(border.x,border.y));
  ALBEDO=base_color*(0.94+0.1*wear-0.17*joint);
 }
 ROUGHNESS=0.94;
 SPECULAR=0.09;
}