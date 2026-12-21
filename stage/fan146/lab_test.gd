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
 g.lab_lv=5
 g.loadout=1
 g.outfit=0
 g.fan.change_stance(false)
 for n:int in [1,3,12]:
  var previous:=0
  for rank:int in [0,1,3]:
   g.group_test=n==12
   g.trio=n==3
   g.prepare()
   for step:int in rank:g.fan.book.ranks[g.fan.book.BLADE_NODES[step]]=1
   g.apply_gear()
   print("CHECK fixed targets=",n," blades=",g.fan.book.blades())
   g.active_test=true
   for i:int in 3600:g.lab_step()
   assert(g.fan.far_casts>=previous)
   previous=g.fan.far_casts
   assert(g.fan.far_casts<=24)
   await process_frame
 g.trio=true
 g.group_test=false
 g.prepare()
 var f:=g.fan
 var left:=g.pack[0]
 var right:=g.pack[1]
 for i:int in f.storm_threshold():f.charge(left,g.hero.position,g.pack)
 assert(f.storms.size()==1)
 var original:=f.storms[0]
 var anchor:=original.anchor
 for i:int in 30:f.advance_storm(1.0/60,g.pack)
 for i:int in f.storm_threshold():f.charge(right,g.hero.position,g.pack)
 assert(f.storms.size()==2 and original.anchor!=f.storms[1].anchor)
 assert(original.anchor==anchor and original.pulses==1 and f.storms[1].pulses==0)
 var second:=f.storms[1]
 var remainder:=f.storm_meter
 print('CHECK remainder ',remainder)
 assert(is_zero_approx(remainder))
 for i:int in 125:f.advance_storm(1.0/60,g.pack)
 assert(f.storms.size()==1 and original.pulses==4 and second.pulses==3)
 for i:int in 30:f.advance_storm(1.0/60,g.pack)
 assert(f.storms.is_empty() and second.pulses==4 and f.far_casts==2 and f.storm_meter==remainder)
 print("PASS independent overlapping storms and no feedback")
 g.lab_click(5)
 g.close_tree()
 print("PASS complete")
 quit()
