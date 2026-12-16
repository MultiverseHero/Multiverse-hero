extends RefCounted

const CombatMath = preload("res://combat_math.gd")
# Weapon damage includes its own flat base. Every damaging action is a coefficient of it.
const BASE_WEAPON_DAMAGE: float = 16.0
const SWEEP_COEFF: float = 1.0
const BLADE_COEFF: float = 6.5 / BASE_WEAPON_DAMAGE
const CASCADE_COEFF: float = 28.0 / BASE_WEAPON_DAMAGE
const STORM_COEFF: float = 13.0 / BASE_WEAPON_DAMAGE
const NOVA_COEFF: float = 36.0 / BASE_WEAPON_DAMAGE
const FANG_COEFF: float = 54.0 / BASE_WEAPON_DAMAGE
const SHATTER_COEFF: float = 72.0 / BASE_WEAPON_DAMAGE
const SHATTER_SPLASH_COEFF: float = 18.0 / BASE_WEAPON_DAMAGE
const RELAY_COEFF: float = 11.0 / BASE_WEAPON_DAMAGE
const SKYFALL_COEFF: float = 25.0 / BASE_WEAPON_DAMAGE
const GUARD_COEFF: float = 25.0 / BASE_WEAPON_DAMAGE

enum Style { MELEE, RANGED }
enum Encounter { PACK, BOSS, MIXED, TOUGH, ARMORED }
const MELEE_RANGE: float = 62.0
const RANGED_RANGE: float = 165.0
const PLAYER_DETECTION: float = 220.0
const CASCADE_RANGE: float = 245.0
const BLADE_COUNT: int = 12
const STORM_RADIUS: float = 56.0
const SHARDS: int = 5
const BASE_STORM_STRIKES: int = 18
const STORM_SCALING_START_BLADES: int = 6

const ELEMENTS: Array[StringName] = [&"", &"freeze", &"shock", &"burn"]
const COLORS: Array[Color] = [Color("#ede6ce"),Color("#81eaff"),Color("#ffd336"),Color("#ff6024")]
var blast_total: float = 0.0
var blast_count: int = 0
var death_sites: Array[Vector2] = []
var elite_burst: float = 0.0
var elite_other: float = 0.0
var death_count: int = 0

class Contribution:
	var total: float = 0.0
	var hits: int = 0
	var crits: int = 0
	var shock_bonus: float = 0.0
	var kills: int = 0
	var peak: float = 0.0

var ledger: Dictionary[String, Contribution] = {}
var elite_ledger: Dictionary[String, Contribution] = {}
var collecting: bool = true

func record_damage(book: Dictionary[String, Contribution], label: String, dealt: float, crit: bool, extra: float, killed: bool) -> void:
	if not book.has(label):
		book[label] = Contribution.new()
	var entry: Contribution = book[label]
	entry.total += dealt
	entry.hits += 1
	entry.crits += int(crit)
	entry.kills += int(killed)
	entry.shock_bonus += extra
	entry.peak = maxf(entry.peak,dealt)

func source_name(skill: bool, source: int) -> String:
	var melee: bool = style == Style.MELEE
	if not skill:
		return "Sweep" if melee else "Blade Swarm"
	match source:
		0: return "Blade Cascade" if melee else "Lightning Storm"
		1: return "Ice Nova" if melee else "Blade Relay"
		2: return "Frost Fang" if melee else "Skyfall"
		3: return "Frost Guard" if melee else "Static Guard"
	return "Burst"

class Enemy:
	var elite: bool = false
	var burn_ticks: int = 0
	var burn_wait: float = 0.0
	var burn_source: int = 0
	var reacted: bool = false
	var position: Vector2
	var health: float
	var maximum: float
	var boss: bool
	var armor: float = 0.0
	var reduction: float = 0.0
	var brittle: float = 0.0
	var frozen: float = 0.0
	var shocked: float = 0.0
	var exposed: float = 0.0
	var attack_wait: float = 0.0

	func _init(at: Vector2, health_points: float, is_boss: bool = false) -> void:
		position = at
		health = health_points
		maximum = health_points
		boss = is_boss

