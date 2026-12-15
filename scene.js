// Orthographic camera. World coordinates are east, south, height.
function createGrove(canvas){
 const gl=canvas.getContext('webgl',{alpha:false,antialias:true})
 let camera,size,pos,color,fixed,moving
 if(gl){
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
 camera=gl.getUniformLocation(program,'camera'),size=gl.getUniformLocation(program,'size')
 pos=gl.getAttribLocation(program,'pos'),color=gl.getAttribLocation(program,'color')
 gl.enableVertexAttribArray(pos);gl.enableVertexAttribArray(color)
 fixed=gl.createBuffer(),moving=gl.createBuffer()
 }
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
 function landscape(left,right){
  disk(2700,1350,-4,5600,0x112432)
  for(let x=left;x<right;x+=30)for(let y=0;y<2700;y+=30){
   let t=noise(x,y),road=Math.abs(x+15-900-40*Math.sin(y/120))<47||x>=900&&x<4560&&Math.abs(y+15-900-30*Math.sin(x/160))<42
   let a=[x,y,0],b=[x+30,y,0],c=[x+30,y+30,0],d=[x,y+30,0]
   let col=road?[0x474857,0x575865,0x444650]:[0x1b4541,0x204945,0x234944]
   let base=y>=1800&&!road?[0x512e3f,0x593047,0x502a39][Math.floor(t*3)]:col[Math.floor(t*3)]
   if(!road&&x>=1800)base=(x>=3600?[0x966839,0x93613b,0x9a7242]:[0x26395e,0x264464,0x30466a])[Math.floor(t*3)]
   tri(a,b,c,base,.89);tri(a,c,d,base,.93)
   if(road){
    if(t>.09)ring(x+15,y+15,.1,20,18+t,1.4,t>.56?0x878585:0x78787b,4,.97,.74+t*.1)
    if(t<.26)ring(x+6,y+7,1.6,7,5,1,0x537652,6,.6)
   }else{
    for(let i=0;i<5;i++){
     let X=x+noise(x+i,y)*26,Y=y+noise(y+i,x)*26
     tri([X,Y,0],[X+3,Y,0],[X+2+6*Math.sin(i+y),Y+1,3+t*7],x>=3600?0xe8b356:x>=1800?0x5199be:i===1&&t>.91?0xffca68:i%2?0x478163:0x32654a,1)
    }
   }
  }
  for(const [i,{x,y}] of trees.entries()){
   if(x<left-50||x>right+50||x>880&&x<4600&&Math.abs(y-900-30*Math.sin(x/160))<66)continue
   if(x>=1800){
    const sun=x>=3600
    disk(x+6,y,1.5,25,sun?0x66472e:0x112945,.68)
    for(let k=-1;k<=1;k++){
     const h=(k===0?48:23)+12*noise(x+k,y)
     ring(x+k*12,y+k*4,2,11,8,h,sun?0x985532:0x405699,6)
     ring(x+k*12,y+k*4,h+2,8,0,15,sun?0xffcc6d:0x56e4ff,6)
    }
    continue
   }
   if(Math.abs(x-900-40*Math.sin(y/120))<65)continue
   disk(x+10,y+6,1.4,30,0x183b35,.74)
   if(i%4===0){
    ring(x,y,2,18,13,10,0x586668,6)
    ring(x-9,y+6,2,9,5,8,0x84918a,5)
    continue
   }
   ring(x,y,1,9,4,40,0x684439)
   for(let k=0;k<5;k++){
    let a=k*1.257+i
    ring(x+Math.cos(a)*20,y+Math.sin(a)*18,16+k*3,16,2,32,k%2?(y>=1800?0x943235:0x207361):(y>=1800?0x772939:0x185844),7)
   }
   for(let j=0;j<3;j++)ring(x,y,19+j*16,32-j*6,1,39,(y>=1800?[0x722e33,0xb45131,0xf49a3d]:[0x165044,0x23705a,0x65ac6d])[j],8,1,i+j)
  }
  for(const site of shrines){
   const {x,y}=site
   if(x<left-90||x>right+90)continue
   for(const [r,h,col] of [[56,2,0x253341],[51,3,0xb08c52],[47,4,0x394352],[31,5,0x68e5dd],[29,6,0x26334a]])disk(x,y,h,r,col)
   for(let j=0;j<8;j++){
    const a=j*Math.PI/4
    disk(x+40*Math.cos(a),y+40*Math.sin(a),7,3,0xffdf88)
   }
   for(const sign of [-1,1]){
    const X=x+sign*46,Y=y-32
    ring(X,Y,3,15,9,45,0x4a566e,5)
    ring(X,Y,48,11,11,4,0xe9ae56)
    ring(X,Y,52,8,0,24,0x73f5ed,6,1,0,1.2)
   }
  }
  if(left<1050)for(let y=80;y<2700;y+=220)for(let sign of [-1,1]){
   let x=900+40*Math.sin(y/120)+sign*81
   disk(x+9,y+4,1.6,21,0x233e38,.78)
   for(const [z,r,h,col] of [[2,20,6,0x566068],[8,16,5,0x89918b],[13,12,32,0x616e78],[45,13,3,0xd59a50],[48,16,6,0x939994]]){
    ring(x,y,z,r,r,h,col,4,1,.785)
   }
   ring(x,y,55,8,11,4,0xb67935)
   ring(x,y,59,6,0,21,0xff6e22,7)
   ring(x,y,60,5,0,17,0xffaf3d,6,1,0,1.4)
  }
 }
 let count=0,software,center=-1
 function rebuild(){
 center=Math.round(p.x/600)*600
 const left=Math.max(0,center-900),right=Math.min(worldWidth,center+900)
 data=[]
 landscape(left,right)
 count=data.length/6
 software=gl?null:softwareGrove(canvas,data,left)
 if(gl){gl.bindBuffer(gl.ARRAY_BUFFER,fixed);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(data),gl.STATIC_DRAW)}
 }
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
  const dim=b.state==='Recovering'?.38+.62*Math.min(1,b.age*speedOf(ws[1])):1
  tri(A,B,E,0x88ebfc,dim);tri(A,E,D,0x376080,dim)
  tri(B,C,E,0xffffff,dim);tri(E,C,D,0x96faff,dim)
  tri(A,point(12,-1,2),point(12,1,2),0xffc663,dim)
 }
 function render(){
  if(center<0||Math.abs(p.x-center)>420)rebuild()
  data=[]
  if(gl){gl.viewport(0,0,canvas.width,canvas.height)
  gl.uniform4f(camera,p.x,p.y,2/W,2/H);gl.uniform2f(size,canvas.width,canvas.height)
  gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT)
  submit(fixed,count)
  // Keep actors readable through the foreground canopy.
  gl.clear(gl.DEPTH_BUFFER_BIT)}
  for(const d of loot){
   if(Math.abs(d.x-p.x)>W/2+50||Math.abs(d.y-p.y)>H*.65+80)continue
   const c=d.slot==null?(d.elite?0xde98ff:0x68ffcf):parseInt(tints[d.grade].slice(1),16)
   ring(d.x,d.y,3,5,0,14,c,5,1,0,1.3)
   if(d.slot!=null){
    disk(d.x,d.y,1,12,c,.35)
    ring(d.x,d.y,4,1.8,.4,24+Math.sin(time*3)*3,c,6,.65)
   }
  }
  for(let e of nearby){
   if(e.hp<=0||Math.abs(e.x-p.x)>W/2+50||Math.abs(e.y-p.y)>H*.65+80)continue
   const {x,y}=e,elite=e.boss||e.max===90,ash=e.hy>=1800
   const pulse=Math.sin(time*5+e.hx),s=e.boss?2.05:elite?1.33:1
   const h=12+2*pulse,hide=ash?0xb4432d:0x6c3e88
   disk(x,y,0,17*s,0x12212c,.77)
   const start=data.length
   for(const side of [-1,1]){
    for(let j=-1;j<=1;j++){
     const reach=side*(16+(e.moving?3:.65)*Math.sin(time*(e.moving?10:3)+j+side))
     tri([side*7,j*5,h],[reach,j*10,3],[side*9,j*5+5,h],0x9a678a,1)
     ring(reach,j*10,1,3,1,6,0x35213e,5)
    }
    ring(side*11,3,h,5,1,elite?20:11,elite?0xfbc14c:0xe5ae87,5)
    ring(side*9,8,4,1,4,9,0xffdfb9,5)
   }
   ring(0,0,3,10,14,h,0x39223f)
   ring(0,-3,h,14,7,11,hide,7)
   ring(0,7,h-3,10,8,8,0x291933)
   for(const side of [-1,1]){
    disk(side*4,13,h+5,2.6,ash?0xffff80:0xff7868)
    tri([side,13,h+6],[side*11,9,h+8],[side*8,5,h+12],elite?0xffb943:0xcc749a,1)
   }
   for(let j=0;j<3;j++)ring(0,-10+j*5,h+6,4,0,9+j*2,elite?0xfaa740:0xb95998,5)
   if(ash){
    for(const side of [-1,1]){
     const tip=[side*23,-14,h+15+pulse*3]
     tri([side*7,3,h+5],tip,[side*16,-3,h],0xe15822,1)
     tri([side*7,3,h+5],[side*9,-6,h+10],tip,0xffbc48,1)
     ring(side*8,5,h+4,4,0,16,0x351e36,5)
    }
    ring(0,0,h+7,6,0,9,0xff8420,5,1,0,1.3)
   }
   const a=e.heading??Math.sin(e.hx)*3,co=Math.cos(a),si=Math.sin(a)
   for(let i=start;i<data.length;i+=6){
    const X=data[i],Y=data[i+1]
    data[i]=x+s*(X*co-Y*si);data[i+1]=y+s*(X*si+Y*co);data[i+2]*=s
   }
  }
  const {x,y}=p
  const stride=Math.sin(motion.step)*motion.pace
  const lift=Math.abs(stride)*2+.55*Math.sin(time*3)
  disk(x,y,0,18,0x142931,.73)
  const start=data.length
  // The local +Y axis points forward. Rotate the outfit as a single mesh.
  if(p.suit==='none'){
   const skin=0xc98764
   for(const side of [-1,1]){
    ring(side*4,side*stride*5,1,3,4,13,skin)
    ring(side*9,-side*stride*4,12,3,3,13,skin)
   }
   ring(0,0,10,8,7,7,0x253654)
   ring(0,0,17,7,9,10,skin)
   if(p.body==='Female')ring(0,0,21,9,9,6,0x253654)
   ring(0,0,27,7,9,11,skin)
   ring(0,-2,36,10,7,5,0x442b28)
   if(p.body==='Female')ring(0,-8,23,5,7,15,0x442b28)
   for(const side of [-1,1])disk(side*3,7,36,1.5,0x221721)
  }else{
   const gale=p.suit==='ember'&&p.gear[1]?.set==='gale'
   const ember=p.suit==='ember'&&!gale
   const tint=(id,base)=>p.worn[id]==null?base:({cinder:0xda5425,gale:0x26bd9e}[p.gear[id]?.set]??base)
  for(const side of [-1,1]){
   const foot=side*stride
   ring(side*5,foot*6,1+Math.max(0,foot)*3,4.8,4,10,tint(6,0x192438))
   ring(side*5,foot*5,7,4.5,4.5,2,0xd4a055)
   ring(side*11,-foot*5,12,4.5,5,12,tint(5,ember?0x63213a:0x24385e))
   ring(side*11,-foot*5,15,5,5,3,0xe8a545)
   ring(side*11,0,22,7,6,4,0xffba51)
   ring(side*11,0,26,6,2,4,0x387ea4)
   const wave=3*Math.sin(time*5+side)+stride*3
   const tail=[side*12+wave,-25-motion.pace*8,6+wave*.6]
   tri([side*3,-7,26],[side*10,-5,24],tail,gale?0x287474:0xd84936,1)
   tri([side*3,-7,26],tail,[wave,-22,9],0x8e2741,1)
   tri([side*10,-5,24],[side*11,-5,23],tail,0xffc555,1)
  }
  ring(0,-2,7,13,8,17,tint(1,0x185184))
  ring(0,0,14,10,10,3,0xffc166)
  ring(0,0,23,12,9,5,0xc63e36)
  ring(0,9,17,4,3,6,0xffbd56,4)
  disk(0,11,23,2,0x72ffff)
  ring(0,0,27,10,12,9,0x193761)
  ring(0,0,36,12,7,7,tint(0,ember?0xd64b29:0x327bb0))
  ring(0,0,43,7,1,3,ember?0xff962b:0x4da6bc)
  ring(0,6,29,8,7,7,0x09182b)
  ring(0,5,36,9,8,2,0xffc258)
  for(const side of [-1,1])disk(side*3,12,36,2,0x87ffff)
  ring(0,10,38,3,0,6,0xffcb68,4)
   if(ember)for(const side of [-1,1])ring(side*9,0,36,4,0,15,0xffb735,5)
  }
  const cos=Math.cos(motion.heading),sin=Math.sin(motion.heading)
  for(let i=start;i<data.length;i+=6){
   const X=data[i],Y=data[i+1]
   data[i]=x+X*cos-Y*sin
   data[i+1]=y+X*sin+Y*cos
   if(data[i+2]>10)data[i+2]+=lift
  }
  if(!active)for(const gun of guns){
   const co=Math.cos(gun.a),si=Math.sin(gun.a),start=data.length
   ring(-5,0,10,5,4,9,0x674437,4,1,.785)
   ring(1,0,17,13,13,6,0x304565,4,.43,.785)
   ring(3,0,23,10,10,2,0xd5e4fb,4,.24,.785)
   ring(-6,0,22,4,3,4,0xe7a640,6)
   disk(-6,0,27,2,0x71ffff)
   ring(11,0,17,4,4,7,0xd09244,4,1.4,.785)
   if(gun.kick>.45){
    for(const side of [-1,1])
     tri([13,0,21],[19,side*6,21],[13+17*gun.kick,0,21],0xffdc73,1.4)
   }
   for(let i=start;i<data.length;i+=6){
    const X=data[i]-gun.kick*6,Y=data[i+1]
    data[i]=gun.x+X*co-Y*si;data[i+1]=gun.y+X*si+Y*co
    data[i+2]+=gun.lift+gun.kick*X*.21
   }
  }
  if(active){
   ring(fanBody.x,fanBody.y,29,7,6,5,0xffb340)
   disk(fanBody.x,fanBody.y,35,3,0x42ffff)
  }
  blades.forEach(blade)
  for(let b of bul)disk(b.x,b.y,18,3,0xffdf88)
  if(software)return software(data)
  gl.bindBuffer(gl.ARRAY_BUFFER,moving);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(data),gl.DYNAMIC_DRAW)
  submit(moving,data.length/6)
 }
 return render
}
// Software depth buffer uses the same triangles and orthographic projection.
// Bake static geometry once. Only rasterize actors again during play.
function softwareGrove(canvas,terrain,left){
 const ctx=canvas.getContext('2d')
 const map=document.createElement('canvas')
 map.width=2000;map.height=2360
 function raster(vertices,w,h,ox,oy,scale,background){
  const img=new ImageData(w,h),pixels=img.data,z=new Float32Array(w*h)
  z.fill(-Infinity)
  for(let i=0;i<vertices.length;i+=18){
   const x=(vertices[i]-ox)*scale,y=(.8*vertices[i+1]-.6*vertices[i+2]-oy)*scale
   const u=(vertices[i+6]-vertices[i])*scale,v=(.8*vertices[i+7]-.6*vertices[i+8]-oy)*scale-y
   const a=(vertices[i+12]-vertices[i])*scale,b=(.8*vertices[i+13]-.6*vertices[i+14]-oy)*scale-y
   const det=u*b-v*a
   if(Math.abs(det)<.00001)continue
   const left=Math.max(0,Math.floor(x+Math.min(0,u,a))),right=Math.min(w,Math.ceil(x+Math.max(0,u,a)))
   const top=Math.max(0,Math.floor(y+Math.min(0,v,b))),bottom=Math.min(h,Math.ceil(y+Math.max(0,v,b)))
   const light=background?1+.08*Math.sin(vertices[i]*.027+vertices[i+1]*.012)*Math.sin(vertices[i+1]*.032):1
   for(let Y=top;Y<bottom;Y++)for(let X=left;X<right;X++){
    const dx=X+.5-x,dy=Y+.5-y,s=(dx*b-dy*a)/det,t=(dy*u-dx*v)/det
    if(s<-.00001||t<-.00001||s+t>1.00001)continue
    const depth=vertices[i+2]*(1-s-t)+vertices[i+8]*s+vertices[i+14]*t,j=Y*w+X
    if(depth<=z[j])continue
    z[j]=depth
    for(let k=0;k<3;k++)pixels[j*4+k]=255*light*vertices[i+3+k]
    pixels[j*4+3]=255
   }
  }
  return img
 }
 map.getContext('2d').putImageData(raster(terrain,map.width,map.height,left-100,-100,1,true),0,0)
 const layer=document.createElement('canvas')
 return actors=>{
  const x=p.x-W/2,y=p.y*.8-H/2
  ctx.setTransform(canvas.width/W,0,0,canvas.height/H,0,0)
  ctx.fillStyle='#112432';ctx.fillRect(0,0,W,H)
  ctx.drawImage(map,left-100-x,-100-y)
  if(layer.width!==W||layer.height!==H){layer.width=W;layer.height=H}
  layer.getContext('2d').putImageData(raster(actors,W,H,x,y,1,false),0,0)
  ctx.drawImage(layer,0,0)
 }
}

