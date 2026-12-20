extends SceneTree
const Scene:=preload("res://sanctuary.tscn")
const DT:=1.0/60
func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 if OS.has_feature("web") or not OS.get_environment("XDG_DATA_HOME").contains("/v139-qa-"):
  quit(1)
  return
 for n:int in [1,3]:
  sweeps(n)
 for n:int in [6,12]:
  for k:int in [1,3]:
   metric(n,k)
 expedition()
 verify_live()
 mastery()
 wardrobe()
 health_curve()
 blade_progression()
 prologue_tree()
 print("PASS complete")
 quit()
func sweeps(n:int) -> void:
 var g:Node=prepare(true,false)
 g.fan.cascade_known=true
 g.pack.resize(n)
 g.hero.position=Vector3(-5,0,1)
 for i:int in n:
  g.pack[i].position=g.hero.position+Vector3(i*0.2,0,-1)
 var seen:Array[int]=[]
 var count:=0
 for frame:int in 800:
  var side:float=g.fan.sweep_side
  var casts:int=g.fan.near_casts
  for enemy:Node in g.pack:
   enemy.hp=640
  g.fan.tick(DT,g.hero.position,g.pack,true)
  if side!=g.fan.sweep_side:
   count+=1
  if casts!=g.fan.near_casts:
   seen.append(count)
  if count==13:
   break
 print("CHECK sweeps ",n," ",seen)
 assert(seen==[4,8,12])
 g.free()
func loot() -> void:
 var g:Node=prepare(false,false)
 g.loot_rng.seed=139
 for elite:bool in [false,true]:
  var bins:=[0,0,0]
  var first:=0
  var useful:=0
  for i:int in 100000:
   var count:int=g.roll_count(elite)
   bins[count]+=1
   if count>0:
    first+=1
   var gain:=false
   for j:int in count:
    var slot:int=g.loot_rng.randi_range(0,11)
    var item:=[slot,g.drop_rank(),1,0,0,0,0,g.drop_tier()]
    assert(item[1]<=70)
    var a:Array=g.modifiers(item)
    if slot!=3 and (a[6]>=1 or a[1]>=1 or a[3]>=1 or a[4]>=1):
     gain=true
   if gain:
    useful+=1
  print("METRIC elite ",elite," ",bins," first ",100000.0/first," useful ",100000.0/useful)
 g.free()
func cards() -> void:
 var g:Node=prepare(true,false)
 g.toggle_bag()
 for i:int in 12:
  for quality:int in range(1,6):
   g.collect_item(i,70,0,quality)
   g.open_item(0)
   assert(g.viewed()[2]==1)
   var before:Array=g.build_stats()
   var values:Array=g.modifiers(g.viewed())
   g.use_copy()
   var after:Array=g.build_stats()
   for j:int in 8:
    if i!=3:
     assert(is_equal_approx(after[j]-before[j],values[j]))
   g.select_slot(i)
   g.use_copy()
 g.toggle_bag()
 g.free()
 print("CHECK cards 60")
 g=prepare(false,false)
 g.collect_item(4,55,1,1)
 g.shards=100000
 g.scrolls[1]=100000
 g.legacy_cores=10000
 g.toggle_bag()
 g.open_item(0)
 for i:int in 203:
  g.level_item(4)
 assert(g.viewed()[2]==200 and g.tier(g.viewed())==5)
 g.use_copy()
 g.toggle_bag()
 g.free()
 g=Scene.instantiate()
 root.add_child(g)
 print("CHECK cap ",g.primary(4))
 assert(g.tiers[4]==5 and g.gear_levels[4]==200)
 g.toggle_bag()
 g.select_slot(4)
 g.use_copy()
 g.open_item(0)
 g.dismantle()
 assert(g.shards==100002 and g.scrolls[1]==100000)
 g.free()
func prepare(melee:bool,lesson:bool) -> Node:
 var cfg:=ConfigFile.new()
 cfg.set_value("bond","chosen",true)
 cfg.set_value("bond","hunt",lesson)
 cfg.set_value("fan","level",1 if lesson else 2)
 cfg.set_value("fan","melee",melee)
 cfg.set_value("gear","3",0)
 cfg.set_value("worn","3",true)
 cfg.set_value("bag","shards",23)
 assert(cfg.save("user://sanctuary_131.cfg")==OK)
 var g:Node=Scene.instantiate()
 root.add_child(g)
 g.entry_time=0
 return g

