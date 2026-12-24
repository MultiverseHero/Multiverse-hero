extends "res://mesh_factory.gd"
const Guard:=preload("res://sentinel.gd")
const Area:=preload("res://area_effect.gd")
const AttackRange:=preload("res://attack_range.gd")
# Separate from AoE, the increased weapon attack reach percentage.
var attack_range_bonus:=0.0
func attack_range_multiplier() -> float:
 return AttackRange.multiplier(attack_range_bonus)
# Global increased area (percent); distinct from reach and target selection.
var area_bonus:=0.0
func area_multiplier() -> float:
 return Area.multiplier(area_bonus)
const RANGED_TAGS:=[&"ranged",&"projectile",&"spectral",&"piercing"]
const MELEE_TAGS:=[&"melee",&"spectral",&"sweep"]
var melee:=false
var active_tags:Array:
 get:
  return MELEE_TAGS if melee else RANGED_TAGS
enum State { DOCKED, SEEK, RECOVER, RETURNING }
class Blade extends Node3D:
 var state:State=State.DOCKED
 var lag:=0.0
 var credited:=-1
 var last_hit:Dictionary[Guard,float]={}
 var touching:Dictionary[Guard,bool]={}
 var trail:MeshInstance3D
 var history:Array[Vector3]=[]
 var launch_from:=Vector3.ZERO
 var display:=Node3D.new()
 var coast:=Vector3.ZERO
 var previous:=Vector3.ZERO
 var returning:=false
 var clock:=0.0
 var travel:=0.0
 var release_offset:=Vector3.ZERO
 var start_pose:=Transform3D.IDENTITY
 var edge_dir:=Vector3.ZERO
var blades:Array[Blade]=[]
var damage:=0
var kills:=0
var time_alive:=0.0
var hinge:=Node3D.new()
var ribs:Array[Node3D]=[]
const UNIT:=0.037
const BASE_DAMAGE:=8
var strike_power:=BASE_DAMAGE
signal struck(foe:Guard)
var armor_pen:=0.0
var tempo:=1.0
var crit_factor:=1.5
var crit_rate:=0.0
var trial_rng:RandomNumberGenerator
var trial_crits:=0
var fraction:=0.0
var carry:=0.0
var combat_rng:=RandomNumberGenerator.new()
func resolve_hit(raw:int,basic:bool) -> int:
 if basic:
  carry+=fraction
  if carry>=0.999999:
   raw+=1
   carry=maxf(0.0,carry-1.0)
 if trial_rng!=null:
  if trial_rng.randf()<crit_rate:
   trial_crits+=1
   return roundi(raw*crit_factor)
  return raw
 return roundi(raw*crit_factor) if crit_rate>0 and combat_rng.randf()<crit_rate else raw
func inflict(foe:Guard,power:int,basic:bool=false,source:String="Skill") -> void:
 if foe.hp<=0:
  return
 if basic:
  power=roundi(power*(1+0.04*book.bonus(0)))
  if float(foe.get_meta("mark",0.0))>0:
   power=roundi(power*1.5)
   foe.set_meta("mark",0.0)
 if float(foe.get_meta("seal",0.0))>0:
  power+=roundi(float(foe.get_meta("seal")))
  foe.set_meta("seal",0.0)
 if float(foe.get_meta("echo",0.0))>0:
  power+=roundi(float(foe.get_meta("echo"))*0.35)
  foe.set_meta("echo",0.0)
 if not basic and float(foe.get_meta("spark",0.0))>0:
  power+=roundi(strike_power*0.4)
  foe.set_meta("spark",0.0)
 if charged(foe):power=roundi(power*1.2)
 power=resolve_hit(power,basic)
 struck.emit(foe)
 damage+=mini(power,foe.hp)
 foe.take_hit(power,"Basic" if basic else source,armor_pen)
 if foe.hp==0:
  kills+=1
  defeated.emit(foe.position)

const FAN:=preload("res://fan.scn")
const MODEL_SCALE:=2.52
const DOCK_RADIUS:=0.382
const HALF_BLADE:=0.199
const FLIGHT_SCALE:=2.10
var flight_shape:=Basis.from_scale(Vector3(3.5,FLIGHT_SCALE,2.1))
const CONTACT_GAP:=0.73
var rings:Array[Node3D]=[]
var core:MeshInstance3D
var rotor_angle:=0.0
var rotor_speed:=0.0
var drive:=0.0
var launch_energy:=0.0
var breath:=0.0
var gem_light:=StandardMaterial3D.new()
var gold_light:=StandardMaterial3D.new()
var halo:=MeshInstance3D.new()
var halo_mat:=StandardMaterial3D.new()
var trail_material:=StandardMaterial3D.new()

func _ready() -> void:
 add_child(book.ui)
 book.ui.hide()
 add_child(hinge)
 var model:=FAN.instantiate()
 add_child(model)
 trail_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 trail_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 trail_material.vertex_color_use_as_albedo=true
 trail_material.cull_mode=BaseMaterial3D.CULL_DISABLED
 for label:String in ["Astral_Dial","Pulse","Orbit_0","Orbit_1"]:
  var part:Node3D=model.find_child(label,true,false)
  part.reparent(hinge,false)
  if label=="Pulse":
   core=part as MeshInstance3D
  elif label.begins_with("Orbit"):
   rings.append(part)
 setup_energy()
 for i:int in ORDER.size():
  var rib:=Node3D.new()
  hinge.add_child(rib)
  ribs.append(rib)
  var b:=Blade.new()
  add_child(b)
  blades.append(b)
  var edge:MeshInstance3D
  if i<12:
   edge=model.find_child("Blade_%02d"%(i+1),true,false)
  else:
   edge=blades[i-12].display.get_child(0).duplicate() as MeshInstance3D
  add_child(b.display)
  if i<12:edge.reparent(b.display,false)
  else:b.display.add_child(edge)
  edge.transform=Transform3D(Basis.IDENTITY,Vector3.DOWN*HALF_BLADE)
  b.trail=MeshInstance3D.new()
  b.trail.mesh=ImmediateMesh.new()
  b.trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(b.trail)
 model.free()
 sync_blades()
 reset_wave()
