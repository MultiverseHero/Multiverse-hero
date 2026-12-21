extends "res://mesh_factory.gd"
var finger:int=-1
var anchor:=Vector2.ZERO
var stick:=Vector2.ZERO
var hud:=Control.new()
var body:=Node3D.new()
var legs:Array[Node3D]=[]
var links:Array[Node3D]=[]
var boots:Array[Node3D]=[]
const ARM_HALF:=0.35
var grips:Array[Node3D]=[]
var joints:Array[Node3D]=[]
var rope:Array[Vector3]=[]
var last:Array[Vector3]=[]
var lag:=0.0
const LINK:=0.175
var scarf:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var clock:=0.0
var ground_velocity:=Vector2.ZERO
var stride:=0.0
var settle:=0.0
var phase:=0.0
func _ready() -> void:
 add_child(hud)
 hud.draw.connect(draw_pad)
 for action:String in ["ui_left","ui_right","ui_up","ui_down"]:
  if not InputMap.has_action(action):
   InputMap.add_action(action)
 add_child(body)
 body.rotation.y=PI
 position=Vector3(0,0,1.4)
 var zero:=Vector3.ZERO
 shadow_pad=shape("disc","#755b55",UP*0.045,Vector3(0.84,0.02,0.66),zero,self)
 shape("tube","#403538",UP*0.65,Vector3(0.37,0.55,0.31),zero,body)
 make_coat()
 shape("tube","#ffefd1",UP*0.79,Vector3(0.44,0.33,0.37),zero,body)
 shape("tube","#875633",UP*0.615,Vector3(0.43,0.045,0.38),zero,body)
 shape("box",GOLD,Vector3(0,0.615,-0.19),Vector3(0.11,0.084,0.045),zero,body)
 make_hood()
 shape("tube","#d3231d",Vector3(0,0.937,-0.052),Vector3(0.64,0.165,0.645),zero,body)
 for j:int in 7:
  scarf.append(shape("box","#df2420",zero,Vector3(0.21-j*0.008,0.048,0.211),zero,self))
 for side:int in [-1,1]:
  shape("orb","#f5dcb1",Vector3(side*0.176,0.824,0),Vector3(0.176,0.202,0.205),zero,body)
  joints.append(shape("orb","#e5caa0",zero,Vector3.ONE*0.17,zero,body))
  links.append(shape("orb","#f0d6ab",zero,Vector3(0.178,1,0.17),zero,body))
  links.append(shape("orb",DARK,zero,Vector3(0.14,1,0.14),zero,body))
  boots.append(shape("orb","#68382c",zero,Vector3(0.18,0.16,0.24),zero,body))
  grips.append(shape("orb","#8c4934",Vector3(side*0.38,0.48,0),Vector3(0.155,0.17,0.15),zero,body))
  arms.append(shape("orb","#ffebc5",Vector3(side*0.32,0.65,0),Vector3(0.19,0.48,0.18),zero,body))
  legs.append(shape("tube",DARK,Vector3(0.16*side,0.18,0),Vector3(0.145,0.35,0.145),zero,body))
const Route:=preload("res://route.gd")
var shadow_pad:Node3D
var climbing:=false
var airborne:=false
var start:=Vector3.ZERO
var landing:=Vector3.ZERO
var elapsed:=0.0
const ASCENT:=2.35
const FLIGHT:=0.48

signal fell
var falling:=false
@export_range(1.0,2.5,0.05) var move_speed_multiplier:float=1.0
func launch_distance() -> float:
 return 2.83*sqrt(clampf(move_speed_multiplier,1.0,2.5))
var recovering:=false
var recovery_start:=Vector3.ZERO
var recovery_target:=Vector3.ZERO
var recovery_time:=0.0
func reverse_jump() -> bool:
 if high_glide or hauling or not free_jump or (falling and elapsed>0.16):
  return false
 var intent:Vector2=(Input.get_vector("ui_left","ui_right","ui_up","ui_down")+stick).limit_length()
 var back:=Vector2(start.x-position.x,start.z-position.z)
 if back.length()<0.22 or back.length()>launch_distance()+1.05 or intent.dot(back.normalized())<0.54:
  return false
 if absf(start.y-position.y)>1.35:
  return false
 var inside:=Vector2(start.x,start.z)+back.normalized()*0.56
 if absf(Route.height(inside)+0.05-start.y)>0.22:
  return false
 recovering=true
 falling=false
 recovery_start=position
 lip=start
 hold_to=Vector3(inside.x,Route.height(inside)+0.05,inside.y)
 recovery_target=start-Vector3(back.normalized().x,0,back.normalized().y)*0.36-UP*0.55
 recovery_time=maxf(0.12,position.distance_to(recovery_target)/9.5)
 elapsed=0
 shadow_pad.visible=false
 facing=atan2(-back.x,-back.y)
 body.rotation=Vector3(0,facing,0)
 body.position=Vector3.ZERO
 body.scale=Vector3.ONE
 return true

