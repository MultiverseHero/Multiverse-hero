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
 env.ambient_light_energy=0.38
 camera.span=camera_span
 camera.pitch=camera_pitch
 camera.framing=offset
 camera.environment=env
 add_child(camera)
 camera.current=true
 var sun:=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-54,-23,0)
 sun.light_color=Color("#fff1df")
 sun.light_energy=0.43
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
 landscape()
 suncrest()
 batch()
 for j:int in 26:
  petals.append(shape("orb","#ff6744" if j%2 else "#c73142",Vector3.ZERO,Vector3(0.22,0.043,0.13),Vector3.ZERO,self))
 add_child(hero)
 hero.fell.connect(defeat)
 setup_stars()
 setup_pack()
 add_child(fan)
 fan.defeated.connect(reward)
 init_gear()
 setup_progress()
 setup_traps()
 setup_inventory()
 apply_gear()
 setup_checks()
 setup_guide()
 setup_vitals()
 if resume_dead:
  defeat()
 camera.frame(Vector3(hero.position.x,0,hero.position.z))
 print("SANCTUARY_READY")
var wind_time:=0.0
var follow_y:=0.0
func _process(dt:float) -> void:
 orb.queue_redraw()
 if dead:
  death_tick(dt)
  tick_loot(dt)
  return
 wind_time+=dt
 update_stars()
 if hero.climbing:
  follow_y=hero.position.y
 elif hero.airborne:
  var altitude:float=maxf(0.0,hero.position.y)
  var aim:float=minf(hero.start.y,altitude+0.38)
  follow_y=lerpf(follow_y,aim,1.0-exp(-5.8*dt))
 else:
  follow_y=lerpf(follow_y,hero.position.y,1.0-exp(-7.0*dt))
 camera.span=camera_span
 camera.frame(Vector3(hero.position.x,follow_y,hero.position.z))
 guide_tick()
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
 if dead:
  return
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_I:
  get_viewport().set_input_as_handled()
  toggle_bag()
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_V:
  fan.visible=not fan.visible

const SPOTS:=[Vector3(-11.25,0,0.8),Vector3(0,4,39)]
var stars:Array[Node3D]=[]
var trail_clear:=false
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

func crystal_hint() -> void:
 portal.visible=count==3
 objective.text="Collect sky crystals   %d / 3"%count
 if count==2 and not claimed:
  objective.text="Open the Sky Trail chest   2 / 3"
 if count==3:
  objective.text="Reach the northern gate"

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
   crystal_mask|=1<<i
   save_progress()
   crystal_hint()
 if portal.visible:
  portal.scale=Vector3.ONE*(1.0+0.06*sin(wind_time*3.0))
  update_watch(not hero.airborne and hero.position.distance_to(Vector3(0,GATE_Y,-11.2))<1.42)

const WATCH_PRIZE:=12
var crystal_mask:=0
var watch_active:=false
var watch_paid:=false
var watch_elite:=false
var watch_gear:=false
var watch_kills:=0

func update_watch(at_gate:bool) -> void:
 if watch_paid:
  objective.text="Training complete   ·   Gate ready" if ridge_found else "Find the shrine beyond the southern garden"
  return
 if not watch_active:
  if not at_gate:
   return
  watch_active=true
  watch_gear=worn.has(true)
  notice.text="Celestial Gate awakened   •   Gatewatch started"
  notice_left=3.0
  save_progress()
 if watch_gear and watch_elite and watch_kills==6:
  objective.text="Return to the northern gate   •   +12 Shards"
  if at_gate:
   watch_paid=true
   shards+=WATCH_PRIZE
   notice.text="Gatewatch complete   •   +12 Shards"
   notice_left=4.0
   save_progress()
  return
 if not watch_gear:
  objective.text="Equip gear" if ranks.max()>=0 else "Find equipment from enemies"
 elif watch_kills<6:
  objective.text="Defeat foes   %d / 6"%watch_kills
 else:
  objective.text="Slay the eastern elite"

func write_watch(cfg:ConfigFile) -> void:
 cfg.set_value("watch","crystals",crystal_mask)
 cfg.set_value("watch","active",watch_active)
 cfg.set_value("watch","gear",watch_gear)
 cfg.set_value("watch","elite",watch_elite)
 cfg.set_value("watch","kills",watch_kills)
 cfg.set_value("watch","paid",watch_paid)

func read_watch(cfg:ConfigFile) -> void:
 crystal_mask=int(cfg.get_value("watch","crystals",0))&7
 claimed=claimed or (crystal_mask&4)!=0
 count=1 if claimed else 0
 if claimed:
  crystal_mask|=4
 for i:int in stars.size():
  stars[i].visible=(crystal_mask&(1<<i))==0
  if not stars[i].visible:
   count+=1
 portal.visible=count==3
 watch_active=portal.visible and bool(cfg.get_value("watch","active",false))
 watch_paid=watch_active and bool(cfg.get_value("watch","paid",false))
 watch_gear=bool(cfg.get_value("watch","gear",false))
 watch_elite=bool(cfg.get_value("watch","elite",false))
 watch_kills=clampi(int(cfg.get_value("watch","kills",0)),0,6)
 crystal_hint()
 if watch_active:
  update_watch(false)

const Sentinel:=preload("res://sentinel.gd")
var pack:Array[Sentinel]=[]
var report:=Label.new()
var hits:=0
var avoided:=0
func setup_pack() -> void:
 var homes:Array[Vector3]=[]
 homes.assign(MARKERS)
 homes.append_array([Vector3(11.8,0,-1),Vector3(13.8,0,-0.6),Vector3(12.9,0,1.45)])
 for x:float in [-5.9,5.9,0.0]:
  var z:float=53.0 if x==0 else 44.0
  for j:int in [-1,0,1]:
   homes.append(Vector3(x+j*1.12,4,z+(1.0 if j==0 else -0.48)))
 homes.append_array([Vector3(-1.6,4,51.8),Vector3(1.6,4,51.8),Vector3(0,4,55)])
 for point:Vector3 in homes:
  var guard:=Sentinel.new()
  guard.position=point
  guard.opening=MARKERS.has(point)
  guard.elite=point==homes[8]
  guard.caster=point==homes[4] or point==homes[6] or (point.z>37 and point.z==floorf(point.z))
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
 report.text="Keep your distance from sentinels"

