extends RefCounted
const CombatMath = preload("res://combat_math.gd")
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
enum Encounter { PACK, BOSS, MIXED, TOUGH, ARMORED, TRAINING }
const MELEE_RANGE: float = 62.0
const RANGED_RANGE: float = 165.0
const PLAYER_DETECTION: float = 220.0
const CASCADE_RANGE: float = 245.0
const BLADE_COUNT: int = 12
const STORM_RADIUS: float = 56.0
const SHARDS: int = 5
const BASE_STORM_STRIKES: int = 18
const STORM_SCALING_START_BLADES: int = 6
const ELEMENTS: Array[StringName] = ["", "freeze", "shock", "burn"]
const COLORS: Array[Color] = [Color("#ede6ce"), Color("#81eaff"), Color("#ffd336"), Color("#ff6024")]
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
var ledger: Dictionary[String, Contribution] = { }
var elite_ledger: Dictionary[String, Contribution] = { }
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
 entry.peak = maxf(entry.peak, dealt)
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
 var assigned: int = 0
 var seal: float = 0.0
 var stun: float = 0.0
 var last_crit: bool = false
 var venom: int = 0
 var venom_ticks: int = 0
 var venom_wait: float = 0.0
 var bleed_left: int = 0
 var bleed_wait: float = 0.0
 var slow: float = 0.0
 var pursuit: bool = false
 var serial: int = 0
 var relay_serial: int = 0
 var elite: bool = false
 var burn_ticks: int = 0
 var burn_wait: float = 0.0
 var burn_source: int = 0
 var reacted: bool = false
 var heat: int = 0
 var heat_until: float = 0.0
 var scorched_until: float = 0.0
 var position: Vector2
 var health: float
 var last_damage: float = 0.0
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
 var origin: Vector2
 var lead: Enemy
 var repeats: Dictionary[Enemy, int] = { }
 var stored: Dictionary[Enemy, float] = { }
 var position: Vector2
 var wait: float = 0.0
 var pulses: int = 4
class Effect:
 var amount: float = 0.0
 var show_caption: bool = true
 var kind: StringName = ""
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
var totals: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var hits: Array[int] = [0, 0, 0, 0, 0]
var casts: Array[int] = [0, 0, 0, 0, 0]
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
const CAPS: Array[int] = [5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 4, 2, 3, 5, 2, 4, 1, 1, 1]
const NEED: Array[int] = [-1, -1, -1, -1, 3, -1, -1, -1, 7, -1, -1, -1, 9, 10, -1, 14, -1, 15, 4, 5]
var ranks: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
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
 if extra_rank < 0 or extra_rank > 2 or (style == Style.MELEE and extra_rank > 0):
  return false
 var spent: int = extra_rank
 for i in CAPS.size():
  if plan[i] < 0 or plan[i] > caps()[i]:
   return false
  if plan[i] > 0 and needs()[i] >= 0 and plan[needs()[i]] < caps()[needs()[i]]:
   return false
  spent += plan[i]
 return spent <= 60
func mastery_scale() -> float:
 return 1.0 + CombatMath.mastery_effect(raw_mastery+gear_mastery)
func bonus(value: float, slot: int) -> float:
 return value * float(ranks[slot]) * mastery_scale()
var lab: Array[float] = [0,0,0,0,0,0,0,0]
var leech_times: Array[float] = []
func enemy_factor(armor: float) -> float:
 var effective: float = clampf(armor,0,60)-penetration()
 return 90.0/(90.0+effective) if effective>=0 else 1.0-effective/90.0
func leech_hit(name_key: String) -> void:
 if lab[7]<=0 or name_key.ends_with(" Burn") or name_key in LEGION_NAMES or name_key in ["Phantom Sniper","Spectral Launcher","Ghost Round","Aftershock","Starburst","Bleed","Poison","Burn","Reflect","Imp Burst","Bone Burst","Swarm Strike","Royal Decree","Soul Inheritance"]:
  return
 while not leech_times.is_empty() and elapsed-leech_times[0]>=0.14999999:
  leech_times.pop_front()
 if leech_times.size()<4:
  leech_times.append(elapsed)
  health=minf(max_hp(),health+lab[7])
func walk_bonus() -> float:
 return minf(2.5,lab[5]/100.0+(0.0 if pistols else bonus(6.0,11)/145.0))
func weapon_power() -> float:
 var haste: float = attack_speed_bonus()
 if pistols:
  return weapon_damage * (0.465 + 0.043 * haste)
 if staff:
  return weapon_damage * (0.61 + (0.32 if staff_pool.size()==1 else 0.0))
 if scythe:
  return weapon_damage * ((0.535 + 0.044 * haste) if duelist else (0.88 + 0.085 * haste))
 if style == Style.MELEE:
  return weapon_damage * 0.84
 return weapon_damage * 1.20

func innate_damage() -> float:
 if pistols or staff or scythe:
  return 0.0
 return 1.40 if style == Style.MELEE else 0.48

func damage_bonus(from_skill: bool = false) -> float:
 return innate_damage() + lab[0]/100.0 + bonus(0.01,9) + bonus(0.125, 12) + (0.0 if from_skill else bonus(0.08, 0))
func attack_speed_bonus() -> float:
 return minf(3.5,lab[1]/100.0+bonus(0.06,1))
func critical_chance() -> float:
 return clampf(lab[2]/100.0 + 0.07 + bonus(0.02, 10), 0.0, 1.0)
func critical_multiplier() -> float:
 return lab[3]/100.0 + 1.5 + bonus(0.1, 13)
func penetration() -> float:
 return clampf(lab[4],0.0,60.0)
var gear_dodge:float=0.0
var gear_mastery:float=0.0
var gear_armor: float = 0.0
var gear_health: float = 0.0
func armor_rating() -> float:
 return gear_armor + (bonus(40.0, 2) if style == Style.MELEE or staff else 0.0)
func damage_reduction() -> float:
 return clampf(bonus(0.04, 7), 0.0, CombatMath.REDUCTION_CAP) if guard_time > 0.0 else 0.0
func dodge_chance() -> float:
 return CombatMath.dodge(bonus(0.045, 15)+gear_dodge)
func regen_rate() -> float:
 return 0.005 + bonus(1.0 / 300.0,16) + lab[6]/max_hp()
func max_hp() -> float:
 return 300.0 * (1.0 + gear_health/100.0 + bonus(0.05, 14) + (bonus(1.0 / 30.0, 2) if style == Style.MELEE or staff else 0.0))
func sweep_range() -> float:
 return MELEE_RANGE + 5.0 * ranks[6]
func storm_radius() -> float:
 return STORM_RADIUS + 4.0 * ranks[4]
func guard() -> void:
 if scythe or ranks[7] == 0:
  return
 guard_time = 2.0
 guard_reacted = false
func take_damage(amount: float, attacker_penetration: float = 0.0, can_dodge: bool = true) -> void:
 if health <= 0.0 or amount <= 0.0:
  return
 if can_dodge and dodge_chance() > 0.0 and random.randf() < dodge_chance():
  dodges += 1
  if not pistols and ranks[17] > 0 and ranks[15] == caps()[15] and heal_wait <= 0.0:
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
    if style == Style.RANGED:
     special_fx("arc", arc_origin(foe.position), foe.position)
    else:
     effects.append(Effect.new(hero, foe.position, Color("#a1e8ff")))
    hit(foe, GUARD_COEFF, "freeze" if style == Style.MELEE else "shock", true, 3)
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
  warning_time = maxf(0.0, warning_time - delta)
  if warning_time > 0.0:
   return
  var caught: bool = false
  for point in danger:
   special_fx("impact", point, point)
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
var paths: Array[int] = [-1, -1, -1]
var marked: Enemy
var pending_hits: Array[Delayed] = []
class Delayed:
 var target: Enemy
 var at: Vector2
 var wait: float
 var power: float
 var title: String
 var source: int
 var radius: float
 var serial: int
func right(tree: int, row: int) -> bool:
 return paths[tree] >= 0 and (paths[tree] &(1 << row)) != 0
var random: RandomNumberGenerator = RandomNumberGenerator.new()
var measured_time: float = 0.0
var training: bool = false
var pistols: bool = false
const PAIR_CAPS: Array[int] = [5, 5, 5, 5, 2, 5, 4, 3, 2, 5, 5, 4, 2, 3, 5, 2, 4, 1, 5, 5]
const PAIR_NEED: Array[int] = [-1, -1, -1, -1, 2, -1, -1, -1, 0, -1, -1, -1, 9, 10, -1, 14, -1, 8, -1, -1]
const REAPER_CAPS: Array[int] = [5, 5, 5, 5, 5, 5, 4, 2, 4, 5, 5, 4, 2, 3, 5, 2, 4, 1, 5, 5]
const REAPER_NEED: Array[int] = [-1, -1, -1, -1, -1, -1, -1, 5, -1, -1, -1, -1, 9, 10, -1, 14, -1, 15, -1, -1]
static func reaper_build(boss: bool) -> Array[int]:
 if boss:
  return [5, 5, 0, 5, 5, 5, 4, 2, 4, 5, 5, 0, 2, 3, 5, 0, 0, 0, 0, 5]
 return [5, 5, 0, 5, 5, 5, 4, 2, 4, 5, 5, 0, 2, 3, 5, 0, 0, 0, 5, 0]
const STAFF_RANGE: float = 178.0
const STAFF_CAPS: Array[int] = [5, 5, 5, 5, 2, 4, 3, 1, 5, 5, 5, 4, 2, 3, 5, 2, 4, 1, 5, 5]
const STAFF_NEED: Array[int] = [-1, -1, -1, -1, 3, -1, 18, 6, -1, -1, -1, -1, 9, 10, -1, 14, -1, 15, -1, -1]
enum StaffState { ORBIT, AIM, RECOVER }
var staff: bool = false
var staff_state: StaffState = StaffState.ORBIT
var staff_pos: Vector2
var staff_angle: float = -1.2
var staff_target: Enemy
var staff_flash: float = 0.0
var staff_last: int = -1
static func staff_build(boss: bool) -> Array[int]:
 if boss:
  return [5, 5, 3, 5, 0, 4, 0, 0, 5, 5, 5, 0, 2, 3, 5, 2, 0, 1, 5, 5]
 return [5, 5, 1, 5, 2, 0, 3, 1, 5, 5, 5, 0, 2, 3, 5, 2, 0, 1, 5, 5]
static func staff_paths(boss: bool) -> Array[int]:
 if boss:
  return [29, 31, 29, 31]
 return [2, 0, 2, 0]
func staff_element() -> int:
 if actions % 4 == 0 and ranks[3] > 0:
  return 0
 if actions % 4 == 2 and ranks[18] > 0:
  return 1
 return -1
func frost_radius() -> float:
 return (58.0 if right(0, 0) else 70.0) + 15 * ranks[4]
func arc_limit() -> int:
 return mini(8, 1 + ceili(5.0*ranks[6]/3.0) + (0 if right(1, 0) else 2))
func staff_power(tree: int, victim: Enemy, primary: bool) -> float:
 var slot: int = [3, 18, 19][tree]
 var value: float = bonus(0.12, slot)
 value += 0.3 if right(tree, 0) and primary else 0.0
 value += 0.18 if right(tree, 1) else 0.0
 if right(tree, 2):
  value += 0.25 if victim.shocked > 0 or victim.frozen > 0 else 0.0
 else:
  value += 0.14
 value +=(0.4 if primary else 0.0) if right(tree, 3) else(0.0 if primary else 0.35)
 value +=(0.38 if staff_pool.size() == 1 else 0.0) if right(tree, 4) else(0.3 if staff_pool.size() >= 3 else 0.0)
 if staff_pool.size() == 1:
  value += bonus(0.12, 5)
 return value