func recover_jump(dt:float) -> void:
 elapsed+=dt
 var t:float=minf(elapsed/recovery_time,1.0)
 position=recovery_start.lerp(recovery_target,t)+UP*(0.5*t*(1.0-t))
 body.rotation.x=-0.32*sin(PI*t)
 if t>=1:
  recovering=false
  hold_from=position
  hauling=true
  elapsed=0

var hauling:=false
var hold_from:=Vector3.ZERO
var hold_to:=Vector3.ZERO
var lip:=Vector3.ZERO
func grab_edge() -> bool:
 var input_dir:Vector2=(Input.get_vector("ui_left","ui_right","ui_up","ui_down")+stick).limit_length()
 if input_dir.length()<0.16:
  return false
 var ray:=input_dir.normalized()
 var here:=Vector2(position.x,position.z)
 for i:int in range(1,10):
  var edge:=here+ray*(0.10*i)
  var height:float=Route.height(edge)
  if height<0 or height-position.y>1.18 or position.y-height>0.42:
   continue
  var safe:=edge+ray*0.49
  if absf(Route.height(safe)-height)>0.12:
   continue
  hauling=true
  falling=false
  elapsed=0
  hold_from=position
  hold_to=Vector3(safe.x,height+0.05,safe.y)
  lip=Vector3(edge.x,height,edge.y)
  facing=atan2(-ray.x,-ray.y)
  body.rotation=Vector3(0,facing,0)
  body.scale=Vector3.ONE
  body.position=Vector3.ZERO
  shadow_pad.visible=false
  return true
 return false

func pull_up(dt:float) -> void:
 tuck=0
 spread=0
 elapsed+=dt
 var t:float=minf(elapsed/0.46,1.0)
 var at_edge:=lip+(hold_from-lip)*0.42
 at_edge.y=lip.y-0.64
 position=hold_from.lerp(at_edge,smoothstep(0,0.27,t))
 position.y=lerpf(position.y,hold_to.y,smoothstep(0.24,0.81,t))
 position=position.lerp(hold_to,smoothstep(0.64,1,t))
 body.rotation.x=-0.34*sin(t*PI)
 if t>=1.0:
  hauling=false
  airborne=false
  free_jump=false
  gap_jump=false
  shadow_pad.visible=true
  shadow_pad.position.y=0.045
  body.rotation.x=0
  settle=0.18

var gap_jump:=false
var free_jump:=false
var recent:Array[Vector3]=[Vector3(0,0.05,1.4)]
const CHECKS:=[Vector3(0,0.05,1.4),Vector3(13,0.05,-3.5)]
var training:=false
func remember_ground() -> void:
 for spot:Vector3 in CHECKS:
  if position.distance_to(spot)<1.75 and recent.back()!=spot:
   recent.erase(spot)
   recent.append(spot)
func nearest_checkpoint() -> Vector3:
 var best:Vector3=recent.back()
 for spot:Vector3 in recent:
  if Vector2(spot.x-position.x,spot.z-position.z).length_squared()<Vector2(best.x-position.x,best.z-position.z).length_squared():
   best=spot
 if position.z< -4.35 and position.x>8.0 and recent.has(CHECKS[1]):
  best=CHECKS[1]
 return best
func return_safe() -> void:
 reset_pose()
 high_glide=false
 ground_velocity=Vector2.ZERO
 var best:=nearest_checkpoint()
 hauling=false
 recovering=false
 position=best
 airborne=false
 climbing=false
 falling=false
 free_jump=false
 body.position=Vector3.ZERO
 body.rotation=Vector3.ZERO
 body.scale=Vector3.ONE
 shadow_pad.visible=true
 shadow_pad.position.y=0.045
var land_dust:Array[Node3D]=[]
var contact_spot:=Vector3.ZERO
var landing_age:=1.0
var rolling:=false
var tuck:=0.0
var compression:=0.0
var spread:=0.0
var high_glide:=false

func reset_pose() -> void:
 landing_age=1.0
 dust_step(1.0)
 rolling=false
 tuck=0
 compression=0
 spread=0
 body.position=Vector3.ZERO
 body.scale=Vector3.ONE
 body.rotation=Vector3(0,facing,0)

