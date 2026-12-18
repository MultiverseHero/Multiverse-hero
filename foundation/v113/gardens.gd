extends "res://mesh_factory.gd"
var crowns:Array[Node3D]=[]
var petals:Array[Node3D]=[]
func gem(p:Vector3,k:float,tint:String) -> void:
 for side:int in [-1,1]:
  shape("cone",tint,p+UP*k*0.31*side,Vector3(0.62,0.64,0.62)*k,Vector3(0,0,0 if side==1 else PI))
func limb(start:Vector3,finish:Vector3,w:float) -> void:
 var axis:=finish-start
 var rot:=Quaternion(UP,axis.normalized()).get_euler()
 shape("tube","#69383b",(start+finish)*0.5,Vector3(w,axis.length()+w*0.36,w),rot)

func tree(p:Vector3,k:float) -> void:
 var side:float=signf(p.x)
 var fork:=p+Vector3(-0.56*side,1.35,-0.2)*k
 limb(p,fork,0.8*k)
 var high:=fork+Vector3(0.61*side,1.08,-0.54)*k
 limb(fork,high,0.58*k)
 var leaves:=SurfaceTool.new()
 leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i:int in 9:
  var a:float=i*2.4
  var d:=Vector3(cos(a),0,sin(a))
  limb(p+UP*0.45,p+d*1.36,0.25*k)
  var joint:=high if i%2 else fork
  var elbow:=joint+(d*1.06+UP*0.37)*k
  var tip:=elbow+(d*0.61+UP*rng.randf_range(0.46,1.0))*k
  limb(joint,elbow,0.32*k)
  limb(elbow,tip,0.19*k)
  var radius:float=rng.randf_range(0.84,1.41)*k
  for j:int in 72:
   var t:float=rng.randf()*TAU
   var r:float=sqrt(rng.randf())
   var pivot:=tip+Vector3(cos(t)*r,0.49-r*r*0.65+rng.randf_range(-0.21,0.21),sin(t)*r)*radius
   var tint:=Color("#b42140").lerp(Color("#fc5032"),1.0-r*0.82)
   if i%3==0 or j%6==0:
    tint=tint.lerp(Color("#ffad39"),0.62)
   var width:float=rng.randf_range(0.21,0.47)*k
   for n:int in 10:
    leaves.set_color(tint.lightened(0.06*(n%2)))
    leaves.set_normal(UP)
    leaves.add_vertex(pivot+UP*0.12)
    for m:int in [n,n+1]:
     var b:float=t+m*TAU/10
     leaves.set_color(tint.darkened(0.12*r))
     leaves.add_vertex(pivot+Vector3(cos(b),-0.14,sin(b))*width*(0.52 if m%2 else 1.0))
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.metallic_specular=0.0
 leaves.set_material(mat)
 var canopy:=MeshInstance3D.new()
 canopy.mesh=leaves.commit()
 add_child(canopy)
 crowns.append(canopy)

func gardens() -> void:
 for i:int in 64:
  var a:float=TAU*i/64
  var d:=Vector3(cos(a),0,sin(a))
  var rim:=d*8.86
  if rim.x<0 and absf(rim.z)<5.95:
   continue
  shape("rock","#477987",rim-UP*3.6,Vector3(rng.randf_range(1.1,1.73),rng.randf_range(5.6,7.1),1.42),Vector3(0,-a,-0.16))
  if absf(rim.x)<2.45 or (rim.x>0 and absf(rim.z)<4.1):
   continue
  shape("box",STONE,rim,Vector3(0.5,0.46,0.85),Vector3(0,-a,0))
  if i%6==0:
   post(rim,1.1)
   shape("ring",GOLD,rim+UP*1.27,Vector3.ONE*0.85,Vector3(1.1,0,a))
  if i%5==0:
   shape("rock","#ae9582",rim-d*0.84,Vector3(1.03,1.38,1.18),Vector3(0.4,a,0.36))
   gem(rim-d*1.21+UP*0.72,0.85,LIGHT if i%2 else "#dfacff")
  for j:int in 15:
   var bud:=rim-d*rng.randf_range(0.36,1.55)+Vector3(0.34*sin(a),0,-0.34*cos(a))*rng.randf_range(-1,1)
   shape("orb","#619753" if j%2 else "#b3ce51",bud,Vector3(0.32,0.68,0.32)*rng.randf_range(0.4,1.1),Vector3(0.45,a,j*0.62))
   if j%3==0:
    shape("orb","#fff3bd" if j%2 else "#ff6744",bud+UP*0.29,Vector3(0.14,0.12,0.14))
  if i%3==0:
   for v:int in 7:
    shape("orb","#548851",rim+d*0.45-UP*v*0.22,Vector3(0.39,0.56,0.34)*(1.1-v*0.09),Vector3(0,a,sin(v)))
 for i:int in 17:
  var p:=Vector3((-1 if i%2 else 1)*rng.randf_range(5,12),-11,rng.randf_range(-29,14))
  var r:float=rng.randf_range(0.48,1.47)
  shape("rock","#499bab",p-UP*2*r,Vector3(2,4,2)*r)
  shape("disc","#85c997",p,Vector3(2.02,0.16,2.02)*r)
  if i%3==0:
   post(p,1.0)
  for j:int in 6:
   var a:float=j*TAU/6
   shape("rock","#478c9b",p+Vector3(cos(a),-0.97,sin(a))*r*0.84,Vector3(0.68,2.07,0.57)*r)
   shape("orb","#60ad86",p+Vector3(cos(a),0.06,sin(a))*r*0.78,Vector3(0.55,0.35,0.63)*r)
