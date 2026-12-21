extends SceneTree
const World:=preload("res://sanctuary.gd")
const Mob:=preload("res://sentinel.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 for i:int in g.pack.size():
  var m:=g.pack[i]
  assert(m.hp==[256,640,1920,720][0 if i<6 else (2 if i==8 else (1 if i<9 else 3))])
  assert(m.attack_damage==(12 if i<8 else (24 if i==8 else 15)))
  assert(m.armor==(0.0 if i<9 else 2.0))
 g.health=100
 g.armor=0
 g.dodge=0
 g.grace=0
 g.pack[9].resolved.emit(true)
 assert(g.health==85)
 var probe:=Mob.new()
 root.add_child(probe)
 for kind:int in 3:
  var previous:=[0,0,0.0]
  for lv:int in range(1,201):
   probe.configure_zone(lv,kind==1,kind==2)
   assert(probe.hp>=previous[0] and probe.attack_damage>=previous[1] and probe.armor>=previous[2])
   previous=[probe.hp,probe.attack_damage,probe.armor]
  print(kind," ",previous)
 probe.free()
 g.hero.position=g.PRACTICE_AT
 g.use_training_portal()
 for i:int in 14:g.shift_zone(1)
 assert(g.practice_targets[0].zone_level==200)
 g.practice_modes[4].pressed.emit()
 assert(g.practice_targets[0].hp==120000)
 g.start_drill(1)
 var target:=g.practice_targets[0]
 assert(target.max_health()==640000 and target.training_armor==75)
 target.take_hit(100)
 g.training_tick(0.5)
 target.take_hit(2000000)
 assert(g.practice_first==0.5 and g.practice_defeats==1 and target.hp==640000)
 g.start_drill(3)
 assert(g.practice_defeats==0 and g.practice_first<0 and g.practice_mode==1)
 g.start_drill(2)
 assert(g.practice_targets[0].training_armor==105)
 g.training_ui(0.2)
 print(g.practice_report.text)
 print("PASS 600 zone profiles, world hit, training, reset")
 quit()
