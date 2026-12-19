extends Node3D

const UP:=Vector3.UP
const GOLD:="#e8a74a"
const STONE:="#e8c39d"
const DARK:="#283452"
const SEA:="#166470"
const LIGHT:="#78ffff"
var meshes:Dictionary[String,Mesh]={}
var groups:Dictionary[String,Array]={}
var rng:=RandomNumberGenerator.new()
func shape(kind:String,tint:String,p:Vector3,sz:Vector3,rot:Vector3=Vector3.ZERO,parent:Node3D=null) -> Node3D:
 var key:String=kind+tint
 if not meshes.has(key):
  var mesh:PrimitiveMesh
  if kind=="box":
   mesh=BoxMesh.new()
  elif kind=="orb":
   var ball:=SphereMesh.new()
   ball.radial_segments=9
   ball.rings=4
   mesh=ball
  elif kind=="ring":
   var hoop:=TorusMesh.new()
   hoop.inner_radius=0.466
   hoop.outer_radius=0.5
   hoop.rings=48
   hoop.ring_segments=6
   mesh=hoop
  else:
   var tube:=CylinderMesh.new()
   tube.height=1
   tube.radial_segments=48 if kind=="disc" else 7
   if kind=="cone":
    tube.top_radius=0
   if kind=="rock":
    tube.bottom_radius=0.22
   mesh=tube
  var mat:=StandardMaterial3D.new()
  mat.metallic_specular=0.15
  mat.albedo_color=Color(tint)
  mat.roughness=0.38 if tint==GOLD else 0.93
  mat.metallic=0.24 if tint==GOLD else 0.0
  if tint in [LIGHT,"#dfacff","#ffed86"]:
   mat.emission_enabled=true
   mat.emission=Color(tint)
   mat.emission_energy_multiplier=1.15
  if kind in ["box","disc"] and tint in [STONE,"#e6bd98","#e9c8a7","#e9c19f"]:
   var stone:=ShaderMaterial.new()
   stone.shader=preload("res://ivory.gdshader")
   stone.set_shader_parameter("base_color",Color(tint))
   stone.set_shader_parameter("paved",kind=="disc")
   mesh.material=stone
  else:
   mesh.material=mat
  meshes[key]=mesh
  groups[key]=[]
 var xform:=Transform3D(Basis.from_euler(rot).scaled_local(sz),p)
 if parent==null:
  groups[key].append(xform)
  return null
 var part:=MeshInstance3D.new()
 part.mesh=meshes[key]
 parent.add_child(part)
 part.transform=xform
 return part

func batch() -> void:
 for key:String in groups:
  var data:Array=groups[key]
  if data.is_empty():
   continue
  var m:=MultiMesh.new()
  m.transform_format=MultiMesh.TRANSFORM_3D
  m.mesh=meshes[key]
  m.instance_count=data.size()
  for j:int in data.size():
   m.set_instance_transform(j,data[j])
  var cluster:=MultiMeshInstance3D.new()
  cluster.multimesh=m
  add_child(cluster)
 for entries:Array in groups.values():
  entries.clear()

func post(p:Vector3,h:float) -> void:
 shape("tube",STONE,p+UP*h*0.5,Vector3(0.43,h,0.43))
 for y:float in [0.12,h]:
  shape("tube",GOLD,p+UP*y,Vector3(0.56,0.14,0.56))
 shape("orb","#ffed86",p+UP*(h+0.17),Vector3.ONE*0.28)

