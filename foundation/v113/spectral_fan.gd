extends "res://mesh_factory.gd"
const Guard:=preload("res://sentinel.gd")
const TAGS:=[&"hybrid",&"melee",&"ranged",&"projectile",&"spectral",&"piercing",&"sweep"]
enum State { DOCKED, SEEK, RECOVER, RETURNING }
class Blade extends Node3D:
 var state:State=State.DOCKED
 var lag:=0.0
 var last_hit:Dictionary[Guard,float]={}
 var touching:Dictionary[Guard,bool]={}
 var trail:MeshInstance3D
 var history:Array[Vector3]=[]
 var launch_from:=Vector3.ZERO
var blades:Array[Blade]=[]
var damage:=0
var kills:=0
var time_alive:=0.0
var hinge:=Node3D.new()
var ribs:Array[Node3D]=[]
const UNIT:=0.037
const BASE_DAMAGE:=8
var strike_power:=BASE_DAMAGE
func inflict(foe:Guard,power:int) -> void:
 if foe.hp<=0:
  return
 damage+=mini(power,foe.hp)
 foe.take_hit(power)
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
 for i:int in 12:
  var rib:=Node3D.new()
  hinge.add_child(rib)
  ribs.append(rib)
  var b:=Blade.new()
  add_child(b)
  blades.append(b)
  var edge:MeshInstance3D=model.find_child("Blade_%02d"%(i+1),true,false)
  edge.reparent(b,false)
  edge.transform=Transform3D(Basis.IDENTITY,Vector3.DOWN*HALF_BLADE)
  b.trail=MeshInstance3D.new()
  b.trail.mesh=ImmediateMesh.new()
  b.trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(b.trail)
 model.free()
 reset_wave()
signal defeated(at:Vector3)
enum Motion { WANDER, WATCH, ENGAGE, FOLLOW }
var motion:=Motion.FOLLOW
var destination:=Vector3.ZERO
var drift:=Vector3.ZERO
var pause:=0.0
var initialized:=false
var mind:=RandomNumberGenerator.new()
func navigate(dt:float,origin:Vector3,guards:Array[Guard],enabled:bool) -> void:
 var center:=origin+UP*0.93
 if not initialized:
  mind.seed=115
  hinge.position=center+Vector3.RIGHT*1.35
  initialized=true
 var focus:Guard=null
 if enabled:
  for enemy:Guard in guards:
   if eligible(enemy,origin) and (focus==null or enemy.position.distance_squared_to(hinge.position)<focus.position.distance_squared_to(hinge.position)):
    focus=enemy
 if (not enabled and origin.y<4.99 and origin.z<13.5 and origin.x<10.0) or hinge.position.distance_to(center)>4.2:
  motion=Motion.FOLLOW
  destination=center+Vector3(0.98,0,0.42)
 elif focus!=null:
  motion=Motion.ENGAGE
  destination=center+(focus.position+UP*0.93-center).limit_length(2.25)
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
const ORDER:=[5,6,4,7,3,8,2,9,1,10,0,11]

func reset_wave() -> void:
 lead=null
 last=null
 passed.clear()
 route.clear()
 stamps.clear()
 elapsed=0.0
 leg=0.0
 duration=0.0
 var wait:=0.0
 for index:int in ORDER:
  blades[index].lag=wait
  wait+=0.063+0.012*sin(2.39*index+wave)+0.009*cos(0.91*index+wave)
 wave+=1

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
  side=-side
  var flank:=Vector3(-direction.z,0,direction.x)*side
  if last==lead or (gap<0.55 and not first):
   duration=0.869+0.043*sin(time_alive*1.7)
   control=start+direction*3.35+UP*0.54
   inbound=(direction*0.25+flank*0.97).normalized()*3.4-UP*0.22
  else:
   duration=clampf(gap/9.6+0.12,0.34,1.46)
   var axis:=offset.normalized() if gap>0.01 else direction
   control=start+direction*minf(1.45,gap*0.4+0.31)+UP*0.35
   inbound=(axis+Vector3(-axis.z,0,axis.x)*side*0.41).normalized()*maxf(0.75,gap*0.39)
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
 while stamps.size()>2 and stamps[1]<elapsed-0.95:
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
  if not b.touching.has(foe) and time_alive-float(b.last_hit.get(foe,-10.0))>=CONTACT_GAP:
   b.last_hit[foe]=time_alive
   inflict(foe,strike_power)
   charge(foe,origin,guards)
  b.touching[foe]=true

func ribbon(b:Blade) -> void:
 var strip:=b.trail.mesh as ImmediateMesh
 strip.clear_surfaces()
 if b.state!=State.SEEK:
  b.history.clear()
  return
 b.history.push_front(b.position-b.basis.y*HALF_BLADE)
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
 advance_shards(dt,guards)
 time_alive+=dt
 navigate(dt,origin,guards,enabled)
 var active:=enabled and guide(dt,origin,guards)
 if not active and not route.is_empty():
  reset_wave()
 var span:=1.35+0.175*breath
 var launched:=0
 for i:int in blades.size():
  var b:=blades[i]
  var rib:=ribs[i]
  rib.rotation.z=lerpf(-span,span,i/11.0)
  var dock:=hinge.transform*(rib.basis*Vector3.UP*DOCK_RADIUS)
  var aligned:Basis=hinge.basis*rib.basis
  var age:=elapsed-b.lag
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
  rib.visible=b.state==State.DOCKED
  ribbon(b)
 animate_drive(dt,active,launched)

