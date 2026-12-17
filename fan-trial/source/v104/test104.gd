extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var t: Node = load("res://trial.tscn").instantiate()
 root.add_child(t)
 await process_frame
 var buttons: Array = [t.style_buttons[0],t.style_buttons[1],t.pair_button,t.reap_button,t.staff_button,t.claw_tab]
 for btn: Button in buttons:
  btn.pressed.emit()
  await process_frame
  for p: int in 3:
   t.preset_buttons[p].pressed.emit()
   var g: RefCounted = t.combat
   var points: int = g.extra_rank
   for rank: int in g.ranks:
    points+=rank
   assert(points==60 and g.valid_build(g.ranks) and t.preset_buttons[p].text.begins_with("•"))
   for profile: int in 5:
    t.open_stats()
    t.lab_select(profile)
    t.lab_apply()
    assert(g.penetration()<=60 and g.attack_speed_bonus()<=3.5 and g.walk_bonus()<=2.5 and g.critical_chance()<=1)
    if profile==0:
     assert(g.penetration()==0 and is_equal_approx(g.enemy_factor(500),0.6))
    if profile==4:
     g.lab[4]=120
     assert(g.penetration()==60)
     g.lab[4]=60
     assert(g.penetration()==60 and is_equal_approx(g.enemy_factor(60),1.0) and is_equal_approx(g.enemy_factor(0),1.66666667))
     g.health=1
     for blocked: String in ["Bleed","Poison","Skyfall Burn","Grave Knight","Phantom Sniper","Spectral Launcher"]:
      g.leech_hit(blocked)
     assert(g.health==1)
     for i: int in 6:
      g.leech_hit("Direct")
     assert(g.health==41)
     g.elapsed+=0.15
     g.leech_hit("Direct")
     assert(g.health==51)
    for y: int in [580,165]:
     g.reset(5)
     g.hero=Vector2(200,y)
     var burst: float=0
     for frame: int in 1800:
      g.step(1.0/60,Vector2.ZERO)
      if frame==299:
       burst=(g.basic_total+g.skill_total)/5.0
     for j: int in 13:
      if (j==0)==(y==580):
       assert(g.enemies[j].last_damage==0)
     assert(g.basic_total+g.skill_total>0)
     print("RESULT ",profile," ",btn.text," ",p," ",y," ",burst," ",(g.basic_total+g.skill_total)/30.0)
   t.reset()
 print("ALL_PASS")
 quit()
