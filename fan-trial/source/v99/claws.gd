extends "res://combat.gd"

enum Hunt { IDLE, ALERT, STRIKE, RECOVER, FRENZY }
const TAGS: Array[StringName] = [&"Weapon.Claws", &"Skill.Crosscut", &"Skill.Frenzy", &"Attack.Melee", &"Combo.Critical", &"Status.Bleed", &"Status.Poison"]
const REACH_C: float = 96.0
const NAMES: Array[String] = ["Claw Edge","Tempo","Hide","Venom","Serration","Outbreak","Lunge","Flow","Deep Cut","Pierce","Precision","Fleet Step","Power","Execution","Vitality","Dodge","Renewal","Second Wind","Plague","Rend"]
const LIMITS: Array[int] = [5,10,5,10,10,10,5,5,10,5,10,5,5,10,5,3,3,1,10,10]
const PARENTS: Array[int] = [-1,-1,-1,-1,-1,18,-1,-1,4,-1,1,-1,9,10,-1,-1,-1,15,3,8]
const SLOTS: Array[int] = [1,10,13,3,18,5,4,8,19]
var points: Array[int] = [0,0,0,0,0,0,0,0,0]
func caps() -> Array[int]:
	return LIMITS
func needs() -> Array[int]:
	return PARENTS
func sweep_range() -> float:
	return REACH_C + bonus(4.0,6)
static func plan(single: bool) -> Array[int]:
	var result: Array[int] = []
	result.resize(20)
	for slot: int in ([1,10,13,4,8,19] if single else [1,10,3,18,5,4]):
		result[slot] = 10
	return result
func alt(tree: int, row: int) -> bool:
	return ranks[[3,18,19][tree]]>0 and right(tree,row)
func plague_radius() -> float:
	return 50.0 + bonus(7.0,18) + (20.0 if alt(1,0) else 0.0)
const BEATS: Array[float] = [0.12,0.23,0.34,0.45,0.56,0.74]
var fury_time: float = -1.0
var beat: int = 0
var route: Array[Enemy] = []
var impact: Vector2
var previous: Vector2
var marks: Array[Vector2] = []
var angles: Array[float] = []
var lives: Array[float] = []
var hunt: Hunt = Hunt.IDLE
var chain: int = 0
var swings: int = 0
var finishers: int = 0
var hand: int = 0
var slash_left: float = 0.0
var strike_at: Vector2
var focus: Enemy
var outbreak: Array[Vector2] = []
var trail: Array[Vector2] = []
var trail_time: Array[float] = []
var summary: Dictionary[String,float] = {}

func preset(single: bool) -> void:
	ranks = plan(single)
	paths.assign([0,0,0])

func reset(encounter: Encounter) -> void:
	for i: int in SLOTS.size():
		points[i] = ranks[SLOTS[i]]
	style = Style.MELEE
	super.reset(encounter)
	fury_time = -1.0
	beat = 0
	route.clear()
	marks.clear()
	angles.clear()
	lives.clear()
	chain = 0
	swings = 0
	finishers = 0
	hand = 0
	focus = null
	hunt = Hunt.IDLE
	slash_left = 0.0
	outbreak.clear()
	trail.clear()
	trail_time.clear()
	summary.clear()

func attack_speed_bonus() -> float:
	return bonus(0.05,1)

func critical_chance() -> float:
	return 0.07 + bonus(0.02,10)

func critical_multiplier() -> float:
	return 1.5 + bonus(0.1,13)

func hit(enemy: Enemy, coefficient: float, ailment: StringName = &"", from_skill: bool = false, source: int = 0, effect_name: String = "", extra_crit: float = 0.0, staff_bonus: float = 0.0) -> void:
	if enemy.health <= 0.0:
		return
	if effect_name == "Poison":
		coefficient *= (1.0 + bonus(0.18,3)) * (0.85 if alt(0,0) else 1.0)
	elif effect_name == "Bleed":
		coefficient *= 1.0 + bonus(0.12,4)
	if effect_name in ["Poison","Plague","Rend"]:
		var tree: int = ["Poison","Plague","Rend"].find(effect_name)
		if alt(tree,1):
			extra_crit += 0.15
			coefficient *= 0.93
		if alt(tree,2):
			coefficient *= 1.22 if enemy.boss else 0.88
		if alt(tree,3):
			coefficient *= 1.16 if enemy.bleed_left>0 else 0.9
		if alt(tree,4):
			coefficient *= 1.18 if enemy.venom>=3 else 0.95
		if tree == 1 and alt(1,0):
			coefficient *= 0.9
		if tree == 2 and alt(2,0):
			coefficient *= 1.25 if enemy.venom>0 else 0.85
	if effect_name in ["Plague","Rend"]:
		coefficient *= 1.0 + bonus(0.06,7)
	super.hit(enemy, coefficient, ailment, from_skill, source, effect_name, extra_crit, staff_bonus)
	var total: float = summary.get(effect_name, 0.0)
	summary[effect_name] = total + enemy.last_damage
	feedback(enemy.position, enemy.last_damage, StringName(effect_name))
	if enemy.health <= 0 and enemy.venom_ticks > 0 and points[5] > 0:
		outbreak.append(enemy.position)