class Blade:
	var position: Vector2
	var target: Enemy
	var previous: Enemy
	var recovery: float = 0.0

class Storm:
	var position: Vector2
	var wait: float = 0.0
	var pulses: int = 4

class Effect:
	var amount: float = 0.0
	var show_caption: bool = true
	var kind: StringName = &""
	var from: Vector2
	var to: Vector2
	var color: Color
	var bolt_damage: float = -1.0
	var life: float = 0.32

	func _init(start: Vector2, end: Vector2, tint: Color) -> void:
		from = start
		to = end
		color = tint

var style: Style = Style.MELEE
var hero: Vector2 = Vector2(200, 395)
var health: float = 300.0
var enemies: Array[Enemy] = []
var blades: Array[Blade] = []
var storms: Array[Storm] = []
var actions: int = 0
var totals: Array[float] = [0.0,0.0,0.0,0.0,0.0]
var hits: Array[int] = [0,0,0,0,0]
var casts: Array[int] = [0,0,0,0,0]
var mark_time: float = 0.0
var mark: Vector2 = Vector2.ZERO
var effects: Array[Effect] = []
var attack_timer: float = 0.0
var count: int = 0
var cascades: int = 0
var storms_cast: int = 0
var basic_total: float = 0.0
var skill_total: float = 0.0
var basic_hits: int = 0
var skill_hits: int = 0
const CAPS: Array[int] = [5,5,5,5,3,5,5,3,1,5,5,5,5,3,5,3,3,1,1,1]
const NEED: Array[int] = [-1,-1,-1,-1,3,3,1,3,7,-1,-1,-1,9,10,-1,-1,-1,15,-1,-1]
var ranks: Array[int] = [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
enum FangStyle { BALANCED, PACK, FOCUS }
var fang_style: FangStyle = FangStyle.BALANCED

var weapon_damage: float = BASE_WEAPON_DAMAGE
var guard_time: float = 0.0
var guard_reacted: bool = false
var dodges: int = 0
var damage_taken: float = 0.0
var heal_wait: float = 0.0

func valid_build(plan: Array[int]) -> bool:
	if plan.size() != CAPS.size():
		return false
	var spent: int = 0
	for i in CAPS.size():
		if plan[i] < 0 or plan[i] > CAPS[i]:
			return false
		if plan[i] > 0 and NEED[i] >= 0 and plan[NEED[i]] < CAPS[NEED[i]]:
			return false
		spent += plan[i]
	return spent <= 60

func mastery_scale() -> float:
	return 1.0 + CombatMath.mastery_effect(raw_mastery)

func bonus(value: float, slot: int) -> float:
	return value * float(ranks[slot]) * mastery_scale()

func damage_bonus(from_skill: bool = false) -> float:
	return bonus(0.05, 12) + (0.0 if from_skill else bonus(0.08, 0))

func attack_speed_bonus() -> float:
	return bonus(0.06, 1)

func critical_chance() -> float:
	return clampf(0.07 + bonus(0.02, 10), 0.0, 1.0)

func critical_multiplier() -> float:
	return 1.5 + bonus(0.10, 13)

func penetration() -> float:
	return clampf(bonus(0.02, 9), 0.0, CombatMath.PEN_CAP)

func armor_rating() -> float:
	return bonus(40.0, 2) if style == Style.MELEE else 0.0

func damage_reduction() -> float:
	return clampf(bonus(0.04, 7), 0.0, CombatMath.REDUCTION_CAP) if guard_time > 0.0 else 0.0

func dodge_chance() -> float:
	return CombatMath.dodge(bonus(0.03, 15))

func regen_rate() -> float:
	return clampf(0.005 + bonus(1.0 / 300.0, 16), 0.0, CombatMath.REGEN_CAP)

func max_hp() -> float:
	return 300.0 * (1.0 + bonus(0.05, 14) + (bonus(1.0 / 30.0, 2) if style == Style.MELEE else 0.0))

func sweep_range() -> float:
	return MELEE_RANGE + 5.0 * ranks[6]

func storm_radius() -> float:
	return STORM_RADIUS + 6.0 * maxi(0, ranks[4] - 1)

func guard() -> void:
	if ranks[7] == 0 or ranks[3] < CAPS[3]:
		return
	guard_time = 2.0
	guard_reacted = false

func take_damage(amount: float, attacker_penetration: float = 0.0, can_dodge: bool = true) -> void:
	if health <= 0.0 or amount <= 0.0:
		return
	if can_dodge and dodge_chance() > 0.0 and random.randf() < dodge_chance():
		dodges += 1
		if ranks[17] > 0 and ranks[15] == CAPS[15] and heal_wait <= 0.0:
			health = minf(max_hp(), health + bonus(20.0, 17))
			heal_wait = 5.0
		return
	var incoming: float = CombatMath.mitigate(amount, armor_rating(), attacker_penetration, damage_reduction())
	damage_taken += minf(health, incoming)
	health = maxf(0.0, health - incoming)
	if health > 0.0 and incoming > 0.0 and guard_time > 0.0 and not guard_reacted and ranks[8] > 0 and ranks[7] == CAPS[7]:
		guard_reacted = true
		casts[3] += 1
		for foe in enemies:
			if eligible(foe, 85.0 if style == Style.MELEE else RANGED_RANGE):
				effects.append(Effect.new(hero, foe.position, Color("#a1e8ff")))
				hit(foe, GUARD_COEFF, &"freeze" if style == Style.MELEE else &"shock", true, 3)
				if style == Style.RANGED:
					break

var anchored: bool = false
var danger: Array[Vector2] = []
var warning_time: float = 0.0
var hazard_wait: float = 1.5
var waves: int = 0
var avoided: int = 0
const DANGER_RADIUS: float = 35.0

func arena_step(delta: float) -> void:
	if warning_time > 0.0:
		warning_time = maxf(0.0,warning_time-delta)
		if warning_time > 0.0:
			return
		var caught: bool = false
		for point in danger:
			special_fx(&"impact",point,point)
			if hero.distance_to(point) <= DANGER_RADIUS:
				caught = true
		if caught:
			take_damage(68.0)
		else:
			avoided += 1
		danger.clear()
		hazard_wait = 1.6
		return
	hazard_wait -= delta
	if hazard_wait <= 0.0:
		waves += 1
		warning_time = 1.25
		danger.append(hero)
		for i in 4:
			danger.append(enemies[0].position + Vector2.from_angle(i * PI * 0.5 + waves * 0.6) * (115.0 if waves % 2 == 1 else 82.0))

var elapsed: float = 0.0
var raw_mastery: float = 0.0
var active_blades: int = 6
var split: bool = false
var random: RandomNumberGenerator = RandomNumberGenerator.new()

func reset(encounter: Encounter) -> void:
	hero = Vector2(200, 395)
	anchored = encounter == Encounter.ARMORED
	danger.clear()
	warning_time = 0.0
	hazard_wait = 1.5
	waves = 0
	avoided = 0
	health = max_hp()
	guard_time = 0.0
	guard_reacted = false
	dodges = 0
	damage_taken = 0.0
	heal_wait = 0.0
	blast_total = 0.0
	blast_count = 0
	death_sites.clear()
	elite_burst = 0.0
	elite_other = 0.0
	death_count = 0
	ledger.clear()
	elite_ledger.clear()
	basic_total = 0.0
	skill_total = 0.0
	basic_hits = 0
	skill_hits = 0
	elapsed = 0.0
	actions = 0
	totals.fill(0.0)
	hits.fill(0)
	casts.fill(0)
	mark_time = 0.0
	count = 0
	cascades = 0
	storms_cast = 0
	attack_timer = 0.0
	random.seed = 6801
	enemies.clear()
	blades.clear()
	storms.clear()
	effects.clear()
	for index in BLADE_COUNT:
		var blade: Blade = Blade.new()
		blade.position = dock(index)
		blades.append(blade)
	if anchored or encounter == Encounter.BOSS  :
		var boss: Enemy = Enemy.new(Vector2(200, 305), 1800.0, true)
		boss.armor = 200.0
		if anchored:
			boss.position = Vector2(200,350)
			boss.armor = 1000.0
		enemies.append(boss)
	if not anchored and encounter != Encounter.BOSS:
		if encounter == Encounter.MIXED:
			var champion: Enemy = Enemy.new(Vector2(200,310),1450.0)
			champion.elite = true
			champion.armor = 240.0
			enemies.append(champion)
		var population: int = 5 if encounter == Encounter.TOUGH else 16
		for index in population:
			var spawn: Vector2 = Vector2(200,310) + Vector2.from_angle(TAU * float(index % 8)/8.0 + (0.35 if index >= 8 else 0.0)) * (42.0 if index < 8 else 81.0)
			var normal: Enemy = Enemy.new(spawn, 1600.0 if encounter == Encounter.TOUGH else (165.0 if encounter == Encounter.MIXED else 235.0))
			normal.armor = 80.0
			enemies.append(normal)

static func mastery_effect(raw: float) -> float:
	return CombatMath.mastery_effect(raw)

func primary_coefficient(base: float) -> float:
	return base * (1.0 + 0.1 * float(maxi(0, ranks[3] - 1)) * mastery_scale())

func raw_damage(coefficient: float, from_skill: bool = false) -> float:
	return CombatMath.pre_mitigation(weapon_damage, coefficient, damage_bonus(from_skill))

func expected_hit(coefficient: float, from_skill: bool = false, armor: float = 0.0) -> float:
	return CombatMath.mitigate(raw_damage(coefficient, from_skill) * CombatMath.expected_critical(critical_chance(), critical_multiplier()), armor, penetration(), 0.0)

func dock(index: int) -> Vector2:
	var angle: float = lerpf(-2.7, -0.44, float(index) / (BLADE_COUNT - 1))
	return hero + Vector2(28, -7) + Vector2.from_angle(angle) * 22.0

func eligible(enemy: Enemy, radius: float = RANGED_RANGE) -> bool:
	return is_instance_valid(enemy) and enemy.health > 0.0 and hero.distance_to(enemy.position) <= radius

func finished() -> bool:
	if health <= 0.0:
		return true
	for enemy in enemies:
		if enemy.health > 0.0:
			return false
	return true

func step(delta: float, movement: Vector2) -> void:
	elapsed += delta
	guard_time = maxf(0.0, guard_time - delta)
	heal_wait -= delta
	if health > 0.0:
		health = minf(max_hp(), health + max_hp() * regen_rate() * delta)
	hero += movement.limit_length() * (145.0 + bonus(6.0, 11)) * delta
	hero = hero.clamp(Vector2(-102, 31), Vector2(502, 721))
	if anchored:
		arena_step(delta)
	for enemy in enemies:
		enemy.brittle = maxf(0.0,enemy.brittle-delta)
		enemy.frozen = maxf(0.0, enemy.frozen - delta)
		enemy.shocked = maxf(0.0, enemy.shocked - delta)
		if enemy.frozen <= 0.0 or enemy.shocked <= 0.0:
			enemy.reacted = false
		if enemy.burn_ticks > 0 and enemy.health > 0.0:
			enemy.burn_wait -= delta
			while enemy.burn_wait <= 0.0 and enemy.burn_ticks > 0 and enemy.health > 0.0:
				enemy.burn_ticks -= 1
				enemy.burn_wait += 0.5
				var old_hp: float = enemy.health
				hit(enemy,0.22,&"",true,enemy.burn_source,source_name(true,enemy.burn_source)+" Burn")
				feedback(enemy.position,old_hp-enemy.health,&"burn_tick")
		enemy.exposed = maxf(0.0, enemy.exposed - delta)
		if anchored or enemy.health <= 0.0 or enemy.frozen > 0.0:
			continue
		enemy.attack_wait -= delta
		if hero.distance_to(enemy.position) > (33.0 if enemy.boss else 24.0):
			enemy.position = enemy.position.move_toward(hero, delta * (42.0 if enemy.boss else 31.0))
		elif enemy.attack_wait <= 0.0:
			enemy.attack_wait = 0.95
			take_damage(13.0 if enemy.boss else (9.0 if enemy.elite else 3.0))
	if health <= 0.0:
		return
	separate_enemies(delta)
	if mark_time > 0.0:
		mark_time = maxf(0.0,mark_time-delta)
		if mark_time == 0.0:
			special_fx(&"impact",mark,mark)
			for foe in enemies:
				if foe.health > 0.0 and foe.position.distance_to(mark) <= 48.0:
					var ignite: bool = foe.shocked > 0.0
					if ignite:
						effects[effects.size()-1].color = COLORS[3]
					hit(foe,SKYFALL_COEFF,&"burn" if ignite else &"shock",true,2)
	for index in range(effects.size() - 1, -1, -1):
		effects[index].life -= delta
		if effects[index].life <= 0.0:
			effects.remove_at(index)
	if style == Style.MELEE:
		for index in BLADE_COUNT:
			blades[index].position = dock(index)
		attack_timer -= delta
		if attack_timer <= 0.0:
			sweep()
	else:
		update_storms(delta)
		for index in BLADE_COUNT:
			update_blade(index, delta)

	resolve_combos()
	resolve_deaths()

func feedback(at: Vector2, amount: float, kind: StringName) -> void:
	var flash: Effect = Effect.new(at,at,Color.WHITE)
	flash.amount = amount
	flash.kind = kind
	flash.life = 0.80
	effects.append(flash)

func resolve_deaths() -> void:
	if death_sites.is_empty():
		return
	for site in death_sites:
		feedback(site,0.0,&"rupture")
		death_count += 1
		blast_count += 1
	for victim in enemies:
		if victim.health <= 0.0:
			continue
		var overlaps: int = 0
		for site in death_sites:
			if victim.position.distance_to(site) <= 75.0:
				overlaps += 1
		if overlaps > 0:
			var before: float = victim.health
			hit(victim,1.25*mini(overlaps,4),&"",true,4,"Kill Burst")
			blast_total += before-victim.health
			feedback(victim.position,before-victim.health,&"burst_number")
	death_sites.clear()

func resolve_combos() -> void:
	var struck: Array[Enemy] = []
	for host in enemies:
		if host.health <= 0.0 or host.reacted or host.frozen <= 0.0 or host.shocked <= 0.0:
			continue
		host.reacted = true
		blast_count += 1
		feedback(host.position,0.0,&"rupture")
		for victim in enemies:
			if victim.health > 0.0 and victim not in struck and host.position.distance_to(victim.position) <= 75.0:
				struck.append(victim)
	for victim in struck:
		var before: float = victim.health
		hit(victim,1.5,&"",true,4,"Freeze + Shock")
		blast_total += before-victim.health
		feedback(victim.position,before-victim.health,&"burst_number")

func separate_enemies(delta: float) -> void:
	for index in enemies.size():
		var enemy: Enemy = enemies[index]
		if enemy.health <= 0.0 or enemy.frozen > 0.0 or enemy.boss or enemy.elite:
			continue
		for neighbor in enemies:
			if neighbor == enemy or neighbor.health <= 0.0:
				continue
			var offset: Vector2 = enemy.position - neighbor.position
			var distance: float = offset.length()
			var clearance: float = 32.0 if neighbor.boss else 23.0
			if distance < clearance:
				var direction: Vector2 = offset / distance if distance > 0.001 else Vector2.from_angle(float(index))
				enemy.position += direction * minf((clearance - distance) * 0.5, 60.0 * delta)


func hit(enemy: Enemy, coefficient: float, ailment: StringName = &"", from_skill: bool = false, source: int = 0, effect_name: String = "") -> void:
	if enemy.health <= 0.0:
		return
	var critical: bool = random.randf() < critical_chance()
	var damage: float = raw_damage(coefficient, from_skill) * (critical_multiplier() if critical else 1.0) * (1.2 if enemy.shocked > 0.0 else 1.0)
	damage = CombatMath.mitigate(damage, enemy.armor, penetration(), enemy.reduction)
	var overkill: float = maxf(0.0, damage - enemy.health) / enemy.maximum
	var dealt: float = minf(enemy.health, damage)
	if dealt > 0.0:
		if collecting:
			var label: String = source_name(from_skill,source) if effect_name.is_empty() else effect_name
			var extra: float = maxf(0.0,dealt-minf(enemy.health,damage/1.2)) if enemy.shocked > 0.0 else 0.0
			record_damage(ledger,label,dealt,critical,extra,dealt>=enemy.health)
			if enemy.elite:
				record_damage(elite_ledger,label,dealt,critical,extra,dealt>=enemy.health)
		if from_skill:
			skill_total += dealt
			totals[source] += dealt
			hits[source] += 1
			skill_hits += 1
		else:
			basic_total += dealt
			basic_hits += 1
	if enemy.elite and from_skill:
		if source == 4:
			elite_burst += dealt
		else:
			elite_other += dealt
	enemy.health = maxf(0.0, enemy.health - damage)
	if enemy.health <= 0.0 and not enemy.elite and not enemy.boss and source != 4:
		if from_skill or enemy.frozen > 0.0 or enemy.shocked > 0.0 or enemy.brittle > 0.0 or enemy.burn_ticks > 0:
			death_sites.append(enemy.position)
	if ailment == &"burn" and enemy.health > 0.0:
		if enemy.burn_ticks == 0:
			enemy.burn_wait = 0.5
		enemy.burn_ticks = 4
		enemy.burn_source = source
		return
	if ailment != &"" and enemy.health > 0.0:
		var chance: float = (0.62 if ailment == &"freeze" else 0.65) + (0.25 if critical else 0.0)
		chance += minf(overkill * 0.5, 0.75)
		if ailment == &"shock" and enemy.exposed > 0.0:
			chance += 0.15 + bonus(0.03, 5)
		if random.randf() < minf(chance, 1.0):
			if ailment == &"freeze":
				enemy.frozen = maxf(enemy.frozen,(0.35 if enemy.boss else 1.5) * (1.0 + 0.1 * ranks[5]))
			else:
				enemy.shocked = 1.6

func sweep() -> void:
	var targets: Array[Enemy] = []
	for enemy in enemies:
		if eligible(enemy, sweep_range()):
			targets.append(enemy)
	if targets.is_empty():
		return
	targets.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return hero.distance_squared_to(a.position) < hero.distance_squared_to(b.position))
	var primary: Enemy = targets[0]
	attack_timer = 0.72 / (1.0 + attack_speed_bonus())
	effects.append(Effect.new(hero, hero, Color("#efbe78")))
	for target in targets:
		hit(target, SWEEP_COEFF)
	if ranks[3] > 0:
		count += 1
		if count == 4:
			count = 0
			cascade(primary)
	advance_skills(primary.position)

