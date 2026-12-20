extends "res://sanctuary.gd"
# A separate entry point. No world boot, storage, respawns or reward signals.
class Target extends "res://sentinel.gd":
 var impacts:=0
 func take_hit(_amount:int) -> void:
  impacts+=1
  flash=0.09

const LAB_LV:=[1,5,15,30,50,60,100,200]
const LAB_BUILD:=["Basic","Signature","AoE","Single","Hybrid","Custom"]
const LAB_GEAR:=["Starter","Rare fan","Windstalker","Vanguard"]
var lab_lv:=0
var loadout:=1
var outfit:=0
var group_test:=false
var trio:=false
var finished_result:=""
var active_test:=false
var frames_done:=0
var active_frames:=0
var first_frame:=-1
var peak:=0
var fast:=false
var last_result:="Fixed seed   ·   60 seconds   ·   Stationary targets"
var readouts:Array[Label]=[]
var switches:Array[Button]=[]
var desk:=Control.new()

func _ready() -> void:
 camera_span=15
 camera_pitch=53
 offset=Vector3.ZERO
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
 camera.frame(Vector3(0,0,0.58))
 shape("box","#e6cfad",Vector3(0,-0.21,0),Vector3(14,0.4,18),Vector3.ZERO,self)
 for i:int in range(-5,6):
  for j:int in range(-5,6):
   shape("box",["#ffeece","#f8e4c6","#fce8cd"][rng.randi_range(0,2)],Vector3(i*1.45,0,j*1.45),Vector3(1.43,0.05,1.43),Vector3.ZERO,self)
 for radius:float in [3.65,3.9,6.75]:
  shape("ring",GOLD,Vector3(0,0.05,0),Vector3(radius,0.23,radius),Vector3.ZERO,self)
 for i:int in 16:
  var a:=i*TAU/16
  shape("box","#197c85",Vector3(cos(a),0.08,sin(a))*Vector3(3.78,1,3.78),Vector3(0.18,0.07,0.18),Vector3(0,PI/4-a,0),self)
 bonded=true
 opening=false
 init_gear()
 add_child(hero)
 hero.process_mode=Node.PROCESS_MODE_DISABLED
 hero.hud.hide()
 hero.position=Vector3(0,0.04,1.48)
 add_child(claws)
 claws.hide()
 add_child(fan)
 add_child(desk)
 desk.size=Vector2(720,1280)
 desk.mouse_filter=Control.MOUSE_FILTER_IGNORE
 lab_ui()
 prepare()
 print("LAB_READY")

func save_progress() -> void:
 pass
func update_nav() -> void:
 pass
func in_combat() -> bool:
 return active_test
func _input(_event:InputEvent) -> void:
 pass
func _process(dt:float) -> void:
 if fan.book.ui.visible:fan.book.update_controls(self,dt)
func close_tree() -> void:
 fan.book.ui.hide()
 desk.show()
 loadout=5
 prepare()
func lab_ui() -> void:
 for y:int in [0,815]:
  var bg:=Panel.new()
  desk.add_child(bg)
  bg.position=Vector2(-5,y-4)
  bg.size=Vector2(730,264 if y==0 else 480)
  bg.add_theme_stylebox_override("panel",style_box("#171427","#c19b65"))
 for spec:Array in [[13,22,"#f4d497"],[53,42,"#82f5de"],[120,23,"#fff2da"],[162,22,"#a8ceeb"],[207,20,"#e1c287"],[830,21,"#ffdda2"],[868,20,"#8cdad7"]]:
  var out:=Label.new()
  desk.add_child(out)
  out.position=Vector2(0,int(spec[0]))
  out.size=Vector2(720,33)
  out.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  out.add_theme_font_size_override("font_size",int(spec[1]))
  out.add_theme_color_override("font_color",Color(str(spec[2])))
  readouts.append(out)
 for i:int in 8:
  var b:=Button.new()
  desk.add_child(b)
  configure_button(b,Vector2(24+(i%2)*342,914+floori(i/2.0)*87),Vector2(330,75),"")
  finish_button(b,"#174b50" if i==7 else "#2c243c","#70eed9" if i==7 else "#917453")
  b.pressed.connect(lab_click.bind(i))
  switches.append(b)
func lab_click(i:int) -> void:
 if i==6:
  fast=not fast
 elif i==7:
  if active_test:
   active_test=false
  else:
   prepare()
   active_test=true
   print("CHECK start ",lab_tag())
 elif not active_test:
  match i:
   0:
    var old_trio:=trio
    trio=group_test
    group_test=not group_test and not old_trio
   1:fan.change_stance(not fan.melee)
   2:
    lab_lv=(lab_lv+1)%LAB_LV.size()
    if loadout==5:loadout=1
   3:outfit=(outfit+1)%4
   4:loadout=(loadout+1)%5
   5:
    desk.hide()
    fan.book.show_book(self)
    return
  prepare()
 lab_draw()