func expedition() -> void:
 var g:Node=prepare(false,true)
 g.loot_rng.seed=123
 g.hero.position=Vector3(0,0.05,-5.9)
 for i:int in 120:
  g._physics_process(DT)
 assert(g.liberated)
 g.hero.position=g.ALTAR
 g._physics_process(DT)
 assert(g.east_stage==1)
 g.hero.position=g.cache.position
 g._physics_process(DT)
 assert(g.east_stage==2 and g.spares[0][1]==25 and not g.worn[0])
 g.hero.position=g.GATE_ENTRY
 for step:int in 600:
  if not g.combat_active():break
  g._physics_process(DT)
 print("CHECK cache retreat ",g.combat_active()," health ",g.health," stage ",g.east_stage)
 assert(not g.combat_active())
 g.toggle_bag()
 g.open_item(0)
 g.use_copy()
 g.toggle_bag()
 assert(g.fan.strike_power==8 and g.fan.fraction>0)
 var ticks:=0
 for step:int in 4200:
  ticks+=1
  var angle:=PI+step*DT*1.42
  var aim:=Vector3(13,0.05,0)+Vector3(cos(angle),0,sin(angle))*3.1 if step>=70 else Vector3(10.3,0.05,-2.1)
  var dir:Vector3=g.hero.position.direction_to(aim)
  g.hero.stick=Vector2(dir.x,dir.z)
  g.hero._physics_process(DT)
  g._physics_process(DT)
  if g.dead or g.east_stage==3:
   break
 print("East stage ",g.east_stage," HP ",g.health," time ",ticks*DT," pos ",g.hero.position," boss ",g.pack[8].hp)
 assert(g.east_stage==3 and not g.dead)
 g.hero.stick=Vector2.ZERO
 var idx:=-1
 for i:int in g.spares.size():
  if g.item_style(g.spares[i])==2:
   idx=i
 assert(idx==-1)
 g.free()
func economy() -> void:
 var g:Node=prepare(false,false)
 for elite:bool in [false,true]:
  var found:=0
  var gear_gain:=0
  var paid:=0
  for trial:int in 5000:
   g.loot_rng.seed=trial+911
   var pages:=[0,0,0]
   var keep:=-1
   var scrap:=0
   for encounter:int in range(1,1001):
    var count:int=g.roll_count(elite)
    if g.loot_rng.randf()<(0.54 if elite else 0.24):
     var draw:float=g.loot_rng.randf()
     pages[0 if draw<0.30 else (1 if draw<0.84 else 2)]+=1
    for n:int in count:
     var slot:int=g.loot_rng.randi_range(0,11)
     var item:=[slot,g.drop_rank(),1,0,0,0,0,g.drop_tier()]
     if scrap==0 and keep<0:
      found+=encounter
     var a:Array=g.modifiers(item)
     if keep<0 and slot!=3 and (a[6]>=1 or a[1]>=1 or a[3]>=1 or a[4]>=1):
      keep=g.FAMILY[slot]
      gear_gain+=encounter
     else:
      scrap+=g.salvage_value(item)
    if keep>=0 and scrap>=g.shard_cost(0) and pages[keep]>=g.page_cost(0):
     paid+=encounter
     break
  print("METRIC 5000 starts elite=",elite," first=",found/5000.0," useful=",gear_gain/5000.0," paid=",paid/5000.0)
 g.free()
func fixtures() -> void:
 for mobile:bool in [false,true]:
  var g:Node=prepare(mobile,false)
  g.fan.cascade_known=true
  g.player_xp=49 if mobile else 37
  g.weapon_xp=22 if mobile else 27
  g.east_stage=1 if mobile else 2
  g.install([1,55,11,120,44,0,1,2])
  g.worn[1]=true
  g.spares.append([3,0,1,0,0,1,2])
  g.collect_item(10,45,0,1)
  g.save_progress()
  var content:=FileAccess.get_file_as_string("user://sanctuary_131.cfg")
  var file:=FileAccess.open("/tmp/"+("phone" if mobile else "desktop"),FileAccess.WRITE)
  file.store_string(content)
  file.close()
  g.free()

