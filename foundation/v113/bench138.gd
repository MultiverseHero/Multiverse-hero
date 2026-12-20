extends SceneTree
const Scene:=preload("res://sanctuary.tscn")
const DT:=1.0/60
func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 if OS.has_feature("web") or not OS.get_environment("XDG_DATA_HOME").contains("/v138-qa-"):
  quit(1)
  return
 for melee:bool in [false,true]:
  trial(melee)
  encounter(melee)
 for side:int in [-1,0,1]:
  for steer:int in [0,12,58]:
   jump(side,steer)
 expedition()
 regression()
 storage()
 for path:int in 3:
  recall_path(path)
 quit()

func prepare(melee:bool,lesson:bool) -> Node:
 var cfg:=ConfigFile.new()
 cfg.set_value("bond","chosen",true)
 cfg.set_value("bond","hunt",lesson)
 cfg.set_value("fan","level",1 if lesson else 2)
 cfg.set_value("fan","melee",melee)
 cfg.set_value("gear","3",0)
 cfg.set_value("worn","3",true)
 cfg.set_value("bag","shards",23)
 assert(cfg.save("user://sanctuary_131.cfg")==OK)
 var g:Node=Scene.instantiate()
 root.add_child(g)
 g.entry_time=0
 return g

func trial(melee:bool) -> void:
 var g:Node=prepare(melee,false)
 g.collect_item(0,25)
 g.toggle_bag()
 g.open_item(0)
 g.use_copy()
 g.toggle_bag()
 g.toggle_bag()
 g.read_mastery()
 g.learn_cascade()
 g.close_tree()
 g.toggle_bag()
 g.free()
 g=Scene.instantiate()
 root.add_child(g)
 assert(g.fan.cascade_known and g.fan.melee==melee and g.shards==23 and g.fan.strike_power==9)
 g.entry_time=0
 g.pack.resize(3)
 g.hero.position=Vector3(-5.4,0,1.55)
 var first:=-1
 var minimum:=640
 for frame:int in 900:
  g._physics_process(DT)
  if g.fan.damage>0 and first<0:
   first=frame
  if first>=0 and frame-first<60:
   for foe:Node in g.pack:
    minimum=mini(minimum,foe.hp)
  if g.fan.kills==3 or g.dead:
   print("group ",melee," min=",minimum," time=",(frame+1)*DT," casts ",g.fan.near_casts,"/",g.fan.far_casts," kills ",g.fan.kills)
   break
 assert(minimum>0 and g.fan.kills==3)
 g.free()

func encounter(melee:bool) -> void:
 var g:Node=prepare(melee,true)
 g.hero.position=Vector3(0,0.05,-5.95)
 for i:int in 65:
  g._physics_process(DT)
 assert(g.liberated!=melee)
 if melee:
  g.hero.position=Vector3(0,0.05,-3.65)
 for i:int in 125:
  g._physics_process(DT)
 assert(g.first_hunt and g.liberated)
 g.free()
 g=Scene.instantiate()
 root.add_child(g)
 assert(g.liberated)
 g.hero.position=g.ALTAR
 g._physics_process(DT)
 assert(not g.first_hunt)
 g.free()
 g=Scene.instantiate()
 root.add_child(g)
 assert(not g.first_hunt)
 print("First Bond complete ",melee)
 g.free()

func jump(side:int,steer:int) -> void:
 var g:Node=prepare(false,false)
 var h:Node=g.hero
 h.position=Vector3(side*3.19,5.05,-8.28 if side!=0 else -8.02)
 h.stick=Vector2(side,0) if side!=0 else Vector2.DOWN
 h._physics_process(DT)
 assert(h.high_glide)
 for i:int in 100:
  h.stick=Vector2.ZERO
  if steer>0 and i>=steer:
   h.stick=Vector2(-side,1).normalized() if side!=0 else Vector2.RIGHT
  h._physics_process(DT)
  if h.falling or not h.airborne:
   break
 print("landing ",side," steer ",steer," roll ",h.rolling," fall ",h.falling," ",h.position)
 if not h.falling:
  var pt:Vector3=h.position
  assert(h.rolling==(steer>0))
  for i:int in 10:
   h._physics_process(DT)
  if steer>0:
   assert(h.position.distance_to(pt)>0.45)
  else:
   assert(h.compression>0.2)
 g.free()

func regression() -> void:
 var g:Node=prepare(false,false)
 g.toggle_bag()
 g.show_gear_help()
 assert(g.practice_button.visible)
 g.practice_button.pressed.emit()
 assert(g.practicing and not g.bag.visible)
 g.hero.position=Vector3(0,0.05,-5.8)
 for i:int in 130:
  g._physics_process(DT)
 assert(g.liberated)
 g.hero.position=g.ALTAR
 g._physics_process(DT)
 assert(not g.practicing and not g.first_hunt)
 var h:Node=g.hero
 for side:int in [-1,0,1]:
  h.position=Vector3(side*3.94,0.05,-8.08 if side!=0 else -6.84)
  h.ground_velocity=Vector2.ZERO
  h.stick=Vector2(-side,0) if side!=0 else Vector2.UP
  for i:int in 190:
   h._physics_process(DT)
   h._process(DT)
   if h.climbing:
    h.stick=Vector2.ZERO
  assert(h.position.y>5 and not h.airborne)
 h.position=Vector3(14.94,0.05,-8.35)
 for i:int in 85:
  h.stick=Vector2(h.position.x-13,h.position.z+8.35).normalized().orthogonal()
  h._physics_process(DT)
  assert(not h.airborne)
 h.stick=Vector2(h.position.x-13,h.position.z+8.35).normalized()
 for i:int in 5:
  h._physics_process(DT)
 assert(h.airborne and not h.rolling)
 g.free()
 print("practice, front, sides, island edge pass")

