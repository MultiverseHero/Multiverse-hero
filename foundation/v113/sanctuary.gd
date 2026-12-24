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
 for j:int in 12:
  petals.append(shape("orb","#ff6744" if j%2 else "#c73142",Vector3.ZERO,Vector3(0.22,0.043,0.13),Vector3.ZERO,self))
 add_child(pilgrim)
 pilgrim.add_child(hero)
 hero.fell.connect(defeat)
 setup_stars()
 setup_pack()
 add_child(fan)
 fan.defeated.connect(reward)
 fan.struck.connect(leech_hit)
 fan.struck.connect(release_spark)
 setup_spark()
 add_child(claws)
 claws.defeated.connect(reward)
 claws.struck.connect(release_spark)
 setup_cache()
 init_gear()
 setup_progress()
 setup_traps()
 setup_inventory()
 fan.book.ui.reparent(self,false)
 fan.book.ui.hide()
 apply_gear()
 setup_checks()
 setup_guide()
 setup_vitals()
 setup_training()
 camera.frame(hero.position)
 if resume_dead:
  defeat()
 elif not bonded:
  begin_bond()
 if OS.has_feature("web"):
  transfer_callback=JavaScriptBridge.create_callback(pause_transfer)
  JavaScriptBridge.get_interface("window").mvhPause=transfer_callback
  RenderingServer.frame_post_draw.connect(web_frame_ready,CONNECT_ONE_SHOT)
 print("SANCTUARY_READY")
func web_frame_ready() -> void:
 JavaScriptBridge.eval("window.mvhFrameReady && window.mvhFrameReady()",true)
var transfer_callback:JavaScriptObject
var paused_before:=false
func pause_transfer(args:Array) -> void:
 if bool(args[0]):
  paused_before=get_tree().paused
  get_tree().paused=true
 else:
  get_tree().paused=paused_before
var wind_time:=0.0
var follow_y:=0.0
func _process(dt:float) -> void:
 mob_tags.queue_redraw()
 training_ui(dt)
 if training:
  camera.frame(hero.global_position)
  orb.queue_redraw()
  if fan.book.ui.visible:fan.book.update_controls(self,dt)
  return
 if opening:
  opening_frame(dt)
  return
 update_combat_nav(dt)
 if fan.book.ui.visible:fan.book.update_controls(self,dt)
 orb.queue_redraw()
 if dead:
  death_tick(dt)
  tick_loot(dt)
  return
 wind_time+=dt
 update_stars()
 sync_goal()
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


const CLEAR_RADIUS:=2.1
# Keep the tutorial guard and crown at their persistent quest indices.
const ENCOUNTERS:=[
 # West grove: two guards before the shrine caster.
 [-10.7,2.9,2,false],[-13.4,0.2,2,false],[-16.1,3.6,3,true],
 # All three tutorial enemies share the same level.
 [2.5,-4.1,1,false],[5.6,-3.4,1,false],[5.0,0.3,1,false],
 # Approach, flank and crown. Keep the parkour takeoff clear.
 [18.2,2.2,3,false],[21.2,4.8,4,true],[24.0,1.2,5,false],
 # Both southern trails have the same progression before they converge.
 [-4.4,40.3,5,false],[-7.5,43.0,6,true],[-5.5,46.8,6,false],
 [4.0,40.7,5,false],[7.7,43.6,6,false],[5.0,47.4,6,true],
 [-3.1,51.5,7,false],[3.1,52.3,7,false],[0.0,55.1,8,true]]
var fan:=preload("res://spectral_fan.gd").new()
func _input(event:InputEvent) -> void:
 if dead or opening:
  return
 if objective.visible and ((event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed)):
  var at:Vector2=event.position
  if objective.get_global_rect().has_point(at):
   if hero.finger==(-2 if event is InputEventMouseButton else event.index):
    hero.finger=-1
    hero.stick=Vector2.ZERO
    hero.hud.queue_redraw()
   get_viewport().set_input_as_handled()
   toggle_quest()
   return
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_I:
  get_viewport().set_input_as_handled()
  toggle_bag()

const SPOTS:=[Vector3(-18,0,1),Vector3(0,4,39)]
var stars:Array[Node3D]=[]
var trail_clear:=false
var count:=0
var objective:=Label.new()
var quest_open:=false
var last_stage:=-1
var quest_reward:=Label.new()
func reward_text() -> String:
 match goal():
  Goal.EQUIP:return "Resume your quest"
  Goal.BOND:return "Practice only" if practicing else "Unlock Eastbound"
  Goal.CACHE:return "Sun Band"
  Goal.CROWN:return "Break the seal"
  Goal.WEST:return "Sky crystal"
  Goal.TRAIL:return "Sky crystal + 20 XP"
  Goal.SOUTH:return "Sky crystal"
  Goal.WATCH:return "%d XP at the gate"%WATCH_PRIZE
  Goal.RIDGE:return "20 XP"
 return ""
func toggle_quest() -> void:
 quest_open=not quest_open
 sync_goal()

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
 objective.position=Vector2(16,38)
 objective.add_child(quest_reward)
 quest_reward.mouse_filter=Control.MOUSE_FILTER_IGNORE
 quest_reward.add_theme_font_size_override("font_size",19)
 quest_reward.add_theme_color_override("font_color",Color("#8dfff0"))
 quest_reward.add_theme_constant_override("outline_size",3)
 quest_reward.hide()
 objective.mouse_filter=Control.MOUSE_FILTER_IGNORE
 objective.add_theme_font_size_override("font_size",23)
 objective.add_theme_color_override("font_color",Color("#fff6dc"))
 objective.add_theme_constant_override("outline_size",3)
 objective.add_theme_color_override("font_outline_color",Color("#100e1de0"))
 var frame:=StyleBoxFlat.new()
 frame.bg_color=Color("#171329a6")
 frame.border_color=Color("#edca88cd")
 frame.set_border_width_all(2)
 frame.set_corner_radius_all(12)
 frame.content_margin_left=36
 frame.content_margin_right=15
 frame.content_margin_top=10
 frame.content_margin_bottom=10
 objective.add_theme_stylebox_override("normal",frame)
 objective.draw.connect(draw_quest_gem)
 objective.hide()

func draw_quest_gem() -> void:
 var p:=Vector2(19,objective.size.y*0.5)
 var gem:=PackedVector2Array([p+Vector2.UP*10,p+Vector2.RIGHT*7,p+Vector2.DOWN*10,p+Vector2.LEFT*7])
 objective.draw_colored_polygon(gem,Color("#75ebdd"))
 objective.draw_colored_polygon(PackedVector2Array([p,gem[1],gem[2],gem[3]]),Color("#269d9b"))
 gem.append(gem[0])
 objective.draw_polyline(gem,Color("#ffe0a2"),1.6,true)

func crystal_hint() -> void:
 portal.visible=count==3

enum Goal { EQUIP, BOND, CACHE, CROWN, WEST, TRAIL, SOUTH, WATCH, RIDGE, FINISHED }
func goal() -> Goal:
 if not armed():
  return Goal.EQUIP
 if first_hunt or practicing:
  return Goal.BOND
 if east_stage==1:
  return Goal.CACHE
 if east_stage==2:
  return Goal.CROWN
 if not (crystal_mask&1):
  return Goal.WEST
 if not claimed:
  return Goal.TRAIL
 if not (crystal_mask&2):
  return Goal.SOUTH
 if not watch_paid:
  return Goal.WATCH
 return Goal.FINISHED if ridge_found else Goal.RIDGE
func sync_goal() -> void:
 var current:=goal()
 portal.visible=current==Goal.WATCH or current==Goal.FINISHED
 chest.visible=current==Goal.TRAIL
 relic.visible=current==Goal.RIDGE
 cache.visible=current==Goal.CACHE
 match current:
  Goal.EQUIP: objective.text="Equip a weapon"
  Goal.BOND: lesson_hint()
  Goal.CACHE: objective.text="Open the bridge cache"
  Goal.CROWN: objective.text="Defeat the\nCrown Sentinel" if pack[8].hp>0 else "Leave the arena to\nsummon the Sentinel"
  Goal.WEST: objective.text="Visit the west shrine"
  Goal.TRAIL: objective.text="Reach the island chest"
  Goal.SOUTH: objective.text="Visit the south shrine"
  Goal.WATCH:
   objective.text="Reach the north gate"
   update_watch(false)
  Goal.RIDGE: objective.text="Find the shrine past\nthe south garden"
  Goal.FINISHED: objective.text=""
 if current!=last_stage:
  last_stage=current
  quest_open=false
 quest_reward.visible=quest_open
 var frame:=objective.get_theme_stylebox("normal") as StyleBoxFlat
 var bottom:=42 if quest_open else 10
 if frame.content_margin_bottom!=bottom:frame.content_margin_bottom=bottom
 if quest_open:
  quest_reward.text="Reward  ·  "+reward_text()
  quest_reward.reset_size()
 var target:=objective.get_minimum_size()
 if quest_open:
  target.x=maxf(target.x,quest_reward.size.x+51)
  quest_reward.position=Vector2(36,target.y-36)
 if objective.size!=target:objective.size=target
func update_stars() -> void:
 for i:int in stars.size():
  var star:=stars[i]
  if not star.visible:
   continue
  var spot:Vector3=SPOTS[i]
  star.position.y=spot.y+0.89+0.15*sin(wind_time*2.5+i)
  star.rotation.y=wind_time*1.55
  if goal()==(Goal.WEST if i==0 else Goal.SOUTH) and not hero.airborne and hero.position.distance_to(spot)<1.18:
   star.visible=false
   count+=1
   crystal_mask|=1<<i
   save_progress()
   crystal_hint()
 if goal()==Goal.WATCH:
  portal.scale=Vector3.ONE*(1.0+0.06*sin(wind_time*3.0))
  update_watch(not hero.airborne and hero.position.distance_to(Vector3(0,GATE_Y,-11.2))<1.42)

const WATCH_PRIZE:=30
var crystal_mask:=0
var watch_active:=false
var watch_paid:=false
var watch_elite:=false
var watch_gear:=false
var watch_kills:=0

func update_watch(at_gate:bool) -> void:
 if watch_paid:
  objective.text="" if ridge_found else "Find the shrine past\nthe south garden"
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
  objective.text="Return to the north gate"
  if at_gate:
   watch_paid=true
   award_xp(WATCH_PRIZE)
   notice.text="Gatewatch   +30 XP"
   notice_left=4.0
   save_progress()
  return
 if not watch_gear:
  objective.text="Equip gear" if ranks.max()>=0 else "Hunt foes for gear"
 elif watch_kills<6:
  objective.text="Defeat foes   %d/6"%watch_kills
 else:
  objective.text="Defeat the east elite"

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
var hits:=0
var avoided:=0
var mob_tags:=Control.new()
func draw_mob_tags() -> void:
 if training or dead or opening or bag.visible or fan.book.ui.visible or mastery_panel.is_visible_in_tree():return
 var taken:Array[Rect2]=[]
 var font:=ThemeDB.fallback_font
 for mob:Sentinel in pack:
  if mob.hp<=0:continue
  var distance:=hero.position.distance_to(mob.position)
  if distance>=11.0:continue
  var anchor:=camera.unproject_position(mob.global_position+UP*(2.7 if mob.elite else 2.08))
  var text:="Lv.%d"%mob.zone_level
  var width:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
  var rect:=Rect2((anchor-Vector2(width*0.5+5,23)).round(),Vector2(width+10,24))
  if not get_viewport().get_visible_rect().encloses(rect):continue
  var overlap:=false
  for other:Rect2 in taken:
   if rect.intersects(other):
    overlap=true
    break
  if overlap:continue
  taken.append(rect)
  var ink:=Color("#ffda8e" if mob.elite else "#fff9df")
  ink.a=0.93*(1.0-smoothstep(7.0,11.0,distance))
  var baseline:=rect.position+Vector2(5,18)
  mob_tags.draw_string_outline(font,baseline,text,HORIZONTAL_ALIGNMENT_LEFT,-1,18,5,Color(0.07,0.08,0.15,ink.a*0.9))
  mob_tags.draw_string(font,baseline,text,HORIZONTAL_ALIGNMENT_LEFT,-1,18,ink)

func setup_pack() -> void:
 add_child(mob_tags)
 mob_tags.mouse_filter=Control.MOUSE_FILTER_IGNORE
 mob_tags.draw.connect(draw_mob_tags)
 for i:int in ENCOUNTERS.size():
  var spec:Array=ENCOUNTERS[i]
  var guard:=Sentinel.new()
  guard.position=Vector3(spec[0],4 if spec[1]>37 else 0,spec[1])
  guard.opening=int(spec[2])<=3
  guard.configure_zone(spec[2],i==8)
  guard.caster=spec[3]
  if guard.elite:
   guard.elite_down.connect(elite_reward)
  guard.resolved.connect(record_strike.bind(guard.elite,guard.attack_damage))
  add_child(guard)
  pack.append(guard)

func respawn() -> void:
 if not dead or death_time<2.0:
  return
 dead=false
 veil.visible=false
 gear_open.visible=true
 update_nav()
 hero.process_mode=Node.PROCESS_MODE_INHERIT
 fan.visible=armed() and not claws_on()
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
 if not bonded:
  begin_bond()
var elite_loot:=false
var elite_notice:=0.0
func elite_reward() -> void:
 if goal()==Goal.CROWN:
  east_stage=3
  crystal_hint()
  notice.text="Seal broken   ·   Eastbound complete"
  notice_left=5.0
 elite_notice=2.5
 elite_loot=true
 if goal()==Goal.WATCH and watch_active and watch_gear and watch_kills==6 and not watch_paid:
  watch_elite=true
 save_progress()
const DAMAGE_REDUCTION_CAP:=30.0
const RECOVERY_DELAY:=4.0
func incoming_damage(raw:float,fan_guard:float) -> int:
 var after_armor:=raw*90.0/(90.0+armor)
 return maxi(1,roundi(after_armor*(1.0-damage_reduction*0.01)*(1.0-fan_guard)))

func record_strike(hit:bool,elite:bool=false,damage:int=0) -> void:
 if hit:
  hits+=1
  if grace<=0:
   var linked:=armed() and not claws_on()
   if dodge>0 and fan.combat_rng.randf()<dodge:
    if linked and fan.book.ranks[17]>0 and heal_wait<=0:
     health=mini(health_limit,health+roundi(20*fan.book.bonus(17)))
     heal_wait=5
    avoided+=1
    return
   var reduction:=fan.guard_hit(hero.position,pack) if linked else 0.0
   health-=incoming_damage(float(damage) if damage>0 else (24.0 if elite else 12.0),reduction)
   regen_wait=RECOVERY_DELAY
   refresh_regen_rate()
   grace=0.45
   if health<=0:
    defeat()
 else:
  avoided+=1

var entry_time:=3.0
func _physics_process(dt:float) -> void:
 if training:
  training_tick(dt)
  return
 if opening:
  ritual_walk()
  return
 if dead:
  return
 leech_clock+=dt
 heal_wait-=dt
 if entry_time>0:
  entry_time=maxf(0,entry_time-dt)
  if hero.ground_velocity.length_squared()>0.01 or hero.airborne:
   entry_time=0
 if armed():
  var attacking:=entry_time<=0 and not hero.airborne and (absf(hero.position.z)<7.0 or hero.position.z>=35)
  if claws_on():
   claws.tick(dt,hero.position,pack,attacking)
  else:
   fan.tick(dt,hero.position,pack,attacking)
 route_tick()
 update_spark(dt)
 update_progress(dt)
 for guard:Sentinel in pack:
  if dead:
   return
  if guard.hp>0 and guard.mode in [Sentinel.Mode.REST,Sentinel.Mode.ROAM] and guard.home.distance_squared_to(hero.position)>256.0:continue
  if fan.paused_foe(guard,dt):
   continue
  guard.step(dt*(0.5 if float(guard.get_meta('slow',0.0))>0 else 1.0),hero.position,entry_time<=0 and not hero.airborne and ((hero.position.z<6.5 and hero.position.z> -6.5) or hero.position.z>=35))

var regen_wait:=0.0
var regen_fraction:=0.0
const BASE_REGEN:=2.0
func regen_rate() -> float:
 return (BASE_REGEN+extra_regen)*(3.0 if regen_wait<=0.0 else 1.0)
func refresh_regen_rate() -> void:
 if stats_panel.visible and stat_values.size()>17:
  stat_values[17].text=stat_number(regen_rate())
func recover_health(dt:float) -> void:
 if dead or health<=0:
  return
 var normal:=minf(dt,regen_wait)
 regen_wait=maxf(0.0,regen_wait-dt)
 if normal>0.0 and regen_wait==0.0:refresh_regen_rate()
 if health>=health_limit:
  regen_fraction=0.0
  return
 regen_fraction+=(normal+3.0*(dt-normal))*(BASE_REGEN+extra_regen)
 var gain:=floori(regen_fraction+0.000001)
 regen_fraction=maxf(0,regen_fraction-gain)
 health=mini(health_limit,health+gain)

var health:=100
var grace:=0.0
const STARTING_HP:=100
const HP_GROWTH:=1.015
func base_health(level:int) -> float:
 return STARTING_HP*pow(HP_GROWTH,maxi(0,level-1))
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
const SLOT:="user://sanctuary_131.cfg"
# Keep an immediate browser copy even while inventory pauses scene processing.
func read_web_slot(cfg:ConfigFile) -> bool:
 if not OS.has_feature("web"):
  return false
 var encoded:Variant=JavaScriptBridge.eval("try {localStorage.getItem('mvh.sanctuary.131') || ''} catch(e) {''}",true)
 if encoded is String and not str(encoded).is_empty():
  return cfg.parse(Marshalls.base64_to_utf8(str(encoded)))==OK
 return false

func write_slot(cfg:ConfigFile) -> bool:
 if not OS.has_feature("web"):
  return cfg.save(SLOT)==OK
 var encoded:=Marshalls.utf8_to_base64(cfg.encode_to_text())
 var result:Variant=JavaScriptBridge.eval("try {window.mvhWrite ? window.mvhWrite('"+encoded+"') : (localStorage.setItem('mvh.sanctuary.131','"+encoded+"'),true)} catch(e) {false}",true)
 if result==true:
  cfg.save(SLOT)
  return true
 notice.text="Save failed. Check storage or reload."
 notice_left=8.0
 return false