var staff_pool: Array[Enemy] = []
func staff_impact(victim: Enemy, tree: int, primary: bool) -> void:
 var factor: float = [4.2, 4.8, 4.0][tree]
 if not primary:
  factor *= 0.65
 var label: String = ["Hoarfrost", "Chain Spark", "Stormbreak"][tree]
 hit(victim, factor, "", true, tree, label, 0.18 if tree == 2 and not right(2, 1) else 0.0, staff_power(tree, victim, primary))
 if victim.health <= 0.0:
  return
 if tree == 0:
  victim.frozen = 1.65 if right(0, 1) else 2.0
  victim.reacted = false
 elif tree == 1:
  victim.shocked = 1.65 if right(1, 1) else 2.0
  victim.reacted = false
func staff_discharge(primary: Enemy) -> void:
 if ranks[19] <= 0:
  return
 var radius: float = 64.0 if right(2, 0) else 80.0
 var victims: Array[Enemy] = []
 var rings: int = 0
 for host in enemies:
  if host.health <= 0 or host.frozen <= 0 or host.shocked <= 0 or host.reacted:
   continue
  host.reacted = true
  if collecting and rings < 3:
   rings += 1
   special_fx("staff_burst", host.position, host.position)
  for other in enemies:
   if other.health > 0 and other not in victims and host.position.distance_squared_to(other.position) <= radius * radius:
    victims.append(other)
 if victims.is_empty():
  return
 casts[2] += 1
 blast_count += 1
 var total: float = 0.0
 for foe in victims:
  staff_impact(foe, 2, foe == primary)
  total += foe.last_damage
 blast_total += total
 if collecting:
  feedback(primary.position, total, "burst_number")
class Meteor:
 var order: int
 var center: Vector2
 var radius: float
 var duration: float
 var remaining: float
 var power: float
var meteors: Array[Meteor] = []
func fire_choice(row: int) -> bool:
 return paths.size() > 3 and right(3, row)
const SHOWER_COUNT: int = 6
const BASE_VOLLEY: int = 32
class EmberField:
 var center: Vector2
 var radius: float
 var power: float
 var life: float = 4.0
var fields: Array[EmberField] = []
var field_wait: float = 0.5
var wildfire_sites: Array[Vector2] = []
var shards_cast: int = 0
func meteor_count() -> int:
 if paths.size() < 4 or paths[3] < 0 or (paths[3] & BASE_VOLLEY) != 0:
  return 3
 return 1 if fire_choice(3) else SHOWER_COUNT
const SHOWER_OFFSETS: Array[Vector2] = [
 Vector2(-0.44, -0.16), Vector2(0.35, 0.33), Vector2(-0.09, 0.1),
 Vector2(0.23, -0.45), Vector2(-0.25, 0.42), Vector2(0.49, -0.05)
]
func mark_meteor(foe: Enemy, order: int, scatter: bool = false) -> void:
 var rock:= Meteor.new()
 rock.order = order
 rock.center = foe.position
 var count: int = meteor_count()
 rock.radius = (62.0 if count == 1 else 46.0 if count == 3 else 36.0) * (1.0 if fire_choice(0) else 1.3)
 if scatter:
  rock.center += SHOWER_OFFSETS[order].rotated(float(casts[3] - 1) * 2.39996323) * rock.radius
 rock.duration = (0.9 if fire_choice(1) else 0.55) + order * 0.16
 rock.remaining = rock.duration
 rock.power = 22.0 if count == 1 else 6.0 if count == 3 else 2.8
 meteors.append(rock)
func call_meteor() -> void:
 if ranks[8] <= 0 or staff_target == null:
  return
 casts[3] += 1
 var count: int = meteor_count()
 var centers: Array[Enemy] = [staff_target]
 if count > 1:
  for foe in enemies:
   if foe != staff_target and in_effect(foe, staff_target.position, 84.0):
    centers.append(foe)
    if centers.size() == count:
     break
 for order in count:
  mark_meteor(centers[order % centers.size()], order, count == SHOWER_COUNT and centers.size() == 1)
func meteor_bonus(foe: Enemy) -> float:
 var boost: float = bonus(0.12, 8)
 if fire_choice(0):
  boost += 0.25
 if fire_choice(1):
  boost += 0.22
 if fire_choice(2) and (foe.frozen > 0 or foe.shocked > 0):
  boost += 0.32
 if fire_choice(4) and foe.heat_until > elapsed:
  boost += 0.1 * foe.heat
 return boost
func tick_fields(delta: float) -> void:
 if fields.is_empty():
  return
 field_wait -= delta
 while field_wait <= 1e-06:
  for foe in enemies:
   var strongest: float = 0.0
   for field in fields:
    if field.life + 1e-05 >= delta + field_wait and in_effect(foe, field.center, field.radius):
     strongest = maxf(strongest, field.power)
   if strongest > 0:
    foe.scorched_until = elapsed + 0.51
    hit(foe, strongest, "", true, 3, "Molten Ground", 0.0, meteor_bonus(foe))
  field_wait += 0.5
 for i in range(fields.size() - 1, -1, -1):
  fields[i].life -= delta
  if fields[i].life <= 1e-05:
   fields.remove_at(i)
func resolve_wildfire() -> void:
 for site in wildfire_sites:
  if collecting:
   special_fx("meteor", site + Vector2.RIGHT * 65, site)
  for foe in enemies:
   if in_effect(foe, site, 65.0):
    hit(foe, 1.5, "", true, 3, "Wildfire", 0.0, meteor_bonus(foe))
 wildfire_sites.clear()
func impact_meteor(rock: Meteor) -> void:
 if collecting:
  special_fx("meteor", rock.center + Vector2.RIGHT * rock.radius, rock.center)
 if not fire_choice(2):
  var field:= EmberField.new()
  field.center = rock.center
  field.radius = rock.radius
  field.power = rock.power * 0.05
  if fields.is_empty():
   field_wait = 0.5
  fields.append(field)
 for foe in enemies:
  if in_effect(foe, rock.center, rock.radius):
   foe.scorched_until = elapsed + 1.5
   hit(foe, rock.power, "", true, 3, "Meteor", 0.0, meteor_bonus(foe))
   if fire_choice(4):
    foe.heat = mini(4, foe.heat + 1) if foe.heat_until > elapsed else 1
    foe.heat_until = elapsed + 5.0
 if not fire_choice(1):
  for j in 3:
   shards_cast += 1
   var end: Vector2 = rock.center + Vector2.from_angle(j * TAU / 3 + rock.order * 0.76) * (rock.radius + 14.0)
   if collecting:
    special_fx("meteor_shard", rock.center, end)
   for foe in enemies:
    if in_effect(foe, end, 28.0):
     foe.scorched_until = elapsed + 1.5
     hit(foe, rock.power * 0.32, "", true, 3, "Meteor Fragments", 0.0, meteor_bonus(foe))
func fall_meteors(delta: float) -> void:
 if ranks[8] == 0:
  meteors.clear()
  fields.clear()
  wildfire_sites.clear()
  return
 tick_fields(delta)
 for i in range(meteors.size() - 1, -1, -1):
  var rock: Meteor = meteors[i]
  rock.remaining -= delta
  if rock.remaining <= 0:
   meteors.remove_at(i)
   impact_meteor(rock)
 resolve_wildfire()
func tick_staff(delta: float) -> void:
 fall_meteors(delta)
 staff_flash = maxf(0.0, staff_flash - delta)
 attack_timer = maxf(0.0, attack_timer - delta)
 var rest: Vector2 = hero + Vector2(27, -16 + sin(elapsed * 3) * 4)
 staff_pos = staff_pos.move_toward(rest, 360 * delta)
 if not eligible(staff_target, STAFF_RANGE):
  staff_target = null
 if attack_timer <= 0.0:
  staff_pool.clear()
  for foe in enemies:
   if eligible(foe, STAFF_RANGE):
    staff_pool.append(foe)
  if staff_pool.is_empty():
   staff_state = StaffState.ORBIT
   staff_angle = lerp_angle(staff_angle, -1.2, delta * 7)
   attack_timer = 0.06
   return
  if staff_target == null or staff_element() == 0:
   var high: float = - INF
   for foe in staff_pool:
    var score: float = - hero.distance_to(foe.position)
    if right(0, 0) and ranks[3] > 0:
     score +=(10000.0 if foe.boss else 0.0) + minf(foe.health, 9000.0)
    elif ranks[3] > 0:
     for neighbor in enemies:
      if in_effect(neighbor, foe.position, frost_radius()):
       score += 200.0
    if score > high:
     high = score
     staff_target = foe
  staff_state = StaffState.AIM
 if staff_target == null:
  staff_state = StaffState.ORBIT
  return
 staff_angle = lerp_angle(staff_angle, staff_pos.angle_to_point(staff_target.position), minf(1.0, delta * 24))
 if attack_timer > 0.0:
  return
 staff_angle = staff_pos.angle_to_point(staff_target.position)
 var origin: Vector2 = staff_pos + Vector2.from_angle(staff_angle) * 22
 staff_last = staff_element()
 staff_flash = 0.18
 staff_state = StaffState.RECOVER
 attack_timer = 0.6 / (1.0 + attack_speed_bonus())
 actions += 1
 if ranks[8] > 0 and actions % 8 == 0:
  call_meteor()
 if staff_last == -1:
  var extra: float = bonus(0.60, 7) if staff_target.shocked > 0 or staff_target.frozen > 0 else 0.0
  hit(staff_target, 3.0, "", false, 0, "Rune Bolt", 0.0, extra)
  if collecting:
   special_fx("rune", origin, staff_target.position)
  return
 casts[staff_last] += 1
 if staff_last == 0:
  if collecting:
   special_fx("staff_frost", origin, staff_target.position)
  for foe in enemies:
   if in_effect(foe, staff_target.position, frost_radius()):
    staff_impact(foe, 0, foe == staff_target)
 else:
  var visited: Array[Enemy] = []
  var next: Enemy = staff_target
  for jump in arc_limit():
   if next == null:
    break
   visited.append(next)
   if collecting:
    special_fx("arc", origin, next.position)
   staff_impact(next, 1, jump == 0)
   origin = next.position
   next = null
   var distance: float = 92.0
   for foe in enemies:
    var gap: float = origin.distance_to(foe.position)
    if foe not in visited and foe.health > 0 and gap <= distance:
     next = foe
     distance = gap
 staff_discharge(staff_target)
func caps() -> Array[int]:
 if staff:
  return STAFF_CAPS
 if scythe:
  return REAPER_CAPS
 return PAIR_CAPS if pistols else CAPS
func needs() -> Array[int]:
 if staff:
  return STAFF_NEED
 if scythe:
  return REAPER_NEED
 return PAIR_NEED if pistols else NEED
static func pair_build(boss: bool) -> Array[int]:
 if boss:
  return [5, 5, 5, 5, 2, 5, 4, 0, 2, 5, 5, 1, 2, 3, 0, 0, 0, 1, 5, 5]
 return [5, 5, 5, 5, 2, 1, 4, 3, 2, 5, 5, 0, 2, 3, 0, 0, 0, 1, 5, 5]
var viper_hits: int = 0
var drive: float = 0.0
var spirits: Array[Wisp] = []
static func duo_paths(boss: bool) -> Array[int]:
 if boss:
  return [18, 6, 21]
 return [13, 25, 10]
func boosted() -> bool:
 return pistols and drive > 0 and paths[0] >= 0
func impact_radius() -> float:
 return 90.0 if boosted() and right(0, 2) else 62.0
func rocket_radius() -> float:
 return 104.0 if pistols and paths[2] >= 0 and not right(2, 0) else 76.0
func duo_power(side: int, surge: bool) -> float:
 var value: float = 0.75 if side == 0 else 1.4
 if surge:
  value *= 1.0 + bonus(0.9, 8)
 if boosted() and not right(0, 0):
  value *= 1.18
 return value
func duo_crit(side: int) -> float:
 return (0.1 if side == 0 else 0.0) + (0.1 if boosted() and right(0, 1) else 0.0)
func summon_limit(i: int) -> int:
 return (25 if i == 0 else 35) - ranks[11]