func respawn() -> void:
 if not dead or death_time<2.0:
  return
 dead=false
 veil.visible=false
 gear_open.visible=true
 hero.process_mode=Node.PROCESS_MODE_INHERIT
 fan.visible=show_fan
 notice_left=0
 notice.visible=false
 trail_clear=false
 course_stage=0
 result_time=0
 hero.return_safe()
 health=health_limit
 regen_wait=0.0
 regen_fraction=0.0
 grace=3.0
 save_progress()
 follow_y=hero.position.y
var elite_loot:=false
var elite_notice:=0.0
func elite_reward() -> void:
 shards+=3
 elite_notice=2.5
 elite_loot=true
 if watch_active and watch_gear and watch_kills==6 and not watch_paid:
  watch_elite=true
 save_progress()
func record_strike(hit:bool,elite:bool=false) -> void:
 if hit:
  hits+=1
  if grace<=0:
   regen_wait=4.0
   regen_fraction=0.0
   health-=24 if elite else 12
   grace=0.45
   if health<=0:
    defeat()
 else:
  avoided+=1
 report.text="Hits  %d     Missed  %d"%[hits,avoided]

var entry_time:=3.0
func _physics_process(dt:float) -> void:
 if dead:
  return
 if entry_time>0:
  entry_time=maxf(0,entry_time-dt)
  if hero.ground_velocity.length_squared()>0.01 or hero.airborne:
   entry_time=0
 fan.tick(dt,hero.position,pack,entry_time<=0 and not hero.airborne and (absf(hero.position.z)<7.0 or hero.position.z>=35))
 update_progress(dt)
 for guard:Sentinel in pack:
  if dead:
   return
  guard.step(dt,hero.position,entry_time<=0 and not hero.airborne and ((hero.position.z<6.5 and hero.position.z> -6.5) or hero.position.z>=35))

var regen_wait:=0.0
var regen_fraction:=0.0
const BASE_REGEN:=2.0
func recover_health(dt:float) -> void:
 if dead or health<=0:
  return
 var available:=maxf(0.0,dt-regen_wait)
 regen_wait=maxf(0.0,regen_wait-dt)
 if health>=health_limit:
  regen_fraction=0.0
  return
 regen_fraction+=available*(BASE_REGEN+extra_regen)
 var gain:=floori(regen_fraction+0.000001)
 regen_fraction=maxf(0,regen_fraction-gain)
 health=mini(health_limit,health+gain)

var health:=100
var grace:=0.0
var player_level:=1
var weapon_level:=1
var player_xp:=0
var weapon_xp:=0
var shards:=0
# Legacy save data only. Never grant or spend this balance.
var legacy_cores:=0
var resume_dead:=false
var chest:=Node3D.new()
var course_stage:=0
var course_time:=0.0
var course_best:=0.0
var result_time:=0.0
var ridge_found:=false
var relic:=Node3D.new()
var claimed:=false
var toast:=0.0
var drops:Array[Node3D]=[]
var status:=Label.new()
const SLOT:="user://sanctuary_130.cfg"
func setup_progress() -> void:
 add_child(status)
 status.position=Vector2(0,127)
 status.size=Vector2(720,34)
 status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 status.add_theme_font_size_override("font_size",19)
 status.add_theme_constant_override("outline_size",6)
 status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var cfg:=ConfigFile.new()
 if cfg.load(SLOT)==OK or cfg.load("user://sanctuary_129.cfg")==OK or cfg.load("user://sanctuary_128.cfg")==OK or cfg.load("user://sanctuary_127_6.cfg")==OK or cfg.load("user://sanctuary_127_5.cfg")==OK or cfg.load("user://sanctuary_127_4.cfg")==OK or cfg.load("user://sanctuary_127_3.cfg")==OK or cfg.load("user://sanctuary_127_2.cfg")==OK or cfg.load("user://sanctuary_127.cfg")==OK or cfg.load("user://sanctuary_126.cfg")==OK or cfg.load("user://sanctuary_125.cfg")==OK or cfg.load("user://sanctuary_124.cfg")==OK or cfg.load("user://sanctuary_123.cfg")==OK or cfg.load("user://sanctuary_122.cfg")==OK or cfg.load("user://sanctuary_121.cfg")==OK or cfg.load("user://sanctuary_118.cfg")==OK or cfg.load("user://sanctuary_116.cfg")==OK or cfg.load("user://sanctuary_115.cfg")==OK:
  loot_count=int(cfg.get_value("bag","loot_count",0))
  for idx:int in SLOTS.size():
   ranks[idx]=clampi(int(cfg.get_value("gear",str(idx),-1)),-1,100)
   gear_levels[idx]=clampi(int(cfg.get_value("item_levels",str(idx),1)),1,TRIAL_LEVEL_CAP) if ranks[idx]>=0 else 1
   worn[idx]=ranks[idx]>=0 and bool(cfg.get_value("worn",str(idx),false))
   # Legacy saves without a ledger paid the original shard-only costs.
   var old_price:int=[0,10,35][gear_levels[idx]-1]
   paid_shards[idx]=clampi(int(cfg.get_value("spent",str(idx),old_price)),0,old_price)
   paid_scrolls[idx]=clampi(int(cfg.get_value("pages",str(idx),0)),0,int([0,2,6][gear_levels[idx]-1]))
  player_level=int(cfg.get_value("hero","level",1))
  weapon_level=int(cfg.get_value("fan","level",1))
  player_xp=int(cfg.get_value("hero","xp",0))
  weapon_xp=int(cfg.get_value("fan","xp",0))
  for family:int in 3:
   scrolls[family]=maxi(0,int(cfg.get_value("scrolls",str(family),0)))
  var stash:Array=cfg.get_value("bag","spares",[])
  for entry:Array in stash:
   if entry.size()==5 and int(entry[0])>=0 and int(entry[0])<SLOTS.size() and int(entry[2]) in [1,2,3]:
    spares.append(entry.duplicate())
  shards=int(cfg.get_value("bag","shards",0))
  course_best=float(cfg.get_value("course","best_seven",0.0))
  claimed=bool(cfg.get_value("bag","sky_chest",false))
  ridge_found=bool(cfg.get_value("bag","suncrest",false))
  read_watch(cfg)
  legacy_cores=maxi(0,int(cfg.get_value("bag","cores",0)))
  resume_dead=bool(cfg.get_value("hero","fallen",false))
  if bool(cfg.get_value("hero","east",false)):
   hero.recent.append(hero.CHECKS[1])
  if resume_dead:
   hero.position=hero.CHECKS[clampi(int(cfg.get_value("hero","return",0)),0,1)]
 add_child(relic)
 relic.position=Vector3(0,4.9,57)
 relic.visible=watch_paid and not ridge_found
 shape("ring",GOLD,Vector3.ZERO,Vector3.ONE*1.75,Vector3(1.1,0,0),relic)
 shape("orb",LIGHT,Vector3.ZERO,Vector3.ONE*0.57,Vector3.ZERO,relic)
 add_child(chest)
 var last:Vector2=SkyRoute.ISLES[SkyRoute.ISLES.size()-1]
 chest.position=Vector3(last.x,SkyRoute.RISE.back(),last.y)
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
 cfg.set_value("hero","fallen",dead)
 cfg.set_value("hero","east",hero.recent.has(hero.CHECKS[1]))
 cfg.set_value("hero","return",hero.CHECKS.find(hero.nearest_checkpoint()))
 cfg.set_value("bag","cores",legacy_cores)
 cfg.set_value("fan","level",weapon_level)
 cfg.set_value("hero","xp",player_xp)
 cfg.set_value("fan","xp",weapon_xp)
 cfg.set_value("bag","shards",shards)
 cfg.set_value("course","best_seven",course_best)
 cfg.set_value("bag","sky_chest",claimed)
 cfg.set_value("bag","loot_count",loot_count)
 for idx:int in SLOTS.size():
  cfg.set_value("gear",str(idx),ranks[idx])
  cfg.set_value("item_levels",str(idx),gear_levels[idx])
  cfg.set_value("worn",str(idx),worn[idx])
  cfg.set_value("spent",str(idx),paid_shards[idx])
  cfg.set_value("pages",str(idx),paid_scrolls[idx])
 cfg.set_value("bag","spares",spares)
 for family:int in 3:
  cfg.set_value("scrolls",str(family),scrolls[family])
 cfg.set_value("bag","suncrest",ridge_found)
 write_watch(cfg)
 cfg.save(SLOT)
