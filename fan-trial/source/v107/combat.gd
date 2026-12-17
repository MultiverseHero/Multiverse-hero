extends "res://original.gd"

const WOUND_STEP: float = 0.02
const WOUND_CAP: int = 5
var wounds: Dictionary[Enemy, int] = {}
var active_bonus: float = 0.0

func reset(encounter: Encounter) -> void:
	wounds.clear()
	active_bonus = 0.0
	super.reset(encounter)

func damage_bonus(from_skill: bool = false) -> float:
	return super.damage_bonus(from_skill) + active_bonus

func hit(enemy: Enemy, coefficient: float, ailment: StringName = &"", from_skill: bool = false, source: int = 0, effect_name: String = "", extra_crit: float = 0.0, staff_bonus: float = 0.0) -> void:
	var previous: float = active_bonus
	active_bonus = 0.0
	if enemy.boss and enemy.health > 0.0:
		var stacks: int = wounds.get(enemy, 0)
		if effect_name == "Bleed":
			stacks = mini(stacks + 1, WOUND_CAP)
			wounds[enemy] = stacks
		if enemy.bleed_left > 0 or effect_name == "Bleed":
			active_bonus = WOUND_STEP * stacks
	super.hit(enemy, coefficient, ailment, from_skill, source, effect_name, extra_crit, staff_bonus)
	active_bonus = previous
	if enemy.bleed_left <= 0 or enemy.health <= 0.0:
		wounds.erase(enemy)