func metric(n:int,k:int) -> void:
 var g:Node=prepare(false,false)
 var f:Node=g.fan
 f.cascade_known=true
 g.pack.resize(k)
 if n==6:
  f.reset_wave()
 f.book.ranks[6]=5 if n==12 else 2
 var origin:=Vector3(-5,0,1)
 for j:int in k:
  g.pack[j].position=origin+Vector3(j*0.58,0,-2.7)
 var active:=0
 var first:=-1.0
 for frame:int in 3600:
  for foe:Node in g.pack:
   foe.hp=640
  f.tick(DT,origin,g.pack,true)
  if f.far_casts and first<0:
   first=(frame+1)*DT
  if not f.storms.is_empty():
   active+=1
 print("METRIC ",n,"/",k," ",first," casts ",f.far_casts," uptime ",active/36.0)
 g.free()

func verify_live() -> void:
 var g:Node=prepare(false,true)
 g.hero.position=g.SPOTS[0]
 g.update_stars()
 assert(g.count==0)
 g.first_hunt=false
 g.east_stage=1
 g.update_stars()
 assert(g.count==0)
 g.east_stage=3
 g.sync_goal()
 assert(g.target_for_quest()==g.stars[0])
 g.hero.position=g.SPOTS[1]
 g.update_stars()
 assert(g.count==0)
 g.hero.position=g.SPOTS[0]
 g.update_stars()
 assert(g.count==1 and g.target_for_quest()==g.chest)
 g.hero.position=g.SPOTS[1]
 g.update_stars()
 assert(g.count==1)
 g.save_progress()
 g.free()
 g=Scene.instantiate()
 root.add_child(g)
 assert(g.count==1 and g.target_for_quest()==g.chest)
 g.trail_clear=true
 g.hero.position=g.chest.position
 g.update_progress(DT)
 var xp:int=g.player_xp
 g.update_progress(DT)
 assert(g.claimed and g.count==2 and g.player_xp==xp)
 g.hero.position=g.SPOTS[1]
 g.update_stars()
 assert(g.count==3 and g.target_for_quest()==g.portal)
 print("PASS quest gates and restore")
 var f:Node=g.fan
 g.pack.resize(1)
 var foe:Node=g.pack[0]
 var spot:=Vector3(-4,0,1)
 foe.position=spot
 g.hero.position=spot+Vector3(0,0,2)
 g.collect_item(1,43)
 g.toggle_bag()
 g.open_item(0)
 g.collect_item(4,54)
 assert(not paused and g.viewed()[0]==1 and g.hero.menus_block_pointer)
 f.cascade_known=true
 f.start_storm(spot)
 var a:RefCounted=f.storms[0]
 for i:int in 31:
  f.advance_storm(DT,g.pack)
 g.update_combat_nav(DT)
 g.mastery_icon.pressed.emit()
 assert(not paused and not g.bag.visible and not g.fan.book.ui.visible and g.nav_tip.visible and not g.hero.menus_block_pointer)
 g.gear_open.pressed.emit()
 assert(not g.bag.visible)
 g.update_combat_nav(1.5)
 assert(not g.nav_tip.visible)
 var key:=InputEventKey.new()
 key.keycode=KEY_I
 key.pressed=true
 g._input(key)
 assert(not g.bag.visible and g.nav_tip.visible)
 print("PASS combat blocks bag, tree, keyboard, closes card")
 f.start_storm(spot+Vector3.RIGHT)
 var b:RefCounted=f.storms[1]
 g.hero.position=Vector3(11,0,0)
 for i:int in 125:
  f.tick(DT,g.hero.position,g.pack,false)
 assert(a.pulses==4 and b.pulses==3 and f.storms.size()==1)
 for i:int in 32:
  f.tick(DT,g.hero.position,g.pack,false)
 assert(b.pulses==4 and f.storms.size()==0 and f.far_casts==2 and f.storm_meter==0)
 foe.mode=0
 g.update_combat_nav(DT)
 g.toggle_bag()
 assert(g.bag.visible and not g.mastery_panel.is_visible_in_tree() and not g.fan.book.ui.visible)
 g.hero.position=spot+Vector3(0,0,1)
 g.entry_time=0
 var before:int=f.damage
 for i:int in 150:
  g._physics_process(DT)
 assert(f.damage>before)
 g.defeat()
 assert(not g.bag.visible)
 print("PASS live UI, storms, death")
 g.free()

