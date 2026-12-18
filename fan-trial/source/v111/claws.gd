extends "res://combat.gd"

var blood_pact:bool=false
var pact_casts:int=0
var pact_spent:float=0.0

func pact_multiplier() -> float:
	if not blood_pact:
		return 1.0
	var hp_limit:float=max_hp()
	var payment:float=minf(hp_limit*0.15,maxf(0.0,health-hp_limit*0.30))
	health-=payment
	pact_spent+=payment
	pact_casts+=1
	return 1.25

enum Hunt { IDLE, ALERT, LEAP, STRIKE, DANCE, HUNT, EXECUTE, RECOVER }
const TAGS: Array[StringName] = [&"Weapon.Claws",&"Attack.Melee",&"Attack.Rapid",&"Movement.Dash",&"Status.Bleed",&"Status.Poison",&"Resource.Fury",&"State.Rampage",&"Skill.Execution",&"Trigger.OnKill",&"Trigger.OnCriticalHit"]
const NAMES: Array[String] = ["Claw Edge","Tempo","Hide","Blade Dance","Serration","Blood Hunt","Lunge","Flow","Deep Cut","Force","Precision","Fleet Step","Power","Execution","Vitality","Dodge","Renewal","Second Wind","Crimson Cyclone","Evisceration"]
const LIMITS: Array[int] = [5,10,5,10,10,10,5,5,10,5,10,5,5,10,5,3,3,1,10,10]
const PARENTS: Array[int] = [-1,-1,-1,-1,-1,18,-1,-1,4,-1,1,-1,9,10,-1,-1,-1,15,3,8]
const DANCE_STEP: float = 0.095
const RAGE_DURATION: float = 4.0
const RAGE_EXTENSION: float = 1.5

class Cut:
	var start: Vector2
	var end: Vector2
	var life: float = 0.22
	var tint: Color
	func _init(a:Vector2,b:Vector2,c:Color) -> void:
		start=a
		end=b
		tint=c

var hunt: Hunt = Hunt.IDLE
var focus: Enemy
var victim: Enemy
var route: Array[Enemy] = []
var marks: Array[Cut] = []
var fury: float = 0.0
var rampage: float = 0.0
var extended: float = 0.0
var rampages: int = 0
var leap_buff: float = 0.0
var leap_wait: float = 0.0
var momentum: float = 0.0
var dance_wait: float = 0.0
var spin_wait: float = 0.0
var rip_wait: float = 0.0
var heal_lock: float = 0.0
var spin_left: float = 0.0
var spin_center: Vector2
var spin_ticks: int = 0
var swings: int = 0
var hand: int = 0
var slash_left: float = 0.0
var strike_at: Vector2
var double_hit: bool = false
var origin: Vector2
var goal: Vector2
var phase: float = 0.0
var duration: float = 0.0
var beat: int = 0
var landing: float = 0.0
var landing_at: Vector2
var hunt_origin: Vector2
var hunted: Enemy
var hunt_lock: float = 0.0
var hunt_window: float = 0.0
var dummy_damage: Dictionary[Enemy,float] = {}
var banner: String = ""
var banner_left: float = 0.0
var rage_flash: float = 0.0
var reap_depth: int = 0

func _init() -> void:
	weapon_damage = 36.0

func weapon_power() -> float:
	return weapon_damage

func innate_damage() -> float:
	return 0.0

func caps() -> Array[int]:
	return LIMITS

func needs() -> Array[int]:
	return PARENTS

func sweep_range() -> float:
	return 96.0 + bonus(4.0,6)

static func plan(single: bool) -> Array[int]:
	var result: Array[int] = []
	result.resize(20)
	for slot: int in ([1,10,3,4,8,19] if single else [1,10,3,18,5,4]):
		result[slot]=10
	return result

static func loadout(single: bool) -> Array[int]:
	if single:
		return [29,0,12]
	return [0,24,0]

func preset(single: bool) -> void:
	ranks=plan(single)
	paths.assign(loadout(single))