func hero_cost() -> int:
 return roundi(100*pow(1.22,player_level-1))
func fan_cost() -> int:
 return roundi(60*pow(1.16,weapon_level-1))
func reward(at:Vector3) -> void:
 if watch_active and watch_gear and not watch_paid:
  watch_kills=mini(6,watch_kills+1)
 player_xp+=10
 weapon_xp+=10
 if player_xp>=hero_cost():
  player_xp-=hero_cost()
  player_level+=1
 if weapon_xp>=fan_cost():
  weapon_xp-=fan_cost()
  weapon_level+=1
  apply_gear()
 var gem:=Node3D.new()
 add_child(gem)
 gem.position=at+UP*0.34
 for side:int in [-1,1]:
  shape("cone","#dd8cff" if side==1 else "#874bbd",UP*side*0.12,Vector3(0.32,0.24,0.32),Vector3(0,0,PI if side<0 else 0.0),gem)
 var slot:int=floori(loot_count/3.0)%SLOTS.size()
 if loot_count%3==1 or elite_loot:
  gem.set_meta("page",FAMILY[slot])
  shape("box","#ffda8b",UP*0.44,Vector3(0.40,0.30,0.08),Vector3(-0.45,0,0.25),gem)
 if loot_count%3==0 or elite_loot:
  if elite_loot and ranks.has(-1):
   slot=ranks.find(-1)
  gem.set_meta("gear",slot)
  var roll:int=drop_rank()
  gem.set_meta("rank",roll)
  if roll>best_rank(slot):
   var marker:=shape("ring","#7fffe3" if roll<55 else "#ffad38",UP*0.14,Vector3.ONE*1.22,Vector3(0.57,0,0),gem)
   gem.set_meta("upgrade_marker",marker)
  elite_loot=false
  shape("ring",GOLD,Vector3.ZERO,Vector3.ONE*0.82,Vector3(0.57,0,0),gem)
 loot_count+=1
 gem.set_meta("ttl",LOOT_SECONDS)
 drops.append(gem)
 save_progress()
func course_tick(dt:float) -> void:
 result_time=maxf(0,result_time-dt)
 var point:=Vector2(hero.position.x,hero.position.z)
 if course_stage==0:
  if hero.airborne and hero.start.z< -4.0 and hero.start.z>= -SkyRoute.EAST_RADIUS-0.01 and absf(hero.start.x-13)<1.6 and hero.landing.z<hero.start.z:
   course_stage=1
   course_time=0.0
   result_time=0
  return
 course_time+=dt
 if hero.airborne:
  return
 if point.y> -SkyRoute.EAST_RADIUS or point.x<9:
  course_stage=0
  return
 if point.distance_to(SkyRoute.ISLES[course_stage-1])<=SkyRoute.WIDTH[course_stage-1]:
  course_stage+=1
  if course_stage>SkyRoute.ISLES.size():
   course_stage=0
   trail_clear=true
   result_time=5.0
   if course_best<=0 or course_time<course_best:
    course_best=course_time
    save_progress()