func setup_progress() -> void:
 var cfg:=ConfigFile.new()
 if read_web_slot(cfg) or cfg.load(SLOT)==OK or cfg.load("user://sanctuary_130.cfg")==OK or cfg.load("user://sanctuary_129.cfg")==OK or cfg.load("user://sanctuary_128.cfg")==OK or cfg.load("user://sanctuary_127_6.cfg")==OK or cfg.load("user://sanctuary_127_5.cfg")==OK or cfg.load("user://sanctuary_127_4.cfg")==OK or cfg.load("user://sanctuary_127_3.cfg")==OK or cfg.load("user://sanctuary_127_2.cfg")==OK or cfg.load("user://sanctuary_127.cfg")==OK or cfg.load("user://sanctuary_126.cfg")==OK or cfg.load("user://sanctuary_125.cfg")==OK or cfg.load("user://sanctuary_124.cfg")==OK or cfg.load("user://sanctuary_123.cfg")==OK or cfg.load("user://sanctuary_122.cfg")==OK or cfg.load("user://sanctuary_121.cfg")==OK or cfg.load("user://sanctuary_118.cfg")==OK or cfg.load("user://sanctuary_116.cfg")==OK or cfg.load("user://sanctuary_115.cfg")==OK:
  saved_ranks=clampi(int(cfg.get_value("salvage","ranks",0)),0,32767)
  saved_types=clampi(int(cfg.get_value("salvage","types",7)),0,7)
  saved_cutoff=clampi(int(cfg.get_value("salvage","cutoff",30)),0,100)
  saved_any=bool(cfg.get_value("salvage","any",false))
  saved_level_one=bool(cfg.get_value("salvage","level_one",true))
  var classic:=not cfg.has_section_key("bag","epic_step")
  for idx:int in SLOTS.size():
   if idx in [0,10]:
    var kind:=int(cfg.get_value("type",str(idx),idx))
    types[idx]=kind if kind in [0,10] else idx
   styles[idx]=clampi(int(cfg.get_value("style",str(idx),0)),0,2 if idx==3 else 1)
   ranks[idx]=clampi(int(cfg.get_value("gear",str(idx),-1)),-1,100)
   serials[idx]=int(cfg.get_value("serial",str(idx),0))
   tiers[idx]=clampi(int(cfg.get_value("tier",str(idx),1)),1,MAX_TIER)
   if classic and tiers[idx]==5:tiers[idx]=6
   gear_levels[idx]=clampi(int(cfg.get_value("item_levels",str(idx),1)),required_level(tiers[idx]-1),saved_limit(cfg,tiers[idx],"w"+str(idx))) if ranks[idx]>=0 else 1
   worn[idx]=ranks[idx]>=0 and bool(cfg.get_value("worn",str(idx),false))
   # Legacy saves without a ledger paid the original shard-only costs.
   var old_price:int=[0,10,35][mini(2,gear_levels[idx]-1)]
   paid_shards[idx]=clampi(int(cfg.get_value("spent",str(idx),old_price)),0,100000000)
   paid_scrolls[idx]=clampi(int(cfg.get_value("pages",str(idx),0)),0,100000000)
  player_level=int(cfg.get_value("hero","level",1))
  east_stage=clampi(int(cfg.get_value("east_route","stage",0)),0,3)
  claws.level=maxi(1,int(cfg.get_value("claws","level",1)))
  claws.xp=maxi(0,int(cfg.get_value("claws","xp",0)))
  claws.dance_known=claws.level>1 and bool(cfg.get_value("claws","dance",false))
  weapon_level=int(cfg.get_value("fan","level",1))
  player_xp=int(cfg.get_value("hero","xp",0))
  fan.change_stance(bool(cfg.get_value("fan","melee",false)))
  fan.cascade_known=weapon_level>=2 and bool(cfg.get_value("fan","signature",cfg.get_value("fan","cascade",false)))
  fan.book.load_data(cfg,weapon_level,fan.cascade_known)
  fan.cascade_known=fan.book.ranks[3]>0
  weapon_xp=int(cfg.get_value("fan","xp",0))
  for family:int in 3:
   scrolls[family]=maxi(0,int(cfg.get_value("scrolls",str(family),0)))
  sort_mode=clampi(int(cfg.get_value("bag","order",0)),0,2)
  counter=int(cfg.get_value("bag","counter",0))
  var stash:Array=cfg.get_value("bag","spares",[])
  for pos:int in stash.size():
   var entry:Array=stash[pos]
   if classic and entry.size()>=8 and int(entry[7])==5:entry[7]=6
   if entry.size() in [5,6,7,8,9] and int(entry[0])>=0 and int(entry[0])<SLOTS.size() and int(entry[2])>=required_level(tier(entry)-1) and int(entry[2])<=saved_limit(cfg,tier(entry),"s"+str(pos)):
    spares.append(entry.duplicate())
  shards=int(cfg.get_value("bag","shards",0))
  course_best=float(cfg.get_value("course","best_seven",0.0))
  claimed=bool(cfg.get_value("bag","sky_chest",false))
  ridge_found=bool(cfg.get_value("bag","suncrest",false))
  bonded=bool(cfg.get_value("bond","chosen",false))
  first_hunt=bool(cfg.get_value("bond","hunt",true))
  liberated=first_hunt and bool(cfg.get_value("bond","spark",false))
  bound_origin=bool(cfg.get_value("bond","starter",false))
  # Normalize pre-v138 items which were stored in a slot but never equipped.
  for idx:int in SLOTS.size():
   if ranks[idx]>=0 and not worn[idx]:
    spares.append(primary(idx))
    install([idx,-1,1,0,0])
  tag_items()
  for key:String in cfg.get_section_keys("locks") if cfg.has_section("locks") else PackedStringArray():
   if key.is_valid_int() and int(key)>0 and bool(cfg.get_value("locks",key,false)):
    locks[int(key)]=true
  read_watch(cfg)
  legacy_cores=maxi(0,int(cfg.get_value("bag","cores",0)))
  resume_dead=bool(cfg.get_value("hero","fallen",false))
  if bool(cfg.get_value("hero","east",false)):
   hero.recent.append(hero.CHECKS[1])
  if bonded and first_hunt and not resume_dead:
   hero.position=GATE_ENTRY
   hero.facing=PI
   hero.body.rotation.y=PI
   follow_y=GATE_Y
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
 cfg.set_value("salvage","ranks",saved_ranks)
 cfg.set_value("salvage","types",saved_types)
 cfg.set_value("salvage","cutoff",saved_cutoff)
 cfg.set_value("salvage","any",saved_any)
 cfg.set_value("salvage","level_one",saved_level_one)
 cfg.set_value("bond","chosen",bonded)
 cfg.set_value("bond","hunt",first_hunt)
 cfg.set_value("bond","spark",first_hunt and liberated)
 cfg.set_value("bond","starter",bound_origin)
 cfg.set_value("hero","level",player_level)
 cfg.set_value("hero","fallen",dead)
 cfg.set_value("hero","east",hero.recent.has(hero.CHECKS[1]))
 cfg.set_value("hero","return",practice_checkpoint if training else hero.CHECKS.find(hero.nearest_checkpoint()))
 cfg.set_value("bag","cores",legacy_cores)
 cfg.set_value("east_route","stage",east_stage)
 cfg.set_value("claws","level",claws.level)
 cfg.set_value("claws","xp",claws.xp)
 cfg.set_value("claws","dance",claws.dance_known)
 fan.book.save_data(cfg)
 cfg.set_value("fan","melee",fan.melee)
 cfg.set_value("fan","signature",fan.cascade_known)
 cfg.set_value("fan","cascade",fan.cascade_known)
 cfg.set_value("fan","level",weapon_level)
 cfg.set_value("hero","xp",player_xp)
 cfg.set_value("fan","xp",weapon_xp)
 cfg.set_value("bag","shards",shards)
 cfg.set_value("course","best_seven",course_best)
 cfg.set_value("bag","sky_chest",claimed)
 for idx:int in SLOTS.size():
  cfg.set_value("serial",str(idx),serials[idx])
  cfg.set_value("tier",str(idx),tiers[idx])
  cfg.set_value("type",str(idx),types[idx])
  cfg.set_value("gear",str(idx),ranks[idx])
  cfg.set_value("style",str(idx),styles[idx])
  cfg.set_value("item_levels",str(idx),gear_levels[idx])
  cfg.set_value("worn",str(idx),worn[idx])
  cfg.set_value("spent",str(idx),paid_shards[idx])
  cfg.set_value("pages",str(idx),paid_scrolls[idx])
 cfg.set_value("bag","order",sort_mode)
 cfg.set_value("bag","counter",counter)
 cfg.set_value("bag","epic_step",1)
 cfg.set_value("bag","rank_caps",1)
 for i:int in SLOTS.size():
  if gear_levels[i]>CAPS[tiers[i]]:cfg.set_value("carry","w"+str(i),gear_levels[i])
 for i:int in spares.size():
  if spares[i][2]>CAPS[tier(spares[i])]:cfg.set_value("carry","s"+str(i),spares[i][2])
 cfg.set_value("bag","spares",spares)
 for key:int in locks:
  cfg.set_value("locks",str(key),true)
 for family:int in 3:
  cfg.set_value("scrolls",str(family),scrolls[family])
 cfg.set_value("bag","suncrest",ridge_found)
 write_watch(cfg)
 write_slot(cfg)
func hero_cost() -> int:
 return roundi(100*pow(1.22,player_level-1))
func fan_cost() -> int:
 return roundi(60*pow(1.16,weapon_level-1))
func award_xp(amount:int) -> void:
 player_xp+=amount
 if claws_on():
  claws.xp+=amount
  while claws.xp>=claws.cost():
   claws.xp-=claws.cost()
   claws.level+=1
   apply_gear()
 elif armed():
  weapon_xp+=amount
 var previous_level:=player_level
 while player_xp>=hero_cost():
  player_xp-=hero_cost()
  player_level+=1
 if previous_level!=player_level:
  var previous_max:=health_limit
  var previous_hp:=health
  apply_gear()
  if previous_hp>0 and not dead:health=mini(health_limit,previous_hp+health_limit-previous_max)
  if bag.visible:refresh_inventory()
 while weapon_xp>=fan_cost():
  weapon_xp-=fan_cost()
  weapon_level+=1
  if weapon_level==2:
   notice.text="Fan Mastery   ·   1 SP available"
   notice_left=4.0
  apply_gear()
  if fan.book.ui.visible:fan.book.paint(self)

func reward(at:Vector3) -> void:
 if goal()==Goal.WATCH and watch_active and watch_gear and not watch_paid:
  watch_kills=mini(6,watch_kills+1)
 award_xp(10)
 var elite:=elite_loot
 elite_loot=false
 var count:=roll_count(elite)
 spawn_loot(at,count>0,loot_rng.randf()<(0.54 if elite else 0.24))
 if count==2:
  spawn_loot(at+Vector3.RIGHT*0.44,true,false)
 save_progress()
func roll_count(elite:bool) -> int:
 var base:=int(loot_rng.randf()<0.35)
 return base+int(elite and loot_rng.randf()<0.15)
func drop_tier() -> int:
 return 2 if loot_rng.randf()<0.20 else 1
func spawn_loot(at:Vector3,has_item:bool,has_scroll:bool) -> void:
 if not has_item and not has_scroll:
  return
 var gem:=Node3D.new()
 add_child(gem)
 gem.position=at+UP*0.34
 if has_scroll:
  var family_roll:=loot_rng.randf()
  var family:int=0 if family_roll<0.30 else (1 if family_roll<0.84 else 2)
  gem.set_meta("page",family)
  var height:=0.48 if has_item else 0.0
  shape("box","#ffdfa2",UP*height,Vector3(0.41,0.37,0.12),Vector3(-0.45,0,0),gem)
  for edge:float in [-0.18,0.18]:
   shape("box",GOLD,UP*(height+edge),Vector3(0.5,0.075,0.17),Vector3.ZERO,gem)
  shape("orb","#df6441",UP*height,Vector3.ONE*0.18,Vector3.ZERO,gem)
 if has_item:
  var slot:=loot_rng.randi_range(0,SLOTS.size()-1)
  for side:int in [-1,1]:
   shape("cone","#dd8cff" if side==1 else "#874bbd",UP*side*0.12,Vector3(0.32,0.24,0.32),Vector3(0,0,PI if side<0 else 0.0),gem)
  gem.set_meta("gear",slot)
  gem.set_meta("style",1 if slot!=3 and (at.x<0 or at.z>35) else 0)
  var roll:int=drop_rank()
  gem.set_meta("rank",roll)
  gem.set_meta("tier",drop_tier())
  if roll>best_rank(slot):
   var marker:=shape("ring","#7fffe3" if roll<55 else "#ffad38",UP*0.14,Vector3.ONE*1.22,Vector3(0.57,0,0),gem)
   gem.set_meta("upgrade_marker",marker)
  shape("ring",GOLD,Vector3.ZERO,Vector3.ONE*0.82,Vector3(0.57,0,0),gem)
 gem.set_meta("ttl",LOOT_SECONDS)
 drops.append(gem)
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
 if goal()==Goal.TRAIL:
  course_tick(dt)
 relic.visible=goal()==Goal.RIDGE
 if relic.visible:
  relic.rotation.y+=dt
  if not hero.airborne and hero.position.distance_to(relic.position)<1.65:
   ridge_found=true
   relic.visible=false
   award_xp(20)
   notice.text="Suncrest shrine   •   +20 XP"
   notice_left=4.0
   save_progress()
 elite_notice=maxf(0,elite_notice-dt)
 for i:int in check_labels.size():
  check_labels[i].modulate=Color("#65ffe4") if hero.recent.has(hero.CHECKS[i]) else Color("#ffcf71")
 grace=maxf(0,grace-dt)
 toast=maxf(0,toast-dt)
 if goal()==Goal.TRAIL and trail_clear and not claimed and not hero.airborne and hero.position.distance_to(chest.position)<1.25:
  claimed=true
  crystal_mask|=4
  count+=1
  crystal_hint()
  chest.visible=false
  award_xp(20)
  toast=2.5
  save_progress()
 tick_loot(dt)
 notice_left=maxf(0,notice_left-dt)
 notice.visible=notice_left>0
 if notice_left<=0.0 and not opening and not dead:
  if elite_notice>0.0:
   notice.text="Crown Sentinel defeated"
  elif toast>0.0:
   notice.text="Sky crystal   +20 XP"
  elif course_stage>0:
   notice.text="Sky Trail   %d/7   %.2f s"%[course_stage-1,course_time]
  elif result_time>0.0:
   notice.text="%.2f s   ·   Best %.2f s"%[course_time,course_best]
  notice.visible=elite_notice>0.0 or toast>0.0 or course_stage>0 or result_time>0.0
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

func shard_cost(k:int) -> int:
 return 7+2*floori(k/3.0)
func page_cost(k:int) -> int:
 return 2+floori(k/3.0)
var scrolls:Array[int]=[0,0,0]
var types:Array[int]=[]
var ranks:Array[int]=[]
var worn:Array[bool]=[]
var gear_levels:Array[int]=[]
# Only item-level payments belong here. Future Power Rank costs are non-refundable.
var paid_scrolls:Array[int]=[]
var paid_shards:Array[int]=[]
var bound_origin:=false
# Each spare stores its own slot, rank, level and actual spending.
var spares:Array[Array]=[]
var extra_regen:=0.0
var health_limit:=100
var bag:=Panel.new()
var gear_open:=Button.new()
var rows:Array[Button]=[]
var bag_info:=Label.new()
var notice:=Label.new()
var notice_left:=0.0
var chosen:=-1
var stats_panel:=Panel.new()
var stat_values:Array[Label]=[]
var stat_context:Label
var combat_totals:Array[float]=[]
const AreaEffect:=preload("res://area_effect.gd")
const AttackReach:=preload("res://attack_range.gd")
const AREA_STAT:=18
const RANGE_STAT:=19
# Future Atlas source: set this from confirmed, effective Atlas bonuses only.
# Not serialized until the actual Atlas/save integration owns its persistence.
var atlas_area_of_effect:=0.0
var atlas_attack_range:=0.0
func set_atlas_area_of_effect(increased:float) -> void:
 set_atlas_reach_bonuses(increased,atlas_attack_range)
func set_atlas_attack_range(increased:float) -> void:
 set_atlas_reach_bonuses(atlas_area_of_effect,increased)
# One confirmed Atlas Reach-node change grants both independent aggregates.
func set_atlas_reach_bonuses(increased_area:float,increased_range:float) -> void:
 atlas_area_of_effect=AreaEffect.sanitize(increased_area)
 atlas_attack_range=AttackReach.sanitize(increased_range)
 apply_gear()
 if training:start_drill(practice_mode)
const STAT_GROUPS:=[
 ["Attack", "Attack","Damage","Melee","Ranged","Atk Speed","Basic Bonus","Crit Chance","Crit Damage","Mastery Effect","Blades","Base Damage","Final Damage"],
 ["Defense","Max HP","Health Bonus","Armor","Dmg Reduction","Dodge","HP / sec","Leech","Armor DR"],
 ["Utility","Move Speed","Free SP","Hero XP","Weapon XP","Armor Pen","Area of Effect","Attack Range"]
]
func stats_label(parent:Control,at:Vector2,width:int,copy:String,tint:Color,px:int,right:bool=false) -> Label:
 var line:=Label.new()
 parent.add_child(line)
 line.position=at
 line.size=Vector2(width,36)
 line.text=copy
 line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 line.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
 line.add_theme_font_size_override("font_size",px)
 line.add_theme_color_override("font_color",tint)
 line.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return line
func stats_badge(surface:Panel,kind:int) -> void:
 var p:=Vector2(534,26)
 if kind==0:
  surface.draw_colored_polygon(PackedVector2Array([p+Vector2(-7,1),p+Vector2(7,-13),p+Vector2(15,-15),p+Vector2(13,-7),p+Vector2(-1,7)]),Color("#baf9ff"))
  surface.draw_line(p+Vector2(-3,3),p+Vector2(-13,13),GILT,5,true)
  surface.draw_line(p+Vector2(-12,-3),p+Vector2(3,12),GILT,4,true)
 elif kind==1:
  surface.draw_colored_polygon(PackedVector2Array([p+Vector2(-14,-9),p+Vector2(0,-15),p+Vector2(14,-9),p+Vector2(11,6),p+Vector2(0,16),p+Vector2(-11,6)]),GILT)
  surface.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-12),p+Vector2(11,-7),p+Vector2(8,5),p+Vector2(0,12)]),Color("#54b8eb"))
 else:
  for j:int in 4:
   surface.draw_circle(p+Vector2.from_angle(j*PI/2.0)*9,7,JADE)
  surface.draw_circle(p,5,GILT)
func setup_stats_panel() -> void:
 bag.add_child(stats_panel)
 stats_panel.size=bag.size
 stats_panel.add_theme_stylebox_override("panel",style_box("#151322","#d6a568"))
 stats_panel.hide()
 stats_label(stats_panel,Vector2(30,21),467,"Character Details",JADE,29)
 stat_context=stats_label(stats_panel,Vector2(30,65),548,"",GILT,20)
 var close:=Button.new()
 stats_panel.add_child(close)
 configure_button(close,Vector2(516,17),Vector2(65,65),"×")
 finish_button(close,"#35283a","#bc986b")
 close.pressed.connect(toggle_stats)
 var y:=119
 for kind:int in STAT_GROUPS.size():
  var group:Array=STAT_GROUPS[kind]
  var box:=Panel.new()
  stats_panel.add_child(box)
  box.position=Vector2(17,y)
  var height:=66+40*floori(group.size()/2.0)
  box.size=Vector2(570,height)
  box.add_theme_stylebox_override("panel",style_box("#211d30","#493951"))
  box.draw.connect(stats_badge.bind(box,kind))
  stats_label(box,Vector2(16,8),340,group[0],GILT,23)
  for j:int in range(1,group.size()):
   var pos:=Vector2(15+277*((j-1)%2),55+40*floori((j-1)/2.0))
   stats_label(box,pos,155,group[j],Color("#e2dfec"),19)
   stat_values.append(stats_label(box,pos+Vector2(144,0),115,"",JADE,20,true))
  y+=height+14
 var back:=Button.new()
 stats_panel.add_child(back)
 configure_button(back,Vector2(20,922),Vector2(564,70),"Back to Bag")
 finish_button(back,"#1c3b3c","#58c6bc")
 back.pressed.connect(toggle_stats)
func stat_number(value:float) -> String:
 return amount_text(6,value)
func stat_percent(value:float) -> String:
 return stat_number(value)+"%"
func refresh_stats_panel() -> void:
 var linked:=armed() and not claws_on()
 var weapon_name:="Unarmed"
 var xp:="—"
 if linked:
  weapon_name="Fan Lv.%d   ·   %s"%[weapon_level,"Melee" if fan.melee else "Ranged"]
  xp=stat_percent(100.0*weapon_xp/fan_cost())
 elif claws_on():
  weapon_name="Claws Lv.%d"%claws.level
  xp=stat_percent(100.0*claws.xp/claws.cost())
 stat_context.text="Hero Lv.%d   ·   %s"%[player_level,weapon_name]
 var t:=combat_totals
 var style:=10 if claws_on() or fan.melee else 11
 var attack:=float(claws.power if claws_on() else fan.strike_power)+fan.fraction
 var values:Array[String]=[
  stat_number(attack) if armed() else "—",stat_percent(t[3]),
  stat_percent(t[10]),stat_percent(t[11]),
  stat_percent(100*fan.tempo),stat_percent(4*fan.book.bonus(0)) if linked else "—",
  stat_percent(100*(claws.crit_rate if claws_on() else fan.crit_rate)) if armed() else "—",stat_percent(100*fan.crit_factor),
  stat_percent(100*(fan.book.mult-1)) if linked else "—",str(fan.book.blades()) if linked else "—",
  stat_number(attack_base) if armed() else "—",stat_percent(t[16]),
  str(health_limit),stat_percent(t[8]),stat_number(armor),stat_percent(damage_reduction),
  stat_percent(100*dodge),stat_number(regen_rate()),stat_number(leech),stat_percent(100*armor/(90+armor)),
  stat_percent(hero.move_speed_multiplier*100),str(fan.book.left()) if linked else "—",
  stat_percent(100.0*player_xp/hero_cost()),xp,stat_percent(t[17]),stat_percent(t[AREA_STAT]),stat_percent(t[RANGE_STAT])
 ]
 for i:int in values.size():
  stat_values[i].text=values[i]
  stat_values[i].add_theme_color_override("font_color",Color("#9c90aa") if (i==2 or i==3) and (not armed() or i+8!=style) else JADE)
var recall:=Button.new()
var spare_index:=-1
var guide_panel:=Panel.new()
var material_labels:Array[Label]=[]
var slot_labels:Array[Label]=[]
var inventory_art:=Control.new()
var title_label:=Label.new()
var detail:=Label.new()
var compare:=Label.new()
var comparison_scroll:=ScrollContainer.new()
var help_text:=Label.new()
var equip_btn:=Button.new()
var level_btn:=Button.new()
var salvage_btn:=Button.new()
var rank_btn:=Button.new()
var next_btn:=Button.new()
var prev_btn:=Button.new()

func init_gear() -> void:
 for i:int in SLOTS.size():
  serials.append(0)
  tiers.append(1)
  types.append(i)
  ranks.append(-1)
  worn.append(false)
  gear_levels.append(1)
  styles.append(0)
  paid_scrolls.append(0)
  paid_shards.append(0)

func primary(i:int) -> Array:
 return [types[i],ranks[i],gear_levels[i],paid_shards[i],paid_scrolls[i],int(bound_origin and i==3),styles[i],tiers[i],serials[i]]

func install(item:Array,slot:int=-1) -> void:
 var i:=int(item[0]) if slot<0 else slot
 serials[i]=stamp(item)
 tiers[i]=tier(item)
 types[i]=int(item[0])
 styles[i]=item_style(item)
 ranks[i]=int(item[1])
 gear_levels[i]=int(item[2])
 paid_shards[i]=int(item[3])
 paid_scrolls[i]=int(item[4])
 if i==3:
  bound_origin=item.size()>5 and int(item[5])==1

func viewed() -> Array:
 return primary(chosen) if spare_index<0 else spares[spare_index]

func best_rank(i:int) -> int:
 var best:=-1
 for j:int in SLOTS.size():
  if types[j]==i:
   best=maxi(best,ranks[j])
 for item:Array in spares:
  if int(item[0])==i:
   best=maxi(best,int(item[1]))
 return best

func can_edit() -> bool:
 return not dead and not combat_active() and bag.visible and not reset_panel.visible and not guide_panel.visible

func rank_up() -> void:
 if not can_edit() or chosen<0 or picking_ring:return
 var item:=viewed()
 var grade:=tier(item)
 if grade>=MAX_TIER or int(item[2])<required_level(grade):return
 var cost:int=CORE_COST[grade]
 if legacy_cores<cost:return
 legacy_cores-=cost
 item[7]=grade+1
 if spare_index<0:
  install(item,chosen)
  apply_gear()
 refresh_inventory()
 save_progress()

func level_item(idx:int) -> void:
 if not can_edit() or idx!=chosen or idx<0 or idx>=SLOTS.size():
  return
 var item:=viewed()
 var k:=int(item[2])-1
 if int(item[1])<0:
  return
 var grade:=tier(item)
 if k+1>=int(CAPS[grade]):return
 var family:int=FAMILY[idx]
 var price:int=shard_cost(k)
 var pages:int=page_cost(k)
 if shards<price or scrolls[family]<pages:
  return
 shards-=price
 scrolls[family]-=pages
 item[2]=k+2
 item[3]=int(item[3])+price
 item[4]=int(item[4])+pages
 if spare_index<0:
  install(item,chosen)
  apply_gear()
 refresh_inventory()
 save_progress()

func salvage_value(item:Array) -> int:
 return int(item[3])+(0 if item.size()>5 and int(item[5])==1 else 2)

func dismantle() -> void:
 if not can_edit() or chosen<0 or (spare_index<0 and not worn[chosen]) or item_style(viewed())==2:
  return
 var item:=viewed()
 if locked_item(item):return
 shards+=salvage_value(item)
 scrolls[int(FAMILY[chosen])]+=int(item[4])
 if spare_index>=0:
  spares.remove_at(spare_index)
 else:
  worn[chosen]=false
  install([chosen,-1,1,0,0])
  apply_gear()
 select_slot(-1)
 save_progress()

