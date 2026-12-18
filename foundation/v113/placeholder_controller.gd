extends "res://mesh_factory.gd"
var finger:int=-1
var anchor:=Vector2.ZERO
var stick:=Vector2.ZERO
var hud:=Control.new()
var body:=Node3D.new()
var legs:Array[Node3D]=[]
var grips:Array[Node3D]=[]
var scarf:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var clock:=0.0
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
 position=Vector3(0,0,1.4)
 var zero:=Vector3.ZERO
 shadow_pad=shape("disc","#755b55",UP*0.045,Vector3(1.22,0.02,0.92),zero,self)
 shape("cone","#153c4a",UP*0.55,Vector3(1.02,1.12,0.91),zero,body)
 shape("orb","#fff5df",UP*1.03,Vector3.ONE*0.72,zero,body)
 shape("orb",DARK,Vector3(0,1.05,-0.21),Vector3(0.57,0.5,0.42),zero,body)
 shape("tube","#e13523",UP*0.82,Vector3(0.77,0.16,0.78),zero,body)
 for j:int in 7:
  scarf.append(shape("box","#df2420",zero,Vector3(0.23-j*0.012,0.067,0.205),zero,body))
 for side:int in [-1,1]:
  shape("orb",LIGHT,Vector3(side*0.11,1.1,-0.41),Vector3.ONE*0.064,zero,body)
  grips.append(shape("orb","#8c4934",Vector3(side*0.38,0.48,0),Vector3(0.21,0.23,0.22),zero,body))
  arms.append(shape("orb","#e6bc87",Vector3(side*0.32,0.65,0),Vector3(0.19,0.48,0.21),zero,body))
  legs.append(shape("tube",DARK,Vector3(0.16*side,0.18,0),Vector3(0.23,0.35,0.23),zero,body))
const Route:=preload("res://route.gd")
var shadow_pad:Node3D
var climbing:=false
var airborne:=false
var start:=Vector3.ZERO
var landing:=Vector3.ZERO
var elapsed:=0.0
const FLIGHT:=0.48

func traverse(target:Vector3) -> void:
 start=position
 landing=target
 elapsed=0.0
 airborne=true
 body.rotation.y=PI if target.z>start.z else 0.0

func walk(delta_xz:Vector2) -> void:
 var origin:=Vector2(position.x,position.z)
 var p:=origin+delta_xz
 var floor_y:float=Route.height(p)
 if floor_y<0.0:
  p=p.limit_length(7.0) if origin.length()<=7.0 else origin
  floor_y=Route.height(p)
 if absf(origin.y+8.0)<0.2 and absf(floor_y+0.05-position.y)>1.0:
  var up:bool=delta_xz.y<0
  traverse(Vector3(p.x,2.05 if up else 0.05,-8.75 if up else -6.55))
  climbing=up
  shadow_pad.visible=false
  return
 if absf(floor_y+0.05-position.y)>0.45 and origin.x>0.0 and absf(origin.y-13.5)<0.2:
  var dest:=Vector2(clampf(p.x,0.87,2.43),15.1 if delta_xz.y>0 else 11.55)
  traverse(Vector3(dest.x,Route.height(dest)+0.05,dest.y))
  return
 if floor_y>position.y+0.24:
  return
 position.x=p.x
 position.z=p.y
 if not airborne:
  position.y=floor_y+0.05
  if p.y>=8.5 and p.y<13.5:
   var slope:float=0.4 if p.x<0 else 0.2
   position.y=0.05+minf(5.0,p.y-8.5+0.25)*slope
 if delta_xz.length_squared()>0.000001:
  body.rotation.y=atan2(-delta_xz.x,-delta_xz.y)
  phase+=delta_xz.length()*4.2
  legs[0].rotation.x=sin(phase)*0.66
  legs[1].rotation.x=-legs[0].rotation.x