func cascade(primary: Enemy) -> void:
	if ranks[3] == 0:
		return
	var fan_out: bool = split and ranks[4] > 0 and ranks[3] == CAPS[3]
	var targets: Array[Enemy] = []
	for enemy in enemies:
		if eligible(enemy, PLAYER_DETECTION):
			targets.append(enemy)
	if targets.is_empty():
		return
	targets.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return hero.distance_squared_to(a.position) < hero.distance_squared_to(b.position))
	cascades += 1
	casts[0] += 1
	guard()
	var power: float = primary_coefficient(CASCADE_COEFF) * (1.25 / float(SHARDS) if fan_out else 1.0)
	var rolls: Array[Enemy] = []
	var size: int = mini(SHARDS, targets.size())
	var total: int = SHARDS if fan_out else 1
	for index in total:
		var aim: Enemy = targets[index % size]
		if not fan_out and primary in targets:
			aim = primary
		var direction: Vector2 = hero.direction_to(aim.position)
		if direction.is_zero_approx():
			direction = Vector2.UP
		if fan_out:
			direction = direction.rotated((float(index) - 2.0) * 0.028)
		var endpoint: Vector2 = hero + direction * CASCADE_RANGE
		effects.append(Effect.new(hero, endpoint, COLORS[0]))
		for enemy in enemies:
			if not eligible(enemy, CASCADE_RANGE):
				continue
			var relative: Vector2 = enemy.position - hero
			if relative.dot(direction) < 0.0:
				continue
			if absf(relative.cross(direction)) <= (24.0 if enemy.boss else 15.0) + 3.0 * maxi(0, ranks[4] - 1):
				hit(enemy, power, &"", true, 0)
				if enemy not in rolls:
					rolls.append(enemy)