func prepare() -> void:
 var state:=ConfigFile.new()
 fan.book.save_data(state)
 var close:=fan.melee
 fan.free()
 fan=preload("res://spectral_fan.gd").new()
 add_child(fan)
 fan.change_stance(close)
 fan.combat_rng.seed=143
 weapon_level=LAB_LV[lab_lv]
 player_level=weapon_level
 worn.fill(false)
 install([3,0,1,0,0,1,0,1] if outfit==0 else [3,60,1,0,0,0,0,3])
 worn[3]=true
 if outfit>=2:
  for slot:int in [1,2,4,5,6,7,8]:
   install([slot,60,1,0,0,0,outfit-2,3])
   worn[slot]=true
 var book:=fan.book
 book.configure(weapon_level,0)
 if loadout==5:
  book.load_data(state,weapon_level,false)
 elif loadout>=2:
  book.preset(self,loadout-2)
  book.confirm(self,true)
 elif loadout==1:
  book.ranks[3]=1
 fan.cascade_known=book.ranks[3]>0
 apply_gear()
 for foe:Sentinel in pack:foe.free()
 pack.clear()
 for n:int in (12 if group_test else (3 if trio else 1)):
  var dummy:=Target.new()
  dummy.elite=not group_test and not trio
  dummy.position=Vector3((n%4-1.5)*0.99,0.04,0.64-floori(n/4.0)*0.85) if group_test else Vector3(0,0.04,-0.22)
  if trio:dummy.position=Vector3(n-1,0.04,-0.22)
  add_child(dummy)
  dummy.hp=10000000
  dummy.bar.hide()
  pack.append(dummy)
 fan.tick(0.0,hero.position,pack,false)
 if not finished_result.is_empty():
  last_result=finished_result
  finished_result=""
 frames_done=0
 active_frames=0
 first_frame=-1
 peak=0
 lab_draw()
func lab_tag() -> String:
 return "%s · %s · L%d · %s · %s"%["12" if group_test else ("Trio" if trio else "Boss"),"Melee" if fan.melee else "Ranged",weapon_level,LAB_BUILD[loadout],LAB_GEAR[outfit]]
func _physics_process(_dt:float) -> void:
 if not active_test:return
 for i:int in (20 if fast else 1):
  lab_step()
  if not active_test:break
 lab_draw()
func lab_step() -> void:
 const STEP:=1.0/60.0
 for foe:Sentinel in pack:
  fan.paused_foe(foe,STEP)
  foe.flash=maxf(0,foe.flash-STEP)
  foe.rig.position.y=foe.flash*1.4
 fan.tick(STEP,hero.position,pack,true)
 frames_done+=1
 var concurrent:=fan.storms.size()+fan.waves.size()
 peak=maxi(concurrent,peak)
 if concurrent>0:
  active_frames+=1
  if first_frame<0:first_frame=frames_done
 if frames_done==3600:
  active_test=false
  finished_result="Last   %s   ·   %.1f DPS"%[lab_tag(),fan.damage/60.0]
  print("METRIC ",finished_result," blades=",fan.book.blades()," casts=",fan.far_casts+fan.near_casts," first=",maxi(first_frame,0)/60.0," uptime=",active_frames/36.0," peak=",peak)
func lab_draw() -> void:
 var hits:=0
 for foe:Sentinel in pack:hits+=(foe as Target).impacts
 readouts[0].text="M U L T I V E R S E   /   TRAINING GROUND   ·   V144"
 readouts[1].text="%.1f DPS    ·    %.1f / 60 s"%[fan.damage*60.0/maxi(1,frames_done),frames_done/60.0]
 readouts[2].text="%d damage     ·     %d hits     ·     %d %s"%[fan.damage,hits,fan.near_casts+fan.far_casts,"cascades" if fan.melee else "storms"]
 readouts[3].text="First %s     ·     Active %.1f%%     ·     Peak %d"%["—" if first_frame<0 else "%.2fs"%(first_frame/60.0),100.0*active_frames/maxi(1,frames_done),peak]
 readouts[4].text=last_result
 readouts[5].text="%d blades    ·    %d SP used    ·    %d HP    ·    %d armor"%[fan.book.blades(),fan.book.spent(fan.book.ranks),health_limit,roundi(armor)]
 readouts[6].text="Test only   ·   No saves   ·   "+("Gear Lv.1 / Rare / 60%" if outfit else "Starter fan only")
 var captions:=["Pack  /  4 × 3" if group_test else ("Trio  /  3" if trio else "Boss dummy"),"Melee" if fan.melee else "Ranged","Hero + Fan   Lv.%d"%weapon_level,"Gear   /   "+LAB_GEAR[outfit],"Build   /   "+LAB_BUILD[loadout],"Fan Mastery","Speed   /   ×20" if fast else "Speed   /   ×1","Stop" if active_test else "Start test"]
 for i:int in 8:
  switches[i].text=captions[i]
  switches[i].disabled=active_test and i<6

# The base scene constructs UI eagerly. Dispose unused world nodes on exit.
func _notification(what:int) -> void:
 if what==NOTIFICATION_PREDELETE:
  for unused:Node in [objective,portal,report,chest,relic,status,bag,gear_open,bag_info,notice,recall,guide_panel,inventory_art,title_label,detail,compare,help_text,equip_btn,level_btn,salvage_btn,next_btn,prev_btn,sorter,mastery_icon,nav_tip,tab,to_bag,sheet139,arrow,distance_tag,reset_panel,veil,death_title,revive,orb,pilgrim,tree_button,fitting,portrait,spark,cache]:
   if is_instance_valid(unused) and unused.get_parent()==null:unused.free()
