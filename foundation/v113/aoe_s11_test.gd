extends SceneTree
const World:=preload("res://sanctuary.gd")
const Fan:=preload("res://spectral_fan.gd")
const Area:=preload("res://area_effect.gd")
const Guard:=preload("res://sentinel.gd")

func _initialize() -> void:
 run.call_deferred()

# Three living targets: center, inside and exactly on the boundary.
# One just outside; one dead in the area; the rest far away.
func place(guards:Array[Guard],center:Vector3,radius:float) -> void:
 for i:int in guards.size():
  var foe:=guards[i]
  foe.hp=640
  foe.training_armor=0
  var offset:=0.0
  match i:
   0:offset=0.0
   1:offset=radius-0.02
   2:offset=radius
   3:offset=radius+0.02
   4:offset=radius*0.5
   _:offset=radius+2.0+i
  foe.position=center+Vector3(offset,0,0)
  if i==4:foe.hp=0

func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 assert(g.combat_totals[g.AREA_STAT]==0.0 and g.fan.area_bonus==0.0 and g.claws.area_bonus==0.0)
 var old_stats:=g.build_stats().slice(0,g.AREA_STAT)
 var old_xp:=[g.player_xp,g.weapon_xp]
 g.set_atlas_area_of_effect(50.0)
 assert(g.build_stats().slice(0,g.AREA_STAT)==old_stats)
 assert(g.combat_totals[g.AREA_STAT]==50.0 and g.fan.area_bonus==50.0 and g.claws.area_bonus==50.0)
 g.refresh_stats_panel()
 assert(g.stat_values[25].text=="50%")
 g.set_atlas_area_of_effect(0.0)
 assert(g.build_stats().slice(0,g.AREA_STAT)==old_stats)
 g.hero.position=g.PRACTICE_AT
 g.use_training_portal()
 assert(g.training and g.practice_targets.size()==12)
 for i:int in 4:
  var bonus:float=float(g.TEST_AREAS[i])
  var scale:=sqrt(1.0+bonus/100.0)
  assert(is_equal_approx(Area.multiplier(bonus),scale))
  assert(is_equal_approx(Area.radius(3.0,bonus),3.0*scale))
  assert(Area.contains(Vector3(3.0*scale,0,0),3.0*scale))
  assert(not Area.contains(Vector3(3.0*scale+0.02,0,0),3.0*scale))
  assert(g.trial_area==i)
  assert(g.fan.area_bonus==0.0 and g.claws.area_bonus==0.0)
  assert(g.test_fan.area_bonus==bonus and g.test_claws.area_bonus==bonus)
  assert(g.area_trial_btn.text.contains("Total %d%%"%int(bonus)))
  # Storm: footprint uses the scaled radius, initial anchor and follow travel
  # use the unchanged base radius.
  var f:=g.test_fan
  var radius:=f.storm_base_radius()*scale
  place(g.practice_targets,Vector3(0,0.06,0),radius)
  g.practice_targets[0].position=Vector3.ZERO
  f.field=g.practice_targets
  f.start_storm(Vector3.ZERO)
  var cast:Fan.Storm=f.storms.back()
  assert(is_equal_approx(cast.radius,radius) and is_equal_approx(cast.base_radius,f.storm_base_radius()))
  var ring:=cast.root.get_child(0) as MeshInstance3D
  assert(is_equal_approx((ring.mesh as TorusMesh).outer_radius*ring.scale.x,radius))
  f.advance_storm(0.0,g.practice_targets)
  assert(cast.pulses==1 and g.practice_hits==3)
  # Scheduled radius snapshot; no double scaling when the caller
  # passes a previously scaled parent radius.
  g.start_drill(0)
  f=g.test_fan
  radius=Area.radius(1.3,bonus)
  place(g.practice_targets,Vector3.ZERO,radius)
  f.schedule(Vector3.ZERO,0.1,20.0,1.3)
  assert(is_equal_approx(float(f.scheduled[0].radius),radius))
  f.area_bonus=100.0+bonus
  f.advance_extra(0.1,g.practice_targets)
  assert(g.practice_hits==3 and f.scheduled.is_empty())
  ring=f.blooms.back().get_child(0) as MeshInstance3D
  assert(is_equal_approx((ring.mesh as TorusMesh).outer_radius,radius))
  f.schedule(Vector3.ZERO,0.1,20.0,radius,null,"",true)
  assert(is_equal_approx(float(f.scheduled[0].radius),radius))
  f.schedule(Vector3.ZERO,0.1,20.0,0.0,g.practice_targets[0])
  assert(float(f.scheduled[1].radius)==0.0)
  # Cascade true floor pulse: same radius used by erupt and hit query.
  g.start_drill(0)
  f=g.test_fan
  var wave:=Fan.Burst.new()
  wave.close=true
  wave.base=Vector3.ZERO
  wave.axis=Vector3.RIGHT
  wave.power=20
  wave.area_scale=scale
  radius=f.cascade_base_radius(true,false)*scale
  place(g.practice_targets,Vector3(0.3,0.065,0),radius)
  f.field=g.practice_targets
  f.advance_burst(wave,0.0,g.practice_targets)
  assert(wave.next_pulse==1 and g.practice_hits==3)
  ring=f.blooms.back().get_child(0) as MeshInstance3D
  assert(is_equal_approx((ring.mesh as TorusMesh).outer_radius,radius))
  # Ice Nova and Skyfall: same effective radius for VFX and all legal targets.
  # Skyfall may also have a separate capped Mastery follow-up; that is
  # excluded from the footprint assertion below.
  g.start_drill(0)
  f=g.test_fan
  radius=f.nova_base_radius()*scale
  place(g.practice_targets,Vector3.ZERO,radius)
  f.field=g.practice_targets
  f.nova(Vector3.ZERO)
  assert(g.practice_hits==3)
  ring=f.blooms.back().get_child(0) as MeshInstance3D
  assert(is_equal_approx((ring.mesh as TorusMesh).outer_radius,radius))
  g.start_drill(0)
  f=g.test_fan
  radius=f.impact_base_radius()*scale
  place(g.practice_targets,Vector3.ZERO,radius)
  f.field=g.practice_targets
  f.impact(Vector3.ZERO,g.practice_targets[0],20.0)
  assert(g.practice_hits==3)
  ring=f.blooms.back().get_child(0) as MeshInstance3D
  assert(is_equal_approx((ring.mesh as TorusMesh).outer_radius,radius))
  # Spectral Sweep: preserve target acquisition reach and attack count;
  # expand actual radial sector coverage and horizontal fan presentation.
  g.start_drill(0)
  f=g.test_fan
  f.melee=true
  radius=f.sweep_radius()
  place(g.practice_targets,Vector3.ZERO,radius)
  g.practice_targets[0].position=Vector3(0.5,0,0)
  # Outside target alone is never valid to initiate a swing.
  var lone:Array[Guard]=[g.practice_targets[3]]
  assert(not f.swing(0.04,Vector3.ZERO,lone,true))
  for j:int in 20:f.swing(0.04,Vector3.ZERO,g.practice_targets,true)
  var boundary_hit:=false
  for blade:Fan.Blade in f.blades:
   assert(not blade.touching.has(g.practice_targets[3]))
   if blade.touching.has(g.practice_targets[2]):boundary_hit=true
  assert(boundary_hit)
  assert(is_equal_approx(Vector2(f.hinge.position.x,f.hinge.position.z).length(),0.48*scale))
  assert(is_equal_approx(f.hinge.basis.z.length(),f.MODEL_SCALE))
  assert(is_equal_approx(f.hinge.basis.y.length(),f.MODEL_SCALE*scale))
  # The melee Guard retaliation is circular. No extra pulses or targeting.
  g.start_drill(0)
  f=g.test_fan
  f.melee=true
  var old_rank:int=f.book.ranks[8]
  f.book.ranks[8]=1
  f.guard_windows.append(2.0)
  f.guard_spent.append(false)
  radius=Area.radius(85*f.UNIT,bonus)
  place(g.practice_targets,Vector3.ZERO,radius)
  f.guard_hit(Vector3.ZERO,g.practice_targets)
  assert(g.practice_hits==3 and f.guard_spent[0])
  var guard_mesh:=f.blooms.back().get_child(0) as MeshInstance3D
  assert(is_equal_approx((guard_mesh.mesh as TorusMesh).outer_radius*guard_mesh.scale.x,radius))
  f.book.ranks[8]=old_rank
  # A true circular effect has no artificial 3-target cap.
  g.start_drill(0)
  f=g.test_fan
  radius=f.nova_base_radius()*scale
  for j:int in g.practice_targets.size():
   var foe:=g.practice_targets[j]
   foe.hp=0 if j==11 else 640
   foe.training_armor=0
   foe.position=Vector3(radius+0.02 if j==10 else radius*float(j)/12.0,0,0)
  f.field=g.practice_targets
  f.nova(Vector3.ZERO)
  assert(g.practice_hits==10)
  # Claws' leap impact is area; dash/target reach and Dance remain untouched.
  g.start_drill(0)
  var claws:=g.test_claws
  radius=claws.leap_radius()
  assert(is_equal_approx(radius,claws.LEAP_RADIUS*scale))
  place(g.practice_targets,Vector3.ZERO,radius)
  claws.hunt=claws.Hunt.LEAP
  claws.wait=0.0
  claws.tick(0.01,Vector3.ZERO,g.practice_targets,true)
  assert(g.practice_hits==3)
  assert(claws.leap_ring.visible and is_equal_approx(claws.leap_ring.scale.x,radius))
  var leap_mesh:=claws.leap_ring.get_child(0) as MeshInstance3D
  assert(is_equal_approx((leap_mesh.mesh as TorusMesh).outer_radius*leap_mesh.scale.x*claws.leap_ring.scale.x,radius))
  print("PASS AoE +",bonus,"% radius multiplier ",scale," legacy pulses, boundary/outside, VFX, snapshotted follow-ups, Claws")
  g.area_trial_btn.pressed.emit()
 g.hero.position=g.RETURN_AT
 g.use_training_portal()
 assert(not g.training and g.fan.area_bonus==0.0 and g.claws.area_bonus==0.0)
 assert(g.build_stats().slice(0,g.AREA_STAT)==old_stats and [g.player_xp,g.weapon_xp]==old_xp)
 g.queue_free()
 await process_frame
 await process_frame
 print("PASS Area of Effect source, stat panel, Training +0/20/50/100%, no equipment/save/field leak")
 quit()