func mastery() -> void:
 var g:Node=prepare(false,false)
 g.weapon_level=60
 g.apply_gear()
 var f:Node=g.fan
 var tree:RefCounted=f.book
 tree.configure(60,1.5)
 assert(is_equal_approx(tree.mult,2.33333333333))
 tree.configure(60,0.0)
 for m:bool in [true,false]:
  for foe:Node in g.pack:
   foe.mode=0
  f.change_stance(m)
  g.toggle_mastery()
  for k:int in 3:
   tree.preset(g,k)
   tree.confirm(g,true)
   assert(tree.left()>=0 and tree.valid(tree.ranks) and tree.ranks[3]==5)
   print("CHECK preset ",m,k," spent ",60-tree.left())
  tree.choose(g,3)
  tree.edit(g,-1)
  assert(tree.pending.size()==20 and tree.pending[4]==0 and tree.pending[18]==0)
  tree.confirm(g,false)
  g.close_tree()
  for path:int in [0,31]:
   tree.paths.assign([path,path,path])
   for i:int in 600:
    for j:int in 3:
     g.pack[j].hp=640
     g.pack[j].position=Vector3(-4+j*0.5,0,1)
    f.tick(DT,Vector3(-4,0,2),g.pack,true)
   f.clear_cascade()
   f.reset_wave()
   f.swing_clock=-1
 var planned:Array=tree.ranks.duplicate()
 g.save_progress()
 g.free()
 g=Scene.instantiate()
 root.add_child(g)
 assert(g.fan.book.ranks==planned and g.weapon_level==60 and not g.fan.melee)
 for enemy:Node in g.pack:
  enemy.mode=0
 g.toggle_mastery()
 tree=g.fan.book
 tree.preset(g,-1)
 assert(tree.ranks==planned and tree.pending.size()==20)
 g.pack[0].mode=2
 tree.confirm(g,true)
 assert(tree.ranks==planned)
 g.pack[0].mode=0
 tree.preset(g,-1)
 tree.confirm(g,true)
 assert(tree.left()==60 and not g.fan.cascade_known)
 print("PASS build reload and paths, refund and combat lock")
 g.free()

func wardrobe() -> void:
 var g:Node=prepare(true,false)
 g.toggle_bag()
 for style:int in 2:
  for i:int in [1,2,4,5,6,7,8]:
   for tier:int in range(1,6):
    g.collect_item(i,65,style,tier)
    g.sort_mode=2
    g.refresh_inventory()
    g.open_item(0)
    var item:Array=g.viewed()
    assert(item[0]==i and item[7]==tier)
    var delta:Array=g.modifiers(item)
    var before:Array=g.build_stats()
    var preview:Array=g.fixed_values(item)
    for row:int in range(1,tier+1):
     preview[g.line_stat(item,row)]+=g.line_amount(item,row)
    assert(delta==preview)
    g.use_copy()
    var panel:StyleBoxFlat=g.rows[i].get_theme_stylebox("normal")
    assert(panel.border_color==Color(g.RANK_COLORS[tier]))
    assert(g.slot_values[i].text=="R%d · 65%%"%tier)
    var after:Array=g.build_stats()
    for n:int in 15:
     assert(is_equal_approx(after[n]-before[n],delta[n]))
    g.select_slot(i)
    g.use_copy()
    assert(g.slot_values[i].text=="" and g.rows[i].get_theme_stylebox("normal").border_color==Color("#504052"))
 g.collect_item(1,70,0,1)
 g.collect_item(1,1,1,4)
 g.cycle_order()
 assert(g.tier(g.spares[g.ordering[0]])==5)
 g.cycle_order()
 assert(g.spares[g.ordering[0]][1]==70 and g.bag_values[0].text=="70%")
 g.cycle_order()
 assert(g.spares[g.ordering[0]][1]==1 and g.bag_values[0].text=="1%")
 g.toggle_bag()
 g.save_progress()
 g.free()
 g=Scene.instantiate()
 root.add_child(g)
 assert(g.spares.size()==72 and g.sort_mode==2)
 print("PASS 70 family cards and sorting, restored ",g.spares.size())
 g.free()

