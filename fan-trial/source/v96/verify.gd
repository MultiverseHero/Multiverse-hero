extends SceneTree
func _initialize():
 ProjectSettings.load_resource_pack("v96.pck")
 var c=load("res://combat.gd")
 for mode in range(5):
  var g=c.new()
  g.style=0 if mode==0 else 1
  g.pistols=mode==2
  g.staff=mode==3
  g.scythe=mode==4
  if g.staff:
   g.ranks=c.staff_build(true)
   g.paths=c.staff_paths(true)
  elif g.pistols:
   g.ranks=c.pair_build(true)
   g.paths=c.duo_paths(true)
  elif g.scythe:
   g.ranks=c.reaper_build(true)
   g.rites=c.reaper_rites(true)
  else:g.ranks[3]=3
  g.reset(4)
  var e=g.enemies[0]
  e.stun=20.0
  e.health=50000
  e.maximum=50000
  match mode:
   0:g.delay_hit(e,0.4,1.0,"Resonance",1)
   1:
    for j in g.storm_strikes_required():g.record_blade_strike(e.position)
   2:
    var shot=c.Spark.new()
    shot.position=g.hero
    shot.target=e
    g.echoes.append(shot)
   3:g.mark_meteor(e,0,false)
   4:
    e.bleed_left=6
    e.bleed_wait=0.5
  g.hero=Vector2(490,715)
  for i in 420:
   g.step(1.0/60,Vector2.ZERO)
   if mode==4 and i==151:assert(g.wounds[e]==5)
  print(mode," damage ",50000-e.health," hits ",g.skill_hits," ",g.basic_hits," ",g.ledger.keys())
  assert(e.health<50000 and g.wounds.is_empty())
  var hp=e.health
  for i in 120:g.step(1.0/60,Vector2.ZERO)
  assert(hp==e.health)
 var game=c.new()
 game.reset(1)
 var boss=game.enemies[0]
 boss.armor=0.0
 boss.bleed_left=7
 boss.bleed_wait=0.5
 boss.stun=10.0
 game.hero=Vector2(490,715)
 var base=game.damage_bonus()
 for frame in 150:game.step(1.0/60,Vector2.ZERO)
 game.hit(boss,1.0,&"",false,0,"Test",-1.0)
 assert(is_equal_approx(boss.last_damage,game.weapon_damage*(1.1+base)))
 for frame in 61:game.step(1.0/60,Vector2.ZERO)
 game.hit(boss,1.0,&"",false,0,"Test",-1.0)
 assert(is_equal_approx(boss.last_damage,game.weapon_damage*(1.0+base)))
 boss.health=0.01
 boss.burn_ticks=3
 boss.burn_wait=0.1
 for frame in 120:game.step(1.0/60,Vector2.ZERO)
 assert(boss.health<=0 and game.finished())
 print("PASS")
 quit()
