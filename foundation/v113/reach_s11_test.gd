extends SceneTree
const World:=preload("res://sanctuary.gd")
const Fan:=preload("res://spectral_fan.gd")
const AttackRange:=preload("res://attack_range.gd")
const Area:=preload("res://area_effect.gd")
const Guard:=preload("res://sentinel.gd")

func _initialize() -> void:
 run.call_deferred()
func prepare(guards:Array[Guard]) -> void:
 for i:int in guards.size():
  guards[i].hp=0
  guards[i].training_armor=0
  guards[i].position=Vector3(30.0+i,0,0)
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 var old_stats:=g.build_stats().slice(0,g.AREA_STAT)
 var old_xp:=[g.player_xp,g.weapon_xp]
 assert(g.fan.attack_range_bonus==0.0 and g.claws.attack_range_bonus==0.0)
 g.set_atlas_reach_bonuses(50,20)
 assert(g.fan.area_bonus==50 and g.claws.area_bonus==50)
 assert(g.fan.attack_range_bonus==20 and g.claws.attack_range_bonus==20)
 assert(g.build_stats().slice(0,g.AREA_STAT)==old_stats)
 g.refresh_stats_panel()
 assert(g.stat_values[25].text=="50%" and g.stat_values[26].text=="20%")
 # Separate setters do not erase the other aggregate.
 g.set_atlas_attack_range(10)
 assert(g.fan.area_bonus==50 and g.fan.attack_range_bonus==10)
 g.set_atlas_area_of_effect(0)
 assert(g.fan.area_bonus==0 and g.fan.attack_range_bonus==10)
 g.set_atlas_attack_range(0)
 g.hero.position=g.PRACTICE_AT
 g.use_training_portal()
 assert(g.training and g.practice_targets.size()==12)
 # Independent area test stays selected while cycling Range.
 g.area_trial_btn.pressed.emit()
 assert(g.trial_area==1 and g.test_fan.area_bonus==20)
 for i:int in 4:
  var bonus:float=float(g.TEST_RANGES[i])
  var scale:=1.0+bonus/100.0
  var area_scale:=sqrt(1.2)
  assert(is_equal_approx(AttackRange.multiplier(bonus),scale))
  assert(g.trial_range==i and g.trial_area==1)
  assert(g.test_fan.attack_range_bonus==bonus and g.test_claws.attack_range_bonus==bonus)
  assert(g.test_fan.area_bonus==20 and g.test_claws.area_bonus==20)
  assert(g.fan.attack_range_bonus==0 and g.claws.attack_range_bonus==0)
  assert(g.fan.area_bonus==0 and g.claws.area_bonus==0)
  var f:=g.test_fan
  # Fan ranged: range is measured from player origin only; actual guide/trace
  # attacks the new boundary and excludes the first target just outside.
  var reach:=f.RANGED_REACH*scale
  assert(is_equal_approx(f.ranged_attack_radius(),reach))
  prepare(g.practice_targets)
  var inside:=g.practice_targets[0]
  var outside:=g.practice_targets[1]
  inside.hp=640
  outside.hp=640
  inside.position=Vector3(reach,0,0)
  outside.position=Vector3(reach+0.02,0,0)
  assert(f.eligible(inside,Vector3.ZERO) and not f.eligible(outside,Vector3.ZERO))
  assert(is_equal_approx(f.route_duration(6.0),6.0/9.6+0.12))
  if bonus>0:assert(f.route_duration(16.0)>1.46)
  var hits_by_target:Dictionary={}
  inside.measured.connect(func(_source:String,_damage:int):hits_by_target["inside"]=int(hits_by_target.get("inside",0))+1)
  outside.measured.connect(func(_source:String,_damage:int):hits_by_target["outside"]=int(hits_by_target.get("outside",0))+1)
  for j:int in 240:f.tick(1.0/60.0,Vector3.ZERO,g.practice_targets,true)
  assert(int(hits_by_target.get("inside",0))>0 and not hits_by_target.has("outside"))
  # Damage area of independent ranged skills remains AoE-only.
  g.start_drill(0)
  f=g.test_fan
  f.field=g.practice_targets
  f.start_storm(Vector3.ZERO)
  var storm:Fan.Storm=f.storms.back()
  assert(is_equal_approx(storm.radius,f.storm_base_radius()*area_scale))
  # Fan melee: attack initiation is Range only. Area covers a wider sector
  # on the existing swing; both bonuses affect reach/visual, not its clock.
  g.start_drill(0)
  f=g.test_fan
  f.melee=true
  reach=f.sweep_base_radius()*scale
  var footprint:=reach*area_scale
  assert(is_equal_approx(f.melee_attack_radius(),reach))
  assert(is_equal_approx(f.sweep_radius(),footprint))
  prepare(g.practice_targets)
  inside=g.practice_targets[0]
  outside=g.practice_targets[1]
  inside.hp=640
  outside.hp=640
  inside.position=Vector3(reach,0,0)
  outside.position=Vector3(reach+0.02,0,0)
  var lone:Array[Guard]=[outside]
  assert(not f.swing(0.04,Vector3.ZERO,lone,true))
  var single:Array[Guard]=[inside]
  assert(f.swing(0.04,Vector3.ZERO,single,true))
  var edge:=g.practice_targets[2]
  edge.hp=640
  edge.position=Vector3(footprint,0,0)
  var too_far:=g.practice_targets[3]
  too_far.hp=640
  too_far.position=Vector3(footprint+0.02,0,0)
  for j:int in 19:f.swing(0.04,Vector3.ZERO,g.practice_targets,true)
  var touched:=false
  for blade:Fan.Blade in f.blades:
   assert(not blade.touching.has(too_far))
   if blade.touching.has(edge):touched=true
  assert(touched)
  assert(is_equal_approx(Vector2(f.hinge.position.x,f.hinge.position.z).length(),0.48*scale*area_scale))
  # Claws direct targeted hits and Dance selection use linear reach; Leap
  # area remains independent, just like all other genuine area reactions.
  g.start_drill(0)
  var claw:=g.test_claws
  reach=claw.ATTACK_REACH*scale
  assert(is_equal_approx(claw.attack_radius(),reach))
  assert(is_equal_approx(claw.leap_radius(),claw.LEAP_RADIUS*area_scale))
  prepare(g.practice_targets)
  inside=g.practice_targets[0]
  outside=g.practice_targets[1]
  inside.hp=640
  outside.hp=640
  inside.position=Vector3(reach,0,0)
  outside.position=Vector3(reach+0.02,0,0)
  claw.hunt=claw.Hunt.STRIKE
  claw.wait=0.0
  claw.tick(0.01,Vector3.ZERO,g.practice_targets,true)
  assert(claw.focus==inside and g.practice_hits==1)
  # Leap can originate at extended reach, while its splash radius stays
  # exactly the AoE-only value even if the splash target lies beyond reach.
  g.start_drill(0)
  claw=g.test_claws
  prepare(g.practice_targets)
  inside=g.practice_targets[0]
  outside=g.practice_targets[1]
  var beyond:=g.practice_targets[2]
  inside.hp=640
  outside.hp=640
  beyond.hp=640
  inside.position=Vector3(reach,0,0)
  outside.position=Vector3(reach+claw.leap_radius()*0.5,0,0)
  beyond.position=Vector3(reach+claw.leap_radius()+0.02,0,0)
  claw.hunt=claw.Hunt.LEAP
  claw.wait=0.0
  claw.tick(0.01,Vector3.ZERO,g.practice_targets,true)
  assert(claw.focus==inside and g.practice_hits==2)
  assert(is_equal_approx(claw.leap_ring.scale.x,claw.LEAP_RADIUS*area_scale))
  print("PASS +",bonus,"% Attack Range / +20% AoE; ranged actual delivery, melee boundary, Claws, independent Storm/Leap")
  g.range_trial_btn.pressed.emit()
 g.hero.position=g.RETURN_AT
 g.use_training_portal()
 assert(not g.training and g.fan.attack_range_bonus==0.0 and g.claws.attack_range_bonus==0.0)
 assert(g.build_stats().slice(0,g.AREA_STAT)==old_stats and [g.player_xp,g.weapon_xp]==old_xp)
 g.queue_free()
 await process_frame
 await process_frame
 print("PASS independent stat setters, 27 stats, isolated Training controls, no live/save changes")
 quit()
