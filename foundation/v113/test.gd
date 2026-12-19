extends SceneTree
const FloorRoute:=preload("res://route.gd")
const GuardType:=preload("res://sentinel.gd")
func _initialize() -> void:
 test.call_deferred()
func test() -> void:
 var world:Node=load("res://sanctuary.tscn").instantiate()
 root.add_child(world)
 world.set_physics_process(false)
 assert(world.opening and not world.armed() and not world.fan.visible)
 world.hero.position.z=3.0
 world.ritual_walk()
 world.opening_frame(4.0)
 world.inspect_fan()
 world.read_mastery()
 world.make_bond()
 assert(world.armed())
 world.first_hunt=false
 world.camera.frame(world.hero.position)
 await process_frame
 assert(world.camera.projection==Camera3D.PROJECTION_ORTHOGONAL)
 for dir:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
  world.hero.ground_velocity=Vector2.ZERO
  world.hero.position=Vector3.ZERO
  world.hero.walk(dir*7.3)
  await process_frame
  assert(world.hero.position.dot(Vector3(dir.x,0,dir.y))>6.9)
  await process_frame
  assert(world.camera.is_position_in_frustum(world.hero.position))
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3.ZERO
 var a:Vector3=world.SOUTH
 var b:Vector3=world.NORTH
 var radius:float=world.CLEAR_RADIUS
 var path_length:float=a.distance_to(b)
 assert(a.distance_to(Vector3(-8.2,0,0))+radius<5.75 and b.length()+radius<6.5)
 assert(path_length>2*radius)
 var toggle:=InputEventKey.new()
 toggle.keycode=KEY_V
 toggle.pressed=true
 world._input(toggle)
 assert(not world.fan.visible and world.MARKERS.size()==6)
 for p:Vector3 in world.MARKERS:
  assert(minf(p.distance_to(a),p.distance_to(b))+0.75<radius)
  for other:Vector3 in world.MARKERS:
   assert(p==other or p.distance_to(other)>1.5)
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=a
 var frames:int=0
 var gap:int=0
 var heading:=b-a
 world.hero.stick=Vector2(heading.x,heading.z).normalized()
 while world.hero.position.distance_to(b)>0.11 and frames<180:
  world.hero._physics_process(1.0/60.0)
  world.camera.frame(world.hero.position)
  for p:Vector3 in world.MARKERS:
   assert(world.camera.is_position_in_frustum(p+Vector3.UP))
  if minf(world.hero.position.distance_to(a),world.hero.position.distance_to(b))>radius:
   gap+=1
  frames+=1
 assert(frames<180 and gap>0)
 print("SPACING_PASS distance=",path_length," frames=",frames," gap_frames=",gap)
 world.hero.stick=Vector2.ZERO
 world._input(toggle)
 assert(world.fan.visible)
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3.ZERO
 world.camera.span=39.0
 await process_frame
 await process_frame
 for point:Vector3 in [Vector3(-7,1,0),Vector3(7,1,0),Vector3(0,1,-7),Vector3(0,1,7)]:
  assert(world.camera.is_position_in_frustum(point))
 world.hero.pointer(0,Vector2(360,960),true)
 var drag:=InputEventScreenDrag.new()
 drag.index=0
 drag.position=Vector2(440,960)
 world.hero._input(drag)
 world.hero._physics_process(0.1)
 assert(world.hero.position.x>0.45)
 world.hero.pointer(0,drag.position,false)
 assert(world.hero.stick==Vector2.ZERO)
 for lane:int in [-1,1]:
  world.hero.ground_velocity=Vector2.ZERO
  world.hero.position=Vector3(lane*1.65,0.05,6.5)
  world.hero.stick=Vector2.DOWN
  for i:int in 88:
   world.hero._physics_process(1.0/60)
  if lane==1:
   assert(world.hero.airborne)
   world.hero.stick=Vector2.ZERO
   for i:int in 32:
    world.hero._physics_process(1.0/60)
   assert(not world.hero.airborne and world.hero.position.z>15)
   world.hero.stick=Vector2.DOWN
  for i:int in 55:
   if world.hero.position.z>=16.5:
    world.hero.stick=Vector2.ZERO
   world.hero._physics_process(1.0/60)
  assert(world.hero.position.z>=15 and not world.hero.airborne)
  assert(absf(world.hero.position.y-2.05)<0.01)
  world.hero.stick=Vector2.UP
  var descended:=false
  for i:int in 165:
   world.hero._physics_process(1.0/60)
   descended=descended or world.hero.airborne
  assert(descended==(lane==1))
  assert(world.hero.position.z<7.0 and world.hero.position.y<0.1)
 print("BRIDGES_PASS")
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(0,0.05,-7.8)
 world.hero.stick=Vector2.UP
 for i:int in 15:
  world.hero._physics_process(1.0/60)
 assert(world.hero.climbing)
 world.hero._process(0.016)
 var arm_size:float=world.hero.arms[0].scale.y
 var grip:Vector3=world.hero.grips[1].global_position
 world.hero.stick=Vector2.ZERO
 for i:int in 149:
  if i==4:
   world.hero._process(0.016)
   assert(grip.distance_to(world.hero.grips[1].global_position)<0.025)
  world.hero._process(0.016)
  for arm:int in 2:
   assert(absf(arm_size-0.395)<0.001 and world.hero.legs[arm].scale.y<0.36)
   assert(absf(world.hero.arms[arm].scale.y-arm_size)<0.001)
   assert(absf(world.hero.links[arm*2].scale.y-arm_size)<0.001)
  var previous:Vector3=world.hero.position
  world.hero._physics_process(1.0/60)
  world._process(1.0/60)
  assert(world.hero.position.z<=previous.z+0.0001)
  assert(absf(world.follow_y-world.hero.position.y)<0.1)
 assert(world.hero.position.y>2 and not world.hero.airborne)
 world.hero.stick=Vector2.DOWN
 for i:int in 12:
  world.hero._physics_process(1.0/60)
 assert(world.hero.airborne and not world.hero.climbing)
 for i:int in 30:
  world.hero._physics_process(1.0/60)
 assert(world.hero.body.transform.basis.y.y<0.0)
 print("ROLL_PASS")
 for i:int in 40:
  world.hero._physics_process(1.0/60)
 assert(world.hero.position.y<0.1 and not world.hero.airborne)
 assert(world.hero.body.position.length()<0.1)
 world.hero.stick=Vector2.ZERO
 for frame:int in 12:
  world.hero._physics_process(1.0/60)
 assert(absf(world.hero.body.rotation.x)<0.001)
 assert(world.hero.scarf.size()==7 and world.crowns.size()==6)
 print("WALL_PASS")
 for p:Vector3 in world.SPOTS:
  world.hero.ground_velocity=Vector2.ZERO
  world.hero.position=p
  world.update_stars()
  world.update_stars()
 assert(world.count==2 and not world.portal.visible)
 world.hero.position=world.chest.position
 world.update_progress(0.016)
 assert(not world.claimed)
 world.trail_clear=true
 world.update_progress(0.016)
 assert(world.count==3 and world.portal.visible)
 world.trail_clear=false
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(0,5,-11)
 world.update_stars()
 assert(world.watch_active and world.crystal_mask==7)
 print("GATE_PASS")
 var guard:GuardType=world.pack[0]
 var origin:Vector3=guard.home
 guard.step(0.1,origin+Vector3.RIGHT*2,true)
 guard.step(0.1,origin+Vector3.RIGHT*2,true)
 assert(guard.position.x>origin.x)
 guard.step(0.1,origin,true)
 assert(guard.mode==GuardType.Mode.AIM)
 guard.step(0.8,origin+Vector3.RIGHT*2,true)
 assert(world.avoided==1 and world.hits==0)
 guard.step(1.8,origin,true)
 guard.step(0.1,origin,true)
 guard.step(0.32,origin+Vector3.RIGHT*1.4,true)
 assert(world.hits==0 and guard.rig.scale.y<1.0)
 guard.step(0.12,origin+Vector3.RIGHT*1.4,true)
 assert(guard.swipe.visible)
 assert(world.hits==1)
 guard.step(1.8,origin,false)
 guard.step(1.8,origin,false)
 assert(guard.position.is_equal_approx(origin))
 print("PACK_PASS")
 assert(world.fan.blades.size()==12)
 var trio:Array[GuardType]=[world.pack[0],world.pack[1],world.pack[2]]
 world.fan.tick(0.0,origin+Vector3.BACK*3,trio,true)
 var launches:Array[int]=[]
 var max_spin:=0.0
 var max_light:=0.0
 for frame:int in 60:
  world.fan.tick(1.0/60,origin+Vector3.BACK*3,trio,true)
  max_spin=maxf(max_spin,world.fan.rotor_speed)
  max_light=maxf(max_light,world.fan.gem_light.emission_energy_multiplier)
  if frame==10:
   assert(world.fan.gold_light.emission.g<0.55 and world.fan.rotor_speed>4.0)
   assert(world.fan.rings[0].basis.x.y>0 and world.fan.rings[1].basis.x.y<0)
  var flying:=0
  for blade:Node3D in world.fan.blades:
   if blade.state==1:
    flying+=1
  assert(flying<=launches.size()+1)
  if flying>launches.size():
   launches.append(frame)
 assert(launches.size()==12 and launches.back()-launches.front()>34)
 assert(world.fan.rings.size()==2)
 assert(max_spin>4.5 and max_light>1.8 and world.fan.rotor_speed<max_spin)
 print("DRIVE_PASS ",max_spin," ",max_light)
 print("STAGGER_PASS ",launches)
 print("SEEK_PASS")
 for i:int in 2400:
  world.fan.tick(1.0/60,origin,world.pack,true)
  for slot:int in 12:
   assert(world.fan.ribs[slot].visible==(world.fan.blades[slot].state==0))
 assert(world.fan.kills>=1 and guard.hp==0)
 for i:int in 150:
  world.fan.tick(1.0/60,Vector3.ZERO,world.pack,false)
 for blade:Node3D in world.fan.blades:
  assert(blade.state==0)
 assert(absf(world.fan.rotor_speed-0.86)<0.01 and world.fan.gem_light.emission_energy_multiplier<1.2)
 assert(world.fan.gold_light.emission.is_equal_approx(Color("#ffaf30")))
 var idle_angle:float=world.fan.rotor_angle
 world.fan.tick(0.1,Vector3.ZERO,world.pack,false)
 assert(fposmod(world.fan.rotor_angle-idle_angle,TAU*5)>0.08)
 print("IDLE_SPIN_AND_HEAT_PASS")
 print("SPINDOWN_PASS")
 guard.step(15,Vector3(0,2,16),false)
 assert(guard.hp==GuardType.MAX_HP)
 var wandered:=false
 for i:int in 480:
  guard.step(1.0/60,Vector3(0,2,-9),false)
  assert(FloorRoute.height(Vector2(guard.position.x,guard.position.z))==0.0 and guard.position.distance_to(origin)<1.5)
  wandered=wandered or guard.position.distance_to(origin)>0.5
 assert(wandered)
 guard.step(0.1,origin,true)
 guard.step(0.1,origin+Vector3.RIGHT*7,true)
 assert(guard.mode==GuardType.Mode.HUNT)
 guard.step(0.1,origin+Vector3.RIGHT*10,true)
 assert(guard.mode==GuardType.Mode.HUNT)
 guard.step(0.1,origin+Vector3.RIGHT*12.5,true)
 assert(guard.mode==GuardType.Mode.RETURN)
 print("ROAM_PASS")
 print("FAN_PASS")
 var misses:int=0
 var old_failures:int=0
 for index:int in 4096:
  var ray:=Vector2.from_angle(index*TAU/4096.0)
  var initial:Vector2=ray*6.98
  var attempted:Vector2=initial+ray*0.083
  if FloorRoute.height(attempted)<0.0:
   misses+=1
   if FloorRoute.height(attempted.limit_length(7.0))<0.0:
    old_failures+=1
  world.hero.ground_velocity=Vector2.ZERO
  world.hero.position=Vector3(initial.x,0.05,initial.y)
  for j:int in 3:
   world.hero.walk(ray*0.083)
   assert(world.hero.position.y>=0.0)
   assert(FloorRoute.height(Vector2(world.hero.position.x,world.hero.position.z))>=0.0)
 for edge:Vector2 in [Vector2(2.33,-10),Vector2(2.53,7.8),Vector2(2.53,11),Vector2(3.26,16),Vector2(0,18.19),Vector2(0,8.49)]:
  for sign_x:int in [-1,1]:
   var pos:=Vector2(edge.x*sign_x,edge.y)
   world.hero.ground_velocity=Vector2.ZERO
   world.hero.position=Vector3(pos.x,FloorRoute.height(pos)+0.05,pos.y)
   world.hero.walk(Vector2.DOWN*0.08 if edge.x==0 else Vector2.RIGHT*sign_x*0.08)
   assert(world.hero.position.y>=0.0)
   assert(FloorRoute.height(Vector2(world.hero.position.x,world.hero.position.z))>=0.0)
 print("EDGE_PASS samples=4096 blocked=",misses," previous_invalid=",old_failures)
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(5,0.05,2.1)
 for direction:Vector2 in [Vector2.RIGHT,Vector2.UP,Vector2.LEFT]:
  for j:int in (42 if direction==Vector2.UP else 80):
   world.hero.walk(direction*0.1)
   assert(world.hero.position.y>0)
  if direction==Vector2.RIGHT:
   assert(world.hero.position.x>12.9)
 assert(world.hero.position.distance_to(Vector3(5,0.05,-2.1))<0.01)
 assert(world.pack.size()==21)
 for rib:Node3D in world.fan.ribs:
  assert(rib.visible)
 print("EAST_PASS")
 for i:int in 90:
  if i<24:
   world.hero.walk(Vector2.RIGHT*0.06)
  elif i<45:
   world.hero.walk(Vector2.UP*0.065)
  world.hero._process(1.0/60)
  var pin:Vector3=world.hero.body.to_global(Vector3(0.09,0.94,0.21))
  for strip:Node3D in world.hero.scarf:
   assert(strip.global_position.is_finite() and strip.scale.y<0.055)
   assert((strip.global_position-strip.global_basis.z.normalized()*0.0875).distance_to(pin)<0.002)
   pin=strip.global_position+strip.global_basis.z.normalized()*0.0875
  for elbow:int in 2:
   var middle:Vector3=world.hero.joints[elbow].position
   var cuff:Vector3=world.hero.grips[elbow].position
   assert(world.hero.links[elbow*2].position.distance_to((middle+cuff)*0.5)<0.002)
 print("CLOTH_PASS")
 for lane:float in [-2.25,0.0,2.25]:
  world.hero.ground_velocity=Vector2.ZERO
  world.hero.position=Vector3(lane,0.05,-7.4)
  world.hero.stick=Vector2.UP
  for frame:int in 12:
   world.hero._physics_process(1.0/60)
   if world.hero.climbing:
    break
  assert(world.hero.climbing)
  world.hero.stick=Vector2.ZERO
  for frame:int in 150:
   world.hero._physics_process(1.0/60)
   assert(world.hero.position.z>=-8.0 or world.hero.position.y>=5.0)
  assert(not world.hero.airborne and world.hero.position.y>=5.0)
 print("WALL_PASS")
 var empty:Array[GuardType]=[]
 var watched:=false
 var moving:=false
 for frame:int in 540:
  world.fan.tick(1.0/60,Vector3.ZERO,empty,true)
  watched=watched or world.fan.motion==1
  moving=moving or (world.fan.motion==0 and world.fan.drift.length()>1)
 assert(watched and moving)
 world.player_xp=0
 world.weapon_xp=0
 world.player_level=1
 world.weapon_level=1
 for n:int in 6:
  world.reward(world.hero.position)
 assert(world.weapon_level==2 and world.player_level==1)
 for n:int in 4:
  world.reward(world.hero.position)
 assert(world.player_level==2 and world.weapon_xp==40)
 var before_shards:int=world.shards
 world.update_progress(0.1)
 assert(world.shards==before_shards)
 world.grace=0.0
 world.health=100
 world.record_strike(true)
 assert(world.health==88)
 world.recover_health(4.0)
 assert(world.health==88)
 world.recover_health(1.0)
 assert(world.health==90)
 world.recover_health(30.0)
 assert(world.health==world.health_limit)
 assert(is_equal_approx(world.pack[0].recovery()+0.43,1.58*1.25))
 assert(is_equal_approx(world.pack[4].recovery()+0.62,2.24*1.25))
 var protectors:=0
 for foe:GuardType in world.pack:
  if foe.home.z>50:
   protectors+=1
   assert(not foe.opening and foe.MAX_HP==640)
 assert(protectors==6)
 print("REGEN_AND_SHRINE_PASS")
 print("PROGRESSION_PASS")
 for direction:Vector2 in [Vector2.LEFT*0.55,Vector2.RIGHT*0.55,Vector2.UP,Vector2.DOWN,Vector2.ZERO]:
  world.hero.ground_velocity=Vector2.ZERO
  world.hero.position=Vector3(0,5.05,-8.01)
  world.hero.walk(Vector2.DOWN*0.08)
  assert(world.hero.airborne)
  world.hero.stick=direction
  for frame:int in 68:
   world.hero._physics_process(1.0/60)
   if not world.hero.airborne:
    break
  assert(not world.hero.airborne)
  var end:Vector3=world.hero.position
  assert(absf(end.y-0.05-FloorRoute.height(Vector2(end.x,end.z)))<0.001)
  if direction.x!=0:
   assert(end.x*signf(direction.x)>1.7)
  if direction==Vector2.ZERO:
   assert(absf(end.z+6.55)<0.01)
  if direction==Vector2.UP:
   assert(end.z< -8 and end.y>5)
  if direction==Vector2.DOWN:
   assert(end.z> -4)
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(0,5.05,-8.01)
 world.hero.walk(Vector2.DOWN*0.08)
 for frame:int in 65:
  world.hero.stick=Vector2.RIGHT if frame<14 else Vector2.LEFT
  world.hero._physics_process(1.0/60)
  if frame==13:
   assert(world.hero.position.x>0.5)
 assert(world.hero.position.x< -0.35)
 print("STEER_PASS")
 world.hero.recent.clear()
 world.hero.recent.append(Vector3(0,0.05,1.4))
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(-14.61,0.05,0)
 world.hero.stick=Vector2.LEFT
 for frame:int in 42:
  world.hero._physics_process(1.0/60)
 assert(world.hero.falling)
 world.hero.stick=Vector2.ZERO
 for frame:int in 42:
  world.hero._physics_process(1.0/60)
 assert(world.dead)
 world.death_tick(4)
 world.respawn()
 assert(not world.hero.airborne and world.hero.position.distance_to(Vector3(0,0.05,1.4))<0.01)
 assert(world.health==100 and world.grace>0)
 print("FALL_PASS")
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3.ZERO
 world.hero.stick=Vector2.UP
 world.hero.ground_velocity=Vector2.UP*5.0 # Steady gait at full speed. Acceleration tested separately.
 world.hero.phase=0
 for i:int in 60:
  world.hero._physics_process(1.0/60)
  world.hero._process(1.0/60)
  if i>12 and absf(sin(world.hero.phase))>0.65:
   assert((world.hero.grips[0].position.z+0.064)*world.hero.boots[0].position.z<0)
 assert(absf(world.hero.position.z+5)<0.01)
 assert(absf(world.hero.phase-fmod(11.3,TAU))<0.01)
 print("GAIT_PASS")
 for side:int in [-1,1]:
  world.hero.ground_velocity=Vector2.ZERO
  world.hero.position=Vector3(8,0.05,side*1.65)
  world.hero.stick=Vector2(0,-side)
  var jumped:=false
  for frame:int in 39:
   var prior:float=world.hero.position.z
   world.hero._physics_process(1.0/60)
   assert((prior-world.hero.position.z)*side>minf(0.045,0.012*(frame+1)))
   jumped=jumped or world.hero.airborne
  assert(not jumped and not world.hero.airborne and world.hero.position.z*side< -1.2)
 for frame:int in 240:
  world.fan.tick(1.0/60,Vector3.ZERO,empty,true)
 assert(world.fan.hinge.rotation.x< -0.8)
 assert(world.fan.blades[6].position.y>world.fan.hinge.position.y+0.45)
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(8,0.05,1.21)
 world.hero.stick=Vector2.UP
 for i:int in 35:
  world.hero._physics_process(1.0/60)
  assert(not world.hero.airborne)
 assert(world.hero.position.z< -1.2)
 for sign_x:int in [-1,1]:
  world.hero.ground_velocity=Vector2.ZERO
  world.hero.position=Vector3(6.85 if sign_x==1 else 8.79,0.05,0)
  world.hero.stick=Vector2.RIGHT*sign_x
  for n:int in 36:
   world.hero._physics_process(1.0/60)
  assert(not world.hero.airborne)
  assert(world.hero.position.x>9.0 if sign_x==1 else world.hero.position.x<6.8)
 var base:float=world.hero.launch_distance()
 world.hero.move_speed_multiplier=1.5
 assert(world.hero.launch_distance()>base)
 world.hero.move_speed_multiplier=1.0
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(13,0.05,-4.1)
 world.hero.stick=Vector2.UP
 world.claimed=false
 world.crystal_mask=3
 world.count=2
 var jumps:=0
 for n:int in 660:
  if not world.hero.airborne and jumps<7:
   world.hero.stick=(FloorRoute.ISLES[jumps]-Vector2(world.hero.position.x,world.hero.position.z)).normalized()
  var grounded:bool=not world.hero.airborne
  world.hero._physics_process(1.0/60)
  world.course_tick(1.0/60)
  if grounded and world.hero.airborne:
   jumps+=1
   print("JUMP ",jumps,world.hero.position)
  if world.hero.position.z< -40.24 and not world.hero.airborne:
   break
 print("END ",world.hero.position,world.course_stage)
 assert(world.course_best>0 and world.result_time>0)
 print("TRAIL_PASS")
 assert(jumps==7 and world.hero.position.z< -40.24)
 var initial_shards:int=world.shards
 world.update_progress(0.01)
 world.update_progress(0.01)
 assert(world.claimed and world.shards==initial_shards)
 world.hero.stick=Vector2.DOWN
 var returning:=5
 for n:int in 660:
  if not world.hero.airborne:
   var next:Vector2=FloorRoute.ISLES[returning] if returning>=0 else Vector2(13,0)
   world.hero.stick=(next-Vector2(world.hero.position.x,world.hero.position.z)).normalized()
  var was_grounded:bool=not world.hero.airborne
  world.hero._physics_process(1.0/60)
  if was_grounded and world.hero.airborne:
   returning-=1
  if world.hero.position.z> -4 and not world.hero.airborne:
   break
 assert(world.hero.position.z> -4 and not world.hero.airborne)
 print("SKY_PASS")
 var low_scale:=INF
 var high_scale:=0.0
 var narrow:=INF
 var wide:=0.0
 for n:int in 270:
  world.fan.tick(1.0/60,Vector3.ZERO,empty,true)
  var spread:float=world.fan.ribs[11].rotation.z-world.fan.ribs[0].rotation.z
  low_scale=minf(low_scale,world.fan.hinge.scale.x)
  high_scale=maxf(high_scale,world.fan.hinge.scale.x)
  narrow=minf(narrow,spread)
  wide=maxf(wide,spread)
  assert(world.fan.hinge.basis.z.normalized().y>0.75)
  for j:int in 12:
   var tip:Vector3=world.fan.ribs[j].to_global(Vector3(0,0.382,0))
   assert(tip.distance_to(world.fan.blades[j].global_position)<0.002)
 assert(wide-narrow>0.33)
 assert(low_scale>2.42 and high_scale<2.62 and high_scale-low_scale>0.17)
 print("BREATH_PASS ",narrow," ",wide)
 print("GLIDE_PASS")
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(13,0.05,-10.14)
 world.hero.stick=Vector2.UP
 for i:int in 8:
  world.hero._physics_process(1.0/60)
 world.hero.stick=Vector2.DOWN
 for i:int in 47:
  world.hero._physics_process(1.0/60)
 assert(not world.hero.airborne and world.hero.position.z> -10.17)
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(-15.20,-0.43,0)
 world.hero.falling=true
 world.hero.airborne=true
 world.hero.elapsed=0.07
 world.hero.stick=Vector2.RIGHT
 world.hero._physics_process(1.0/60)
 assert(world.hero.hauling)
 for i:int in 28:
  world.hero._physics_process(1.0/60)
  world.hero._process(1.0/60)
 assert(not world.hero.airborne and world.hero.position.x> -14.61)
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(-16.12,-0.4,0)
 assert(not world.hero.grab_edge())
 print("RECOVERY_PASS")
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(13,0.05,-3.5)
 world.hero.remember_ground()
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(13,0.05,-8.35)
 world.hero.stick=Vector2.LEFT
 for n:int in 32:
  world.hero._physics_process(1.0/60)
 assert(world.hero.airborne and world.hero.position.x<11)
 world.hero.return_safe()
 assert(world.hero.position==world.hero.CHECKS[1])
 assert(world.check_labels.size()==2)
 var captain:GuardType=world.pack[8]
 assert(captain.elite)
 var old_shards:int=world.shards
 captain.take_hit(GuardType.MAX_HP*3)
 assert(world.shards==old_shards)
 print("CHECKPOINT_PASS")
 for step:int in 129:
  assert(FloorRoute.height(Vector2(-0.1*step,0))==0.0)
  assert(FloorRoute.height(Vector2(0,14+0.1*step))==2.0)
 print("EXPANSE_PASS")
 for island:Vector2 in FloorRoute.ISLES:
  for turn_frame:int in [6,16,24,31]:
   world.hero.ground_velocity=Vector2.ZERO
   world.hero.position=Vector3(island.x,FloorRoute.height(island)+0.05,island.y)
   world.hero.stick=Vector2.RIGHT
   for frame:int in 30:
    world.hero._physics_process(1.0/60)
    if world.hero.airborne:
     break
   assert(world.hero.airborne)
   for frame:int in turn_frame:
    world.hero._physics_process(1.0/60)
   world.hero.stick=Vector2.LEFT
   var caught:=false
   for frame:int in 90:
    world.hero._physics_process(1.0/60)
    caught=caught or world.hero.hauling
    if not world.hero.airborne:
     break
   assert(caught and not world.hero.airborne and Vector2(world.hero.position.x,world.hero.position.z).distance_to(island)<FloorRoute.WIDTH[FloorRoute.ISLES.find(island)])
 print("ISLAND_RETURN_PASS")
 for side:int in [-1,1]:
  world.hero.ground_velocity=Vector2.ZERO
  world.hero.position=Vector3(side*2.26,5.05,-9.65)
  world.hero.stick=Vector2(side,1.0).normalized()
  world.follow_y=5.05
  world.camera.span=world.camera_span
  var travel_time:int=0
  for frame:int in 90:
   world.hero._physics_process(1.0/60)
   if world.hero.airborne:
    travel_time+=1
    world._process(1.0/60)
   elif travel_time>0:
    break
  print("DESCENT_PASS ",side," ",world.follow_y," ",world.camera.span," ",world.hero.position)
  assert(world.follow_y<4.0 and is_equal_approx(world.camera.span,world.camera_span))
  assert(travel_time>58 and not world.hero.airborne and world.hero.position.y<0.1 and world.hero.position.x*side>4.5)
  var desired_yaw:float=atan2(-world.hero.stick.x,-world.hero.stick.y)
  world.hero.stick=Vector2.ZERO
  for frame:int in 20:
   world.hero._physics_process(1.0/60)
  assert(absf(angle_difference(world.hero.body.rotation.y,desired_yaw))<0.01)
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(1.9,2.05,13.53)
 world.hero.stick=Vector2(-0.14,-1).normalized()
 world.hero.ground_velocity=world.hero.stick*5.0
 world.hero._physics_process(1.0/60)
 assert(world.hero.airborne)
 for n:int in 55:
  world.hero._physics_process(1.0/60)
  if not world.hero.airborne:
   break
 assert(not world.hero.airborne and world.hero.position.y>0.05 and world.hero.position.y<2)
 world.hero.stick=Vector2.ZERO
 print("DIAGONAL_PASS")
 assert(world.pack[4].caster)
 var mage:GuardType=world.pack[4]
 mage.hp=GuardType.MAX_HP
 mage.position=mage.home
 mage.mode=GuardType.Mode.HUNT
 mage.step(0.01,mage.home+Vector3.LEFT*3.8,true)
 assert(mage.mode==GuardType.Mode.AIM)
 var prior:int=world.hits
 world.grace=0
 world.health=world.health_limit
 var point:Vector3=mage.home+Vector3.LEFT*3.8
 mage.step(0.35,point,true)
 assert(mage.charge.visible and not mage.bolt.visible and world.hits==prior)
 mage.step(0.28,point,true)
 assert(mage.bolt.visible and world.hits==prior)
 mage.step(0.2,point,true)
 assert(mage.bolt.visible and world.hits==prior and mage.bolt.position.x<mage.position.x)
 mage.step(0.5,point,true)
 assert(world.hits==prior+1 and not mage.bolt.visible and world.health==world.health_limit-12)
 mage.step(2.3,point,true)
 mage.step(0.01,point,true)
 mage.step(0.65,point,true)
 assert(mage.bolt.visible)
 for frame:int in 60:
  mage.step(1.0/60,point+Vector3.BACK*minf(2,frame*0.09),true)
 assert(world.hits==prior+1 and not mage.bolt.visible)
 print("DODGE_PASS")
 print("DIRECT_PASS")
 world.spares.clear()
 world.ranks.fill(-1)
 world.worn.fill(false)
 world.apply_gear()
 world.starter()
 world.collect_item(0,20)
 world.collect_item(1,20)
 world.collect_item(2,20)
 world.shards=100
 var initial_power:int=world.fan.strike_power
 world.equip_item(0)
 assert(world.fan.strike_power>initial_power)
 world.refresh_inventory()
 assert(not world.has_method("refine_item") and world.shards==100 and world.ranks[0]==20)
 assert(world.detail.text.contains("20%"))
 world.equip_item(1)
 world.equip_item(2)
 assert(world.health_limit>100 and world.hero.move_speed_multiplier>1.0)
 world.shards=0
 assert(world.ranks[0]==20)
 print("GEAR_PASS")
 world.watch_kills=0
 world.watch_elite=false
 world.watch_paid=false
 assert(world.watch_gear)
 for k:int in 6:
  world.reward(Vector3.ZERO)
 world.update_watch(true)
 assert(not world.watch_paid)
 world.elite_reward()
 var state:=ConfigFile.new()
 world.write_watch(state)
 world.watch_active=false
 world.watch_kills=0
 world.read_watch(state)
 assert(world.watch_kills==6 and world.watch_active and world.watch_elite and world.watch_gear)
 var balance:int=world.shards
 world.update_watch(false)
 assert(world.shards==balance)
 world.update_watch(true)
 world.write_watch(state)
 world.read_watch(state)
 world.update_watch(true)
 assert(world.watch_paid and world.shards==balance)
 print("WATCH_PASS")
 world.hero.return_safe()
 world.hero.ground_velocity=Vector2.ZERO
 world.hero.position=Vector3(0,0.05,0)
 world.hero.stick=Vector2.RIGHT
 world.hero._physics_process(1.0/60)
 var first_speed:float=world.hero.ground_velocity.length()
 assert(first_speed>0 and first_speed<2.0)
 for frame:int in 12:
  world.hero._physics_process(1.0/60)
 assert(world.hero.ground_velocity.length()>=5.0)
 var yaw_before:float=world.hero.facing
 world.hero.stick=Vector2.LEFT
 world.hero._physics_process(1.0/60)
 assert(absf(angle_difference(yaw_before,world.hero.facing))<0.3)
 world.hero.stick=Vector2.ZERO
 for frame:int in 8:
  world.hero._physics_process(1.0/60)
 assert(world.hero.ground_velocity.is_zero_approx())
 print("MOTION_PASS")
 for side:int in [-1,1]:
  for step:int in 321:
   var z:float=26+step*0.1
   assert(absf(FloorRoute.height(Vector2(side*FloorRoute.trail(z),z))-FloorRoute.ridge_y(z))<0.001)
 for idx:int in range(9,18):
  var foe:GuardType=world.pack[idx]
  var p:Vector3=foe.bound(foe.home+Vector3.RIGHT*20,6.55)
  assert(FloorRoute.height(Vector2(p.x,p.z))==4.0)
 world.hero.position=Vector3(0,2.05,23)
 for i:int in 320:
  world.hero.walk(Vector2.DOWN*0.05)
 assert(world.hero.position.z>38.9 and absf(world.hero.position.y-4.05)<0.01)
 world.hero.position=Vector3(0,4.05,57)
 var start_shards:int=world.shards
 world.update_progress(0.016)
 world.update_progress(0.016)
 assert(world.ridge_found and world.shards==start_shards)
 print("RIDGE_PASS")
 world.watch_paid=false
 world.watch_active=true
 world.watch_elite=false
 world.pack[8].hp=100
 world.hero.position=Vector3(0,4.05,57)
 world._process(0.016)
 assert(world.tracked==world.pack[8] and world.distance_tag.visible)
 world.hero.position=Vector3(13,0.05,0)
 world._process(0.016)
 assert(world.arrow.visible and not world.distance_tag.visible)
 world.toggle_bag()
 world.show_reset()
 assert(world.reset_panel.visible)
 world.hide_reset()
 assert(not world.reset_panel.visible and world.shards==start_shards)
 world.toggle_bag()
 print("GUIDE_PASS")
 for island:Vector2 in FloorRoute.ISLES:
  for direction:int in 24:
   world.hero.return_safe()
   var ray:=Vector2.RIGHT.rotated(TAU*direction/24)
   var lip:Vector2=island+ray*(FloorRoute.WIDTH[FloorRoute.ISLES.find(island)]-0.02)
   world.hero.position=Vector3(lip.x,FloorRoute.height(island)+0.05,lip.y)
   world.hero.stick=ray*0.43
   world.hero._physics_process(1.0/60)
   assert(world.hero.airborne)
   var measured:=Vector2(world.hero.position.x-lip.x,world.hero.position.z-lip.y)
   assert(measured.normalized().dot(ray)>0.999)
 print("ANGLE_PASS")
 world.fan.strike_power=10
 var single:GuardType=world.pack[0]
 var nearby:GuardType=world.pack[1]
 single.position=Vector3.ZERO
 nearby.position=Vector3.RIGHT
 single.hp=500
 nearby.hp=500
 assert(not world.has_method("collect_charm") and not world.fan.has_method("set_charm"))
 world.health=world.health_limit-2
 for k:int in 12:
  world.fan.inflict(single,world.fan.strike_power)
 assert(single.hp==380 and nearby.hp==500 and world.health==world.health_limit-2)
 print("BASE_ATTACK_PASS")
 world.watch_paid=false
 world.watch_gear=false
 world.watch_elite=false
 world.watch_kills=0
 world.ridge_found=false
 world.hero.position=world.relic.position
 world.update_progress(0.02)
 assert(not world.ridge_found and not world.relic.visible)
 world.reward(Vector3.ZERO)
 world.elite_reward()
 assert(world.watch_kills==0 and not world.watch_elite)
 world.watch_gear=true
 world.update_watch(false)
 assert(world.objective.text=="Defeat foes   0 / 6")
 world.count=2
 world.claimed=false
 world.course_stage=2
 assert(world.target_for_quest()==world.chest)
 world.trap_clock=1.8
 world.hero.position=world.spikes[0].position+Vector3.UP*0.05
 world.tick_traps(0.01)
 assert(world.warnings[0].visible and world.course_stage==2)
 world.tick_traps(0.8)
 assert(world.dead and world.course_stage==0)
 world.death_tick(3)
 world.respawn()
 assert(world.hero.position.distance_to(world.spikes[0].position)>1)
 world.elite_loot=false
 world.spawn_loot(Vector3(0,0,-50),false,true)
 var last:Node3D=world.drops.back()
 world.spawn_loot(Vector3(0,0,-50),true,false)
 var last_item:Node3D=world.drops.back()
 assert(last_item.has_meta("gear"))
 world.update_progress(59.0)
 assert(world.drops.has(last_item))
 assert(world.drops.has(last))
 world.update_progress(1.1)
 assert(not world.drops.has(last))
 assert(not world.drops.has(last_item))
 var fresh:=preload("res://spectral_fan.gd").new()
 world.add_child(fresh)
 var dummy:=GuardType.new()
 world.add_child(dummy)
 dummy.position=Vector3.RIGHT*2
 var foes:Array[GuardType]=[dummy]
 for frame:int in 900:
  fresh.tick(1.0/60,Vector3.ZERO,foes,true)
  if frame==35:
   print("OPEN_HP ",dummy.hp)
   assert(dummy.hp>0)
  if dummy.hp<=0:
   print("SOLO_SECONDS ",(frame+1)/60.0)
   break
 assert(dummy.hp==0)
 world.player_level=1
 var counts:=PackedInt32Array()
 counts.resize(71)
 for ticket:int in world.RANK_TICKETS:
  counts[world.rank_from_ticket(ticket)]+=1
 for rank:int in 71:
  assert(counts[rank]==71-rank)
 world.player_level=3
 world.weapon_level=3
 world.ranks[0]=20
 world.worn[0]=true
 world.apply_gear()
 assert(world.fan.strike_power==10)
 world.spares.clear()
 world.collect_item(0,40)
 assert(world.ranks[0]==20 and world.best_rank(0)==40)
 world.toggle_bag()
 world.select_slot(0)
 world.cycle_copy(1)
 world.use_copy()
 world.toggle_bag()
 assert(world.fan.strike_power==11 and world.ranks[0]==40)
 var materials:int=world.shards
 world.collect_item(0,20)
 assert(world.shards==materials and world.ranks[0]==40)
 world.refresh_inventory()
 assert(world.detail.text.contains("40%"))
 for size:int in [1,3]:
  var armed:=preload("res://spectral_fan.gd").new()
  world.add_child(armed)
  armed.strike_power=10
  var group:Array[GuardType]=[]
  for n:int in size:
   var foe:=GuardType.new()
   world.add_child(foe)
   foe.position=Vector3(2,0,n*0.45)
   group.append(foe)
  for frame:int in 1800:
   armed.tick(1.0/60,Vector3.ZERO,group,true)
   if frame==35:
    assert(armed.kills==0)
   if armed.kills==size:
    print("ARMED_SECONDS ",size," ",(frame+1)/60.0)
    break
  assert(armed.kills==size)
 world.shards=100
 world.legacy_cores=8
 world.elite_reward()
 assert(world.shards==100 and world.legacy_cores==8)
 for idx:int in 3:
  world.spares.clear()
  world.ranks[idx]=-1
  world.collect_item(idx,0)
  assert(world.best_rank(idx)==0)
  world.collect_item(idx,56)
  world.collect_item(idx,55)
  assert(world.best_rank(idx)==56)
  world.collect_item(idx,69)
  assert(world.best_rank(idx)==69)
  world.collect_item(idx,100)
  assert(world.best_rank(idx)==70)
  world.refresh_inventory()
  assert(world.best_rank(idx)==70 and world.gear_levels[idx]==1)
 assert(world.shards==100 and world.legacy_cores==8)
 print("RANK_CAP_PASS")
 # Crossing a cluster between ticks, including two coincident bodies.
 var probe:=preload("res://spectral_fan.gd").new()
 world.add_child(probe)
 var line:Array[GuardType]=[]
 for x:float in [0,0,1.1,1.9,2.6]:
  var victim:=GuardType.new()
  world.add_child(victim)
  victim.position=Vector3(x,0,0)
  line.append(victim)
 line[3].position.z=0.78
 line[4].position.y=4.0
 var cutter:=probe.blades[0]
 cutter.basis=Basis(Vector3.FORWARD,PI/2)*probe.FLIGHT_SCALE
 cutter.position=Vector3(3,0.72,0)
 probe.sweep(cutter,Vector3(-1,0.72,0),line,Vector3.ZERO)
 assert(probe.damage==3*probe.BASE_DAMAGE)
 for idx:int in 5:
  assert(line[idx].hp==GuardType.MAX_HP-(probe.BASE_DAMAGE if idx<3 else 0))
 probe.sweep(cutter,Vector3(-1,0.72,0),line,Vector3.ZERO)
 assert(probe.damage==24)
 probe.sweep(cutter,cutter.position,line,Vector3.ZERO)
 probe.time_alive+=1.0
 probe.sweep(cutter,Vector3(-1,0.72,0),line,Vector3.ZERO)
 assert(probe.damage==48)
 print("PIERCE_PASS")
 var course:Array[GuardType]=[line[0],line[2],line[3]]
 course[0].position=Vector3(-2,0,0)
 course[1].position=Vector3(1,0,0)
 course[2].position=Vector3(3,0,0)
 var visited:Array[GuardType]=[]
 for frame:int in 180:
  probe.tick(1.0/60,Vector3.ZERO,course,true)
  if not visited.has(probe.lead):
   visited.append(probe.lead)
  if frame>65:
   for follower:Node3D in probe.blades:
    assert(follower.position.is_equal_approx(probe.sample_route(probe.elapsed-follower.lag)))
 assert(visited.size()==3)
 print("SHARED_ROUTE_PASS")
 print("BUILD_PASS")
 print("TIMING_PASS")
 world.health=1
 world.grace=0
 world.record_strike(true)
 assert(world.dead and world.health==0 and world.veil.visible)
 world.respawn()
 assert(world.dead)
 world.reward(world.hero.position)
 var death_balance:int=world.shards
 world.tick_loot(1)
 assert(world.shards==death_balance)
 world.tick_loot(60)
 assert(world.drops.is_empty() and world.shards==death_balance)
 world.recover_health(65)
 assert(world.health==0)
 world.death_tick(65)
 assert(world.dead and not world.revive.disabled)
 world.revive.pressed.emit()
 assert(not world.dead and world.health==world.health_limit)
 print("DEATH_PASS")
 print("FIELD_PASS")
 quit()
