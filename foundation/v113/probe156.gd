extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 g.hero.position=g.PRACTICE_AT
 g.use_training_portal()
 g.hero.position=g.TARGET_CENTER+Vector3(0,0.05,1.4)
 for pair:Array in [[1,1],[11,1],[11,11],[21,21],[50,50]]:
  g.player_level=pair[0]
  g.weapon_level=pair[1]
  g.apply_gear()
  for extra:float in [0.0,0.01,0.10]:
   g.start_drill(1)
   g.test_fan.tempo+=extra
   for i:int in 1900:g.training_tick(1.0/60.0)
   print(pair," tempo ",g.test_fan.tempo," dmg ",g.test_fan.strike_power," HP ",g.health_limit," hits ",g.practice_hits," DPS ",g.practice_total/30.0)
   await process_frame
 quit()