signal defeated(at:Vector3)
enum Motion { WANDER, WATCH, ENGAGE, FOLLOW }
var motion:=Motion.FOLLOW
var destination:=Vector3.ZERO
var drift:=Vector3.ZERO
var pause:=0.0
var initialized:=false
var mind:=RandomNumberGenerator.new()
var anchor_foe:Guard
func navigate(dt:float,origin:Vector3,guards:Array[Guard],enabled:bool) -> void:
 var center:=origin+UP*0.93
 if not initialized:
  mind.seed=115
  hinge.position=center+Vector3.RIGHT*1.35
  initialized=true
 # Hold one enemy in world space across the blades' individual passes.
 if not enabled or not is_instance_valid(anchor_foe) or not guards.has(anchor_foe) or not eligible(anchor_foe,origin):
  anchor_foe=null
  if enabled:
   for enemy:Guard in guards:
    if eligible(enemy,origin) and (anchor_foe==null or enemy.position.distance_squared_to(hinge.position)<anchor_foe.position.distance_squared_to(hinge.position)):
     anchor_foe=enemy
 if anchor_foe!=null:
  motion=Motion.ENGAGE
  destination=anchor_foe.position+Vector3(-0.88,1.15,0.34)
 elif motion==Motion.ENGAGE or (motion==Motion.FOLLOW and hinge.position.distance_to(center)>1.65) or (not enabled and origin.y<4.99 and origin.z<13.5 and origin.x<10.0) or hinge.position.distance_to(center)>4.2:
  motion=Motion.FOLLOW
  destination=center+Vector3(0.98,0,0.42)
 elif motion==Motion.WATCH and pause>0 and destination.distance_to(center)<3.4:
  pause-=dt
 elif motion!=Motion.WANDER or destination.distance_to(center)>3.4:
  var angle:=mind.randf_range(0,TAU)
  destination=center+Vector3(cos(angle),0,sin(angle))*mind.randf_range(1.35,2.75)
  if origin.y>=4.99:
   destination.z=clampf(destination.z,-11.8,-8.35)
  elif origin.x<10.0 and destination.z< -7.25:
   destination.z=-7.25
  motion=Motion.WANDER
 elif hinge.position.distance_to(destination)<0.28:
  motion=Motion.WATCH
  pause=mind.randf_range(0.32,0.94)
 var relaxed:bool=motion==Motion.WANDER or motion==Motion.WATCH
 var speed:float=1.72 if relaxed else 7.6
 var offset:=destination-hinge.position
 var lateral:=Vector3(-offset.z,0,offset.x).limit_length(1.0)
 var curve:float=0.96*sin(time_alive*1.83)+0.35*cos(time_alive*2.37)
 var desired:Vector3=(offset*3.1+lateral*curve).limit_length(speed)
 desired.y+=0.46*cos(time_alive*2.78)+0.16*sin(time_alive*4.15)
 drift=drift.lerp(desired,1.0-exp(-dt*(4.8 if relaxed else 6.8)))
 hinge.position+=drift*dt
 # A common inhale opens the ribs, lifts the silhouette and brightens the stone.
 var phase:=time_alive*1.74+0.13*sin(time_alive*0.78)
 breath=smoothstep(-1.0,1.0,sin(phase))
 hinge.scale=Vector3.ONE*MODEL_SCALE*(0.965+0.07*breath)
 hinge.rotation=Vector3(-0.96+0.06*sin(time_alive*2.35),0.13*sin(time_alive*1.23),clampf(-drift.x*0.026,-0.13,0.13))

