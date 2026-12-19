extends "res://mesh_factory.gd"
signal resolved(hit:bool)
enum Mode { REST, ROAM, HUNT, AIM, RECOVER, RETURN }
var mode:=Mode.REST
const LEASH:=8.5
const NOTICE:=2.85
var waypoint:=Vector3.ZERO
var turn:=0
var home:=Vector3.ZERO
var ray_time:=0.0
var timer:=0.0
var clock:=0.0
var rig:=Node3D.new()
var ray:Node3D
var feet:Array[Node3D]=[]
func reach() -> float:
 return 4.8 if caster else 1.25
signal elite_down
var elite:=false
var caster:=false
func _ready() -> void:
 if elite:
  hp=MAX_HP*3
  scale=Vector3.ONE*1.25
  shape("ring",GOLD,UP*1.45,Vector3(0.85,0.09,0.85),Vector3.ZERO,rig)
  for side:int in [-1,1]:
   shape("cone","#ed72ff",Vector3(0.32*side,1.53,0),Vector3(0.23,0.55,0.23),Vector3(0,0,-side*0.22),rig)
 if caster:
  shape("orb","#bd75ff",Vector3(0,1.43,0),Vector3.ONE*0.43,Vector3.ZERO,rig)
  shape("ring","#68ebff",Vector3(0,1.43,0),Vector3.ONE*0.83,Vector3(0.4,0,0),rig)
 home=position
 bar=shape("box","#c82b40",UP*1.52,Vector3(1,0.07,0.085),Vector3.ZERO,self)
 bar.visible=false
 clock=home.x
 timer=0.17+absf(sin(home.x*3.3))*1.45
 add_child(rig)
 shape("disc","#805b50",UP*0.09,Vector3(0.88,0.02,1.02),Vector3.ZERO,self)
 shape("orb",DARK,UP*0.51,Vector3(0.81,0.66,1.13),Vector3.ZERO,rig)
 shape("orb","#433552",Vector3(0,0.61,-0.45),Vector3(0.68,0.64,0.68),Vector3.ZERO,rig)
 for side:int in [-1,1]:
  shape("cone",GOLD,Vector3(0.24*side,0.97,-0.39),Vector3(0.21,0.52,0.25),Vector3(0.41,0,-side*0.38),rig)
  shape("orb","#ffed86",Vector3(side*0.15,0.72,-0.73),Vector3(0.12,0.1,0.11),Vector3.ZERO,rig)
  for z:int in [-1,1]:
   feet.append(shape("orb",DARK,Vector3(side*0.26,0.23,z*0.28),Vector3(0.23,0.42,0.26),Vector3.ZERO,rig))
 ray=shape("orb","#df8dff",Vector3.ZERO,Vector3.ONE,Vector3.ZERO,self)
 ray.top_level=true
 ray.visible=false

const MAX_HP:=520
var hp:=MAX_HP
var cooldown:=0.0
var bar:Node3D
var flash:=0.0
func take_hit(amount:int) -> void:
 if hp<=0:
  return
 if mode==Mode.REST or mode==Mode.ROAM:
  mode=Mode.HUNT
 hp=maxi(0,hp-amount)
 flash=0.12
 bar.visible=hp>0
 bar.scale.x=float(hp)/(MAX_HP*3 if elite else MAX_HP)
 if hp==0:
  visible=false
  ray.visible=false
  ray_time=0.0
  cooldown=14.0
  if elite:
   elite_down.emit()
func bound(p:Vector3,r:float) -> Vector3:
 if home.z>37:
  var hub:=Vector3(0,4,53) if home.z>50 else Vector3(signf(home.x)*5.9,4,44)
  var within:=hub+Vector3(p.x-hub.x,0,p.z-hub.z).limit_length(3.25)
  return within
 if home.x>9:
  var c:=Vector3(13,0,0)
  return c+(p-c).limit_length(4.0)
 var west:=Vector3(-8.2,0,0)
 if p.distance_to(west)<5.45 or p.length()<=r:
  return p
 var left:=west+(p-west).limit_length(5.4)
 var right:=p.limit_length(r)
 return left if left.distance_to(p)<right.distance_to(p) else right
func step(dt:float,target:Vector3,valid:bool) -> void:
 if hp<=0:
  cooldown-=dt
  if cooldown<=0 and target.distance_to(home)>3.0:
   position=home
   mode=Mode.REST
   hp=MAX_HP*3 if elite else MAX_HP
   visible=true
   bar.visible=false
  return
 ray_time=maxf(0,ray_time-dt)
 ray.visible=ray_time>0
 flash=maxf(0,flash-dt)
 rig.rotation.z=flash*1.9
 clock+=dt
 timer-=dt
 var offset:=target-position
 offset.y=0
 var dist:=offset.length()
 var nearby:bool=valid and absf(target.y-home.y)<0.5 and target.distance_to(home)<LEASH
 var old:=position
 match mode:
  Mode.REST,Mode.ROAM:
   if nearby and dist<(5.3 if caster else NOTICE):
    mode=Mode.HUNT
   elif mode==Mode.REST and timer<=0:
    turn+=1
    var angle:float=turn*2.4+home.x*4.1+home.z
    waypoint=bound(home+Vector3(cos(angle),0,sin(angle))*(1.0+0.42*sin(angle*3.2)),6.25)
    mode=Mode.ROAM
   elif mode==Mode.ROAM:
    position=position.move_toward(waypoint,dt*0.89)
    if position.is_equal_approx(waypoint):
     mode=Mode.REST
     timer=0.82+absf(sin(clock*1.7))*1.6
  Mode.HUNT:
   if not nearby:
    mode=Mode.RETURN
   else:
    if dist>0.01:
     rig.rotation.y=atan2(-offset.x,-offset.z)
    if dist<=reach():
     timer=0.32 if caster else 0.22
     mode=Mode.AIM
    else:
     position+=offset.normalized()*minf(2.65*dt,dist-1.0)
  Mode.AIM:
   if dist>0.01:
    rig.rotation.y=atan2(-offset.x,-offset.z)
   if timer<=0:
    mode=Mode.RECOVER
    timer=1.62 if caster else 1.15
    var hit:bool=nearby and dist<=reach()
    if hit and caster and dist>0.05:
     var beam:=offset-Vector3.UP*0.68
     ray.position=position+Vector3.UP*1.43+beam*0.5
     ray.rotation=Basis.looking_at(beam.normalized(),Vector3.UP).get_euler()
     ray.scale=Vector3(0.1,0.1,beam.length())
     ray_time=0.12
     ray.visible=true
    resolved.emit(hit)
  Mode.RECOVER:
   if timer<=0:
    mode=Mode.HUNT if nearby else Mode.RETURN
  Mode.RETURN:
   position=position.move_toward(home,dt*2.8)
   if position.is_equal_approx(home):
    mode=Mode.REST
 position=bound(position,6.55)
 if old!=position and mode!=Mode.HUNT:
  rig.rotation.y=atan2(old.x-position.x,old.z-position.z)
 var moving:bool=position!=old
 var pace:float=sin(clock*14.0) if moving else 0.0
 for i:int in 4:
  feet[i].rotation.x=pace*(0.75 if i==0 or i==3 else -0.75)
 rig.position.y=absf(pace)*0.08+0.03*sin(clock*3.0)
 rig.scale.y=0.7 if mode==Mode.AIM else 1.0
 rig.rotation.x=0.48*sin(PI*clampf((1.15-timer)/0.25,0,1)) if mode==Mode.RECOVER else 0.0
