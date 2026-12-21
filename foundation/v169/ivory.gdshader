shader_type spatial;
uniform vec3 base_color : source_color;
uniform bool paved=false;
varying vec3 wp;
varying float upness;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 upness=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL).y);
}
float hash21(vec2 p){
 vec3 q=fract(vec3(p.xyx)*0.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float wash(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.0-2.0*f);
 return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0)),f.x),f.y);
}
void fragment(){
 vec2 p=wp.xz;
 if(upness<0.5){p=vec2(wp.x+wp.z,wp.y);}
 float stain=wash(p*0.76);
 float grain=wash(p*8.0);
 float brush=wash(p*vec2(2.1,4.3)+grain*0.26);
 vec2 grid=p+vec2(0.022*grain,0.025*brush);
 grid.y/=0.91;
 float line=floor(grid.y);
 grid.x=grid.x/(1.17+0.47*hash21(vec2(line,2.0)))+0.5*mod(line,2.0);
 vec2 tile=floor(grid);
 vec2 f=fract(grid);
 vec2 d=min(f,1.0-f);
 float edge=min(min(d.x*1.35,d.y),0.71*(d.x+d.y)-0.035);
 edge-=smoothstep(0.52,0.96,grain)*0.035;
 float seam=1.0-smoothstep(0.003,0.025,edge);
 float rim=smoothstep(0.018,0.034,edge)*(1.0-smoothstep(0.034,0.075,edge));
 vec3 ivory=mix(vec3(0.59,0.52,0.41),vec3(0.94,0.83,0.62),hash21(tile));
 ivory*=0.80+0.15*stain+0.09*brush+0.05*grain;
 ivory+=rim*((f.y>0.5 || f.x<0.15) ? 0.13 : -0.075);
 vec3 stone=mix(ivory,vec3(0.19,0.19,0.17),seam*0.81);
 if(upness<0.5){stone*=vec3(0.57,0.65,0.73);}
 if(paved && upness>0.5){
  vec2 local=vec2(p.x,p.y< -9.0?p.y+18.0:p.y);
  float radius=length(local);
  float weather=stain*0.62+grain*0.15+brush*0.23;
  float verge=smoothstep(3.45,6.30,radius+1.65*(weather-0.5))*smoothstep(1.85,2.65,abs(local.x));
  float moss=smoothstep(0.42,0.67,weather+verge*0.62+seam*0.12)*(0.12+0.88*verge);
  vec3 foliage=mix(vec3(0.055,0.18,0.125),vec3(0.41,0.56,0.14),brush*0.55+stain*0.45);
  stone=mix(stone,foliage,moss);
  float ring=abs(radius-2.92);
  stone=mix(stone,vec3(0.035,0.21,0.22),1.0-smoothstep(0.11,0.14,ring));
  stone=mix(stone,vec3(0.89,0.55,0.15),1.0-smoothstep(0.015,0.034,abs(ring-0.135)));
  stone*=1.0-0.21*smoothstep(5.6,6.55,radius);
 }
 ALBEDO=stone*mix(vec3(1.0),base_color,0.13);
 ROUGHNESS=0.86;
 SPECULAR=0.1;
}