func setup_energy() -> void:
 gem_light.albedo_color=Color("#18c5ea")
 gem_light.roughness=0.16
 gem_light.emission_enabled=true
 gem_light.emission=Color("#12dcff")
 core.material_override=gem_light
 gold_light.albedo_color=Color("#ffb642")
 gold_light.emission_enabled=true
 gold_light.emission=Color("#ffaf30")
 gold_light.roughness=0.24
 # Reinforce the original narrow gold rims at the portrait camera distance.
 for i:int in 2:
  var rim:=MeshInstance3D.new()
  var hoop:=TorusMesh.new()
  var radius:float=0.084 if i==0 else 0.097
  hoop.inner_radius=radius-0.006
  hoop.outer_radius=radius+0.006
  hoop.rings=36
  hoop.ring_segments=6
  rim.mesh=hoop
  rim.material_override=gold_light
  rim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  rim.rotation.x=PI/2
  rings[i].add_child(rim)
  for side_sign:float in [-1.0,1.0]:
   var node:=shape("orb","#ffed86",Vector3(radius*side_sign,0,0),Vector3.ONE*0.021,Vector3.ZERO,rings[i])
   (node as MeshInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var field:=GradientTexture2D.new()
 field.width=64
 field.height=64
 field.fill=GradientTexture2D.FILL_RADIAL
 field.fill_from=Vector2(0.5,0.5)
 field.fill_to=Vector2(1.0,0.5)
 var fade:=Gradient.new()
 fade.offsets=PackedFloat32Array([0.0,0.23,0.56,1.0])
 fade.colors=PackedColorArray([Color.WHITE,Color(0.5,1,1,0.7),Color(0.03,0.8,1,0.23),Color(0.0,0.65,1,0)])
 field.gradient=fade
 halo_mat.albedo_texture=field
 halo_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 halo_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 halo_mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 halo_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 halo.mesh=QuadMesh.new()
 halo.material_override=halo_mat
 halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 halo.position.z=0.065
 hinge.add_child(halo)

func animate_drive(dt:float,active:bool,launched:int) -> void:
 launch_energy=clampf(launch_energy*exp(-dt*5.6)+0.34*launched,0,1)
 var target:float=0.52 if active else 0.0
 target+=0.48*launch_energy
 drive=lerpf(drive,target,1.0-exp(-dt*(14.0 if target>drive else 3.7)))
 rotor_speed=0.86+drive*8.5+launch_energy*3.8
 rotor_angle=fposmod(rotor_angle+rotor_speed*dt,TAU*5)
 for i:int in 2:
  var axis:float=1.0 if i==0 else -1.0
  var tilt:float=axis*(1.20-0.22*drive+0.11*sin(time_alive*1.62+i))
  var angle:float=rotor_angle*(1.0 if i==0 else -0.8)+axis*0.22
  var radius:float=1.06+0.11*breath+0.74*drive
  rings[i].basis=Basis(Vector3.BACK,angle)*Basis(Vector3.RIGHT,tilt)*radius
 var beat:float=0.5+0.5*sin(time_alive*4.8)
 var energy:float=0.18+0.35*breath+drive*(0.34+0.32*beat)+0.44*launch_energy
 core.scale=Vector3.ONE*(0.99+energy*0.33)
 gem_light.emission_energy_multiplier=0.48+energy*1.22
 var heat:float=smoothstep(0.0,0.7,drive)
 gem_light.emission=Color("#12dcff").lerp(Color("#138ed9"),heat)
 gem_light.albedo_color=Color("#18c5ea").lerp(Color("#1666b3"),heat)
 gold_light.albedo_color=Color("#ffb642").lerp(Color("#ff7022"),heat)
 gold_light.emission=Color("#ffaf30").lerp(Color("#ff4812"),heat)
 gold_light.emission_energy_multiplier=0.33+drive*0.72
 halo.scale=Vector3.ONE*(0.19+energy*0.15)
 halo_mat.albedo_color=Color(0.37,0.96,1.0,minf(0.86,0.22+0.54*energy))

# Only the leading edge chooses a route. Followers replay the same timed curve.
var lead:Guard
var last:Guard
var passed:Array[Guard]=[]
var route:Array[Vector3]=[]
var stamps:Array[float]=[]
var elapsed:=0.0
var leg:=0.0
var duration:=0.0
var start:=Vector3.ZERO
var control:=Vector3.ZERO
var inbound:=Vector3.ZERO
var direction:=Vector3.FORWARD
var wave:=0
var side:=1.0
const ORDER:=[5,6,4,7,3,8,2,9,1,10,0,11,12,13]
var shown_count:=-1
func sync_blades() -> void:
 set_visible_blades(book.blades())
func set_visible_blades(count:int) -> void:
 if count==shown_count:return
 shown_count=count
 for i:int in blades.size():
  var b:=blades[i]
  var enabled:=ORDER.find(i)<count
  b.display.visible=enabled
  b.trail.visible=enabled

  if not enabled:
   b.state=State.DOCKED
   b.returning=false
   b.touching.clear()
   b.history.clear()
   b.last_hit.clear()
   b.trail.mesh.clear_surfaces()
   ribs[i].hide()
 schedule_release()
func seat(i:int) -> float:
 var sequence:=ORDER.find(i)
 var offset:=floori(sequence*0.5)+0.5
 if sequence%2==0:offset=-offset
 var half_count:=maxf(1.0,0.5*(shown_count-1))
 var lane:float=(offset+0.5*(shown_count%2))/half_count
 # Sparse fans keep a distinct crown; the twelve-blade relic remains unchanged.
 return lane*lerpf(0.57,1.0,pow(clampf((shown_count-3)/9.0,0.0,1.0),0.72))


func reset_wave() -> void:
 lead=null
 last=null
 passed.clear()
 segments.clear()
 segment_weights.clear()
 route.clear()
 stamps.clear()
 elapsed=0.0
 leg=0.0
 duration=0.0
 schedule_release()
 wave+=1

func schedule_release() -> void:
 # Positive Z rotation places a dock to screen left. Keep the old timing slots.
 var active:Array[int]=[]
 for i:int in blades.size():
  if blades[i].display.visible:active.append(i)
 active.sort_custom(func(a:int,b:int)->bool:return seat(a)>seat(b))
 var wait:=0.0
 for slot:int in active.size():
  blades[active[slot]].lag=wait
  var index:int=ORDER[slot]
  wait+=0.063+0.012*sin(2.39*index+wave)+0.009*cos(0.91*index+wave)

func next_foe(origin:Vector3,guards:Array[Guard],from:Vector3) -> Guard:
 var best:Guard
 var score:=INF
 for pass_id:int in 2:
  for enemy:Guard in guards:
   if not eligible(enemy,origin) or passed.has(enemy):
    continue
   if enemy==last and pass_id==1:
    continue
   var cost:=from.distance_squared_to(enemy.position+UP*0.72)
   if cost<score:
    score=cost
    best=enemy
  if best!=null:
   return best
  passed.clear()
 return last if eligible(last,origin) else null

var shelter_meter:=0.0
var segment_weights:Array[float]=[]
var storm_meter:=0.0
func brace() -> void:
 if book.ranks[7]>0:
  guard_windows.append(2.0)
  guard_spent.append(false)
var passes:=0
var segments:Array[float]=[]
func storm_threshold() -> int:
 return 18+3*maxi(0,book.blades()-4)
func route_duration(gap:float) -> float:
 return clampf(gap/9.6+0.12,0.34,1.46*attack_range_multiplier())
func guide(dt:float,origin:Vector3,guards:Array[Guard]) -> bool:
 if not eligible(lead,origin) or leg>=duration:
  if lead!=null and leg>=duration:
   last=lead
   if not passed.has(lead):
    passed.append(lead)
  var first:=route.is_empty()
  start=hinge.position if first else route.back()
  lead=next_foe(origin,guards,start)
  if lead==null:
   return false
  var offset:=lead.position+UP*0.72-start
  offset.y=0
  var gap:=offset.length()
  if first:
   direction=offset.normalized() if gap>0.01 else Vector3.FORWARD
   route.append(start)
   stamps.append(0.0)
  leg=0.0
  passes+=1
  side=-side
  var flank:=Vector3(-direction.z,0,direction.x)*side
  if last==lead or (gap<0.55 and not first):
   duration=0.869+0.043*sin(time_alive*1.7)
   control=start+direction*3.35+UP*0.54
   inbound=(direction*0.25+flank*0.97).normalized()*3.4-UP*0.22
  else:
   # Extend the maximum route time, not the nominal travel-speed coefficient.
   duration=route_duration(gap)
   var axis:=offset.normalized() if gap>0.01 else direction
   control=start+direction*minf(1.45,gap*0.4+0.31)+UP*0.35
   inbound=(axis+Vector3(-axis.z,0,axis.x)*side*0.41).normalized()*maxf(0.75,gap*0.39)
  # A short hop between nearby enemies is only part of a full attack arc.
  # Store by pass, so trailing blades credit their own path even after a turn.
  segments.push_front(elapsed)
  segment_weights.push_front(1.0 if first or last==lead else minf(1.0,duration/0.869))
  if segments.size()>8:
   segments.pop_back()
   segment_weights.pop_back()
 leg+=dt
 elapsed+=dt
 var end:=lead.position+UP*0.72
 var next:=start.bezier_interpolate(control,end-inbound,end,minf(1,leg/duration))
 var heading:Vector3=next-route.back()
 heading.y=0
 if heading.length_squared()>0.00001:
  direction=heading.normalized()
 route.append(next)
 stamps.append(elapsed)
 while stamps.size()>2 and stamps[1]<elapsed-1.15:
  stamps.pop_front()
  route.pop_front()
 return true

func sample_route(at:float) -> Vector3:
 var hi:=clampi(stamps.bsearch(at),1,stamps.size()-1)
 var fraction:float=clampf((at-stamps[hi-1])/maxf(0.00001,stamps[hi]-stamps[hi-1]),0,1)
 return route[hi-1].lerp(route[hi],fraction)

func sweep(b:Blade,before:Vector3,guards:Array[Guard],origin:Vector3) -> void:
 var along:=b.basis.y.normalized()*HALF_BLADE*FLIGHT_SCALE
 var a:=before-along
 var z:=b.position+along
 for foe:Guard in guards:
  if not eligible(foe,origin):
   b.touching.erase(foe)
   continue
  var center:=foe.position+UP*0.72
  var near:=Geometry3D.get_closest_point_to_segment(center,a,z)
  var radius:float=0.55 if foe.elite else 0.44
  if near.distance_squared_to(center)>radius*radius:
   b.touching.erase(foe)
   continue
  if not b.touching.has(foe) and time_alive-float(b.last_hit.get(foe,-10.0))>=CONTACT_GAP/tempo:
   b.last_hit[foe]=time_alive
   inflict(foe,strike_power,true)
   var serial:=passes
   for stamp:float in segments:
    if elapsed-b.lag>=stamp:
     break
    serial-=1
   if b.credited!=serial:
    b.credited=serial
    charge(foe,origin,guards,segment_weights[passes-serial])
  b.touching[foe]=true

func ribbon(b:Blade) -> void:
 var strip:=b.trail.mesh as ImmediateMesh
 strip.clear_surfaces()
 if b.state!=State.SEEK:
  b.history.clear()
  return
 b.history.push_front(b.display.position-b.display.basis.y*HALF_BLADE)
 if b.history.size()>9:
  b.history.pop_back()
 if b.history.size()<2:
  return
 strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,trail_material)
 for j:int in b.history.size():
  var fade:=1.0-float(j)/float(b.history.size())
  var tangent:Vector3=b.history[maxi(0,j-1)]-b.history[mini(j+1,b.history.size()-1)]
  var edge:=tangent.cross(Vector3(0,0.84,0.54)).normalized()*0.093*fade
  strip.surface_set_color(Color(0.018,0.65,1.0,0.86*fade))
  strip.surface_add_vertex(b.history[j]+edge)
  strip.surface_add_vertex(b.history[j]-edge)
 strip.surface_end()

