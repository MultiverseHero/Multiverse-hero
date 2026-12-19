extends "res://mesh_factory.gd"
const Guard:=preload("res://sentinel.gd")
const TAGS:=[&"ranged",&"projectile",&"spectral"]
enum State { DOCKED, SEEK, RECOVER, RETURNING }
class Blade extends Node3D:
 var state:State=State.DOCKED
 var target:Guard
 var previous:Guard
 var delay:=0.0
var blades:Array[Blade]=[]
var damage:=0
var kills:=0
var time_alive:=0.0
var hinge:=Node3D.new()
var ribs:Array[Node3D]=[]
const UNIT:=0.037
const BASE_DAMAGE:=8
var strike_power:=BASE_DAMAGE
signal pulse_heal(amount:int)
signal charm_proc(kind:int,at:Vector3)
var charm:=-1
var combo:=0
var last_foe:Guard
func set_charm(kind:int) -> void:
 if kind!=charm:
  charm=kind
  combo=0
  last_foe=null

func inflict(foe:Guard,power:int) -> void:
 if foe.hp<=0:
  return
 damage+=mini(power,foe.hp)
 foe.take_hit(power)
 if foe.hp==0:
  kills+=1
  defeated.emit(foe.position)

func strike(foe:Guard,guards:Array[Guard]) -> void:
 if charm==0 and foe!=last_foe:
  combo=0
 last_foe=foe
 if charm>=0:
  combo+=1
 var proc:bool=combo>=(4 if charm==0 else 6)
 var where:Vector3=foe.position
 inflict(foe,strike_power+(roundi(strike_power*0.5) if proc and charm==0 else 0))
 if foe.hp<=0 and charm==0:
  combo=0
 if not proc:
  return
 combo=0
 charm_proc.emit(charm,where)
 if charm==1:
  for other:Guard in guards:
   if other!=foe and other.hp>0 and absf(other.position.y-where.y)<0.6 and other.position.distance_to(where)<=3.2:
    inflict(other,maxi(1,roundi(strike_power*0.6)))
 elif charm==2:
  pulse_heal.emit(3)

func forge_blade(blade:Node3D) -> void:
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var points:=[Vector3(-0.072,0,0.24),Vector3(0,0,-0.51),Vector3(0.072,0,0.24),Vector3(0,0,0.35)]
 for face:int in 4:
  for vertex:Vector3 in [points[face],points[(face+1)%4],Vector3(0,0.064,0.13)]:
   surface.set_color(Color("#abffff" if face==0 else "#19deff" if face==1 else "#169cc5"))
   surface.add_vertex(vertex)
 surface.generate_normals()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 surface.set_material(mat)
 var edge:=MeshInstance3D.new()
 edge.mesh=surface.commit()
 blade.add_child(edge)
 shape("box","#084478",Vector3(0,0,0.34),Vector3(0.159,0.075,0.049),Vector3.ZERO,blade)
 shape("box",GOLD,Vector3(0,0,0.415),Vector3(0.044,0.057,0.134),Vector3.ZERO,blade)
func make_leaf(rib:Node3D,index:int) -> void:
 var panel:=SurfaceTool.new()
 panel.begin(Mesh.PRIMITIVE_TRIANGLES)
 var widths:=[0.048,0.092,0.097]
 var radii:=[0.39,0.758,0.81]
 for band:int in 2:
  for corner:int in [0,1,2,2,1,3]:
   var row:int=band+(corner>>1)
   var side:float=-1.0 if corner%2==0 else 1.0
   var tone:=Color("#ffd486" if band==1 else ("#108fa9" if index%2 else "#08517d"))
   panel.set_color(tone)
   panel.add_vertex(Vector3(widths[row]*side,0.045,-radii[row]))
 panel.generate_normals()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 panel.set_material(mat)
 var leaf:=MeshInstance3D.new()
 leaf.mesh=panel.commit()
 rib.add_child(leaf)
 shape("box",GOLD,Vector3(0,0,-0.225),Vector3(0.023,0.038,0.45),Vector3.ZERO,rib)

func _ready() -> void:
 add_child(hinge)
 shape("box",GOLD,Vector3(0,0,0.106),Vector3(0.069,0.07,0.205),Vector3.ZERO,hinge)
 shape("orb",GOLD,Vector3.ZERO,Vector3(0.19,0.16,0.11),Vector3.ZERO,hinge)
 for i:int in 12:
  var axis:float=lerpf(-2.7,-0.44,i/11.0)
  var rib:=Node3D.new()
  hinge.add_child(rib)
  rib.rotation.y=-axis-PI/2
  ribs.append(rib)
  make_leaf(rib,i)
  var blade:=Blade.new()
  add_child(blade)
  blades.append(blade)
  forge_blade(blade)