func update_progress(dt:float) -> void:
 tick_traps(dt)
 if dead:
  return
 recover_health(dt)
 course_tick(dt)
 relic.visible=watch_paid and not ridge_found
 if relic.visible:
  relic.rotation.y+=dt
  if not hero.airborne and hero.position.distance_to(relic.position)<1.65:
   ridge_found=true
   relic.visible=false
   shards+=10
   notice.text="Suncrest shrine   •   +10 Shards"
   notice_left=4.0
   save_progress()
 elite_notice=maxf(0,elite_notice-dt)
 for i:int in check_labels.size():
  check_labels[i].modulate=Color("#65ffe4") if hero.recent.has(hero.CHECKS[i]) else Color("#ffcf71")
 grace=maxf(0,grace-dt)
 toast=maxf(0,toast-dt)
 if trail_clear and not claimed and not hero.airborne and hero.position.distance_to(chest.position)<1.25:
  claimed=true
  crystal_mask|=4
  count+=1
  crystal_hint()
  chest.visible=false
  shards+=10
  toast=2.5
  save_progress()
 tick_loot(dt)
 notice_left=maxf(0,notice_left-dt)
 notice.visible=notice_left>0
 report.text="Hero Lv.%d    ·    %d Shards"%[player_level,shards]
 report.modulate=Color("#ff9785") if health<=35 else Color.WHITE
 status.text="Spectral Fan Lv.%d   %d/%d XP    ·    %d DMG    ·    %d kills"%[weapon_level,weapon_xp,fan_cost(),fan.damage,fan.kills]
 if watch_paid and hero.position.z>=22 and not ridge_found and not stars[1].visible:
  status.text="Suncrest Ridge   ·   Follow the paths south to the shrine"
 if toast>0:
  status.text="Sky crystal   •   +10 Shards"
 if course_stage>0:
  status.text="Sky Trail    %d / 7    ·    %.2f s"%[course_stage-1,course_time]
 elif result_time>0 and toast<=0:
  status.text="Sky Trail    %.2f s    ·    Best %.2f s"%[course_time,course_best]
 if elite_notice>0:
  status.text="Crown Sentinel   +3 Shards"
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

const DROP_CAP:=70
const GEAR_NAMES:=["Skyglass Ring","Vanguard Helm","Zephyr Boots","Spectral Fan","Dawnplate","Sun Mantle","Ridge Greaves","Mist Cloak","Star Gloves","Guard Belt","Tide Ring","Moon Pendant"]
const SLOTS:=["Ring I","Head","Boots","Weapon","Chest","Shoulders","Pants","Cloak","Gloves","Belt","Ring II","Necklace"]
const FAMILIES:=["Jewel","Armor","Weapon"]
const FAMILY:=[0,1,1,2,1,1,1,1,1,1,0,0]
const STATS:=["Blade damage","Max HP","Speed %","HP / sec"]
const STAT:=[0,1,2,0,1,1,1,2,2,1,3,3]
const STEP:=[1.0,3.0,1.0,1.0,2.0,1.0,2.0,1.0,1.0,1.0,0.1,0.1]
const TRIAL_LEVEL_CAP:=3
const LEVEL_COSTS:=[7,14]
const SCROLL_COSTS:=[2,4]
var scrolls:Array[int]=[0,0,0]
var ranks:Array[int]=[]
var worn:Array[bool]=[]
var gear_levels:Array[int]=[]
# Only item-level payments belong here. Future Power Rank costs are non-refundable.
var paid_scrolls:Array[int]=[]
var paid_shards:Array[int]=[]
# Each spare stores its own slot, rank, level and actual spending.
var spares:Array[Array]=[]
var extra_regen:=0.0
var loot_count:=0
var health_limit:=100
var bag:=Panel.new()
var gear_open:=Button.new()
var rows:Array[Button]=[]
var bag_info:=Label.new()
var notice:=Label.new()
var notice_left:=0.0
var chosen:=0
var spare_index:=-1
var pending:=false
var detail:=Label.new()
var compare:=Label.new()
var help_text:=Label.new()
var equip_btn:=Button.new()
var level_btn:=Button.new()
var salvage_btn:=Button.new()
var next_btn:=Button.new()
var prev_btn:=Button.new()

func init_gear() -> void:
 for i:int in SLOTS.size():
  ranks.append(-1)
  worn.append(false)
  gear_levels.append(1)
  paid_scrolls.append(0)
  paid_shards.append(0)

func primary(i:int) -> Array:
 return [i,ranks[i],gear_levels[i],paid_shards[i],paid_scrolls[i]]

func install(item:Array) -> void:
 var i:=int(item[0])
 ranks[i]=int(item[1])
 gear_levels[i]=int(item[2])
 paid_shards[i]=int(item[3])
 paid_scrolls[i]=int(item[4])

func viewed() -> Array:
 return primary(chosen) if spare_index<0 else spares[spare_index]

func best_rank(i:int) -> int:
 var best:int=ranks[i]
 for item:Array in spares:
  if int(item[0])==i:
   best=maxi(best,int(item[1]))
 return best

func can_edit() -> bool:
 return not dead and bag.visible and not reset_panel.visible

func level_item(idx:int) -> void:
 if not can_edit() or pending or idx!=chosen or idx<0 or idx>=SLOTS.size():
  return
 var item:=viewed()
 var k:=int(item[2])-1
 if int(item[1])<0 or k>=TRIAL_LEVEL_CAP-1:
  return
 var family:int=FAMILY[idx]
 var price:int=LEVEL_COSTS[k]
 var pages:int=SCROLL_COSTS[k]
 if shards<price or scrolls[family]<pages:
  return
 shards-=price
 scrolls[family]-=pages
 item[2]=k+2
 item[3]=int(item[3])+price
 item[4]=int(item[4])+pages
 if spare_index<0:
  install(item)
  apply_gear()
 refresh_inventory()
 save_progress()

func dismantle() -> void:
 if not can_edit() or ranks[chosen]<0:
  return
 if not pending:
  pending=true
  refresh_inventory()
  return
 var item:=viewed()
 shards+=2+int(item[3])
 scrolls[int(FAMILY[chosen])]+=int(item[4])
 if spare_index>=0:
  spares.remove_at(spare_index)
 else:
  worn[chosen]=false
  install([chosen,-1,1,0,0])
  for n:int in spares.size():
   if int(spares[n][0])==chosen:
    install(spares.pop_at(n) as Array)
    break
  apply_gear()
 select_slot(chosen)
 save_progress()

func item_value(item:Array) -> float:
 var idx:=int(item[0])
 var rank:=int(item[1])
 if rank<0:
  return 0.0
 var gain:float=(int(item[2])-1)*float(STEP[idx])
 match idx:
  0: return gain+(4 if rank>=70 and rank<80 else maxi(1,floori(rank/20.0)))
  1: return gain+10+floori(rank/5.0)
  2: return gain+5+floori(rank/10.0)
  3: return gain+1+floori(rank/45.0)
  7,8: return gain+1+floori(rank/30.0)
  10,11: return gain+0.1+floori(rank/20.0)*0.1
  _: return gain+2+floori(rank/15.0)