# Canonical 0.9.9 model order, independent of the finger used by a ring.
const MODEL:=[8,0,6,11,1,2,3,4,5,10,9,7]
const FIXED:=[7,7,3,7,5,1,4,2,6,6,3,3,6]
const UNIT:=[0,2,1,3,1,3,1,1]
# Fixed stat IDs, Uncommon to Nexus. Both fingers use the item's own identity.
const EXTRA_ROWS:={
 0:[2,1,5,13,3,2,5,12,1,3,5,2,13,15],
 10:[1,2,3,8,5,1,12,2,3,1,8,5,12,3],
 9:[8,9,13,4,8,12,9,13,4,8,12,9,14,7],
 11:[3,13,2,1,15,8,3,5,12,5,2,1,13,15],
 3:[1,2,3,4,5,1,3,2,14,3,1,5,2,15]
}
const CLAW_ROWS:=[1,3,2,14,1,2,5,3,13,1,14,2,5,3]
# V112 armor catalog. Row 1 is Uncommon, row 14 is Nexus.
const ARMOR_SLOT:=[-1,0,6,-1,2,1,3,4,5,-1,-1,-1]
const BASES=[[10,9,8,2],[10,9,8],[10,9,8],[10,9,8],[10,8,6],[10,9,1],[10,9,5],[11,2,8],[11,9,3],[11,9,8],[11,9,8],[11,1,8],[11,1,2],[11,5,12]]
const ROWS=[
 [10,9,8,2,10,6,3,8,1,10,9,2,13,3],
 [10,9,8,6,10,1,9,3,8,10,2,9,1,13],
 [10,9,8,7,10,2,9,6,3,10,8,1,9,8],
 [10,9,8,1,10,6,13,9,7,10,3,8,2,8],
 [10,8,6,9,10,3,13,2,8,10,1,6,9,13],
 [10,9,8,1,10,2,7,9,6,10,8,1,7,3],
 [10,9,8,6,10,1,5,8,7,10,9,5,2,6],
 [11,2,8,9,11,1,3,12,6,11,2,8,1,13],
 [11,9,8,3,11,2,13,8,1,11,9,6,2,3],
 [11,9,8,1,11,3,9,8,2,11,12,9,7,13],
 [11,9,8,12,11,1,13,9,6,11,2,8,1,3],
 [11,8,9,1,11,12,2,6,8,11,3,9,13,1],
 [11,1,2,8,11,3,1,12,7,11,9,2,1,3],
 [11,5,9,8,11,6,12,1,3,11,8,5,2,5]]

const FAMILY_INDEX:=[0,0,1,2,3,3,4,4,5,5,5,6,6,6,6,7]
const MAP_STAT:=[3,1,2,5,-1,4,13,14,8,9,10,11,12,15]
const WEIGHT:=[5.0,6.0,2.0,8.0,0.0,10.2,1.5,1.0,5.0,24.0,6.0,6.0,2.0,3.0]
func family_id(item:Array) -> int:
 var part:int=ARMOR_SLOT[int(item[0])]
 return part if part<0 or item_style(item)==1 else part+7
const WEAPON_PEN:=[0,0,0,0,0,0,0,0,3,4,5,8,10,12,15,20]
func fixed_values(item:Array) -> Array[float]:
 var id:=family_id(item)
 var values:Array[float]=[]
 values.resize(ATTR.size())
 values.fill(0.0)
 if id<0:
  values[line_stat(item,0)]=line_amount(item,0)
  if int(item[0])==3:
   values[17]=WEAPON_PEN[tier(item)]
  return values
 if id==6:
  values[12]=maxi(0,tier(item)-5)
 var scale:float=(1.0+0.035*(int(item[2])-1))*(1.0+0.08*(power_grade(item)-1))
 for n:int in BASES[id]:
  var weight:=0.54
  if n in [8,9]:
   weight*=1.35 if id%7==2 else 1.0
   if id<7:
    weight*=0.77 if n==9 else 0.96
  elif n in [1,2,3]:
   weight*=0.4 if id>=7 else 0.53
  values[MAP_STAT[n]]=snappedf(float(WEIGHT[n])*scale*weight,0.01)
 return values
# Indexed by stat ID, then by family. Keep capped stats on gentler curves.
const CEILINGS:={
 1:[4,7,10,15,20,25,30],
 2:[20,40,70,120,200,300,400],
 3:[2,3,5,9,15,25,45],
 4:[4,7,12,20,28,40,50],
 5:[4,7,12,20,35,60,100],
 7:[1,2,3,5,8,12,20],
 8:[3,4,6,12,25,45,65],
 9:[12,22,30,40,56,80,120],
 10:[4,5,7,10,14,20,36],
 11:[4,5,7,10,14,20,36],
 12:[1,2,3,4,6,9,14],
 13:[1,2,3,6,12,22,35],
 14:[1,1,1,2,5,9,15],
 15:[1,2,3,5,9,16,28]
}
const MINOR_CEILINGS:={
 1:[0,0,5,6,9,14,20],
 2:[0,0,32,55,80,103,180],
 4:[0,0,6,10,18,30,35],
 13:[0,0,1,2,6,13,18],
 14:[0,0,1,1,4,5,7]
}
func minor_row(row:int) -> bool:
 return FAMILY_INDEX[row+1]==FAMILY_INDEX[row]
func ceiling_for(stat:int,row:int) -> float:
 var family:int=FAMILY_INDEX[row+1]
 var cap:float=CEILINGS[stat][family-1]
 if minor_row(row) and MINOR_CEILINGS.has(stat):
  return MINOR_CEILINGS[stat][family-1]
 # Quantize the ceiling once, never the scaled fraction.
 return maxf(1.0,roundf(cap*0.22)) if minor_row(row) else cap
func suffix_max(id:int,row:int) -> float:
 var stat:int=MAP_STAT[ROWS[id][row-1]]
 var ceiling:=ceiling_for(stat,row)
 # Ranged sets have more speed and crit lines than melee sets.
 if id>=7:
  match stat:
   1:return roundf(ceiling*0.64)
   2:return roundf(ceiling*0.69)
   4:return roundf(ceiling*0.67)
 return ceiling

func item_ceiling(item:Array,row:int) -> float:
 var id:=family_id(item)
 return suffix_max(id,row) if id>=0 else ceiling_for(line_stat(item,row),row)
const ATTR:=["","Attack speed","Increased Crit","Damage","Move speed","Crit damage","Weapon damage","Damage reduction","Health","Armor","Melee damage","Ranged damage","Dodge","HP regen","Leech","Mastery boost","Final damage","Armor pen","Area of Effect","Attack Range"]
const RANK_COLORS:=["","#929BA8","#72E6B1","#55CFFF","#7264FF","#7264FF","#FF49A1","#FF49A1","#FF592D","#FF592D","#FF592D","#FFD447","#FFD447","#FFD447","#FFD447","#F4F5FF"]
const RANK_FILLS:=["","#302f38","#153937","#142f4a","#352049","#352049","#461736","#461736","#502615","#502615","#502615","#473919","#473919","#473919","#473919","#403856"]
const TIERS:=["","Common","Uncommon","Rare","Epic","Epic I","Legendary","Legendary I","Mythic","Mythic I","Mythic II","Astral","Astral I","Astral II","Astral III","Nexus"]
const CAPS:=[0,10,20,30,40,50,60,70,80,90,100,120,140,160,180,200]
const MAX_TIER:=15
# Trial prices only. Keep the final V151 price for later steps pending balance.
const CORE_COST:=[0,10,40,120,80,240,240,240,240,240,240,240,240,240,240]
func required_level(grade:int) -> int:
 return CAPS[grade] if grade>=10 else 1

# Preserve levels earned under the previous caps without allowing further leveling.
func saved_limit(cfg:ConfigFile,grade:int,key:String) -> int:
 if not cfg.has_section_key("bag","rank_caps") and grade<=6:
  return [0,10,30,65,120,120,200][grade]
 return clampi(int(cfg.get_value("carry",key,0)),CAPS[grade],200)

var serials:Array[int]=[]
var counter:=0
var sort_mode:=0
var ordering:Array[int]=[]
var sorter:=Button.new()
func cycle_order() -> void:
 sort_mode=(sort_mode+1)%3
 bag_page=0
 refresh_inventory()
 save_progress()
func stamp(item:Array) -> int:
 return int(item[8]) if item.size()>8 else 0
func before(a:int,b:int) -> bool:
 var x:Array=spares[a]
 var y:Array=spares[b]
 if sort_mode==0 and tier(x)!=tier(y):
  return tier(x)>tier(y)
 if sort_mode==1 and x[1]!=y[1]:
  return x[1]>y[1]
 return stamp(x)>stamp(y) if stamp(x)!=stamp(y) else a<b
var locks:Dictionary[int,bool]={}
var lock_btn:=Button.new()
func locked_item(item:Array) -> bool:
 return locks.has(stamp(item))
func protected_slot(i:int) -> bool:
 return worn[i] and locks.has(serials[i])
func toggle_lock() -> void:
 if not can_edit() or chosen<0 or picking_ring:return
 var key:=stamp(viewed())
 if key<=0:return
 if locks.has(key):locks.erase(key)
 else:locks[key]=true
 refresh_inventory()
 save_progress()
func tag_items() -> void:
 for i:int in serials.size():
  counter=maxi(counter,serials[i])
 for item:Array in spares:counter=maxi(counter,stamp(item))
 for i:int in serials.size():
  if worn[i] and serials[i]<=0:
   counter+=1
   serials[i]=counter
 for j:int in range(spares.size()-1,-1,-1):
  var item:Array=spares[j]
  if item.size()<9:
   while item.size()<7:item.append(0)
   if item.size()<8:item.append(1)
   item.append(0)
  if stamp(item)<=0:
   counter+=1
   item[8]=counter
 ordering.clear()
 for i:int in spares.size():ordering.append(i)
 ordering.sort_custom(before)
var tiers:Array[int]=[]
var damage_reduction:=0.0
func tier(item:Array) -> int:
 return clampi(int(item[7]),1,MAX_TIER) if item.size()>7 else 1
func power_grade(item:Array) -> int:
 var grade:=tier(item)
 return int(FAMILY_INDEX[grade])+1 if family_id(item)>=0 else (grade-1 if grade>=5 else grade)
func line_stat(item:Array,row:int) -> int:
 var id:=family_id(item)
 if id>=0:
  return MAP_STAT[BASES[id][0] if row==0 else ROWS[id][row-1]]
 var slot:=int(item[0])
 if row==0:
  if slot==3:return 6
  var base:int=FIXED[MODEL[slot]]
  return 3 if base==6 else base
 if slot==3 and item_style(item)==2:return CLAW_ROWS[row-1]
 return EXTRA_ROWS[slot][row-1]
func resonance_value(maximum:float,resonance:int) -> float:
 var rp:=clampi(resonance,0,100)
 return roundf(maximum*(100+3*rp)/4.0)/100.0

func line_amount(item:Array,row:int) -> float:
 if row>0:
  return resonance_value(item_ceiling(item,row),int(item[1]))
 if family_id(item)>=0:return fixed_values(item)[line_stat(item,0)]
 if int(item[0])==3:
  return weapon_base(int(item[2]))
 var units:=1.25+(int(item[2])-1)*0.04+(power_grade(item)-1)*0.6
 return snappedf(units*float(UNIT[line_stat(item,0)]),0.001)
func modifiers(item:Array) -> Array[float]:
 var out:=fixed_values(item)
 if int(item[1])<0:
  out.fill(0.0)
 else:
  var count:=tier(item)-1
  for row:int in range(1,count+1):
   out[line_stat(item,row)]+=line_amount(item,row)
 return out
func build_stats() -> Array[float]:
 var total:Array[float]=[]
 total.resize(ATTR.size())
 total.fill(0.0)
 for i:int in SLOTS.size():
  if worn[i]:
   var values:=modifiers(primary(i))
   for j:int in ATTR.size():
    total[j]+=values[j]
 total[AREA_STAT]+=atlas_area_of_effect
 total[RANGE_STAT]+=atlas_attack_range
 return total
var armor:=0.0
var dodge:=0.0
var heal_wait:=0.0
var leech:=0.0
var leech_buffer:=0.0
var leech_clock:=0.0
var leech_times:Array[float]=[]
func leech_hit(_enemy:Sentinel) -> void:
 if leech<=0 or dead:
  return
 while not leech_times.is_empty() and leech_clock-leech_times[0]>=0.15:
  leech_times.pop_front()
 if leech_times.size()<4:
  leech_times.append(leech_clock)
  leech_buffer+=leech
  health=mini(health_limit,health+floori(leech_buffer))
  leech_buffer=fmod(leech_buffer,1.0)
func in_combat() -> bool:
 return dead or hero.airborne or combat_active()
func combat_active() -> bool:
 if training:return false
 for enemy:Sentinel in pack:
  if enemy.hp>0 and enemy.mode in [Sentinel.Mode.HUNT,Sentinel.Mode.AIM,Sentinel.Mode.RECOVER]:
   return true
 return not fan.storms.is_empty() or not fan.waves.is_empty() or fan.swing_clock>=0 or not fan.route.is_empty()
func blade_suffix(item:Array) -> int:
 return 2 if int(item[0])==3 and item_style(item)!=2 and int(item[1])>=0 and tier(item)>=3 else 0
const FAN_CRIT_BASE:=7.0
const CLAWS_CRIT_BASE:=10.0
func final_crit(base_percent:float,increased_percent:float) -> float:
 return clampf(base_percent*(100.0+increased_percent)/10000.0,0.0,1.0)

const DAMAGE_LEVELS:=[1,10,25,50,75,100,120,140,160,180,200]
const DAMAGE_VALUES:=[8,12,20,40,70,110,160,220,300,390,500]
var attack_base:=0.0
func weapon_base(lv:int) -> float:
 for i:int in range(1,DAMAGE_LEVELS.size()):
  if lv<=DAMAGE_LEVELS[i]:
   var weight:=inverse_lerp(float(DAMAGE_LEVELS[i-1]),float(DAMAGE_LEVELS[i]),float(maxi(1,lv)))
   return snappedf(lerpf(DAMAGE_VALUES[i-1],DAMAGE_VALUES[i],weight),0.01)
 return 500.0

func effective_damage(raw:float,k:float) -> float:
 return raw*k/(raw+k) if raw>0.0 else raw

func attack_value(base:float,general:float,specific:float,final_percent:float) -> float:
 return base*(1.0+(general+specific)*0.01)*(1.0+final_percent*0.01)

func apply_gear() -> void:
 update_nav()
 dress()
 var totals:=build_stats()
 var book:=fan.book
 # Equipment affects the multiplier, never the persisted raw value.
 book.configure(weapon_level,book.raw,totals[15]*0.01)
 book.gear_blades=blade_suffix(primary(3)) if armed() else 0
 fan.sync_blades()
 var linked:=armed() and not claws_on()
 var close:=claws_on() or fan.melee
 if linked:
  totals[6]+=roundi(book.bonus(0))
  totals[1]+=6*book.bonus(1)
  totals[2]+=2*book.bonus(10)
  totals[3]+=book.bonus(9)+12.5*book.bonus(12)
  totals[4]+=600*book.bonus(11)/145.0
  totals[5]+=10*book.bonus(13)
  totals[8]+=3*book.bonus(14)
  totals[12]+=4.5*book.bonus(15)
  if close:
   totals[8]+=100*book.bonus(2)/30.0
   totals[9]+=40*book.bonus(2)
  else:
   totals[12]+=book.bonus(2)
 for stat:int in [3,10,11]:
  totals[stat]=effective_damage(totals[stat],375.0)
 totals[5]=effective_damage(totals[5],600.0)
 totals[17]=clampf(totals[17],0.0,60.0) if armed() else 0.0
 combat_totals=totals.duplicate()
 var full:=health==health_limit
 health_limit=roundi(base_health(player_level)*(1.0+totals[8]*0.01)+1e-9)
 if linked:
  health_limit+=roundi(6*book.bonus(14))
  if not close:health_limit+=roundi(5*book.bonus(2))
 health=health_limit if full else mini(health,health_limit)
 armor=totals[9]
 leech=totals[14]
 var dr:=totals[12]
 dodge=minf(0.65,(minf(40,dr)+clampf(dr-40,0,20)*0.5+clampf(dr-60,0,40)*0.25+maxf(dr-100,0)*0.125)*0.01)
 damage_reduction=clampf(totals[7],0.0,DAMAGE_REDUCTION_CAP)
 hero.move_speed_multiplier=minf(2.5,1.0+totals[4]*0.01)
 extra_regen=totals[13]+((1.0+health_limit/300.0)*book.bonus(16) if linked else 0.0)
 for weapon:Node in [fan,claws]:
  weapon.armor_pen=totals[17]
  weapon.area_bonus=totals[AREA_STAT]
  weapon.attack_range_bonus=totals[RANGE_STAT]
  weapon.tempo=minf(3.0,1.0+totals[1]*0.01)
  weapon.crit_rate=final_crit(CLAWS_CRIT_BASE if weapon==claws else FAN_CRIT_BASE,totals[2]) if armed() else 0.0
  weapon.crit_factor=1.5+totals[5]*0.01
 # Front-load two of the fan's ten level bonuses. Same cap from level 21.
 var progression:=mini(10,2+floori((weapon_level-1)*0.4)) if linked else mini(10,floori((int(claws.level)-1)/2.0))
 attack_base=totals[6]+progression
 var exact:=snappedf(attack_value(attack_base,totals[3],totals[10 if close else 11],totals[16]),0.00001)
 fan.fraction=exact-floorf(exact)
 claws.fraction=fan.fraction
 if not claws_on():
  claws.reset()
 if claws_on():
  cancel_volley()
  claws.power=floori(exact)
  claws.visible=not dead
  fan.strike_power=0
 elif not armed():
  cancel_volley()
  fan.strike_power=0
 else:
  fan.strike_power=floori(exact)
  fan.visible=not dead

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

func collect_item(idx:int,rank:int,style:int=0,grade:int=1) -> void:
 var incoming:=clampi(rank,0,DROP_CAP)
 var caption:String="%s   ·   %d%%"%[piece_title(idx,style),incoming]
 if spare_index>=0:
  spare_index+=1
 counter+=1
 spares.push_front([idx,incoming,required_level(grade-1),0,0,0,style,grade,counter])
 bag_page=0
 if bag.visible:
  refresh_inventory()
 notice.text=caption
 notice_left=3.0

func grant_scroll(family:int) -> void:
 scrolls[family]+=1
 if bag.visible:
  refresh_inventory()
 notice.text="+1 %s Scroll"%FAMILIES[family]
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
 configure_button(gear_open,Vector2(456,1176),Vector2(112,90),"")
 finish_button(gear_open,"#2a1d30","#e9bd77")
 gear_open.pressed.connect(toggle_bag)
 add_child(nav_tip)
 nav_tip.visible=false
 nav_tip.z_index=17
 nav_tip.size=Vector2(302,44)
 nav_tip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 nav_tip.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 nav_tip.add_theme_font_size_override("font_size",19)
 nav_tip.add_theme_color_override("font_color",Color("#ffdb9d"))
 nav_tip.add_theme_stylebox_override("normal",style_box("#130d20fa","#d49659"))
 nav_tip.text="Unavailable during combat"
 nav_tip.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(bag)
 bag.z_index=5
 bag.position=Vector2(58,134)
 bag.size=Vector2(604,1012)
 bag.add_theme_stylebox_override("panel",style_box("#181325","#d6a568"))
 bag.visible=false
 bag.process_mode=Node.PROCESS_MODE_ALWAYS
 bag.gui_input.connect(bag_keys)
 bag.focus_mode=Control.FOCUS_ALL
 bag.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
 add_child_for_bag()
 setup_reset()
 setup_stats_panel()
 setup_batch()
 add_child(mastery_icon)
 configure_button(mastery_icon,Vector2(578,1176),Vector2(112,90),"")
 mastery_icon.pressed.connect(toggle_mastery)
 for btn:Button in [gear_open,mastery_icon]:
  btn.z_index=16
  btn.draw.connect(paint_shortcut.bind(btn))
 update_nav()
var mastery_icon:=Button.new()
var nav_tip:=Label.new()
var nav_time:=0.0
var nav_locked:=false
func update_combat_nav(dt:float) -> void:
 var busy:=not dead and combat_active()
 if busy!=nav_locked:
  nav_locked=busy
  for btn:Button in [gear_open,mastery_icon]:
   btn.modulate=Color(0.68,0.68,0.74) if busy else Color.WHITE
 if busy:
  if bag.visible:toggle_bag()
  if fan.book.ui.visible or mastery_panel.is_visible_in_tree():close_tree()
 nav_time=maxf(0,nav_time-dt) if busy else 0.0
 nav_tip.visible=nav_time>0
func blocked_shortcut(btn:Button) -> bool:
 if not combat_active():return false
 nav_tip.position=Vector2(minf(708-nav_tip.size.x,btn.position.x+(btn.size.x-nav_tip.size.x)*0.5),btn.position.y-54)
 nav_time=1.4
 nav_tip.show()
 return true
func paint_shortcut(btn:Button) -> void:
 var tint:=JADE if (bag.visible if btn==gear_open else (mastery_panel.is_visible_in_tree() or fan.book.ui.is_visible_in_tree())) else GILT
 if btn==gear_open:
  btn.draw_arc(Vector2(56,28),10,PI,TAU,18,tint,4,true)
  btn.draw_rect(Rect2(33,27,46,39),tint,false,4,true)
  btn.draw_polyline(PackedVector2Array([Vector2(32,37),Vector2(56,47),Vector2(80,37)]),tint,4,true)
  btn.draw_rect(Rect2(52,41,8,13),JADE)
 else:
  for x:int in [32,56,80]:
   var tip:=Vector2(x,20 if x==56 else 32)
   btn.draw_line(Vector2(56,64),Vector2(56,48),tint,4,true)
   btn.draw_line(Vector2(56,48),tip,tint,4,true)
   btn.draw_circle(tip,7,tint)
   btn.draw_circle(tip,3,INK)
  btn.draw_circle(Vector2(56,65),7,JADE)
func update_nav() -> void:
 var show_ui:=not dead and not opening and bonded
 gear_open.visible=show_ui
 mastery_icon.visible=show_ui
 mastery_icon.disabled=not armed()
 hero.menus_block_pointer=bag.visible or (mastery_panel.is_visible_in_tree() or fan.book.ui.is_visible_in_tree())
 if hero.menus_block_pointer:
  objective.hide()
  hero.finger=-1
  hero.stick=Vector2.ZERO
  hero.hud.queue_redraw()
 gear_open.queue_redraw()
 mastery_icon.queue_redraw()
func toggle_mastery() -> void:
 if dead or opening or not armed():
  return
 if (mastery_panel.is_visible_in_tree() or fan.book.ui.is_visible_in_tree()):
  close_tree()
 else:
  read_mastery()
 update_nav()
func gear_button(btn:Button,x:int,y:int,w:int,h:int,caption:String) -> void:
 bag.add_child(btn)
 configure_button(btn,Vector2(x,y),Vector2(w,h),caption)
 finish_button(btn,"#342638","#94704b")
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

const GILT:=Color("#edc685")
const JADE:=Color("#69ebd9")
const INK:=Color("#20182c")

