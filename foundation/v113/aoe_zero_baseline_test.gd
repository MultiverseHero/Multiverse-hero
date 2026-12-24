extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 g.weapon_level=10
 var expected:=[[357,4479,{"Basic":3484,"Storm":995}],[646,8589,{"Basic":7374,"Cascade":1215}],[215,2102,{"Leap":52,"Dance":1758,"Bleed":292}]]
 for style:int in [0,1,2]:
  if style==2:
   g.install([3,30,1,0,0,1,2,1,9])
  else:
   if g.fan.melee!=(style==1):g.fan.book.swap(g,style==1)
   g.fan.book.ranks[3]=1
   g.fan.cascade_known=true
  g.apply_gear()
  g.hero.position=g.PRACTICE_AT
  g.use_training_portal()
  assert(g.training)
  assert(g.test_fan.area_bonus==0.0 and g.test_claws.area_bonus==0.0)
  g.hero.position=g.TARGET_CENTER+Vector3(0,0.05,0.7)
  g.start_drill(0)
  for j:int in 1850:g.training_tick(1.0/60.0)
  assert([g.practice_hits,g.practice_total,g.practice_log]==expected[style])
  print("PASS zero AoE exact V168 baseline style ",style," ",g.practice_hits," hits ",g.practice_total," damage ",g.practice_log)
  g.hero.position=g.RETURN_AT
  g.use_training_portal()
 g.queue_free()
 await process_frame
 await process_frame
 quit()
