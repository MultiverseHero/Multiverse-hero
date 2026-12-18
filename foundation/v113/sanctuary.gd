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
 landscape()
 batch()
 add_child(hero)
 camera.frame(hero.position)
 print("SANCTUARY_READY")
func _process(_dt:float) -> void:
 camera.frame(hero.position)