func blade_progression() -> void:
 var g:Node=prepare(false,false)
 var f:Node=g.fan
 var book:RefCounted=f.book
 assert(book.blades()==4 and f.strike_power==8)
 assert(g.amount_text(1,5.0)=="5%" and g.amount_text(2,1.5)=="1.5%" and g.amount_text(6,8.0)=="8")
 g.health=45
 g.award_xp(100)
 assert(g.player_level==2 and g.health_limit==102 and g.health==47)
 for j:int in [1,2,3,4,5]:
  g.install([3,40,1,0,0,0,0,j],3)
  g.apply_gear()
  assert(book.blades()==(6 if j>=3 else 4))
  assert(g.modifiers(g.primary(3))[6]==7+j)
 g.weapon_level=60
 var origin:=Vector3(-5,0,1)
 g.pack.resize(1)
 var target:Node=g.pack[0]
 target.position=origin+Vector3(0,0,-2.7)
 for tier:int in [3,1]:
  for rank:int in [0,1,2,3,4,5,0]:
   book.ranks[6]=rank
   g.install([3,0,1,0,0,0,0,tier],3)
   g.apply_gear()
   var expected:int=4+(2 if tier>=3 else 0)+int([0,1,2,4,6,8][rank])
   assert(book.blades()==expected)
   f.reset_wave()
   var hits:Dictionary={}
   var seen:int=0
   for b:Node in f.blades:
    b.credited=-1
    if b.display.visible:seen+=1
   assert(seen==expected)
   var launched:Dictionary={}
   var last_x:=-INF
   for frame:int in 240:
    target.hp=640
    f.tick(DT,origin,g.pack,true)
    for b:Node in f.blades:
     if b.state==1 and not launched.has(b):
      var launch_x:float=(f.hinge.transform.affine_inverse()*b.launch_from).x
      assert(launch_x>last_x)
      last_x=launch_x
      launched[b]=true
     if b.credited>=0:
      assert(b.display.visible)
      hits[b]=true
   print("CHECK blades ",expected," visible ",seen," credited ",hits.size())
   assert(hits.size()==expected and launched.size()==expected)
   print("PASS left to right ",expected)
   for frame:int in 90:f.tick(DT,origin,g.pack,false)
   for b:Node in f.blades:
    assert(not b.returning and b.state==0)
 f.reset_wave()
 g.weapon_level=5
 g.apply_gear()
 g.toggle_mastery()
 book.choose(g,6)
 book.edit(g,1)
 book.edit(g,1)
 print("CHECK postcombat rank ",book.ranks[6]," combat ",g.in_combat()," enemy ",target.mode," hint ",book.hint," SP ",book.left()," blades ",book.blades()," cap ",book.blade_cap()," preview ",book.preview," ranks ",book.ranks)
 g.free()
 g=prepare(false,false)
 book=g.fan.book
 for foe:Node in g.pack:foe.mode=0
 g.weapon_level=5
 g.apply_gear()
 g.toggle_mastery()
 assert(book.ui.visible)
 for state:int in [2,3,4]:
  g.pack[0].mode=state
  g.update_combat_nav(DT)
  assert(not book.ui.visible and not g.hero.menus_block_pointer)
  g.mastery_icon.pressed.emit()
  g.gear_open.pressed.emit()
  assert(not book.ui.visible and not g.bag.visible and g.nav_tip.visible)
  g.pack[0].mode=0
  g.update_combat_nav(DT)
  g.mastery_icon.pressed.emit()
  assert(book.ui.visible and not g.nav_tip.visible)
 book.choose(g,6)
 book.edit(g,1)
 book.edit(g,1)
 print("PASS combat controls")
 print("CHECK rank ",book.ranks[6]," combat ",g.in_combat()," ",book.hint," cap ",book.blade_cap())
 assert(book.ranks[6]==1)
 book.choose(g,3)
 if book.ranks[3]==0:book.edit(g,1)
 var points:int=book.left()
 book.select_branch(g,0)
 assert(book.paths[0]==-1)
 book.specialize(g,2,0)
 assert(book.left()==points)
 for j:int in 5:
  assert(book.path(0,j)==(0 if j==2 else -1))
 g.save_progress()
 g.free()
 g=Scene.instantiate()
 root.add_child(g)
 book=g.fan.book
 assert(book.left()==points and book.path(0,2)==0 and book.path(0,1)==-1 and book.blades()==5)
 var cfg:=ConfigFile.new()
 cfg.set_value("fan","node6",5)
 cfg.set_value("fan","path0",10)
 book.load_data(cfg,8,false)
 assert(book.left()==7 and book.ranks[6]==1 and book.returned==4)
 for j:int in 5:assert(book.path(0,j)==((10>>j)&1))
 g.free()
 print("PASS blades, HP, specialization and legacy SP")