func apply_gear() -> void:
 var totals:Array[float]=[0.0,0.0,0.0,0.0]
 for i:int in SLOTS.size():
  if worn[i]:
   totals[int(STAT[i])]+=item_value(primary(i))
 var old_limit:int=health_limit
 health_limit=100+roundi(totals[1])
 health=clampi(health,1,health_limit)
 if health==old_limit and old_limit<health_limit:
  health=health_limit
 hero.move_speed_multiplier=minf(2.5,1.0+totals[2]*0.01)
 extra_regen=totals[3]
 fan.strike_power=fan.BASE_DAMAGE+mini(10,floori((weapon_level-1)/2.0))+roundi(totals[0])

# Each integer rank has one fewer ticket than the preceding rank.
const RANK_TICKETS:=2556
var loot_rng:=RandomNumberGenerator.new()
func rank_from_ticket(ticket:int) -> int:
 for rank:int in DROP_CAP+1:
  var weight:int=DROP_CAP+1-rank
  if ticket<weight:
   return rank
  ticket-=weight
 return DROP_CAP

func drop_rank() -> int:
 return rank_from_ticket(loot_rng.randi_range(0,RANK_TICKETS-1))

func collect_item(idx:int,rank:int) -> void:
 var incoming:=clampi(rank,0,DROP_CAP)
 var caption:String="%s   ·   %d%%"%[GEAR_NAMES[idx],incoming]
 if ranks[idx]<0:
  install([idx,incoming,1,0,0])
  notice.text=caption+"   ·   New   Lv. 1"
 elif incoming>best_rank(idx):
  spares.append([idx,incoming,1,0,0])
  notice.text=caption+"   ·   Lv. 1   ·   Compare in Gear"
 else:
  shards+=2
  notice.text=caption+"   ·   +2 Shards"
 notice_left=3.0

func grant_scroll(family:int) -> void:
 scrolls[family]+=1
 notice.text="+1 %s Scroll   ·   %d held"%[FAMILIES[family],scrolls[family]]
 notice_left=2.5

func style_box(color:String,border:String) -> StyleBoxFlat:
 var panel:=StyleBoxFlat.new()
 panel.bg_color=Color(color)
 panel.border_color=Color(border)
 panel.set_border_width_all(2)
 panel.set_corner_radius_all(14)
 return panel

func configure_button(button:Button,where:Vector2,dimensions:Vector2,caption:String) -> void:
 button.position=where
 button.size=dimensions
 button.text=caption
 button.focus_mode=Control.FOCUS_NONE
 button.add_theme_font_size_override("font_size",21)
 button.add_theme_stylebox_override("normal",style_box("#152e48","#5595ad"))
 button.add_theme_stylebox_override("hover",style_box("#204460","#80f5eb"))
 button.add_theme_stylebox_override("pressed",style_box("#146357","#72e6b1"))
 button.add_theme_stylebox_override("disabled",style_box("#142136","#344154"))
 button.add_theme_color_override("font_disabled_color",Color("#a4b8cc"))

func setup_inventory() -> void:
 add_child(notice)
 notice.position=Vector2(0,998)
 notice.size=Vector2(720,44)
 notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 notice.add_theme_font_size_override("font_size",23)
 notice.add_theme_constant_override("outline_size",8)
 notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(gear_open)
 configure_button(gear_open,Vector2(525,1145),Vector2(165,78),"Gear")
 gear_open.pressed.connect(toggle_bag)
 add_child(bag)
 bag.position=Vector2(58,150)
 bag.size=Vector2(604,980)
 bag.add_theme_stylebox_override("panel",style_box("#091727fa","#67d2dc"))
 bag.visible=false
 bag.process_mode=Node.PROCESS_MODE_ALWAYS
 bag.gui_input.connect(bag_keys)
 bag.focus_mode=Control.FOCUS_ALL
 add_child_for_bag()
 setup_reset()
func gear_button(btn:Button,x:int,y:int,w:int,h:int,caption:String) -> void:
 bag.add_child(btn)
 configure_button(btn,Vector2(x,y),Vector2(w,h),caption)
 btn.add_theme_font_size_override("font_size",19)

func gear_label(label:Label,y:int,h:int,color:String) -> void:
 bag.add_child(label)
 label.position=Vector2(20,y)
 label.size=Vector2(564,h)
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 label.add_theme_font_size_override("font_size",19)
 label.add_theme_color_override("font_color",Color(color))
 label.mouse_filter=Control.MOUSE_FILTER_IGNORE

func add_child_for_bag() -> void:
 gear_label(bag_info,12,94,"#b3f3ef")
 bag_info.size.x=490
 var close:=Button.new()
 gear_button(close,516,20,66,64,"Close")
 close.pressed.connect(toggle_bag)
 for idx:int in SLOTS.size():
  var btn:=Button.new()
  gear_button(btn,18+143*(idx%4),115+83*floori(idx/4.0),138,77,"")
  btn.add_theme_font_size_override("font_size",17)
  btn.pressed.connect(select_slot.bind(idx))
  rows.append(btn)
 gear_button(prev_btn,20,384,66,74,"<")
 gear_button(next_btn,518,384,66,74,">")
 prev_btn.pressed.connect(cycle_copy.bind(-1))
 next_btn.pressed.connect(cycle_copy.bind(1))
 gear_label(detail,369,100,"#ffdb94")
 detail.position.x=88
 detail.size.x=428
 gear_label(compare,473,77,"#cbecff")
 compare.add_theme_stylebox_override("normal",style_box("#102338","#365066"))
 gear_button(equip_btn,20,564,564,64,"")
 equip_btn.pressed.connect(use_copy)
 gear_button(level_btn,20,638,564,84,"")
 level_btn.add_theme_color_override("font_color",Color("#ffdc92"))
 level_btn.pressed.connect(level_current)
 gear_button(salvage_btn,20,732,564,70,"")
 salvage_btn.add_theme_color_override("font_color",Color("#ffb8a2"))
 salvage_btn.pressed.connect(dismantle)
 gear_label(help_text,810,86,"#aac7db")

