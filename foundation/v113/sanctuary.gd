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
 env.ambient_light_energy=0.39
 camera.span=camera_span
 camera.pitch=camera_pitch
 camera.framing=offset
 camera.environment=env
 add_child(camera)
 camera.current=true
 var sun:=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-42,42,0)
 sun.light_color=Color("#fff2d5")
 sun.light_energy=0.66
 sun.shadow_enabled=true
 sun.shadow_bias=0.025
 sun.shadow_normal_bias=0.55
 sun.shadow_blur=1.6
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
 add_child(hero)
 camera.frame(hero.position)
 print("SANCTUARY_READY")
func _process(_dt:float) -> void:
 camera.frame(hero.position)

# Optional silhouette study only. No actors, damage, timers or targeting.
var samples:Node3D
func _input(event:InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_V:
  if samples!=null:
   samples.visible=not samples.visible
   return
  samples=Node3D.new()
  add_child(samples)
  for p:Vector3 in [Vector3(-3,0,-3),Vector3(-2,0,-4),Vector3(-1.4,0,-2),Vector3(3,0,-3)]:
   var k:float=1.72 if p.x>0 else 1.0
   shape("orb",DARK,p+UP*0.47*k,Vector3(0.82,0.8,1.28)*k,Vector3.ZERO,samples)
   for side:int in [-1,1]:
    shape("cone",GOLD,p+Vector3(0.34*side,0.92,0.36)*k,Vector3(0.27,0.67,0.26)*k,Vector3(0,0,-side*0.47),samples)
  for i:int in 5:
   var a:float=(i-2)*0.51
   shape("cone",LIGHT,hero.position+Vector3(sin(a)*1.87,0.55,-cos(a)*1.87),Vector3(0.18,0.89,0.18),Vector3(-PI/2,-a,0),samples)