func infect(foe: Enemy) -> void:
	if foe.venom_ticks <= 0:
		foe.venom_wait = 0.5
	foe.venom_ticks = 8 if alt(0,0) else 6
	foe.venom = mini(3, foe.venom + 1)

func spread(center: Vector2, burst: bool) -> void:
	trail.append(center)
	trail_time.append(0.32)
	for foe: Enemy in enemies:
		if in_effect(foe, center, plague_radius()):
			infect(foe)
			hit(foe, 0.55 + bonus(0.18,5) if burst else 0.86, &"", true, 2, "Outbreak" if burst else "Plague")

func sweep() -> void:
	if not eligible(focus, sweep_range()):
		focus = null
		var nearest: float = INF
		for foe: Enemy in enemies:
			if eligible(foe, sweep_range()):
				var score: float = hero.distance_to(foe.position)
				if foe.boss and points[8] > 0:
					score -= REACH_C
				if score < nearest:
					focus = foe
					nearest = score
		hunt = Hunt.ALERT if focus != null else Hunt.IDLE
		attack_timer = 0.055
		return
	hunt = Hunt.STRIKE
	hand = 1 - hand
	swings += 1
	strike_at = focus.position
	slash_left = 0.16
	attack_timer = 0.26 / (1.0 + attack_speed_bonus())
	hit(focus, 0.88, &"", false, 0, "Claws")
	chain += 2 if focus.last_crit else 1
	if focus.health > 0:
		if hand == 1 or focus.last_crit:
			if focus.bleed_left <= 0:
				focus.bleed_wait = 0.5
			focus.bleed_left = maxi(focus.bleed_left, 4 + ceili(points[7] * 0.5))
		if hand == 0 or focus.last_crit:
			infect(focus)
	if chain >= 6:
		chain -= 6
		finishers += 1
		hunt = Hunt.FRENZY
		fury_time = 0.0
		attack_timer = 0.87
		beat = 0
		previous = hero
		impact = strike_at
		route.clear()
		route.append(focus)
		if points[4] > 0:
			for foe: Enemy in enemies:
				if foe != focus and eligible(foe,sweep_range()) and route.size()<5:
					route.append(foe)

func slash_mark(at: Vector2, angle: float) -> void:
	marks.append(at)
	angles.append(angle)
	lives.append(0.21)

func resolve_beat() -> void:
	var target: Enemy = route[beat % route.size()]
	if target.health<=0:
		for candidate: Enemy in route:
			if candidate.health>0:
				target = candidate
				break
	previous = impact
	impact = target.position
	var angle: float = 0.78 if beat%2==0 else -0.78
	slash_mark(impact,angle)
	if beat==0 or beat==5:
		slash_mark(impact,-angle)
	if beat==0:
		for foe: Enemy in enemies:
			if in_effect(foe,impact,57.0):
				hit(foe,1.35,&"",true,2,"Crosscut")
	elif beat<5:
		for foe: Enemy in enemies:
			if foe.health>0 and (foe==target or (points[4]>0 and Geometry2D.get_closest_point_to_segment(foe.position,previous,impact).distance_to(foe.position)<=28)):
				hit(foe,0.80,&"",true,2,"Frenzy")
	elif beat==5:
		if target.health>0:
			hit(target,1.4+(bonus(0.26,19) if target.bleed_left>0 else 0.0),&"",true,3,"Rend")
		if points[4]>0:
			spread(impact,false)
	beat += 1

func advance_fury(delta: float) -> void:
	for i: int in range(lives.size()-1,-1,-1):
		lives[i] -= delta
		if lives[i]<=0:
			lives.remove_at(i)
			angles.remove_at(i)
			marks.remove_at(i)
	if fury_time<0:
		return
	fury_time += delta
	while beat<BEATS.size() and fury_time>=BEATS[beat]:
		resolve_beat()
	if fury_time>=0.86:
		fury_time = -1
		hunt = Hunt.RECOVER
		route.clear()

func step(delta: float, movement: Vector2) -> void:
	slash_left = maxf(0.0, slash_left - delta)
	if hunt == Hunt.STRIKE and slash_left <= 0:
		hunt = Hunt.RECOVER
	for i: int in range(trail.size()-1,-1,-1):
		trail_time[i] -= delta
		if trail_time[i] <= 0:
			trail.remove_at(i)
			trail_time.remove_at(i)
	advance_fury(delta)
	super.step(delta, movement)
	while not outbreak.is_empty():
		var site: Vector2 = outbreak.pop_back()
		spread(site, true)