func reset(encounter: Encounter) -> void:
	style=Style.MELEE
	super.reset(encounter)
	pact_casts=0
	pact_spent=0.0
	hunt=Hunt.IDLE
	focus=null
	victim=null
	hunted=null
	route.clear()
	marks.clear()
	dummy_damage.clear()
	fury=0
	rampage=0
	rampages=0
	extended=0
	leap_buff=0
	leap_wait=0
	momentum=0
	dance_wait=0
	spin_wait=0
	rip_wait=0
	heal_lock=0
	spin_left=0
	spin_ticks=0
	swings=0
	hand=0
	slash_left=0
	phase=0
	duration=0
	beat=0
	landing=0
	hunt_window=0
	hunt_lock=0
	banner_left=0
	rage_flash=0
	banner=""
	reap_depth=0
	double_hit=false

func attack_speed_bonus() -> float:
	return minf(3.5,lab[1]/100.0+(0.2 if momentum>0 else 0.0)+bonus(0.05,1)+(0.70 if rampage>0 else 0.1*floorf(fury/25.0))+(0.24 if leap_buff>0 else 0.0))

func critical_chance() -> float:
	return super.critical_chance()

func critical_multiplier() -> float:
	return super.critical_multiplier()

func spin_radius() -> float:
	return 98.0+(24.0 if right(1,0) else 0.0)

func gain(amount: float) -> void:
	if rampage>0:
		return
	fury=minf(100.0,fury+amount)
	if fury>=100:
		rampage=RAGE_DURATION
		extended=0
		rampages+=1
		rage_flash=0.65
		fury=0

func hit(enemy: Enemy, coefficient: float, ailment: StringName = &"", from_skill: bool = false, source: int = 0, effect_name: String = "", extra_crit: float = 0.0, staff_bonus: float = 0.0) -> void:
	if enemy.health<=0:
		return
	var tree: int = ["Blade Dance","Crimson Cyclone","Evisceration"].find(effect_name)
	if tree>=0:
		coefficient *= 1.0+bonus(0.06,7)
		if right(tree,1):
			extra_crit+=0.15
		else:
			coefficient*=1.1
		if tree==2:
			coefficient*=1.0+0.32*critical_chance()
		if tree==0:
			if right(0,4) and rampage>0:
				coefficient*=1.25
		elif tree==1:
			if right(1,2):
				coefficient*=1.4 if spin_ticks>=8 else 1.0
			elif spin_ticks<=4:
				coefficient*=1.25
			if right(1,3)==(spin_center.distance_to(enemy.position)<=60):
				coefficient*=1.15
			if right(1,4) and enemy.venom>=3:
				coefficient*=1.18
		else:
			coefficient*=(1.22 if enemy.boss else 1.0) if right(2,2) else 1.12
			if right(2,3):
				coefficient*=1.0+0.04*reap_depth
			if right(2,4) and rampage>0:
				coefficient*=1.25
	if effect_name=="Bleed":
		var depth: int=mini(WOUND_CAP,int(wounds.get(enemy,0))+1) if enemy.boss else 0
		coefficient*=(1.5+depth*(0.3+bonus(0.04,8)))*(1.0+bonus(0.12,4))
	super.hit(enemy,coefficient,ailment,from_skill,source,effect_name,extra_crit,staff_bonus)
	if collecting:
		feedback(enemy.position,enemy.last_damage,StringName(effect_name))
	var direct: bool = effect_name not in ["Bleed","Poison","Open Wounds"]
	if direct and rampage>0 and enemy.last_crit and extended<RAGE_EXTENSION:
		var extra: float = minf(0.10,RAGE_EXTENSION-extended)
		extended+=extra
		rampage+=extra
	if not from_skill:
		gain(4 if enemy.last_crit else 2)
		if enemy.last_crit and ranks[19]>0:
			rip_wait=maxf(0,rip_wait-0.12)
	var killed: bool = enemy.health<=0
	if training and not enemy.boss:
		var amount: float = dummy_damage.get(enemy,0.0)
		amount+=enemy.last_damage
		killed=amount>=enemy.maximum
		dummy_damage[enemy]=fmod(amount,enemy.maximum)
	if killed and not enemy.boss:
		gain(15 if enemy.elite else 5)
		if ranks[5]>0 and (enemy.bleed_left>0 or effect_name=="Bleed"):
			hunt_origin=enemy.position
			hunted=enemy
			hunt_window=0.9
			health=minf(max_hp(),health+max_hp()*0.02)

func wound(foe: Enemy) -> void:
	if foe.health<=0:
		return
	if foe.bleed_left<=0:
		foe.bleed_wait=0.5
	foe.bleed_left=maxi(foe.bleed_left,4+ceili(ranks[8]*0.5))