func seek(blade: Blade) -> Enemy:
	var best: Enemy = null
	var best_score: float = INF
	for enemy in enemies:
		if not eligible(enemy):
			continue
		var peers: int = 0
		for other in blades:
			if other != blade and other.target == enemy:
				peers += 1
		var score: float = blade.position.distance_to(enemy.position) + peers * 400.0
		if enemy == blade.previous:
			score += 8000.0
		if score < best_score:
			best = enemy
			best_score = score
	return best

func update_blade(index: int, delta: float) -> void:
	var blade: Blade = blades[index]
	if index >= active_blades:
		blade.position = dock(index)
		return
	if not eligible(blade.target):
		blade.target = seek(blade)
	if blade.recovery > 0.0:
		blade.recovery -= delta
		if eligible(blade.previous):
			var away: Vector2 = Vector2.from_angle(float(index) * TAU / BLADE_COUNT)
			var orbit: Vector2 = blade.previous.position + away * 27.0
			blade.position = blade.position.move_toward(orbit, 250.0 * delta)
		return
	if blade.target == null:
		blade.position = blade.position.move_toward(dock(index), 255.0 * delta)
		return
	blade.position = blade.position.move_toward(blade.target.position, (255.0 + bonus(25.0, 2)) * delta)
	if blade.position.distance_to(blade.target.position) > 4.0:
		return
	var target: Enemy = blade.target
	blade.previous = target
	blade.target = null
	blade.recovery = 0.73 / (1.0 + attack_speed_bonus())
	effects.append(Effect.new(blade.position, target.position, Color("#f3cd83")))
	hit(target, BLADE_COEFF)
	record_blade_strike(target.position)
	advance_skills(target.position)

