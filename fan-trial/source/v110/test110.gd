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
 t.tap_bag(0)
 var count:int=0
 var locked_count:int=0
 for row:Node in t.rows_box.get_children():
  if row.has_meta("locked"):
   count+=1
   if row.has_node("Padlock"):
    locked_count+=1
 assert(count==14 and locked_count==11 and t.rows_box.custom_minimum_size.y<=389)
 t.future_gear()
 assert(t.rows_box.size.y>600)
 t.future_gear()
 assert(t.rows_box.custom_minimum_size.y<500 and not t.future)
 assert(t.gear_pick==22 and t.sheet.visible)
 assert(t.primary_lines(22)==[10,9,2,8] and t.primary_lines(29)==[11,9,2,8])
 for id in [8,9,10]:
  t.pick_gear(id)
  if id==10:
   t.switch_ring()
  t.equip_gear()
 assert(t.worn[8]==8 and t.worn[9]==10)
 t.pick_gear(27)
 t.compare_gear()
 var predicted:float=t.benchmark(t.combat.ranks,t.kit_plan(27))
 t.equip_gear()
 assert(is_equal_approx(t.boss_dps,predicted))
 t.lock_item()
 t.equip_gear()
 assert(t.worn[5]==27)
 t.lock_item()
 assert(not t.ascend_item(27))
 var majors:int=0
 var original:float=t.rolled(27,1)
 for stage in 14:
  t.upgrade_gear(true)
  assert(t.levels[27]==t.LIMIT[stage])
  var saved:int=t.essence
  t.essence=0
  assert(not t.ascend_item(27))
  t.essence=saved
  t.upgrade_gear(false)
  assert(t.stages[27]==stage+1 and t.essence==saved-t.COST[stage+1])
  if t.major(stage+1):
   majors+=1
 t.upgrade_gear(true)
 assert(majors==7 and t.levels[27]==200 and not t.ascend_item(27))
 assert(t.rolled(27,1)==original and t.gear_upgrade.disabled)
 t.gear_load()
 assert(t.stages[27]==14 and t.levels[27]==200 and t.worn[5]==27)
 t.gear_panel.hide()
 t.levels.fill(1)
 t.stages[27]=0
 for btn: Button in buttons:
  btn.pressed.emit()
  var start:int=22 if t.combat==t.claws or t.combat.scythe or btn==buttons[0] else 29
  t.worn.assign([start,start+1,start+2,start+3,start+4,start+5,start+6,7,8,9,11,12,13,14,15,16])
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
