extends "res://architecture.gd"
var hero:=preload("res://placeholder_controller.gd").new()
var camera:=preload("res://camera_rig.gd").new()
func _ready() -> void:
 rng.seed=113
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("#52c6d6")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#e5eeff")
 env.ambient_light_energy=0.54
 camera.environment=env
 add_child(camera)
 camera.current=true
 var sun:=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-54,-41,0)
 sun.light_color=Color("#fff2d5")
 sun.light_energy=0.93
 sun.shadow_enabled=true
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
