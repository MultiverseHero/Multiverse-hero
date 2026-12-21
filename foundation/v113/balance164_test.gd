extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 for style:int in [1,0,2]:
  if g.fan.melee!=(style==1):g.fan.book.swap(g,style==1)
  var reached:=[-1,-1,-1]
  for rp:int in [70,100]:
   for grade:int in [1,4,8,10,11,15]:
    for i:int in 12:
     g.install([i,rp,g.CAPS[grade],0,0,0,mini(style,1) if g.ARMOR_SLOT[i]>=0 else (2 if style==2 and i==3 else 0),grade,i+1])
     g.worn[i]=true
    g.player_level=g.CAPS[grade]
    g.apply_gear()
    assert(g.fan.armor_pen==g.WEAPON_PEN[grade] and g.claws.armor_pen==g.fan.armor_pen)
    if grade==15 and rp==100:
     g.refresh_stats_panel()
     assert(g.stat_values[24].text=="20%")
     print(style," ",[g.health_limit,g.dodge,g.BASE_REGEN+g.extra_regen,g.leech])
     assert(g.dodge>=(0.35 if style==0 else 0.2) and g.dodge<0.45)
 g.hero.position=g.PRACTICE_AT
 g.use_training_portal()
 assert(g.test_claws.armor_pen==20 and g.test_fan.armor_pen==20)
 var dummy:=g.practice_targets[0]
 dummy.training_armor=60
 var results:Array[int]=[]
 dummy.measured.connect(func(_source:String,n:int)->void: results.append(n))
 dummy.take_hit(1000)
 dummy.take_hit(1000,"Basic",20)
 dummy.take_hit(1000,"Bleed",100)
 assert(results==[600,652,789])
 var mob:=g.pack[0]
 mob.hp=5000
 mob.take_hit(1000,"Basic",20)
 assert(mob.hp==4000)
 mob.armor=60
 mob.take_hit(1000,"Basic",20)
 assert(mob.hp==3348)
 print("PASS defense budgets and penetration")
 quit()
