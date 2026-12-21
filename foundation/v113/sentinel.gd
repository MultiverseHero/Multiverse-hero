extends "res://mesh_factory.gd"
signal resolved(hit:bool)
enum Mode { REST, ROAM, HUNT, AIM, RECOVER, RETURN }
var mode:=Mode.REST
const LEASH:=12.0
const NOTICE:=2.85
var waypoint:=Vector3.ZERO
var turn:=0
var home:=Vector3.ZERO
const MELEE_WINDUP:=0.43
const CAST_WINDUP:=0.62
const FLIGHT_SPEED:=7.5
const HIT_RADIUS:=0.39
var charge:Node3D
var bolt:Node3D
var swipe:Node3D
var shot_dir:=Vector3.FORWARD
var shot_from:=Vector3.ZERO
var last_target:=Vector3.ZERO
var traveled:=0.0
var flight_length:=0.0
var follow_through:=0.0
var timer:=0.0
var clock:=0.0
var rig:=Node3D.new()
var feet:Array[Node3D]=[]
func reach() -> float:
 return 4.8 if caster else 1.25
signal elite_down
var elite:=false
var caster:=false
var opening:=false
func recovery() -> float:
 var base:float=1.62 if caster else 1.15
 var windup:float=CAST_WINDUP if caster else MELEE_WINDUP
 return base+(base+windup)*0.25 if opening else base
func _ready() -> void:
 hp=max_health()
 if elite:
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
 if caster:
  charge=shape("orb","#ffed86",Vector3(0,1.43,0),Vector3.ONE,Vector3.ZERO,rig)
  charge.visible=false
  bolt=shape("orb","#dfacff",Vector3.ZERO,Vector3.ONE*0.39,Vector3.ZERO,self)
  bolt.top_level=true
  bolt.visible=false
  shape("orb","#ffed86",Vector3(0,0,-0.32),Vector3.ONE*0.78,Vector3.ZERO,bolt)
  for i:int in 3:
   shape("orb","#af64ed",Vector3(0,0,0.6+0.45*i),Vector3.ONE*(0.65-0.17*i),Vector3.ZERO,bolt)
 else:
  swipe=Node3D.new()
  rig.add_child(swipe)
  swipe.visible=false
  for i:int in 7:
   var a:float=(i-3)*0.21
   shape("orb","#ffed86" if i>2 else GOLD,Vector3(sin(a)*1.05,0.52,-cos(a)*1.05),Vector3(0.31,0.075,0.055+0.018*i),Vector3(0,-a,0),swipe)

func cancel_attack() -> void:
 if caster:
  bolt.visible=false
  charge.visible=false
 else:
  swipe.visible=false
 follow_through=0.0
 rig.rotation.x=0
 rig.scale.y=1
 rig.position=Vector3.ZERO
 if mode==Mode.AIM:
  mode=Mode.HUNT

func launch(target:Vector3) -> void:
 shot_from=position+UP*1.43
 last_target=target
 traveled=0
 flight_length=clampf(Vector2(target.x-position.x,target.z-position.z).length(),1.0,reach())
 bolt.position=shot_from
 bolt.rotation.y=atan2(-shot_dir.x,-shot_dir.z)
 bolt.visible=true

func advance_bolt(dt:float,target:Vector3,valid:bool) -> void:
 var before:=bolt.position
 var distance_step:=dt*FLIGHT_SPEED
 var remaining:=reach()+0.45-traveled
 traveled+=minf(remaining,distance_step)
 var t:=minf(1,traveled/flight_length)
 bolt.position=shot_from+shot_dir*traveled+UP*(1.2*t*(1-t)-0.78*t)
 # Sweep relative motion to avoid missing a crossing between physics ticks.
 var end_target:=last_target.lerp(target,minf(1,remaining/maxf(distance_step,0.00001)))
 var a:=Vector2(before.x-last_target.x,before.z-last_target.z)
 var b:=Vector2(bolt.position.x-end_target.x,bolt.position.z-end_target.z)
 last_target=target
 var delta_pos:=b-a
 var fraction:=clampf(-a.dot(delta_pos)/maxf(delta_pos.length_squared(),0.000001),0,1)
 var hit:bool=valid and absf(target.y-home.y)<0.5 and a.lerp(b,fraction).length()<=HIT_RADIUS
 if hit or distance_step>=remaining:
  bolt.visible=false
  resolved.emit(hit)

# Fixed zone levels. Interpolate adjacent tuning points once on spawn.
const LEVELS:=[1,10,15,25,40,60,80,100,120,140,160,180,200]
const HEALTH:=[256,640,720,900,1250,1850,2800,4200,6500,10000,15500,25000,40000]
const DAMAGE:=[12,12,15,23,48,100,215,400,750,1450,2750,5100,9600]
const ARMOR:=[0,0,2,4,7,10,14,18,23,28,33,39,45]
var zone_level:=10
var boss:=false
var attack_damage:=12
var health_pool:=640
var hp:=640
static func curve(level:int,points:Array) -> int:
 var lv:=clampi(level,1,200)
 for i:int in range(1,LEVELS.size()):
  if lv<=LEVELS[i]:
   var t:=inverse_lerp(LEVELS[i-1],LEVELS[i],lv)
   return roundi(lerpf(points[i-1],points[i],t))
 return points[-1]