func nearest(exclude: Enemy=null) -> Enemy:
	var best: Enemy
	var score: float=INF
	for foe: Enemy in enemies:
		if foe==exclude or not eligible(foe,sweep_range()):
			continue
		var d: float=hero.distance_to(foe.position)
		if foe.boss and ranks[19]>0:
			d-=150
		if d<score:
			best=foe
			score=d
	return best

func begin_move(state:Hunt,foe:Enemy,seconds:float,title:String) -> void:
	hunt=state
	victim=foe
	origin=hero
	goal=foe.position
	phase=0
	duration=seconds
	beat=0
	slash_left=0
	banner=title
	banner_left=seconds+0.26
	attack_timer=seconds+0.08

func sweep() -> void:
	if duration>0:
		return
	if not eligible(focus,sweep_range()):
		focus=nearest()
	if focus==null:
		hunt=Hunt.IDLE
		attack_timer=0.04
		return
	if hunt_window>0 and hunt_lock<=0:
		var next: Enemy=nearest(hunted)
		if hero.distance_to(hunt_origin)>2.0*sweep_range():
			next=null
		hunt_window=0
		if next!=null:
			focus=next
			begin_move(Hunt.HUNT,next,0.36,"BLOOD HUNT")
			hunt_lock=0.85
			origin=hunt_origin
			return
	if hunt==Hunt.IDLE and leap_wait<=0:
		begin_move(Hunt.LEAP,focus,0.30,"PREDATOR LEAP")
		leap_wait=1.8
		return
	if ranks[19]>0 and rip_wait<=0 and swings>=5 and focus.bleed_left>0:
		begin_move(Hunt.EXECUTE,focus,0.41,"EVISCERATION")
		rip_wait=4.0
		return
	if ranks[3]>0 and dance_wait<=0 and swings>=4:
		begin_move(Hunt.DANCE,focus,DANCE_STEP*8,"BLADE DANCE")
		route.clear()
		route.append(focus)
		if not right(0,0):
			for foe: Enemy in enemies:
				if foe!=focus and eligible(foe,sweep_range()) and route.size()<5:
					route.append(foe)
		dance_wait=3.4 if right(0,4) else 3.0
		return
	if ranks[18]>0 and spin_wait<=0 and spin_left<=0 and swings>=2:
		var low: Vector2=focus.position
		var high: Vector2=low
		for foe: Enemy in enemies:
			if in_effect(foe,focus.position,spin_radius()*1.5):
				low=low.min(foe.position)
				high=high.max(foe.position)
		spin_center=focus.position+((low+high)*0.5-focus.position).limit_length(spin_radius()*0.8)
		spin_ticks=0
		spin_left=2.5
		spin_wait=4.6
		banner="CRIMSON CYCLONE"
		banner_left=0.75
	hunt=Hunt.STRIKE
	swings+=1
	hand=1-hand
	double_hit=swings%4==0 or rampage>0
	strike_at=focus.position
	attack_timer=0.26/(1.0+attack_speed_bonus())
	slash_left=minf(0.16,attack_timer)
	for i: int in (2 if double_hit else 1):
		if focus.health<=0:
			break
		wound(focus)
		hit(focus,1.45,&"",false,0,"Savage Claws")
	if double_hit:
		cut_mark(strike_at,0.75,Color("#ffda81"))
		cut_mark(strike_at,-0.75,Color("#ffda81"))
		if rampage>0 and ranks[18]>0:
			for foe: Enemy in enemies:
				if foe!=focus and in_effect(foe,strike_at,78):
					hit(foe,1.1,&"",true,0,"Primal Rampage")

func cut_mark(at:Vector2,angle:float,tint:Color) -> void:
	var span: Vector2=Vector2.from_angle(angle)*55
	marks.append(Cut.new(at-span,at+span,tint))