func eligible(enemy:Guard,origin:Vector3) -> bool:
 return enemy!=null and enemy.hp>0 and absf(origin.y-enemy.position.y)<0.6 and Vector2(origin.x-enemy.position.x,origin.z-enemy.position.z).length()<=165*UNIT


# The displayed relic owns its own pose. Never navigate or query targets here.
func present(dt:float,age:float) -> void:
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
  var lane:=2.0*i/11.0-1.0
  var delay:=0.39+0.54*absf(lane)+0.055*lane
  var rise:=smoothstep(delay,delay+0.48,age)
  var rest:=smoothstep(delay+0.49,delay+1.06,age)
  var arc:=rise-rest
  var spread:=1.04+0.34*rise+0.2*arc+0.075*breath
  var beat:=rise*sin(age*2.45-absf(lane)*1.6+lane*0.33)
  var pivot:=Basis(Vector3.BACK,lane*spread)
  var distance:=DOCK_RADIUS-0.043+0.055*rise+0.095*arc+0.012*beat
  blades[i].position=hinge.transform*(pivot*Vector3.UP*distance+Vector3.BACK*(0.045*arc+0.009*beat))
  blades[i].basis=hinge.basis*pivot*Basis(Vector3.UP,lane*0.32*arc+0.06*beat)

# A burst owns a finite hit budget. Only blade contacts charge it.
const CASCADE_CONTACTS:=10
const CLOSE_RADIUS:=80.0*UNIT
var cascade_known:=false
var contacts:=0
var lockout:=0.0
var near_casts:=0
var far_casts:=0
class Splinter extends MeshInstance3D:
 var velocity:Vector3
 var remaining:float
 var touched:Array[Guard]=[]
var shards:Array[Splinter]=[]
var burst_hits:Dictionary[Guard,int]={}
var focus_limit:=0
var budget:=0
var shard_power:=0
var crystal:PrismMesh
func clear_cascade() -> void:
 for shard:Splinter in shards:
  shard.queue_free()
 shards.clear()
 burst_hits.clear()
 contacts=0
 lockout=0.0

func charge(target:Guard,origin:Vector3,guards:Array[Guard]) -> void:
 if not cascade_known:
  return
 contacts=mini(contacts+1,CASCADE_CONTACTS)
 if contacts<CASCADE_CONTACTS or lockout>0 or not shards.is_empty():
  return
 var point:=target.position+UP*0.72
 var nearby:Array[Guard]=[]
 for foe:Guard in guards:
  if eligible(foe,origin):
   nearby.append(foe)
 if nearby.is_empty():
  return
 nearby.sort_custom(func(a:Guard,b:Guard)->bool: return a.position.distance_squared_to(target.position)<b.position.distance_squared_to(target.position))
 contacts=0
 lockout=1.15
 burst_hits.clear()
 var close:=origin.distance_to(target.position)<=CLOSE_RADIUS
 if close:
  near_casts+=1
 else:
  far_casts+=1
 var solo:=nearby.size()==1
 focus_limit=5 if solo else 2
 budget=5 if solo else 8
 shard_power=maxi(1,roundi(strike_power*0.5))
 if crystal==null:
  crystal=PrismMesh.new()
  crystal.size=Vector3(0.135,0.08,0.52)
  var light:=StandardMaterial3D.new()
  light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  light.albedo_color=Color("#71faff")
  crystal.material=light
 var axis:=target.position-origin
 axis.y=0
 axis=axis.normalized() if axis.length_squared()>0.0001 else direction
 for i:int in 5:
  var shard:=Splinter.new()
  shard.mesh=crystal
  add_child(shard)
  shards.append(shard)
  var aim:=nearby[i%mini(nearby.size(),5)].position+UP*0.72
  var ray:=axis.rotated(UP,(i-2)*0.53)
  shard.position=point-ray*0.62
  if not close:
   if solo and target==nearby[0]:
    shard.position=aim-axis.rotated(UP,(i-2)*0.62)*1.65
   ray=shard.position.direction_to(aim)
  shard.velocity=ray*14.0
  shard.remaining=0.23 if close else minf(1.0,(shard.position.distance_to(aim)+2.4)/14.0)
  shard.basis=Basis.looking_at(ray,UP)

func advance_shards(dt:float,guards:Array[Guard]) -> void:
 lockout=maxf(0,lockout-dt)
 for i:int in range(shards.size()-1,-1,-1):
  var shard:=shards[i]
  var from:=shard.position
  shard.position+=shard.velocity*minf(dt,shard.remaining)
  shard.remaining-=dt
  for foe:Guard in guards:
   if budget<=0:
    break
   if foe.hp<=0 or shard.touched.has(foe) or burst_hits.get(foe,0)>=focus_limit:
    continue
   var at:=foe.position+UP*0.72
   if Geometry3D.get_closest_point_to_segment(at,from,shard.position).distance_to(at)>(0.6 if foe.elite else 0.46):
    continue
   shard.touched.append(foe)
   burst_hits[foe]=int(burst_hits.get(foe,0))+1
   budget-=1
   inflict(foe,shard_power)
  if shard.remaining<=0:
   shard.queue_free()
   shards.remove_at(i)