func jewel(c:Vector2,r:float,tint:Color) -> void:
 var a:=c+Vector2.UP*r
 var b:=c+Vector2.RIGHT*r*0.65
 var d:=c+Vector2.DOWN*r
 var e:=c+Vector2.LEFT*r*0.65
 inventory_art.draw_colored_polygon(PackedVector2Array([a,b,d,e]),tint.darkened(0.33))
 inventory_art.draw_colored_polygon(PackedVector2Array([a,b,c,e]),tint)
 inventory_art.draw_colored_polygon(PackedVector2Array([a,c,e]),tint.lightened(0.55))

func stroke(points:PackedVector2Array,tint:Color,w:float=1.6) -> void:
 inventory_art.draw_polyline(points,tint,w,true)

func sigil(i:int,c:Vector2,tint:Color) -> void:
 var art:=inventory_art
 art.draw_set_transform(c)
 var outline:=PackedVector2Array()
 match i:
  12:
   for k:int in [-1,0,1]:
    stroke(PackedVector2Array([Vector2(k*11-4,14),Vector2(k*10+3,-9),Vector2(k*10,-20)]),Color("#ffa379"),4)
   jewel(Vector2(0,16),6,GILT)
  0,10:
   art.draw_arc(Vector2(0,4),13,0,TAU,36,tint,4,true)
   art.draw_arc(Vector2(0,4),9,0,PI,20,tint.darkened(0.3),1.5,true)
   jewel(Vector2(0,-10),10,tint)
  1:
   outline=PackedVector2Array([Vector2(-17,-4),Vector2(-10,-15),Vector2(0,-19),Vector2(10,-15),Vector2(17,-4),Vector2(14,15),Vector2(6,19),Vector2(6,4),Vector2(14,-3),Vector2(1,0),Vector2(0,11),Vector2(-1,0),Vector2(-14,-3),Vector2(-6,4),Vector2(-6,19),Vector2(-14,15)])
  2:
   outline=PackedVector2Array([Vector2(-11,-17),Vector2(10,-17),Vector2(6,2),Vector2(18,12),Vector2(17,16),Vector2(-12,16),Vector2(-9,3)])
  3:
   for k:int in range(-4,5):
    var v:=Vector2.UP.rotated(k*0.34)
    var n:=v.orthogonal()*2.5
    var o:=Vector2(0,9)
    art.draw_colored_polygon(PackedVector2Array([o+v*9,o+v*18+n,o+v*31,o+v*18-n]),tint)
   art.draw_arc(Vector2(0,9),7,0,TAU,20,tint,2,true)
   jewel(Vector2(0,9),5,tint)
  4:
   outline=PackedVector2Array([Vector2(-18,-14),Vector2(-9,-18),Vector2(0,-9),Vector2(9,-18),Vector2(18,-14),Vector2(12,2),Vector2(12,13),Vector2(0,19),Vector2(-12,13),Vector2(-12,2)])
  5:
   for side:float in [-1.0,1.0]:
    art.draw_arc(Vector2(12*side,5),11,PI,TAU,24,tint,5,true)
    stroke(PackedVector2Array([Vector2(2*side,4),Vector2(19*side,10),Vector2(25*side,3)]),tint,3)
   jewel(Vector2(0,-5),8,tint)
  6:
   outline=PackedVector2Array([Vector2(-13,-16),Vector2(13,-16),Vector2(16,17),Vector2(6,17),Vector2(0,-3),Vector2(-6,17),Vector2(-16,17)])
  7:
   outline=PackedVector2Array([Vector2(-18,17),Vector2(-10,-12),Vector2(0,-19),Vector2(10,-12),Vector2(18,17),Vector2(4,12),Vector2(0,19),Vector2(-4,12)])
  8:
   outline=PackedVector2Array([Vector2(-11,15),Vector2(-11,5),Vector2(-18,-4),Vector2(-14,-8),Vector2(-8,-4),Vector2(-9,-15),Vector2(2,-19),Vector2(13,-14),Vector2(12,0),Vector2(7,8),Vector2(9,15)])
  9:
   art.draw_rect(Rect2(-22,-6,44,12),tint.darkened(0.38))
   art.draw_rect(Rect2(-10,-10,20,20),tint,false,3)
   jewel(Vector2.ZERO,7,tint)
  11:
   art.draw_arc(Vector2(0,-12),19,0,PI,36,tint,2,true)
   jewel(Vector2(0,10),11,tint)
 if not outline.is_empty():
  art.draw_colored_polygon(outline,tint.darkened(0.6))
  outline.append(outline[0])
  stroke(outline,tint,2.3)
  jewel(Vector2(0,-7),5,tint)
 art.draw_set_transform(Vector2.ZERO)

func draw_case() -> void:
 var art:=inventory_art
 for sx:float in [-1.0,1.0]:
  for sy:float in [-1.0,1.0]:
   var p:=Vector2(302+sx*289,506+sy*493)
   var u:=Vector2(-sx,0)
   var v:=Vector2(0,-sy)
   stroke(PackedVector2Array([p+u*71,p+u*14,p+v*14,p+v*71]),GILT)
   jewel(p+u*6+v*6,6,GILT)
  var edge:=Vector2(302+sx*131,51)
  stroke(PackedVector2Array([edge,edge+Vector2(62*sx,0)]),GILT.darkened(0.36))
  jewel(edge,7,GILT)
 for y:int in ([94,602,794] if chosen>=0 else [94,602]):
  art.draw_line(Vector2(32,y),Vector2(572,y),Color("#795842"),1.5)
  jewel(Vector2(302,y),7,GILT)
 for i:int in 4:
  var pos:=Vector2(52+138*i,133)
  var tint:Color=[Color("#c497ff"),JADE,Color("#ffb873"),Color("#ff8580")][i]
  if i==0:
   jewel(pos,15,tint)
  else:
   art.draw_rect(Rect2(pos-Vector2(8,11),Vector2(16,22)),tint.darkened(0.3))
   for a:int in [-10,10]:
    art.draw_line(pos+Vector2(-11,a),pos+Vector2(11,a),GILT,3,true)
   jewel(pos,6,tint)
 for i:int in SLOTS.size():
  var p:=rows[i].position
  var equipped:bool=worn[i] and ranks[i]>=0
  var center:=p+Vector2(45,39 if equipped else 65)
  var hue:=Color(RANK_COLORS[tiers[i]] if equipped else "#918090")
  var style:int=styles[i] if equipped else 0
  art.draw_arc(center,30,0,TAU,48,Color(hue,0.46 if equipped else 0.25),1.6,true)
  sigil(12 if style==2 else i,center,hue)
  if equipped:
   if i!=3:
    insignia(types[i],center,style)
   jewel(p+Vector2(78,13),7,hue)
 if chosen<0 and not show_stats:
  for n:int in cells.size():
   var index:=bag_page*10+n
   if index>=spares.size():
    break
   var item:Array=spares[ordering[index]]
   var kind:=int(item[0])
   var center:=cells[n].position+Vector2(51,28)
   var style:=item_style(item)
   sigil(12 if style==2 else kind,center,GILT if kind==3 else Color("#ff9658" if style==1 else "#6fefef"))
   if kind!=3:
    insignia(kind,center,style)
func finish_button(btn:Button,fill:String,border:String) -> void:
 for state:String in ["normal","hover","pressed","disabled"]:
  var panel:=style_box(fill,border)
  panel.set_corner_radius_all(9)
  panel.set_border_width_all(2)
  if state=="hover":
   panel.bg_color=panel.bg_color.lightened(0.09)
  if state=="pressed":
   panel.bg_color=panel.bg_color.lightened(0.17)
  if state=="disabled":
   panel.bg_color=Color("#211d2b")
   panel.border_color=Color("#4a3c48")
  btn.add_theme_stylebox_override(state,panel)
 btn.add_theme_color_override("font_color",Color("#fff0d0"))
 btn.add_theme_color_override("font_disabled_color",Color("#af9faf"))

func add_child_for_bag() -> void:
 setup_portrait()
 gear_label(title_label,20,58,"#f8d499")
 title_label.text="I N V E N T O R Y"
 title_label.add_theme_font_size_override("font_size",26)
 var info:=Button.new()
 var close:=inventory_close
 gear_button(info,25,22,58,58,"?")
 gear_button(close,521,22,58,58,"×")
 close.add_theme_font_size_override("font_size",29)
 info.pressed.connect(show_gear_help)
 close.pressed.connect(close_inventory_layer)
 for i:int in 4:
  var label:=Label.new()
  gear_label(label,102,62,"#ffe7bd")
  label.position.x=65+138*i
  label.size.x=80
  label.add_theme_font_size_override("font_size",17)
  material_labels.append(label)
 for idx:int in SLOTS.size():
  var btn:=Button.new()
  var order:int=[10,0,5,6,2,1,4,7,3,8,11,9][idx]
  var x:int=20+(order%2)*96+(378 if order>=6 else 0)
  gear_button(btn,x,175+139*floori((order%6)/2.0),90,130,"")
  btn.add_theme_font_size_override("font_size",17)
  btn.pressed.connect(select_slot.bind(idx))
  rows.append(btn)
  var slot_text:=Label.new()
  btn.add_child(slot_text)
  slot_text.position=Vector2(0,73)
  slot_text.size=Vector2(90,52)
  slot_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  slot_text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  slot_text.mouse_filter=Control.MOUSE_FILTER_IGNORE
  slot_text.add_theme_font_size_override("font_size",15)
  slot_labels.append(slot_text)
  var value:=Label.new()
  btn.add_child(value)
  value.position=Vector2(0,94)
  value.size=Vector2(90,28)
  value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  value.add_theme_font_size_override("font_size",16)
  value.mouse_filter=Control.MOUSE_FILTER_IGNORE
  slot_values.append(value)
 gear_button(prev_btn,27,620,60,68,"<")
 gear_button(next_btn,517,620,60,68,">")
 prev_btn.pressed.connect(page_turn.bind(-1))
 next_btn.pressed.connect(page_turn.bind(1))
 for n:int in 10:
  var cell:=Button.new()
  gear_button(cell,32+110*(n%5),684+107*floori(n/5.0),102,98,"")
  cell.pressed.connect(open_item.bind(n))
  cells.append(cell)
  var line:=Label.new()
  line.position=Vector2(0,49)
  line.add_theme_constant_override("line_spacing",0)
  line.size=Vector2(102,23)
  line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  line.add_theme_font_size_override("font_size",16)
  line.mouse_filter=Control.MOUSE_FILTER_IGNORE
  cell.add_child(line)
  cell_labels.append(line)
  var amount:=Label.new()
  cell.add_child(amount)
  amount.position=Vector2(0,71)
  amount.size=Vector2(102,24)
  amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  amount.add_theme_font_size_override("font_size",17)
  amount.mouse_filter=Control.MOUSE_FILTER_IGNORE
  bag_values.append(amount)
 gear_button(sorter,29,905,186,72,"Sort")
 sorter.add_theme_font_size_override("font_size",17)
 sorter.pressed.connect(cycle_order)
 gear_button(tab,227,905,145,72,"Stats")
 gear_button(batch_open,384,905,191,72,"Salvage")
 finish_button(batch_open,"#482731","#dc895c")
 batch_open.pressed.connect(open_batch)
 tab.pressed.connect(toggle_stats)
 for slot:int in [0,10]:
  var option:=Button.new()
  gear_button(option,27 if slot==0 else 310,813,267,78,"")
  option.add_theme_font_size_override("font_size",16)
  option.pressed.connect(replace_ring.bind(slot))
  ring_options.append(option)
 gear_button(lock_btn,27,615,70,70,"")
 lock_btn.draw.connect(draw_item_lock)
 lock_btn.pressed.connect(toggle_lock)
 gear_label(detail,614,63,"#f9d398")
 detail.position.x=105
 detail.size.x=394
 detail.add_theme_font_size_override("font_size",19)
 detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 bag.add_child(comparison_scroll)
 comparison_scroll.position=Vector2(20,690)
 comparison_scroll.size=Vector2(564,94)
 comparison_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 comparison_scroll.add_child(compare)
 compare.custom_minimum_size=Vector2(542,88)
 compare.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 compare.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 compare.mouse_filter=Control.MOUSE_FILTER_IGNORE
 compare.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 compare.add_theme_font_size_override("font_size",16)
 gear_label(bag_info,905,82,"#edb9a8")
 bag_info.position.x=105
 bag_info.size.x=188
 bag_info.add_theme_font_size_override("font_size",17)
 gear_button(equip_btn,27,813,180,78,"")
 finish_button(equip_btn,"#154846","#54ad9d")
 equip_btn.pressed.connect(use_copy)
 gear_button(level_btn,217,813,360,78,"")
 finish_button(level_btn,"#553824","#cd985c")
 level_btn.pressed.connect(level_current)
 gear_button(salvage_btn,27,911,70,70,"")
 salvage_btn.draw.connect(draw_dismantle)
 gear_button(rank_btn,301,913,276,68,"")
 rank_btn.add_theme_font_size_override("font_size",17)
 rank_btn.pressed.connect(rank_up)
 rank_btn.draw.connect(draw_grade.bind(rank_btn))
 finish_button(salvage_btn,"#38232e","#915950")
 salvage_btn.pressed.connect(dismantle)
 gear_button(tree_button,34,907,261,62,"Fan Mastery")
 finish_button(tree_button,"#154846","#54ad9d")
 tree_button.pressed.connect(read_mastery)
 gear_button(recall,191,620,222,58,"Recall Fan")
 recall.pressed.connect(recall_weapon)
 bag.add_child(inventory_art)
 inventory_art.show_behind_parent=false
 inventory_art.size=bag.size
 inventory_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
 inventory_art.draw.connect(draw_case)
 build_sheet()
 bag.add_child(guide_panel)
 guide_panel.size=bag.size
 guide_panel.add_theme_stylebox_override("panel",style_box("#20182c","#d6a568"))
 guide_panel.visible=false
 guide_panel.add_child(help_text)
 help_text.position=Vector2(24,62)
 help_text.size=Vector2(556,600)
 help_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 help_text.add_theme_font_size_override("font_size",20)
 help_text.add_theme_color_override("font_color",Color("#f4d9af"))
 help_text.text="EQUIPMENT\n\nTap a bag item to compare and equip it.\nTap worn gear to remove or upgrade it.\n\nUPGRADES\n\nLevel: Shards + matching Scroll.\nRank: Cores only. From Mythic II, max level first.\nJewel   ·   Rings and necklace\nArmor   ·   Clothing and armor\nWeapon   ·   Spectral Fan\n\nLock prevents dismantling or removal.\nGray rows unlock by rank. I, II, III mark subranks.\n\nDISMANTLE\n\nThe hammer dismantles the item immediately.\nLevel costs refunded. Starter has no scrap value."
 var back:=Button.new()
 guide_panel.add_child(back)
 configure_button(back,Vector2(313,690),Vector2(243,78),"Back")
 var replay:=replay_btn
 guide_panel.add_child(replay)
 configure_button(replay,Vector2(48,690),Vector2(243,78),"Replay Bonding")
 finish_button(replay,"#543622","#efbb71")
 replay.pressed.connect(replay_bond)
 finish_button(back,"#154846","#54ad9d")
 back.pressed.connect(guide_panel.hide)

 practice_button=Button.new()
 guide_panel.add_child(practice_button)
 configure_button(practice_button,Vector2(48,795),Vector2(508,78),"Practice First Bond")
 finish_button(practice_button,"#154846","#54ad9d")
 practice_button.pressed.connect(practice_lesson)

var replay_btn:=Button.new()
var practice_button:Button
var practicing:=false
func practice_lesson() -> void:
 if first_hunt or not armed() or dead or opening:
  return
 practicing=not practicing
 liberated=false
 spark_flight=1.0
 if not practicing:
  crystal_hint()
 toggle_bag()

func show_gear_help() -> void:
 replay_btn.visible=not training
 practice_button.visible=not training and not first_hunt and armed()
 practice_button.text="End practice" if practicing else "Practice First Bond"
 guide_panel.visible=true

func level_current() -> void:
 level_item(chosen)

var bag_page:=0
var show_stats:=false
var cells:Array[Button]=[]
var slot_values:Array[Label]=[]
var bag_values:Array[Label]=[]
var cell_labels:Array[Label]=[]
var ring_options:Array[Button]=[]
var picking_ring:=false
var tab:=Button.new()
var inventory_close:=Button.new()

func page_turn(by:int) -> void:
 bag_page=clampi(bag_page+by,0,maxi(0,ceili(spares.size()/10.0)-1))
 refresh_inventory()

func toggle_stats() -> void:
 show_stats=not show_stats
 refresh_inventory()

func select_slot(i:int) -> void:
 chosen=i if i>=0 and i<SLOTS.size() and worn[i] and (chosen!=i or spare_index>=0) else -1
 spare_index=-1
 picking_ring=false
 show_stats=false
 refresh_inventory()

func open_item(n:int) -> void:
 var index:=bag_page*10+n
 if not can_edit() or index<0 or index>=spares.size():
  return
 spare_index=ordering[index]
 chosen=int(spares[spare_index][0])
 if chosen in [0,10]:
  chosen=0 if not worn[0] or worn[10] else 10
 picking_ring=false
 refresh_inventory()

func replace_ring(slot:int) -> void:
 if can_edit() and picking_ring and spare_index>=0 and slot in [0,10]:
  chosen=slot
  swap_in()

func swap_in() -> void:
 if protected_slot(chosen):return
 var item:Array=spares[spare_index]
 var kind:=int(item[0])
 if kind!=chosen and not (kind in [0,10] and chosen in [0,10]):
  return
 if worn[chosen]:
  spares[spare_index]=primary(chosen)
 else:
  spares.remove_at(spare_index)
 install(item,chosen)
 worn[chosen]=true
 if goal()==Goal.WATCH and watch_active:
  watch_gear=true
 finish_edit()

func finish_edit() -> void:
 apply_gear()
 select_slot(-1)
 save_progress()

func use_copy() -> void:
 if not can_edit() or chosen<0:
  return
 if spare_index<0:
  if protected_slot(chosen):return
  if worn[chosen]:
   spares.push_front(primary(chosen))
   bag_page=0
   worn[chosen]=false
   install([chosen,-1,1,0,0])
   finish_edit()
  return
 if chosen in [0,10] and worn[0] and worn[10]:
  picking_ring=true
  refresh_inventory()
  return
 swap_in()

func has_fan() -> bool:
 if worn[3] and styles[3]!=2:
  return true
 for item:Array in spares:
  if int(item[0])==3 and item_style(item)!=2:
   return true
 return false

func recall_weapon() -> void:
 if can_edit() and bonded and not has_fan():
  if worn[3]:
   spares.push_front([3,0,1,0,0,1,0])
  else:
   starter()
  select_slot(-1)
  save_progress()

# A batch is limited to copies already in the bag when the panel opens.
var batch_open:=Button.new()
var batch_panel:=Panel.new()
var batch_ranks:Array[Button]=[]
var batch_types:Array[Button]=[]
var batch_cutoff:=HSlider.new()
var batch_all_rp:Button
var batch_levels:Button
var batch_value:Label
var batch_count:Label
var batch_yield:Label
var batch_action:Button
var batch_last_id:=0
var batch_ids:Array[int]=[]
var batch_returns:Array[int]=[0,0,0,0]

func batch_button(x:int,y:int,width:int,h:int,caption:String,toggle:bool=false) -> Button:
 var btn:=Button.new()
 batch_panel.add_child(btn)
 configure_button(btn,Vector2(x,y),Vector2(width,h),caption)
 btn.toggle_mode=toggle
 btn.add_theme_font_size_override("font_size",18)
 finish_button(btn,"#292138","#675273")
 if toggle:
  btn.add_theme_stylebox_override("pressed",style_box("#154548","#62dacb"))
  btn.add_theme_stylebox_override("hover_pressed",style_box("#205254","#86ede2"))
  btn.add_theme_color_override("font_pressed_color",JADE)
  btn.pressed.connect(refresh_batch)
 return btn

func setup_batch() -> void:
 bag.add_child(batch_panel)
 batch_panel.size=bag.size
 batch_panel.add_theme_stylebox_override("panel",style_box("#181325","#d6a568"))
 batch_panel.hide()
 stats_label(batch_panel,Vector2(30,32),434,"S A L V A G E",GILT,26)
 batch_button(521,22,58,58,"×").pressed.connect(close_inventory_layer)
 stats_label(batch_panel,Vector2(30,99),310,"Select ranks",Color("#f6e8d2"),21)
 batch_button(350,90,104,51,"All").pressed.connect(batch_select.bind(true))
 batch_button(465,90,110,51,"Clear").pressed.connect(batch_select.bind(false))
 for i:int in 15:
  var btn:=batch_button(29+185*(i%3),153+58*floori(i/3.0),175,51,"     "+str(TIERS[i+1]),true)
  btn.set_meta("grade",i+1)
  btn.draw.connect(draw_grade.bind(btn))
  btn.add_theme_font_size_override("font_size",17)
  btn.add_theme_color_override("font_color",grade_tint(i+1,false,true))
  batch_ranks.append(btn)
 for i:int in 3:
  var btn:=batch_button(29+185*i,457,175,55,["Jewelry","Armor","Weapons"][i],true)
  batch_types.append(btn)
 batch_value=stats_label(batch_panel,Vector2(30,538),383,"",GILT,21)
 batch_all_rp=batch_button(420,529,154,51,"Any value",true)
 batch_panel.add_child(batch_cutoff)
 batch_cutoff.position=Vector2(39,590)
 batch_cutoff.size=Vector2(526,52)
 batch_cutoff.focus_mode=Control.FOCUS_NONE
 batch_cutoff.min_value=0
 batch_cutoff.max_value=100
 batch_cutoff.step=1
 var track:=style_box("#392947","#584665")
 track.set_content_margin_all(5)
 batch_cutoff.add_theme_stylebox_override("slider",track)
 batch_cutoff.add_theme_stylebox_override("grabber_area_highlight",style_box("#65e0d2","#77e2ce"))
 batch_cutoff.add_theme_stylebox_override("grabber_area",style_box("#56cbbd","#77e2ce"))
 batch_cutoff.value_changed.connect(func(_value:float) -> void:refresh_batch())
 batch_levels=batch_button(29,655,546,54,"Level 1 only",true)
 var summary:=Panel.new()
 batch_panel.add_child(summary)
 summary.position=Vector2(29,725)
 summary.size=Vector2(546,116)
 summary.add_theme_stylebox_override("panel",style_box("#211b30","#705538"))
 batch_count=stats_label(summary,Vector2(15,4),516,"",JADE,21)
 batch_yield=stats_label(summary,Vector2(15,42),516,"",Color("#eedfc9"),16)
 batch_yield.size.y=66
 batch_yield.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 stats_label(batch_panel,Vector2(30,848),550,"Equipped, locked and bound items are protected.",Color("#c7b9ce"),17)
 batch_action=batch_button(29,901,546,79,"Salvage")
 finish_button(batch_action,"#64332e","#eb9064")
 batch_action.add_theme_font_size_override("font_size",22)
 batch_action.pressed.connect(salvage_batch)