func storage() -> void:
 var g:Node=prepare(false,false)
 g.collect_item(10,44)
 assert(not g.worn[10] and g.ranks[10]<0)
 g.toggle_bag()
 g.open_item(0)
 g.use_copy()
 assert(g.worn[0] and g.types[0]==10 and g.extra_regen>0.0 and g.fan.strike_power==8)
 g.collect_item(0,25)
 g.open_item(0)
 g.use_copy()
 assert(g.types[10]==0 and g.fan.strike_power==9)
 g.collect_item(0,25)
 g.open_item(0)
 g.use_copy()
 assert(g.picking_ring)
 g.replace_ring(0)
 assert(g.fan.strike_power==10 and g.extra_regen==0 and g.spares[0][0]==10)
 g.collect_item(4,55,1)
 g.collect_item(4,55,1)
 g.open_item(0)
 g.scrolls[1]=2
 g.level_current()
 g.use_copy()
 assert(g.worn[4] and g.gear_levels[4]==2)
 g.open_item(0)
 g.use_copy()
 assert(g.gear_levels[4]==1 and g.spares[0][2]==2)
 g.open_item(0)
 g.dismantle()
 assert(g.shards==25 and g.scrolls[1]==2)
 g.select_slot(3)
 g.use_copy()
 assert(not g.armed() and not g.recall.visible)
 g.toggle_bag()
 g.free()
 g=Scene.instantiate()
 root.add_child(g)
 assert(g.spares.size()==2 and g.types[10]==0 and g.types[0]==0 and g.worn[4] and not g.armed())
 g.toggle_bag()
 g.open_item(0)
 g.use_copy()
 assert(g.armed() and g.fan.strike_power==10)
 for i:int in 24:
  g.collect_item(2,22)
 g.page_turn(2)
 g.open_item(2)
 assert(g.spare_index==22)
 g.toggle_bag()
 g.free()
 print("Bag swap refund rings paging reload PASS")

func recall_path(path:int) -> void:
 var g:Node=prepare(false,false)
 var f:Node=g.fan
 g.pack.resize(1)
 g.pack[0].position=Vector3(4,0,0)
 for j:int in 80:
  f.tick(DT,Vector3.ZERO,g.pack,true)
 var hp:int=g.pack[0].hp
 var frames:Dictionary={}
 var maximum:=0.0
 for j:int in 92:
  var last:Array[Vector3]=[]
  for b:Node in f.blades:
   last.append(b.display.position)
  var x:=0.0 if path==0 else (j if path==1 or j<22 else 44-j)*DT*5.0
  f.tick(DT,Vector3(x,0,0),g.pack,false)
  for i:int in 12:
   var b:Node=f.blades[i]
   maximum=maxf(maximum,b.display.position.distance_to(last[i]))
   if not b.returning and not frames.has(i):
    frames[i]=j
 assert(hp==g.pack[0].hp and frames.size()==12)
 print("Return ",path," max step ",maximum," dock frames ",frames.values())
 g.free()

func expedition() -> void:
 var g:Node=prepare(false,true)
 g.loot_rng.seed=123
 g.hero.position=Vector3(0,0.05,-5.9)
 for i:int in 120:
  g._physics_process(DT)
 assert(g.liberated)
 g.hero.position=g.ALTAR
 g._physics_process(DT)
 assert(g.east_stage==1)
 g.hero.position=g.cache.position
 g._physics_process(DT)
 assert(g.east_stage==2 and g.spares[0][1]==25 and not g.worn[0])
 g.toggle_bag()
 g.open_item(0)
 g.use_copy()
 g.toggle_bag()
 assert(g.fan.strike_power==9)
 var ticks:=0
 for step:int in 4200:
  ticks+=1
  var angle:=PI+step*DT*1.42
  var aim:=Vector3(13,0.05,0)+Vector3(cos(angle),0,sin(angle))*3.1 if step>=70 else Vector3(10.3,0.05,-2.1)
  var dir:Vector3=g.hero.position.direction_to(aim)
  g.hero.stick=Vector2(dir.x,dir.z)
  g.hero._physics_process(DT)
  g._physics_process(DT)
  if g.dead or g.east_stage==3:
   break
 print("East stage ",g.east_stage," HP ",g.health," time ",ticks*DT," pos ",g.hero.position," boss ",g.pack[8].hp)
 assert(g.east_stage==3 and not g.dead)
 g.hero.stick=Vector2.ZERO
 var idx:=-1
 for i:int in g.spares.size():
  if g.item_style(g.spares[i])==2:
   idx=i
 assert(idx>=0 and g.armed() and not g.claws_on())
 g.toggle_bag()
 g.open_item(idx)
 g.use_copy()
 g.toggle_bag()
 assert(g.claws_on() and not g.fan.visible)
 var xp:int=g.weapon_xp
 g.award_xp(65)
 assert(g.weapon_xp==xp and g.claws.level==2)
 g.toggle_bag()
 g.read_mastery()
 g.learn_cascade()
 g.close_tree()
 g.toggle_bag()
 g.free()
 g=Scene.instantiate()
 root.add_child(g)
 assert(g.claws_on() and g.claws.dance_known and g.east_stage==3)
 g.hero.position=Vector3(-5.4,0,1.55)
 g.entry_time=0
 var danced:=false
 for j:int in 145:
  g._physics_process(DT)
  danced=danced or g.claws.hunt==g.claws.Hunt.DANCE
 assert(danced and g.pack[0].hp<640 and g.fan.damage==0)
 print("Claws PASS ",g.pack[0].hp," swings ",g.claws.swings)
 g.free()
