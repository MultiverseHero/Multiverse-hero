extends "res://mesh_factory.gd"
const Guard:=preload("res://sentinel.gd")
const TAGS:=[&"ranged",&"projectile",&"spectral",&"piercing",&"sweep"]
enum State { DOCKED, SEEK, RECOVER, RETURNING }
class Blade extends Node3D:
 var state:State=State.DOCKED
 var lag:=0.0
 var last_hit:Dictionary[Guard,float]={}
 var touching:Dictionary[Guard,bool]={}
 var trail:MeshInstance3D
 var history:Array[Vector3]=[]
 var launch_from:=Vector3.ZERO
var blades:Array[Blade]=[]
var damage:=0
var kills:=0
var time_alive:=0.0
var hinge:=Node3D.new()
var ribs:Array[Node3D]=[]
const UNIT:=0.037
const BASE_DAMAGE:=8
var strike_power:=BASE_DAMAGE
func inflict(foe:Guard,power:int) -> void:
 if foe.hp<=0:
  return
 damage+=mini(power,foe.hp)
 foe.take_hit(power)
 if foe.hp==0:
  kills+=1
  defeated.emit(foe.position)

const FAN:=preload("res://fan.scn")
const MODEL_SCALE:=3.08
const DOCK_RADIUS:=0.382
const HALF_BLADE:=0.199
const FLIGHT_SCALE:=2.10
var flight_shape:=Basis.from_scale(Vector3(3.5,FLIGHT_SCALE,2.1))
const CONTACT_GAP:=0.73
var rings:Array[Node3D]=[]
var core:Node3D
var trail_material:=StandardMaterial3D.new()

func _ready() -> void:
 add_child(hinge)
 var model:=FAN.instantiate()
 add_child(model)
 trail_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 trail_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 trail_material.vertex_color_use_as_albedo=true
 trail_material.cull_mode=BaseMaterial3D.CULL_DISABLED
 for label:String in ["Astral_Dial","Pulse","Orbit_0","Orbit_1"]:
  var part:Node3D=model.find_child(label,true,false)
  part.reparent(hinge,false)
  if label=="Pulse":
   core=part
  elif label.begins_with("Orbit"):
   rings.append(part)
 for i:int in 12:
  var rib:=Node3D.new()
  hinge.add_child(rib)
  ribs.append(rib)
  var b:=Blade.new()
  add_child(b)
  blades.append(b)
  var edge:MeshInstance3D=model.find_child("Blade_%02d"%(i+1),true,false)
  edge.reparent(b,false)
  edge.transform=Transform3D(Basis.IDENTITY,Vector3.DOWN*HALF_BLADE)
  b.trail=MeshInstance3D.new()
  b.trail.mesh=ImmediateMesh.new()
  b.trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(b.trail)
 model.free()
 reset_wave()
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
 hinge.scale=Vector3.ONE*MODEL_SCALE
 hinge.rotation=Vector3(-0.96+0.06*sin(time_alive*2.35),0.13*sin(time_alive*1.23),clampf(-drift.x*0.026,-0.13,0.13))
 core.scale=Vector3.ONE*(1.0+0.09*sin(time_alive*3.3))
 for i:int in 2:
  var sign_dir:float=1.0 if i==0 else -1.0
  rings[i].rotation=Vector3(sign_dir*1.21+0.19*sin(time_alive*1.24+i),0.14*cos(time_alive+i),sign_dir*0.27*sin(time_alive*0.82))

# Only the leading edge chooses a route. Followers replay the same timed curve.
var lead:Guard
var last:Guard
var passed:Array[Guard]=[]
var route:Array[Vector3]=[]
var stamps:Array[float]=[]
var elapsed:=0.0
var leg:=0.0
var duration:=0.0
var start:=Vector3.ZERO
var control:=Vector3.ZERO
var inbound:=Vector3.ZERO
var direction:=Vector3.FORWARD
var wave:=0
var side:=1.0
const ORDER:=[5,6,4,7,3,8,2,9,1,10,0,11]

func reset_wave() -> void:
 lead=null
 last=null
 passed.clear()
 route.clear()
 stamps.clear()
 elapsed=0.0
 leg=0.0
 duration=0.0
 var wait:=0.0
 for index:int in ORDER:
  blades[index].lag=wait
  wait+=0.063+0.012*sin(2.39*index+wave)+0.009*cos(0.91*index+wave)
 wave+=1

func next_foe(origin:Vector3,guards:Array[Guard],from:Vector3) -> Guard:
 var best:Guard
 var score:=INF
 for pass_id:int in 2:
  for enemy:Guard in guards:
   if not eligible(enemy,origin) or passed.has(enemy):
    continue
   if enemy==last and pass_id==1:
    continue
   var cost:=from.distance_squared_to(enemy.position+UP*0.72)
   if cost<score:
    score=cost
    best=enemy
  if best!=null:
   return best
  passed.clear()
 return last if eligible(last,origin) else null