func tick(dt:float,origin:Vector3,guards:Array[Guard],enabled:bool) -> void:
 sync_blades()
 advance_extra(dt,guards)
 advance_storm(dt,guards)
 advance_wave(dt,guards)
 time_alive+=dt
 navigate(dt,origin,guards,enabled and not melee)
 if melee and swing(dt,origin,guards,enabled):
  return
 var active:=enabled and not melee and guide(dt*tempo,origin,guards)
 if not active and not route.is_empty():
  reset_wave()
 var span:=1.35+0.175*breath
 var launched:=0
 for i:int in blades.size():
  var b:=blades[i]
  var rib:=ribs[i]
  if not b.display.visible:continue
  rib.rotation.z=span*seat(i)
  var dock:=hinge.transform*(rib.basis*Vector3.UP*DOCK_RADIUS)
  var aligned:Basis=hinge.basis*rib.basis
  var age:=elapsed-b.lag
  var was_seeking:=b.state==State.SEEK
  var before:=b.position
  if b.state==State.DOCKED:
   before=dock
  if active and age>=0:
   if b.state!=State.SEEK:
    b.launch_from=before
    launched+=1
   b.state=State.SEEK
   var join:=smoothstep(0.0,0.215,age)
   b.position=b.launch_from.lerp(sample_route(age),join)
   var diff:=b.position-before
   if diff.length_squared()>0.000001 and diff.normalized().cross(UP).length_squared()>0.0001:
    var facing:=Basis.looking_at(diff.normalized(),UP)*Basis(Vector3.RIGHT,-PI/2)
    b.basis=facing.rotated(diff.normalized(),0.24*sin(6.1*age))*flight_shape
   elif age<=0.001:
    b.basis=aligned
   if age>0.018:
    sweep(b,before,guards,origin)
  else:
   b.touching.clear()
   b.position=before.move_toward(dock,dt*12.5)
   if b.position.distance_to(dock)<0.001:
    b.state=State.DOCKED
    b.position=dock
    b.basis=aligned
   else:
    b.state=State.RETURNING
    var dir:Vector3=(dock-b.position).normalized()
    if absf(dir.y)<0.999:
     b.basis=Basis.looking_at(dir,UP)*Basis(Vector3.RIGHT,-PI/2)*flight_shape
  display_path(b,was_seeking,i,age,dt,dock,aligned)
  rib.visible=not b.returning and b.state==State.DOCKED
  ribbon(b)
 animate_drive(dt,active,launched)

const RANGED_REACH:=165*UNIT
func ranged_attack_radius() -> float:
 return AttackRange.radius(RANGED_REACH,attack_range_bonus)
func eligible(enemy:Guard,origin:Vector3) -> bool:
 return enemy!=null and enemy.hp>0 and absf(origin.y-enemy.position.y)<0.6 and AttackRange.contains(enemy.position-origin,ranged_attack_radius(),true)


# The displayed relic owns its own pose. Never navigate or query targets here.
const SHOWCASE_BLADES:=12
func wake_shake(age:float) -> float:
 # Wind up slowly, shake twice and settle before turning to the player.
 var t:=clampf((age-0.15)/0.88,0.0,1.0)
 var envelope:=smoothstep(0.0,0.23,t)*(1.0-smoothstep(0.42,1.0,t))
 return -sin(TAU*(1.35*t+1.05*t*t))*envelope

func present(dt:float,age:float) -> void:
 set_visible_blades(SHOWCASE_BLADES)
 var awake:=smoothstep(0.0,0.58,age)
 var first:=exp(-pow((age-0.29)/0.14,2.0))
 var second:=exp(-pow((age-0.63)/0.12,2.0))
 var pulse:float=first+second*0.64
 var inhale:=0.5+0.5*sin(age*2.45+0.24*sin(age*1.1))
 time_alive+=dt*awake
 breath=awake*inhale
 animate_drive(dt*awake,false,0)
 var flare:=pulse+0.55*exp(-pow((age-1.38)/0.33,2.0))
 gem_light.albedo_color=Color("#16445d").lerp(Color("#19d6f4"),awake)
 gem_light.emission_energy_multiplier=0.06+awake*(0.82+inhale*0.84)+flare*2.35
 gold_light.emission_energy_multiplier=0.14+awake*0.42+flare
 core.scale=Vector3.ONE*(0.78+awake*(0.34+0.12*inhale)+0.23*flare)
 halo.scale=Vector3.ONE*(0.12+awake*(0.21+0.07*inhale)+flare*0.24)
 halo_mat.albedo_color=Color(0.24,0.94,1,0.05+0.42*awake+0.33*flare)
 for j:int in 2:
  var signum:float=1.0 if j==0 else -1.0
  var angle:float=signum*(0.22+rotor_angle*(1.0 if j==0 else 0.8)+3.4*smoothstep(0.23,1.88,age))
  var tilt:float=signum*(1.12+0.21*awake*sin(age*1.7+j))
  rings[j].basis=Basis(Vector3.BACK,angle)*Basis(Vector3.RIGHT,tilt)*(1.0+0.38*awake+0.23*flare)
 for i:int in blades.size():
  if not blades[i].display.visible:continue
  var lane:=seat(i)
  var delay:=0.83+0.32*absf(lane)+0.055*lane
  var rise:=smoothstep(delay,delay+0.48,age)
  var rest:=smoothstep(delay+0.49,delay+1.06,age)
  var arc:=rise-rest
  var spread:=1.06+0.32*rise+0.2*arc+0.075*breath
  var beat:=rise*sin(age*2.45-absf(lane)*1.6+lane*0.33)
  var flutter:=wake_shake(age-absf(lane)*0.10)
  var pivot:=Basis(Vector3.BACK,lane*spread+0.073*flutter)*Basis(Vector3.RIGHT,0.09*flutter)
  var distance:=DOCK_RADIUS-0.043+0.055*rise+0.095*arc+0.012*beat
  blades[i].position=hinge.transform*(pivot*Vector3.UP*distance+Vector3.BACK*(0.045*arc+0.009*beat))
  blades[i].basis=hinge.basis*pivot*Basis(Vector3.UP,lane*0.32*arc+0.06*beat)
  blades[i].display.transform=blades[i].transform


const REACH:=2.65
# Attack Range gates initiation; AoE scales only the already-started sweep.
func sweep_base_radius() -> float:
 return REACH+5*UNIT*book.extras(book.ranks)
func melee_attack_radius() -> float:
 return AttackRange.radius(sweep_base_radius(),attack_range_bonus)
func sweep_radius() -> float:
 return Area.radius(melee_attack_radius(),area_bonus)
var swing_area_scale:=1.0
var swing_range_scale:=1.0
var swing_clock:=-1.0
var swing_axis:=Vector3.FORWARD
var sweep_side:=1.0

func change_stance(value:bool) -> void:
 if value==melee:
  return
 melee=value
 book.switch_tree()
 cascade_known=book.ranks[3]>0
 sync_blades()
 actions=0
 carry=0.0
 anchor_foe=null
 guard_windows.clear()
 guard_spent.clear()
 reset_wave()
 swing_clock=-1
 contacts=0
 storm_meter=0.0
 shelter_meter=0.0
 initialized=false
 for b:Blade in blades:
  b.state=State.DOCKED
  b.returning=false
  b.touching.clear()
  ribbon(b)