func direct_impact(foe: Enemy, side: int, surge: bool) -> void:
 var viper: bool = side == 0
 hit(foe, duo_power(side, surge), "", false, 0, "Twin Surge" if surge else("Viper" if viper else "Titan"), duo_crit(side))
 var crit: bool = foe.last_crit
 if not viper and ranks[17] > 0 and not foe.boss and random.randf() < 0.1:
  foe.stun = 0.6
 if not viper and foe.seal > 0:
  foe.seal = 0
  special_fx("detonate", foe.position, foe.position)
  for nearby in enemies:
   if nearby.health > 0 and nearby.position.distance_to(foe.position) <= impact_radius():
    var core: float = 1.55 if boosted() and not right(0, 2) and nearby == foe else 1.0
    hit(nearby, core * 1.6 * (1.0 + bonus(0.16, 5)), "", true, 3, "Mark & Impact")
    feedback(nearby.position, nearby.last_damage, "burst_number")
 if (viper or drive > 0) and crit and foe.health > 0:
  foe.seal = 3.0
 if viper:
  viper_hits += 1
 if boosted() and not right(0, 1) and viper and viper_hits % 3 == 0:
  foe.seal = 3.0
 actions += 1
 if ranks[3] > 0 and actions % 20 == 0:
  drive = 4.0
  casts[0] += 1
  if paths[0] >= 0:
   if right(0, 4):
    hit(foe, 3.5, "", true, 0, "Dead Center")
   else:
    special_fx("volley", foe.position, foe.position)
    for other in enemies:
     if other.health > 0.0 and other.position.distance_to(foe.position) <= 85:
      hit(other, 1.25, "", true, 0, "Ring Burst")
 for i in 2:
  if ranks[18 + i] > 0 and actions % summon_limit(i) == 0:
   var spirit: Wisp = spirits[i]
   if spirit.life <= 0:
    spirit.wait = 0.0
   spirit.life = 6.0 + 0.75 * ranks[4]
   casts[1 + i] += 1
const AIM_SECONDS: float = 1.5
const HEADSHOT_POWER: float = 3.0
const CROWD_MIN: int = 4
const CROWD_POWER: float = 1.35
var headshots: int = 0
var crowd_blasts: int = 0
func tick_spirits(delta: float) -> void:
 for i in 2:
  var spirit: Wisp = spirits[i]
  var side: float = -1.0 if i == 0 else 1.0
  spirit.position = hero + Vector2(side * 31, -60 + sin(elapsed * 3.0 + side) * 4)
  spirit.life = maxf(0, spirit.life - delta)
  spirit.flash = maxf(0, spirit.flash - delta)
  if spirit.life <= 0:
   spirit.aim = 0.0
   spirit.target = null
   continue
  spirit.wait = maxf(0, spirit.wait - delta)
  if spirit.wait > 0:
   continue
  var best: Enemy
  if i == 0 and eligible(spirit.target, PAIR_RANGE):
   best = spirit.target
  var high: float = -1
  var locked: bool = best != null
  for foe in enemies:
   if locked:
    break
   if not eligible(foe, PAIR_RANGE):
    continue
   var score: float = foe.health
   if i == 0 and foe.boss:
    score += 1000000000000000.0
   if i == 0 and right(1, 0) and foe.seal > 0:
    score += 1000000000000.0
   if i == 1:
    score = 0.0
    for other in enemies:
     if other.health > 0.0 and other.position.distance_to(foe.position) <= rocket_radius():
      score += 1
   if score > high:
    high = score
    best = foe
  if i == 0 and not locked:
   spirit.target = best
   spirit.aim = 0.0
  if best == null:
   continue
  spirit.heading = spirit.position.direction_to(best.position)
  if spirit.heading.is_zero_approx():
   spirit.heading = Vector2.UP
  if i == 0:
   spirit.aim += delta
   if spirit.aim + 1e-06 < AIM_SECONDS:
    continue
   spirit.target = null
   spirit.aim = 0.0
  spirit.flash = 0.15
  spirit.wait = (1.65 if i == 0 else 2.1) / (1.0 + bonus(0.1, 6))
  if boosted() and right(0, 3):
   spirit.wait /= 1.2
  if i == 1 and paths[2] >= 0 and not right(2, 2):
   spirit.wait /= 1.25
  spirit.fired += 1
  var bolt: Spark = Spark.new()
  bolt.position = spirit.position + spirit.heading * 18
  bolt.direction = spirit.heading
  bolt.target = best
  bolt.spirit = i
  sparks.append(bolt)
func spirit_hit(shot: Spark) -> void:
 var i: int = shot.spirit
 var center: Vector2 = shot.target.position
 var power: float = (3.8 if i == 0 else 1.85) * (1.0 + bonus(0.12, 2)) * (1.0 + bonus(0.22, 18 + i))
 if boosted() and right(0, 0):
  power *= 1.2
 var tuned: bool = paths[1 + i] >= 0
 var targets: Array[Enemy] = []
 var width: float = 28.0 if tuned and i == 0 and not right(1, 1) else 13.0
 for foe in enemies:
  if foe.health <= 0.0:
   continue
  var offset: Vector2 = foe.position - center
  if i == 0:
   if foe != shot.target and (offset.dot(shot.direction) < 0 or offset.dot(shot.direction) > PAIR_RANGE or absf(offset.cross(shot.direction)) > width):
    continue
  elif offset.length() > rocket_radius():
   continue
  targets.append(foe)
 var crowded: bool = i == 1 and targets.size() >= CROWD_MIN
 if i == 1:
  special_fx("crowd" if crowded else "rocket", center, center)
  if crowded:
   crowd_blasts += 1
 for foe in targets:
  var value: float = power
  var crit_bonus: float = 0.0
  if tuned and i == 0:
   if not right(1, 0) or foe.seal > 0:
    value *= 1.4 if right(1, 0) else 1.15
   if right(1, 1) and foe == shot.target:
    value *= 1.45
   if right(1, 2):
    crit_bonus = 0.25
   else:
    foe.seal = 3.0
   if not right(1, 3) and targets.size() == 1:
    value *= 1.5
   if not right(1, 4):
    value *= 1.25
  if tuned and i == 1:
   if right(2, 0) and foe == shot.target:
    value *= 1.8
   if right(2, 1):
    foe.seal = 3.0
   elif foe.seal > 0:
    value *= 1.55
   if right(2, 2):
    value *= 1.25
   if not right(2, 3) and targets.size() == 1:
    value *= 1.65
   if right(2, 3) and foe != shot.target:
    value *= 1.3
   if right(2, 4):
    crit_bonus = 0.3
  var headshot: bool = i == 0 and foe == shot.target
  if headshot:
   headshots += 1
   value *= HEADSHOT_POWER
  elif crowded:
   value *= CROWD_POWER
  hit(foe, value, "", true, 1 + i, "Phantom Sniper" if i == 0 else "Spectral Launcher", crit_bonus)
  feedback(foe.position, foe.last_damage, "headshot" if headshot else "crowd_hit" if crowded and foe == shot.target else "sniper_number" if i == 0 else "rocket_number")
  if tuned and i == 0 and right(1, 4):
   delay_hit(foe, 0.36, value * 0.28, "Ghost Round", 1)
  if tuned and i == 1 and not right(2, 4):
   delay_hit(foe, 0.5, value * 0.22, "Aftershock", 2)
 if tuned and i == 0 and right(1, 3):
  special_fx("volley", center, center)
  for other in enemies:
   if other.health > 0.0 and other.position.distance_to(center) <= 85:
    hit(other, power * 0.32, "", true, 1, "Starburst")
var focused_pair: bool = false
const PAIR_RANGE: float = 180.0
const PAIR_TAGS: Array[StringName] = ["Weapon.DualPistols", "Attack.Ranged", "Projectile"]
class Wisp:
 var aim: float = 0.0
 var life: float = 0.0
 enum State { IDLE, TRACK, RECOVER }
 var state: State = State.IDLE
 var position: Vector2
 var heading: Vector2 = Vector2.UP
 var wait: float = 0.0
 var flash: float = 0.0
 var target: Enemy
 var fired: int = 0
class Spark:
 var side: int = 0
 var spirit: int = -1
 var position: Vector2
 var target: Enemy
 var direction: Vector2
 var visited: Array[Enemy] = []
 var surge: bool = false
var extra_rank: int = 0
var extra_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var echoes: Array[Spark] = []
func send_extras(primary: Enemy, origin: Vector2, side: int = -1, surge: bool = false) -> void:
 if style != Style.RANGED or extra_rank <= 0:
  return
 var taken: Array[Enemy] = [primary]
 for slot in mini(2, extra_rank):
  var best: Enemy
  var nearest: float = INF
  for foe in enemies:
   if foe in taken or not eligible(foe, PAIR_RANGE if pistols else RANGED_RANGE):
    continue
   var dist: float = foe.position.distance_squared_to(primary.position)
   if dist < nearest:
    best = foe
    nearest = dist
  if best == null:
   break
  taken.append(best)
  var echo: Spark = Spark.new()
  echo.target = best
  echo.position = origin
  echo.direction = origin.direction_to(best.position)
  echo.side = side
  echo.surge = surge
  echoes.append(echo)
func tick_extras(delta: float) -> void:
 for i in range(echoes.size() - 1, -1, -1):
  var echo: Spark = echoes[i]
  var foe: Enemy = echo.target
  if not is_instance_valid(foe) or foe.health <= 0.0:
   echoes.remove_at(i)
   continue
  echo.direction = echo.position.direction_to(foe.position)
  echo.position = echo.position.move_toward(foe.position, delta * (430.0 if pistols else 370.0))
  if echo.position.distance_to(foe.position) > 3:
   continue
  var power: float = BLADE_COEFF
  if pistols:
   power = duo_power(echo.side, echo.surge)
  hit(foe, power, "", false, 0, "Extra Target", duo_crit(echo.side) if pistols else 0.0)
  echoes.remove_at(i)
var pair: Array[Wisp] = []
var sparks: Array[Spark] = []
func pair_target(at: Vector2, excluded: Array[Enemy], avoid: Enemy = null) -> Enemy:
 var result: Enemy
 var best: float = INF
 for foe in enemies:
  if foe.health <= 0.0 or (excluded.is_empty() and not eligible(foe, PAIR_RANGE)) or foe in excluded:
   continue
  var distance: float = at.distance_to(foe.position)
  if not excluded.is_empty() and distance > 110.0:
   continue
  var score: float = distance + (500.0 if foe == avoid else 0.0)
  if score < best:
   best = score
   result = foe
 return result