func storm_strikes_required() -> int:
	return BASE_STORM_STRIKES + 2 * maxi(0, active_blades - STORM_SCALING_START_BLADES)

func record_blade_strike(at: Vector2) -> void:
	if ranks[3] == 0:
		return
	count += 1
	var required: int = storm_strikes_required()
	if count >= required:
		count -= required
		storms_cast += 1
		casts[0] += 1
		guard()
		var storm: Storm = Storm.new()
		storm.position = at
		storms.append(storm)

func update_storms(delta: float) -> void:
	if ranks[3] == 0:
		storms.clear()
		return
	for index in range(storms.size() - 1, -1, -1):
		var storm: Storm = storms[index]
		storm.wait -= delta
		while storm.wait <= 0.000001 and storm.pulses > 0:
			storm.wait += 0.75
			storm.pulses -= 1
			for enemy in enemies:
				if enemy.health > 0.0 and enemy.position.distance_to(storm.position) <= storm_radius():
					enemy.exposed = 1.0
					var before: float = enemy.health
					hit(enemy, primary_coefficient(STORM_COEFF) * (1.5 if enemy.boss else 1.0), &"shock", true)
					var bolt: Effect = Effect.new(enemy.position - Vector2(0, 60), enemy.position, Color("#90deff"))
					bolt.bolt_damage = before - enemy.health
					effects.append(bolt)
		if storm.pulses == 0 and storm.wait <= 0.000001:
			storms.remove_at(index)

