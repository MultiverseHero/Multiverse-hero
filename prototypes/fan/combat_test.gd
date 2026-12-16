extends SceneTree

const Combat = preload("res://combat.gd")

func _initialize() -> void:
	var trial: Combat = Combat.new()
	trial.reset(Combat.Encounter.BOSS)
	var boss: Combat.Enemy = trial.enemies[0]
	boss.position = trial.hero + Vector2(0, -55)
	trial.sweep()
	trial.sweep()
	trial.sweep()
	assert(trial.count == 3 and trial.cascades == 0)
	trial.sweep()
	assert(trial.count == 0 and trial.cascades == 1)
	trial.random.seed = 6801
	trial.split = false
	var before: float = boss.health
	boss.shocked = 0
	trial.cascade(boss)
	var normal_damage: float = before - boss.health
	trial.random.seed = 6801
	trial.split = true
	before = boss.health
	trial.cascade(boss)
	assert(is_equal_approx(before - boss.health, normal_damage * 2.0))

	trial.reset(Combat.Encounter.MIXED)
	trial.enemies[0].position = trial.hero + Vector2(166, 0)
	assert(not trial.eligible(trial.enemies[0]))
	trial.enemies[0].position = trial.hero + Vector2(165, 0)
	assert(trial.eligible(trial.enemies[0]))
	trial.enemies[0].position = trial.hero + Vector2(0, -150)
	var primary: Combat.Enemy = trial.enemies[1]
	var alternate: Combat.Enemy = trial.enemies[2]
	primary.position = trial.hero + Vector2(-48, -30)
	alternate.position = trial.hero + Vector2(48, -30)
	trial.cascade(primary)
	assert(primary.health < primary.maximum and alternate.health < alternate.maximum)

	trial.reset(Combat.Encounter.BOSS)
	trial.style = Combat.Style.RANGED
	boss = trial.enemies[0]
	boss.position = trial.hero + Vector2(0, -60)
	for index in 19:
		trial.record_blade_strike(boss.position)
	assert(trial.count == 1 and trial.storms_cast == 1)
	assert(trial.storms[0].position == boss.position)
	before = boss.health
	trial.update_storms(0.74)
	assert(boss.health == before)
	trial.update_storms(0.01)
	assert(boss.exposed > 0 and boss.health < before and trial.count == 1)
	trial.update_storms(2.25)
	assert(trial.storms.is_empty() and trial.count == 1)
	assert(trial.blades.size() == 12)

	for active: int in [3, 12]:
		trial.reset(Combat.Encounter.BOSS)
		trial.active_blades = active
		for tick in 113:
			trial.step(1.0 / 60.0, Vector2.ZERO)
		assert((trial.storms_cast > 0) == (active == 12))

	assert(is_equal_approx(Combat.mastery_effect(1.0), 1.0))
	assert(is_equal_approx(Combat.mastery_effect(1.5), 4.0 / 3.0))
	assert(is_equal_approx(Combat.mastery_effect(2.0), 1.5))
	print("PASS fan cadence, split and boss convergence, range, anchored storm, swarm scale, Mastery Effect")
	quit()
