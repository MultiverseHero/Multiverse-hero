extends "res://combat.gd"

enum Hunt { IDLE, ALERT, STRIKE, RECOVER }
const TAGS: Array[StringName] = [&"Weapon.Claws", &"Attack.Melee", &"Combo.Critical", &"Status.Bleed", &"Status.Poison"]
const REACH_C: float = 96.0
const NAMES: Array[String] = ["Tempo","Precision","Execution","Venom","Plague","Outbreak","Serration","Deep Cut","Rend"]
const NOTES: Array[String] = ["+5% attack speed", "+2% critical chance", "+10% critical damage", "+18% poison damage", "Spread every finisher · +7 radius", "Poisoned kills burst · +18% power", "+12% bleed damage", "+1 bleed tick per two ranks, rounded up", "Finisher vs bleeding foes · +26% power"]
var points: Array[int] = [10,10,0,10,10,10,10,0,0]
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
	points.assign([10,10,10,0,0,0,10,10,10] if single else [10,10,0,10,10,10,10,0,0])

func reset(encounter: Encounter) -> void:
	style = Style.MELEE
	super.reset(encounter)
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
	return 0.05 * points[0]

func critical_chance() -> float:
	return 0.07 + 0.02 * points[1]

func critical_multiplier() -> float:
	return 1.5 + 0.1 * points[2]

func hit(enemy: Enemy, coefficient: float, ailment: StringName = &"", from_skill: bool = false, source: int = 0, effect_name: String = "", extra_crit: float = 0.0, staff_bonus: float = 0.0) -> void:
	if enemy.health <= 0.0:
		return
	if effect_name == "Poison":
		coefficient *= 1.0 + 0.18 * points[3]
	elif effect_name == "Bleed":
		coefficient *= 1.0 + 0.12 * points[6]
	super.hit(enemy, coefficient, ailment, from_skill, source, effect_name, extra_crit, staff_bonus)
	var total: float = summary.get(effect_name, 0.0)
	summary[effect_name] = total + enemy.last_damage
	feedback(enemy.position, enemy.last_damage, StringName(effect_name))
	if enemy.health <= 0 and enemy.venom_ticks > 0 and points[5] > 0:
		outbreak.append(enemy.position)

func infect(foe: Enemy) -> void:
	if foe.venom_ticks <= 0:
		foe.venom_wait = 0.5
	foe.venom_ticks = 6
	foe.venom = mini(3, foe.venom + 1)

func spread(center: Vector2, burst: bool) -> void:
	trail.append(center)
	trail_time.append(0.32)
	for foe: Enemy in enemies:
		if in_effect(foe, center, 50.0 + 7.0 * points[4]):
			infect(foe)
			hit(foe, 0.55 + 0.18 * points[5] if burst else 0.86, &"", true, 2, "Outbreak" if burst else "Plague")

func sweep() -> void:
	if not eligible(focus, REACH_C):
		focus = null
		var nearest: float = INF
		for foe: Enemy in enemies:
			if eligible(foe, REACH_C):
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
	slash_left = 0.22
	attack_timer = 0.48 / (1.0 + attack_speed_bonus())
	var bleeding: bool = focus.bleed_left > 0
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
		if points[4] > 0:
			spread(strike_at, false)
		if focus.health > 0:
			hit(focus, 1.4 + (0.26 * points[8] if bleeding else 0.0), &"", true, 3, "Rend")

func step(delta: float, movement: Vector2) -> void:
	slash_left = maxf(0.0, slash_left - delta)
	if hunt == Hunt.STRIKE and slash_left <= 0:
		hunt = Hunt.RECOVER
	for i: int in range(trail.size()-1,-1,-1):
		trail_time[i] -= delta
		if trail_time[i] <= 0:
			trail.remove_at(i)
			trail_time.remove_at(i)
	super.step(delta, movement)
	while not outbreak.is_empty():
		var site: Vector2 = outbreak.pop_back()
		spread(site, true)
