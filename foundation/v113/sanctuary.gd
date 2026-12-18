extends "res://architecture.gd"
@export_range(25,46) var camera_span:float=34.0
@export_range(45,75) var camera_pitch:float=57.0
@export var offset:=Vector3(0,0,-1.4)
var hero:=preload("res://placeholder_controller.gd").new()
var camera:=preload("res://camera_rig.gd").new()
func _ready() -> void:
 rng.seed=113
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("#52c6d6")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#e5eeff")
 env.ambient_light_energy=0.41
 camera.span=camera_span
 camera.pitch=camera_pitch
 camera.framing=offset
 camera.environment=env
 add_child(camera)
 camera.current=true
 var sun:=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-42,42,0)
 sun.light_color=Color("#fff2d5")
 sun.light_energy=0.59
 sun.shadow_enabled=true
 sun.shadow_bias=0.025
 sun.shadow_normal_bias=0.55
 sun.shadow_blur=2.1
 sun.directional_shadow_max_distance=62
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 add_child(sun)
 var bank:=MeshInstance3D.new()
 var plane:=PlaneMesh.new()
 plane.size=Vector2(100,120)
 var mist:=ShaderMaterial.new()
 mist.shader=preload("res://sky.gdshader")
 plane.material=mist
 bank.mesh=plane
 bank.position=Vector3(0,-19,-12)
 bank.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(bank)
 landscape()
 batch()
 for j:int in 26:
  petals.append(shape("orb","#ff6744" if j%2 else "#c73142",Vector3.ZERO,Vector3(0.22,0.043,0.13),Vector3.ZERO,self))
 add_child(hero)
 setup_stars()
 setup_pack()
 camera.frame(Vector3(hero.position.x,0,hero.position.z))
 print("SANCTUARY_READY")
var wind_time:=0.0
var follow_y:=0.0
func _process(dt:float) -> void:
 wind_time+=dt
 update_stars()
 if hero.climbing:
  follow_y=hero.position.y
 elif not hero.airborne:
  follow_y=lerpf(follow_y,hero.position.y,1.0-exp(-7.0*dt))
 camera.frame(Vector3(hero.position.x,follow_y,hero.position.z))
 for i:int in crowns.size():
  var wave:float=wind_time*1.5+i*2.6
  crowns[i].position=Vector3(0.105*sin(wave),0.04*cos(wave),0.06*sin(1.4*wave))
 for j:int in petals.size():
  var t:float=fposmod(wind_time*0.19+j*0.618,1.0)
  var side:float=-1.0 if j%2 else 1.0
  petals[j].position=Vector3(side*(5.4+1.5*sin(j*3.7)-2.4*t),3.65*(1.0-t)+0.1,-6.0+3.5*t+sin(j*1.7+wind_time))
  petals[j].rotation=Vector3(t*9,j+wind_time*2,t*6)


# Optional silhouette study only. No actors, damage, timers or targeting.
const SOUTH:=Vector3(-2.35,0,3.45)
const NORTH:=Vector3(2.15,0,-3.45)
const CLEAR_RADIUS:=2.1
const MARKERS:=[SOUTH+Vector3(-0.92,0,-0.43),SOUTH+Vector3(0.79,0,-0.71),SOUTH+Vector3(0.3,0,0.98),
 NORTH+Vector3(-1.02,0,0.34),NORTH+Vector3(0.7,0,0.87),NORTH+Vector3(0.13,0,-1.1)]