func swing(dt:float,origin:Vector3,guards:Array[Guard],enabled:bool) -> bool:
 if not enabled:
  swing_clock=-1
  return false
 if swing_clock<0 or swing_clock>=0.92:
  var closest:Guard
  var best:=melee_attack_radius()
  for foe:Guard in guards:
   if foe.hp>0 and absf(origin.y-foe.position.y)<0.6 and AttackRange.contains(foe.position-origin,best):
    best=foe.position.distance_to(origin)
    closest=foe
  if closest==null:
   swing_clock=-1
   return false
  swing_axis=closest.position-origin
  swing_axis.y=0
  swing_axis=swing_axis.normalized() if swing_axis.length()>0.001 else Vector3.FORWARD
  sweep_side=-sweep_side
  swing_area_scale=area_multiplier()
  swing_range_scale=attack_range_multiplier()
  swing_clock=0
  charge(closest,origin,guards)
  for b:Blade in blades:
   b.touching.clear()
 var old:=smoothstep(0.10,0.68,swing_clock)
 swing_clock+=dt*tempo
 var phase:=smoothstep(0.10,0.68,swing_clock)
 var turn:=sweep_side*lerpf(-2.12,2.12,phase)
 var ray:=swing_axis.rotated(UP,turn)
 var center:=origin+UP*(0.76+0.15*sin(PI*phase))
 # Keep angular width/timing and horizontal visual footprint in sync.
 var extent:=swing_area_scale*swing_range_scale
 hinge.position=center+ray*0.48*extent
 hinge.basis=Basis.from_scale(Vector3(extent,1.0,extent))*Basis(ray.cross(UP),ray,UP)*MODEL_SCALE
 for i:int in blades.size():
  var b:=blades[i]
  if not b.display.visible:continue
  var lane:=seat(i)*0.67
  ribs[i].visible=true
  ribs[i].rotation.z=lane
  (b.display.get_child(0) as MeshInstance3D).scale=Vector3.ONE
  b.state=State.DOCKED
  b.basis=hinge.basis*ribs[i].basis
  b.position=hinge.position+b.basis.y*DOCK_RADIUS
  b.display.transform=b.transform
  var axis:=b.basis.y.normalized()
  var prior:=axis.rotated(UP,(old-phase)*4.24*sweep_side)
  if old==phase:
   continue
  for foe:Guard in guards:
   if foe.hp<=0 or absf(origin.y-foe.position.y)>=0.6 or b.touching.has(foe):
    continue
   var v:=foe.position-origin
   v.y=0
   if not Area.contains(v,sweep_base_radius()*extent,true):
    continue
   var delta:=absf(prior.signed_angle_to(axis,UP))
   if v.length()>0.36 and absf(v.signed_angle_to((axis+prior).normalized(),UP))>delta*0.5+asin(minf(1.0,0.36/v.length())):
    continue
   b.touching[foe]=true
   inflict(foe,strike_power,true)
 animate_drive(dt,true,3 if old==0 and phase>0 else 0)
 return true

const CASCADE_CONTACTS:=4
const Ground:=preload("res://route.gd")
var cascade_known:=false
var contacts:=0
var lockout:=0.0
var near_casts:=0
var far_casts:=0
class Burst extends RefCounted:
 var next_pulse:=0
 var delay:=0.0
 var base:=Vector3.ZERO
 var axis:=Vector3.ZERO
 var close:=false
 var power:=0
 var area_scale:=1.0
var waves:Array[Burst]=[]
var blooms:Array[Node3D]=[]

func clear_cascade() -> void:
 scheduled.clear()
 guard_windows.clear()
 guard_spent.clear()
 clear_storm()
 waves.clear()
 for effect:Node3D in blooms:
  effect.queue_free()
 blooms.clear()
 contacts=0
 storm_meter=0.0
 shelter_meter=0.0
 lockout=0.0
 swing_clock=-1

func charge(target:Guard,origin:Vector3,_guards:Array[Guard],weight:float=1.0) -> void:
 secondary(target,origin)
 if not cascade_known and book.ranks[7]==0:
  return
 if not melee:
  # Keep the existing defensive proc independent of the storm tuning.
  if book.ranks[7]>0:
   var targets:=0
   for foe:Guard in _guards:
    if eligible(foe,origin):
     targets+=1
     if targets==3:break
   shelter_meter+=1.0/(18+(6+3*maxi(0,targets-1))*maxi(0,book.blades()-6))
   if shelter_meter>=0.999999:
    shelter_meter=maxf(0.0,shelter_meter-1.0)
    brace()
  if cascade_known:
   storm_meter+=weight/storm_threshold()
   if storm_meter>=0.999999:
    storm_meter=maxf(0.0,storm_meter-1.0)
    start_storm(target.position)
  return
 contacts=mini(contacts+1,CASCADE_CONTACTS)
 if contacts<CASCADE_CONTACTS:
  return
 contacts=0
 lockout=1.15
 brace()
 if cascade_known:begin_ground_wave(target,origin,true)

# Keep the legacy long wave available for old content.
func begin_ground_wave(target:Guard,origin:Vector3,short_wave:bool) -> void:
 var cast:=Burst.new()
 waves.append(cast)
 cast.close=short_wave
 cast.area_scale=area_multiplier()
 if cast.close:
  near_casts+=1
 else:
  far_casts+=1
 cast.base=origin
 cast.axis=target.position-origin
 cast.axis.y=0
 cast.axis=cast.axis.normalized() if cast.axis.length()>0.001 else (swing_axis if melee else direction)
 cast.power=roundi(strike_power*book.signature())


func advance_wave(dt:float,guards:Array[Guard]) -> void:
 lockout=maxf(0,lockout-dt)
 for i:int in range(blooms.size()-1,-1,-1):
  var effect:=blooms[i]
  var age:=float(effect.get_meta("age"))+dt
  effect.set_meta("age",age)
  effect.scale.y=0.02+smoothstep(0.0,0.08,age)*(1.0-smoothstep(0.12,0.37,age))
  if age>0.37:
   blooms.remove_at(i)
   effect.queue_free()
 for n:int in range(waves.size()-1,-1,-1):
  var burst:=waves[n]
  advance_burst(burst,dt,guards)
  if burst.next_pulse>=5:
   waves.remove_at(n)
func cascade_base_radius(close_wave:bool,finale:bool) -> float:
 return (1.32+UNIT*(2*book.ranks[4]+(10 if book.path(0,0)==1 else 0)) if close_wave else 0.91)*(1.38 if finale else 1.0)