func tick_pair(delta: float) -> void:
 drive = maxf(0, drive - delta)
 tick_spirits(delta)
 for i in 2:
  var unit: Wisp = pair[i]
  var side: float = -1.0 if i == 0 else 1.0
  var anchor: Vector2 = hero + Vector2(36.0 * side, -15 + sin(elapsed * 3 + side) * 5)
  unit.position = unit.position.lerp(anchor, 1.0 - exp(-17.0 * delta))
  unit.wait = maxf(0.0, unit.wait - delta)
  unit.flash = maxf(0.0, unit.flash - delta)
  var avoid: Enemy = pair[0].target if i == 1 and not focused_pair else null
  unit.target = pair_target(hero if focused_pair else unit.position, [], avoid)
  if i == 1:
   for marked_foe in enemies:
    if marked_foe.seal > 0 and eligible(marked_foe, PAIR_RANGE):
     unit.target = marked_foe
     break
  if unit.target == null:
   unit.state = Wisp.State.IDLE
   unit.heading = Vector2(0.28 * side, -1).normalized()
   unit.wait = 0.11 if i == 1 else 0.0
   continue
  unit.heading = unit.position.direction_to(unit.target.position)
  if unit.heading.is_zero_approx():
   unit.heading = Vector2.UP
  if unit.wait > 0.0:
   unit.state = Wisp.State.RECOVER
   continue
  unit.state = Wisp.State.TRACK
  unit.wait = 0.36 / (1.3 if i == 0 else 0.7) / minf(4.5,1.0 + attack_speed_bonus() + (bonus(0.08, 3) if drive > 0 else 0.0))
  if boosted() and not right(0, 3):
   unit.wait /= 1.12
  unit.flash = 0.07
  unit.fired += 1
  var spark: Spark = Spark.new()
  spark.position = unit.position + unit.heading * 17.0
  spark.direction = unit.heading
  spark.target = unit.target
  spark.side = i
  spark.surge = unit.fired % 5 == 0 and ranks[8] > 0
  sparks.append(spark)
  send_extras(unit.target, spark.position, i, spark.surge)
 for index in range(sparks.size() - 1, -1, -1):
  var spark: Spark = sparks[index]
  var foe: Enemy = spark.target
  if not is_instance_valid(foe) or foe.health <= 0.0:
   sparks.remove_at(index)
   continue
  if spark.position != foe.position:
   spark.direction = spark.position.direction_to(foe.position)
  spark.position = spark.position.move_toward(foe.position, delta * (690.0 if spark.spirit == 0 else(270.0 if spark.spirit == 1 else 430.0)))
  if spark.position.distance_to(foe.position) > 3:
   continue
  if spark.spirit >= 0:
   spirit_hit(spark)
   sparks.remove_at(index)
   continue
  if spark.visited.is_empty():
   direct_impact(foe, spark.side, spark.surge)
  else:
   hit(foe, 0.65, "", true, 1, "Ricochet")
  spark.visited.append(foe)
  if spark.visited.size() <= ranks[7]:
   spark.target = pair_target(foe.position, spark.visited)
   if spark.target != null:
    continue
  sparks.remove_at(index)
const REAPER_TAGS: Array[StringName] = ["Weapon.Scythe", "Attack.Melee", "Resource.Soul", "Summon.Legion"]
const REACH: float = 94.0
const REAP_TIME: float = 0.34
enum ReapState { IDLE, SWING, RECOVER }
enum Undead { KNIGHT, LICH, HOUND, SKELETON, IMP }
const LEGION_NAMES: Array[String] = ["Grave Knight", "Lich", "Hellhound", "Bone Legion", "Blood Imp"]
const IMP_CHANCE: float = 0.2
const COURT_SIZE: int = 3
const ARMY_CAP: int = 10
var summon_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var imp_calls: int = 0
var rites: Array[int] = []
static func reaper_rites(boss: bool) -> Array[int]:
 if boss:
  return [13, 31, 12, 31, 29, 15, 12, 31]
 return [0, 2, 16, 18, 0, 2, 0, 2]
func rite(tree: int, row: int) -> bool:
 return not rites.is_empty() and (rites[tree] &(1 << row)) != 0
func limit_for(kind: Undead) -> int:
 if kind == Undead.IMP:
  return 2 if rite(4, 0) else 4
 return 1 if kind == Undead.SKELETON and rite(3, 0) else 3
func army_limit() -> int:
 return 3 + (limit_for(Undead.SKELETON) if ranks[3] > 0 else 0) + (limit_for(Undead.IMP) if ranks[4] > 0 else 0)
func volatile_unit(kind: Undead) -> bool:
 return not rites.is_empty() and kind >= Undead.SKELETON and not rite(kind, 4)
func death_burst(unit: Revenant) -> void:
 var imp: bool = unit.kind == Undead.IMP
 var radius: float = 78.0 if imp else 65.0
 var strength: float = 3.4 if imp else 4.0
 if rite(unit.kind, 0):
  strength *= 2.0 if imp else 2.7
 var total: float = 0.0
 for victim in enemies:
  if in_effect(victim, unit.position, radius):
   hit(victim, strength, "", true, 0, "Imp Burst" if imp else "Bone Burst")
   total += victim.last_damage
 feedback(unit.position, total, "imp_burst" if imp else "bone_burst")
func command_weight(kind: Undead) -> int:
 if kind == Undead.SKELETON and rite(3, 0):
  return 3
 if kind == Undead.IMP and rite(4, 0):
  return 2
 return 1
func command_points() -> int:
 if not scythe:
  return 0
 var points: int = 0
 for unit in legion:
  if unit.life > 0.0:
   points += command_weight(unit.kind)
 return mini(points, ARMY_CAP)
func dominion() -> float:
 return 0.04 * command_points()
func army_bonus() -> float:
 return 0.02 * command_points()
func flank_target(primary: Enemy) -> Enemy:
 var nearest: Enemy
 var best_sq: float = 76.0 * 76.0
 for foe in enemies:
  if foe == primary or foe.health <= 0.0:
   continue
  var dist_sq: float = primary.position.distance_squared_to(foe.position)
  if dist_sq <= best_sq:
   best_sq = dist_sq
   nearest = foe
 return nearest
func raise_minion(kind: Undead) -> void:
 var same: int = 0
 var oldest: int = -1
 var duration: float = 8.0 if kind == Undead.IMP else 12.0
 for i in legion.size():
  if legion[i].kind == kind:
   same += 1
   if oldest < 0 or legion[i].life < legion[oldest].life:
    oldest = i
 if same >= limit_for(kind):
  if volatile_unit(kind):
   return
  legion[oldest].life = duration
  return
 var warrior:= Revenant.new()
 warrior.kind = kind
 warrior.life = duration
 warrior.position = hero + formation(legion.size())
 legion.append(warrior)
 if kind >= Undead.SKELETON:
  special_fx("rise", warrior.position, warrior.position)
func formation(index: int) -> Vector2:
 if index < COURT_SIZE:
  return Vector2.from_angle(PI * 0.5 + TAU * index / 3.0) * 45.0
 return Vector2.from_angle(TAU * (index - 3) / 7.0) * 76.0
class Revenant:
 var kind: Undead = Undead.KNIGHT
 var streak: int = 0
 var inherited: Array[float] = []
 var walking: bool = false
 enum State { FOLLOW, SEEK, STRIKE, SCOUT, WATCH, ROAM }
 var roam_goal: Vector2
 var decision: float = 0.0
 var state: State = State.FOLLOW
 var position: Vector2
 var facing: Vector2 = Vector2.RIGHT
 var target: Enemy
 var life: float = 12.0
 var wait: float = 0.0
 var flash: float = 0.0
var scythe: bool = false
var duelist: bool = false
var legion: Array[Revenant] = []
var souls: int = 0
var reap_state: ReapState = ReapState.IDLE
var reap_angle: float = -0.65
var reap_center: float = 0.0
var reap_elapsed: float = 0.0
var reap_hits: Array[Enemy] = []
var clockwise: float = 1.0
func half_arc() -> float:
 return 1.13 if duelist else 2.15
func reap_target() -> Enemy:
 var best: Enemy
 var score: float = - INF
 for foe in enemies:
  if not eligible(foe, REACH):
   continue
  var weight: float = - hero.distance_to(foe.position)
  if duelist:
   weight += foe.health + (1000000000.0 if foe.boss else 0.0)
  else:
   var facing: float = hero.angle_to_point(foe.position)
   for other in enemies:
    if eligible(other, REACH) and absf(angle_difference(facing, hero.angle_to_point(other.position))) <= half_arc():
     weight += 100.0
  if weight > score:
   score = weight
   best = foe
 return best
var decree_target: Enemy
var decree_stage: int = 0
var decree_left: float = 0.0
var decree_count: int = 0
var decree_finished: int = 0
func end_decree() -> void:
 decree_target = null
 decree_left = 0.0
 decree_stage = 0
func begin_decree() -> void:
 if not scythe or ranks[6] == 0 or decree_target != null:
  return
 decree_target = reap_target()
 if decree_target != null:
  decree_count += 1
  decree_left = 3.5
  decree_stage = 0
func answer_decree(unit: Revenant, foe: Enemy) -> void:
 if decree_target == null or foe != decree_target or unit.kind != decree_stage:
  return
 if foe.health <= 0.0 or decree_left <= 0.0:
  end_decree()
  return
 match unit.kind:
  Undead.KNIGHT:
   if foe.bleed_left == 0:
    foe.bleed_wait = 0.5
   foe.bleed_left = maxi(6, foe.bleed_left)
   special_fx("decree_cut", unit.position, foe.position)
  Undead.LICH:
   if foe.venom == 0:
    foe.venom_wait = 0.5
   foe.venom = mini(3, foe.venom + 1)
   foe.venom_ticks = 6
   special_fx("decree_hex", unit.position, foe.position)
  Undead.HOUND:
   var power: float = 1.8 if foe.bleed_left > 0 and foe.venom > 0 else 0.9
   hit(foe, power * 1.8 if duelist else power, "", true, 0, "Royal Decree")
   var total: float = foe.last_damage
   if not duelist:
    var remaining: int = 3
    for other in enemies:
     if other == foe or other.health <= 0.0 or other.position.distance_squared_to(foe.position) > 6400.0:
      continue
     hit(other, power * 0.75, "", true, 0, "Royal Decree")
     total += other.last_damage
     remaining -= 1
     if remaining == 0:
      break
   feedback(foe.position, total, "decree_end")
   decree_finished += 1
   end_decree()
   return
 decree_stage += 1
func harvest() -> void:
 actions += 1
 if ranks[3] + ranks[6] + ranks[18] + ranks[19] == 0:
  return
 souls += 1
 if souls < 4:
  return
 souls = 0
 if ranks[3] > 0:
  raise_minion(Undead.SKELETON)
  casts[0] += 1
 if ranks[18] > 0:
  casts[1] += 1
  special_fx("harvest", hero, hero)
  for foe in enemies:
   if eligible(foe, REACH if rites.is_empty() or rite(6, 0) else 129.0):
    hit(foe, 3.2, "", true, 1, "Soul Harvest")
 if ranks[19] > 0:
  var chosen: Enemy = reap_target()
  if chosen != null:
   casts[2] += 1
   hit(chosen, 6.0, "", true, 2, "Death Sentence")
   feedback(chosen.position, chosen.last_damage, "sentence")
   if not rites.is_empty() and not rite(7, 0):
    for other in enemies:
     if other != chosen and in_effect(other, chosen.position, REACH):
      hit(other, 4.2, "", true, 2, "Death Sentence")
      break
 begin_decree()
var travel_heading: Vector2 = Vector2.UP
var on_move: bool = false
func patrol(unit: Revenant, index: int, delta: float) -> void:
 var speed: float = 200.0
 var distance: float = unit.position.distance_to(hero)
 unit.decision -= delta
 if distance > 112.0:
  unit.state = Revenant.State.FOLLOW
  unit.roam_goal = hero + formation(index)
  unit.decision = 0.0
  speed = 370.0
 elif unit.decision <= 0.0 or unit.state in [Revenant.State.SEEK, Revenant.State.STRIKE]:
  var side: Vector2 = travel_heading.orthogonal()
  unit.state = Revenant.State.ROAM
  unit.decision = 0.6
  match unit.kind:
   Undead.HOUND:
    unit.state = Revenant.State.SCOUT
    unit.decision = 0.32 if on_move else 0.92
    unit.roam_goal = hero + travel_heading.rotated(0.92 * sin(elapsed * 1.8)) * (85.0 if on_move else 64.0)
   Undead.KNIGHT:
    unit.state = Revenant.State.WATCH
    unit.decision = 0.21 if on_move else 2.4
    unit.roam_goal = hero + travel_heading * 24.0 + side * (28.0 + 12.0 * sin(elapsed))
   Undead.LICH:
    unit.decision = 0.34 if on_move else 1.55
    unit.roam_goal = hero - travel_heading * 31.0 - side * (34.0 + 18.0 * cos(elapsed))
   _:
    unit.decision = 0.24 if on_move else 0.85 + 0.08 * index
    unit.roam_goal = hero + formation(index).rotated(0.42 * sin(elapsed + index)) * 0.82
  unit.roam_goal = unit.roam_goal.clamp(Vector2(-155,-4) if training else Vector2(-102,31), Vector2(555,795) if training else Vector2(502,721))
 if unit.state == Revenant.State.SCOUT:
  speed = 305.0
 elif not on_move and distance <= 100.0:
  speed = 48.0 if unit.kind == Undead.LICH else 83.0
 unit.walking = unit.position.distance_to(unit.roam_goal) > 2.0
 if unit.walking:
  unit.facing = unit.position.direction_to(unit.roam_goal)
  unit.position = unit.position.move_toward(unit.roam_goal, speed * delta)
 elif unit.state == Revenant.State.WATCH:
  unit.facing = travel_heading.rotated(0.7 * sin(elapsed * 1.6))