func absorb(dt:float) -> void:
 landing_age+=dt
 dust_step(landing_age)
 var t:=clampf(landing_age/(0.46 if rolling else 0.28),0,1)
 compression=smoothstep(0.0,0.19,t)*(1.0-smoothstep(0.19,1.0,t))
 tuck=0
 if rolling:
  tuck=smoothstep(0.0,0.20,t)*(1.0-smoothstep(0.76,1.0,t))
  var angle:float=-TAU*smoothstep(0.055,0.96,t)
  body.rotation=Vector3(angle-0.12*compression,facing,0.16*tuck)
  body.position=UP*(0.65-0.12*tuck)-body.basis*(UP*0.65)
 else:
  body.rotation.x-=0.36*compression
  body.position.y-=0.20*compression
 if t>=1.0:
  rolling=false

var glide_velocity:=Vector2.ZERO
var air_velocity:=Vector2.ZERO
var air_offset:=Vector2.ZERO
func steer_drop(dt:float,t:float) -> void:
 var intent:Vector2=(Input.get_vector("ui_left","ui_right","ui_up","ui_down")+stick).limit_length()
 if high_glide:
  if intent.length()>0.16:
   glide_velocity=glide_velocity.move_toward(intent.normalized()*(4.2+2.2*intent.length()),dt*35.0)
  air_offset+=glide_velocity*dt
  position.x=start.x+air_offset.x
  position.z=start.z+air_offset.y
  return
 var wanted:=intent*(1.65 if gap_jump else (4.35 if free_jump else 4.6))
 var heading:=Vector2(landing.x-start.x,landing.z-start.z)
 if free_jump and heading.length()>0.01:
  var direction:=heading.normalized()
  var base_speed:float=heading.length()/FLIGHT
  if intent.length()>0.16:
   wanted=intent.normalized()*(base_speed+1.65*intent.length())-direction*base_speed
  else:
   wanted=air_velocity
 air_velocity=air_velocity.move_toward(wanted,dt*48.0 if free_jump else dt*32.0)
 air_offset+=air_velocity*dt
 var flat:=Vector2(position.x,position.z)
 var point:=flat+air_offset
 if free_jump:
  pass
 elif start.z<0:
  # Clear the parapet before allowing reverse input toward the wall.
  point.y=maxf(point.y,lerpf(start.z,-7.51,smoothstep(0.0,0.16,t)))
 else:
  point.y=minf(point.y,lerpf(start.z,13.19,smoothstep(0.0,0.28,t)))

 position.x=point.x
 position.z=point.y


func traverse(target:Vector3) -> void:
 reset_pose()
 high_glide=false
 ground_velocity=Vector2.ZERO
 gap_jump=false
 free_jump=false
 air_velocity=Vector2.ZERO
 air_offset=Vector2.ZERO
 start=position
 landing=target
 elapsed=0.0
 airborne=true
 facing=atan2(start.x-target.x,start.z-target.z)
 body.rotation.y=facing

func walk(delta_xz:Vector2) -> void:
 var origin:=Vector2(position.x,position.z)
 var p:=origin+delta_xz
 var floor_y:float=Route.height(p)
 if floor_y<0.0:
  if origin.distance_to(Route.CROWN)<=Route.CROWN_RADIUS:
   p=Route.CROWN+(p-Route.CROWN).limit_length(Route.CROWN_RADIUS-Route.EDGE_MARGIN)
  elif origin.distance_to(Route.GROVE)<=Route.GROVE_RADIUS:
   p=Route.GROVE+(p-Route.GROVE).limit_length(Route.GROVE_RADIUS-Route.EDGE_MARGIN)
  elif origin.distance_to(Vector2(13,0))<=Route.EAST_RADIUS:
   p=Vector2(13,0)+(p-Vector2(13,0)).limit_length(Route.EAST_RADIUS-Route.EDGE_MARGIN)
  elif origin.length()<=Route.COURT_RADIUS:
   p=p.limit_length(Route.COURT_RADIUS-Route.EDGE_MARGIN)
  elif origin.x>5.8 and origin.x<10.46:
   p.y=origin.y
  else:
   return
  floor_y=Route.height(p)
  if floor_y<0.0:
   return
 if position.y>4.9 and floor_y<1.0:
  return
 if absf(floor_y+0.05-position.y)>0.45 and origin.x>0.0 and absf(origin.y-13.5)<0.2:
  var dest:=Vector2(clampf(p.x,0.87,2.43),15.1 if delta_xz.y>0 else 11.55)
  traverse(Vector3(dest.x,Route.height(dest)+0.05,dest.y))
  return
 if position.y-floor_y>0.55:
  traverse(position+Vector3(delta_xz.x,0,delta_xz.y).normalized()*launch_distance())
  free_jump=true
  gap_jump=true
  return
 if floor_y>position.y+0.24:
  return
 position.x=p.x
 position.z=p.y
 if not airborne:
  position.y=floor_y+0.05
  if p.y>=8.5 and p.y<13.5 and absf(absf(p.x)-Route.LANE)<=1.08:
   var slope:float=0.4 if p.x<0 else 0.2
   position.y=0.05+minf(5.0,p.y-8.5+0.25)*slope
 if delta_xz.length_squared()>0.000001:
  facing=atan2(-delta_xz.x,-delta_xz.y)
  body.rotation.y=facing

