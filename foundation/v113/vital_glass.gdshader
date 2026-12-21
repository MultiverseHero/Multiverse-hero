shader_type canvas_item;
render_mode unshaded;
uniform float fill : hint_range(0.0, 1.0) = 1.0;

// Orthographic sphere with a brass bezel, meniscus and two soft lights.
void fragment() {
 vec2 p=(UV-vec2(0.5))*2.18;
 float r=length(p);
 float z=sqrt(max(0.0,1.0-dot(p,p)));
 vec3 normal=vec3(p,z);
 vec3 light=normalize(vec3(-0.50,-0.78,0.46));
 float border=1.0-smoothstep(1.055,1.075,r);
 float wave=sin(p.x*4.3+TIME*1.8)*0.019+sin(p.x*7.0-TIME*1.15)*0.012;
 float water=p.y-(1.0-2.0*fill)+wave*smoothstep(0.0,0.08,min(fill,1.0-fill));
 vec3 blood=mix(vec3(0.23,0.005,0.09),vec3(0.97,0.09,0.22),0.24+0.76*z);
 blood+=vec3(0.15,0.10,0.04)*max(0.0,p.y)*z;
 blood+=vec3(0.25,0.31,0.23)*exp(-abs(water)*54.0);
 vec3 glass=mix(vec3(0.06,0.04,0.12)+0.08*z,blood,smoothstep(-0.013,0.013,water));
 glass+=vec3(0.30,0.09,0.18)*pow(1.0-z,2.0);
 glass+=vec3(0.96,0.84,0.66)*pow(max(dot(normal,light),0.0),60.0);
 glass+=vec3(0.36,0.26,0.27)*exp(-abs(r-0.875)*42.0)*max(0.0,dot(p,light.xy));
 float gold=clamp(0.42+0.48*dot(p,light.xy)+0.40*cos(r*158.0),0.0,1.0);
 vec3 brass=mix(vec3(0.37,0.18,0.06),vec3(1.0,0.88,0.54),gold);
 vec3 rim=mix(vec3(0.10,0.06,0.14),brass,smoothstep(0.949,0.966,r)*(1.0-smoothstep(1.019,1.036,r)));
 COLOR=vec4(mix(glass,rim,smoothstep(0.914,0.932,r)),border);
}