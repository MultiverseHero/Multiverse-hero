extends "res://architecture.gd"
@export_range(10,46) var camera_span:float=21.0
@export_range(45,75) var camera_pitch:float=50.0
@export var offset:=Vector3.ZERO
var camera:=preload("res://camera_rig.gd").new()
func _ready() -> void:
 rng.seed=113
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("#52c6d6")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#e5eeff")
 env.ambient_light_energy=0.5
 camera.span=camera_span
 camera.pitch=camera_pitch
 camera.framing=offset
 camera.environment=env
 add_child(camera)
 camera.current=true
 var sun:=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-54,-23,0)
 sun.light_color=Color("#fff1df")
 sun.light_energy=0.64
 sun.shadow_enabled=true
 sun.shadow_bias=0.025
 sun.shadow_normal_bias=0.55
 sun.shadow_blur=2.1
 sun.directional_shadow_max_distance=62
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 add_child(sun)
 var bank:=MeshInstance3D.new()
 var plane:=PlaneMesh.new()
 plane.size=Vector2(100,210)
 var mist:=ShaderMaterial.new()
 mist.shader=preload("res://sky.gdshader")
 plane.material=mist
 bank.mesh=plane
 bank.position=Vector3(0,-19,-12)
 bank.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(bank)
 courtyard(0.0)
 courtyard(-18.0)
 viaduct()
 gate(Vector3(0,0,-21.8))
 batch()
 camera.frame(focus)
 if OS.has_feature("web"):
  RenderingServer.frame_post_draw.connect(first_frame,CONNECT_ONE_SHOT)

func first_frame() -> void:
 JavaScriptBridge.eval("window.mvhFrameReady && window.mvhFrameReady()",true)

var focus:=Vector3(0,0,-1.4)
var destination:=Vector3(0,0,-1.4)
var desired_span:=21.0
var clock:=0.0
func _process(dt:float) -> void:
 clock+=dt
 if OS.has_feature("web"):
  var browser:=JavaScriptBridge.get_interface("window")
  destination.x=float(browser.studyX)
  destination.z=float(browser.studyZ)
  desired_span=float(browser.studyZoom)
 var follow:=1.0-exp(-dt*7.0)
 focus=focus.lerp(destination,follow)
 camera.span=lerpf(camera.span,desired_span,follow)
 camera.frame(focus)
 for j:int in crowns.size():
  crowns[j].position=Vector3(0.065*sin(clock*1.3+j),0.028*cos(clock+j),0.04*sin(clock*1.4+j))

func courtyard(z:float) -> void:
 var c:=Vector3(0,0,z)
 shape("rock","#334a66",c-UP*3.45,Vector3(12.95,6.25,12.95))
 shape("disc",SEA,c-UP*0.48,Vector3(13.19,0.46,13.19))
 shape("disc",STONE,c-UP*0.132,Vector3(13.2,0.264,13.2))
 shape("ring",GOLD,c-UP*0.29,Vector3(13.28,0.15,13.28))
 shape("disc","#1b5662",c+UP*0.012,Vector3(3.1,0.024,3.1))
 shape("ring",GOLD,c+UP*0.034,Vector3(3.09,0.09,3.09))
 for j:int in 12:
  var a:=TAU*j/12
  var d:=Vector3(cos(a),0,sin(a))
  shape("box",GOLD,c+d*0.75+UP*0.031,Vector3(1.05,0.01,0.09),Vector3(0,-a,0))
  shape("box","#99e6df",c+d*0.94+UP*0.045,Vector3.ONE*0.18*Vector3(1,0.05,1),Vector3(0,PI/4-a,0))
  shape("box",GOLD,c+d*2.91+UP*0.014,Vector3(0.25,0.02,0.25),Vector3(0,PI/4-a,0))
 shape("disc",GOLD,c+UP*0.055,Vector3(0.91,0.018,0.91))
 shape("disc",LIGHT,c+UP*0.07,Vector3(0.67,0.024,0.67))
 for j:int in 36:
  var a:=TAU*j/36
  var d:=Vector3(cos(a),0,sin(a))
  if absf(d.x)<0.35:continue
  var rim:=c+d*6.31
  shape("rock","#476578",rim-UP*2.35,Vector3(1.24,4.18,1.55),Vector3(0,-a,0.1))
  shape("box",STONE,rim,Vector3(0.43,0.32,1.06),Vector3(0,-a,0))
  if j%5==0:post(rim,0.83)
  for k:int in 5:
   var bush:=rim-d*rng.randf_range(0.25,1.0)+Vector3(-d.z,0,d.x)*rng.randf_range(-0.49,0.49)
   shape("orb","#5c996e" if k%2 else "#a0bd58",bush,Vector3(0.65,0.55,0.73))
   if k%2:shape("orb","#ffd48a" if j%2 else "#ff8b6d",bush+UP*0.27,Vector3(0.19,0.14,0.21))
 for side:int in [-1,1]:
  tree(c+Vector3(side*4.68,0,-2.16+0.67*side),0.92)
  for j:int in 3:
   var p:=c+Vector3(side*(4.25+0.42*j),0,2.24-0.41*j)
   var k:=1.26 if j==1 else 0.68
   gem(p+UP*k*0.52,k,LIGHT if j!=2 else "#dfacff")
  for j:int in 24:
   var p:=c+Vector3(side*rng.randf_range(2.1,4.4),0.018,rng.randf_range(-3.6,1.4))
   shape("orb","#fa7860" if j%3 else "#ecb256",p,Vector3(0.17,0.025,0.08),Vector3(0,j,0))

func viaduct() -> void:
 var c:=Vector3(0,0,-9)
 shape("box",STONE,c-UP*0.18,Vector3(4.1,0.42,6.0))
 for side:int in [-1,1]:
  for j:int in 15:
   var a:=PI*(j+0.5)/15
   var arch:=c+Vector3(1.8*side,-3.4+2.76*sin(a),2.85*cos(a))
   shape("box",STONE,arch,Vector3(0.52,0.58,0.62),Vector3(a-PI/2,0,0))
  for j:int in 5:
   var foot:=c+Vector3(1.91*side,0,(j-2)*1.46)
   post(foot,1.08 if j%2==0 else 0.67)
   if j%2==0:gem(foot+UP*1.61,0.56,LIGHT)
  for y:float in [0.24,0.59]:
   shape("box",SEA,c+Vector3(1.91*side,y,0),Vector3(0.2,0.13,5.84))
   shape("box",GOLD,c+Vector3(1.91*side,y+0.079,0),Vector3(0.21,0.032,5.84))
  shape("box",GOLD,c+Vector3(side*1.36,0.041,0),Vector3(0.073,0.014,5.98))
  for j:int in 7:
   shape("box",SEA,c+Vector3(side*1.12,0.045,j-3),Vector3(0.18,0.02,0.18),Vector3(0,PI/4,0))