func advance_burst(cast:Burst,dt:float,guards:Array[Guard]) -> void:
 cast.delay-=dt
 if cast.delay>0:
  return
 cast.delay+=0.115
 var finale:=cast.next_pulse==4
 var point:=cast.base+cast.axis*((0.30+cast.next_pulse*(0.62+(0.41 if book.path(0,3)==1 else 0.0))) if cast.close else (0.55+cast.next_pulse*1.33))
 cast.next_pulse+=1
 var height:=Ground.height(Vector2(point.x,point.z))
 if height<0 or absf(height-cast.base.y)>0.65:
  cast.next_pulse=5
  return
 point.y=height+0.065
 var radius:=cascade_base_radius(cast.close,finale)*cast.area_scale
 erupt(point,radius,finale,cast.next_pulse)
 var power:=maxi(1,roundi(cast.power*(1.8 if finale else 0.80)))
 for foe:Guard in guards:
  var offset:=foe.position-point
  if foe.hp>0 and absf(offset.y)<0.65 and Area.contains(offset,radius,true):
   var value:=float(power)
   if book.path(0,0)==0:value*=1.18
   if book.path(0,1)==1 and iced(foe):value*=1.35
   if book.path(0,2)==0:schedule(foe.position,0.25,value*0.22,cast.area_scale,null,"",true)
   if book.path(0,2)==1:schedule(foe.position,0.3,value*0.25,0,foe)
   if book.path(0,3)==0 and area_around(point,radius,true).size()==1:value*=1.45
   if book.path(0,3)==1 and cast.next_pulse>1:value*=1.5
   if book.path(0,4)==0:shock(foe,1.4)
   if book.path(0,4)==1:value*=1.18
   if book.path(0,1)==0 or book.ranks[5]>0:chill(foe,1.0)
   inflict(foe,roundi(value),false,"Cascade")
func erupt(point:Vector3,radius:float,finale:bool,next_pulse:int) -> void:
 var mound:=Node3D.new()
 add_child(mound)
 blooms.append(mound)
 mound.position=point
 mound.set_meta("age",0.0)
 var tint:="#fff2b8" if finale else "#8efbff"
 var rim:=TorusMesh.new()
 rim.outer_radius=radius
 rim.inner_radius=radius*0.92
 rim.rings=24
 rim.ring_segments=6
 var border:=MeshInstance3D.new()
 border.mesh=rim
 var glow:=StandardMaterial3D.new()
 glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.albedo_color=Color(tint)
 border.material_override=glow
 mound.add_child(border)
 for j:int in (11 if finale else 7):
  var distance:=radius*sqrt(j/12.0 if finale else j/8.0)*0.87
  var spot:=Vector3.RIGHT.rotated(UP,j*2.4+next_pulse)*distance
  var h:=(1.48 if finale else 0.94)*(1.0-0.45*distance/radius)
  var ice:=MeshInstance3D.new()
  var peak:=CylinderMesh.new()
  peak.radial_segments=5
  peak.bottom_radius=0.24*radius
  peak.top_radius=0
  peak.height=h
  ice.mesh=peak
  var mat:=StandardMaterial3D.new()
  mat.albedo_color=Color(tint if j%3==0 else "#298bc2")
  mat.emission_enabled=true
  mat.emission=Color("#174063")
  ice.material_override=mat
  mound.add_child(ice)
  ice.position=spot+UP*h*0.44
  ice.rotation=Vector3(spot.z*0.27,j*1.5,-spot.x*0.27)
 mound.scale.y=0.22

const STORM_RADIUS:=1.88
class Storm extends RefCounted:
 var root:Node3D
 var bolt:Node3D
 var elapsed:=0.0
 var pulses:=0
 var radius:=1.88
 var base_radius:=1.88
 var seen:Dictionary={}
 var stored:=0.0
 var initial:Guard
 var anchor:=Vector3.ZERO
 var power:=0
var storms:Array[Storm]=[]
func clear_storm() -> void:
 for cast:Storm in storms:
  cast.root.queue_free()
 storms.clear()
func storm_base_radius() -> float:
 return STORM_RADIUS+4*UNIT*book.ranks[4]
func start_storm(point:Vector3) -> void:
 far_casts+=1
 var cast:=Storm.new()
 storms.append(cast)
 var storm:=Node3D.new()
 cast.anchor=point+UP*0.06
 cast.root=storm
 add_child(storm)
 storm.position=point+UP*0.06
 cast.power=maxi(1,roundi(strike_power*0.8*book.signature()))
 cast.base_radius=storm_base_radius()
 cast.radius=cast.base_radius*area_multiplier()
 # Anchor selection is target acquisition, not area coverage.
 for enemy:Guard in around(point,cast.base_radius):
  if cast.initial==null or enemy.hp>cast.initial.hp:
   cast.initial=enemy
 shape("ring","#dfacff",Vector3.ZERO,Vector3(cast.radius*2,0.6,cast.radius*2),Vector3.ZERO,storm)
 var lightning:=Node3D.new()
 cast.bolt=lightning
 storm.add_child(lightning)
 var factor:=cast.radius/cast.base_radius
 lightning.scale=Vector3(factor,1.0,factor)
 for j:int in 3:
  var end:=Vector3.RIGHT.rotated(UP,j*TAU/3.0)*(1.25 if j>0 else 0.0)
  var tip:=end
  for k:int in 5:
   var next:=end+Vector3(0.26*sin(k*4.0+j),0.76*(k+1),0.18*cos(k*4.0+j))
   var bolt:=shape("box",LIGHT if j==0 else "#dfacff",(tip+next)*0.5,Vector3(0.075,tip.distance_to(next),0.075),Vector3.ZERO,lightning)
   bolt.quaternion=Quaternion(UP,tip.direction_to(next))
   tip=next
  shape("ring",LIGHT,end+UP*0.04,Vector3.ONE*0.72,Vector3.ZERO,lightning)

func advance_storm(dt:float,guards:Array[Guard]) -> void:
 field=guards
 for i:int in range(storms.size()-1,-1,-1):
  var cast:=storms[i]
  cast.elapsed+=dt
  while cast.pulses<4 and cast.elapsed>=cast.pulses*0.75:
   cast.pulses+=1
   cast.bolt.rotation.y=cast.pulses*1.74
   if book.path(0,0)==0 and cast.initial!=null and cast.initial.hp>0:
    var follow:=cast.initial.position+UP*0.06
    cast.root.position=cast.anchor+(follow-cast.anchor).limit_length(cast.base_radius*0.5)
   var point:=cast.root.position
   var pool:=area_around(point,cast.radius)
   for enemy:Guard in pool:
    var value:=float(cast.power)
    if book.path(0,0)==1:value*=1+0.12*int(cast.seen.get(enemy,0))
    cast.seen[enemy]=int(cast.seen.get(enemy,0))+1
    if book.path(0,3)==1 and pool.size()==1:value*=1.45
    if book.path(0,4)==1:
     cast.stored+=value*0.25
     value*=0.75
    if (book.path(0,2)==0 and cast.pulses==1) or combat_rng.randf()<0.03*book.bonus(5):shock(enemy,1.6)
    if book.path(0,2)==1 and cast.pulses==4 and charged(enemy) and combat_rng.randf()<0.7:chill(enemy,1.2)
    inflict(enemy,roundi(value),false,"Storm")
    if book.path(0,4)==0:enemy.set_meta("spark",3.0)
   if cast.pulses==4:
    if book.path(0,1)==0 and cast.initial!=null:inflict(cast.initial,cast.power,false,"Storm")
    if book.path(0,1)==1:
     var quota:=2
     for foe:Guard in around(point,cast.base_radius*2):
      if not pool.has(foe) and quota>0:
       inflict(foe,cast.power,false,"Storm")
       quota-=1
    if book.path(0,3)==0:schedule(point,0.1,cast.power*0.55,cast.radius*1.35,null,"",true)
    if cast.stored>0:schedule(point,0.45,cast.stored/maxi(1,pool.size()),cast.radius,null,"",true)
  cast.bolt.visible=fmod(cast.elapsed,0.75)<0.17
  if cast.elapsed>=2.55:
   cast.root.queue_free()
   storms.remove_at(i)
