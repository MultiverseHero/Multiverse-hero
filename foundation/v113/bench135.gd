extends SceneTree
const Scene:=preload("res://sanctuary.tscn")
const DT:=1.0/60
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 if not OS.get_environment("XDG_DATA_HOME").contains("/cascade-qa-") or OS.has_feature("web"):
  quit(1)
  return
 for scenario:String in ["single","pack","rush","hold","ridge","ranged"]:
  for build:int in 3:
   trial(scenario,build)
 quit()

func trial(scenario:String,build:int) -> void:
 var cfg:=ConfigFile.new()
 cfg.set_value("bond","chosen",true)
 cfg.set_value("bond","hunt",false)
 cfg.set_value("fan","level",2)
 cfg.set_value("gear","3",0)
 cfg.set_value("worn","3",true)
 cfg.set_value("bag","shards",23)
 assert(cfg.save("user://sanctuary_131.cfg")==OK)
 var g:Node=Scene.instantiate()
 root.add_child(g)
 if build>0:
  g.collect_item(0,25)
  g.equip_item(0)
 if build==2:
  g.toggle_bag()
  g.tree_button.pressed.emit()
  assert(g.unlock.visible)
  g.unlock.pressed.emit()
  g.tree_back.pressed.emit()
  g.toggle_bag()
  g.free()
  g=Scene.instantiate()
  root.add_child(g)
 assert(g.fan.cascade_known==(build==2) and g.shards==23 and g.fan.strike_power==(8 if build==0 else 9))
 g.loot_rng.seed=156
 g.entry_time=0
 g.grace=0
 g.watch_paid=true
 var size_before:int=g.pack.size()
 if scenario=="ranged":
  var caster:Node=g.pack[4]
  g.pack.clear()
  g.pack.append(caster)
  g.hero.position=caster.position+Vector3(0,0,4.3)
 elif scenario=="ridge":
  g.hero.position=Vector3(0,4,37)
 elif scenario=="single" or scenario=="pack":
  g.pack.resize(3 if scenario=="pack" else 1)
  g.hero.position=Vector3(-5.4,0,1.55)
 else:
  g.hero.position=Vector3(0,4,46)
 var opening_min:=640
 var first:=-1
 var elapsed:=0.0
 var first_kill:=0.0
 for frame:int in 3600:
  if scenario=="ridge":
   var z:float=g.hero.position.z+0.5
   g.hero.stick=Vector2(g.SkyRoute.trail(z)-g.hero.position.x,0.5).normalized()
   g.hero._physics_process(DT)
  elif scenario=="rush":
   g.hero.stick=Vector2.DOWN
   g.hero._physics_process(DT)
  elif scenario=="hold":
   g.hero.stick=Vector2.DOWN if g.hero.position.z<52 else Vector2.ZERO
   g.hero._physics_process(DT)
  g._physics_process(DT)
  elapsed=(frame+1)*DT
  if g.fan.damage>0 and first<0:
   first=frame
  if first>=0 and frame-first<60:
   for foe:Node in g.pack:
    opening_min=mini(opening_min,foe.hp)
  if g.fan.kills and first_kill==0:
   first_kill=elapsed
  if g.fan.kills>=g.pack.size() or g.ridge_found or g.dead:
   break
 print("RESULT ",scenario," ",build," t=%.2f first=%.2f"%[elapsed,first_kill]," kills=",g.fan.kills," open_min=",opening_min," hp=",g.health," shrine=",g.ridge_found," z=%.2f"%g.hero.position.z," casts=",g.fan.near_casts,"/",g.fan.far_casts," pack=",size_before)
 g.free()
