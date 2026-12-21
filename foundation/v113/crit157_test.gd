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
 g.start_drill(1)
 assert(not g.trial_crit and g.test_fan.crit_rate==g.fan.crit_rate)
 g.crit_mode_btn.pressed.emit()
 for rate:float in [0.07,0.14,0.42,0.77,1.0]:
  assert(is_equal_approx(g.test_fan.crit_rate,rate))
  for i:int in 1850:g.training_tick(1.0/60.0)
  g.update_crit_summary()
  print(g.crit_summary.text," / ",g.practice_hits," DPS ",g.practice_total/30.0)
  if rate==1.0:assert(g.practice_hits>0 and g.practice_hits==g.test_fan.trial_crits)
  g.crit_bonus_btn.pressed.emit()
 g.current_crit_btn.pressed.emit()
 assert(g.test_fan.crit_rate==0 and g.fan.crit_rate==0)
 g.hero.position=g.RETURN_AT
 g.use_training_portal()
 g.install([3,0,1,0,0,1,2,1,9])
 g.apply_gear()
 g.use_training_portal()
 g.crit_mode_btn.pressed.emit()
 assert(is_equal_approx(g.test_claws.crit_rate,0.10))
 g.cycle_trial_bonus()
 assert(is_equal_approx(g.test_claws.crit_rate,0.20))
 g.hero.position=g.RETURN_AT
 g.use_training_portal()
 assert(g.claws.crit_rate==0 and g.claws.trial_rng==null and g.fan.trial_rng==null)
 print("PASS crit trial")
 quit()
