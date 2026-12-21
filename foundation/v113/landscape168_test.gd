extends SceneTree
const World:=preload("res://sanctuary.gd")
const Points:=[Vector3(0,5,-9.54),Vector3.ZERO,Vector3(-18,0,1),Vector3(23,0,1.8),Vector3(14,1,-21),Vector3(0,4,45)]
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 var batches:=0
 var triangles:=0
 var pieces:=0
 var vertices:=0
 var bytes:=0
 var unique:Dictionary={}
 var projected:Array[int]=[0,0,0,0,0,0]
 var visible:Array[int]=[0,0,0,0,0,0]
 var view_basis:=Basis(Vector3.RIGHT,deg_to_rad(57.0))
 # The sky plane is followed by all static terrain, ending at the first petal.
 var seen_sky:=false
 for node:Node in g.get_children():
  if node==g.petals[0]:break
  if not seen_sky:
   if node is MeshInstance3D and node.mesh is PlaneMesh:seen_sky=true
   continue
  var count:=1
  var mesh:Mesh
  var bounds:AABB
  if node is MultiMeshInstance3D:
   var mm:MultiMesh=node.multimesh
   count=mm.instance_count
   mesh=mm.mesh
   bounds=node.get_meta("test_box") if node.has_meta("test_box") else mm.get_aabb()
  elif node is MeshInstance3D:
   mesh=node.mesh
   bounds=mesh.get_aabb()
  else:continue
  assert(mesh!=null and count>0)
  if not unique.has(mesh):
   unique[mesh]=true
   var arrays:=mesh.surface_get_arrays(0)
   vertices+=arrays[Mesh.ARRAY_VERTEX].size()
   for channel in arrays:
    if channel!=null:bytes+=channel.to_byte_array().size()
  var n:=floori(mesh.get_faces().size()/3.0)*count
  triangles+=n
  pieces+=count
  batches+=1
  for i:int in Points.size():
   var view_box:Vector3=view_basis*(bounds.position-Points[i]-g.offset)
   var screen:=Transform3D(view_basis,view_box)*AABB(Vector3.ZERO,bounds.size)
   if absf(screen.get_center().x)<10.6875+screen.size.x/2 and absf(screen.get_center().y)<19+screen.size.y/2:
    projected[i]+=n
    visible[i]+=1
 print("Unique geometry: ",vertices," vertices, ",bytes," bytes in CPU arrays")
 print("Static terrain: ",pieces," pieces, ",triangles," triangles, ",batches," render groups")
 print("Projected triangle upper bounds ",projected)
 print("Projected groups ",visible)
 assert(triangles>10000 and triangles<85000 and batches>0 and batches<=85)
 assert(vertices<32000 and bytes<2100000)
 for n:int in projected:assert(n>0 and n<50000)
 quit()