func _physics_process(dt:float) -> void:
 if airborne:
  elapsed+=dt
  var t:float=minf(elapsed/(0.82 if climbing else FLIGHT),1.0)
  var arc:float=4.0*t*(1.0-t)
  position=start.lerp(landing,t)+UP*arc*0.92
  shadow_pad.position.y=Route.height(Vector2(position.x,position.z))+0.095-position.y
  body.rotation.x=-0.65*arc
  body.rotation.z=0.27*sin(TAU*t)
  legs[0].rotation.x=arc*1.1
  legs[1].rotation.x=-arc*0.7
  if not climbing and start.y>landing.y:
   var spin:float=smoothstep(0.03,0.97,t)
   body.rotation.x=-TAU*spin
   body.rotation.z=0.38*arc
   body.scale.y=1.0-0.32*arc
   var center:=UP*0.67
   body.position=center-body.transform.basis*center
   legs[0].rotation.x=-1.15*arc
   legs[1].rotation.x=-1.42*arc
  if climbing:
   var over:float=smoothstep(0.45,1.0,t)
   position=start.lerp(landing,over)
   position.z=lerpf(start.z,landing.z,over)
   position.y=lerpf(start.y,landing.y,smoothstep(0,0.85,t))
   body.rotation.x=-0.32*arc
   body.rotation.z=0.17*sin(t*TAU*3.0)*arc
   legs[0].rotation.x=sin(t*TAU*3.0)*arc
   legs[1].rotation.x=-legs[0].rotation.x
  if t>=1.0:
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
 var before:=position
 walk(motion*5.0*dt)
 stride=move_toward(stride,1.0 if position.distance_squared_to(before)>0.00001 else 0.0,dt*9.0)
 settle=maxf(0.0,settle-dt)
 body.scale.y=1.0+0.023*sin(clock*3.3)-0.21*sin(PI*settle/0.18)
 body.position.y=0.061*absf(sin(phase))*stride
 legs[0].rotation.x=sin(phase)*0.66*stride
 legs[1].rotation.x=-legs[0].rotation.x

func _process(dt:float) -> void:
 clock+=dt
 var swing:float=sin(clock*15.0) if climbing else sin(phase)*stride
 for i:int in 2:
  var side:float=-1.0 if i==0 else 1.0
  var stroke:float=side*sin(elapsed*TAU*2.7)
  var reach:float=(stroke+1.0)*0.5
  var shoulder:=Vector3(side*0.29,0.78,0)
  var hand:=Vector3(side*0.34,0.43,-side*swing*0.29)
  if climbing:
   hand=Vector3(side*(0.45+0.10*reach),0.81+reach*0.64,-0.32-0.17*reach)
   legs[i].position=Vector3(side*0.28,0.19+0.28*(1.0-reach),-0.18*(1.0-reach))
   legs[i].rotation.x=0.32+0.89*(1.0-reach)
  else:
   legs[i].position=Vector3(side*0.16,0.18,0)
  grips[i].position=hand
  arms[i].position=(shoulder+hand)*0.5
  arms[i].scale.y=shoulder.distance_to(hand)/0.48
  arms[i].quaternion=Quaternion(Vector3.DOWN,(hand-shoulder).normalized())
 var tail:=Vector3(0.08,0.86,0.28)
 for j:int in scarf.size():
  var wave:float=clock*5.4-j*0.69
  var rot:=Vector3(0.23-0.31*stride+0.26*sin(wave),0.42+0.48*cos(wave*0.77),0)
  var segment:=Basis.from_euler(rot).z*0.17
  scarf[j].rotation=rot
  scarf[j].position=tail+segment*0.5
  tail+=segment
func draw_pad() -> void:
 if finger!=-1:
  hud.draw_circle(anchor,54,Color(0,0.2,0.3,0.3))
  hud.draw_circle(anchor+stick*38,19,Color(1,1,1,0.6))
func pointer(id:int,p:Vector2,down:bool) -> void:
 if down and finger==-1 and p.y>55:
  finger=id
  anchor=p
 elif not down and id==finger:
  finger=-1
  stick=Vector2.ZERO
 hud.queue_redraw()

func _input(event:InputEvent) -> void:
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
