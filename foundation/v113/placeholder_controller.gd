extends "res://mesh_factory.gd"
var finger:int=-1
var anchor:=Vector2.ZERO
var stick:=Vector2.ZERO
var hud:=Control.new()
var body:=Node3D.new()
var legs:Array[Node3D]=[]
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
 shape("box","#ed3224",Vector3(0.28,0.75,0.52),Vector3(0.21,0.08,1.14),Vector3(0.2,0.47,0),body)
 for side:int in [-1,1]:
  shape("orb",LIGHT,Vector3(side*0.11,1.1,-0.41),Vector3.ONE*0.064,zero,body)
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
  if climbing:
   var over:float=smoothstep(0.64,1.0,t)
   position=start.lerp(landing,over)
   position.z=lerpf(-7.69,landing.z,over)
   position.y=lerpf(start.y,landing.y,smoothstep(0,0.85,t))
   body.rotation.x=-0.32*arc
   body.rotation.z=0.17*sin(t*TAU*3.0)*arc
   legs[0].rotation.x=sin(t*TAU*3.0)*arc
   legs[1].rotation.x=-legs[0].rotation.x
  if t>=1.0:
   climbing=false
   shadow_pad.visible=true
   airborne=false
   body.rotation.z=0
  return
 var d:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 walk((d+stick).limit_length()*5.0*dt)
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