# Visual recovery is independent of the collision trace and its launch clock.
func display_path(b:Blade,was_seeking:bool,i:int,age:float,dt:float,dock:Vector3,aligned:Basis) -> void:
 var skin:=b.display
 var lane:=seat(i)*0.5
 var sparse:=clampf((9-shown_count)/6.0,0.0,1.0)
 var edge:=skin.get_child(0) as MeshInstance3D
 var crown:=Vector3(1.0+0.55*sparse,1.0+sparse*(0.15-0.60*absf(lane)),1.0)
 var opening:=smoothstep(0,0.215,age) if b.state==State.SEEK else 0.0
 if was_seeking and b.state!=State.SEEK:opening=1.0
 elif b.returning and b.state!=State.SEEK:opening=1.0-smoothstep(0.50,1.0,b.clock/b.travel)
 edge.scale=crown.lerp(Vector3.ONE,opening)
 if b.state==State.SEEK:
  if not was_seeking:
   b.release_offset=skin.position-b.launch_from if b.returning else Vector3.ZERO
   b.start_pose=skin.transform
   b.returning=false
  var t:=smoothstep(0,0.215,age)
  var at:=b.position+b.release_offset*(1-t)+aligned.y.normalized()*sin(PI*t)*(0.14+absf(lane)*0.14)
  var delta_pos:=at-skin.position
  if delta_pos.length_squared()>0.000001:
   b.coast=delta_pos.normalized()
  skin.position=at
  skin.basis=blend_frame(b.start_pose.basis,b.basis,smoothstep(0,0.10,age)) if age<0.10 else b.basis
  return
 if was_seeking:
  b.returning=true
  b.start_pose=skin.transform
  b.clock=0
  b.travel=0.54+0.026*ORDER.find(i)+minf(0.22,skin.position.distance_to(dock)*0.024)
  b.edge_dir=b.coast if b.coast.length()>0.1 else b.basis.y.normalized()
 if not b.returning:
  skin.transform=Transform3D(aligned,dock)
  return
 b.clock+=dt
 var t:=minf(1,b.clock/b.travel)
 var drift_out:=b.edge_dir*(0.67+0.21*absf(lane))
 var depart:=b.start_pose.origin+drift_out
 var aim:=dock-aligned.y.normalized()*0.32
 var flank:=Vector3(-b.edge_dir.z,0,b.edge_dir.x)*(0.86 if lane>0 else -0.86)
 var u:=clampf((t-0.115)/0.885,0,1)
 var at:=b.start_pose.origin+drift_out*(t/0.115)
 if u>0:
  at=depart.bezier_interpolate(depart+drift_out*1.4+flank+UP*(0.51+absf(lane)),aim,dock,1.0-pow(1.0-u,1.55))
 var tangent:=at-skin.position
 if tangent.length()>0.0001 and absf(tangent.normalized().y)<0.995:
  var aim_basis:=Basis.looking_at(tangent.normalized(),UP)*Basis(Vector3.RIGHT,-PI/2)*flight_shape
  skin.basis=blend_frame(skin.basis,aim_basis,minf(1,dt*16))
 skin.position=at
 skin.basis=blend_frame(skin.basis,aligned,smoothstep(0.60,1,t))
 if t>=1:
  skin.transform=Transform3D(aligned,dock)
  b.returning=false

func blend_frame(a:Basis,b:Basis,t:float) -> Basis:
 return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(),t))*Basis.from_scale(a.get_scale().lerp(b.get_scale(),t))
var book:=preload("res://mastery.gd").new()
var guard_windows:Array[float]=[]
var guard_spent:Array[bool]=[]
var actions:=0
var scheduled:Array[Dictionary]=[]
var field:Array[Guard]=[]
func paused_foe(enemy:Guard,dt:float) -> bool:
 for key:String in ["ice","shock","slow","spark","mark"]:
  var left:=float(enemy.get_meta(key,0.0))
  if left>0:
   enemy.set_meta(key,0.0 if enemy.hp<=0 else maxf(0,left-dt))
 return float(enemy.get_meta("ice",0.0))>0 and enemy.hp>0
func chill(foe:Guard,seconds:float) -> void:
 foe.set_meta("ice",maxf(float(foe.get_meta("ice",0.0)),seconds*(1+0.1*book.ranks[5] if melee else 1.0)))
func shock(foe:Guard,seconds:float) -> void:
 foe.set_meta("shock",maxf(float(foe.get_meta("shock",0.0)),seconds))
func iced(foe:Guard) -> bool:
 return float(foe.get_meta("ice",0.0))>0
func charged(foe:Guard) -> bool:
 return float(foe.get_meta("shock",0.0))>0
func around(at:Vector3,radius:float) -> Array[Guard]:
 var pool:Array[Guard]=[]
 for foe:Guard in field:
  if foe.hp>0 and absf(foe.position.y-at.y)<0.65 and foe.position.distance_to(at)<=radius:
   pool.append(foe)
 return pool
func area_around(at:Vector3,radius:float,flat:bool=false) -> Array[Guard]:
 var pool:Array[Guard]=[]
 for foe:Guard in field:
  var offset:=foe.position-at
  if foe.hp>0 and absf(offset.y)<0.65 and Area.contains(offset,radius,flat):pool.append(foe)
 return pool
func guard_hit(origin:Vector3,guards:Array[Guard]) -> float:
 if guard_windows.is_empty():
  return 0.0
 if book.ranks[8]>0:
  for i:int in guard_windows.size():
   if guard_spent[i]:
    continue
   guard_spent[i]=true
   var radius:=Area.radius(85*UNIT,area_bonus)
   if melee:guard_area_ring(origin,radius)
   for foe:Guard in guards:
    var in_area:=foe.hp>0 and absf(origin.y-foe.position.y)<0.6 and Area.contains(foe.position-origin,radius) if melee else eligible(foe,origin)
    if in_area:
     if melee:
      chill(foe,1.5)
     else:
      shock(foe,1.6)
     inflict(foe,roundi(strike_power*25/16.0),false,"Guard")
     if not melee:
      break
 return minf(0.9,0.04*book.bonus(7))
func guard_area_ring(at:Vector3,radius:float) -> void:
 var ring:=Node3D.new()
 add_child(ring)
 ring.position=at+UP*0.05
 shape("ring",LIGHT,Vector3.ZERO,Vector3(radius*2,0.06,radius*2),Vector3.ZERO,ring)
 ring.set_meta("age",0.0)
 blooms.append(ring)
# Base radii are scaled when scheduled; already-scaled parent effects pass true.
# A skill that schedules a future Skyfall also snapshots its scale now.
func schedule(at:Vector3,delay:float,power:float,radius:float,target:Guard=null,tag:String="",radius_is_effective:bool=false) -> void:
 var factor:=area_multiplier()
 var effective:=radius if radius_is_effective else radius*factor
 scheduled.append({"at":at,"wait":delay,"power":power,"radius":effective,"target":target,"tag":tag,"area_scale":factor})
