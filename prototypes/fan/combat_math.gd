extends RefCounted

# Fractions, not percentage points. All caps apply after bonuses are summed.
const ARMOR_REFERENCE: float = 1000.0
const PEN_CAP: float = 0.30
const REDUCTION_CAP: float = 0.30
const DODGE_CAP: float = 0.65
const REGEN_CAP: float = 0.02

static func mastery_effect(raw: float) -> float:
	var positive: float = maxf(0.0, raw)
	var excess: float = maxf(0.0, positive - 1.0)
	return minf(positive, 1.0) + excess / (1.0 + excess)

static func armor_reduction(rating: float, penetration: float = 0.0, reference: float = ARMOR_REFERENCE) -> float:
	var ratio: float = maxf(0.0, rating) * (1.0 - clampf(penetration, 0.0, PEN_CAP)) / maxf(reference, 0.001)
	if ratio <= 1.0:
		return 0.75 * ratio
	return minf(0.999999999, 1.0 - 0.25 / ratio)

static func dodge(raw: float) -> float:
	var chance: float = clampf(raw, 0.0, 0.4)
	chance += clampf(raw - 0.4, 0.0, 0.2) * 0.5
	chance += clampf(raw - 0.6, 0.0, 0.4) * 0.25
	chance += clampf(raw - 1.0, 0.0, 0.4) * 0.125
	return minf(DODGE_CAP, chance)

static func expected_critical(chance: float, multiplier: float) -> float:
	return 1.0 + clampf(chance, 0.0, 1.0) * (maxf(1.0, multiplier) - 1.0)

static func pre_mitigation(weapon_damage: float, coefficient: float, damage_bonus: float) -> float:
	return maxf(0.0, weapon_damage) * maxf(0.0, coefficient) * maxf(0.0, 1.0 + damage_bonus)

static func mitigate(amount: float, armor: float, penetration: float, reduction: float) -> float:
	return maxf(0.0, amount) * (1.0 - armor_reduction(armor, penetration)) * (1.0 - clampf(reduction, 0.0, REDUCTION_CAP))