func configure_zone(level:int,is_elite:bool=false,is_boss:bool=false) -> void:
 zone_level=clampi(level,1,200)
 boss=is_boss
 elite=is_elite or boss
 health_pool=curve(zone_level,HEALTH)*(16 if boss else (3 if elite else 1))
 attack_damage=roundi(curve(zone_level,DAMAGE)*(2.75 if boss else (2.0 if elite else 1.0)))
 var protection:=curve(zone_level,ARMOR)
 armor=float(protection+(30 if boss else (roundi(protection*0.25) if elite else 0)))
 hp=health_pool
func max_health() -> int:
 return health_pool
var cooldown:=0.0
var bar:Node3D
var flash:=0.0
signal measured(source:String,amount:int)
var training_armor:=-1
var armor:=0.0
func take_hit(amount:int,source:String="Basic",penetration:float=0.0) -> void:
 var defense:=float(training_armor) if training_armor>=0 else armor
 var effective:=defense*(1.0-clampf(penetration,0.0,60.0)*0.01)
 var dealt:=maxi(0,roundi(amount*90.0/(90.0+effective)))
 if training_armor>=0:
  if dealt>0:measured.emit(source,dealt)
  flash=0.12
  return
 if hp<=0:
  return
 if mode==Mode.REST or mode==Mode.ROAM:
  mode=Mode.HUNT
 hp=maxi(0,hp-dealt)
 flash=0.12
 bar.visible=hp>0
 bar.scale.x=float(hp)/max_health()
 if hp==0:
  visible=false
  cancel_attack()
  cooldown=14.0
  if elite:
   elite_down.emit()
func in_territory(target:Vector3) -> bool:
 if home.z>37:return target.z>36.0 and absf(target.z-home.z)<6.0
 if home.x>15:return target.x>15.5
 if home.x< -9:return target.x< -7.8
 return true

func bound(p:Vector3,r:float) -> Vector3:
 if home.z>37:
  var pos:=home+(p-home).limit_length(4.2)
  pos.z=clampf(pos.z,37.5,58.8)
  var limits:=preload("res://route.gd").ridge(pos.z)
  pos.x=clampf(pos.x,limits.x+0.55,limits.y-0.55)
  return pos
 if home.x>15:
  var c:=Vector3(22.1,0,1.8)
  return c+(p-c).limit_length(6.05)
 if home.x< -9:
  var c:=Vector3(-14.4,0,1.4)
  return c+(p-c).limit_length(6.2)
 return p.limit_length(r)
func step(dt:float,target:Vector3,valid:bool) -> void:
 if hp<=0:
  cooldown-=dt
  if cooldown<=0 and target.distance_to(home)>3.0:
   position=home
   mode=Mode.REST
   hp=max_health()
   visible=true
   bar.visible=false
  return
 if caster and bolt.visible:
  advance_bolt(dt,target,valid)
 follow_through=maxf(0,follow_through-dt)
 flash=maxf(0,flash-dt)
 rig.rotation.z=flash*1.9
 clock+=dt
 timer-=dt
 var offset:=target-position
 offset.y=0
 var dist:=offset.length()
 var nearby:bool=valid and in_territory(target) and absf(target.y-home.y)<0.5 and target.distance_to(home)<LEASH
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
     timer=CAST_WINDUP if caster else MELEE_WINDUP
     shot_dir=offset.normalized() if dist>0.01 else -rig.basis.z.normalized()
     mode=Mode.AIM
    else:
     position+=offset.normalized()*minf(2.65*dt,dist-1.0)
  Mode.AIM:
   if not nearby:
    cancel_attack()
    mode=Mode.RETURN
    resolved.emit(false)
   else:
    if dist>0.01 and (not caster or timer>0.18):
     shot_dir=offset.normalized()
     rig.rotation.y=atan2(-offset.x,-offset.z)
    if timer<=0:
     mode=Mode.RECOVER
     timer=recovery()
     follow_through=0.26
     if caster:
      launch(target)
     else:
      resolved.emit(dist<=reach())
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
 var windup:float=1.0-clampf(timer/(CAST_WINDUP if caster else MELEE_WINDUP),0,1) if mode==Mode.AIM else 0.0
 var phase:float=1.0-follow_through/0.26
 var thrust:float=sin(phase*PI) if follow_through>0 else 0.0
 rig.position.y=absf(pace)*0.08+0.03*sin(clock*3.0)
 rig.scale.y=1.0-0.24*windup+0.10*thrust
 rig.rotation.x=0.26*windup-0.38*thrust
 if caster:
  charge.visible=windup>0
  charge.scale=Vector3.ONE*(0.3+0.45*windup)
  rig.position.y+=0.4*windup
 else:
  rig.position.x=shot_dir.x*(0.34*thrust-0.17*windup)
  rig.position.z=shot_dir.z*(0.34*thrust-0.17*windup)
  swipe.visible=follow_through>0
  swipe.rotation.y=lerpf(0.85,-0.85,phase)
  for i:int in [0,2]:
   feet[i].rotation.x+=0.95*windup-0.8*thrust
