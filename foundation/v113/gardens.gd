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
  for j:int in 26:
   var t:float=rng.randf()*TAU
   var r:float=sqrt(rng.randf())
   var pivot:=tip+Vector3(cos(t)*r,0.49-r*r*0.65+rng.randf_range(-0.21,0.21),sin(t)*r)*radius
   var tint:=Color("#b42140").lerp(Color("#fc5032"),1.0-r*0.82)
   if i%3==0 or j%6==0:
    tint=tint.lerp(Color("#ffad39"),0.62)
   var width:float=rng.randf_range(0.31,0.62)*k
   for n:int in 8:
    leaves.set_color(tint.lightened(0.06*(n%2)))
    leaves.set_normal(UP)
    leaves.add_vertex(pivot+UP*0.12)
    for m:int in [n,n+1]:
     var b:float=t+m*TAU/8
     leaves.set_color(tint.darkened(0.12*r))
     leaves.add_vertex(pivot+Vector3(cos(b),-0.14,sin(b))*width*(0.52 if m%2 else 1.0))
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.metallic_specular=0.0
 leaves.set_material(mat)
 leaves.index()
 var canopy:=MeshInstance3D.new()
 canopy.mesh=leaves.commit()
 add_child(canopy)
 crowns.append(canopy)

