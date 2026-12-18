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
   for idx:int in 20:
    assert(g.caps()[idx]>=1 and g.caps()[idx]<=5)
    var parent:int=g.needs()[idx]
    if parent>=0:
     assert(g.caps()[idx]<=3)
     if g.needs()[parent]>=0:
      assert(g.caps()[idx]==1)
     if g.ranks[idx]>0:
      var invalid:Array[int]=g.ranks.duplicate()
      invalid[parent]-=1
      assert(not g.valid_build(invalid))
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
 assert(t.gear_panel.is_visible_in_tree() and t.gear_panel.size==Vector2(400,720))
 await process_frame
 for widget:Button in t.bag_cells+t.gear_slots:
  assert(Rect2(0,0,400,720).encloses(widget.get_rect()))
  for peer:Button in t.bag_cells+t.gear_slots:
   assert(widget==peer or not widget.get_rect().intersects(peer.get_rect()))
 for idx:int in 14:
  t.bag_cells[idx].pressed.emit()
  await process_frame
  assert(t.gear_pick==idx and t.sheet.is_visible_in_tree())
  assert(t.gear_head.text.contains(t.ITEMS[idx][3]))
  t.sheet.hide()
 t.tap_bag(0)
 assert(t.bag_cells.size()==14 and t.gear_slots.size()==7)
 assert(t.rows_box.custom_minimum_size.y<=389)
 for id in 14:
  assert(t.BONUSES[id].size()==14 and t.primary_lines(id).size()>=3)
 t.wear_set(7)
 t.pick_gear(5)
 t.compare_gear()
 t.equip_gear()
 t.lock_item()
 t.wear_set(7)
 assert(t.worn[5]==5)
 t.lock_item()
 assert(not t.ascend_item(5))
 var majors:int=0
 var original:float=t.rolled(5,1)
 for stage in 14:
  t.upgrade_gear(true)
  assert(t.levels[5]==t.LIMIT[stage])
  var saved:int=t.essence
  t.essence=0
  assert(not t.ascend_item(5))
  t.essence=saved
  t.upgrade_gear(false)
  assert(t.stages[5]==stage+1 and t.essence==saved-t.COST[stage+1])
  if t.major(stage+1):
   majors+=1
 t.upgrade_gear(true)
 assert(majors==7 and t.levels[5]==200 and not t.ascend_item(5))
 assert(t.rolled(5,1)==original and t.gear_upgrade.disabled)
 t.gear_load()
 assert(t.stages[5]==14 and t.levels[5]==200 and t.worn[5]==5)
 t.gear_panel.hide()
 t.levels.fill(1)
 for btn: Button in buttons:
  btn.pressed.emit()
  var start:int=0 if t.attack_type()==10 else 7
  for stage:int in [0,7,14]:
   t.levels.fill(1 if stage==0 else t.LIMIT[stage])
   t.stages.fill(stage)
   for mix:int in range(-1,7):
    t.worn.fill(-1)
    for i:int in 7:
     t.worn[i]=(7-start if mix==i else start)+i
    t.reset()
    var g:RefCounted=t.combat
    var totals:Array=t.gear_totals(t.worn)
    assert(is_equal_approx(g.lab[0],totals[t.attack_type()]+t.lab_values[0]))
    if mix==-1 and btn==buttons[0] or mix==-1 and btn==buttons[1]:
     print("TOTAL ",start," ",stage," ",totals)
    for y:int in [580,165]:
     g.reset(5)
     g.hero=Vector2(200,y)
     for frame:int in 900:
      g.step(1.0/60,Vector2.ZERO)
     print("MIX|",btn.text,"|",stage,"|",mix,"|",y,"|",(g.basic_total+g.skill_total)/15.0)
 print("ALL_PASS")
 quit()
