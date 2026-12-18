extends "res://architecture.gd"
@export_range(25,46) var camera_span:float=38.0
@export_range(45,75) var camera_pitch:float=57.0
@export var offset:=Vector3(0,0,-3.65)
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
 hero.fell.connect(respawn)
 setup_stars()
 setup_pack()
 add_child(fan)
 fan.defeated.connect(reward)
 setup_progress()
 setup_checks()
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
const SOUTH:=Vector3(-6.95,0,1.55)
const NORTH:=Vector3(2.15,0,-3.1)
const CLEAR_RADIUS:=2.1
const MARKERS:=[SOUTH+Vector3(-0.92,0,-0.43),SOUTH+Vector3(0.79,0,-0.71),SOUTH+Vector3(0.3,0,0.98),
 NORTH+Vector3(-1.02,0,0.34),NORTH+Vector3(0.7,0,0.87),NORTH+Vector3(0.13,0,-1.1)]
var fan:=preload("res://spectral_fan.gd").new()
func _input(event:InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_V:
  fan.visible=not fan.visible

const SPOTS:=[Vector3(-10.1,0,0.4),Vector3(0,2,23),Vector3(3.3,0,-3.4)]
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
 portal.position=Vector3(0,GATE_Y+1.45,-11.28)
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
  if hero.position.distance_to(Vector3(0,GATE_Y,-11.2))<1.42:
   objective.text="Celestial Gate awakened"

const Sentinel:=preload("res://sentinel.gd")
var pack:Array[Sentinel]=[]
var report:=Label.new()
var hits:=0
var avoided:=0
func setup_pack() -> void:
 var homes:Array[Vector3]=[]
 homes.assign(MARKERS)
 homes.append_array([Vector3(11.8,0,-1),Vector3(13.8,0,-0.6),Vector3(12.9,0,1.45)])
 for point:Vector3 in homes:
  var guard:=Sentinel.new()
  guard.position=point
  guard.elite=point==homes.back()
  if guard.elite:
   guard.elite_down.connect(elite_reward)
  guard.resolved.connect(record_strike.bind(guard.elite))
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

func respawn() -> void:
 course_stage=0
 result_time=0
 hero.return_safe()
 health=100
 grace=3.0
 follow_y=hero.position.y
var elite_notice:=0.0
func elite_reward() -> void:
 shards+=3
 elite_notice=2.5
 save_progress()
func record_strike(hit:bool,elite:bool=false) -> void:
 if hit:
  hits+=1
  if grace<=0:
   health-=24 if elite else 12
   grace=0.45
   if health<=0:
    respawn()
 else:
  avoided+=1
 report.text="Hits  %d     Dodged  %d"%[hits,avoided]

func _physics_process(dt:float) -> void:
 fan.tick(dt,hero.position,pack,not hero.airborne and absf(hero.position.z)<7.0)
 update_progress(dt)
 for guard:Sentinel in pack:
  guard.step(dt,hero.position,not hero.airborne and hero.position.z<6.5 and hero.position.z> -6.5)

var health:=100
var grace:=0.0
var player_level:=1
var weapon_level:=1
var player_xp:=0
var weapon_xp:=0
var shards:=0
var chest:=Node3D.new()
var course_stage:=0
var course_time:=0.0
var course_best:=0.0
var result_time:=0.0
var claimed:=false
var toast:=0.0
var drops:Array[Node3D]=[]
var status:=Label.new()
const SLOT:="user://sanctuary_115.cfg"
func setup_progress() -> void:
 add_child(status)
 status.position=Vector2(0,127)
 status.size=Vector2(720,34)
 status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 status.add_theme_font_size_override("font_size",19)
 status.add_theme_constant_override("outline_size",6)
 status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var cfg:=ConfigFile.new()
 if cfg.load(SLOT)==OK:
  player_level=int(cfg.get_value("hero","level",1))
  weapon_level=int(cfg.get_value("fan","level",1))
  player_xp=int(cfg.get_value("hero","xp",0))
  weapon_xp=int(cfg.get_value("fan","xp",0))
  shards=int(cfg.get_value("bag","shards",0))
  course_best=float(cfg.get_value("course","best_five",0.0))
  claimed=bool(cfg.get_value("bag","sky_chest",false))
 add_child(chest)
 var last:Vector2=SkyRoute.ISLES[SkyRoute.ISLES.size()-1]
 chest.position=Vector3(last.x,0,last.y)
 chest.visible=not claimed
 shape("box","#954427",UP*0.37,Vector3(1.14,0.69,0.78),Vector3.ZERO,chest)
 for y:float in [0.09,0.51,0.73]:
  shape("box",GOLD,UP*y,Vector3(1.18,0.075,0.82),Vector3.ZERO,chest)
 for side:int in [-1,1]:
  shape("box",GOLD,Vector3(0.41*side,0.41,0),Vector3(0.09,0.75,0.84),Vector3.ZERO,chest)
 shape("orb",LIGHT,Vector3(0,0.49,0.44),Vector3(0.22,0.22,0.1),Vector3.ZERO,chest)
func save_progress() -> void:
 if not is_physics_processing():
  return
 var cfg:=ConfigFile.new()
 cfg.set_value("hero","level",player_level)
 cfg.set_value("fan","level",weapon_level)
 cfg.set_value("hero","xp",player_xp)
 cfg.set_value("fan","xp",weapon_xp)
 cfg.set_value("bag","shards",shards)
 cfg.set_value("course","best_five",course_best)
 cfg.set_value("bag","sky_chest",claimed)
 cfg.save(SLOT)
func hero_cost() -> int:
 return roundi(100*pow(1.22,player_level-1))
func fan_cost() -> int:
 return roundi(60*pow(1.16,weapon_level-1))
func reward(at:Vector3) -> void:
 player_xp+=10
 weapon_xp+=10
 if player_xp>=hero_cost():
  player_xp-=hero_cost()
  player_level+=1
 if weapon_xp>=fan_cost():
  weapon_xp-=fan_cost()
  weapon_level+=1
 if drops.size()>=54:
  drops.pop_front().queue_free()
 var gem:=Node3D.new()
 add_child(gem)
 gem.position=at+UP*0.34
 for side:int in [-1,1]:
  shape("cone","#dd8cff" if side==1 else "#874bbd",UP*side*0.12,Vector3(0.32,0.24,0.32),Vector3(0,0,PI if side<0 else 0.0),gem)
 drops.append(gem)
 save_progress()
func course_tick(dt:float) -> void:
 result_time=maxf(0,result_time-dt)
 var point:=Vector2(hero.position.x,hero.position.z)
 if course_stage==0:
  if hero.airborne and hero.start.z< -4.0 and hero.start.z>= -4.36 and absf(hero.start.x-13)<1.6 and hero.landing.z<hero.start.z:
   course_stage=1
   course_time=0.0
   result_time=0
  return
 course_time+=dt
 if hero.airborne:
  return
 if point.y> -5 or point.x<9:
  course_stage=0
  return
 if point.distance_to(SkyRoute.ISLES[course_stage-1])<=SkyRoute.RADIUS:
  course_stage+=1
  if course_stage>SkyRoute.ISLES.size():
   course_stage=0
   result_time=5.0
   if course_best<=0 or course_time<course_best:
    course_best=course_time
    save_progress()

func update_progress(dt:float) -> void:
 course_tick(dt)
 elite_notice=maxf(0,elite_notice-dt)
 for i:int in check_labels.size():
  check_labels[i].modulate=Color("#65ffe4") if hero.recent.has(hero.CHECKS[i]) else Color("#ffcf71")
 grace=maxf(0,grace-dt)
 toast=maxf(0,toast-dt)
 if not claimed and not hero.airborne and hero.position.distance_to(chest.position)<1.25:
  claimed=true
  chest.visible=false
  shards+=10
  toast=2.5
  save_progress()
 for j:int in range(drops.size()-1,-1,-1):
  var gem:=drops[j]
  gem.rotation.y+=dt*2
  if gem.position.distance_to(hero.position)<1.65:
   gem.position=gem.position.move_toward(hero.position,dt*10)
   if gem.position.distance_to(hero.position)<0.32:
    shards+=1
    gem.queue_free()
    drops.remove_at(j)
    save_progress()
 report.text="HP %d / 100    ·    Hero Lv.%d   %d/%d XP    ·    Shards %d"%[health,player_level,player_xp,hero_cost(),shards]
 report.modulate=Color("#ff9785") if health<=35 else Color.WHITE
 status.text="Spectral Fan Lv.%d   %d/%d XP    ·    %d DMG    ·    %d kills"%[weapon_level,weapon_xp,fan_cost(),fan.damage,fan.kills]
 if toast>0:
  status.text="Sky cache   +10 Shards"
 if course_stage>0:
  status.text="Sky Trail    %d / 5    ·    %.2f s"%[course_stage-1,course_time]
 elif result_time>0 and toast<=0:
  status.text="Sky Trail    %.2f s    ·    Best %.2f s"%[course_time,course_best]
 if elite_notice>0:
  status.text="Crown Sentinel defeated    +3 Shards"
var check_labels:Array[Label3D]=[]
func setup_checks() -> void:
 for i:int in hero.CHECKS.size():
  var pos:Vector3=hero.CHECKS[i]
  shape("ring","#8bfcf2",pos+UP*0.04,Vector3(1.12,0.07,1.12),Vector3.ZERO,self)
  var tag:=Label3D.new()
  tag.text="CP%d"%(i+1)
  tag.position=pos+Vector3(0.75,0.23,0.45)
  tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  tag.font_size=42
  tag.outline_size=12
  tag.pixel_size=0.011
  tag.no_depth_test=true
  add_child(tag)
  check_labels.append(tag)