var legion_candidates: Array[Enemy] = []
const INHERIT_LIMIT: int = 3
const INHERIT_SECONDS: float = 6.0
var inherited_total: int = 0
var inherited_spent: int = 0
var inherited_expired: int = 0
var legacy_rng:= RandomNumberGenerator.new()
func pass_legacy(source: Revenant) -> void:
 if not scythe or ranks[5] <= 0 or source.kind < Undead.SKELETON or source.life > 0.0:
  return
 var left: int = command_weight(source.kind)
 while left > 0:
  var heir: Revenant
  var nearest: float = INF
  for unit in legion:
   if unit.kind >= Undead.SKELETON or unit.inherited.size() >= INHERIT_LIMIT:
    continue
   var dist: float = source.position.distance_squared_to(unit.position)
   if dist < nearest:
    nearest = dist
    heir = unit
  if heir == null:
   break
  var count: int = mini(left, INHERIT_LIMIT - heir.inherited.size())
  for charge in count:
   heir.inherited.append(INHERIT_SECONDS)
  inherited_total += count
  left -= count
  if collecting:
   special_fx("inherit", source.position, heir.position)
func tick_legion(delta: float) -> void:
 if inherited_total > inherited_spent + inherited_expired:
  for unit in legion:
   if unit.kind >= Undead.SKELETON:
    continue
   for i in range(unit.inherited.size() - 1, -1, -1):
    unit.inherited[i] -= delta
    if unit.inherited[i] <= 0.0:
     unit.inherited.remove_at(i)
     inherited_expired += 1
 if decree_target != null:
  decree_left -= delta
  if decree_left <= 0.0 or decree_target.health <= 0.0 or decree_target not in enemies:
   end_decree()
 legion_candidates.clear()
 for foe in enemies:
  foe.assigned = 0
  if eligible(foe, 138.0):
   legion_candidates.append(foe)
 if not duelist:
  for ally in legion:
   if ally.target != null:
    ally.target.assigned += 1
 for i in range(legion.size() - 1, -1, -1):
  var warrior: Revenant = legion[i]
  if not duelist and warrior.target != null:
   warrior.target.assigned -= 1
  if warrior.kind >= Undead.SKELETON:
   warrior.life -= delta
  if warrior.life <= 0:
   pass_legacy(warrior)
   if volatile_unit(warrior.kind):
    death_burst(warrior)
   legion.remove_at(i)
   continue
  warrior.wait = maxf(0, warrior.wait - delta)
  warrior.flash = maxf(0, warrior.flash - delta)
  var best: Enemy
  var top: float = - INF
  for foe in legion_candidates:
   if foe.health <= 0.0:
    continue
   var score: float = - warrior.position.distance_to(foe.position)
   if duelist:
    score = foe.health - hero.distance_to(foe.position) + (1000000000.0 if foe.boss else 0.0)
   else:
    score -= 200.0 * foe.assigned
    if warrior.kind == Undead.KNIGHT:
     score -= hero.distance_to(foe.position)
    if warrior.target == foe:
     score += 18.0
   if score > top:
    top = score
    best = foe
  if warrior.kind == decree_stage and decree_target != null and decree_target.health > 0.0:
   best = decree_target
  if warrior.target != best:
   warrior.streak = 0
  warrior.target = best
  if not duelist and best != null:
   best.assigned += 1
  var slot: Vector2 = formation(i).normalized()
  var speed: float = 300.0 if warrior.kind == Undead.HOUND else 215.0
  warrior.walking = false
  if best == null:
   patrol(warrior, i, delta)
   continue
  warrior.state = Revenant.State.SEEK
  var ranged: bool = warrior.kind == Undead.LICH
  var goal: Vector2 = best.position + slot * 37.0
  var approach: Vector2 = best.position.direction_to(hero)
  if approach.is_zero_approx():
   approach = Vector2.DOWN
  match warrior.kind:
   Undead.KNIGHT:
    goal = best.position + approach * 24.0
   Undead.LICH:
    var firing_point: Vector2 = best.position + approach.rotated(0.48 * sin(elapsed * 1.4)) * 104.0
    goal = firing_point if best == decree_target and warrior.kind == decree_stage else hero + (firing_point - hero).limit_length(77.0)
   Undead.HOUND:
    goal = best.position + approach.rotated(1.95) * 23.0
   Undead.IMP:
    goal = best.position + slot.rotated(0.55 * sin(elapsed * 2 + i)) * 32.0
  goal = goal.clamp(Vector2(-155,-4) if training else Vector2(-102,31), Vector2(555,795) if training else Vector2(502,721))
  warrior.walking = warrior.position.distance_to(goal) > 1.0
  warrior.position = warrior.position.move_toward(goal, speed * delta)
  warrior.facing = warrior.position.direction_to(best.position)
  if warrior.position.distance_to(best.position) <=(190.0 if ranged else 40.0):
   warrior.state = Revenant.State.STRIKE
   if warrior.wait <= 0:
    warrior.flash = 0.21
    var power: float = 1.25
    warrior.wait = 0.74
    match warrior.kind:
     Undead.KNIGHT:
      warrior.wait = 1.15
      power = 2.0
      special_fx("cleave", best.position, best.position)
      for foe in enemies:
       if not rite(0, 0) and foe != best and foe.health > 0.0 and foe.position.distance_to(best.position) <= 54.0:
        hit(foe, 1.15, "", true, 0, "Grave Knight")
     Undead.LICH:
      warrior.wait = 1.35
      power = 2.35
      special_fx("hex", warrior.position, best.position)
     Undead.HOUND:
      warrior.wait = 0.45
      power = 0.93
     Undead.IMP:
      warrior.wait = 0.62
      power = 0.72
    if not rites.is_empty():
     match warrior.kind:
      Undead.KNIGHT:
       if rite(0, 0):
        power *= 1.75
      Undead.LICH:
       if rite(1, 0):
        power *= 1.55
       else:
        for other in enemies:
         if other != best and other.health > 0 and other.position.distance_to(best.position) <= 78.0:
          hit(other, 1.75, "", true, 0, "Lich")
          special_fx("hex", best.position, other.position)
          break
      Undead.HOUND:
       if rite(2, 0):
        power *= 1.6
        warrior.wait = 0.62
       else:
        warrior.wait = 0.39
      Undead.SKELETON:
       if rite(3, 0):
        power *= 2.8
      Undead.IMP:
       if rite(4, 0):
        power *= 1.95
     if warrior.kind < Undead.SKELETON and not rite(warrior.kind, 4):
      warrior.wait /= 1.16
    warrior.wait /= minf(4.5,1.0 + bonus(0.10, 7) + 0.68 * attack_speed_bonus())
    power *= 1.44 if duelist else 1.0
    var flank: Enemy
    if warrior.kind >= Undead.SKELETON and not rites.is_empty():
     if command_weight(warrior.kind) > 1:
      power *= 1.0 + 0.1 * warrior.streak
      warrior.streak = mini(3, warrior.streak + 1)
     else:
      flank = flank_target(best)
    hit(best, power, "", true, 0, LEGION_NAMES[warrior.kind])
    if decree_target != null:
     answer_decree(warrior, best)
    if not warrior.inherited.is_empty() and best.health > 0.0:
     warrior.inherited.remove_at(0)
     inherited_spent += 1
     hit(best, 1.0, "", true, 0, "Soul Inheritance")
     if collecting:
      special_fx("legacy_hit", warrior.position, best.position)
    if flank != null:
     hit(flank, power * 0.55, "", true, 0, "Swarm Strike")
func tick_reaper(delta: float) -> void:
 tick_legion(delta)
 attack_timer = maxf(0.0, attack_timer - delta)
 if reap_state != ReapState.SWING:
  if attack_timer > 0:
   return
  var target: Enemy = reap_target()
  if target == null:
   reap_state = ReapState.IDLE
   reap_angle = lerp_angle(reap_angle, -0.65, delta * 8.0)
   return
  clockwise *= -1
  reap_center = hero.angle_to_point(target.position)
  reap_elapsed = 0.0
  reap_hits.clear()
  reap_state = ReapState.SWING
  attack_timer = 0.86 / minf(4.5,1.0 + attack_speed_bonus() + (0.14 if not rites.is_empty() and not rite(5, 0) else 0.0))
 reap_elapsed = minf(REAP_TIME, reap_elapsed + delta)
 var progress: float = smoothstep(0.0, REAP_TIME, reap_elapsed)
 reap_angle = reap_center + clockwise * lerpf(- half_arc(), half_arc(), progress)
 for foe in enemies:
  if foe in reap_hits or not eligible(foe, REACH):
   continue
  var angle: float = clockwise * angle_difference(reap_center, hero.angle_to_point(foe.position))
  if angle < - half_arc() or angle > lerpf(- half_arc(), half_arc(), progress):
   continue
  reap_hits.append(foe)
  if ranks[4] > 0 and summon_rng.randf() < IMP_CHANCE:
   imp_calls += 1
   raise_minion(Undead.IMP)
  hit(foe, 2.6 if duelist else 1.75, "", false, 0, "Reaper Scythe")
 if reap_elapsed >= REAP_TIME:
  reap_state = ReapState.RECOVER
  if not reap_hits.is_empty():
   harvest()
func reset(encounter: Encounter) -> void:
 leech_times.clear()
 inherited_total = 0
 inherited_spent = 0
 inherited_expired = 0
 legacy_rng.seed = 8801
 end_decree()
 decree_count = 0
 decree_finished = 0
 travel_heading = Vector2.UP
 on_move = false
 legion_candidates.clear()
 legion.clear()
 souls = 0
 reap_state = ReapState.IDLE
 reap_elapsed = 0.0
 reap_angle = -0.65
 clockwise = 1.0
 reap_hits.clear()
 measured_time = 0.0
 training = encounter == Encounter.TRAINING
 hero = Vector2(200, 355) if training else Vector2(200, 395)
 staff_target = null
 staff_pool.clear()
 meteors.clear()
 fields.clear()
 field_wait = 0.5
 shards_cast = 0
 wildfire_sites.clear()
 staff_last = -1
 staff_state = StaffState.ORBIT
 staff_flash = 0.0
 staff_angle = -1.2
 staff_pos = hero + Vector2(27, -16)
 imp_calls = 0
 summon_rng.seed = 7901
 if scythe:
  duelist = ranks[19] > ranks[18]
  raise_minion(Undead.KNIGHT)
  raise_minion(Undead.LICH)
  raise_minion(Undead.HOUND)
 sparks.clear()
 pair.clear()
 spirits.clear()
 headshots = 0
 crowd_blasts = 0
 drive = 0.0
 viper_hits = 0
 if pistols:
  focused_pair = ranks[7] == 0
  for i in 2:
   var unit: Wisp = Wisp.new()
   unit.position = hero + Vector2(-36 if i == 0 else 36, -15)
   unit.wait = 0.11 * i
   pair.append(unit)
   spirits.append(Wisp.new())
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
 extra_rng.seed = 7510
 echoes.clear()
 enemies.clear()
 blades.clear()
 storms.clear()
 pending_hits.clear()
 marked = null
 effects.clear()
 for index in BLADE_COUNT:
  var blade: Blade = Blade.new()
  blade.position = dock(index)
  blades.append(blade)
 if training:
  hero = Vector2(200,380)
  var trainer: Enemy = Enemy.new(Vector2(200,110),1800.0,true)
  trainer.armor = 30.0
  enemies.append(trainer)
  for row: int in 3:
   for col: int in 4:
    var dummy: Enemy = Enemy.new(Vector2(140+40*col,610+40*row),1000.0)
    dummy.armor = 0.0
    enemies.append(dummy)
  return
 if anchored or encounter == Encounter.BOSS:
  var boss: Enemy = Enemy.new(Vector2(200, 305), 1800.0, true)
  boss.armor = 30.0
  if anchored:
   boss.position = Vector2(200, 350)
   boss.armor = 60.0
  enemies.append(boss)
 if not anchored and encounter != Encounter.BOSS:
  if encounter == Encounter.MIXED:
   var champion: Enemy = Enemy.new(Vector2(200, 310), 1450.0)
   champion.elite = true
   champion.armor = 15.0
   enemies.append(champion)
  var population: int = 5 if encounter == Encounter.TOUGH else 16
  for index in population:
   var spawn: Vector2 = Vector2(200, 310) + Vector2.from_angle(TAU * float(index % 8) / 8.0 + (0.35 if index >= 8 else 0.0)) * (42.0 if index < 8 else 81.0)
   var normal: Enemy = Enemy.new(spawn, 1600.0 if encounter == Encounter.TOUGH else(165.0 if encounter == Encounter.MIXED else 235.0))
   normal.armor = 0.0
   enemies.append(normal)