var facing:=PI
func flight_step(dt:float) -> void:
 var previous_y:=position.y
 elapsed+=dt
 var steer:Vector2=(Input.get_vector("ui_left","ui_right","ui_up","ui_down")+stick).limit_length()
 if steer.length()>0.17:
  facing=rotate_toward(facing,atan2(-steer.x,-steer.y),dt*13.0)
 var duration:float=FLIGHT if free_jump else (1.08 if start.y>4 else FLIGHT)
 var glide:float=maxf(0.0,elapsed-FLIGHT) if free_jump else 0.0
 var horizontal_time:float=elapsed-0.46*glide
 var t:float=horizontal_time/duration
 position=start.lerp(landing,t)
 steer_drop(dt if high_glide else dt-0.46*minf(dt,glide),minf(1,t))
 var gravity:float=32.0
 if not free_jump:
  gravity=2.0*(start.y-landing.y+6.0*duration)/(duration*duration)
 var launch:float=gravity*FLIGHT*0.5 if free_jump else 6.0
 position.y=start.y+launch*elapsed-0.5*gravity*elapsed*elapsed
 if glide>0:
  position.y=start.y-launch*glide-0.75*glide*glide
 if high_glide:
  position.y=start.y+2.6*elapsed-4.85*elapsed*elapsed
 var floor_y:float=Route.height(Vector2(position.x,position.z))
 # Give a descending foot a small contact patch at a real lip.
 if floor_y<0 and elapsed*gravity>launch:
  for k:int in 8:
   var contact:=Vector2(position.x,position.z)+Vector2.RIGHT.rotated(k*TAU/8)*0.16
   var surface:float=Route.height(contact)
   if surface>=0 and previous_y>=surface-0.02 and position.y<=surface+0.0501:
    position.x=contact.x
    position.z=contact.y
    floor_y=surface
    break
 shadow_pad.visible=floor_y>=0.0
 shadow_pad.position.y=floor_y+0.095-position.y
 if high_glide:
  gravity=9.7
  launch=2.6
 var pose:float=clampf(elapsed/(1.08 if start.y>4 else duration),0,1)
 var arc:float=4*pose*(1-pose)
 body.rotation=Vector3(-TAU*smoothstep(0.03,0.97,pose),facing,0.32*arc)
 if high_glide:
  var spin:=smoothstep(0.06,0.84,elapsed)
  tuck=smoothstep(0.03,0.24,elapsed)*(1.0-smoothstep(0.60,0.89,elapsed))
  spread=smoothstep(0.66,0.91,elapsed)*(1.0-smoothstep(1.11,1.34,elapsed))
  body.rotation=Vector3(-TAU*spin-0.23*spread,facing,-0.21*tuck)
  arc=0.0
 body.scale.y=1.0-0.32*arc
 body.position=UP*0.67-body.transform.basis*(UP*0.67)
 if not free_jump and elapsed>0.08 and t<0.78 and steer.y*signf(landing.z-start.z)< -0.55 and grab_edge():
  return
 # Catch a higher lip while approaching it, before the feet pass under it.
 if free_jump and position.z< -6 and position.x>9 and elapsed>0.20 and steer.length()>0.16:
  var ahead_lip:=Vector2(position.x,position.z)+steer.normalized()*0.84
  if Route.height(ahead_lip)>start.y+0.95 and grab_edge():
   return
 if floor_y>=0 and elapsed*gravity>launch and previous_y>=floor_y-0.02 and position.y<=floor_y+0.0501:
  reset_pose()
  contact_spot=Vector3(position.x,floor_y+0.07,position.z)
  landing_age=0
  rolling=high_glide and start.y-floor_y>=3.0 and glide_velocity.length()>4.0 and steer.dot(glide_velocity.normalized())>0.54
  high_glide=false
  ground_velocity=steer*5.0*clampf(move_speed_multiplier,1.0,2.5)
  position.y=floor_y+0.05
  body.rotation=Vector3(0,facing,0)
  body.position=Vector3.ZERO
  body.scale=Vector3.ONE
  airborne=false
  free_jump=false
  shadow_pad.position.y=0.045
  settle=0.18
 elif position.y<Route.LOWEST_FLOOR:
  if grab_edge():
   return
  reset_pose()
  falling=true
  elapsed=0
  shadow_pad.visible=false

