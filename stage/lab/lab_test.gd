extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 const Lab:=preload("res://training.gd")
 var g:=Lab.new()
 root.add_child(g)
 for row:Array in [[0,0,0],[0,1,0],[0,1,1],[3,2,2],[5,3,0],[5,4,3]]:
  g.lab_lv=row[0]
  g.loadout=row[1]
  g.outfit=row[2]
  for melee:bool in [false,true]:
   g.fan.change_stance(melee)
   for group:bool in [false,true]:
    g.group_test=group
    g.prepare()
    assert(g.fan.melee==melee and g.fan.book.valid(g.fan.book.ranks))
    assert(g.loadout==0 or g.fan.cascade_known)
    g.active_test=true
    for i:int in 3600:g.lab_step()
    assert(g.fan.damage>0 and not g.active_test)
    if melee and g.loadout>0:assert(g.fan.near_casts>0)
    if not melee and g.loadout>0:assert(g.fan.far_casts>0)
    await process_frame
 g.lab_click(5)
 g.close_tree()
 print("PASS complete")
 quit()
