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
 assert(g.stats_panel.visible and g.stat_values.size()==22)
 assert(g.stat_values[0].text==g.stat_number(g.fan.strike_power+g.fan.fraction))
 assert(g.stat_values[5].text=="20%")
 assert(g.stat_values[10].text==str(g.health_limit))
 assert(g.stat_values[14].text==g.stat_percent(100*g.dodge))
 assert(g.stat_values[15].text==g.stat_number(g.BASE_REGEN+g.extra_regen))
 assert(g.stat_values[19].text=="48")
 g.toggle_stats()
 assert(not g.stats_panel.visible and g.sorter.visible)
 g.collect_item(0,62)
 g.refresh_inventory()
 g.open_item(0)
 assert(g.chosen==0)
 g.use_copy()
 g.select_slot(-1)
 g.toggle_stats()
 assert(g.stats_panel.visible and g.worn[0])
 print("PASS 22 character stats, attack, basic, defense, regen, style SP, bag return and equip")
 g.queue_free()
 await process_frame
 await process_frame
 quit()