func special_fx(kind: StringName, start: Vector2, end: Vector2) -> void:
	var fx := Effect.new(start,end,Color.WHITE)
	fx.kind = kind
	fx.life = 0.48
	effects.append(fx)

func interval(slot: int) -> int:
	if style == Style.MELEE:
		return 5 if slot == 1 else 7
	return (10 if slot == 1 else 21) + maxi(0,active_blades - 6)

func advance_skills(at: Vector2) -> void:
	if ranks[18] == 0 and ranks[19] == 0:
		return
	actions += 1
	var melee: bool = style == Style.MELEE
	var pool: Array[Enemy] = []
	if actions % interval(1) != 0 and actions % interval(2) != 0:
		return
	for foe in enemies:
		if eligible(foe,PLAYER_DETECTION if melee else RANGED_RANGE):
			pool.append(foe)
	if pool.is_empty() and not melee:
		return
	if ranks[18] > 0 and actions % interval(1) == 0:
		if melee:
			casts[1] += 1
			special_fx(&"nova",at,at)
			for foe in enemies:
				if foe.health > 0.0 and at.distance_to(foe.position) <= 105.0:
					hit(foe,NOVA_COEFF,&"freeze",true,1)
					foe.brittle = 2.0
					foe.frozen = maxf(foe.frozen,0.35 if foe.boss else 0.75)
		else:
			var cursor: Vector2 = at
			var available: Array[Enemy] = pool.duplicate()
			for jump in 4:
				var next: Enemy = null
				var limit: float = INF if jump == 0 else 92.0
				for foe in available:
					var distance: float = foe.position.distance_to(cursor)
					if distance <= limit:
						next = foe
						limit = distance
				if next == null:
					break
				if jump == 0:
					casts[1] += 1
				special_fx(&"arc",hero if jump == 0 else cursor,next.position)
				effects[effects.size()-1].color = COLORS[0]
				hit(next,RELAY_COEFF,&"",true,1)
				cursor = next.position
				available.erase(next)
	if ranks[19] == 0 or actions % interval(2) != 0:
		return
	var living: Array[Enemy] = []
	for foe in pool:
		if foe.health > 0.0:
			living.append(foe)
	if living.is_empty():
		return
	living.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		var cold_a: bool = melee and (a.frozen > 0.0 or a.brittle > 0.0)
		var cold_b: bool = melee and (b.frozen > 0.0 or b.brittle > 0.0)
		if cold_a != cold_b:
			return cold_a
		return a.health > b.health)
	casts[2] += 1
	if not melee:
		mark = living[0].position
		mark_time = 0.45
		return
	var bursts: Array[Vector2] = []
	var wide: bool = fang_style == FangStyle.PACK
	var focused: bool = fang_style == FangStyle.FOCUS
	var bites: int = mini(5 if wide else (1 if focused else 3), living.size())
	var factor: float = 0.8 if wide and bites > 3 else (1.3 if focused else 1.0)
	for index in bites:
		var focus: Enemy = living[index]
		var charged: bool = focus.frozen > 0.0
		var frozen: bool = focus.frozen > 0.0 or focus.brittle > 0.0
		focus.brittle = 0.0
		special_fx(&"shatter" if frozen else &"fang",hero,focus.position)
		effects[effects.size()-1].show_caption = index == 0
		hit(focus,(SHATTER_COEFF if frozen else FANG_COEFF)*factor,&"freeze",true,2)
		if charged:
			special_fx(&"arc",hero,focus.position)
			if focus.health > 0.0:
				focus.shocked = maxf(focus.shocked,1.6)
		if frozen:
			bursts.append(focus.position)
	for index in range(bites,living.size()):
		var neighbor: Enemy = living[index]
		for center in bursts:
			if neighbor.position.distance_to(center) <= 65.0:
				var previous_hp: float = neighbor.health
				hit(neighbor,SHATTER_SPLASH_COEFF,&"",true,2,"Fang Shatter")
				feedback(neighbor.position,previous_hp-neighbor.health,&"ice_number")
				break