signal defeated(at:Vector3)
enum Motion { WANDER, WATCH, ENGAGE, FOLLOW }
var motion:=Motion.FOLLOW
var destination:=Vector3.ZERO
var drift:=Vector3.ZERO
var pause:=0.0
var initialized:=false
var mind:=RandomNumberGenerator.new()
func navigate(dt:float,origin:Vector3,guards:Array[Guard],enabled:bool) -> void:
 var center:=origin+UP*0.93
 if not initialized:
  mind.seed=115
  hinge.position=center+Vector3.RIGHT*1.35
  initialized=true
 var focus:Guard=null
 if enabled:
  for enemy:Guard in guards:
   if eligible(enemy,origin) and (focus==null or enemy.position.distance_squared_to(hinge.position)<focus.position.distance_squared_to(hinge.position)):
    focus=enemy
 if (not enabled and origin.y<4.99 and origin.z<13.5 and origin.x<10.0) or hinge.position.distance_to(center)>4.2:
  motion=Motion.FOLLOW
  destination=center+Vector3(0.98,0,0.42)
 elif focus!=null:
  motion=Motion.ENGAGE
  destination=center+(focus.position+UP*0.93-center).limit_length(2.25)
 elif motion==Motion.WATCH and pause>0 and destination.distance_to(center)<3.4:
  pause-=dt
 elif motion!=Motion.WANDER or destination.distance_to(center)>3.4:
  var angle:=mind.randf_range(0,TAU)
  destination=center+Vector3(cos(angle),0,sin(angle))*mind.randf_range(1.35,2.75)
  if origin.y>=4.99:
   destination.z=clampf(destination.z,-11.8,-8.35)
  elif origin.x<10.0 and destination.z< -7.25:
   destination.z=-7.25
  motion=Motion.WANDER
 elif hinge.position.distance_to(destination)<0.28:
  motion=Motion.WATCH
  pause=mind.randf_range(0.32,0.94)
 var relaxed:bool=motion==Motion.WANDER or motion==Motion.WATCH
 var speed:float=1.72 if relaxed else 7.6
 var offset:=destination-hinge.position
 var lateral:=Vector3(-offset.z,0,offset.x).limit_length(1.0)
 var curve:float=0.96*sin(time_alive*1.83)+0.35*cos(time_alive*2.37)
 var desired:Vector3=(offset*3.1+lateral*curve).limit_length(speed)
 desired.y+=0.46*cos(time_alive*2.78)+0.16*sin(time_alive*4.15)
 drift=drift.lerp(desired,1.0-exp(-dt*(4.8 if relaxed else 6.8)))
 hinge.position+=drift*dt
 hinge.scale=Vector3(1.17,1,1.88)
 hinge.rotation=Vector3(PI*0.5-0.21+0.041*sin(time_alive*2.35),0.13*sin(time_alive*1.23),clampf(-drift.x*0.018,-0.055,0.055))

func tick(dt:float,origin:Vector3,guards:Array[Guard],enabled:bool) -> void:
 time_alive+=dt
 navigate(dt,origin,guards,enabled)
 # A breath changes the aperture, never projectile speed or recovery.
 var pulse:float=time_alive*1.78+0.21*sin(0.73*time_alive)
 var half_span:float=1.105+0.119*sin(pulse)+0.021*sin(2.0*pulse-0.75)
 for j:int in ribs.size():
  ribs[j].scale.x=half_span/1.12
  ribs[j].rotation.y=lerpf(half_span,-half_span,j/11.0)
 for i:int in blades.size():
  var b:Blade=blades[i]
  var a:float=-ribs[i].rotation.y
  var dock:=hinge.position+hinge.basis*Vector3(sin(a),0,-cos(a))*22*UNIT
  if b.state==State.DOCKED:
   b.position=dock
  if not enabled:
   b.target=null
  elif not eligible(b.target,origin):
   b.target=seek(b,origin,guards)
  var goal:=dock
  var speed:float=255.0*UNIT
  if b.delay>0.0:
   b.delay-=dt
   b.state=State.RECOVER
   if enabled and eligible(b.previous,origin):
    var angle:float=i*TAU/12
    goal=b.previous.position+UP*0.8+Vector3(cos(angle),0,sin(angle))*27*UNIT
    speed=250.0*UNIT
   else:
    goal=b.position
  elif b.target!=null:
   b.state=State.SEEK
   goal=b.target.position+UP*0.8
  else:
   b.state=State.RETURNING
  var diff:=goal-b.position
  if diff.length_squared()>0.00001:
   b.rotation=Vector3(atan2(diff.y,Vector2(diff.x,diff.z).length()),atan2(-diff.x,-diff.z),0)
  b.position=b.position.move_toward(goal,speed*dt)
  if b.state==State.SEEK and b.position.distance_to(goal)<=4*UNIT:
   var victim:Guard=b.target
   b.previous=victim
   b.target=null
   b.delay=0.73
   b.state=State.RECOVER
   strike(victim,guards)
  elif b.state==State.RETURNING and b.position.is_equal_approx(dock):
   b.state=State.DOCKED
   b.basis=(hinge.basis*ribs[i].basis).orthonormalized()
  ribs[i].visible=b.state==State.DOCKED
  b.scale=Vector3.ONE*(0.82 if b.state==State.DOCKED else 1.02)

func eligible(enemy:Guard,origin:Vector3) -> bool:
 return enemy!=null and enemy.hp>0 and absf(origin.y-enemy.position.y)<0.6 and Vector2(origin.x-enemy.position.x,origin.z-enemy.position.z).length()<=165*UNIT

func seek(blade:Blade,origin:Vector3,guards:Array[Guard]) -> Guard:
 var chosen:Guard=null
 var best:float=INF
 for enemy:Guard in guards:
  if not eligible(enemy,origin):
   continue
  var score:float=blade.position.distance_to(enemy.position+UP*0.8)/UNIT
  for other:Blade in blades:
   if other!=blade and other.target==enemy:
    score+=400.0
  if enemy==blade.previous:
   score+=8000.0
  if score<best:
   best=score
   chosen=enemy
 return chosen