func batch_select(enabled:bool) -> void:
 for btn:Button in batch_ranks:btn.set_pressed_no_signal(enabled)
 refresh_batch()

var saved_ranks:=0
var saved_types:=7
var saved_cutoff:=30
var saved_any:=false
var saved_level_one:=true

func selected_mask(buttons:Array[Button]) -> int:
 var mask:=0
 for i:int in buttons.size():
  if buttons[i].button_pressed:mask|=1<<i
 return mask

func open_batch() -> void:
 if not can_edit() or chosen>=0 or show_stats or batch_panel.visible:return
 tag_items()
 batch_last_id=counter
 for i:int in batch_ranks.size():batch_ranks[i].set_pressed_no_signal((saved_ranks & (1<<i))!=0)
 for i:int in batch_types.size():batch_types[i].set_pressed_no_signal((saved_types & (1<<i))!=0)
 batch_all_rp.set_pressed_no_signal(saved_any)
 batch_levels.set_pressed_no_signal(saved_level_one)
 batch_cutoff.set_value_no_signal(saved_cutoff)
 batch_panel.show()
 refresh_batch()

func batch_matches(item:Array) -> bool:
 if stamp(item)<=0 or stamp(item)>batch_last_id or locked_item(item):return false
 if int(item[5])!=0 or item_style(item)==2:return false
 if not batch_ranks[tier(item)-1].button_pressed:return false
 if not batch_types[FAMILY[int(item[0])]].button_pressed:return false
 if batch_levels.button_pressed and int(item[2])!=1:return false
 return batch_all_rp.button_pressed or int(item[1])<int(batch_cutoff.value)

func refresh_batch() -> void:
 batch_cutoff.editable=not batch_all_rp.button_pressed
 batch_value.text="Resonance below %d%%"%int(batch_cutoff.value) if batch_cutoff.editable else "Any Resonance"
 batch_levels.text="Level 1 only" if batch_levels.button_pressed else "All levels · includes upgrades"
 batch_ids.clear()
 batch_returns.fill(0)
 for item:Array in spares:
  if not batch_matches(item):continue
  batch_ids.append(stamp(item))
  batch_returns[0]+=salvage_value(item)
  batch_returns[1+int(FAMILY[int(item[0])])]+=int(item[4])
 var rewards:=PackedStringArray()
 for i:int in 4:
  if batch_returns[i]>0:
   rewards.append("+%d %s"%[batch_returns[i],["Shards","Jewel Scrolls","Armor Scrolls","Weapon Scrolls"][i]])
 batch_count.text="%d selected   ·   All bag pages"%batch_ids.size()
 batch_yield.text="   ·   ".join(rewards) if not rewards.is_empty() else "Select ranks and adjust filters to preview returns."
 batch_action.disabled=batch_ids.is_empty() or not can_edit()
 batch_action.text="Salvage %d items"%batch_ids.size() if batch_ids.size()!=1 else "Salvage 1 item"
 if batch_ids.is_empty():batch_action.text="No matching items"
 if not can_edit():batch_action.text="Unavailable during combat"

func salvage_batch() -> void:
 if not batch_panel.visible or not can_edit() or batch_ids.is_empty():return
 var expected:=batch_ids.duplicate()
 var payout:=batch_returns.duplicate()
 refresh_batch()
 if expected!=batch_ids or payout!=batch_returns:return
 var kept:Array[Array]=[]
 for item:Array in spares:
  if not batch_matches(item):kept.append(item)
 saved_ranks=selected_mask(batch_ranks)
 saved_types=selected_mask(batch_types)
 saved_cutoff=int(batch_cutoff.value)
 saved_any=batch_all_rp.button_pressed
 saved_level_one=batch_levels.button_pressed
 spares=kept
 shards+=batch_returns[0]
 for i:int in 3:scrolls[i]+=batch_returns[i+1]
 batch_panel.hide()
 bag_page=0
 refresh_inventory()
 save_progress()

func close_inventory_layer() -> void:
 if batch_panel.visible:
  batch_panel.hide()
  refresh_inventory()
 elif picking_ring:
  picking_ring=false
  refresh_inventory()
 elif chosen>=0:select_slot(-1)
 else:toggle_bag()

func bag_keys(event:InputEvent) -> void:
 if event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE,KEY_I] and not event.echo:
  if event.keycode==KEY_ESCAPE and bag.visible:
   if guide_panel.visible:guide_panel.hide()
   elif reset_panel.visible:hide_reset()
   elif show_stats:toggle_stats()
   else:close_inventory_layer()
  else:toggle_bag()
func toggle_bag() -> void:
 if dead or opening:
  return
 if not bag.visible and blocked_shortcut(gear_open):return
 if (mastery_panel.is_visible_in_tree() or fan.book.ui.is_visible_in_tree()):
  close_tree()
 reset_panel.visible=false
 guide_panel.visible=false
 show_stats=false
 picking_ring=false
 chosen=-1
 spare_index=-1
 batch_panel.hide()
 bag.visible=not bag.visible
 arrow.visible=false
 distance_tag.visible=false
 if bag.visible:
  refresh_portrait()
  bag.grab_focus()
 update_nav()
 hero.finger=-1
 hero.stick=Vector2.ZERO
 hero.hud.queue_redraw()
 refresh_inventory()
func refresh_inventory() -> void:
 tag_items()
 sorter.text="↕   "+str(["Rank","Resonance","Newest"][sort_mode])
 sorter.visible=chosen<0 and not show_stats
 var amounts:Array[int]=[shards,scrolls[0],scrolls[1],scrolls[2]]
 for n:int in 4:
  material_labels[n].text=str(amounts[n])
 bag_page=clampi(bag_page,0,maxi(0,ceili(spares.size()/10.0)-1))
 for i:int in SLOTS.size():
  var btn:=rows[i]
  var equipped:bool=worn[i] and ranks[i]>=0
  var edge:String=RANK_COLORS[tiers[i]] if equipped else "#504052"
  slot_labels[i].text="Locked" if protected_slot(i) else ("Resonance" if equipped and i==3 else "")
  slot_labels[i].position.y=68 if equipped else 73
  slot_labels[i].size.y=26 if equipped else 52
  slot_labels[i].add_theme_color_override("font_color",Color("#f5ebdb" if equipped else "#ac9cad"))
  slot_values[i].position.y=94 if i==3 else 85
  slot_values[i].text="R%d · %d%%"%[tiers[i],ranks[i]] if equipped else ""
  slot_values[i].add_theme_color_override("font_color",Color(edge))
  finish_button(btn,RANK_FILLS[tiers[i]] if equipped else "#2a2135",edge)
  var frame:=btn.get_theme_stylebox("normal") as StyleBoxFlat
  if equipped:
   frame.set_border_width_all(3)
  btn.add_theme_stylebox_override("hover",frame)
  if not equipped:
   btn.add_theme_stylebox_override("pressed",frame)
 inventory_art.queue_redraw()
 sheet139.visible=chosen>=0
 var grid:=chosen<0 and not show_stats
 var pages:=maxi(1,ceili(spares.size()/10.0))
 prev_btn.visible=grid and pages>1
 next_btn.visible=prev_btn.visible
 prev_btn.disabled=bag_page==0
 next_btn.disabled=bag_page>=pages-1
 for n:int in cells.size():
  var index:=bag_page*10+n
  var cell:=cells[n]
  cell.visible=grid
  cell.disabled=index>=spares.size()
  if cell.disabled:finish_button(cell,"#201b2c","#40364e")
  if cell.disabled:
   cell_labels[n].text=""
   bag_values[n].text=""
  else:
   var entry:Array=spares[ordering[index]]
   var grade:int=tier(entry)
   var border:String=RANK_COLORS[grade]
   finish_button(cell,"#231d33",border)
   cell_labels[n].add_theme_color_override("font_color",Color(border))
   cell_labels[n].text=("Locked · " if locked_item(entry) else "")+"R%d"%grade
   bag_values[n].add_theme_color_override("font_color",Color(border))
   bag_values[n].text="%d%%"%entry[1]
 comparison_scroll.visible=chosen>=0
 bag_info.visible=chosen>=0 and not picking_ring
 title_label.text="I T E M" if chosen>=0 else "I N V E N T O R Y"
 inventory_close.tooltip_text="Back" if chosen>=0 else "Close inventory"
 for control:Button in [equip_btn,level_btn,salvage_btn,rank_btn]:
  control.visible=chosen>=0 and not picking_ring
 lock_btn.visible=chosen>=0 and not picking_ring
 for option:Button in ring_options:
  option.visible=picking_ring
 stats_panel.visible=show_stats
 if show_stats:refresh_stats_panel()
 tree_button.position=Vector2(32,907)
 tree_button.size.x=255
 tree_button.text="Fan Mastery   ·   Ready" if weapon_level>=2 and not fan.cascade_known else "Fan Mastery"
 if claws_on():
  tree_button.text="Claw Mastery"
 tree_button.visible=false
 batch_open.visible=grid
 tab.visible=grid
 tab.text="Stats"
 recall.visible=chosen<0 and bonded and not has_fan()
 if chosen<0:
  detail.add_theme_color_override("font_color",GILT)
  detail.text="%d / %d"%[bag_page+1,pages] if pages>1 else ""
  if recall.visible:
   detail.text=""
  compare.text=""
  bag_info.text=""
  return
 var item:=viewed()
 var family:int=FAMILY[chosen]
 var kind:String=FAMILIES[family]
 var lv:=int(item[2])
 var active:=worn[chosen] and spare_index<0
 var protected:=locked_item(item)
 lock_btn.tooltip_text="Unlock item" if protected else "Lock item"
 lock_btn.set_meta("locked",protected)
 lock_btn.queue_redraw()
 var blocked:=protected_slot(chosen)
 if spare_index>=0 and chosen in [0,10] and worn[0] and worn[10]:
  blocked=protected_slot(0) and protected_slot(10)
 equip_btn.disabled=blocked
 salvage_btn.disabled=protected or item_style(item)==2
 level_btn.disabled=true
 describe(item)
 detail.add_theme_color_override("font_color",GILT)
 compare.add_theme_color_override("font_color",JADE)
 equip_btn.text=("Locked" if active else "Slot locked") if blocked else ("Unequip" if active else "Equip")
 var grade:=tier(item)
 rank_btn.disabled=true
 rank_btn.text="Max Rank"
 rank_btn.set_meta("grade",0)
 rank_btn.queue_redraw()
 if grade<MAX_TIER:
  var fee:int=CORE_COST[grade]
  var needed:=required_level(grade)
  var payment:="%d / %d Cores"%[legacy_cores,fee]
  rank_btn.text="Rank Up\n"+("Lv.%d"%needed if lv<needed else payment)
  rank_btn.set_meta("grade",grade+1)
  rank_btn.queue_redraw()
  rank_btn.disabled=lv<needed or legacy_cores<fee
 if lv>=int(CAPS[grade]):
  level_btn.text="Max level" if grade==MAX_TIER else "Level capped · Rank Up"
 else:
  var price:int=shard_cost(lv-1)
  var qty:int=page_cost(lv-1)
  level_btn.disabled=shards<price or scrolls[family]<qty
  var preview:=item.duplicate()
  preview[2]=lv+1
  var change:=line_amount(preview,0)-line_amount(item,0)
  var caption:="Upgrade   +%s %s"%[amount_text(line_stat(item,0),change),ATTR[line_stat(item,0)]]
  level_btn.text=caption+"\n%d Shards   ·   %d %s Scrolls"%[price,qty,kind]
 salvage_btn.tooltip_text="Dismantle immediately"
 bag_info.text="+%d Shards"%salvage_value(item)
 if int(item[4])>0:
  bag_info.text+="\n+%d Scrolls"%item[4]
 if salvage_btn.disabled:
  bag_info.text="Locked" if protected else "Bound weapon"
  salvage_btn.tooltip_text=bag_info.text
 salvage_btn.queue_redraw()

func draw_item_lock() -> void:
 var closed:=bool(lock_btn.get_meta("locked",false))
 var ink:=GILT if closed else JADE
 var x:=35.0 if closed else 44.0
 lock_btn.draw_arc(Vector2(x,28),10,PI,TAU,24,ink,4,true)
 lock_btn.draw_line(Vector2(x-10,27),Vector2(x-10,36),ink,4,true)
 lock_btn.draw_line(Vector2(x+10,27),Vector2(x+10,36 if closed else 31),ink,4,true)
 var body:=StyleBoxFlat.new()
 body.bg_color=ink
 body.set_corner_radius_all(4)
 lock_btn.draw_style_box(body,Rect2(19,33,32,23))
 lock_btn.draw_circle(Vector2(35,42),4,INK)
 lock_btn.draw_line(Vector2(35,43),Vector2(35,50),INK,3,true)

func draw_dismantle() -> void:
 var ink:=Color("#817884") if salvage_btn.disabled else Color("#ffb296")
 salvage_btn.draw_line(Vector2(17,54),Vector2(40,27),ink,6,true)
 salvage_btn.draw_set_transform(Vector2(40,25),0.70)
 salvage_btn.draw_rect(Rect2(-15,-6,30,12),ink)
 salvage_btn.draw_rect(Rect2(12,-9,6,18),ink)
 salvage_btn.draw_rect(Rect2(-18,-8,5,16),ink)
 salvage_btn.draw_set_transform(Vector2.ZERO)
 for point:Vector2 in [Vector2(36,49),Vector2(47,54),Vector2(54,44)]:
  salvage_btn.draw_colored_polygon(PackedVector2Array([point+Vector2(-4,2),point+Vector2(0,-5),point+Vector2(4,3)]),ink)

var sheet139:=Panel.new()
var lines139:Array[Label]=[]
var suffix_scroll:=ScrollContainer.new()
var displayed_item:=-1
func grade_tint(grade:int,inactive:bool,for_text:bool=false) -> Color:
 var hue:=Color(RANK_COLORS[grade])
 if inactive:
  return Color("#938c9c") if for_text else hue.lerp(Color("#433951"),0.36)
 return hue.lightened(0.36) if for_text else hue

func rank_numeral(grade:int) -> String:
 var step:=grade-FAMILY_INDEX.find(FAMILY_INDEX[grade])
 return ["","I","II","III"][step]

func draw_grade(control:Control) -> void:
 var grade:=int(control.get_meta("grade",0))
 if grade<=0:return
 var inactive:=bool(control.get_meta("inactive",false))
 var tint:=grade_tint(grade,inactive)
 var p:=Vector2(14,control.size.y*0.5)
 if control==rank_btn:p=Vector2(67,22)
 var numeral:=rank_numeral(grade)
 if not numeral.is_empty():
  var badge:=PackedVector2Array()
  for i:int in 8:
   badge.append(p+Vector2.RIGHT.rotated(PI/8.0+i*PI/4.0)*15.0)
  control.draw_colored_polygon(badge,tint.lightened(0.16))
  badge.append(badge[0])
  control.draw_polyline(badge,tint.lightened(0.42),1.2,true)
  var font:=ThemeDB.fallback_font
  var baseline:=(font.get_ascent(17)-font.get_descent(17))*0.5
  control.draw_string(font,p+Vector2(-14,baseline),numeral,HORIZONTAL_ALIGNMENT_CENTER,28,17,Color("#140f22"))
  return
 var diamond:=PackedVector2Array([p+Vector2(0,-10),p+Vector2(8,0),p+Vector2(0,10),p+Vector2(-8,0)])
 control.draw_colored_polygon(diamond,tint)
 control.draw_colored_polygon(PackedVector2Array([diamond[0],diamond[1],diamond[3]]),tint.lightened(0.18))
func draw_resonance() -> void:
 var line:=lines139[3]
 var progress:=clampf(float(line.get_meta("resonance",0))/100.0,0.0,1.0)
 var start:=Vector2(222,17)
 var span:=Vector2(289,0)
 line.draw_line(start,start+span,Color("#493d51"),6.0,true)
 if progress>0.0:line.draw_line(start,start+span*progress,JADE,6.0,true)

var suffix_ranges:Array[Label]=[]
func build_sheet() -> void:
 bag.add_child(sheet139)
 sheet139.position=Vector2(26,171)
 sheet139.size=Vector2(552,421)
 sheet139.add_theme_stylebox_override("panel",style_box("#201b30","#927251"))
 sheet139.hide()
 sheet139.add_child(suffix_scroll)
 suffix_scroll.position=Vector2(14,138)
 suffix_scroll.size=Vector2(526,274)
 suffix_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 var rows:=VBoxContainer.new()
 rows.add_theme_constant_override("separation",0)
 suffix_scroll.add_child(rows)
 for j:int in 20:
  var label:=Label.new()
  if j<4:
   sheet139.add_child(label)
   label.position=Vector2(14,4+33*j)
   label.size=Vector2(524,33)
  else:
   rows.add_child(label)
   label.custom_minimum_size=Vector2(502,34)
  label.clip_text=true
  label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  label.add_theme_font_size_override("font_size",20)
  label.mouse_filter=Control.MOUSE_FILTER_IGNORE
  if j==0 or j>=4:label.draw.connect(draw_grade.bind(label))
  if j==3:label.draw.connect(draw_resonance)
  if j>=4 and j<=17:
   var limits:=Label.new()
   label.add_child(limits)
   limits.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
   limits.offset_left=-140
   limits.offset_right=-5
   limits.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
   limits.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
   limits.mouse_filter=Control.MOUSE_FILTER_IGNORE
   limits.add_theme_font_size_override("font_size",16)
   suffix_ranges.append(limits)
  lines139.append(label)
func amount_text(stat:int,value:float) -> String:
 var shown:=String.num(value,2)
 if value!=0.0 and absf(value)<0.005:shown=String.num(value,3)
 if shown.contains("."):shown=shown.rstrip("0").trim_suffix(".")
 return shown+("%" if stat<6 or stat in [7,8,10,11,12,15,16,17,AREA_STAT,RANGE_STAT] else "")
func describe(item:Array) -> void:
 var old:=modifiers(primary(chosen))
 var score:=modifiers(item)
 var active:=spare_index<0
 var grade:=tier(item)
 var face:=piece_title(int(item[0]),item_style(item))
 lines139[0].add_theme_font_size_override("font_size",19)
 lines139[0].set_meta("grade",grade)
 lines139[0].text="           "+face+"    ·    Lv.%d / %d"%[item[2],CAPS[grade]]
 lines139[0].add_theme_color_override("font_color",Color("#fff0cf"))
 lines139[0].queue_redraw()
 var basis:=fixed_values(item)
 var attrs:=PackedStringArray()
 for n:int in range(1,ATTR.size()):
  if basis[n]>0:
   attrs.append(str(ATTR[n])+" +"+amount_text(n,basis[n]))
 for j:int in [1,2]:
  lines139[j].add_theme_font_size_override("font_size",17)
  lines139[j].text="    ".join(attrs.slice(2*(j-1),2*j))
  lines139[j].add_theme_color_override("font_color",Color("#fff0cf"))
 if int(item[0])==3:
  var is_fan:=item_style(item)!=2
  var base_chance:=FAN_CRIT_BASE if is_fan else CLAWS_CRIT_BASE
  var intrinsic:="Base Crit %s"%stat_percent(base_chance)
  if is_fan:
   intrinsic="Base Blades %d    ·    "%fan.book.BASE_BLADES+intrinsic
  lines139[2].text=intrinsic
 if displayed_item!=stamp(item):
  displayed_item=stamp(item)
  suffix_scroll.scroll_vertical=0
  comparison_scroll.scroll_vertical=0
 lines139[3].text="Resonance  %d%%"%item[1]
 lines139[3].set_meta("resonance",item[1])
 lines139[3].queue_redraw()
 lines139[3].add_theme_color_override("font_color",GILT)
 for row:int in range(1,15):
  var label:=lines139[3+row]
  var stat:=line_stat(item,row)
  var locked:=row>=grade
  label.set_meta("grade",row+1)
  label.set_meta("inactive",locked)
  label.text="            %s    +%s"%[ATTR[stat],amount_text(stat,line_amount(item,row))]
  var limits:=suffix_ranges[row-1]
  var ceiling:=item_ceiling(item,row)
  limits.text="(%s – %s)"%[amount_text(stat,resonance_value(ceiling,0)),amount_text(stat,ceiling)]
  limits.add_theme_color_override("font_color",Color("#90889c") if locked else Color("#c1b5ca"))
  label.custom_minimum_size.y=36
  label.add_theme_font_size_override("font_size",18)
  label.add_theme_color_override("font_color",grade_tint(row+1,locked,true))
  label.queue_redraw()
 var unused:=11 if fan.melee or claws_on() else 10
 lines139[18].text="Inactive in this style   ·   "+str(ATTR[unused]) if score[unused]>0 else ""
 lines139[19].text="After armor · 30% cap" if score[7]>0 else ""
 var fan_item:=int(item[0])==3 and item_style(item)!=2
 lines139[19].set_meta("grade",3 if fan_item else 0)
 lines139[19].set_meta("inactive",grade<3)
 if fan_item:lines139[19].text="            +2 blades"
 lines139[19].add_theme_color_override("font_color",grade_tint(3,grade<3,true) if fan_item else GILT)
 lines139[19].queue_redraw()
 for j:int in [18,19]:lines139[j].visible=not lines139[j].text.is_empty()
 detail.text="Equipped" if active else ("Compare" if worn[chosen] else str(SLOTS[chosen]))
 if chosen in [0,10] and worn[0] and worn[10] and not active:
  detail.text="Choose a ring" if picking_ring else "Compare both rings"
  for i:int in 2:
   var slot:=i*10
   ring_options[i].disabled=protected_slot(slot)
   ring_options[i].text=("Locked " if protected_slot(slot) else "Replace ")+str(SLOTS[slot])+"\n"+piece_title(types[slot],styles[slot])
  compare.text="I   "+ring_line(0)+"\nII   "+ring_line(10)
  return
 var summary:=PackedStringArray()
 if chosen==3:
  var extra:=blade_suffix(item)-(0 if active else blade_suffix(primary(3)))
  if extra!=0:summary.append("Blades %+d"%extra)
 for j:int in range(1,ATTR.size()):
  var change:=snappedf(score[j]-old[j],0.001)
  if (active and score[j]>0) or (not active and change!=0):
   var value:=score[j] if active else change
   summary.append(str(ATTR[j])+" "+("+" if value>0 else "")+amount_text(j,value))
 compare.text=""
 compare.add_theme_font_size_override("font_size",16)
 for j:int in summary.size():
  compare.text+=("\n" if j>0 and j%3==0 else ("   " if j>0 else ""))+summary[j]
 if summary.is_empty():compare.text="No stat change"
