extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 var pos:=g.PRACTICE_AT
 var ids:=g.pack.duplicate()
 var stats:=[g.player_xp,g.weapon_xp,g.goal(),g.count,g.hero.recent.duplicate(),g.primary(3),g.shards,g.health]
 g.use_training_portal()
 assert(not g.training)
 g.hero.position=pos
 g.training_ui(0.1)
 assert(g.practice_prompt.visible)
 g.practice_prompt.pressed.emit()
 assert(g.training and g.practice_targets.size()==12)
 for mode:int in [0,1,2]:
  g.start_drill(mode)
  for i:int in 300:g.training_tick(1.0/60.0)
  assert(g.practice_hits==0 and g.practice_elapsed==0 and g.test_fan.route.is_empty())
 assert(g.hero.position.distance_to(g.RETURN_AT)>1.85)
 g.hero.position=g.TARGET_CENTER+Vector3(0,0.05,1.4)
 for mode:int in [0,1,2]:
  g.start_drill(mode)
  g.practice_targets[0].take_hit(120)
  assert(g.practice_total==[120,90,72][mode])
  g.start_drill(mode)
  for i:int in 1850:g.training_tick(1.0/60.0)
  print("mode ",mode," hits ",g.practice_hits," damage ",g.practice_total," time ",g.practice_elapsed)
  assert(g.practice_total>0 and g.practice_elapsed>=30.0)
  assert(g.practice_log.has("Basic"))
 g.hero.position=g.RETURN_AT
 g.use_training_portal()
 assert(not g.training and g.hero.position==pos and g.pack==ids)
 assert(stats==[g.player_xp,g.weapon_xp,g.goal(),g.count,g.hero.recent,g.primary(3),g.shards,g.health])
 g.fan.change_stance(true)
 g.apply_gear()
 g.use_training_portal()
 g.hero.position=g.TARGET_CENTER+Vector3(0,0.05,0.7)
 for i:int in 240:g.training_tick(1.0/60.0)
 assert(g.practice_total>0)
 g.hero.position=g.RETURN_AT
 g.use_training_portal()
 g.install([3,30,1,0,0,1,2,1,9])
 g.apply_gear()
 g.use_training_portal()
 g.hero.position=g.TARGET_CENTER+Vector3(0,0.05,0.7)
 for i:int in 240:g.training_tick(1.0/60.0)
 assert(g.practice_total>0 and g.practice_log.has("Bleed"))
 g.hero.position=g.RETURN_AT
 g.use_training_portal()
 await process_frame
 await process_frame
 print("PASS portal, arena, DPS, Fan styles, Claws, return and field preservation")
 quit()
