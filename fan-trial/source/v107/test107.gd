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
 t.lab_select(0)
 t.lab_apply()
 t.open_gear()
 var baseline: float=t.boss_dps
 assert(t.gear_panel.visible and t.worn.count(-1)==16)
 for id: int in [0,1,2,3,4,5,6,7,8,9,11,16]:
  t.pick_gear(id)
  var predicted: float=t.benchmark(t.combat.ranks,t.kit_plan(id))
  t.gear_equip.pressed.emit()
  assert(is_equal_approx(t.boss_dps,predicted))
 assert(t.worn[8]==8 and t.worn[9]==9 and t.combat.gear_armor>0 and t.combat.gear_health>0)
 assert(t.boss_dps>baseline and t.combat.penetration()==0)
 t.pick_gear(10)
 t.switch_ring()
 t.equip_gear()
 assert(t.worn[9]==10 and t.worn[8]==8)
 t.pick_gear(16)
 var before: float=t.boss_dps
 t.upgrade_gear()
 assert(t.levels[16]==2 and t.shards==1979 and t.boss_dps>before)
 t.gear_toggle.pressed.emit()
 assert(is_equal_approx(t.boss_dps,baseline))
 t.toggle_gear()
 t.worn.fill(-1)
 t.gear_load()
 assert(t.worn[15]==16 and t.levels[16]==2 and t.worn[9]==10)
 t.pick_gear(18)
 t.equip_gear()
 assert(t.worn[1]==18)
 for id: int in [12,13,14,15,16]:
  t.pick_gear(id)
  t.equip_gear()
  assert(t.active_slot()==id-1)
  if not t.worn.has(id):
   t.equip_gear()
  assert(t.worn.has(id))
 t.levels[16]=200
 t.upgrade_gear()
 assert(t.levels[16]==200)
 t.pick_gear(1)
 assert(t.gear_info.get_minimum_size().x<=375 and t.gear_info.get_minimum_size().y<=198)
 t.levels.fill(1)
 t.worn.assign([0,1,2,3,4,5,6,7,8,9,11,12,13,14,15,16])
 t.gear_panel.hide()
 for btn: Button in buttons:
  btn.pressed.emit()
  for p: int in 3:
   t.preset_buttons[p].pressed.emit()
   var equipped_model: RefCounted=t.combat
   assert(equipped_model.gear_health>0 and equipped_model.gear_armor>0)
   for y: int in [580,165]:
    equipped_model.reset(5)
    equipped_model.hero=Vector2(200,y)
    var initial: float=0.0
    for frame: int in 1800:
     equipped_model.step(1.0/60,Vector2.ZERO)
     if frame==299:
      initial=(equipped_model.basic_total+equipped_model.skill_total)/5.0
    print("EQUIPPED ",btn.text," ",p," ",y," ",initial," ",(equipped_model.basic_total+equipped_model.skill_total)/30.0)
   t.reset()
 print("GEAR_PASS")
 print("ALL_PASS")
 quit()
