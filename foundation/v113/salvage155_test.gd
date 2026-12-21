extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 g.toggle_bag()
 g.spares.clear()
 for i:int in 13:g.collect_item(1,20)
 g.collect_item(0,30)
 g.collect_item(10,29)
 g.collect_item(4,29,1,2)
 g.collect_item(3,10,2)
 g.collect_item(3,0)
 g.spares[0][5]=1
 g.collect_item(2,5)
 g.locks[g.stamp(g.spares[0])]=true
 g.collect_item(3,10)
 g.spares[0][2]=2
 g.spares[0][3]=10
 g.spares[0][4]=1
 g.collect_item(1,100)
 g.refresh_inventory()
 var total:=g.spares.size()
 var start:=g.shards
 var pages:=g.scrolls.duplicate()
 g.batch_open.pressed.emit()
 assert(g.batch_panel.visible and g.batch_action.disabled)
 g.batch_ranks[0].button_pressed=true
 g.refresh_batch()
 assert(g.batch_ids.size()==14 and g.batch_returns[0]==28)
 g.batch_types[0].button_pressed=false
 g.refresh_batch()
 assert(g.batch_ids.size()==13)
 g.batch_levels.button_pressed=false
 g.refresh_batch()
 assert(g.batch_ids.size()==14 and g.batch_returns[0]==38 and g.batch_returns[3]==1)
 g.batch_select(true)
 assert(g.batch_ids.size()==15)
 g.batch_all_rp.button_pressed=true
 g.refresh_batch()
 assert(g.batch_ids.size()==16)
 g.close_inventory_layer()
 assert(g.spares.size()==total and g.shards==start and not g.batch_panel.visible)
 g.open_batch()
 assert(g.batch_ids.is_empty())
 g.batch_select(true)
 g.batch_levels.button_pressed=false
 g.refresh_batch()
 assert(g.batch_ids.size()==16 and g.batch_returns[0]==42)
 g.collect_item(1,3)
 var newest:=g.stamp(g.spares[0])
 await process_frame
 await process_frame
 for btn:Button in g.batch_ranks:
  assert(btn.size.x<=175 and btn.size.y<=51)
 assert(g.batch_panel.visible and not g.batch_action.disabled)
 g.batch_action.pressed.emit()
 assert(g.spares.size()==total+1-16 and g.shards==start+42)
 assert(g.scrolls[2]==pages[2]+1 and g.scrolls[0]==pages[0] and g.scrolls[1]==pages[1])
 assert(g.stamp(g.spares[0])==newest and g.worn[3])
 g.salvage_batch()
 assert(g.shards==start+42)
 var other:=World.new()
 root.add_child(other)
 assert(other.shards==start+42 and other.spares.size()==g.spares.size())
 g.open_batch()
 g.batch_select(true)
 g.batch_all_rp.button_pressed=true
 g.refresh_batch()
 assert(g.batch_ids.size()==3)
 g.locks[newest]=true
 g.salvage_batch()
 assert(g.batch_panel.visible and g.shards==start+42 and g.batch_ids.size()==2)
 print("PASS batch filters, all pages, refunds, protected items, cancellation, new drops, reload and stale preview")
 quit()