func _physics_process(dt:float) -> void:
 if recovering:
  recover_jump(dt)
  return
 if airborne and (falling or elapsed>=0.135) and reverse_jump():
  return
 if hauling:
  pull_up(dt)
  return
 if falling:
  if elapsed<0.18 and grab_edge():
   return
  elapsed+=dt
  position.y-=dt*(6+elapsed*19)
  body.rotation.x+=dt*4
  if elapsed>=0.65:
   fell.emit()
  return
 if airborne and not climbing and (free_jump or start.y>landing.y):
  flight_step(dt)
  return
 if airborne:
  elapsed+=dt
  var t:float=minf(elapsed/(ASCENT if climbing else (1.08 if start.y>4.0 else FLIGHT)),1.0)
  var arc:float=4.0*t*(1.0-t)
  position=start.lerp(landing,t)+UP*arc*0.92
  shadow_pad.position.y=Route.height(Vector2(position.x,position.z))+0.095-position.y
  body.rotation.x=-0.65*arc
  body.rotation.z=0.27*sin(TAU*t)
  legs[0].rotation.x=arc*1.1
  legs[1].rotation.x=-arc*0.7
  if climbing:
   var over:float=smoothstep(0.83,1.0,t)
   stride=move_toward(stride,0.0,dt*5)
   position=start.lerp(landing,over)
   position.z=lerpf(start.z,landing.z,over)
   position.y=lerpf(start.y,landing.y,smoothstep(0.11,0.86,t))
   var load_weight:=sin(PI*clampf(t/0.125,0,1))
   body.position.y=-0.053*load_weight
   body.rotation.x=-0.17*arc-0.09*load_weight
   body.rotation.z=0.09*sin(t*TAU*5.0)*arc
   body.position.x=0.085*sin(t*TAU*5.0)*arc
   legs[0].rotation.x=sin(t*TAU*3.0)*arc
   legs[1].rotation.x=-legs[0].rotation.x
  if t>=1.0:
   if Route.height(Vector2(position.x,position.z))<0:
    if grab_edge():
     return
    falling=true
    elapsed=0
    shadow_pad.visible=false
    return
   free_jump=false
   body.position=Vector3.ZERO
   body.rotation.x=0.0
   body.scale=Vector3.ONE
   settle=0.18
   climbing=false
   shadow_pad.visible=true
   airborne=false
   body.rotation.z=0
  return
 var d:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 var motion:Vector2=(d+stick).limit_length()
 if not training:remember_ground()
 if motion.length()<0.16:
  motion=Vector2.ZERO
 var speed:float=5.0*clampf(move_speed_multiplier,1.0,2.5)
 if motion.length()>0.16:
  facing=rotate_toward(facing,atan2(-motion.x,-motion.y),dt*16.0)
 body.rotation.y=facing
 if not training and motion.length()>=0.16:
  var heading:=motion.normalized()
  var here:=Vector2(position.x,position.z)
  var travel_step:=maxf(0.055,motion.length()*speed*dt)
  if gate_climb(here,heading,travel_step):
   return
  var probe:=here+heading*travel_step
  var terrain:=Route.height(probe)
  if terrain<0 or (position.y>4.9 and terrain<1.0):
   var normal:=edge_normal(here,position.y)
   if heading.dot(normal)>0.42:
    traverse(position+Vector3(heading.x,0,heading.y)*launch_distance())
    free_jump=true
    gap_jump=true
    high_glide=start.y>4.9
    glide_velocity=heading*4.5
    flight_step(dt)
    return
   var tangent:=motion.slide(normal)
   var slid:=here+tangent*speed*dt-normal*0.015
   if absf(Route.height(slid)+0.05-position.y)<0.35:
    position.x=slid.x
    position.z=slid.y
   ground_velocity=tangent*speed
   return
 var before:=position
 var response:float=0.075 if motion==Vector2.ZERO else (0.055 if motion.dot(ground_velocity)<0.0 else 0.105)
 ground_velocity=ground_velocity.move_toward(motion*speed,speed*dt/response)
 var visual_yaw:float=facing
 var step:Vector2=ground_velocity*dt
 if training:
  var flat:=(Vector2(position.x,position.z)+step).limit_length(7.1)
  position=Vector3(flat.x,0.05,flat.y)
 elif motion!=Vector2.ZERO or absf(Route.height(Vector2(position.x,position.z)+step)+0.05-position.y)<0.4:
  walk(step)
 if not airborne:
  facing=visual_yaw
  body.rotation.y=facing
 if airborne:
  return
 var travel:=Vector2(position.x-before.x,position.z-before.z).length()
 var rate:float=clampf(travel/maxf(dt*5.0,0.00001),0.0,1.0)
 stride=move_toward(stride,sqrt(rate),dt*6.2)
 phase=fmod(phase+travel*lerpf(3.8,2.26,rate),TAU)
 settle=maxf(0.0,settle-dt)
 body.scale.y=1.0+0.023*sin(clock*3.3)-0.13*sin(PI*settle/0.18)
 body.position.y=0.034*pow(sin(phase),2)*stride
 body.position.x=0.015*cos(phase)*stride
 body.rotation.x=-0.075*stride*stride
 body.rotation.z=0.019*cos(phase)*stride
 if landing_age<0.47:
  absorb(dt)