func prologue_tree() -> void:
 var cfg:=ConfigFile.new()
 cfg.set_value("bond","chosen",false)
 assert(cfg.save("user://sanctuary_131.cfg")==OK)
 var g:Node=Scene.instantiate()
 root.add_child(g)
 var book:RefCounted=g.fan.book
 assert(g.opening)
 var swings:=0
 var sign_before:=0
 for frame:int in 161:
  var age:=frame/60.0
  g.sample.present(DT,age)
  var seats:Array[Vector3]=[]
  for blade:Node in g.sample.blades:
   if blade.display.visible:
    assert(not seats.has(blade.display.position))
    seats.append(blade.display.position)
  assert(seats.size()==12 and book.blades()==4)
  var shake:float=g.sample.wake_shake(age)
  if frame==0 or age>=1.04:assert(is_zero_approx(shake))
  if absf(shake)>0.12:
   if sign_before!=0 and sign_before!=signf(shake):swings+=1
   sign_before=int(signf(shake))
 assert(swings>=2)
 print("PASS 12 distinct blades at rest and awakening, shake settles")
 g.hero.position.z=3
 g.ritual_walk()
 g.opening_frame(5.0)
 g.inspect_fan()
 g.master_button.pressed.emit()
 assert(book.ui.visible and book.preview and not g.story_card.visible)
 var m:bool=g.fan.melee
 book.swap(g,not m)
 book.choose(g,3)
 book.edit(g,1)
 book.select_branch(g,0)
 book.specialize(g,0,0)
 assert(book.left()==1 and book.paths[0]==-1 and g.fan.melee==m)
 g.close_tree()
 assert(g.story_card.visible and not book.ui.visible)
 g.make_bond()
 g.toggle_mastery()
 assert(not book.preview and book.ui.visible and book.blades()==4 and g.fan.visible)
 g.free()
 print("PASS read-only prologue and live tree")
 g=prepare(false,false)
 g.weapon_level=60
 g.fan.book.ranks[6]=5
 g.install([3,65,1,0,0,0,0,3],3)
 g.apply_gear()
 assert(g.fan.shown_count==14)
 g.toggle_bag()
 g.replay_bond()
 g.opening_frame(DT)
 assert(g.sample.shown_count==12 and g.fan.shown_count==14)
 g.inspect_fan()
 g.make_bond()
 assert(not g.opening and g.fan.shown_count==14 and g.fan.book.ranks[6]==5 and g.ranks[3]==65)
 g.free()
 print("PASS replay 14 to 12 to 14")

func health_curve() -> void:
 var g:Node=prepare(false,false)
 var previous:=100.0
 var gain:=0.0
 for lv:int in range(2,201):
  var base:float=g.base_health(lv)
  assert(is_equal_approx(base/previous,1.015) and base-previous>gain)
  gain=base-previous
  previous=base
 var xp:=0
 g.health=60
 for i:int in 9:
  var cost:int=g.hero_cost()
  xp+=cost
  g.award_xp(cost)
 assert(g.player_level==10 and g.health_limit==114 and g.health==74)
 g.free()
 g=prepare(false,false)
 g.health=60
 g.award_xp(xp)
 assert(g.player_level==10 and g.health_limit==114 and g.health==74)
 g.install([4,55,1,0,0,0,1,3],4)
 g.worn[4]=true
 g.apply_gear()
 var hp_bonus:float=g.build_stats()[8]
 assert(hp_bonus>0 and g.health_limit==roundi(114.33899753942356*(1+hp_bonus/100)))
 var equipped_max:int=g.health_limit
 g.save_progress()
 g.free()
 g=Scene.instantiate()
 root.add_child(g)
 assert(g.health_limit==equipped_max and g.player_level==10 and g.worn[4])
 g.worn[4]=false
 g.apply_gear()
 assert(g.health_limit==114)
 for lv:int in [1,10,25,50,100,200]:
  g.player_level=lv
  g.apply_gear()
  assert(g.health_limit=={1:100,10:114,25:143,50:207,100:437,200:1935}[lv])
  print("CHECK HP ",lv," ",g.health_limit)
 g.free()
 print("PASS curve, multi-level, HP gear and save")
