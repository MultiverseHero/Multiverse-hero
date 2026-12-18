extends "res://mesh_factory.gd"
const Guard:=preload("res://sentinel.gd")
const TAGS:=[&"ranged",&"projectile",&"pierce",&"spectral"]
enum State { DOCKED, OUTBOUND, RETURNING }
class Blade extends Node3D:
 var state:State=State.DOCKED
 var direction:=Vector3.ZERO
 var remaining:=0.0
 var hit:Array[Guard]=[]
 var delay:=0.0
var blades:Array[Blade]=[]
var cursor:=0
var cadence:=0.0
var damage:=0
var kills:=0
var time_alive:=0.0
var hinge:=Node3D.new()
var ribs:Array[Node3D]=[]
const UNIT:=0.037
func _ready() -> void:
 add_child(hinge)
 shape("disc",GOLD,Vector3.ZERO,Vector3(0.30,0.08,0.30),Vector3.ZERO,hinge)
 shape("disc",SEA,UP*0.05,Vector3(0.15,0.04,0.15),Vector3.ZERO,hinge)
 for i:int in 12:
  var axis:float=lerpf(-2.7,-0.44,i/11.0)
  var rib:=Node3D.new()
  hinge.add_child(rib)
  rib.rotation.y=-axis-PI/2
  ribs.append(rib)
  shape("box",GOLD,Vector3(0,0,-11*UNIT),Vector3(0.043,0.046,22*UNIT),Vector3.ZERO,rib)
  var blade:=Blade.new()
  add_child(blade)
  blades.append(blade)
  shape("cone","#064568",Vector3.ZERO,Vector3(0.24,0.93,0.24),Vector3(-PI/2,0,0),blade)
  shape("cone",LIGHT,Vector3(0,0.105,0.04),Vector3(0.135,0.81,0.13),Vector3(-PI/2,0,0),blade)
  shape("box",GOLD,Vector3(0,0.035,0.33),Vector3(0.36,0.1,0.1),Vector3.ZERO,blade)
func tick(dt:float,origin:Vector3,guards:Array[Guard],enabled:bool) -> void:
 time_alive+=dt
 hinge.position=origin+Vector3(28*UNIT,0.79+0.045*sin(time_alive*3),-7*UNIT)
 cadence-=dt
 var chosen:Guard=null
 var best:=3.55
 if enabled and cadence<=0:
  for guard:Guard in guards:
   var d:float=origin.distance_to(guard.position)
   if guard.hp>0 and d<best and absf(origin.y-guard.position.y)<0.6:
    chosen=guard
    best=d
 for i:int in 12:
  var b:Blade=blades[i]
  var a:float=-ribs[i].rotation.y
  var dock:=hinge.position+Vector3(sin(a),0,-cos(a))*22*UNIT
  ribs[i].visible=b.state==State.DOCKED
  b.delay-=dt
  match b.state:
   State.DOCKED:
    b.position=dock
    b.rotation.y=-a
    b.scale=Vector3.ONE*(0.63)
    if i==cursor and chosen!=null and b.delay<=0:
     var delta_pos:=chosen.position-dock
     delta_pos.y=0
     b.direction=delta_pos.normalized() if delta_pos.length()>0.01 else Vector3.FORWARD
     b.remaining=delta_pos.length()+1.15
     ribs[i].visible=false
     b.state=State.OUTBOUND
     b.hit.clear()
     b.scale=Vector3.ONE
     cursor=(cursor+1)%12
     cadence=0.145
     chosen=null
   State.OUTBOUND:
    var old:=b.position
    var travel:float=minf(dt*12.0,b.remaining)
    b.position+=b.direction*travel
    b.remaining-=travel
    b.rotation.y=atan2(-b.direction.x,-b.direction.z)
    for guard:Guard in guards:
     if guard.hp<=0 or b.hit.has(guard):
      continue
     var point:=guard.position+UP*0.8
     if Geometry3D.get_closest_point_to_segment(point,old,b.position).distance_to(point)<0.63:
      b.hit.append(guard)
      damage+=mini(10,guard.hp)
      guard.take_hit(10)
      if guard.hp==0:
       kills+=1
    if b.remaining<=0:
     b.state=State.RETURNING
   State.RETURNING:
    var diff:=dock-b.position
    b.rotation.y=atan2(-diff.x,-diff.z)
    b.position=b.position.move_toward(dock,dt*15.0)
    if b.position.is_equal_approx(dock):
     b.state=State.DOCKED
     b.delay=0.12
