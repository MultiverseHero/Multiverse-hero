extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 var old:=ConfigFile.new()
 old.set_value("fan","node3",1)
 old.set_value("fan","alt_node0",1)
 g.fan.book.load_data(old,1,true)
 assert(g.fan.book.left()==0 and g.fan.book.spent(g.fan.book.ranks)==0 and g.fan.book.spent(g.fan.book.other_ranks)==0)
 g.weapon_level=2
 g.apply_gear()
 assert(g.fan.book.left()==1)
 g.east_stage=1
 g.first_hunt=false
 g.sync_goal()
 g.toggle_quest()
 assert(g.quest_reward.visible and g.quest_reward.text.contains("Sun Band"))
 g.east_stage=2
 g.sync_goal()
 assert(not g.quest_reward.visible)
 g.weapon_level=60
 g.apply_gear()
 var b:=g.fan.book
 for style:bool in [true,false]:
  b.swap(g,style)
  var plan:=b.ranks.duplicate()
  plan.fill(0)
  plan[0]=5
  plan[1]=3
  plan[12]=1
  assert(not b.valid(plan))
  plan[12]=0
  plan[1]=5
  plan[6]=1
  plan[14]=5
  plan[15]=2
  plan[17]=1
  assert(not b.valid(plan))
  plan[2]=1
  assert(b.valid(plan))
  b.ranks=plan.duplicate()
  assert(b.reduce(2)[17]==0)
  plan.fill(0)
  plan[0]=5
  plan[5]=5
  plan[19]=1
  assert(b.valid(plan))
  b.ranks=plan
  g.apply_gear()
  b.show_book(g)
  b.choose(g,19)
  g.close_tree()
 print("PASS total gates, skip rows, linked parents, refund and Skyfall/Frost Fang")
 g.toggle_bag()
 g.tab.pressed.emit()
 assert(g.stats_panel.visible and g.stat_values.size()==27 and g.stat_values[25].text=="0%" and g.stat_values[26].text=="0%")
 assert(g.stat_values[0].text==g.stat_number(g.fan.strike_power+g.fan.fraction))
 assert(g.stat_values[5].text=="20%")
 assert(g.stat_values[12].text==str(g.health_limit))
 assert(g.stat_values[16].text==g.stat_percent(100*g.dodge))
 assert(g.stat_values[17].text==g.stat_number(g.regen_rate()))
 assert(g.stat_values[21].text=="48")
 g.toggle_stats()
 assert(not g.stats_panel.visible and g.sorter.visible)
 g.collect_item(0,62)
 g.refresh_inventory()
 g.open_item(0)
 assert(g.chosen==0)
 g.shards=500
 g.legacy_cores=0
 g.refresh_inventory()
 g.rank_up()
 assert(g.rank_btn.disabled and g.shards==500 and g.tier(g.viewed())==1)
 g.legacy_cores=5000
 var quality:=int(g.viewed()[1])
 for step:int in range(2,11):
  g.refresh_inventory()
  assert(not g.rank_btn.disabled)
  g.rank_up()
  assert(g.tier(g.viewed())==step and g.viewed()[2]==1 and g.viewed()[1]==quality)
 g.use_copy()
 g.select_slot(-1)
 g.select_slot(0)
 g.scrolls[0]=99999
 g.scrolls[1]=99999
 g.scrolls[2]=99999
 g.shards=99999999
 for grade:int in range(10,16):
  var cap:int=g.CAPS[grade]
  var balance:=g.legacy_cores
  g.gear_levels[0]=cap-1
  g.rank_up()
  assert(g.tiers[0]==grade and g.legacy_cores==balance)
  g.level_item(0)
  assert(g.gear_levels[0]==cap)
  var left:=g.shards
  g.level_item(0)
  assert(g.gear_levels[0]==cap and g.shards==left)
  g.rank_up()
  assert(g.tiers[0]==mini(15,grade+1) and g.gear_levels[0]==cap and g.shards==left)
  assert(g.legacy_cores==balance-(240 if grade<15 else 0))
 g.save_progress()
 var reload_world:=World.new()
 root.add_child(reload_world)
 assert(reload_world.tiers[0]==15 and reload_world.gear_levels[0]==200)
 reload_world.queue_free()
 print("PASS Cores only, Mythic II at Lv1, Astral gates, Nexus cap and reload")
 g.select_slot(-1)
 g.toggle_stats()
 assert(g.stats_panel.visible and g.worn[0])
 print("PASS 27 character stats, attack, basic, defense, regen, style SP, bag return and equip")
 g.queue_free()
 await process_frame
 await process_frame
 quit()