static func mastery_effect(raw: float) -> float:
 return CombatMath.mastery_effect(raw)
func primary_coefficient(base: float) -> float:
 return base * (1.0 + 0.1 * float(maxi(0, ranks[3] - 1)) * mastery_scale())
func raw_damage(coefficient: float, from_skill: bool = false) -> float:
 return CombatMath.pre_mitigation(weapon_power(), coefficient, damage_bonus(from_skill))
func expected_hit(coefficient: float, from_skill: bool = false, armor: float = 0.0) -> float:
 return raw_damage(coefficient, from_skill) * CombatMath.expected_critical(critical_chance(),critical_multiplier()) * enemy_factor(armor)
func dock(index: int) -> Vector2:
 var angle: float = lerpf(-2.7, -0.44, float(index) / (BLADE_COUNT - 1))
 return hero + Vector2(28, -7) + Vector2.from_angle(angle) * 22.0
static func in_effect(foe: Enemy, center: Vector2, radius: float) -> bool:
 return is_instance_valid(foe) and foe.health > 0.0 and center.distance_squared_to(foe.position) <= radius * radius
func eligible(enemy: Enemy, radius: float = RANGED_RANGE) -> bool:
 return in_effect(enemy, hero, radius)
func finished() -> bool:
 if health <= 0.0:
  return true
 for enemy in enemies:
  if enemy.health > 0.0:
   return false
 return true
func step(delta: float, movement: Vector2) -> void:
 elapsed += delta
 if not training or basic_hits + skill_hits > 0:
  measured_time += delta
 guard_time = maxf(0.0, guard_time - delta)
 heal_wait -= delta
 if health > 0.0:
  health = minf(max_hp(), health + max_hp() * regen_rate() * delta)
 hero += movement.limit_length() * 145.0 * (1.0 + walk_bonus()) * delta
 hero = hero.clamp(Vector2(-155,-4) if training else Vector2(-102,31), Vector2(555,795) if training else Vector2(502,721))
 if anchored:
  arena_step(delta)
 for enemy in enemies:
  enemy.seal = maxf(0, enemy.seal - delta)
  enemy.stun = maxf(0, enemy.stun - delta)
  if enemy.venom_ticks > 0 and enemy.health > 0.0:
   enemy.venom_wait -= delta
   while enemy.venom_wait <= 1e-06 and enemy.venom_ticks > 0 and enemy.health > 0.0:
    enemy.venom_wait += 0.5
    enemy.venom_ticks -= 1
    hit(enemy, 0.09 * enemy.venom, "", true, 0, "Poison")
    if enemy.venom_ticks == 0:
     enemy.venom = 0
  if enemy.bleed_left > 0:
   enemy.bleed_wait -= delta
   while enemy.bleed_wait <= 1e-06 and enemy.bleed_left > 0 and enemy.health > 0.0:
    enemy.bleed_left -= 1
    enemy.bleed_wait += 0.5
    hit(enemy, 0.28 if scythe else 0.18, "", true, 1, "Bleed")
  enemy.slow = maxf(0.0, enemy.slow - delta)
  enemy.brittle = maxf(0.0, enemy.brittle - delta)
  enemy.frozen = maxf(0.0, enemy.frozen - delta)
  enemy.shocked = maxf(0.0, enemy.shocked - delta)
  if enemy.frozen <= 0.0 or enemy.shocked <= 0.0:
   enemy.reacted = false
  if enemy.burn_ticks > 0 and enemy.health > 0.0:
   enemy.burn_wait -= delta
   while enemy.burn_wait <= 1e-06 and enemy.burn_ticks > 0 and enemy.health > 0.0:
    enemy.burn_ticks -= 1
    enemy.burn_wait += 0.5
    hit(enemy, 0.22, "", true, enemy.burn_source, source_name(true, enemy.burn_source) + " Burn")
    feedback(enemy.position, enemy.last_damage, "burn_tick")
  enemy.exposed = maxf(0.0, enemy.exposed - delta)
  if training or anchored or enemy.stun > 0 or enemy.health <= 0.0 or enemy.frozen > 0.0:
   continue
  enemy.attack_wait -= delta
  if hero.distance_to(enemy.position) >(33.0 if enemy.boss else 24.0):
   enemy.position = enemy.position.move_toward(hero, delta * (42.0 if enemy.boss else(20.0 if enemy.slow > 0.0 else 31.0)))
  elif enemy.attack_wait <= 0.0:
   enemy.attack_wait = 0.95
   take_damage(13.0 if enemy.boss else(9.0 if enemy.elite else 3.0))
 if health <= 0.0:
  return
 if not training:
  separate_enemies(delta)
 update_delayed(delta)
 if mark_time > 0.0:
  if paths[2] >= 0 and not right(2, 0) and marked != null and marked.health > 0.0:
   mark = marked.position
  mark_time = maxf(0.0, mark_time - delta)
  if mark_time == 0.0:
   special_fx("impact", mark, mark)
   if paths[2] >= 0:
    land_sky()
   for foe in enemies:
    if paths[2] >= 0:
     break
    if foe.health > 0.0 and foe.position.distance_to(mark) <= 48.0:
     var ignite: bool = foe.shocked > 0.0
     if ignite:
      effects[effects.size() - 1].color = COLORS[3]
     hit(foe, SKYFALL_COEFF, "burn" if ignite else "shock", true, 2)
 for index in range(effects.size() - 1, -1, -1):
  effects[index].life -= delta
  if effects[index].life <= 0.0:
   effects.remove_at(index)
 if scythe:
  var moving_now: bool = movement.length_squared() > 0.001
  if moving_now != on_move or (moving_now and travel_heading.dot(movement.normalized()) < 0.7):
   for ally in legion:
    ally.decision = 0.0
  on_move = moving_now
  if on_move:
   travel_heading = movement.normalized()
  tick_reaper(delta)
 elif staff:
  tick_staff(delta)
 elif pistols:
  tick_pair(delta)
 elif style == Style.MELEE:
  for index in BLADE_COUNT:
   blades[index].position = dock(index)
  attack_timer -= delta
  if attack_timer <= 0.0:
   sweep()
 else:
  update_storms(delta)
  for index in BLADE_COUNT:
   update_blade(index, delta)
 if not echoes.is_empty():
  tick_extras(delta)
 if not staff:
  resolve_combos()
 resolve_deaths()
func feedback(at: Vector2, amount: float, kind: StringName) -> void:
 var flash: Effect = Effect.new(at, at, Color.WHITE)
 flash.amount = amount
 flash.kind = kind
 flash.life = 0.8
 effects.append(flash)
func resolve_deaths() -> void:
 if death_sites.is_empty():
  return
 for site in death_sites:
  feedback(site, 0.0, "rupture")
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
   hit(victim, 1.25 * mini(overlaps, 4), "", true, 4, "Kill Burst")
   blast_total += victim.last_damage
   feedback(victim.position, victim.last_damage, "burst_number")
 death_sites.clear()
func resolve_combos() -> void:
 var struck: Array[Enemy] = []
 for host in enemies:
  if host.health <= 0.0 or host.reacted or host.frozen <= 0.0 or host.shocked <= 0.0:
   continue
  host.reacted = true
  blast_count += 1
  feedback(host.position, 0.0, "rupture")
  for victim in enemies:
   if victim.health > 0.0 and victim not in struck and host.position.distance_to(victim.position) <= 75.0:
    struck.append(victim)
 for victim in struck:
  hit(victim, 1.5, "", true, 4, "Freeze + Shock")
  blast_total += victim.last_damage
  feedback(victim.position, victim.last_damage, "burst_number")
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
func hit(enemy: Enemy, coefficient: float, ailment: StringName = "", from_skill: bool = false, source: int = 0, effect_name: String = "", extra_crit: float = 0.0, staff_bonus: float = 0.0) -> void:
 if enemy.health <= 0.0:
  return
 if effect_name.is_empty():
  enemy.serial += 1
  if from_skill and source != 0:
   enemy.relay_serial += 1
  if not from_skill and enemy.pursuit:
   coefficient *= 1.5
   enemy.pursuit = false
 var tree: int = -1
 if scythe and not rites.is_empty():
  tree = LEGION_NAMES.find(effect_name)
  match effect_name:
   "Reaper Scythe": tree = 5
   "Soul Harvest": tree = 6
   "Death Sentence": tree = 7
  if tree >= 0 and rite(tree, 2):
   extra_crit += 0.12
 var critical: bool = (legacy_rng.randf() if effect_name == "Soul Inheritance" else extra_rng.randf() if effect_name == "Extra Target" else random.randf()) < minf(1.0, critical_chance() + extra_crit)
 enemy.last_crit = critical
 var amount_raw: float = raw_damage(coefficient, from_skill)
 if staff:
  amount_raw = CombatMath.pre_mitigation(weapon_power(), coefficient, damage_bonus(from_skill) + staff_bonus)
 if scythe:
  var extra: float = 0.0
  if effect_name in LEGION_NAMES or effect_name in ["Imp Burst", "Bone Burst", "Swarm Strike", "Royal Decree", "Soul Inheritance"]:
   extra = bonus(0.06, 5) + army_bonus()
   if effect_name in ["Bone Legion", "Blood Imp", "Imp Burst", "Bone Burst"]:
    var summon_slot: int = 3 if effect_name in ["Bone Legion", "Bone Burst"] else 4
    extra += 0.08 * maxi(0, ranks[summon_slot] - 1) * mastery_scale()
   elif effect_name != "Swarm Strike":
    extra += bonus(0.06, 6)
  elif effect_name in ["Reaper Scythe", "Death Sentence", "Soul Harvest"]:
   extra = dominion()
   if from_skill:
    var soul_slot: int = 18 if effect_name == "Soul Harvest" else 19
    extra += bonus(0.08, 8) + 0.12 * maxi(0, ranks[soul_slot] - 1) * mastery_scale()
  if tree >= 0:
   if not rite(tree, 2) and enemy.bleed_left > 0 and enemy.venom > 0:
    extra += 0.24
   if (rite(tree, 3) and legion_candidates.size() == 1) or (not rite(tree, 3) and legion_candidates.size() >= 3):
    extra += 0.25
   if tree < 3 and rite(tree, 4):
    extra += 0.22
   if tree >= 5:
    if rite(tree, 0):
     extra += 0.22 if tree == 5 else 0.42
    extra += 0.025 * command_points() if rite(tree, 4) else 0.14
   if rite(tree, 1):
    if enemy.venom == 0:
     enemy.venom_wait = 0.5
    enemy.venom = mini(3, enemy.venom + 1)
    enemy.venom_ticks = 6
   else:
    if enemy.bleed_left == 0:
     enemy.bleed_wait = 0.5
    enemy.bleed_left = 4
  amount_raw = CombatMath.pre_mitigation(weapon_power(), coefficient, damage_bonus(from_skill) + extra)
 var damage: float = amount_raw * (critical_multiplier() if critical else 1.0) * (1.2 if enemy.shocked > 0.0 else 1.0)
 damage = damage * enemy_factor(enemy.armor) * (1.0 - enemy.reduction)
 var overkill: float = 0.0 if training else maxf(0.0, damage - enemy.health) / enemy.maximum
 var dealt: float = damage if training else minf(enemy.health, damage)
 if dealt>0:
  leech_hit(effect_name)
 enemy.last_damage = dealt
 if dealt > 0.0:
  if training and basic_hits + skill_hits == 0:
   measured_time = minf(elapsed, 1.0 / 60.0)
  if collecting:
   var label: String = source_name(from_skill, source) if effect_name.is_empty() else effect_name
   var extra: float = maxf(0.0, dealt - (damage / 1.2 if training else minf(enemy.health, damage / 1.2))) if enemy.shocked > 0.0 else 0.0
   record_damage(ledger, label, dealt, critical, extra, not training and dealt >= enemy.health)
   if enemy.elite:
    record_damage(elite_ledger, label, dealt, critical, extra, not training and dealt >= enemy.health)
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
 if not training:
  enemy.health = maxf(0.0, enemy.health - damage)
 if enemy.health <= 0.0 and staff and ranks[8] > 0 and not fire_choice(4) and enemy.scorched_until > elapsed and effect_name != "Wildfire":
  wildfire_sites.append(enemy.position)
 if enemy.health <= 0.0 and not enemy.elite and not enemy.boss and source != 4:
  if (effect_name.is_empty() or effect_name == "Skyfall Burn") and (from_skill or enemy.frozen > 0.0 or enemy.shocked > 0.0 or enemy.brittle > 0.0 or enemy.burn_ticks > 0):
   death_sites.append(enemy.position)
 if ailment == "burn" and enemy.health > 0.0:
  if enemy.burn_ticks == 0:
   enemy.burn_wait = 0.5
  enemy.burn_ticks = 4
  enemy.burn_source = source
  return
 if ailment != "" and enemy.health > 0.0:
  var chance: float = (0.62 if ailment == "freeze" else 0.65) + (0.25 if critical else 0.0)
  chance += minf(overkill * 0.5, 0.75)
  if ailment == "shock":
   chance +=(0.15 if enemy.exposed > 0.0 else 0.0) + bonus(0.03, 5)
  if random.randf() < minf(chance, 1.0):
   if ailment == "freeze":
    enemy.frozen = maxf(enemy.frozen, (0.35 if enemy.boss else 1.5) * (1.0 + 0.1 * ranks[5]))
   else:
    enemy.shocked = 1.6