func _process(dt:float) -> void:
 clock+=dt
 for i:int in 2:
  var side:float=-1.0 if i==0 else 1.0
  var shoulder:=Vector3(side*0.18,0.825,0)
  var hip:=Vector3(side*0.119,0.48,0)
  var swing:float=side*sin(phase)
  var lift_leg:float=maxf(0.0,side*cos(phase))
  var hand:=Vector3(side*0.235,0.292+0.075*stride-0.045*swing*stride,-0.064+side*sin(phase-0.23)*stride*0.138)
  var foot:=hip+Vector3(0,-0.405+lift_leg*lift_leg*stride*0.15,-swing*stride*0.28)
  if airborne and not climbing:
   foot=hip+Basis(Vector3.RIGHT,-0.87*sin(PI*clampf(elapsed/(1.08 if start.y>4 else FLIGHT),0,1)))*Vector3(0,-0.403,0)
  if spread>0:
   hand=hand.lerp(Vector3(side*0.78,0.84,0.14),spread)
   foot=foot.lerp(Vector3(side*0.17,0.135,side*0.21),spread)
  if tuck>0:
   foot=foot.lerp(Vector3(side*0.155,0.44,0.17),tuck)
   hand=hand.lerp(Vector3(side*0.22,0.54,-0.33),tuck)
  elif compression>0:
   foot.y+=compression*0.19
   foot.z+=0.08*side*compression
   hand=hand.lerp(Vector3(side*0.32,0.51,-0.45),compression)
  if climbing:
   var t:float=elapsed/ASCENT
   var blend:float=smoothstep(0.014*i,0.083+0.014*i,t)*(1.0-smoothstep(0.83,0.98,t))
   var rise:float=position.y-0.05
   var h:float=1.09+0.23*i
   var step_y:float=0.16+0.26*(1-i)
   for reach:int in 6:
    var lift:float=0.12+reach*0.88
    h+=0.88*smoothstep(lift+i*0.44,lift+i*0.44+0.36,rise)
    step_y+=0.88*smoothstep(lift+(1-i)*0.44,lift+(1-i)*0.44+0.36,rise)
   h=minf(h,Route.GATE_Y+0.06)
   step_y=minf(step_y,Route.GATE_Y)
   var wall:=Vector3(start.x,0,-7.99)
   var across:=Vector3.RIGHT
   if start.z<=-7.96 and absf(start.x)>=Route.GATE_HALF:
    wall=Vector3(signf(start.x)*Route.GATE_HALF,0,start.z)
    across=Vector3.FORWARD*signf(start.x)
   hand=hand.lerp(body.to_local(wall+across*side*0.42+UP*h),blend)
   foot=foot.lerp(body.to_local(wall+across*side*0.24+UP*step_y),blend)
  if hauling:
   var weight:float=1.0-smoothstep(0.26,0.45,elapsed)
   hand=hand.lerp(body.to_local(lip)+Vector3(side*0.22,0.06,0),weight)
   foot.z-=weight*(0.15+0.10*side)
   foot.y+=weight*(0.19+side*0.1)
  hand=shoulder+(hand-shoulder).limit_length(ARM_HALF*2.0-0.003)
  grips[i].position=hand
  foot=hip+(foot-hip).limit_length(0.577)
  boots[i].position=foot
  bend(arms[i],links[2*i],shoulder,hand,Vector3(side*0.24,-0.32,1.0),ARM_HALF)
  joints[i].position=arms[i].position*2.0-shoulder
  bend(legs[i],links[2*i+1],hip,foot,Vector3(side*0.28,0,-1),0.29)
 update_scarf(dt)