func advance_move(delta:float) -> void:
	if duration<=0:
		return
	phase+=delta
	if hunt==Hunt.DANCE or hunt==Hunt.HUNT:
		var total: int=8 if hunt==Hunt.DANCE else 3
		while beat<total and phase+0.00001>=duration*(beat+1)/total:
			if victim.health>0:
				goal=victim.position
				wound(victim)
				if hunt==Hunt.DANCE:
					if origin.distance_to(goal)>8:
						marks.append(Cut.new(origin,goal,Color("#6df4ff")))
					if not right(0,3):
						victim.bleed_left=maxi(victim.bleed_left,6+ceili(ranks[8]*0.5))
					var finish: float=1.75 if beat==7 and right(0,3) else 1.0
					hit(victim,finish*(0.67+bonus(0.09,3))*(1.12 if right(0,0) else 1.0),&"",true,0,"Blade Dance")
					if right(0,2) and victim.last_crit:
						gain(3)
					for foe: Enemy in enemies:
						if foe!=victim and foe.health>0 and origin.distance_squared_to(goal)>1 and Geometry2D.get_closest_point_to_segment(foe.position,origin,goal).distance_to(foe.position)<16:
							hit(foe,0.55,&"",true,0,"Blade Dance")
				else:
					hit(victim,0.8+bonus(0.14,5),&"",true,1,"Blood Hunt")
				gain(0.5)
				cut_mark(goal,0.77 if beat%2==0 else -0.77,Color("#64ffe5") if hunt==Hunt.DANCE else Color("#ff4065"))
			beat+=1
			origin=goal
			if hunt==Hunt.DANCE:
				for offset: int in route.size():
					var candidate: Enemy=route[(beat+offset)%route.size()]
					if candidate.health>0:
						victim=candidate
						goal=candidate.position
						break
	elif phase>=duration*0.75 and beat==0:
		beat=1
		if victim.health>0:
			goal=victim.position
		landing_at=goal
		landing=0.33
		if hunt==Hunt.LEAP:
			leap_buff=1.5
			for foe: Enemy in enemies:
				if in_effect(foe,goal,70):
					wound(foe)
					hit(foe,1.6,&"",true,0,"Predator Leap")
		elif victim.health>0:
			var ticks: int=victim.bleed_left
			reap_depth=mini(5,int(wounds.get(victim,0)))
			hit(victim,(2.5+bonus(0.44,19)+0.88*reap_depth)*pact_multiplier(),&"",true,3,"Evisceration")
			if ticks>0:
				rip_wait=maxf(0,rip_wait-1.0)
				if not right(2,0):
					hit(victim,ticks*0.18*(1+bonus(0.12,4)),&"",true,3,"Open Wounds")
				else:
					hit(victim,2.4,&"",true,3,"Deep Rupture")
				if heal_lock<=0:
					health=minf(max_hp(),health+max_hp()*(0.025 if right(2,3) else 0.05))
					heal_lock=3
			gain(8 if right(2,4) else 16)
			cut_mark(goal,0.1,Color("#ff325e"))
			cut_mark(goal,PI*0.5,Color("#ff325e"))
	if phase+0.00001>=duration:
		if hunt==Hunt.DANCE and not right(0,2):
			momentum=2
		duration=0
		route.clear()
		hunt=Hunt.RECOVER

func step(delta: float,movement: Vector2) -> void:
	var speed: float=1.55 if rampage>0 else 1.0
	rampage=maxf(0,rampage-delta)
	rage_flash=maxf(0,rage_flash-delta)
	leap_wait-=delta
	leap_buff-=delta
	heal_lock-=delta
	spin_wait-=delta*speed
	rip_wait-=delta*speed
	momentum-=delta
	dance_wait-=delta*speed
	hunt_lock-=delta
	hunt_window-=delta
	landing=maxf(0,landing-delta)
	banner_left-=delta
	slash_left=maxf(0,slash_left-delta)
	for i: int in range(marks.size()-1,-1,-1):
		marks[i].life-=delta
		if marks[i].life<=0:
			marks.remove_at(i)
	advance_move(delta)
	if spin_left>0:
		spin_left=maxf(0,spin_left-delta)
		while spin_ticks<10 and 2.50001-spin_left>=(spin_ticks+1)*0.25:
			spin_ticks+=1
			var siphoned: bool=false
			for foe: Enemy in enemies:
				if in_effect(foe,spin_center,spin_radius()):
					wound(foe)
					if not siphoned and not right(1,4):
						gain(1)
						siphoned=true
					if not right(1,0):
						if foe.venom_ticks<=0:
							foe.venom_wait=0.5
						foe.venom_ticks=6
						foe.venom=mini(3,foe.venom+1)
					hit(foe,0.40+bonus(0.078,18),&"",true,2,"Crimson Cyclone")
	super.step(delta,movement)