func sweep_power(count_in_reach: int) -> float:
 return SWEEP_COEFF + 4.1 / maxi(1,count_in_reach)
func sweep() -> void:
 var targets: Array[Enemy] = []
 for enemy in enemies:
  if eligible(enemy, sweep_range()):
   targets.append(enemy)
 if targets.is_empty():
  return
 targets.sort_custom(func (a: Enemy, b: Enemy) -> bool:
  return hero.distance_squared_to(a.position) < hero.distance_squared_to(b.position))
 var primary: Enemy = targets[0]
 attack_timer = 0.72 / (1.0 + attack_speed_bonus())
 effects.append(Effect.new(hero, hero, Color("#efbe78")))
 for target in targets:
  hit(target, sweep_power(targets.size()))
 if ranks[3] > 0 or ranks[7] > 0:
  count += 1
  if count == 4:
   count = 0
   guard()
   cascade(primary)
 advance_skills(primary.position)
func cascade(_primary: Enemy) -> void:
 if ranks[3] == 0:
  return
 var targets: Array[Enemy] = []
 for enemy in enemies:
  if eligible(enemy, PLAYER_DETECTION):
   targets.append(enemy)
 if targets.is_empty():
  return
 targets.sort_custom(func (a: Enemy, b: Enemy) -> bool:
  return hero.distance_squared_to(a.position) < hero.distance_squared_to(b.position))
 cascades += 1
 casts[0] += 1
 var power: float = primary_coefficient(CASCADE_COEFF) * (1.25 / float(SHARDS))
 var tuned: bool = paths[0] >= 0
 var reach: float = CASCADE_RANGE
 var width: float = 2.0 * ranks[4]
 if tuned:
  if right(0, 0):
   width += 10.0
  else:
   power *= 1.18
  if not right(0, 3) and targets.size() == 1:
   power *= 1.45
  if right(0, 3):
   reach += 45.0
 var rolls: Array[Enemy] = []
 var size: int = mini(SHARDS, targets.size())
 var total: int = SHARDS
 for index in total:
  var aim: Enemy = targets[index % size]
  var direction: Vector2 = hero.direction_to(aim.position)
  if direction.is_zero_approx():
   direction = Vector2.UP
  direction = direction.rotated((float(index) - 2.0) * 0.028)
  var endpoint: Vector2 = hero + direction * reach
  effects.append(Effect.new(hero, endpoint, COLORS[0]))
  for enemy in enemies:
   if not eligible(enemy, reach):
    continue
   var relative: Vector2 = enemy.position - hero
   if relative.dot(direction) < 0.0:
    continue
   if absf(relative.cross(direction)) <=(24.0 if enemy.boss else 15.0) + width:
    var strength: float = power
    if tuned:
     if right(0, 1) and enemy.frozen > 0:
      strength *= 1.35
     if right(0, 3) and enemy != aim:
      strength *= 1.5
     if right(0, 4):
      strength *= 1.18
    hit(enemy, strength, "", true, 0)
    if enemy not in rolls:
     rolls.append(enemy)
 if tuned:
  for foe in rolls:
   if not right(0, 1):
    foe.frozen = maxf(foe.frozen, 1.0)
   if right(0, 2):
    delay_hit(foe, 0.3, power * 0.95, "Ice Echo", 0)
   else:
    delay_hit(foe, 0.25, power * 0.55, "Ice Fragments", 0, foe.position, 60.0)
   if not right(0, 4):
    foe.shocked = maxf(foe.shocked, 1.4)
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
 send_extras(target, blade.position)
 hit(target, BLADE_COEFF)
 record_blade_strike(target.position)
 advance_skills(target.position)
func storm_strikes_required() -> int:
 return BASE_STORM_STRIKES + 2 * maxi(0, active_blades - STORM_SCALING_START_BLADES)
func record_blade_strike(at: Vector2) -> void:
 if ranks[3] == 0 and ranks[7] == 0:
  return
 count += 1
 var required: int = storm_strikes_required()
 if count >= required:
  count -= required
  guard()
  if ranks[3] == 0:
   return
  storms_cast += 1
  casts[0] += 1
  var storm: Storm = Storm.new()
  storm.position = at
  storm.origin = at
  storms.append(storm)
func update_storms(delta: float) -> void:
 if ranks[3] == 0:
  storms.clear()
  return
 for index in range(storms.size() - 1, -1, -1):
  var storm: Storm = storms[index]
  storm.wait -= delta
  while storm.wait <= 1e-06 and storm.pulses > 0:
   storm.wait += 0.75
   storm.pulses -= 1
   if paths[0] >= 0:
    pulse(storm)
    continue
   for enemy in enemies:
    if enemy.health > 0.0 and enemy.position.distance_to(storm.position) <= storm_radius():
     enemy.exposed = 1.0
     hit(enemy, primary_coefficient(STORM_COEFF), "shock", true)
     var bolt: Effect = Effect.new(enemy.position - Vector2(0, 60), enemy.position, Color("#90deff"))
     bolt.bolt_damage = enemy.last_damage
     effects.append(bolt)
  if storm.pulses == 0 and storm.wait <= 1e-06:
   if paths[0] >= 0:
    end_storm(storm)
   storms.remove_at(index)
func special_fx(kind: StringName, start: Vector2, end: Vector2) -> void:
 var fx:= Effect.new(start, end, Color.WHITE)
 fx.kind = kind
 fx.life = 0.48
 effects.append(fx)
func interval(slot: int) -> int:
 if style == Style.MELEE:
  return 5 if slot == 1 else 7
 return (10 if slot == 1 else 21) + maxi(0, active_blades - 6)
func advance_skills(at: Vector2) -> void:
 if ranks[18] == 0 and ranks[19] == 0:
  return
 actions += 1
 var melee: bool = style == Style.MELEE
 var pool: Array[Enemy] = []
 if actions % interval(1) != 0 and actions % interval(2) != 0:
  return
 for foe in enemies:
  if eligible(foe, PLAYER_DETECTION if melee else RANGED_RANGE):
   pool.append(foe)
 if pool.is_empty() and not melee:
  return
 if ranks[18] > 0 and actions % interval(1) == 0:
  if melee:
   casts[1] += 1
   special_fx("nova", at, at)
   var tuned: bool = paths[1] >= 0
   var radius: float = 138.0 if tuned and not right(1, 0) else 105.0
   var count_inside: int = 0
   for foe in enemies:
    if foe.health > 0 and at.distance_to(foe.position) <= radius:
     count_inside += 1
   for foe in enemies:
    var dist: float = at.distance_to(foe.position)
    if foe.health > 0.0 and dist <= radius:
     var damage: float = NOVA_COEFF
     if tuned:
      if right(1, 0) and dist <= 45:
       damage *= 1.55
      if right(1, 1):
       foe.shocked = maxf(foe.shocked, 1.5)
      else:
       damage *= 1.2
      if not right(1, 2) and count_inside == 1:
       damage *= 1.5
      if right(1, 2) and dist > 45:
       damage *= 1.45
      if right(1, 3):
       foe.frozen = maxf(foe.frozen, 2.0)
      elif foe.frozen > 0:
       damage *= 1.3
      if right(1, 4):
       delay_hit(foe, 0.45, 0.35 * damage, "Second Pulse", 1)
      else:
       damage *= 1.25
     hit(foe, damage, "freeze", true, 1)
     foe.brittle = 2.0
     foe.frozen = maxf(foe.frozen, 0.35 if foe.boss else 0.75)
  else:
   var cursor: Vector2 = at
   if paths[1] >= 0:
    relay(pool)
    cursor = at
   var available: Array[Enemy] = enemies.duplicate()
   for jump in (0 if paths[1] >= 0 else 4):
    var next: Enemy = null
    var limit: float = INF if jump == 0 else 92.0
    for foe in available:
     if foe.health <= 0 or (jump == 0 and foe not in pool):
      continue
     var distance: float = foe.position.distance_to(cursor)
     if distance <= limit:
      next = foe
      limit = distance
    if next == null:
     break
    if jump == 0:
     casts[1] += 1
    special_fx("arc", arc_origin(next.position) if jump == 0 else cursor, next.position)
    effects[effects.size() - 1].color = COLORS[0]
    hit(next, RELAY_COEFF, "", true, 1)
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
 living.sort_custom(func (a: Enemy, b: Enemy) -> bool:
  var cold_a: bool = melee and (a.frozen > 0.0 or a.brittle > 0.0)
  var cold_b: bool = melee and (b.frozen > 0.0 or b.brittle > 0.0)
  if cold_a != cold_b:
   return cold_a
  return a.health > b.health)
 casts[2] += 1
 if not melee:
  marked = living[0]
  mark = marked.position
  if right(2, 0):
   area(mark, 48.0, 0.42, "Fault Line", 2)
  mark_time = 0.45
  return
 var bursts: Array[Vector2] = []
 var wide: bool = fang_style == FangStyle.PACK
 var focused: bool = fang_style == FangStyle.FOCUS
 var tuned_fang: bool = paths[2] >= 0
 if tuned_fang:
  wide = not right(2, 0)
  focused = not wide
 var bites: int = mini(5 if wide else(1 if focused else 3), living.size())
 var factor: float = 0.8 if wide and bites > 3 else(1.3 if focused else 1.0)
 for index in bites:
  var focus: Enemy = living[index]
  var charged: bool = focus.frozen > 0.0
  var frozen: bool = focus.frozen > 0.0 or focus.brittle > 0.0
  focus.brittle = 0.0
  special_fx("shatter" if frozen else "fang", hero, focus.position)
  effects[effects.size() - 1].show_caption = index == 0
  var bite_power: float = (SHATTER_COEFF if frozen else FANG_COEFF) * factor
  if tuned_fang:
   if right(2, 1):
    charged = true
   else:
    bite_power *= 1.18
   if right(2, 2):
    delay_hit(focus, 0.4, bite_power * 0.3, "Second Bite", 2)
   elif frozen:
    bite_power *= 1.4
   if not right(2, 3) and living.size() == 1:
    bite_power *= 1.6
   if right(2, 3):
    delay_hit(focus, 0.2, 0.26 * bite_power, "Splinter", 2, focus.position, 56.0)
   if right(2, 4):
    focus.frozen = maxf(focus.frozen, 1.8)
   elif focus.shocked > 0:
    bite_power *= 1.35
  hit(focus, bite_power, "freeze", true, 2)
  if charged:
   special_fx("arc", hero, focus.position)
   if focus.health > 0.0:
    focus.shocked = maxf(focus.shocked, 1.6)
  if frozen:
   bursts.append(focus.position)
 var bitten: Array[Enemy] = living.slice(0, bites)
 for neighbor in enemies:
  if neighbor.health <= 0.0 or neighbor in bitten:
   continue
  for center in bursts:
   if neighbor.position.distance_to(center) <= 65.0:
    hit(neighbor, SHATTER_SPLASH_COEFF, "", true, 2, "Fang Shatter")
    feedback(neighbor.position, neighbor.last_damage, "ice_number")
    break