func update_scarf(dt:float) -> void:
 var root_pos:=body.to_global(Vector3(0.09,0.94,0.21))
 if rope.is_empty() or rope[0].distance_to(root_pos)>2.4:
  rope.clear()
  last.clear()
  for i:int in scarf.size()+1:
   rope.append(root_pos+Vector3.LEFT*LINK*i)
   last.append(rope[i])
 const STEP:=1.0/90.0
 lag+=minf(dt,0.1)
 var steps:int=floori(lag/STEP)
 lag-=steps*STEP
 var start_pin:=rope[0]
 for n:int in steps:
  rope[0]=start_pin.lerp(root_pos,float(n+1)/steps)
  for i:int in range(1,rope.size()):
   var current:=rope[i]
   var velocity:Vector3=(current-last[i])*0.939
   var air:=Vector3(-6.0+sin(clock*2.2),2.3*sin(clock*4.5-i*0.62)-1.15,3.4*cos(clock*3.3-i*0.38))
   rope[i]=current+velocity+air*STEP*STEP
   last[i]=current
  for iteration:int in 6:
   for i:int in range(1,rope.size()):
    var gap:=rope[i]-rope[i-1]
    var fix:=gap-gap.normalized()*LINK
    if i>1:
     rope[i-1]+=fix*0.5
     fix*=0.5
    rope[i]-=fix
    var radial:=rope[i]-global_position
    radial.y=0
    if radial.length()<0.295:
     rope[i]+=radial.normalized()*(0.295-radial.length())
    rope[i].y=clampf(rope[i].y,global_position.y+0.26,global_position.y+1.22)
 var pin:=root_pos
 for i:int in scarf.size():
  var axis:Vector3=(rope[i+1]-pin).normalized()
  if axis.is_zero_approx():
   axis=Vector3.LEFT
  scarf[i].global_position=pin+axis*LINK*0.5
  var cross_axis:=Vector3.UP.cross(axis).normalized()
  if cross_axis.is_zero_approx():
   cross_axis=Vector3.RIGHT
  scarf[i].quaternion=Basis(cross_axis,axis.cross(cross_axis),axis).get_rotation_quaternion()
  pin+=axis*LINK

func bend(first:Node3D,second:Node3D,a:Vector3,b:Vector3,pole:Vector3,length_half:float) -> void:
 var axis:Vector3=(b-a).normalized()
 var elbow:Vector3=(a+b)*0.5+pole.slide(axis).normalized()*sqrt(maxf(0.0,length_half*length_half-0.25*a.distance_squared_to(b)))
 place_link(first,a,elbow)
 place_link(second,elbow,b)
func place_link(part:Node3D,a:Vector3,b:Vector3) -> void:
 part.position=(a+b)*0.5
 part.scale.y=maxf(0.01,a.distance_to(b)+0.045)
 part.quaternion=Quaternion(Vector3.DOWN,(b-a).normalized())
func draw_pad() -> void:
 if finger!=-1:
  hud.draw_circle(anchor,54,Color(0,0.2,0.3,0.3))
  hud.draw_circle(anchor+stick*38,19,Color(1,1,1,0.6))
var portal_prompt:=false
func pointer(id:int,p:Vector2,down:bool) -> void:
 if down and ((training and p.y<415) or (portal_prompt and Rect2(160,932,400,112).has_point(p))):return
 if down and finger==-1 and p.y>55 and not (p.x>426 and p.y>1150):
  finger=id
  anchor=p
 elif not down and id==finger:
  finger=-1
  stick=Vector2.ZERO
 hud.queue_redraw()

var menus_block_pointer:=false
func _input(event:InputEvent) -> void:
 if menus_block_pointer:
  return
 if event is InputEventScreenTouch:
  pointer(event.index,event.position,event.pressed)
 elif event is InputEventScreenDrag and finger==event.index:
  stick=((event.position-anchor)/38).limit_length()
  hud.queue_redraw()
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  pointer(-2,event.position,event.pressed)
 elif event is InputEventMouseMotion and finger==-2:
  stick=((event.position-anchor)/38).limit_length()
  hud.queue_redraw()

func _notification(what:int) -> void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  finger=-1
  stick=Vector2.ZERO
  hud.queue_redraw()