func level_current() -> void:
 level_item(chosen)

func select_slot(i:int) -> void:
 chosen=i
 spare_index=-1
 pending=false
 refresh_inventory()

func copy_indices() -> Array[int]:
 var choices:Array[int]=[-1]
 for n:int in spares.size():
  if int(spares[n][0])==chosen:
   choices.append(n)
 return choices

func cycle_copy(direction:int) -> void:
 var choices:=copy_indices()
 spare_index=choices[posmod(choices.find(spare_index)+direction,choices.size())]
 pending=false
 refresh_inventory()

func use_copy() -> void:
 if not can_edit():
  return
 if pending:
  pending=false
  refresh_inventory()
  return
 if spare_index>=0:
  var old:=primary(chosen)
  install(spares[spare_index])
  spares[spare_index]=old
  worn[chosen]=false
  spare_index=-1
 equip_item(chosen)

func bag_keys(event:InputEvent) -> void:
 if event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE,KEY_I] and not event.echo:
  toggle_bag()
func toggle_bag() -> void:
 if dead:
  return
 if hero.airborne and not bag.visible:
  return
 reset_panel.visible=false
 pending=false
 bag.visible=not bag.visible
 arrow.visible=false
 distance_tag.visible=false
 if bag.visible:
  bag.grab_focus()
 gear_open.visible=not bag.visible
 hero.finger=-1
 hero.stick=Vector2.ZERO
 hero.hud.queue_redraw()
 get_tree().paused=bag.visible
 refresh_inventory()
func refresh_inventory() -> void:
 bag_info.text="GEAR    ·    %d Shards\nScrolls    Jewel %d    Armor %d    Weapon %d\n%d DMG    %d HP    %d%% Speed    %.1f HP/s"%[shards,scrolls[0],scrolls[1],scrolls[2],fan.strike_power,health_limit,roundi(hero.move_speed_multiplier*100),BASE_REGEN+extra_regen]
 var counts:Array[int]=[]
 for i:int in SLOTS.size():
  counts.append(0)
 for stored:Array in spares:
  counts[int(stored[0])]+=1
 for i:int in SLOTS.size():
  var tag:String="Empty" if ranks[i]<0 else "%d%% L%d"%[ranks[i],gear_levels[i]]
  if counts[i]>0:
   tag+=" +%d"%counts[i]
  rows[i].text=SLOTS[i]+"\n"+tag
  rows[i].add_theme_color_override("font_color",Color("#75f1b6" if worn[i] else ("#95a9bf" if ranks[i]<0 else "#fff1d6")))
  rows[i].add_theme_stylebox_override("normal",style_box("#24405c" if i==chosen else "#102338","#ffd082" if i==chosen else "#365066"))
 var choices:=copy_indices()
 prev_btn.disabled=choices.size()==1
 next_btn.disabled=prev_btn.disabled
 var item:=viewed()
 var found:=int(item[1])>=0
 var family:int=FAMILY[chosen]
 var kind:String=FAMILIES[family]
 var stat:String=STATS[int(STAT[chosen])]
 var lv:=int(item[2])
 var active:=worn[chosen] and spare_index<0
 equip_btn.disabled=not found
 salvage_btn.disabled=not found
 level_btn.disabled=true
 help_text.text="Gear drops every 3 kills. The next kill drops a scroll.\nDismantle to recover all level-up costs + 2 Shards.\nMonster Power Rank reaches 70%. Levels never change it."
 if not found:
  detail.text=GEAR_NAMES[chosen]+"\n"+stat+"   ·   "+kind+" Scroll"
  compare.text="Defeat enemies and collect the glowing drops."
  equip_btn.text="No item"
  level_btn.text="Level up"
  salvage_btn.text="Dismantle"
  return
 detail.text="%s    ·    %d / %d\nPower Rank %d%%    ·    Level %d\n%s"%[GEAR_NAMES[chosen],choices.find(spare_index)+1,choices.size(),item[1],lv,"Equipped" if active else "In bag"]
 var current:float=item_value(primary(chosen)) if worn[chosen] else 0.0
 compare.text="%s    ·    Equipped +%s     /     This copy +%s\n%s Scrolls held    %d"%[stat,str(snappedf(current,0.1)),str(snappedf(item_value(item),0.1)),kind,scrolls[family]]
 equip_btn.text="Cancel dismantle" if pending else ("Unequip" if active else "Equip this copy")
 if lv>=TRIAL_LEVEL_CAP:
  level_btn.text="Level 3   ·   Sanctuary limit reached"
 else:
  var price:int=LEVEL_COSTS[lv-1]
  var qty:int=SCROLL_COSTS[lv-1]
  level_btn.disabled=pending or shards<price or scrolls[family]<qty
  level_btn.text="Level %d to %d   ·   +%s %s\n%d Shards   +   %d %s Scroll%s"%[lv,lv+1,str(STEP[chosen]),stat,price,qty,kind,"s" if qty>1 else ""]
 salvage_btn.text=("Confirm dismantle" if pending else "Dismantle")+"   ·   +%d Shards   +%d %s Scrolls"%[2+int(item[3]),item[4],kind]
 if pending:
  help_text.text="This copy will be destroyed.\nAll level-up costs are refunded, plus 2 Shards.\nOther copies keep their own levels."

func equip_item(idx:int) -> void:
 if not dead and ranks[idx]>=0:
  worn[idx]=not worn[idx]
  if watch_active and worn[idx]:
   watch_gear=true
  apply_gear()
  refresh_inventory()
  save_progress()
var arrow:=Polygon2D.new()
var distance_tag:=Label.new()
var tracked:Node3D
var target_height:=0.0
func setup_guide() -> void:
 arrow.polygon=PackedVector2Array([Vector2(0,12),Vector2(-12,-9),Vector2(0,-4),Vector2(12,-9)])
 arrow.color=Color("#fff2a6")
 var outline:=Line2D.new()
 outline.points=arrow.polygon
 outline.closed=true
 outline.width=3
 outline.default_color=Color("#59431d")
 arrow.add_child(outline)
 arrow.z_index=2
 add_child(arrow)
 distance_tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
 distance_tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 distance_tag.size=Vector2(108,32)
 distance_tag.add_theme_font_size_override("font_size",19)
 distance_tag.add_theme_constant_override("outline_size",6)
 distance_tag.z_index=2
 add_child(distance_tag)
 guide_tick()