func advance_extra(dt:float,guards:Array[Guard]) -> void:
 field=guards
 for i:int in range(guard_windows.size()-1,-1,-1):
  guard_windows[i]-=dt
  if guard_windows[i]<=0:
   guard_windows.remove_at(i)
   guard_spent.remove_at(i)
 for i:int in range(scheduled.size()-1,-1,-1):
  var job:Dictionary=scheduled[i]
  job.wait-=dt
  if job.wait>0:
   continue
  scheduled.remove_at(i)
  var foe:Guard=job.target
  var spot:Vector3=job.at if foe==null else foe.position
  if job.tag=="sky":
   impact(spot,foe,job.power,job.area_scale)
  elif job.radius>0:
   erupt(spot,job.radius,false,1)
   for enemy:Guard in area_around(spot,job.radius):
    inflict(enemy,maxi(1,roundi(job.power)),false,"Follow-up")
  elif foe!=null and foe.hp>0:
   if job.tag=="seal" and float(foe.get_meta("seal",0.0))==0:
    continue
   if job.tag=="seal":
    foe.set_meta("seal",0.0)
   inflict(foe,maxi(1,roundi(job.power)),false,"Follow-up")
func secondary(target:Guard,origin:Vector3) -> void:
 actions+=1
 if book.ranks[18]>0 and actions%(5 if melee else 4+book.blades())==0:
  if melee:
   nova(target.position)
  else:
   relay(target,origin)
 if book.ranks[19]>0 and actions%(7 if melee else 15+book.blades())==0:
  var pool:=around(origin,165*UNIT)
  pool.sort_custom(func(a:Guard,b:Guard)->bool:return a.hp>b.hp)
  if pool.is_empty():
   return
  if melee:
   fang(pool)
  else:
   var victim:=pool[0]
   var at:=victim.position
   if book.path(2,0)==1:
    schedule(at,0.2,strike_power*0.5,1.78)
   schedule(at,0.55,strike_power*25.0/16.0,0.0,victim if book.path(2,0)!=1 else null,"sky")
func nova_base_radius() -> float:
 return (138 if book.path(1,0)==0 else 105)*UNIT
func nova(at:Vector3) -> void:
 var radius:=nova_base_radius()*area_multiplier()
 erupt(at,radius,true,3)
 var pool:=area_around(at,radius)
 for foe:Guard in pool:
  var value:=strike_power*2.25
  var close:=at.distance_to(foe.position)<45*UNIT
  if close and book.path(1,0)==1:value*=1.55
  if book.path(1,1)==0:value*=1.2
  if book.path(1,1)==1:shock(foe,1.5)
  if book.path(1,2)==0 and pool.size()==1:value*=1.5
  if book.path(1,2)==1 and not close:value*=1.45
  if book.path(1,3)==0 and iced(foe):value*=1.3
  if book.path(1,3)==1:chill(foe,2)
  if book.path(1,4)==0:value*=1.25
  if book.path(1,4)==1:schedule(at,0.45,value*0.35,0,foe)
  inflict(foe,roundi(value),false,"Nova")
func fang(pool:Array[Guard]) -> void:
 var count:=mini(pool.size(),1 if book.path(2,0)==1 else 5)
 for i:int in count:
  var foe:=pool[i]
  var value:=strike_power*(4.5 if iced(foe) else 3.375)
  if book.path(2,0)==1:value*=1.3
  if book.path(2,0)==0 and count>=4:value*=0.8
  if book.path(2,1)==0:value*=1.18
  if book.path(2,2)==0 and iced(foe):value*=1.4
  if book.path(2,2)==1:schedule(foe.position,0.4,value*0.3,0,foe)
  if book.path(2,3)==0 and pool.size()==1:value*=1.6
  if book.path(2,3)==1:schedule(foe.position,0.2,value*0.26,1.3)
  if book.path(2,4)==0 and charged(foe):value*=1.35
  if book.path(2,4)==1:chill(foe,1.8)
  erupt(foe.position,0.55,false,1)
  inflict(foe,roundi(value),false,"Fang")
  if book.path(2,1)==1:shock(foe,1.6)
func relay(target:Guard,origin:Vector3) -> void:
 var pool:=around(origin,165*UNIT)
 if pool.is_empty():return
 var at:=origin if book.path(1,0)==0 else target.position
 if book.path(1,0)==1:
  pool.sort_custom(func(a:Guard,b:Guard)->bool:return a.hp>b.hp)
  pool[0].set_meta("mark",3.0)
 var value:=strike_power*11.0/16.0*(1.4 if book.path(1,0)==0 else 1.0)
 var seen:Array[Guard]=[]
 var solo:=pool.size()==1
 for i:int in (6 if book.path(1,1)==0 else 5):
  if pool.is_empty():break
  pool.sort_custom(func(a:Guard,b:Guard)->bool:return a.position.distance_squared_to(at)<b.position.distance_squared_to(at))
  var foe:Guard=pool.pop_front()
  if i>0 and foe.position.distance_to(at)>(6 if book.path(1,1)==0 else 4):break
  seen.append(foe)
  if book.path(1,2)==0:
   if charged(foe) and combat_rng.randf()<0.75:chill(foe,1.0)
   else:foe.set_meta("slow",1.2)
  if book.path(1,2)==1:
   for j:int in 3:schedule(foe.position,0.35*(j+1),value*0.3,0,foe)
  if book.path(1,3)==1:
   for other:Guard in pool:
    if Geometry3D.get_closest_point_to_segment(other.position,at,foe.position).distance_to(other.position)<0.43 and not other.get_meta("cross",false):
     inflict(other,roundi(value),false,"Relay")
     other.set_meta("cross",true)
  at=foe.position
  inflict(foe,roundi(value),false,"Relay")
  if book.path(1,3)==0 and solo:inflict(foe,roundi(value),false,"Relay")
  if book.path(1,4)==0:schedule(at,0.12*(i+1),value*0.5,0,foe)
  if book.path(1,4)==1:
   foe.set_meta("echo",value)
   schedule(at,0.6,value,0,foe,"echo")
 for foe:Guard in field:
  foe.set_meta("cross",false)
 if seen.size()<5 and book.path(1,1)==1:
  for foe:Guard in seen:inflict(foe,roundi(value*0.6),false,"Relay")
func impact_base_radius() -> float:
 return (78 if book.path(2,1)==0 else 48)*UNIT
func impact(spot:Vector3,target:Guard,value:float,snapshot_scale:float=-1.0) -> void:
 var radius:=impact_base_radius()*(area_multiplier() if snapshot_scale<0.0 else snapshot_scale)
 erupt(spot,radius,true,2)
 var pool:=area_around(spot,radius)
 for foe:Guard in pool:
  var amount:=value
  if book.path(2,1)==1 and (foe==target or foe.position.distance_to(spot)<0.5):amount*=1.75
  if book.path(2,2)==0:amount*=1.25
  if book.path(2,2)==1:
   for j:int in 4:schedule(spot,0.45*(j+1),value*0.18,0,foe)
  if book.path(2,3)==0 and pool.size()==1:schedule(spot,0.3,value,0,foe)
  inflict(foe,roundi(amount),false,"Impact")
  if book.path(2,4)==1:
   foe.set_meta("seal",value)
   schedule(spot,2,value*0.5,0,foe,"seal")
 if book.path(2,3)==1:
  var nearby:=around(spot,4)
  for i:int in mini(3,nearby.size()):inflict(nearby[i],roundi(value*0.45),false,"Impact")
 if book.path(2,4)==0:schedule(spot,0.8,value*0.6,radius,null,"",true)
