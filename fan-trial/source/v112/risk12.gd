extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var t: Node = load("res://trial.tscn").instantiate()
 root.add_child(t)
 await process_frame
 var buttons: Array = [t.style_buttons[0],t.style_buttons[1],t.pair_button,t.reap_button,t.staff_button,t.claw_tab]
 t.claw_tab.pressed.emit()
 t.preset_buttons[2].pressed.emit()
 t.wear_set(0)
 t.stages.fill(7)
 t.levels.fill(80)
 t.reset()
 var g:RefCounted=t.combat
 t.open_menu()
 t.pick(19)
 assert(t.info.text.contains("30% HP"))
 t.menu.hide()
 for frac:float in [1.0,0.34,0.30,0.12]:
  g.health=g.max_hp()*frac
  assert(g.pact_multiplier()==1.25)
  assert(is_equal_approx(g.health/g.max_hp(),minf(frac,maxf(0.30,frac-0.15))))
 g.take_damage(999999.0,0.0,false)
 assert(g.health==0)
 for y:int in [165,580]:
  for amount:float in [0.0,1.31,3.0]:
   g.reset(5)
   g.lab[7]=amount
   g.hero=Vector2(200,y)
   var hp:float=g.max_hp()
   var low:float=hp
   for f:int in 3600:
    g.step(1.0/60,Vector2.ZERO)
    low=minf(low,g.health)
   print("RISK ",y," ",amount," ",g.pact_casts," ",low/hp," ",g.health/hp," ",hp)
 print("PASS")
 quit()
