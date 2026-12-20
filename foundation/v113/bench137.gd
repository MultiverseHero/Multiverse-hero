extends SceneTree
const Scene:=preload("res://sanctuary.tscn")
const DT:=1.0/60
func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 if OS.has_feature("web") or not OS.get_environment("XDG_DATA_HOME").contains("/v137-qa-"):
  quit(1)
  return
 for melee:bool in [false,true]:
  trial(melee)
  encounter(melee)
 for side:int in [-1,0,1]:
  for steer:int in [0,12,58]:
   jump(side,steer)
 regression()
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
 g.equip_item(0)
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