func ring_line(slot:int) -> String:
 var parts:=PackedStringArray()
 var item:=primary(slot)
 var values:=modifiers(item)
 for stat:int in range(1,ATTR.size()):
  if values[stat]>0:parts.append(str(ATTR[stat])+" "+amount_text(stat,values[stat]))
 return "  ".join(parts)
var arrow:=Polygon2D.new()
var distance_tag:=Label.new()
var tracked:Node3D
var target_height:=0.0
func setup_guide() -> void:
 arrow.polygon=PackedVector2Array([Vector2(0,22),Vector2(-20,-15),Vector2(0,-8),Vector2(20,-15)])
 arrow.scale=Vector2.ONE*0.86
 arrow.color=Color("#50decb")
 var outline:=Line2D.new()
 outline.points=arrow.polygon
 outline.closed=true
 outline.width=5.5
 outline.default_color=Color("#072331")
 outline.joint_mode=Line2D.LINE_JOINT_ROUND
 outline.antialiased=true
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
 match goal():
  Goal.EQUIP,Goal.FINISHED: return null
  Goal.BOND:
   target_height=1.45
   return spark if liberated else (pack[3] if pack[3].hp>0 else null)
  Goal.CACHE: return cache
  Goal.CROWN:
   target_height=1.85
   return pack[8] if pack[8].hp>0 else null
  Goal.WEST: return stars[0]
  Goal.SOUTH: return stars[1]
  Goal.TRAIL: return chest
  Goal.RIDGE: return relic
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
 if bag.visible or (mastery_panel.is_visible_in_tree() or fan.book.ui.is_visible_in_tree()) or opening or dead:
  objective.hide()
  return
 objective.visible=not objective.text.is_empty() and goal()!=Goal.FINISHED
 tracked=target_for_quest()
 if tracked==null:
  if goal()==Goal.EQUIP or (goal()==Goal.WATCH and watch_active and not watch_gear and ranks.max()>=0):
   arrow.visible=true
   arrow.position=gear_open.position+Vector2(56,-29)
   arrow.rotation=0
  return
 var goal:Vector3=tracked.global_position
 var screen:Vector2=camera.unproject_position(goal+UP*target_height)
 var center:=Vector2(360,640)
 var delta_screen:=screen-center
 var edge:float=maxf(absf(delta_screen.x)/314.0,absf(delta_screen.y)/443.0)
 arrow.visible=true
 if edge<=1.0:
  arrow.position=screen-Vector2(0,31+3*sin(wind_time*3))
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
 guide_panel.add_child(reset)
 configure_button(reset,Vector2(182,915),Vector2(240,66),"Reset progress")
 finish_button(reset,"#41232c","#a06956")
 reset.pressed.connect(show_reset)
 bag.add_child(reset_panel)
 reset_panel.position=Vector2.ZERO
 reset_panel.size=bag.size
 reset_panel.add_theme_stylebox_override("panel",style_box("#221927","#d7a065"))
 var warning:=Label.new()
 reset_panel.add_child(warning)
 warning.position=Vector2(16,130)
 warning.size=Vector2(572,185)
 warning.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 warning.add_theme_font_size_override("font_size",23)
 warning.text="Restart the tutorial?\n\nReset this device’s quests, gear, Shards, levels,\nweapon XP and course records.\nThis clears your current save."
 var cancel:=Button.new()
 var confirm:=Button.new()
 reset_panel.add_child(cancel)
 reset_panel.add_child(confirm)
 configure_button(cancel,Vector2(62,349),Vector2(480,74),"Cancel")
 configure_button(confirm,Vector2(62,451),Vector2(480,74),"Confirm reset & restart")
 confirm.add_theme_color_override("font_color",Color("#ffac89"))
 cancel.pressed.connect(hide_reset)
 confirm.pressed.connect(reset_game)
 reset_panel.visible=false

func show_reset() -> void:
 refresh_inventory()
 guide_panel.visible=false
 reset_panel.visible=true
 bag.grab_focus()

func hide_reset() -> void:
 reset_panel.visible=false

func reset_game() -> void:
 if not bag.visible or not reset_panel.visible:
  return
 var fresh:=ConfigFile.new()
 fresh.set_value("tutorial","fresh",true)
 if not write_slot(fresh):
  (reset_panel.get_child(0) as Label).text="Reset cancelled. Check storage or reload.\nAnother tab may have saved newer progress."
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
var veil:=ColorRect.new()
var death_title:=Label.new()
var revive:=Button.new()
var orb:=Control.new()

var hp_lens:=ShaderMaterial.new()
func setup_vitals() -> void:
 add_child(orb)
 orb.position=Vector2(133,1164)
 var glass:=ColorRect.new()
 glass.position=Vector2(-88,-88)
 glass.size=Vector2(176,176)
 glass.mouse_filter=Control.MOUSE_FILTER_IGNORE
 glass.show_behind_parent=true
 hp_lens.shader=preload("res://vital_glass.gdshader")
 glass.material=hp_lens
 orb.add_child(glass)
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

func level_seal(at:Vector2,side:int,value:int,ink:Color) -> void:
 var outline:=PackedVector2Array()
 for p:Vector2 in [Vector2(-32,-20),Vector2(0,-32),Vector2(32,-20),Vector2(30,15),Vector2(0,32),Vector2(-30,15),Vector2(-32,-20)]:
  outline.append(p+at)
 orb.draw_colored_polygon(outline.slice(0,6),Color("#191528"))
 orb.draw_polyline(outline,Color("#161121"),8,true)
 orb.draw_polyline(outline,ink,2.4,true)
 var center:=at+Vector2(0,-5)
 if side>0:
  # Hood and face opening match the Soul Vessel.
  orb.draw_colored_polygon(PackedVector2Array([center+Vector2(-13,0),center+Vector2(-10,-13),center+Vector2(0,-19),center+Vector2(10,-13),center+Vector2(13,0),center+Vector2(7,-3),center+Vector2(0,-11),center+Vector2(-7,-3)]),ink)
  orb.draw_line(center+Vector2(-6,-1),center+Vector2(6,-1),ink,2,true)
 elif not armed():
  orb.draw_arc(center+Vector2(0,-8),7,0,TAU,24,ink,2,true)
  orb.draw_line(center+Vector2(-5,-3),center+Vector2(5,-13),ink,2,true)
 elif claws_on():
  for x:int in [-8,0,8]:
   var base:=center+Vector2(x-4,0)
   var tip:=center+Vector2(x+5,-20+absf(x)*0.5)
   orb.draw_colored_polygon(PackedVector2Array([base,base+Vector2(-1,-8),tip,base+Vector2(4,-7)]),ink)
 else:
  for i:int in range(-2,3):
   var ray:=Vector2.UP.rotated(i*0.55)
   orb.draw_line(center+ray*6,center+ray*(19-abs(i)*1.5),ink,3,true)
  orb.draw_circle(center,3.4,ink)
 orb.draw_string(ThemeDB.fallback_font,at+Vector2(-29,20),str(value) if value>0 else "—",HORIZONTAL_ALIGNMENT_CENTER,58,24,Color("#fff7dc"))

func draw_vitals() -> void:
 var c:=Vector2.ZERO
 var ratio:=clampf(float(health)/health_limit,0,1)
 hp_lens.set_shader_parameter("fill",ratio)
 var font:=ThemeDB.fallback_font
 for side:int in [-1,1]:
  var xp:=float(player_xp)/hero_cost()
  var lv:=player_level
  var tint:=Color("#ffbe55")
  if side<0:
   tint=Color("#56dfff") if armed() else Color("#837f90")
   lv=(claws.level if claws_on() else weapon_level) if armed() else 0
   xp=(float(claws.xp)/claws.cost() if claws_on() else float(weapon_xp)/fan_cost()) if armed() else 0.0
  var base:=0.49 if side>0 else PI-0.49
  var end:=base-side*1.94
  var pos:=lerpf(base,end,clampf(xp,0,1))
  orb.draw_arc(c,93,base,end,64,Color("#161326"),19,true)
  orb.draw_arc(c,93,base,end,64,tint.darkened(0.68),12,true)
  if xp>0:
   orb.draw_arc(c,93,base,pos,64,tint,10,true)
   orb.draw_arc(c,95,base,pos,64,tint.lightened(0.62),2,true)
   orb.draw_circle(Vector2.from_angle(pos)*93,4.0,Color("#fff7d6"))
  orb.draw_circle(Vector2.from_angle(end)*93,3.2,tint)
  level_seal(Vector2(side*83,68),side,lv,tint)
 for i:int in 2:
  var caption:=str(health) if i==0 else str(health_limit)
  var at:=Vector2(-64,0 if i==0 else 32)
  var size:=mini(34,floori(170.0/maxi(1,caption.length()))) if i==0 else 22
  orb.draw_string_outline(font,at,caption,HORIZONTAL_ALIGNMENT_CENTER,128,size,5,Color("#410b24"))
  orb.draw_string(font,at,caption,HORIZONTAL_ALIGNMENT_CENTER,128,size,Color.WHITE if i==0 else Color("#ffdfbd"))
 orb.draw_line(Vector2(-32,8),Vector2(32,8),Color("#ffcf98"),2,true)

func defeat() -> void:
 if dead:
  return
 dead=true
 objective.hide()
 fan.book.ui.hide()
 bag.visible=false
 mastery_panel.visible=false
 update_nav()
 claws.reset()
 fan.clear_cascade()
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
    if gem.has_meta("page"):
     grant_scroll(int(gem.get_meta("page")))
    if gem.has_meta("gear"):
     collect_item(int(gem.get_meta("gear")),int(gem.get_meta("rank")),int(gem.get_meta("style",0)),int(gem.get_meta("tier",1)))
     if gem.has_meta("page"):
      notice.text+="   +1 %s Scroll"%FAMILIES[int(gem.get_meta("page"))]
    gem.queue_free()
    drops.remove_at(j)
    save_progress()

# Kindred Bonding uses an isolated courtyard, outside the combat map.
const RITUAL:=Vector3(80,0,0)
var pilgrim:=Node3D.new()
var haven:=Node3D.new()
var bonded:=false
var opening:=false
var opening_time:=0.0
var discovery_time:=-1.0
var ritual_ui:=Control.new()
var story_card:=Panel.new()
var story_text:=Label.new()
var story_button:=Button.new()
var master_button:=Button.new()
var choose_button:=Button.new()
var story_heading:=Label.new()
var focus_model:=Node3D.new()
var reading:=false
var sparks:Array[Node3D]=[]
const FanPreview:=preload("res://spectral_fan.gd")
var sample:FanPreview
var replaying:=false
var saved_position:=Vector3.ZERO
var saved_yaw:=0.0
var saved_recent:Array[Vector3]=[]
var saved_view:=Vector3.ZERO
var ripple:Node3D
var soul_light:=OmniLight3D.new()

func armed() -> bool:
 return bonded and worn[3] and ranks[3]>=0

func starter() -> void:
 if ranks[3]<0:
  install([3,0,1,0,0,1])
 worn[3]=true
 apply_gear()

func prop(tint:String,at:Vector3,dimensions:Vector3,parent:Node3D,tilt:float=0.0) -> void:
 shape("box",tint,at,dimensions,Vector3(0,tilt,0),parent)

func exhibit(at:Vector3,yaw:float) -> Node3D:
 var mount:=Node3D.new()
 haven.add_child(mount)
 mount.position=at+UP*0.22
 mount.rotation.y=yaw
 mount.scale=Vector3.ONE*0.79
 return mount

func lay_relics() -> void:
 var scythe:=exhibit(Vector3(-3,0,-1.25),0.58)
 prop(DARK,Vector3.ZERO,Vector3(0.12,0.12,2.64),scythe)
 for z:float in [-1.24,-0.44,0.44,1.24]:
  prop(GOLD,Vector3(0,0,z),Vector3(0.17,0.16,0.18),scythe)
 for j:int in 11:
  var a:=j*0.145
  prop("#c2d1ed",Vector3(1.42*sin(a)-0.13,0,-1.31*cos(a)),Vector3(0.27,0.1,0.4-j*0.033),scythe,-a)
  prop(GOLD,Vector3(1.52*sin(a)-0.13,0.04,-1.48*cos(a)),Vector3(0.26,0.09,0.06),scythe,-a)
 var staff:=exhibit(Vector3(2.94,0,-1.22),-0.57)
 prop(GOLD,Vector3.ZERO,Vector3(0.14,0.11,2.62),staff)
 prop("#594575",Vector3.ZERO,Vector3(0.18,0.15,1.22),staff)
 shape("ring",GOLD,Vector3(0,0,-1.36),Vector3.ONE*0.94,Vector3.ZERO,staff)
 shape("orb","#dfacff",Vector3(0,0.09,-1.36),Vector3.ONE*0.48,Vector3.ZERO,staff)
 for sign_x:float in [-1.0,1.0]:
  var pistol:=exhibit(Vector3(3.37+sign_x*0.35,0,1.49),0.19*sign_x)
  prop(DARK,Vector3.ZERO,Vector3(0.36,0.29,1.32),pistol)
  prop(GOLD,Vector3(0,0.15,-0.07),Vector3(0.15,0.09,1.3),pistol)
  prop("#64333a",Vector3(0.19*sign_x,0,0.78),Vector3(0.29,0.25,0.7),pistol,0.58*sign_x)
  var glove:=exhibit(Vector3(-3.36+sign_x*0.33,0,1.59),0.18*sign_x)
  prop(DARK,Vector3(0,0,0.35),Vector3(0.62,0.24,0.72),glove)
  prop(GOLD,Vector3(0,0.13,0.33),Vector3(0.65,0.06,0.16),glove)
  for digit:int in [-1,0,1]:
   shape("cone","#d8f6ff",Vector3(digit*0.21,0,-0.49),Vector3(0.20,1.17,0.19),Vector3(-PI/2,0,0),glove)
 haven.add_child(focus_model)
 sample=FanPreview.new()
 ripple=shape("ring",LIGHT,UP*0.15,Vector3.ONE,Vector3.ZERO,haven)
 focus_model.add_child(soul_light)
 soul_light.light_color=Color("#43efff")
 soul_light.omni_range=3.1
 soul_light.shadow_enabled=false
 focus_model.add_child(sample)
 var none:Array[Sentinel]=[]
 sample.tick(0.4,Vector3.ZERO,none,false)
 sample.position=-sample.hinge.position
 focus_model.position=Vector3(0,0.3,0.8)
 focus_model.rotation.x=-0.6
 focus_model.scale=Vector3.ONE*1.12

func build_haven() -> void:
 add_child(haven)
 haven.position=RITUAL
 shape("disc",STONE,Vector3(0,-0.54,1.5),Vector3(18,1,18),Vector3.ZERO,haven)
 for size:float in [17.7,16.9,10.8,5.36]:
  shape("ring",GOLD,Vector3(0,0,1.5),Vector3(size,0.65,size),Vector3.ZERO,haven)
 shape("disc",DARK,Vector3(0,0.04,0),Vector3(4.7,0.12,4.7),Vector3.ZERO,haven)
 for size:float in [4.8,4.15,3.85]:
  shape("ring",GOLD,Vector3(0,0.11,0),Vector3(size,0.35,size),Vector3.ZERO,haven)
 for n:int in 24:
  var a:=TAU*n/24
  var axis:=Vector3(sin(a),0,cos(a))
  prop(GOLD,axis*1.8+UP*0.12,Vector3(0.055,0.04,0.32 if n%3==0 else 0.14),haven,a)
  if n%2==0:
   prop("#b98954",axis*5.54+Vector3(0,0,1.5),Vector3(0.30,0.04,0.30),haven,a+PI/4)
  sparks.append(shape("orb",LIGHT if n%2 else "#ffed86",axis*2.3,Vector3.ONE*0.059,Vector3.ZERO,haven))
 for side_x:float in [-1.0,1.0]:
  for z:float in [-3.8,0.0,4.0,7.0]:
   var p:=Vector3(side_x*(4.55 if z!=0 else 5.34),0,z)
   shape("disc",DARK,p+UP*0.25,Vector3(1.1,0.55,1.1),Vector3.ZERO,haven)
   shape("disc",GOLD,p+UP*0.58,Vector3(1.16,0.14,1.16),Vector3.ZERO,haven)
   shape("cone",LIGHT,p+UP*1.15,Vector3(0.51,1.06,0.51),Vector3.ZERO,haven)
   for k:int in 7:
    var leaf:=p+Vector3(side_x*(0.38+0.44*sin(k*3.9)),0.24,cos(k*1.9))
    shape("rock","#c83845" if k%2 else "#fa7341",leaf,Vector3(0.8,0.7,0.86),Vector3(0,k,0.33),haven)
 for j:int in 3:
  shape("ring",GOLD if j!=1 else LIGHT,Vector3(0,1.75,-4.7),Vector3.ONE*(3.8-j*0.45),Vector3(PI/2,0,0),haven)
 lay_relics()
var first_hunt:=true
var examined:=false
func replay_bond() -> void:
 if training:return
 if not bonded or opening or dead or hero.airborne:
  return
 saved_position=hero.position
 saved_yaw=hero.facing
 saved_recent.assign(hero.recent)
 saved_view=camera.framing
 replaying=true
 toggle_bag()
 begin_bond()

func begin_bond() -> void:
 spark.visible=false
 opening=true
 update_nav()
 cache.visible=false
 claws.visible=false
 opening_time=0.0
 discovery_time=-1.0
 examined=false
 reading=false
 fan.visible=false
 if ritual_ui.is_inside_tree():
  ritual_ui.visible=true
  haven.visible=true
  story_card.visible=false
  mastery_panel.visible=false
  story_button.visible=false
  choose_button.visible=false
  master_button.visible=false
  story_text.add_theme_font_size_override("font_size",23)
  story_heading.text="K I N D R E D   B O N D I N G\nApproach the fallen weapons"
  sample.rotor_angle=0
  sample.time_alive=0
 for guard:Sentinel in pack:
  guard.visible=false
 pilgrim.position=RITUAL
 hero.position=Vector3(0,0.05,6.6)
 hero.ground_velocity=Vector2.ZERO
 hero.facing=0.0
 hero.body.rotation.y=0.0
 var built:=ritual_ui.is_inside_tree()
 if not built:
  build_haven()
 for hud_node:CanvasItem in [orb,gear_open,objective,notice,arrow,distance_tag]:
  hud_node.visible=false
 if built:
  choose_button.text="Return"
  opening_frame(0.0)
  return
 add_child(ritual_ui)
 ritual_ui.size=Vector2(720,1280)
 ritual_ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ritual_ui.add_child(story_heading)
 story_heading.position=Vector2(0,74)
 story_heading.size=Vector2(720,108)
 story_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 story_heading.add_theme_font_size_override("font_size",27)
 story_heading.add_theme_constant_override("outline_size",8)
 story_heading.add_theme_color_override("font_color",Color("#ffe5ab"))
 story_heading.text="K I N D R E D   B O N D I N G\nApproach the fallen weapons"
 ritual_ui.add_child(story_card)
 story_card.position=Vector2(36,750)
 story_card.size=Vector2(648,462)
 story_card.add_theme_stylebox_override("panel",style_box("#1c1428f8","#d8a454"))
 story_card.visible=false
 story_card.add_child(story_text)
 story_text.position=Vector2(10,21)
 story_text.size=Vector2(628,233)
 story_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 story_text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 story_text.add_theme_color_override("font_color",Color("#fff0cf"))
 story_text.add_theme_font_size_override("font_size",23)
 for btn:Button in [story_button,master_button,choose_button]:
  story_card.add_child(btn)
  btn.visible=false
 configure_button(story_button,Vector2(44,302),Vector2(560,90),"Spectral Fan")
 configure_button(master_button,Vector2(44,261),Vector2(560,72),"Mastery")
 configure_button(choose_button,Vector2(44,349),Vector2(560,82),"Return" if replaying else "Select this weapon")
 finish_button(story_button,"#4b3128","#edc685")
 finish_button(master_button,"#332339","#bc945b")
 finish_button(choose_button,"#164844","#6fdacc")
 story_button.pressed.connect(inspect_fan)
 master_button.pressed.connect(read_mastery)
 choose_button.pressed.connect(make_bond)
 opening_frame(0.0)

func opening_frame(dt:float) -> void:
 opening_time+=dt
 var t:=0.0
 if discovery_time>=0:
  discovery_time+=dt
  t=smoothstep(0.15,2.65,discovery_time)
  if discovery_time>=2.55 and not reading:
   story_card.visible=true
  if not examined:
   story_text.text="When the sky gate broke, five weapons fell here.\nTheir wielders vanished in the crossing."
   if discovery_time>3.8:
    story_text.text+="\n\nEach carries a will of its own.\nThe fan turns toward you."
   story_button.visible=discovery_time>4.4
 var age:=maxf(0.0,discovery_time)
 var wake:=smoothstep(0.0,0.6,age)
 var shake:=sample.wake_shake(age)
 var lift:=smoothstep(0.81,1.67,age)
 var seek:=smoothstep(1.19,2.41,age)
 var settle:=smoothstep(2.39,3.52,age)
 var bow:=seek-settle
 var side:float=-1.0 if hero.position.x<0 else 1.0
 var breathe:=lift*sin(age*2.45+0.24*sin(age*1.1))
 var sway:=settle*sin(age*1.64)
 var follow:=hero.position.x*0.39*seek
 sample.present(dt,age)
 focus_model.position=Vector3(follow+side*(0.61*sin(PI*seek)+0.12*sway),0.30+1.18*lift-0.44*bow+0.12*breathe,0.63+1.17*seek-0.79*settle+0.08*sway)
 focus_model.rotation=Vector3(-0.61+0.25*lift-0.38*bow+0.035*breathe,0.15*hero.position.x*lift+0.18*sway,side*(0.23*sin(TAU*seek)-0.11*bow+0.045*breathe))
 focus_model.position.y+=0.105*smoothstep(0.1,0.4,age)*(1.0-lift)
 focus_model.rotation.z+=0.205*shake
 focus_model.rotation.y+=0.14*sample.wake_shake(age-0.055)
 focus_model.scale=Vector3.ONE*(1.12+0.40*lift+0.025*breathe)
 soul_light.light_energy=wake*(1.1+0.38*breathe+1.7*bow)
 var wave:=smoothstep(0.24,1.55,age)
 ripple.visible=wave>0.0 and wave<1.0
 ripple.scale=Vector3(0.11+4.2*wave,0.18,0.11+4.2*wave)
 for i:int in sparks.size():
  var angle:=i*TAU/24.0+age*0.62
  var radius:=2.29-1.96*sin(PI*lift)
  sparks[i].position=Vector3(cos(angle)*radius,0.24+fposmod(age*0.47+i*0.67,1.0)*(0.55+t*1.9),sin(angle)*radius)+focus_model.position*(1.0-radius/2.29)
  sparks[i].visible=wake>0.0
 camera.span=lerpf(21.0,12.0,t)
 camera.framing=Vector3.ZERO
 camera.frame(RITUAL+(hero.position*0.55).lerp(Vector3(hero.position.x*0.52,0,2.25),t))