func guide(dt:float,origin:Vector3,guards:Array[Guard]) -> bool:
 if not eligible(lead,origin) or leg>=duration:
  if lead!=null and leg>=duration:
   last=lead
   if not passed.has(lead):
    passed.append(lead)
  var first:=route.is_empty()
  start=hinge.position if first else route.back()
  lead=next_foe(origin,guards,start)
  if lead==null:
   return false
  var offset:=lead.position+UP*0.72-start
  offset.y=0
  var gap:=offset.length()
  if first:
   direction=offset.normalized() if gap>0.01 else Vector3.FORWARD
   route.append(start)
   stamps.append(0.0)
  leg=0.0
  side=-side
  var flank:=Vector3(-direction.z,0,direction.x)*side
  if last==lead or (gap<0.55 and not first):
   duration=0.869+0.043*sin(time_alive*1.7)
   control=start+direction*3.35+UP*0.54
   inbound=(direction*0.25+flank*0.97).normalized()*3.4-UP*0.22
  else:
   duration=clampf(gap/9.6+0.12,0.34,1.46)
   var axis:=offset.normalized() if gap>0.01 else direction
   control=start+direction*minf(1.45,gap*0.4+0.31)+UP*0.35
   inbound=(axis+Vector3(-axis.z,0,axis.x)*side*0.41).normalized()*maxf(0.75,gap*0.39)
 leg+=dt
 elapsed+=dt
 var end:=lead.position+UP*0.72
 var next:=start.bezier_interpolate(control,end-inbound,end,minf(1,leg/duration))
 var heading:Vector3=next-route.back()
 heading.y=0
 if heading.length_squared()>0.00001:
  direction=heading.normalized()
 route.append(next)
 stamps.append(elapsed)
 while stamps.size()>2 and stamps[1]<elapsed-0.95:
  stamps.pop_front()
  route.pop_front()
 return true

func sample_route(at:float) -> Vector3:
 var hi:=clampi(stamps.bsearch(at),1,stamps.size()-1)
 var fraction:float=clampf((at-stamps[hi-1])/maxf(0.00001,stamps[hi]-stamps[hi-1]),0,1)
 return route[hi-1].lerp(route[hi],fraction)

func sweep(b:Blade,before:Vector3,guards:Array[Guard],origin:Vector3) -> void:
 var along:=b.basis.y.normalized()*HALF_BLADE*FLIGHT_SCALE
 var a:=before-along
 var z:=b.position+along
 for foe:Guard in guards:
  if not eligible(foe,origin):
   b.touching.erase(foe)
   continue
  var center:=foe.position+UP*0.72
  var near:=Geometry3D.get_closest_point_to_segment(center,a,z)
  var radius:float=0.55 if foe.elite else 0.44
  if near.distance_squared_to(center)>radius*radius:
   b.touching.erase(foe)
   continue
  if not b.touching.has(foe) and time_alive-float(b.last_hit.get(foe,-10.0))>=CONTACT_GAP:
   b.last_hit[foe]=time_alive
   inflict(foe,strike_power)
  b.touching[foe]=true

func ribbon(b:Blade) -> void:
 var strip:=b.trail.mesh as ImmediateMesh
 strip.clear_surfaces()
 if b.state!=State.SEEK:
  b.history.clear()
  return
 b.history.push_front(b.position-b.basis.y*HALF_BLADE)
 if b.history.size()>9:
  b.history.pop_back()
 if b.history.size()<2:
  return
 strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,trail_material)
 for j:int in b.history.size():
  var fade:=1.0-float(j)/float(b.history.size())
  var tangent:Vector3=b.history[maxi(0,j-1)]-b.history[mini(j+1,b.history.size()-1)]
  var edge:=tangent.cross(Vector3(0,0.84,0.54)).normalized()*0.093*fade
  strip.surface_set_color(Color(0.018,0.65,1.0,0.86*fade))
  strip.surface_add_vertex(b.history[j]+edge)
  strip.surface_add_vertex(b.history[j]-edge)
 strip.surface_end()

func tick(dt:float,origin:Vector3,guards:Array[Guard],enabled:bool) -> void:
 time_alive+=dt
 navigate(dt,origin,guards,enabled)
 var active:=enabled and guide(dt,origin,guards)
 if not active and not route.is_empty():
  reset_wave()
 var span:=1.438+0.044*sin(time_alive*1.72)
 for i:int in blades.size():
  var b:=blades[i]
  var rib:=ribs[i]
  rib.rotation.z=lerpf(-span,span,i/11.0)
  var dock:=hinge.transform*(rib.basis*Vector3.UP*DOCK_RADIUS)
  var aligned:Basis=hinge.basis*rib.basis
  var age:=elapsed-b.lag
  var before:=b.position
  if b.state==State.DOCKED:
   before=dock
  if active and age>=0:
   if b.state!=State.SEEK:
    b.launch_from=before
   b.state=State.SEEK
   var join:=smoothstep(0.0,0.215,age)
   b.position=b.launch_from.lerp(sample_route(age),join)
   var diff:=b.position-before
   if diff.length_squared()>0.000001 and diff.normalized().cross(UP).length_squared()>0.0001:
    var facing:=Basis.looking_at(diff.normalized(),UP)*Basis(Vector3.RIGHT,-PI/2)
    b.basis=facing.rotated(diff.normalized(),0.24*sin(6.1*age))*flight_shape
   elif age<=0.001:
    b.basis=aligned
   if age>0.018:
    sweep(b,before,guards,origin)
  else:
   b.touching.clear()
   b.position=before.move_toward(dock,dt*12.5)
   if b.position.distance_to(dock)<0.001:
    b.state=State.DOCKED
    b.position=dock
    b.basis=aligned
   else:
    b.state=State.RETURNING
    var dir:Vector3=(dock-b.position).normalized()
    if absf(dir.y)<0.999:
     b.basis=Basis.looking_at(dir,UP)*Basis(Vector3.RIGHT,-PI/2)*flight_shape
  rib.visible=b.state==State.DOCKED
  ribbon(b)

func eligible(enemy:Guard,origin:Vector3) -> bool:
 return enemy!=null and enemy.hp>0 and absf(origin.y-enemy.position.y)<0.6 and Vector2(origin.x-enemy.position.x,origin.z-enemy.position.z).length()<=165*UNIT

