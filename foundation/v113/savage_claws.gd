extends "res://mesh_factory.gd"
# V112 Savage Claws: 3D adaptation of the leap, hand combo and Dance.
const Guard:=preload("res://sentinel.gd")
const Area:=preload("res://area_effect.gd")
const AttackRange:=preload("res://attack_range.gd")
const ATTACK_REACH:=2.72
var attack_range_bonus:=0.0
func attack_radius() -> float:
 return AttackRange.radius(ATTACK_REACH,attack_range_bonus)
const LEAP_RADIUS:=1.36
var area_bonus:=0.0
var leap_ring:=Node3D.new()
var leap_ring_age:=0.0
func leap_radius() -> float:
 return Area.radius(LEAP_RADIUS,area_bonus)
enum Hunt { IDLE, LEAP, STRIKE, DANCE, RECOVER }
const TAGS:=[&"Weapon.Claws",&"Attack.Melee",&"Attack.Rapid",&"Movement.Dash",&"Status.Bleed"]
const DANCE_STEP:=0.095
signal defeated(at:Vector3)
signal struck(enemy:Guard)
var hunt:=Hunt.IDLE
var hands:Array[Node3D]=[]
var swings:=0
var hand:=0
var wait:=0.0
var leap_wait:=0.0
var dance_wait:=0.0
var dance_known:=false
var cuts:=0
var power:=8
var level:=1
var xp:=0
var kills:=0
var focus:Guard
var wounds:Dictionary[Guard,int]={}
var bleed_time:=0.0
var attack_pose:=0.0
var aim:=Vector3.FORWARD
var trail:Array[Node3D]=[]

func _ready() -> void:
 for i:int in 2:
  var glove:=Node3D.new()
  add_child(glove)
  hands.append(glove)
  shape("box","#4b233e",Vector3.ZERO,Vector3(0.54,0.23,0.60),Vector3.ZERO,glove)
  shape("box",GOLD,UP*0.12,Vector3(0.56,0.10,0.18),Vector3.ZERO,glove)
  for j:int in [-1,0,1]:
   shape("cone","#ffed86",Vector3(j*0.18,0,-0.70),Vector3(0.15,1.16,0.14),Vector3(-PI/2,0,j*0.11),glove)
  var slash:=Node3D.new()
  add_child(slash)
  trail.append(slash)
  for j:int in [-1,0,1]:
   shape("box","#ff6744",UP*j*0.14,Vector3(1.25,0.045,0.08),Vector3(0,0,0.64 if i==0 else -0.64),slash)
 add_child(leap_ring)
 shape("ring","#ff6744",Vector3.ZERO,Vector3(2,0.08,2),Vector3.ZERO,leap_ring)
 reset()

func cost() -> int:
 return roundi(60*pow(1.16,level-1))

func reset() -> void:
 visible=false
 hunt=Hunt.IDLE
 wait=0
 cuts=0
 focus=null
 wounds.clear()
 attack_pose=0
 leap_ring_age=0.0
 leap_ring.hide()
 for node:Node3D in trail:
  node.visible=false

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
func hit(enemy:Guard,amount:int,cut:bool=true) -> void:
 if enemy.hp<=0:
  return
 if cut:
  struck.emit(enemy)
  wounds[enemy]=4
  attack_pose=0.16
  trail[hand].position=enemy.position+UP*0.68
  trail[hand].visible=true
 enemy.take_hit(resolve_hit(amount,amount==power),"Bleed" if not cut else ("Basic" if amount==power else ("Leap" if hunt==Hunt.LEAP else "Dance")),armor_pen)
 if enemy.hp==0:
  kills+=1
  wounds.erase(enemy)
  defeated.emit(enemy.position)

func tick(dt:float,origin:Vector3,guards:Array[Guard],enabled:bool) -> void:
 visible=true
 wait-=dt*tempo
 leap_wait-=dt
 dance_wait-=dt
 attack_pose=maxf(0,attack_pose-dt)
 leap_ring_age=maxf(0.0,leap_ring_age-dt)
 if leap_ring_age<=0.0:leap_ring.hide()
 bleed_time-=dt
 if bleed_time<=0:
  bleed_time=0.5
  for enemy:Guard in wounds.keys():
   hit(enemy,maxi(1,roundi(power*0.45)),false)
   if wounds.has(enemy):
    wounds[enemy]-=1
    if wounds[enemy]<=0 or enemy.hp<=0:
     wounds.erase(enemy)
 var nearest:=attack_radius()
 var target:Guard=null
 for foe:Guard in guards:
  var d:=origin.distance_to(foe.position)
  if enabled and foe.hp>0 and absf(origin.y-foe.position.y)<0.6 and (d<nearest or (target==null and AttackRange.contains(foe.position-origin,nearest))):
   target=foe
   nearest=d
 if target==null:
  hunt=Hunt.IDLE
  cuts=0
  focus=null
 else:
  focus=target
  var heading:=focus.position-origin
  heading.y=0
  if heading.length()>0.01:
   aim=heading.normalized()
  if hunt==Hunt.IDLE and leap_wait<=0:
   hunt=Hunt.LEAP
   leap_wait=1.8
   wait=0.30
  elif wait<=0:
   hand=1-hand
   if hunt==Hunt.LEAP:
    var radius:=leap_radius()
    leap_ring.position=target.position+UP*0.04
    leap_ring.scale=Vector3(radius,1.0,radius)
    leap_ring_age=0.16
    leap_ring.show()
    for foe:Guard in guards:
     if Area.contains(foe.position-target.position,radius):
      hit(foe,roundi(power*1.6))
    hunt=Hunt.RECOVER
    wait=0.12
   elif cuts>0 or (dance_known and swings>=4 and dance_wait<=0):
    if cuts==0:
     cuts=8
     dance_wait=3.0
    hunt=Hunt.DANCE
    var group:Array[Guard]=[]
    for foe:Guard in guards:
     if foe.hp>0 and AttackRange.contains(foe.position-origin,attack_radius()) and absf(origin.y-foe.position.y)<0.6:
      group.append(foe)
    focus=group[(8-cuts)%group.size()]
    hit(focus,power)
    cuts-=1
    wait=DANCE_STEP
   else:
    hunt=Hunt.STRIKE
    swings+=1
    for n:int in (2 if swings%4==0 else 1):
     hit(focus,roundi(power*1.45))
    wait=0.26
 for i:int in 2:
  var side:=1 if i==0 else -1
  var extension:=0.49
  var lift:=0.0
  if hunt==Hunt.LEAP:
   var phase:=clampf(1.0-wait/0.30,0,1)
   extension=lerpf(extension,maxf(0.5,nearest-0.42),phase)
   lift=sin(phase*PI)*0.7
  elif target!=null and i==hand:
   extension+=maxf(0,nearest-0.80)*sin(attack_pose/0.16*PI)
  hands[i].position=origin+UP*(0.76+lift)+aim*extension+aim.cross(UP)*side*0.59
  hands[i].rotation=Vector3(0,atan2(-aim.x,-aim.z),side*0.33)
  if attack_pose<=0:
   trail[i].visible=false
  trail[i].scale=Vector3.ONE*maxf(0.01,attack_pose/0.16)