func ritual_walk() -> void:
 if discovery_time>=0:
  return
 hero.position.x=clampf(hero.position.x,-3.4,3.4)
 hero.position.z=clampf(hero.position.z,2.85,7.25)
 if Vector2(hero.position.x,hero.position.z-0.63).length()<=2.66:
  discovery_time=0.0
  hero.stick=Vector2.ZERO
  hero.ground_velocity=Vector2.ZERO
  hero.finger=-1
  hero.hud.queue_redraw()
  hero.stride=0
  hero.facing=atan2(hero.position.x,hero.position.z-0.63)
  hero.body.rotation.y=hero.facing
  hero.set_physics_process(false)
  hero.set_process_input(false)
  story_heading.text="K I N D R E D   B O N D I N G"

func inspect_fan() -> void:
 examined=true
 story_text.add_theme_font_size_override("font_size",23)
 story_button.visible=false
 master_button.visible=true
 choose_button.visible=true
 story_heading.text="S P E C T R A L   F A N"
 story_text.text="Hybrid   ·   Melee & Ranged\n\nThe fan chooses its own targets.\nTwelve blades stir. Three will bond with you.\nAwaken more as your bond grows."
 master_button.text="Mastery"
 reading=false

var tree_button:=Button.new()
var unlock:=Button.new()
var tree_back:=Button.new()
var mastery_panel:=Panel.new()
var skill_nodes:Array[Button]=[]
var skill_note:=Label.new()
var skill_title:=Label.new()
const SKILLS:=["Blade Swarm","Lightning Storm","Fan Bond","Blade Relay","Skyfall"]
const CLOSE_SKILLS:=["Spectral Sweep","Glacial Cascade","Fan Bond","Frost Fang","Ice Nova"]
const BOND_NOTE:="One point unlocks both signature skills.\nOnly the selected style is active."
const FAR_TEXT:=[
 "Your blades sweep through enemies.\nAgainst one foe they focus their attacks.",
 "Lightning strikes the last impact area\nfour times, even if you move away.",
 BOND_NOTE,
 "Blades relay a strike to nearby targets.",
 "Mark a strong enemy for a delayed strike."]
const NEAR_TEXT:=[
 "The open fan sweeps through nearby foes.",
 "A short, wide wave rises from the ground.\nIt ends in a heavy eruption.",
 BOND_NOTE,
 "Cut through brittle foes with a frost arc.",
 "Ice bursts around the struck target."]

var modes:Array[Button]=[]
var selected_skill:=0
func set_mode(close_style:bool) -> void:
 if not mastery_panel.visible:
  return
 fan.change_stance(close_style)
 if bonded:
  save_progress()
 focus_skill(selected_skill)

func read_mastery() -> void:
 if not opening and blocked_shortcut(mastery_icon):return
 if opening or not claws_on():
  if opening:
   story_card.hide()
   reading=true
  fan.book.show_book(self)
  return
 if not mastery_panel.is_inside_tree():
  add_child(mastery_panel)
  mastery_panel.process_mode=Node.PROCESS_MODE_ALWAYS
  mastery_panel.focus_mode=Control.FOCUS_ALL
  mastery_panel.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
  mastery_panel.gui_input.connect(mastery_keys)
  mastery_panel.z_index=12
  mastery_panel.position=Vector2(42,138)
  mastery_panel.size=Vector2(636,1040)
  mastery_panel.add_theme_stylebox_override("panel",style_box("#181324fc","#dcac67"))
  mastery_panel.draw.connect(branches)
  mastery_panel.add_child(skill_title)
  skill_title.position=Vector2(18,26)
  skill_title.size=Vector2(600,55)
  skill_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  skill_title.add_theme_color_override("font_color",GILT)
  skill_title.add_theme_font_size_override("font_size",25)
  skill_title.text="M A S T E R Y    /    P R E V I E W"
  for i:int in SKILLS.size():
   var node:=Button.new()
   mastery_panel.add_child(node)
   var pos:Vector2=[Vector2(183,100),Vector2(32,235),Vector2(334,235),Vector2(32,370),Vector2(334,370)][i]
   configure_button(node,pos,Vector2(270,78),SKILLS[i])
   node.pressed.connect(focus_skill.bind(i))
   skill_nodes.append(node)
  for n:int in 2:
   var mode_button:=Button.new()
   mastery_panel.add_child(mode_button)
   configure_button(mode_button,Vector2(32+302*n,489),Vector2(270,70),"")
   mode_button.pressed.connect(set_mode.bind(n==1))
   modes.append(mode_button)
  mastery_panel.add_child(skill_note)
  skill_note.position=Vector2(20,590)
  skill_note.size=Vector2(596,204)
  skill_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  skill_note.add_theme_font_size_override("font_size",21)
  skill_note.add_theme_color_override("font_color",Color("#fff0cb"))
  mastery_panel.add_child(unlock)
  configure_button(unlock,Vector2(66,810),Vector2(504,76),"Unlock Cascade   ·   1 SP")
  finish_button(unlock,"#553824","#cd985c")
  unlock.pressed.connect(learn_cascade)
  mastery_panel.add_child(tree_back)
  configure_button(tree_back,Vector2(66,907),Vector2(504,84),"Back to Spectral Fan")
  finish_button(tree_back,"#174844","#76e4c9")
  tree_back.pressed.connect(close_tree)
 mastery_panel.visible=true
 mastery_panel.grab_focus()
 if opening:
  story_card.visible=false
  reading=true
 else:
  bag.visible=false
 update_nav()
 tree_back.text="Back to Spectral Fan" if opening else "Close"
 focus_skill(0 if opening else 1)

func branches() -> void:
 var art:=mastery_panel
 art.draw_line(Vector2(318,178),Vector2(318,207),GILT,3,true)
 art.draw_line(Vector2(167,207),Vector2(469,207),GILT,3,true)
 for x:int in [167,469]:
  art.draw_line(Vector2(x,207),Vector2(x,235),GILT,3,true)
  art.draw_line(Vector2(x,313),Vector2(x,370),GILT,3,true)
  art.draw_circle(Vector2(x,341),5,GILT)
 art.draw_line(Vector2(58,466),Vector2(578,466),GILT.darkened(0.5),1.5)
 for y:int in [640]:
  art.draw_line(Vector2(116,y),Vector2(520,y),Color("#5e4745"),1.5)

func focus_skill(i:int) -> void:
 selected_skill=i
 for n:int in modes.size():
  var on:=fan.melee==(n==1)
  modes[n].text=("Ranged" if n==0 else "Melee")+("   ·   Active" if on else "")
  finish_button(modes[n],"#15524d" if on else "#332238","#78f2cd" if on else "#977458")
 for k:int in skill_nodes.size():
  finish_button(skill_nodes[k],"#16514b" if i==k else "#36263f","#8aeed7" if i==k else "#987353")
 var claw_tree:=claws_on() and not opening
 for button:Button in modes:
  button.visible=not claw_tree
 if claw_tree:
  var titles:=["Savage Claws","Blade Dance","Predator Leap","Crimson Cyclone","Evisceration"]
  var notes:=["Alternate rapid cuts. Every fourth strike hits twice.","After four strikes, chain eight quick cuts.","Lunge at a nearby foe and inflict bleeding.","Spin through a group.","Execute a bleeding target."]
  for j:int in titles.size():
   skill_nodes[j].text=titles[j]
   skill_nodes[j].add_theme_font_size_override("font_size",18)
  skill_title.text="CLAW MASTERY   ·   Lv.%d   ·   %d SP"%[claws.level,mini(60,claws.level-1)-int(claws.dance_known)]
  unlock.visible=i==1 and not claws.dance_known and claws.level>=2
  unlock.text="Unlock Blade Dance   ·   1 SP"
  var tag:="Innate" if i in [0,2] else "Planned"
  if i==1:
   tag="Active" if claws.dance_known else ("Available" if claws.level>=2 else "Requires Claw Lv.2")
  skill_note.text="%s   ·   %s\n\n%s"%[titles[i],tag,notes[i]]
  return
 var can_learn:=weapon_level>=2 and bonded and not opening and not fan.cascade_known
 skill_title.text="FAN MASTERY   /   PREVIEW" if opening else "FAN MASTERY   ·   Lv.%d   ·   %d SP"%[weapon_level,mini(60,weapon_level-1)-int(fan.cascade_known)]
 unlock.visible=i==1 and can_learn
 var names:Array=CLOSE_SKILLS if fan.melee else SKILLS
 for k:int in skill_nodes.size():
  skill_nodes[k].text=names[k]
  skill_nodes[k].add_theme_font_size_override("font_size",18)
 skill_nodes[1].text+="   1/1" if fan.cascade_known else ""
 unlock.text="Unlock "+str(names[1])+"   ·   1 SP"

 var state:="Innate" if i==0 else ("Shared" if i==2 else "Planned")
 if i==1:
  state="Active" if fan.cascade_known else ("Available" if can_learn else "Requires Fan Lv.2")
  state+="   ·   4 sweeps" if fan.melee else "   ·   Blade strikes"
 skill_note.text="%s   ·   %s\n\n%s"%[names[i],state,NEAR_TEXT[i] if fan.melee else FAR_TEXT[i]]

func learn_cascade() -> void:
 if claws_on() and not opening and mastery_panel.visible and unlock.visible and claws.level>=2 and not claws.dance_known:
  claws.dance_known=true
  save_progress()
  focus_skill(1)
  return
 if opening or not bonded or not mastery_panel.visible or not unlock.visible or weapon_level<2 or fan.cascade_known:
  return
 fan.cascade_known=true
 save_progress()
 focus_skill(1)

func close_tree() -> void:
 fan.book.ui.hide()
 mastery_panel.visible=false
 if opening:
  story_card.visible=true
  reading=false
 update_nav()
func make_bond() -> void:
 if not opening or not examined:
  return
 bonded=true
 opening=false
 if replaying:
  hero.position=saved_position
  hero.recent.assign(saved_recent)
  fan.visible=armed() and not claws_on()
 else:
  starter()
  hero.position=GATE_ENTRY
  follow_y=GATE_Y
 pilgrim.position=Vector3.ZERO
 hero.set_physics_process(true)
 hero.set_process_input(true)
 hero.stick=Vector2.ZERO
 hero.finger=-1
 hero.facing=saved_yaw if replaying else PI
 hero.body.rotation.y=hero.facing
 hero.ground_velocity=Vector2.ZERO
 camera.span=camera_span
 camera.framing=saved_view if replaying else offset
 camera.frame(hero.position)
 haven.visible=false
 ritual_ui.visible=false
 for hud_node:CanvasItem in [orb,gear_open]:
  hud_node.visible=true
 for guard:Sentinel in pack:
  guard.visible=guard.hp>0
 if replaying:
  replaying=false
  toggle_bag()
  return
 update_nav()
 entry_time=3.0
 grace=3.0
 save_progress()

func cancel_volley() -> void:
 fan.clear_cascade()
 fan.reset_wave()
 fan.initialized=false
 fan.drift=Vector3.ZERO
 for blade:Node3D in fan.blades:
  blade.state=0
  blade.returning=false
  blade.touching.clear()
  blade.history.clear()
  blade.trail.mesh.clear_surfaces()
 fan.visible=false


# Appearance is stored on each copy, separate from level and Power Rank.
const COLLECTIONS:=["Windstalker","Vanguard"]
const PARTS:=["Signet","Helm","Boots","Fan","Cuirass","Mantle","Greaves","Cloak","Gauntlets","Belt","Band","Pendant"]
const GATE_ENTRY:=Vector3(0,GATE_Y+0.05,-9.54)
var styles:Array[int]=[]
var garments:Array[Node3D]=[]
var fitting:=SubViewport.new()
var figure:Node3D
var view_spin:=PI-0.32
var portrait:=TextureRect.new()

func item_style(item:Array) -> int:
 return clampi(int(item[6]),0,2 if int(item[0])==3 else 1) if item.size()>6 else 0

func piece_title(idx:int,style:int) -> String:
 if idx==3:
  return "Savage Claws" if style==2 else "Spectral Fan"
 if ARMOR_SLOT[idx]>=0:
  var names:=["Helm","Shoulders","Chest","Pants","Cloak","Gloves","Boots"] if style==1 else ["Hood","Shoulders","Chest","Pants","Cape","Gloves","Boots"]
  return COLLECTIONS[style]+" "+str(names[ARMOR_SLOT[idx]])
 return str(["Sun Band","","","","","Dawn Mantle","Ironweave","Veil Cape","","Forge Belt","Moon Band","Star Pendant"][idx])

func shell(parent:Node3D,kind:String,color:String,at:Vector3,extent:Vector3,rot:Vector3=Vector3.ZERO) -> void:
 var part:=shape(kind,color,at,extent,rot,parent)
 garments.append(part)

func dress() -> void:
 for garment:Node3D in garments:
  garment.free()
 garments.clear()
 for i:int in SLOTS.size():
  if not worn[i] or i==3:
   continue
  var ember:=styles[i]==1
  var plate:String="#441f36" if ember else "#1a5263"
  var cloth:String="#a22e38" if ember else "#1f9e9c"
  var edge:String="#e68e53" if ember else "#ffe29a"
  var stone:String="#ff633a" if ember else LIGHT
  var torso:=hero.body
  match i:
   1:
    shell(torso,"orb",plate,Vector3(0,1.36,0.045),Vector3(0.69,0.61,0.73))
    shell(torso,"tube",edge,Vector3(0,1.37,0.04),Vector3(0.716,0.064,0.75))
    shell(torso,"rock",stone,Vector3(0,1.39,-0.346),Vector3(0.103,0.14,0.084),Vector3(0,0,PI))
    for side:float in [-1.0,1.0]:
     shell(torso,"box",plate,Vector3(side*0.274,1.205,-0.175),Vector3(0.09,0.31,0.19),Vector3(0,-side*0.34,side*0.15))
     for k:int in (2 if ember else 3):
      var length:float=(0.41 if ember else 0.32)-k*0.054
      shell(torso,"cone",edge if k==0 else cloth,Vector3(side*(0.327+0.032*k),1.51-0.076*k,0.06),Vector3(0.134,length,0.175),Vector3(0.46,0,-side*(0.37 if ember else 1.08)))
   4:
    shell(torso,"tube",plate,UP*0.778,Vector3(0.54,0.325,0.478))
    for side:float in [-1.0,1.0]:
     shell(torso,"box",cloth,Vector3(side*0.105,0.79,-0.208),Vector3(0.178,0.225,0.078),Vector3(0,-side*0.37,-side*0.38))
     shell(torso,"box",edge,Vector3(side*0.11,0.764,-0.25),Vector3(0.24,0.038,0.025),Vector3(0,-side*0.2,side*(0.32 if ember else 0.59)))
    shell(torso,"rock",stone,Vector3(0,0.77,-0.268),Vector3(0.07,0.12,0.05))
   5:
    for side:float in [-1.0,1.0]:
     for j:int in 3:
      shell(torso,"rock" if ember else "orb",edge if j==1 else plate,Vector3(side*(0.273+j*0.032),0.913-j*0.055,0),Vector3(0.36-j*0.03,0.18,0.43-j*0.018),Vector3(0,0,side*0.34))
     shell(torso,"cone",stone if ember else edge,Vector3(side*0.405,0.981,0.037),Vector3(0.112,0.26,0.15),Vector3(0.34,0,-side*(0.38 if ember else 1.15)))
   6:
    for side:float in [-1.0,1.0]:
     shell(torso,"box",cloth,Vector3(side*0.145,0.435,-0.212),Vector3(0.224,0.361,0.08),Vector3(0.36,-side*0.36,side*0.18))
     shell(torso,"box",edge,Vector3(side*0.163,0.286,-0.278),Vector3(0.226,0.037,0.08),Vector3(0,-side*0.36,side*0.18))
   7:
    for j:int in range(-2,3):
     var h:float=0.77-absf(j)*0.074 if ember else 0.63+absf(j)*0.075
     shell(torso,"box",edge if abs(j)==2 else cloth,Vector3(j*0.13,0.936-h*0.5,0.312),Vector3(0.154,h,0.065),Vector3(-0.34,0,j*0.113))
    shell(torso,"rock",stone,Vector3(0,0.67,0.389),Vector3(0.18,0.24,0.066))
   9:
    shell(torso,"tube",plate,UP*0.594,Vector3(0.528,0.125,0.45))
    shell(torso,"box",edge,Vector3(0,0.594,-0.243),Vector3(0.171,0.131,0.054))
    shell(torso,"rock",stone,Vector3(0,0.594,-0.279),Vector3(0.094,0.099,0.04))
   11:
    shell(torso,"ring",edge,Vector3(0,0.85,0),Vector3(0.61,0.95,0.63),Vector3(-0.25,0,0))
    shell(torso,"rock",stone,Vector3(0,0.832,-0.316),Vector3(0.108,0.146,0.082))
   0,10:
    var hand:Node3D=hero.grips[0 if i==0 else 1]
    shell(hand,"ring",edge,Vector3.ZERO,Vector3(1.5,2.3,1.5))
    shell(hand,"rock",stone,Vector3(0,0,-0.77),Vector3(0.43,0.49,0.42))
   2,8:
    for j:int in 2:
     var limb:Node3D=hero.boots[j] if i==2 else hero.grips[j]
     shell(limb,"orb" if not ember else "rock",plate,Vector3.ZERO,Vector3(1.18,1.24,1.24))
     shell(limb,"tube",edge,Vector3(0,0.36,0),Vector3(1.23,0.28,1.12))
     shell(limb,"box",cloth,Vector3(0,0.05,-0.54),Vector3(0.7,0.66,0.22))
 if bag.visible:
  refresh_portrait()

func setup_portrait() -> void:
 fitting.size=Vector2i(368,736)
 fitting.own_world_3d=true
 fitting.transparent_bg=true
 fitting.render_target_update_mode=SubViewport.UPDATE_DISABLED
 bag.add_child(fitting)
 var plinth:=Node3D.new()
 fitting.add_child(plinth)
 shape("disc","#372843",Vector3(0,-0.035,0),Vector3(1.04,0.05,1.04),Vector3.ZERO,plinth)
 shape("ring",GOLD,Vector3(0,-0.005,0),Vector3(1.04,0.23,1.04),Vector3.ZERO,plinth)
 var eye:=Camera3D.new()
 fitting.add_child(eye)
 eye.projection=Camera3D.PROJECTION_ORTHOGONAL
 eye.size=2.48
 eye.position=Vector3(0,1.38,4)
 eye.look_at(Vector3(0,0.866,0))
 eye.current=true
 var room:=Environment.new()
 room.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 room.ambient_light_color=Color("#fff0ee")
 room.ambient_light_energy=0.72
 eye.environment=room
 var key:=DirectionalLight3D.new()
 fitting.add_child(key)
 key.rotation_degrees=Vector3(-37,-31,0)
 key.light_energy=1.1
 portrait.position=Vector2(210,184)
 portrait.size=Vector2(184,368)
 portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 portrait.texture=fitting.get_texture()
 bag.add_child(portrait)
 portrait.gui_input.connect(turn_model)
 var turn:=Button.new()
 gear_button(turn,239,539,126,45,"Rotate")
 turn.pressed.connect(rotate_model)

func rotate_model() -> void:
 view_spin+=PI*0.5
 pose_portrait()

func turn_model(event:InputEvent) -> void:
 if event is InputEventScreenDrag:
  view_spin+=event.relative.x*0.019
 elif event is InputEventMouseMotion and (event.button_mask&MOUSE_BUTTON_MASK_LEFT)!=0:
  view_spin+=event.relative.x*0.019
 else:
  return
 pose_portrait()

func pose_portrait() -> void:
 if is_instance_valid(figure):
  figure.rotation=Vector3(0,view_spin,0)
  fitting.render_target_update_mode=SubViewport.UPDATE_ONCE

func refresh_portrait() -> void:
 if is_instance_valid(figure):
  figure.free()
 figure=hero.body.duplicate(0) as Node3D
 fitting.add_child(figure)
 figure.position=Vector3.ZERO
 figure.scale=Vector3.ONE
 # Do not freeze the character midway through a stride.
 for i:int in 2:
  var side:float=-1 if i==0 else 1
  var hand:=Vector3(0.317*side,0.394,-0.094)
  var foot:=Vector3(0.155*side,0.076,-0.032)
  var elbow:=Vector3(0.336*side,0.595,0.03)
  var knee:=Vector3(0.156*side,0.24,-0.064)
  replica(hero.boots[i]).position=foot
  replica(hero.grips[i]).position=hand
  replica(hero.joints[i]).position=elbow
  hero.place_link(replica(hero.arms[i]),Vector3(side*0.188,0.812,0),elbow)
  hero.place_link(replica(hero.links[2*i]),elbow,hand)
  hero.place_link(replica(hero.legs[i]),Vector3(side*0.11,0.467,0),knee)
  hero.place_link(replica(hero.links[2*i+1]),knee,foot)
 pose_portrait()

func replica(source:Node3D) -> Node3D:
 return figure.get_child(source.get_index()) as Node3D
func insignia(i:int,c:Vector2,style:int) -> void:
 var art:=inventory_art
 var ember:=style==1
 var metal:=Color("#e58954" if ember else "#f7d390")
 var glow:=Color("#ff7852" if ember else "#6cf8ec")
 var dark:=Color("#932d38" if ember else "#157877")
 art.draw_set_transform(c)
 if i==0 or i==10:
  var cuts:int=5 if i==0 else 3
  for n:int in cuts:
   var a:=float(n-(cuts-1)*0.5)*0.46
   var p:=Vector2(sin(a)*14,-cos(a)*14+3)
   jewel(p,5 if n*2!=cuts-1 else 9,glow if n%2 else metal)
  if i==10:
   art.draw_arc(Vector2(0,4),7.5,0,TAU,24,metal,1.8,true)
 elif i==11:
  for side:float in [-1.0,1.0]:
   jewel(Vector2(side*13,0),5,metal)
  jewel(Vector2(0,12),8,metal)
  jewel(Vector2(0,12),5,glow)
 else:
  for side:float in [-1.0,1.0]:
   var origin:=Vector2(side*7,-3)
   if i==2 or i==8:
    origin=Vector2(side*4,3)
   elif i==9:
    origin=Vector2(side*10,0)
   elif i==7 or i==6:
    origin=Vector2(side*7,10)
   for j:int in (2 if ember else 3):
    var p:=origin+Vector2(0,j*3)
    var d:=Vector2(side*(11-j*2),-12+j*2) if ember else Vector2(side*(15-j*3),-6+j)
    if i==9:
     d*=0.7
    art.draw_colored_polygon(PackedVector2Array([p,p+d,p+Vector2(side*4,4)]),metal if j==0 else dark)
  jewel(Vector2(0,1 if i!=7 else -6),6,metal)
  jewel(Vector2(0,1 if i!=7 else -6),4,glow)
 art.draw_set_transform(Vector2.ZERO)