func area(at: Vector2, radius: float, power: float, title: String, source: int) -> void:
 special_fx("impact", at, at)
 for foe in enemies:
  if foe.health > 0.0 and foe.position.distance_to(at) <= radius:
   hit(foe, power, "", true, source, title)
func delay_hit(foe: Enemy, wait: float, power: float, title: String, source: int, at: Vector2 = Vector2.ZERO, radius: float = 0.0) -> void:
 if title in ["Afterglow", "Pressure Seal", "Bleed"]:
  for existing in pending_hits:
   if existing.target == foe and existing.title == title:
    if title != "Bleed":
     existing.wait = wait
    return
 var event: Delayed = Delayed.new()
 event.target = foe
 event.wait = wait
 event.power = power
 event.title = title
 event.source = source
 event.at = at
 event.radius = radius
 if foe != null:
  event.serial = foe.relay_serial if title == "Afterglow" else foe.serial
 pending_hits.append(event)
func update_delayed(delta: float) -> void:
 for i in range(pending_hits.size() - 1, -1, -1):
  var event: Delayed = pending_hits[i]
  var foe: Enemy = event.target
  if foe != null and (foe.health <= 0.0):
   pending_hits.remove_at(i)
   continue
  event.wait -= delta
  var triggered: bool = false
  if foe != null:
   triggered = (foe.relay_serial if event.title == "Afterglow" else foe.serial) > event.serial
  if event.wait > 0.0 and not (triggered and event.title in ["Afterglow", "Pressure Seal"]):
   continue
  pending_hits.remove_at(i)
  if event.radius > 0:
   area(event.at if foe == null else foe.position, event.radius, event.power * (0.5 if event.title == "Pressure Seal" and not triggered else 1.0), event.title, event.source)
  elif foe != null:
   var mult: float = 1.5 if triggered and event.title == "Resonance" else 1.0
   hit(foe, event.power * mult, "", true, event.source, event.title)
   if pistols:
    feedback(foe.position, foe.last_damage, "sniper_number" if event.source == 1 else "rocket_number")
   else:
    special_fx("arc", foe.position + Vector2(0, -26), foe.position)
func pulse(storm: Storm) -> void:
 var nearby: Array[Enemy] = []
 var closest: Enemy
 for foe in enemies:
  if foe.health > 0.0 and foe.position.distance_to(storm.position) <= storm_radius():
   if closest == null or foe.position.distance_to(storm.position) < closest.position.distance_to(storm.position):
    closest = foe
 if closest != null and not right(0, 0):
  storm.position = storm.origin + (storm.position.move_toward(closest.position, 16.0) - storm.origin).limit_length(storm_radius() * 0.5)
 for foe in enemies:
  if foe.health > 0 and foe.position.distance_to(storm.position) <= storm_radius():
   nearby.append(foe)
   if storm.pulses == 3 and (storm.lead == null or foe.health > storm.lead.health):
    storm.lead = foe
 for foe in nearby:
  foe.exposed = 1.0
  var power: float = primary_coefficient(STORM_COEFF)
  if nearby.size() >= 3:
   power *= 1.15 + 0.12 * attack_speed_bonus()
  var repeats: int = storm.repeats.get(foe, 0)
  if right(0, 0):
   power *= 1.0 + 0.12 * repeats
  storm.repeats[foe] = repeats + 1
  if right(0, 3) and nearby.size() == 1:
   power *= 1.45
  if right(0, 4):
   var delayed: float = power * 0.35
   power = power * 0.75 + float(storm.stored.get(foe, 0.0))
   storm.stored[foe] = delayed
  hit(foe, power, "shock", true)
  var bolt: Effect = Effect.new(foe.position - Vector2(0, 60), foe.position, COLORS[2])
  bolt.bolt_damage = foe.last_damage
  effects.append(bolt)
  if foe.health <= 0.0:
   continue
  if not right(0, 2) and storm.pulses == 3:
   foe.shocked = maxf(foe.shocked, 1.6)
  if right(0, 2) and storm.pulses == 0 and foe.shocked > 0 and random.randf() < 0.7:
   foe.frozen = maxf(foe.frozen, 0.35 if foe.boss else 1.2)
  if not right(0, 4):
   delay_hit(foe, 3.0, 0.45, "Afterglow", 0)
 if right(0, 1):
  var forks: int = 0
  for foe in enemies:
   if foe.health > 0.0 and foe not in nearby and foe.position.distance_to(storm.position) <= storm_radius() + 65.0:
    special_fx("arc", storm.position, foe.position)
    hit(foe, 0.55 * primary_coefficient(STORM_COEFF), "", true, 0, "Forked Sky")
    forks += 1
    if forks == 2:
     break
func end_storm(storm: Storm) -> void:
 if not right(0, 1) and storm.lead != null and storm.lead.position.distance_to(storm.position) <= storm_radius():
  hit(storm.lead, 1.6, "", true, 0, "Conductor")
 for foe: Enemy in storm.stored:
  hit(foe, storm.stored[foe], "", true, 0, "Rolling Thunder")
 if not right(0, 3):
  area(storm.position, storm_radius() * 1.35, 1.2, "Thunder Collapse", 0)
func arc_origin(at: Vector2) -> Vector2:
 var origin: Vector2 = hero + Vector2(28, -7)
 var best: float = - INF
 for i in mini(active_blades, blades.size()):
  var point: Vector2 = blades[i].position
  if point.distance_to(hero) < 22.0 or point.distance_to(at) < 28.0:
   continue
  var gap: float = Geometry2D.get_closest_point_to_segment(hero, point, at).distance_to(hero)
  var score: float = minf(gap, 32.0) - absf(point.distance_to(at) - 78.0) * 0.12
  if score > best:
   best = score
   origin = point
 if origin.distance_to(at) < 20.0:
  origin = at + Vector2(0, -40)
 return origin
func relay(pool: Array[Enemy]) -> void:
 casts[1] += 1
 var route: Array[Enemy] = []
 var cursor: Vector2 = hero
 var reach: float = 92.0 if right(1, 1) else 130.0
 for j in (4 if right(1, 1) else 6):
  var best: Enemy
  var limit: float = INF
  for foe in enemies:
   if (j == 0 and foe not in pool) or foe in route or foe.health <= 0:
    continue
   var score: float = - foe.health if j == 0 and right(1, 0) else cursor.distance_to(foe.position)
   if score < limit and (j == 0 or score <= reach):
    best = foe
    limit = score
  if best == null:
   break
  route.append(best)
  cursor = best.position
 if route.is_empty():
  return
 cursor = hero
 var cut: Array[Enemy] = []
 for foe in route:
  special_fx("arc", arc_origin(foe.position) if foe == route[0] else cursor, foe.position)
  effects[effects.size() - 1].color = COLORS[0]
  if right(1, 3) and foe != route[0]:
   for other in enemies:
    if other.health > 0 and other not in route and other not in cut and Geometry2D.get_closest_point_to_segment(other.position, cursor, foe.position).distance_to(other.position) <= 14.0:
     hit(other, RELAY_COEFF, "", true, 1, "Crossfire")
     cut.append(other)
  cursor = foe.position
  hit(foe, RELAY_COEFF * (1.4 if foe == route[0] and not right(1, 0) else 1.0), "", true, 1)
  if foe == route[0] and right(1, 0):
   foe.pursuit = true
  if right(1, 2):
   if foe.bleed_left == 0:
    foe.bleed_wait = 0.5
   foe.bleed_left = 3
  elif foe.shocked > 0:
   if random.randf() < 0.75:
    foe.frozen = maxf(foe.frozen, 0.35 if foe.boss else 1.0)
  else:
   foe.slow = 1.5
  if right(1, 4):
   delay_hit(foe, 0.6, 0.45, "Resonance", 1)
 if right(1, 1) and route.size() < 4:
  hit(route[0], 0.55, "", true, 1, "Rebound")
 if not right(1, 3) and route.size() == 1:
  hit(route[0], 1.0, "", true, 1, "Final Cut")
 if not right(1, 4):
  special_fx("arc", cursor, arc_origin(cursor))
  for foe in enemies:
   if foe.health > 0 and Geometry2D.get_closest_point_to_segment(foe.position, cursor, hero).distance_to(foe.position) <= 14.0:
    hit(foe, 0.5, "", true, 1, "Recall")
func land_sky() -> void:
 var targets: Array[Enemy] = []
 var edge: float = 48.0 if right(2, 1) else 78.0
 for foe in enemies:
  if foe.health > 0 and foe.position.distance_to(mark) <= edge:
   targets.append(foe)
 for foe in targets:
  var ignite: bool = foe.shocked > 0.0
  var power: float = SKYFALL_COEFF
  if right(2, 1) and foe == marked and foe.position.distance_to(mark) <= 24:
   power *= 1.75
  if not right(2, 2):
   power += 0.44 if ignite else 0.32
  hit(foe, power, "burn" if ignite else "shock", true, 2)
  if ignite:
   foe.burn_ticks = 6 if right(2, 2) else 2
   effects[effects.size() - 1].color = COLORS[3]
  elif right(2, 2):
   delay_hit(foe, 0.5, 0.4, "Embers", 2)
  if right(2, 4):
   delay_hit(foe, 2.0, 0.75, "Pressure Seal", 2, foe.position, 45.0)
 if not right(2, 4):
  delay_hit(null, 0.8, 0.95, "Seismic Echo", 2, mark, edge)
 if not right(2, 3) and targets.size() == 1:
  delay_hit(targets[0], 0.3, 1.15, "Double Impact", 2)
 if right(2, 3):
  var count_shards: int = 0
  for pass_index in 2:
   for foe in enemies:
    if foe.health > 0 and (foe in targets) == (pass_index == 1) and foe.position.distance_to(mark) <= 120.0:
     special_fx("arc", mark, foe.position)
     hit(foe, 0.6, "", true, 2, "Scatter")
     count_shards += 1
     if count_shards == 3:
      return