func make_hood() -> void:
 var hood:=SurfaceTool.new()
 hood.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rim:Array[Vector3]=[Vector3(0,1.365,-0.23),Vector3(0.16,1.295,-0.27),Vector3(0.275,1.13,-0.32),Vector3(0.18,1.01,-0.27),Vector3(0,0.97,-0.26),Vector3(-0.18,1.01,-0.27),Vector3(-0.275,1.13,-0.32),Vector3(-0.16,1.295,-0.27)]
 var crown:Array[Vector3]=[Vector3(0,1.61,0.065),Vector3(0.18,1.54,0.06),Vector3(0.26,1.25,0.1),Vector3(0.31,1.07,0.11),Vector3(0,1.0,0.19),Vector3(-0.31,1.07,0.11),Vector3(-0.26,1.25,0.1),Vector3(-0.18,1.54,0.06)]
 for i:int in 8:
  var j:int=(i+1)%8
  for point:Vector3 in [rim[i],crown[i],rim[j],rim[j],crown[i],crown[j],crown[i],Vector3(0,1.31,0.36),crown[j]]:
   hood.set_color(Color("#f4dbac"))
   hood.add_vertex(point)
  for point:Vector3 in [rim[i],rim[j],Vector3(0,1.2,-0.25)]:
   hood.set_color(Color("#281f20"))
   hood.add_vertex(point)
 hood.generate_normals()
 var cloth:=StandardMaterial3D.new()
 cloth.vertex_color_use_as_albedo=true
 cloth.vertex_color_is_srgb=true
 cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
 cloth.metallic_specular=0.0
 hood.set_material(cloth)
 var mesh_node:=MeshInstance3D.new()
 mesh_node.mesh=hood.commit()
 body.add_child(mesh_node)

func make_coat() -> void:
 var cloth:=SurfaceTool.new()
 cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i:int in 16:
  var a:float=i*TAU/16
  var b:float=(i+1)*TAU/16
  var left:=Vector3(sin(a),0,cos(a)*0.8)
  var right:=Vector3(sin(b),0,cos(b)*0.8)
  var hem_l:=left*(0.32+0.025*cos(a*6))+UP*(0.235+0.048*cos(3*a))
  var hem_r:=right*(0.32+0.025*cos(b*6))+UP*(0.235+0.048*cos(3*b))
  var waist_l:=left*0.2+UP*0.62
  var waist_r:=right*0.2+UP*0.62
  for point:Vector3 in [waist_l,hem_l,hem_r,waist_l,hem_r,waist_r]:
   cloth.set_normal((left+right+UP*0.48).normalized())
   cloth.add_vertex(point)
 var mat:=StandardMaterial3D.new()
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.albedo_color=Color("#f1d5a2")
 mat.roughness=1.0
 cloth.set_material(mat)
 var coat:=MeshInstance3D.new()
 coat.mesh=cloth.commit()
 body.add_child(coat)

func gate_climb(here:Vector2,heading:Vector2,step:float) -> bool:
 if position.y>0.3:
  return false
 var dest:=Vector3.ZERO
 var x:=absf(here.x)
 var side:=signf(here.x)
 if x>=Route.GATE_HALF and x<=Route.GATE_HALF+0.31+step and here.y<=-7.96 and heading.x*side< -0.55:
  dest=Vector3(side*(Route.GATE_HALF-0.74),Route.GATE_Y+0.05,minf(-8.5,here.y))
 elif here.y>=-8.0 and here.y<=-7.69+step and heading.y< -0.55 and absf(here.x+heading.x*0.28)<=Route.GATE_HALF:
  dest=Vector3(clampf(here.x+heading.x*0.32,-2.95,2.95),Route.GATE_Y+0.05,-8.75)
 else:
  return false
 traverse(dest)
 climbing=true
 shadow_pad.visible=false
 return true

func edge_normal(here:Vector2,height:float) -> Vector2:
 if height>4.9:
  var side_gap:=Route.GATE_HALF-absf(here.x)
  if side_gap<minf(-8.0-here.y,here.y+12.5):
   return Vector2(signf(here.x),0)
  return Vector2.DOWN if here.y> -10.25 else Vector2.UP
 for center:Vector2 in Route.ISLES:
  if here.distance_squared_to(center)<4.1 and here.y< -6:
   return (here-center).normalized()
 var gradient:=Vector2.ZERO
 for i:int in 16:
  var ray:=Vector2.RIGHT.rotated(TAU*i/16)
  if Route.height(here+ray*0.33)<0:
   gradient+=ray
 return gradient.normalized()

func dust_step(age:float) -> void:
 if age<0.24 and land_dust.is_empty():
  for i:int in 7:
   land_dust.append(shape("orb","#ffe7b5",Vector3.ZERO,Vector3.ONE,Vector3.ZERO,self))
 for i:int in land_dust.size():
  var puff:=land_dust[i]
  puff.visible=age<0.24
  if puff.visible:
   var t:=age/0.24
   var dir:=Vector3.RIGHT.rotated(UP,i*TAU/7.0)
   puff.position=contact_spot-position+dir*(0.16+t*(0.71 if rolling else 0.40))+UP*0.14*sin(t*PI)
   puff.scale=Vector3(0.20,0.13,0.20)*(1-t)