func target_for_quest() -> Node3D:
 target_height=0.7
 var nearest:Node3D=null
 var best:=INF
 if count<3:
  for star:Node3D in stars:
   if star.visible:
    var dist:float=star.position.distance_squared_to(hero.position)
    if dist<best:
     nearest=star
     best=dist
  if not claimed and (course_stage>0 or (hero.position.x>9 and hero.position.z< -2) or nearest==null or hero.position.distance_squared_to(Vector3(13,0,-4))<best):
   return chest
  return nearest
 if watch_paid:
  return null if ridge_found else relic
 if not watch_active or (watch_elite and watch_gear and watch_kills>=6):
  target_height=1.85
  return portal
 if not watch_gear and ranks.max()<0:
  for item:Node3D in drops:
   if item.has_meta("gear") and item.position.distance_squared_to(hero.position)<best:
    best=item.position.distance_squared_to(hero.position)
    nearest=item
  if nearest!=null:
   return nearest
 target_height=1.95
 if not watch_gear and ranks.max()>=0:
  return null
 if watch_gear and watch_kills==6 and not watch_elite:
  return pack[8] if pack[8].hp>0 else null
 if watch_kills<6 or (not watch_gear and ranks.max()<0):
  target_height=1.56
  for enemy:Sentinel in pack:
   if enemy.hp<=0 or enemy.elite:
    continue
   var score:float=enemy.position.distance_squared_to(hero.position)
   if enemy==tracked:
    score*=0.72
   if score<best:
    best=score
    nearest=enemy
 return nearest

func guide_tick() -> void:
 arrow.visible=false
 distance_tag.visible=false
 if bag.visible:
  return
 tracked=target_for_quest()
 if tracked==null:
  if watch_active and not watch_paid and not watch_gear and ranks.max()>=0:
   arrow.visible=true
   arrow.position=gear_open.position+Vector2(82,-19)
   arrow.rotation=0
  return
 var goal:Vector3=tracked.global_position
 var screen:Vector2=camera.unproject_position(goal+UP*target_height)
 var center:=Vector2(360,640)
 var delta_screen:=screen-center
 var edge:float=maxf(absf(delta_screen.x)/314.0,absf(delta_screen.y)/443.0)
 arrow.visible=true
 if edge<=1.0:
  arrow.position=screen-Vector2(0,16+3*sin(wind_time*3))
  arrow.rotation=0
 else:
  var dir:=delta_screen.normalized()
  arrow.position=center+delta_screen/edge
  arrow.rotation=dir.angle()-PI*0.5
  distance_tag.position=arrow.position-dir*45-Vector2(54,16)
  distance_tag.text="%d m"%ceili(hero.global_position.distance_to(goal))
  distance_tag.visible=true

var reset_panel:=Panel.new()
func setup_reset() -> void:
 var reset:=Button.new()
 bag.add_child(reset)
 configure_button(reset,Vector2(207,902),Vector2(190,64),"Reset")
 reset.pressed.connect(show_reset)
 bag.add_child(reset_panel)
 reset_panel.position=Vector2.ZERO
 reset_panel.size=bag.size
 reset_panel.add_theme_stylebox_override("panel",style_box("#0a192b","#f8b58a"))
 var warning:=Label.new()
 reset_panel.add_child(warning)
 warning.position=Vector2(16,130)
 warning.size=Vector2(572,185)
 warning.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 warning.add_theme_font_size_override("font_size",23)
 warning.text="Restart the tutorial?\n\nErase V130 quests, gear, Shards, levels,\nweapon XP and course records.\nEarlier versions keep their saves."
 var cancel:=Button.new()
 var confirm:=Button.new()
 reset_panel.add_child(cancel)
 reset_panel.add_child(confirm)
 configure_button(cancel,Vector2(62,349),Vector2(480,74),"Cancel")
 configure_button(confirm,Vector2(62,451),Vector2(480,74),"Erase V130 & restart")
 confirm.add_theme_color_override("font_color",Color("#ffac89"))
 cancel.pressed.connect(hide_reset)
 confirm.pressed.connect(reset_game)
 reset_panel.visible=false

func show_reset() -> void:
 pending=false
 refresh_inventory()
 reset_panel.visible=true
 bag.grab_focus()

func hide_reset() -> void:
 reset_panel.visible=false

func reset_game() -> void:
 if not bag.visible or not reset_panel.visible:
  return
 var fresh:=ConfigFile.new()
 fresh.set_value("tutorial","fresh",true)
 if fresh.save(SLOT)!=OK:
  reset_panel.visible=false
  bag_info.text="Save unavailable. Reset cancelled."
  return
 set_physics_process(false)
 set_process(false)
 get_tree().paused=false
 get_tree().reload_current_scene()

const LOOT_SECONDS:=60.0
const TRAPS:=[1,4]
var trap_clock:=0.0
var spikes:Array[Node3D]=[]
var warnings:Array[Node3D]=[]
func setup_traps() -> void:
 for idx:int in TRAPS:
  var p:Vector2=SkyRoute.ISLES[idx]
  var base:=Vector3(p.x,SkyRoute.RISE[idx],p.y)
  var rack:=Node3D.new()
  add_child(rack)
  rack.position=base
  spikes.append(rack)
  var warning:=Node3D.new()
  add_child(warning)
  warning.position=base
  warnings.append(warning)
  for row:int in [-1,0,1]:
   for col:int in range(-3,4):
    var pad:=Vector3(col*0.49,0.075,row*0.44)
    shape("disc",DARK,base+pad,Vector3(0.34,0.06,0.34),Vector3.ZERO,self)
    shape("disc","#ff652a",pad+UP*0.045,Vector3(0.30,0.04,0.30),Vector3.ZERO,warning)
    shape("cone","#ea3949",pad+UP*0.65,Vector3(0.31,1.30,0.31),Vector3.ZERO,rack)
  shape("box","#ff9126",UP*0.13,Vector3(3.36,0.04,1.26),Vector3.ZERO,warning)
 tick_traps(0.0)

