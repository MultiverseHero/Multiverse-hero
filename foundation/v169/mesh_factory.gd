extends Node3D

const UP:=Vector3.UP
const GOLD:="#e8a74a"
const STONE:="#e8c39d"
const DARK:="#283452"
const SEA:="#166470"
const LIGHT:="#78ffff"
var meshes:Dictionary[String,Mesh]={}
var groups:Dictionary[String,Array]={}
var palette:Dictionary[String,PackedColorArray]={}
var rng:=RandomNumberGenerator.new()
func shape(kind:String,tint:String,p:Vector3,sz:Vector3,rot:Vector3=Vector3.ZERO,parent:Node3D=null) -> Node3D:
 var scenery:=parent==null
 var paved:=kind in ["box","disc"] and tint in [STONE,"#e6bd98","#e9c8a7","#e9c19f"]
 var paint:=scenery and not paved and tint not in [GOLD,LIGHT,"#dfacff","#ffed86"]
 var key:String=kind+("@terrain" if scenery else "")+("paint" if paint else tint)
 if not meshes.has(key):
  var mesh:PrimitiveMesh
  if kind=="box":
   mesh=BoxMesh.new()
  elif kind=="orb":
   var ball:=SphereMesh.new()
   ball.radial_segments=6 if scenery else 9
   ball.rings=1 if scenery else 4
   mesh=ball
  elif kind=="ring":
   var hoop:=TorusMesh.new()
   hoop.inner_radius=0.466
   hoop.outer_radius=0.5
   hoop.rings=32 if scenery else 48
   hoop.ring_segments=4 if scenery else 6
   mesh=hoop
  else:
   var tube:=CylinderMesh.new()
   tube.height=1
   if scenery:tube.rings=0
   tube.radial_segments=48 if kind=="disc" else 7
   if kind=="cone":
    tube.top_radius=0
   if kind=="rock":
    tube.bottom_radius=0.22
   mesh=tube
  var mat:=StandardMaterial3D.new()
  mat.metallic_specular=0.15
  if paint:
   mat.vertex_color_use_as_albedo=true
   mat.vertex_color_is_srgb=true
   palette[key]=PackedColorArray()
  else:
   mat.albedo_color=Color(tint)
  mat.roughness=0.38 if tint==GOLD else 0.93
  mat.metallic=0.24 if tint==GOLD else 0.0
  if tint in [LIGHT,"#dfacff","#ffed86"]:
   mat.emission_enabled=true
   mat.emission=Color(tint)
   mat.emission_energy_multiplier=1.15
  if paved:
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
  if paint:palette[key].append(Color(tint))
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
  # A single world-wide MultiMesh draws distant islands with nearby props.
  var regions:Dictionary[int,Array]={}
  var colored:=palette.has(key)
  var colors:Dictionary[int,PackedColorArray]={}
  for index:int in data.size():
   var pose:Transform3D=data[index]
   var at:=pose.origin
   var region:=0
   if at.z< -12.5 or (at.x>9 and at.z< -6):region=1
   elif at.z>28:region=2
   elif at.z>10:region=3
   elif at.x>10:region=4
   elif at.x< -8:region=5
   if not regions.has(region):regions[region]=[]
   regions[region].append(pose)
   if colored:
    if not colors.has(region):colors[region]=PackedColorArray()
    colors[region].append(palette[key][index])
  for region:int in regions:
   var subset:Array=regions[region]
   var m:=MultiMesh.new()
   m.transform_format=MultiMesh.TRANSFORM_3D
   m.mesh=meshes[key]
   m.use_colors=colored
   m.instance_count=subset.size()
   for j:int in subset.size():
    m.set_instance_transform(j,subset[j])
    if colored:m.set_instance_color(j,colors[region][j])
   var cluster:=MultiMeshInstance3D.new()
   cluster.multimesh=m
   if DisplayServer.get_name()=="headless":
    var local_box:=m.mesh.get_aabb()
    var test_box:AABB=subset[0]*local_box
    for placement:Transform3D in subset:
     test_box=test_box.merge(placement*local_box)
    cluster.set_meta("test_box",test_box)
   if key.begins_with("orb") or key.begins_with("ring"):
    cluster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   add_child(cluster)
 groups.clear()
 palette.clear()
 for key:String in meshes.keys():
  if key.contains("@terrain"):meshes.erase(key)

func post(p:Vector3,h:float) -> void:
 shape("tube",STONE,p+UP*h*0.5,Vector3(0.43,h,0.43))
 for y:float in [0.12,h]:
  shape("tube",GOLD,p+UP*y,Vector3(0.56,0.14,0.56))
 shape("orb","#ffed86",p+UP*(h+0.17),Vector3.ONE*0.28)

