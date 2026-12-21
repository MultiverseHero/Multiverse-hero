extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 const World:=preload("res://sanctuary.gd")
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 var f:=g.fan
 var b:=f.book
 for i:int in g.pack.size():
  var foe:=g.pack[i]
  var cap:=256 if i<6 else (1920 if foe.elite else 640)
  assert(foe.hp==cap)
  foe.take_hit(cap/2)
  assert(is_equal_approx(foe.bar.scale.x,0.5))
  foe.hp=0
  foe.cooldown=0
  foe.step(0.1,Vector3.ONE*80,false)
  assert(foe.hp==cap)
 print("PASS HP bars, respawn and later enemies")
 assert(b.left()==0)
 b.picked=3
 b.edit(g,1)
 assert(b.ranks[3]==0)
 g.weapon_level=2
 g.apply_gear()
 assert(b.left()==1)
 var start:=f.strike_power
 b.picked=9
 b.edit(g,1)
 assert(b.spent(b.ranks)==0)
 b.picked=0
 b.edit(g,1)
 assert(f.strike_power==start+1)
 b.edit(g,-1)
 b.picked=2
 var hp_before:=g.health_limit
 b.edit(g,1)
 assert(g.health_limit==hp_before+5 and g.dodge>0.0)
 b.edit(g,-1)
 var prior_save:=ConfigFile.new()
 prior_save.set_value("fan","node14",5)
 prior_save.set_value("fan","node3",1)
 prior_save.set_value("fan","alt_node0",1)
 prior_save.set_value("fan","alt_node11",1)
 b.load_data(prior_save,30,true)
 assert(b.returned==6 and b.ranks[3]==1 and b.other_ranks[0]==1)
 var build:=b.ranks.duplicate()
 build.fill(0)
 b.configure(60,0)
 for i:int in [0,9,6,12,5,19,14,7,20,15,8,1,3,21,17]:
  for j:int in b.CAPS[i]:
   build[i]+=1
   assert(b.valid(build))
 assert(b.extras(build)==3)
 b.ranks=build
 b.picked=9
 b.edit(g,-1)
 assert(not b.pending.is_empty() and b.pending[12]==0 and b.pending[21]==0)
 b.confirm(g,false)
 print("PASS row gates, migration, dependent refund, mixed attack and HP, all blades")
 g.weapon_level=30
 g.weapon_xp=23
 g.apply_gear()
 var legacy:=ConfigFile.new()
 legacy.set_value("fan","node3",5)
 legacy.set_value("fan","node0",1)
 legacy.set_value("fan","node9",4)
 legacy.set_value("fan","node6",1)
 legacy.set_value("fan","node20",0)
 legacy.set_value("fan","path0",33)
 b.load_data(legacy,30,true)
 f.cascade_known=true
 g.apply_gear()
 assert(b.blades()==4 and b.left()==18 and b.spec_left()==2 and b.path(0,0)==1)
 var original:=b.ranks.duplicate()
 b.swap(g,true)
 assert(f.melee and not f.cascade_known and b.spec_left()==3 and b.left()==29 and b.blades()==3)
 b.picked=3
 for i:int in 5:b.edit(g,1)
 b.select_branch(g,0)
 b.specialize(g,1,0)
 b.select_branch(g,-1)
 b.picked=1
 b.edit(g,1)
 assert(b.left()==23 and b.path(0,1)==0 and b.path(0,0)==-1 and f.tempo>1.0)
 b.preset(g,-1)
 b.swap(g,false)
 assert(f.melee)
 b.confirm(g,false)
 b.swap(g,false)
 assert(not f.melee and b.ranks==original and b.path(0,0)==1 and b.path(0,1)==-1 and f.tempo==1.0)
 g.save_progress()
 var w:=World.new()
 root.add_child(w)
 assert(w.weapon_level==30 and w.weapon_xp==23 and not w.fan.melee)
 var book:=w.fan.book
 assert(book.ranks==original and book.path(0,0)==1)
 book.swap(w,true)
 assert(book.left()==23 and book.path(0,1)==0 and w.fan.cascade_known)
 book.preset(w,-1)
 book.confirm(w,true)
 assert(book.left()==29 and book.spec_left()==3 and not w.fan.cascade_known)
 book.swap(w,false)
 assert(book.ranks==original and book.path(0,0)==1)
 w.weapon_level=150
 w.apply_gear()
 assert(book.left()==49 and book.spec_left()==14)
 book.swap(w,true)
 assert(book.left()==60 and book.spec_left()==15)
 w.opening=true
 book.show_book(w)
 book.swap(w,false)
 assert(w.fan.melee and book.left()==60 and book.other_ranks==original)
 w.opening=false
 print("PASS independent mastery, specialization, legacy, reset, active bonuses, preview and disk reload")
 quit()