# A resumed game may never enter the prologue or the mastery screen.
func _notification(what:int) -> void:
 if what==NOTIFICATION_PREDELETE:
  for widget:Node in [unlock,tree_back,skill_title,skill_note,mastery_panel,story_text,story_button,master_button,choose_button,story_heading,story_card,ritual_ui,focus_model,soul_light,haven]:
   if is_instance_valid(widget) and widget.get_parent()==null:
    widget.free()

func mastery_keys(event:InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_I]:
  get_viewport().set_input_as_handled()
  close_tree()

var spark:=Node3D.new()
var liberated:=false
var spark_from:=Vector3.ZERO
var spark_flight:=1.0
const ALTAR:=Vector3(-1.45,0.08,-3.85)
func setup_spark() -> void:
 add_child(spark)
 spark.visible=false
 shape("ring",GOLD,Vector3.ZERO,Vector3.ONE*1.68,Vector3.ZERO,spark)
 shape("ring",LIGHT,UP*0.04,Vector3.ONE*1.38,Vector3.ZERO,spark)
 for i:int in 2:
  shape("cone","#ffed86",UP*(0.93+0.22*i),Vector3(0.38,0.27,0.38),Vector3(PI if i==0 else 0.0,0,0),spark)
 spark.position=ALTAR

func release_spark(foe:Sentinel) -> void:
 if not (first_hunt or practicing) or liberated or foe!=pack[3] or not armed():
  return
 liberated=true
 spark_flight=0.0
 spark_from=foe.position+UP*0.08
 save_progress()

func lesson_hint() -> void:
 if not liberated and pack[3].hp<=0:
  objective.text="Move away to reset\nthe guard"
 elif liberated:
  objective.text="Collect the spark"
 elif fan.melee:
  objective.text="Move close to the\nmarked guard"
 else:
  objective.text="Keep the marked\nguard at range"

func update_spark(dt:float) -> void:
 spark.visible=goal()==Goal.BOND
 if not spark.visible:
  return
 spark.rotation.y+=dt*2.5
 if not liberated:
  spark.position=pack[3].position+UP*0.08
  return
 spark_flight=minf(1.0,spark_flight+dt*1.25)
 spark.position=spark_from.lerp(ALTAR,smoothstep(0,1,spark_flight))+UP*sin(PI*spark_flight)*1.65
 if spark_flight>=1 and not hero.airborne and hero.position.distance_to(ALTAR)<1.23:
  practicing=false
  first_hunt=false
  if east_stage==0:
   east_stage=1
  liberated=false
  spark.visible=false
  notice.text="First Bond   ·   The spark returns to your fan"
  notice_left=3.5
  crystal_hint()
  save_progress()

var claws:=preload("res://savage_claws.gd").new()
var east_stage:=0
var cache:=Node3D.new()
func claws_on() -> bool:
 return armed() and styles[3]==2

func setup_cache() -> void:
 add_child(cache)
 cache.visible=false
 cache.position=Vector3(6.35,0.05,-2.1)
 shape("ring",LIGHT,UP*0.04,Vector3.ONE*1.8,Vector3.ZERO,cache)
 shape("box","#30406c",UP*0.42,Vector3(1.1,0.67,0.73),Vector3.ZERO,cache)
 for side:int in [-1,1]:
  shape("box",GOLD,Vector3(side*0.36,0.42,0),Vector3(0.1,0.74,0.79),Vector3.ZERO,cache)
 shape("orb",LIGHT,UP*1.1,Vector3.ONE*0.34,Vector3.ZERO,cache)

func route_tick() -> void:
 cache.visible=goal()==Goal.CACHE
 if cache.visible and not hero.airborne and hero.position.distance_to(cache.position)<1.35:
  east_stage=2
  cache.visible=false
  collect_item(0,25)
  notice.text="Sun Band   ·   Inventory"
  notice_left=4
  save_progress()

# Training runs in its own coordinate space. Field actors remain mounted.
const PRACTICE_AT:=Vector3(-3.35,0.05,3.25)
const RETURN_AT:=Vector3(0,0.05,6.65)
const TRAINING_SPAWN:=Vector3(0,0.05,4.45)
const TARGET_CENTER:=Vector3(0,0,-3.0)
const PRACTICE_ORIGIN:=Vector3(-100,0,0)
var practice_level_index:=0
var level_caption:Label
var practice_defeats:=0
var practice_first:=-1.0
func shift_zone(direction:int) -> void:
 practice_level_index=clampi(practice_level_index+direction,0,Sentinel.LEVELS.size()-1)
 start_drill(practice_mode)

var training:=false
var practice_checkpoint:=0
var practice_return:=Vector3.ZERO
var practice_yaw:=0.0
var practice_gate:=Node3D.new()
var practice_room:=Node3D.new()
var practice_prompt:=Button.new()
var practice_panel:=Panel.new()
var practice_modes:Array[Button]=[]
var practice_report:Label
var practice_sources:Label
var practice_actors:Node3D
var practice_targets:Array[Sentinel]=[]
var test_fan:FanPreview
const TrainingClaws:=preload("res://savage_claws.gd")
var test_claws:TrainingClaws
var practice_mode:=0
var practice_elapsed:=0.0
var practice_hits:=0
var practice_total:=0
var practice_log:Dictionary[String,int]={}
var practice_dirty:=false

var practice_label_time:=0.0

func practice_arch(host:Node3D,at:Vector3,caption:String) -> void:
 var mount:=Node3D.new()
 host.add_child(mount)
 mount.position=at
 shape("disc",DARK,UP*0.03,Vector3(2.65,0.1,2.65),Vector3.ZERO,mount)
 shape("ring",GOLD,UP*0.11,Vector3(2.55,0.1,2.55),Vector3.ZERO,mount)
 for i:int in 3:
  var size:=2.35-0.33*i
  shape("ring",[GOLD,"#dfacff",LIGHT][i],UP*1.28,Vector3(size,0.10,size),Vector3(1.0,0,0),mount)
 for side:float in [-1.0,1.0]:
  shape("tube",STONE,Vector3(side*1.16,0.55,0),Vector3(0.31,1.1,0.31),Vector3.ZERO,mount)
  shape("cone",LIGHT,Vector3(side*1.16,1.35,0),Vector3(0.4,0.65,0.4),Vector3.ZERO,mount)
 var label:=Label3D.new()
 mount.add_child(label)
 label.position=UP*2.95
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.text=caption
 label.font_size=35
 label.pixel_size=0.016
 label.outline_size=10
 label.modulate=Color("#bafff3")

func setup_training() -> void:
 add_child(practice_gate)
 practice_arch(practice_gate,PRACTICE_AT,"Training Ground")
 practice_gate.hide()
 add_child(practice_room)
 practice_room.position=PRACTICE_ORIGIN
 practice_room.hide()
 practice_arch(practice_room,RETURN_AT,"Sanctuary")
 shape("disc",DARK,Vector3.DOWN*0.85,Vector3(17.3,1.5,17.3),Vector3.ZERO,practice_room)
 shape("disc",STONE,Vector3.DOWN*0.08,Vector3(16.9,0.16,16.9),Vector3.ZERO,practice_room)
 for radius:float in [2.8,5.8,11.4,15.3,16.5]:
  shape("ring",GOLD if radius!=15.3 else SEA,UP*0.018,Vector3(radius,0.028,radius),Vector3.ZERO,practice_room)
 for i:int in 16:
  var edge:=Vector3.RIGHT.rotated(UP,i*TAU/16.0)*8.07
  shape("tube",DARK,edge+UP*0.39,Vector3(0.62,0.78,0.62),Vector3.ZERO,practice_room)
  shape("disc",GOLD,edge+UP*0.8,Vector3(0.72,0.12,0.72),Vector3.ZERO,practice_room)
  shape("cone",LIGHT if i%2 else "#dfacff",edge+UP*1.22,Vector3(0.43,0.88,0.43),Vector3.ZERO,practice_room)
 add_child(practice_prompt)
 configure_button(practice_prompt,Vector2(173,946),Vector2(374,78),"Enter Training Ground")
 finish_button(practice_prompt,"#153a46","#6ae3d1")
 practice_prompt.pressed.connect(use_training_portal)
 practice_prompt.hide()
 add_child(practice_panel)
 practice_panel.position=Vector2(24,70)
 practice_panel.size=Vector2(672,457)
 practice_panel.add_theme_stylebox_override("panel",style_box("#181325ed","#d6a568"))
 practice_panel.hide()
 stats_label(practice_panel,Vector2(18,8),395,"TRAINING GROUND",GILT,21)
 stats_label(practice_panel,Vector2(16,189),600,"CRIT CHANCE   ·   Choose a formula",GILT,16)
 level_caption=stats_label(practice_panel,Vector2(455,5),142,"",GILT,19)
 level_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 for direction:int in [-1,1]:
  var step:=Button.new()
  practice_panel.add_child(step)
  configure_button(step,Vector2(396 if direction<0 else 600,3),Vector2(56,44),"−" if direction<0 else "+")
  step.pressed.connect(shift_zone.bind(direction))
 for i:int in 5:
  var btn:=Button.new()
  practice_panel.add_child(btn)
  var column:int=[0,2,3,4,1][i]
  configure_button(btn,Vector2(16+column*129,50),Vector2(123,56),["12 Targets","Boss","Fortified","Reset","Elite"][i])
  btn.add_theme_font_size_override("font_size",19)
  btn.pressed.connect(start_drill.bind(i))
  practice_modes.append(btn)
 practice_report=stats_label(practice_panel,Vector2(18,113),640,"",JADE,20)
 practice_sources=stats_label(practice_panel,Vector2(18,148),636,"",Color("#ffedcd"),17)
 practice_sources.size.y=42
 practice_sources.add_theme_font_size_override("font_size",16)
 practice_sources.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 practice_sources.clip_text=true
 practice_sources.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS

 practice_panel.add_child(current_crit_btn)
 configure_button(current_crit_btn,Vector2(16,224),Vector2(173,56),"Legacy")
 current_crit_btn.pressed.connect(select_crit.bind(false))
 practice_panel.add_child(crit_mode_btn)
 configure_button(crit_mode_btn,Vector2(198,224),Vector2(239,56),"Base × Inc. (Live)")
 crit_mode_btn.pressed.connect(select_crit.bind(true))
 practice_panel.add_child(crit_bonus_btn)
 configure_button(crit_bonus_btn,Vector2(446,224),Vector2(210,56),"")
 crit_bonus_btn.pressed.connect(cycle_trial_bonus)
 crit_summary=stats_label(practice_panel,Vector2(18,285),638,"",GILT,18)
 practice_panel.add_child(area_trial_btn)
 configure_button(area_trial_btn,Vector2(16,326),Vector2(640,54),"Area of Effect test")
 area_trial_btn.add_theme_font_size_override("font_size",20)
 area_trial_btn.pressed.connect(cycle_area_trial)
 practice_panel.add_child(range_trial_btn)
 configure_button(range_trial_btn,Vector2(16,386),Vector2(640,54),"Attack Range test")
 range_trial_btn.add_theme_font_size_override("font_size",20)
 range_trial_btn.pressed.connect(cycle_range_trial)

const TEST_AREAS:=[0,20,50,100]
var trial_area:=0
var area_trial_btn:=Button.new()
func cycle_area_trial() -> void:
 if not training:return
 trial_area=(trial_area+1)%TEST_AREAS.size()
 start_drill(practice_mode)
func setup_area_trial() -> void:
 var extra:float=float(TEST_AREAS[trial_area])
 var total:float=combat_totals[AREA_STAT]+extra
 test_fan.area_bonus=total
 test_claws.area_bonus=total
 area_trial_btn.text="Test AoE +%d%%   ·   Total %s%%   ·   Radius ×%.3f   ›"%[int(extra),stat_number(total),AreaEffect.multiplier(total)]
 finish_button(area_trial_btn,"#164540","#65e0d2")
 area_trial_btn.add_theme_font_size_override("font_size",19)

const TEST_RANGES:=[0,10,20,30]
var trial_range:=0
var range_trial_btn:=Button.new()
func cycle_range_trial() -> void:
 if not training:return
 trial_range=(trial_range+1)%TEST_RANGES.size()
 start_drill(practice_mode)
func setup_range_trial() -> void:
 var extra:float=float(TEST_RANGES[trial_range])
 var total:float=combat_totals[RANGE_STAT]+extra
 test_fan.attack_range_bonus=total
 test_claws.attack_range_bonus=total
 var reach:=test_claws.attack_radius() if claws_on() else (test_fan.melee_attack_radius() if test_fan.melee else test_fan.ranged_attack_radius())
 range_trial_btn.text="Test Range +%d%%   ·   Total %s%%   ·   Reach %.2f units   ›"%[int(extra),stat_number(total),reach]
 finish_button(range_trial_btn,"#164540","#65e0d2")
 range_trial_btn.add_theme_font_size_override("font_size",19)

const TEST_INCREASES:=[0,100,500,1000,1400]
var trial_crit:=false
var trial_bonus:=0
var current_crit_btn:=Button.new()
var crit_mode_btn:=Button.new()
var crit_bonus_btn:=Button.new()
var crit_summary:Label
func select_crit(use_base:bool) -> void:
 if not training or trial_crit==use_base:return
 trial_crit=use_base
 start_drill(practice_mode)
func cycle_trial_bonus() -> void:
 if not trial_crit:return
 trial_bonus=(trial_bonus+1)%TEST_INCREASES.size()
 start_drill(practice_mode)
func setup_crit_trial() -> void:
 var base:=CLAWS_CRIT_BASE if claws_on() else FAN_CRIT_BASE
 var extra:int=TEST_INCREASES[trial_bonus]
 var increased:float=combat_totals[2]+extra
 var chance:=final_crit(base,increased) if trial_crit else minf(0.85,combat_totals[2]*0.01)
 if armed():
  if claws_on():test_claws.crit_rate=chance
  else:test_fan.crit_rate=chance
 for w:Node in [test_fan,test_claws]:
  w.trial_rng=RandomNumberGenerator.new()
  w.trial_rng.seed=157
 for btn:Button in [current_crit_btn,crit_mode_btn]:
  var active:bool=(btn==crit_mode_btn)==trial_crit
  finish_button(btn,"#164540" if active else "#292138","#65e0d2" if active else "#675273")
  btn.add_theme_font_size_override("font_size",19)
  btn.add_theme_color_override("font_color",JADE if active else Color("#d5c5dd"))
 crit_bonus_btn.disabled=not trial_crit
 crit_bonus_btn.text="Bonus +%d%%   ›"%extra if trial_crit else "Test bonus"
 crit_bonus_btn.add_theme_font_size_override("font_size",18)
 update_crit_summary()

func update_crit_summary() -> void:
 if not armed():
  crit_summary.text="No weapon equipped"
  return
 var rate:=test_claws.crit_rate if claws_on() else test_fan.crit_rate
 var hits:=test_claws.trial_crits if claws_on() else test_fan.trial_crits
 var prefix:="Base %d%%   ·   Increased %.1f%%   ·   "%[CLAWS_CRIT_BASE if claws_on() else FAN_CRIT_BASE,combat_totals[2]+TEST_INCREASES[trial_bonus]] if trial_crit else ""
 crit_summary.text=prefix+"Crit %.2f%%   ·   %d crits"%[100*rate,hits]

func training_ui(dt:float) -> void:

 var menu:=bag.visible or mastery_panel.is_visible_in_tree() or fan.book.ui.is_visible_in_tree()
 practice_gate.visible=bonded and not opening and not training
 var near:=hero.position.distance_to(RETURN_AT if training else PRACTICE_AT)<1.85
 practice_prompt.visible=near and not menu and bonded and not opening and not dead and not hero.airborne and not combat_active()
 hero.portal_prompt=practice_prompt.visible
 practice_panel.visible=training and not menu
 if not training:return
 if menu:
  practice_dirty=true
  return
 practice_label_time-=dt
 if practice_label_time>0:return
 practice_label_time=0.1
 update_crit_summary()
 var target:=practice_targets[0]
 var armor_value:=target.training_armor
 if not armed():
  practice_report.text="Equip a weapon to train"
 elif practice_hits==0:
  practice_report.text="%d HP   ·   %d ATK   ·   %s Armor   ·   30 s"%[target.max_health(),target.attack_damage,stat_number(armor_value*(1.0-combat_totals[17]*0.01))]
 else:
  practice_report.text="%.1f s   ·   %d hits   ·   %d damage   ·   %.1f DPS"%[practice_elapsed,practice_hits,practice_total,practice_total/maxf(practice_elapsed,0.016)]
 var summary:=PackedStringArray()
 for key:String in practice_log:summary.append("%s %d"%[key,practice_log[key]])
 practice_sources.text="   ·   ".join(summary) if practice_hits>0 else "No XP or loot. Return through the south portal."
 if practice_first>=0.0:practice_sources.text="First down %.2fs · %d down  |  "%[practice_first,practice_defeats]+practice_sources.text
 if practice_elapsed>=30.0:practice_modes[3].text="Retry"

func use_training_portal() -> void:
 if dead or opening or not bonded or hero.airborne or combat_active() or hero.menus_block_pointer:return
 if hero.position.distance_to(RETURN_AT if training else PRACTICE_AT)>=1.85:return
 hero.finger=-1
 hero.stick=Vector2.ZERO
 hero.ground_velocity=Vector2.ZERO
 hero.hud.queue_redraw()
 practice_prompt.hide()
 hero.portal_prompt=false
 if training:
  training=false
  hero.training=false
  practice_room.hide()
  practice_panel.hide()
  practice_actors.queue_free()
  practice_targets=[]
  pilgrim.position=Vector3.ZERO
  hero.position=practice_return
  hero.facing=practice_yaw
  apply_gear()
  fan.visible=armed() and not claws_on()
  sync_goal()
  guide_tick()
 else:
  practice_checkpoint=hero.CHECKS.find(hero.nearest_checkpoint())
  practice_return=hero.position
  practice_yaw=hero.facing
  training=true
  hero.training=true
  pilgrim.position=PRACTICE_ORIGIN
  hero.position=TRAINING_SPAWN
  hero.facing=0
  practice_room.show()
  objective.hide()
  arrow.hide()
  distance_tag.hide()
  notice.hide()
  trial_crit=true
  trial_bonus=0
  trial_area=0
  trial_range=0
  start_drill(0)
 hero.reset_pose()
 follow_y=hero.position.y
 camera.frame(hero.global_position)
 practice_prompt.text="Return to Sanctuary" if training else "Enter Training Ground"

func start_drill(mode:int) -> void:
 if not training:return
 if mode!=3:practice_mode=mode
 var zone:int=Sentinel.LEVELS[practice_level_index]
 level_caption.text="Zone Lv. %d"%zone
 practice_defeats=0
 practice_first=-1.0
 for i:int in [0,1,2,4]:
  finish_button(practice_modes[i],"#154548" if i==practice_mode else "#292138","#65e0d2" if i==practice_mode else "#675273")
 practice_modes[3].text="Reset"
 practice_elapsed=0
 practice_total=0
 practice_hits=0
 practice_log.clear()
 practice_dirty=false
 practice_label_time=0
 if is_instance_valid(practice_actors):
  practice_actors.hide()
  practice_actors.queue_free()
 practice_actors=Node3D.new()
 practice_room.add_child(practice_actors)
 practice_targets=[]
 for i:int in (12 if practice_mode==0 else 1):
  var target:=Sentinel.new()
  target.configure_zone(zone,practice_mode==4,practice_mode in [1,2])
  target.training_armor=roundi(target.armor)+(30 if practice_mode==2 else 0)
  target.set_meta("remaining",target.max_health())
  target.position=TARGET_CENTER+Vector3((i%4-1.5)*1.32,0,(floori(i/4.0)-1)*1.32-0.7) if practice_mode==0 else TARGET_CENTER
  practice_actors.add_child(target)
  if target.boss:target.scale=Vector3.ONE*1.65
  target.measured.connect(record_training.bind(target))
  practice_targets.append(target)
 test_fan=FanPreview.new()
 practice_actors.add_child(test_fan)
 test_fan.book=fan.book
 test_fan.melee=fan.melee
 test_fan.cascade_known=fan.cascade_known
 test_fan.strike_power=fan.strike_power
 test_fan.fraction=fan.fraction
 test_fan.armor_pen=fan.armor_pen
 test_fan.tempo=fan.tempo
 test_fan.crit_rate=fan.crit_rate
 test_fan.crit_factor=fan.crit_factor
 test_fan.combat_rng.seed=156
 test_fan.visible=armed() and not claws_on()
 test_claws=TrainingClaws.new()
 practice_actors.add_child(test_claws)
 test_claws.visible=claws_on()
 test_claws.power=claws.power
 test_claws.fraction=claws.fraction
 test_claws.armor_pen=claws.armor_pen
 test_claws.tempo=claws.tempo
 test_claws.crit_rate=claws.crit_rate
 test_claws.crit_factor=claws.crit_factor
 test_claws.dance_known=claws.dance_known
 test_claws.combat_rng.seed=156
 setup_crit_trial()
 setup_area_trial()
 setup_range_trial()

func record_training(source:String,amount:int,target:Sentinel) -> void:
 if not training or practice_elapsed>=30.0:return
 var remaining:=int(target.get_meta("remaining"))-amount
 if remaining<=0:
  practice_defeats+=1
  if practice_first<0:practice_first=practice_elapsed
  remaining=target.max_health()
 target.set_meta("remaining",remaining)
 target.bar.visible=true
 target.bar.scale.x=float(remaining)/target.max_health()
 practice_hits+=1
 practice_total+=amount
 practice_log[source]=practice_log.get(source,0)+amount

func training_tick(dt:float) -> void:
 if hero.menus_block_pointer:
  practice_dirty=true
  return
 if practice_dirty:start_drill(practice_mode)
 if not armed():return
 if practice_elapsed>=30.0:
  test_fan.visible=false
  test_claws.visible=false
  return
 for target:Sentinel in practice_targets:
  target.flash=maxf(0.0,target.flash-dt)
  target.rig.position.y=target.flash*0.8
  if not claws_on():test_fan.paused_foe(target,dt)
 if claws_on():test_claws.tick(dt,hero.position,practice_targets,true)
 else:test_fan.tick(dt,hero.position,practice_targets,true)
 if practice_hits>0:practice_elapsed=minf(30.0,practice_elapsed+dt)
