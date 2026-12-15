// Orthographic camera. World coordinates are east, south, height.
function createGrove(canvas){
 const gl=canvas.getContext('webgl',{alpha:false,antialias:true})
 if(!gl)return null
 const program=gl.createProgram()
 function shader(type,src){
  const s=gl.createShader(type)
  gl.shaderSource(s,src);gl.compileShader(s)
  if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(s))
  gl.attachShader(program,s)
 }
 shader(gl.VERTEX_SHADER,`
 attribute vec3 pos,color;
 uniform vec4 camera;
 varying vec3 tint;
 varying vec2 ground;
 void main(){
  vec3 v=pos-vec3(camera.xy,0.);
  gl_Position=vec4(v.x*camera.z,(.6*v.z-.8*v.y)*camera.w,-(.6*v.y+.8*v.z)/2048.,1.);
  tint=color;ground=pos.xy;
 }`)
 shader(gl.FRAGMENT_SHADER,`
 precision highp float;
 varying vec3 tint;
 varying vec2 ground;
 uniform vec2 size;
 void main(){
  vec2 uv=gl_FragCoord.xy/size-.5;
  float light=1.06-.88*dot(uv,uv);
  light+=.08*sin(ground.x*.027+ground.y*.012)*sin(ground.y*.032);
  gl_FragColor=vec4(tint*light,1.);
 }`)
 gl.linkProgram(program)
 if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(program))
 gl.useProgram(program);gl.enable(gl.DEPTH_TEST)
 const camera=gl.getUniformLocation(program,'camera'),size=gl.getUniformLocation(program,'size')
 const pos=gl.getAttribLocation(program,'pos'),color=gl.getAttribLocation(program,'color')
 gl.enableVertexAttribArray(pos);gl.enableVertexAttribArray(color)
 const fixed=gl.createBuffer(),moving=gl.createBuffer()
 let data=[]
 function tri(a,b,c,col,bright=0){
  const u=b[0]-a[0],v=b[1]-a[1],w=b[2]-a[2],i=c[0]-a[0],j=c[1]-a[1],k=c[2]-a[2]
  const x=v*k-w*j,y=w*i-u*k,z=u*j-v*i
  const l=(bright||(.67+.55*Math.max(0,(-.55*x-.32*y+.77*z)/(Math.hypot(x,y,z)||1))))/255
  for(const q of [a,b,c])data.push(q[0],q[1],q[2],(col>>16)*l,((col>>8)&255)*l,(col&255)*l)
 }
 // Tapered rings for faceted architecture, foliage and armor
 function ring(x,y,h,r,R,height,col,n=8,ratio=1,angle=.393,light=0){
  const point=(i,r,z)=>[x+r*Math.cos(angle+i*6.2831853/n),y+r*ratio*Math.sin(angle+i*6.2831853/n),z]
  let a=point(0,r,h),b=point(0,R,h+height)
  for(let i=1;i<=n;i++){
   let c=point(i,r,h),d=point(i,R,h+height)
   if(r)tri(a,c,b,col,light)
   if(R){tri(b,c,d,col,light);tri(b,d,[x,y,h+height],col,light)}
   a=c;b=d
  }
 }
 const disk=(x,y,h,r,col,ratio=1)=>ring(x,y,h,0,r,0,col,12,ratio,0,1)
 const noise=(x,y)=>Math.abs(Math.sin(x*47.1+y*19.17)*17431)%1
 function landscape(){
  disk(900,900,-4,3200,0x112432)
  for(let x=0;x<1800;x+=30)for(let y=0;y<1800;y+=30){
   let t=noise(x,y),road=Math.abs(x+15-900-40*Math.sin(y/120))<47
   let a=[x,y,0],b=[x+30,y,0],c=[x+30,y+30,0],d=[x,y+30,0]
   let col=road?[0x776f60,0x716b60,0x807665]:[0x245047,0x285748,0x2e5947]
   let base=col[Math.floor(t*3)]
   tri(a,b,c,base,.89);tri(a,c,d,base,.93)
   if(road){
    if(t>.18)ring(x+15,y+15,.1,19,17,1,0x887f70,4,.94,.785)
   }else{
    for(let i=0;i<5;i++){
     let X=x+noise(x+i,y)*26,Y=y+noise(y+i,x)*26
     tri([X,Y,0],[X+3,Y,0],[X+5,Y+1,3+t*6],i===1&&t>.91?0xffca68:0x60945b,1)
    }
   }
  }
  for(const [i,{x,y}] of trees.entries()){
   if(Math.abs(x-900-40*Math.sin(y/120))<65)continue
   disk(x+10,y+6,1.4,30,0x183b35,.74)
   if(i%4===0){
    ring(x,y,2,18,13,10,0x586668,6)
    ring(x-9,y+6,2,9,5,8,0x84918a,5)
    continue
   }
   ring(x,y,1,9,4,40,0x684439)
   for(let j=0;j<3;j++)ring(x,y,19+j*16,32-j*6,1,39,[0x165044,0x23705a,0x449467][j],8,1,i+j)
  }
  for(let y=80;y<1800;y+=220)for(let sign of [-1,1]){
   let x=900+40*Math.sin(y/120)+sign*81
   disk(x+9,y+4,1.6,21,0x233e38,.78)
   for(const [z,r,h,col] of [[2,20,6,0x566068],[8,16,5,0x89918b],[13,12,32,0x616e78],[45,13,3,0xd59a50],[48,16,6,0x939994]]){
    ring(x,y,z,r,r,h,col,4,1,.785)
   }
   ring(x,y,54,7,0,17,0xffaf3d,6,1,0,1.4)
  }
 }
 landscape()
 const count=data.length/6
 gl.bindBuffer(gl.ARRAY_BUFFER,fixed);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(data),gl.STATIC_DRAW)
 function submit(buffer,n){
  gl.bindBuffer(gl.ARRAY_BUFFER,buffer)
  gl.vertexAttribPointer(pos,3,gl.FLOAT,false,24,0)
  gl.vertexAttribPointer(color,3,gl.FLOAT,false,24,12)
  gl.drawArrays(gl.TRIANGLES,0,n)
 }
 function blade(b){
  const waiting=b.state==='Docked'||b.state==='Recovering'
  if(waiting&&!active)return
  const {x,y,a}=waiting?dock(b):b
  const u=Math.cos(a),v=Math.sin(a)
  const point=(s,t,z)=>[x+(s-27)*u-t*v,y+(s-27)*v+t*u,30+z]
  const A=point(1,0,0),B=point(24,-2.35,0),C=point(37,0,0),D=point(24,2.35,0),E=point(23,0,2)
  const dim=b.state==='Recovering'?.48:1
  tri(A,B,E,0x53d7ea,dim);tri(A,E,D,0x286690,dim)
  tri(B,C,E,0xffffff,dim);tri(E,C,D,0x96faff,dim)
  tri(A,point(12,-1,2),point(12,1,2),0xffc663,dim)
 }
 function render(){
  data=[]
  gl.viewport(0,0,canvas.width,canvas.height)
  gl.uniform4f(camera,p.x,p.y,2/W,2/H);gl.uniform2f(size,canvas.width,canvas.height)
  gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT)
  submit(fixed,count)
  // Keep actors readable through the foreground canopy.
  gl.clear(gl.DEPTH_BUFFER_BIT)
  for(let d of loot)ring(d.x,d.y,3,5,0,14,d.elite?0xde98ff:0x68ffcf,5,1,0,1.3)
  for(let e of en){
   if(e.hp<=0||Math.abs(e.x-p.x)>W/2+50||Math.abs(e.y-p.y)>H*.65+80)continue
   let {x,y}=e,s=e.max===90?1.45:1,h=(12+Math.sin(time*4+x*.1))*s
   disk(x,y,0,15*s,0x192e30,.7)
   ring(x,y,2,10*s,14*s,h,s>1?0x963347:0x572d58)
   ring(x,y,h+2,14*s,6*s,10*s,s>1?0xe65e42:0xab537c)
   for(let a of [-1,1]){
    ring(x+a*10*s,y,h,4*s,0,17*s,0xffbb78,5)
    disk(x+a*4*s,y+10*s,h+6*s,2.4*s,0xffef88)
   }
  }
  let {x,y}=p
  disk(x,y,0,17,0x172c34,.75)
  for(let a of [-1,1]){
   ring(x+a*5,y,1,4,3,10,0x242338)
   ring(x+a*10,y,11,4,5,12,0x253a62)
   ring(x+a*10,y,22,6,4,5,0xffbd58)
   if(!active)ring(x+a*25,y,16,9,8,5,0xa9dce8,4,.5,.785)
  }
  ring(x,y-3,5,14,8,18,0x2454a1)
  ring(x,y,13,10,10,3,0xf2b350)
  ring(x,y,23,11,9,4,0xffc459)
  ring(x,y,27,10,11,8,0x254679)
  ring(x,y,35,11,4,8,0x4889ca)
  ring(x,y+5,29,8,7,6,0x111e32)
  for(let a of [-1,1])disk(x+a*3,y+10,35,1.6,0x8cffff)
  if(active){
   ring(fanBody.x,fanBody.y,29,7,6,5,0xffb340)
   disk(fanBody.x,fanBody.y,35,3,0x42ffff)
  }
  blades.forEach(blade)
  for(let b of bul)disk(b.x,b.y,18,3,0xffdf88)
  gl.bindBuffer(gl.ARRAY_BUFFER,moving);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(data),gl.DYNAMIC_DRAW)
  submit(moving,data.length/6)
 }
 return render
}