var samples:Node3D
func _input(event:InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_V:
  if samples!=null:
   samples.visible=not samples.visible
   return
  samples=Node3D.new()
  add_child(samples)
  for i:int in 5:
   var a:float=(i-2)*0.51
   var direction:=Vector3(sin(a),0,-cos(a))
   var pos:=hero.position+direction*1.87+UP*0.55
   var rot:=Vector3(-PI/2,-a,0)
   shape("cone","#083d61",pos,Vector3(0.39,1.18,0.39),rot,samples)
   shape("cone","#00b5ce",pos+UP*0.11+Vector3.BACK*0.08,Vector3(0.29,1.02,0.29),rot,samples)
   shape("cone",LIGHT,pos+UP*0.19+Vector3.BACK*0.13,Vector3(0.115,0.79,0.115),rot,samples)
   shape("box","#083d61",pos-direction*0.39,Vector3(0.54,0.11,0.13),Vector3(0,-a,0),samples)

const SPOTS:=[Vector3(-3.4,0,2.4),Vector3(0,2,16),Vector3(3.3,0,-3.4)]
var stars:Array[Node3D]=[]
var count:=0
var objective:=Label.new()
var portal:=Node3D.new()

func setup_stars() -> void:
 for p:Vector3 in SPOTS:
  var star:=Node3D.new()
  add_child(star)
  star.position=p
  stars.append(star)
  shape("ring",GOLD,Vector3.ZERO,Vector3.ONE*1.47,Vector3(0.63,0,0),star)
  for side:int in [-1,1]:
   shape("cone",LIGHT,UP*0.31*side,Vector3(0.66,0.64,0.66),Vector3(0,0,PI if side<0 else 0.0),star)
 add_child(portal)
 portal.position=Vector3(0,3.45,-11.28)
 portal.visible=false
 for i:int in 3:
  shape("ring",LIGHT if i!=1 else "#dfacff",Vector3.ZERO,Vector3.ONE*(3.35-i*0.52),Vector3(0.55,0,0),portal)
 add_child(objective)
 objective.position=Vector2(0,44)
 objective.size=Vector2(720,46)
 objective.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 objective.add_theme_font_size_override("font_size",26)
 objective.add_theme_constant_override("outline_size",8)
 objective.mouse_filter=Control.MOUSE_FILTER_IGNORE
 objective.text="Collect the sky crystals   0 / 3"

func update_stars() -> void:
 for i:int in stars.size():
  var star:=stars[i]
  if not star.visible:
   continue
  var spot:Vector3=SPOTS[i]
  star.position.y=spot.y+0.89+0.15*sin(wind_time*2.5+i)
  star.rotation.y=wind_time*1.55
  if not hero.airborne and hero.position.distance_to(spot)<1.18:
   star.visible=false
   count+=1
   objective.text="Collect the sky crystals   %d / 3"%count
   if count==3:
    objective.text="Reach the northern gate"
    portal.visible=true
   elif not stars[1].visible:
    objective.text="Courtyard crystals   %d / 3"%count
   elif count==2:
    objective.text="Cross the southern bridges   2 / 3"
 if portal.visible:
  portal.scale=Vector3.ONE*(1.0+0.06*sin(wind_time*3.0))
  if hero.position.distance_to(Vector3(0,2,-11.2))<1.42:
   objective.text="Celestial Gate awakened"

const Sentinel:=preload("res://sentinel.gd")
var pack:Array[Sentinel]=[]
var report:=Label.new()
var hits:=0
var avoided:=0
func setup_pack() -> void:
 for point:Vector3 in MARKERS:
  var guard:=Sentinel.new()
  guard.position=point
  guard.resolved.connect(record_strike)
  add_child(guard)
  pack.append(guard)
 add_child(report)
 report.position=Vector2(0,91)
 report.size=Vector2(720,36)
 report.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 report.add_theme_font_size_override("font_size",21)
 report.add_theme_constant_override("outline_size",7)
 report.mouse_filter=Control.MOUSE_FILTER_IGNORE
 report.text="Step out of red circles"

func record_strike(hit:bool) -> void:
 if hit:
  hits+=1
 else:
  avoided+=1
 report.text="Hits  %d     Dodged  %d"%[hits,avoided]

func _physics_process(dt:float) -> void:
 for guard:Sentinel in pack:
  guard.step(dt,hero.position,not hero.airborne and hero.position.z<6.5 and hero.position.z> -6.5)
