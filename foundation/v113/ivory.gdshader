shader_type spatial;
uniform vec3 base_color : source_color;
uniform bool trail=false;
uniform bool meadow=false;
uniform bool paved=false;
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
 if(meadow || trail || paved){
  float band=5.9*smoothstep(34.,42.,p.y)*(1.-smoothstep(47.,55.,p.y));
  float across=abs(abs(p.x)-band);
  vec2 grid=vec2(p.x/1.25+0.5,p.y/0.96+0.5-23./0.96);
  vec2 dist=abs(fract(grid)-0.5);
  float joint=smoothstep(0.466,0.50,max(dist.x,dist.y));
  float variation=hash2(floor(grid));
  vec3 stone=base_color*(0.695+0.28*wear+0.09*variation-0.12*joint);
  vec3 grass=mix(vec3(0.22,0.36,0.08),vec3(0.59,0.72,0.19),wear);
  float blend=smoothstep(0.48,0.78,wear);
  if(trail) blend=max(blend,smoothstep(0.89,1.44,across+0.39*(grain-0.5))*smoothstep(27.8,30.0,p.y));
  ALBEDO=mix(stone,grass,blend*0.84);
  if(meadow) ALBEDO=vertical>0.5 ? vec3(0.07,0.17,0.21)*(0.76+0.37*wear) : grass;
 }
 ROUGHNESS=0.94;
 SPECULAR=0.09;
}