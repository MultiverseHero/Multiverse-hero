extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 const Lab:=preload("res://training.gd")
 var g:=Lab.new()
 root.add_child(g)
 var b:=g.fan.book
 g.weapon_level=60
 b.configure(60,0)
 b.ranks.fill(0)
 for j:int in 3:
  var id:int=b.BLADE_NODES[j]
  var gate:int=b.GATES[j]
  for other:int in [0,1,2,3,5,9,10,14,11,16]:
   while b.spent(b.ranks)<gate-1 and b.ranks[other]<b.CAPS[other]:b.ranks[other]+=1
  b.picked=id
  b.edit(g,1)
  assert(b.ranks[id]==0)
  for other:int in [0,1,2,3,5,9,10,14,11,16]:
   if b.ranks[other]<b.CAPS[other]:
    b.ranks[other]+=1
    break
  b.edit(g,1)
  assert(b.ranks[id]==1 and b.blades()==4+j)
  assert(b.reduce(0)[id]==0)
 assert(b.extras(b.reduce(6))==0)
 var cfg:=ConfigFile.new()
 b.save_data(cfg)
 cfg.erase_section_key("fan","node20")
 cfg.erase_section_key("fan","node21")
 cfg.set_value("fan","node6",5)
 b.load_data(cfg,60,false)
 assert(b.returned==2 and b.blades()==6 and b.left()==19)
 b.save_data(cfg)
 b.load_data(cfg,60,false)
 assert(b.returned==0 and b.left()==19 and b.blades()==6)
 print("PASS blades 10 20 40 migration")
 b.ranks.fill(0)
 b.picked=3
 b.branch=0
 b.ranks[3]=5
 g.weapon_level=b.SPEC_INTERVAL-1
 b.configure(g.weapon_level,0)
 b.specialize(g,0,0)
 assert(b.path(0,0)==-1)
 g.weapon_level=b.SPEC_INTERVAL
 b.configure(g.weapon_level,0)
 b.ranks[3]=4
 b.specialize(g,0,0)
 assert(b.spec_used(b.paths)==0)
 b.ranks[3]=5
 b.specialize(g,0,1)
 b.specialize(g,1,1)
 assert(b.path(0,0)==1 and b.path(0,1)==-1 and b.spec_left()==0)
 b.specialize(g,0,0)
 assert(b.path(0,0)==0 and b.spec_left()==0)
 b.save_data(cfg)
 b.load_data(cfg,g.weapon_level,false)
 assert(b.path(0,0)==0 and b.spec_left()==0)
 b.edit(g,-1)
 assert(not b.pending.is_empty())
 b.confirm(g,true)
 assert(b.ranks[3]==4 and b.spec_left()==1 and b.path(0,0)==-1)
 print("PASS specialization max rank, spend, swap, refund, reload")
 g.opening=true
 b.show_book(g)
 b.choose(g,6)
 b.edit(g,1)
 assert(b.ranks[6]==0)
 b.choose(g,3)
 b.select_branch(g,0)
 await process_frame
 print("PASS preview")
 quit()