func tick_traps(dt:float) -> void:
 trap_clock+=dt
 for i:int in TRAPS.size():
  var phase:=fmod(trap_clock+i*1.55,3.6)
  var rack:=spikes[i]
  warnings[i].visible=phase>=1.55 and phase<2.45
  var lift:=clampf(minf((phase-2.36)/0.09,(3.6-phase)/0.15),0,1)
  rack.visible=lift>0
  rack.scale.y=maxf(0.001,lift)
  var local:=hero.position-rack.position
  if lift>0.2 and absf(local.x)<1.68 and absf(local.z)<0.69 and local.y>=-0.1 and local.y<1.36*lift:
   defeat()
   death_title.text="Fallen on the Sky Trail"
   notice_left=2.2
   return

var dead:=false
var death_time:=0.0
var show_fan:=true
var veil:=ColorRect.new()
var death_title:=Label.new()
var revive:=Button.new()
var orb:=Control.new()

func setup_vitals() -> void:
 add_child(orb)
 orb.position=Vector2(95,1178)
 orb.mouse_filter=Control.MOUSE_FILTER_IGNORE
 orb.draw.connect(draw_vitals)
 add_child(veil)
 veil.size=Vector2(720,1280)
 veil.visible=false
 veil.add_child(death_title)
 death_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 death_title.position=Vector2(0,775)
 death_title.size=Vector2(720,60)
 death_title.add_theme_font_size_override("font_size",39)
 death_title.add_theme_color_override("font_color",Color("#ffe4bf"))
 death_title.add_theme_constant_override("outline_size",7)
 veil.add_child(revive)
 configure_button(revive,Vector2(198,860),Vector2(324,86),"Respawn")
 revive.add_theme_font_size_override("font_size",29)
 revive.pressed.connect(respawn)

func draw_vitals() -> void:
 var c:=Vector2.ZERO
 var ratio:=clampf(float(health)/health_limit,0,1)
 orb.draw_circle(c,81,Color("#101a2b"))
 orb.draw_arc(c,74,0,TAU,96,Color("#304059"),7,true)
 orb.draw_circle(c,67,Color("#cc9b54"))
 orb.draw_circle(c,63,Color("#350f21"))
 if ratio>=1:
  orb.draw_circle(c,61,Color("#be233c"))
 elif ratio>0:
  var surface:=acos(1.0-2.0*ratio)
  var points:=PackedVector2Array()
  for i:int in 65:
   points.append(Vector2.DOWN.rotated(lerpf(-surface,surface,i/64.0))*61)
  orb.draw_colored_polygon(points,Color("#be233c"))
  orb.draw_arc(c,59,PI/2-surface,PI/2+surface,64,Color("#f44b49"),3,true)
 orb.draw_arc(c,74,PI/2+0.06,PI/2+0.06+(PI-0.12)*float(weapon_xp)/fan_cost(),64,Color("#42caff"),7,true)
 orb.draw_arc(c,74,PI/2-0.06-(PI-0.12)*float(player_xp)/hero_cost(),PI/2-0.06,64,Color("#ffac45"),7,true)
 orb.draw_arc(c,57,3.74,4.48,24,Color(1,0.92,0.85,0.36),4,true)
 var font:=ThemeDB.fallback_font
 orb.draw_string(font,Vector2(-60,4),str(health),HORIZONTAL_ALIGNMENT_CENTER,120,31)
 orb.draw_string(font,Vector2(-60,27),"/ "+str(health_limit),HORIZONTAL_ALIGNMENT_CENTER,120,18)

func defeat() -> void:
 if dead:
  return
 dead=true
 for enemy:Sentinel in pack:
  enemy.cancel_attack()
 health=0
 death_time=0
 course_stage=0
 trail_clear=false
 hero.stick=Vector2.ZERO
 hero.finger=-1
 hero.hud.queue_redraw()
 hero.process_mode=Node.PROCESS_MODE_DISABLED
 show_fan=fan.visible
 fan.visible=false
 arrow.visible=false
 distance_tag.visible=false
 gear_open.visible=false
 veil.visible=true
 death_title.text="You have fallen"
 death_tick(0.0)
 save_progress()

func death_tick(dt:float) -> void:
 death_time+=dt
 var fall:=smoothstep(0.0,0.85,death_time)
 if not hero.falling:
  hero.body.rotation.z=1.44*fall
  hero.body.position.y=0.21*fall
  hero.body.scale.y=1.0-0.25*sin(fall*PI)
 veil.color=Color(0.09,0.025,0.09,0.64*smoothstep(0.0,1.3,death_time))
 death_title.modulate.a=smoothstep(0.5,1.25,death_time)
 revive.visible=death_time>=1.0
 revive.disabled=death_time<2.0
 revive.text="Respawn" if not revive.disabled else "Respawn in 1"

func tick_loot(dt:float) -> void:
 for j:int in range(drops.size()-1,-1,-1):
  var gem:=drops[j]
  var remaining:=float(gem.get_meta("ttl"))-dt
  if remaining<=0:
   gem.queue_free()
   drops.remove_at(j)
   continue
  gem.set_meta("ttl",remaining)
  if remaining<3.0:
   gem.scale=Vector3.ONE*(0.78+0.22*sin(remaining*13))
  if gem.has_meta("upgrade_marker"):
   var marker:=gem.get_meta("upgrade_marker") as Node3D
   marker.visible=int(gem.get_meta("rank"))>best_rank(int(gem.get_meta("gear")))
  gem.rotation.y+=dt*2
  if not dead and gem.position.distance_to(hero.position)<1.65:
   gem.position=gem.position.move_toward(hero.position,dt*10)
   if gem.position.distance_to(hero.position)<0.32:
    shards+=1
    if gem.has_meta("page"):
     grant_scroll(int(gem.get_meta("page")))
    if gem.has_meta("gear"):
     collect_item(int(gem.get_meta("gear")),int(gem.get_meta("rank")))
    gem.queue_free()
    drops.remove_at(j)
    save_progress()
