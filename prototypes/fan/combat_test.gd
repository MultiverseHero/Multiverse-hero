extends SceneTree

const Combat = preload("res://combat.gd")
const CombatMath = preload("res://combat_math.gd")

func _initialize() -> void:
	test_stat_math()
	var arena: Combat = Combat.new()
	arena.reset(Combat.Encounter.ARMORED)
	assert(arena.enemies.size()==1 and arena.enemies[0].armor==1000.0)
	var origin: Vector2 = arena.enemies[0].position
	for tick in 90:
		arena.step(1.0/60.0,Vector2.ZERO)
	arena.step(0.02,Vector2.ZERO)
	assert(arena.danger.size()==5 and arena.health==300.0)
	arena.step(1.26,Vector2.ZERO)
	assert(arena.health==232.0 and arena.enemies[0].position==origin)
	arena.arena_step(1.7)
	arena.hero += Vector2.DOWN*200
	arena.arena_step(1.3)
	assert(arena.avoided==1)
	print("PASS anchored boss, telegraph, damage and avoidance")
	var dual: Combat = Combat.new()
	dual.reset(Combat.Encounter.TOUGH)
	dual.ranks[19] = 1
	dual.fang_style = Combat.FangStyle.PACK
	for target in dual.enemies:
		target.frozen = 1.0
	for n in 7:
		dual.advance_skills(dual.hero)
	assert(dual.casts[2] == 1 and dual.hits[2] == 5)
	for target in dual.enemies:
		assert(target.shocked > 0.0 and target.frozen > 0.0)
	assert(dual.fang_style == Combat.FangStyle.PACK)
	print("PASS Stormfrost dual status and single cast")
	dual.resolve_combos()
	assert(dual.blast_total > 0 and dual.hits[4] == 5)
	dual.resolve_combos()
	assert(dual.hits[4] == 5)
	var elemental: Combat = Combat.new()
	elemental.reset(Combat.Encounter.BOSS)
	elemental.ranks[3] = 1
	var subject: Combat.Enemy = elemental.enemies[0]
	elemental.cascade(subject)
	assert(subject.frozen == 0 and subject.shocked == 0 and subject.burn_ticks == 0)
	elemental.style = Combat.Style.RANGED
	elemental.ranks[19] = 1
	subject.shocked = 1.0
	elemental.mark = subject.position
	elemental.mark_time = 0.01
	elemental.step(0.02,Vector2.ZERO)
	assert(subject.burn_ticks == 4)
	elemental.step(0.51,Vector2.ZERO)
	assert(subject.burn_ticks == 3)
	assert(elemental.ledger.has("Skyfall Burn") and elemental.ledger.has("Skyfall"))
	assert(elemental.fang_style == Combat.FangStyle.BALANCED)
	print("PASS Neutral, Burn, overlap damage and duplicate prevention")
	var skills := Combat.new()
	skills.reset(Combat.Encounter.BOSS)
	skills.enemies[0].position = skills.hero + Vector2.UP*46
	for n in 14:
		skills.sweep()
		skills.record_blade_strike(skills.hero)
		skills.guard()
	assert(skills.skill_hits == 0 and skills.actions == 0 and skills.guard_time == 0.0 and skills.count == 0)
	skills.ranks[18] = 1
	var outside := Combat.Enemy.new(skills.hero+Vector2.UP*137,1000)
	skills.enemies.append(outside)
	for n in 5:
		skills.sweep()
	assert(outside.brittle > 0.0 and skills.hits[1] == 2 and skills.hits[0] == 0)
	skills.ranks[19] = 1
	skills.ranks[3] = 5
	skills.reset(Combat.Encounter.BOSS)
	var foe: Combat.Enemy = skills.enemies[0]
	foe.position = skills.hero + Vector2.UP*46
	for n in 7:
		skills.sweep()
	assert(skills.casts[0] == 1 and skills.hits[1] == 1 and skills.hits[2] == 1)
	assert(is_equal_approx(skills.skill_total, skills.totals[0]+skills.totals[1]+skills.totals[2]))
	skills.style = Combat.Style.RANGED
	skills.reset(Combat.Encounter.BOSS)
	assert(skills.actions == 0 and skills.hits[1] == 0)
	foe = skills.enemies[0]
	foe.position = skills.hero + Vector2.UP*80
	skills.enemies.append(Combat.Enemy.new(foe.position+Vector2.RIGHT*30,500))
	for n in 21:
		skills.advance_skills(foe.position)
	assert(skills.casts[1] == 2 and skills.hits[1] == 4 and skills.mark_time > 0.0)
	assert(skills.count == 0 and skills.hits[2] == 0)
	skills.step(0.46,Vector2.ZERO)
	assert(skills.hits[2] == 2 and skills.casts[2] == 1)
	skills.reset(Combat.Encounter.BOSS)
	skills.ranks.fill(0)
	skills.ranks[3] = 2
	skills.ranks[4] = 0
	for n in 30:
		skills.advance_skills(skills.hero)
	assert(skills.actions == 0 and skills.casts[1] == 0 and skills.casts[2] == 0)
	var ui := preload("res://trial.gd").new()
	ui.create_interface()
	ui.build_menu()
	ui.reset()
	ui.open_menu()
	assert(not ui.card.visible)
	for slot in 20:
		ui.pick(slot)
		assert(ui.card.visible and ui.card.position.y >= 0 and ui.card.position.y + ui.card.size.y <= 720)
		assert(not Rect2(ui.card.position,ui.card.size).has_point(ui.node_center(slot)))
	ui.pick(3)
	assert(ui.plus[3].visible and not ui.plus[0].visible)
	assert(ui.plus.size() == 20 and ui.minus.size() == 20)
	assert(ui.minus[3].disabled and ui.minus[18].disabled and ui.minus[19].disabled)
	for n in 5:
		ui.plus[3].pressed.emit()
	ui.plus[4].pressed.emit()
	assert(ui.combat.ranks[18] == 0 and ui.combat.ranks[19] == 0)
	assert(not ui.minus[3].disabled and ui.plus[6].disabled)
	for step in 4:
		ui.plus[1].pressed.emit()
		assert(ui.plus[6].disabled)
	ui.plus[1].pressed.emit()
	assert(ui.menu.visible and ui.combat.ranks[1] == 5 and not ui.plus[6].disabled)
	ui.plus[6].pressed.emit()
	assert(not ui.minus[1].disabled and ui.combat.active_blades == 7)
	ui.minus[6].pressed.emit()
	assert(not ui.minus[1].disabled and ui.combat.active_blades == 6)
	ui.menu.hide()
	ui.open_menu()
	assert(ui.draft[1] == 5)
	ui.plus[6].pressed.emit()
	ui.plus[6].pressed.emit()
	ui.minus[1].pressed.emit()
	assert(ui.warning_layer.visible and ui.combat.ranks[1] == 5 and ui.pending[6] == 0)
	ui.cancel_refund()
	assert(ui.combat.ranks[6] == 2 and ui.draft[1] == 5)
	ui.minus[1].pressed.emit()
	ui.refund_action.pressed.emit()
	assert(ui.combat.ranks[1] == 4 and ui.combat.ranks[6] == 0)
	for i in [5,7,7,7,8,9]:
		ui.plus[i].pressed.emit()
	ui.minus[3].pressed.emit()
	assert(ui.warning_layer.visible and ui.pending[8] == 1 and ui.pending[5] == 1 and ui.pending[4] == 0 and ui.pending[9] == 1)
	assert(ui.refund_action.text == "Refund 2 points")
	ui.accept_refund()
	assert(ui.combat.ranks[8] == 1 and ui.combat.ranks[9] == 1 and ui.combat.ranks[1] == 4)
	ui.pick(8)
	assert(ui.missing_points(8) == 0)
	ui.minus[7].pressed.emit()
	ui.accept_refund()
	ui.pick(8)
	assert(ui.missing_points(8) == 1 and ui.info.text.contains("Requires"))
	assert(ui.card.size.y < 170.0)
	ui.select_node(8)
	assert(not ui.card.visible)
	ui.pick(8)
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.position = Vector2(2,2)
	ui._input(click)
	assert(not ui.card.visible)
	ui.pick(3)
	assert(ui.missing_points(12) == 4)
	ui.open_stats()
	assert(ui.stats_panel.visible and ui.stat_text.text.contains("Armor Penetration"))
	assert(ui.boss_dps > 0.0 and is_equal_approx(ui.boss_dps, ui.benchmark(ui.combat.ranks)))
	ui.load_preset()
	assert(ui.combat.valid_build(ui.combat.ranks) and ui.combat.ranks[19] == 1)
	ui.pick(19)
	for slot in [3,18,19]:
		ui.pick(slot)
		ui.open_paths(slot)
		assert(ui.path_panel.visible)
		ui.choose_path(1)
		ui.path_panel.hide()
	ui.load_preset(true)
	assert(ui.combat.paths == ui.preset_paths(true))
	ui.edit_rank(19,-1)
	ui.select_style(Combat.Style.RANGED)
	assert(ui.combat.active_blades == 12 and ui.combat.ranks[19] == 1)
	for slot in [3,18,19]:
		ui.pick(slot)
		ui.open_paths(slot)
		assert(ui.path_panel.visible)
		for i in 10:
			ui.choose_path(i)
			assert(ui.path_choices[i].button_pressed and not ui.path_choices[i ^ 1].button_pressed)
		ui.path_panel.hide()
	ui.select_style(Combat.Style.MELEE)
	assert(ui.combat.ranks[19] == 0 and ui.combat.paths == ui.preset_paths(true))
	for mode in [Combat.Style.MELEE,Combat.Style.RANGED]:
		ui.combat.style = mode
		ui.load_preset()
		ui.encounter = Combat.Encounter.MIXED
		ui.reset()
		assert(ui.combat.enemies.size()==17 and ui.combat.enemies[0].elite)
		for tick in 1800:
			if ui.combat.finished():
				break
			ui.combat.step(1.0/60.0,Vector2.ZERO)
		print("ELITE mode=",mode," burst=",ui.combat.elite_burst," kills=",ui.combat.death_count," time=",ui.combat.elapsed," hp=",ui.combat.enemies[0].health)
		assert(ui.combat.elite_burst > 0.0)
		ui.running = false
		ui.refresh()
		assert(ui.report.visible and ui.report_table.get_child_count() == ui.combat.ledger.size())
		var sum_damage: float = 0.0
		var sum_hits: int = 0
		for entry: Combat.Contribution in ui.combat.ledger.values():
			sum_damage += entry.total
			sum_hits += entry.hits
		assert(is_equal_approx(sum_damage,ui.combat.basic_total+ui.combat.skill_total))
		assert(sum_hits == ui.combat.basic_hits+ui.combat.skill_hits)
		ui.sort_report()
		ui.focus_source("Kill Burst")
		ui.report_filter.pressed.emit()
		var elite_sum: float = 0.0
		for entry: Combat.Contribution in ui.combat.elite_ledger.values():
			elite_sum += entry.total
		assert(is_equal_approx(elite_sum,1450.0-ui.combat.enemies[0].health))
		print("PASS damage report mode=",mode," total=",sum_damage," elite=",elite_sum," rows=",ui.combat.ledger.size())
		ui.reset()
		assert(ui.combat.ledger.is_empty() and not ui.report.visible)
	for mode in [Combat.Style.MELEE,Combat.Style.RANGED]:
		ui.combat.style = mode
		ui.encounter = Combat.Encounter.TRAINING
		ui.reset()
		for pack in [false,true]:
			var results: Array[float] = []
			for idx in 2:
				ui.preset_buttons[idx].pressed.emit()
				assert(ui.combat.paths == ui.preset_paths(idx == 1))
				assert(ui.combat.valid_build(ui.combat.ranks) and ui.combat.active_blades == 12)
				assert(ui.combat.elapsed == 0 and ui.combat.ledger.is_empty())
				var value: float = score_paths(mode,pack,ui.combat.paths,30,ui.combat.extra_rank)
				results.append(value)
			print("RESULT mode=",mode," pack=",pack," AoE vs Boss ",results)
			assert(results[0] > results[1] if pack else results[1] > results[0])
	ui.select_pair()
	assert(ui.combat.pistols and ui.combat.pair.size() == 2)
	ui.load_preset(false)
	assert(ui.combat.extra_rank == 2)
	assert(ui.combat.ranks[18] == 1)
	ui.open_menu()
	assert(ui.extra_plus.disabled)
	ui.edit_extra(-1)
	assert(ui.combat.extra_rank == 1)
	ui.edit_extra(1)
	assert(ui.combat.extra_rank == 2)
	for slot in 20:
		ui.pick(slot)
		assert(ui.card.visible)
		if slot in [3,18,19]:
			assert(ui.fang_button.visible)
			ui.open_paths(slot)
			assert(ui.path_panel.visible and not ui.path_summary.text.contains("blades"))
			for choice in 10:
				ui.choose_path(choice)
				assert(ui.path_choices[choice].button_pressed and not ui.path_choices[choice ^ 1].button_pressed)
			ui.path_panel.hide()
		else:
			assert(not ui.fang_button.visible)
	ui.edit_rank(19,-1)
	assert(ui.combat.ranks[19] == 4)
	ui.load_preset(true)
	assert(ui.combat.ranks[18] == 5 and ui.combat.ranks[19] == 1)
	ui.menu.hide()
	ui.select_style(Combat.Style.RANGED)
	assert(not ui.combat.pistols and ui.combat.active_blades == 12)
	test_specialists()
	test_pair()
	test_extra()
	test_duo_paths()
	test_lingering_damage()
	test_effect_ranges()
	test_staff()
	ui.select_staff()
	ui.load_preset(false)
	assert(ui.combat.staff and ui.combat.valid_build(ui.combat.ranks))
	ui.open_menu()
	for slot in [3,8,18,19]:
		ui.pick(slot)
		ui.open_paths(slot)
		assert(ui.path_panel.visible and not ui.path_summary.text.contains("blades"))
		ui.choose_path(1)
		assert(ui.path_choices[1].button_pressed)
		ui.path_panel.hide()
	ui.menu.hide()
	ui.select_reaper()
	ui.load_preset(false)
	assert(ui.combat.scythe and not ui.combat.duelist)
	ui.open_menu()
	for index in 8:
		ui.open_rite(index)
		assert(ui.path_panel.visible and ui.path_title.text == ui.RITE_TITLES[index])
		ui.choose_path(1)
		assert(ui.combat.rite(index,0))
		ui.path_panel.hide()
	ui.load_preset(false)
	assert(ui.menu.visible and ui.rank_name(3) == "Bone Legion")
	ui.edit_rank(18,-1)
	ui.edit_rank(19,1)
	assert(ui.combat.ranks[18] == 4 and ui.combat.ranks[19] == 1)
	ui.menu.hide()
	ui.load_preset(true)
	assert(ui.combat.duelist and ui.combat.ranks[19] == 5)
	ui.select_style(Combat.Style.MELEE)
	assert(not ui.combat.scythe)
	test_scythe()
	ui.free()
	test_training()
	test_paths()
	var pack: Combat = Combat.new()
	pack.reset(Combat.Encounter.TOUGH)
	pack.ranks[19] = 1
	assert(pack.enemies.size() == 5)
	for target in pack.enemies:
		target.position = pack.hero + Vector2.UP * 50
		target.brittle = 1.0
	for action in 7:
		pack.advance_skills(pack.hero)
	assert(pack.casts[2] == 1 and pack.hits[2] == 5 and pack.effects.size() == 5)
	var build: Combat = Combat.new()
	assert(build.valid_build(build.ranks))
	assert(not build.valid_build(Combat.CAPS))
	build.ranks[6] = 1
	assert(not build.valid_build(build.ranks))
	for child in 20:
		var parent: int = Combat.NEED[child]
		if parent < 0:
			continue
		var plan: Array[int] = build.ranks.duplicate()
		plan.fill(0)
		var ancestor: int = parent
		while ancestor >= 0:
			plan[ancestor] = Combat.CAPS[ancestor]
			ancestor = Combat.NEED[ancestor]
		plan[child] = 1
		assert(build.valid_build(plan))
		plan[parent] -= 1
		assert(not build.valid_build(plan))
	build.ranks[1] = 5
	assert(build.valid_build(build.ranks))
	build.ranks[3] = 5
	build.ranks[7] = 1
	build.guard()
	build.take_damage(15.0)
	assert(is_equal_approx(build.health, 285.6) and build.guard_time > 0.0)
	build.ranks.fill(0)
	for strike in 30:
		build.record_blade_strike(Vector2.ZERO)
	assert(build.storms_cast == 0 and build.count == 0)
	for number in range(1, 7):
		var probe: Combat = Combat.new()
		probe.ranks[3] = 5
		probe.ranks[4] = 1

		for slot in number:
			probe.enemies.append(Combat.Enemy.new(probe.hero + Vector2.from_angle(float(slot) * 1.0) * (100.0 + slot * 21.0), 1000, slot == number - 1))
		probe.enemies.append(Combat.Enemy.new(probe.hero + Vector2(246, 0), 1000))
		probe.cascade(probe.enemies[number - 1])
		assert(probe.effects.size() == 5)
		for shard in 5:
			var ray: Vector2 = probe.effects[shard].to - probe.hero
			assert(is_equal_approx(ray.length(), 245.0))
			assert(absf(ray.angle_to(probe.enemies[shard % mini(5, number)].position - probe.hero)) < 0.06)
		assert(probe.enemies[number].health == 1000)
		if number == 1:
			assert(probe.enemies[0].health <= 951.01 and probe.enemies[0].health >= 926.49)
	var line: Combat = Combat.new()
	line.ranks[3] = 5
	line.ranks[4] = 1

	for pos: Vector2 in [Vector2(40, 0), Vector2(234, 0), Vector2(246, 0), Vector2(0, 220)]:
		line.enemies.append(Combat.Enemy.new(line.hero + pos, 1000))
	line.cascade(line.enemies[0])
	assert(line.enemies[0].health <= 970.61 and line.enemies[1].health <= 970.61)
	assert(line.enemies[2].health == 1000 and line.enemies[3].health <= 980.41)
	assert(line.effects[4].to.x > line.hero.x + 240)
	assert(line.basic_hits == 0 and line.skill_hits == 8)
	var stats: Combat = Combat.new()
	var dummy := Combat.Enemy.new(Vector2.ZERO, 3.0)
	stats.hit(dummy, 100.0)
	assert(stats.basic_total == 3.0 and stats.basic_hits == 1)
	stats.reset(Combat.Encounter.BOSS)
	assert(stats.basic_total == 0.0 and stats.basic_hits == 0)
	var sim: Combat = Combat.new()
	sim.ranks[3] = 5
	sim.ranks[4] = 1

	var center: Vector2 = sim.hero + Vector2.UP * 50
	var solo := Combat.Enemy.new(center, 1000)
	var other := Combat.Enemy.new(center + Vector2.RIGHT * 30, 1000, true)
	sim.enemies.append(solo)
	sim.enemies.append(other)
	sim.cascade(other)
	assert(solo.health <= 970.61 and other.health <= 980.41 and other.health >= 970.59)
	other.health = 0
	var hp: float = solo.health
	sim.cascade(other)
	assert(hp - solo.health >= 48.99)
	other.health = 1000
	sim.hero += Vector2.DOWN * 200
	for i in 18:
		sim.record_blade_strike(center)
	for pulse in 4:
		hp = solo.health
		var hp2: float = other.health
		sim.update_storms(0.0 if pulse == 0 else 0.75)
		assert(solo.health < hp and (other.health < hp2) == (pulse != 2))
		other.position = center + Vector2.RIGHT * (57 if pulse == 1 else 56)
	sim.update_storms(0.75)
	assert(sim.storms.is_empty() and sim.skill_hits == 17 and sim.basic_hits == 0)
	var trial: Combat = Combat.new()
	trial.ranks[3] = 5
	trial.ranks[4] = 1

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

	var before: float = boss.health
	boss.shocked = 0
	trial.cascade(boss)
	var normal_damage: float = before - boss.health
	trial.random.seed = 6801

	before = boss.health
	trial.cascade(boss)
	assert(normal_damage >= 41.64 and before - boss.health >= 41.64 and before - boss.health <= 62.48)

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
	trial.update_storms(0.0)
	assert(boss.health < before)
	before = boss.health
	trial.update_storms(0.74)
	assert(boss.health == before)
	trial.update_storms(0.01)
	assert(boss.exposed > 0 and boss.health < before and trial.count == 1)
	trial.update_storms(2.25)
	assert(trial.storms.is_empty() and trial.count == 1)
	assert(trial.blades.size() == 12)

	for active: int in [3, 6, 7, 9, 12]:
		trial.reset(Combat.Encounter.BOSS)
		trial.active_blades = active
		var required: int = 18 + 2 * maxi(0, active - 6)
		assert(trial.storm_strikes_required() == required)
		for index in required - 1:
			trial.record_blade_strike(trial.hero)
		assert(trial.storms_cast == 0 and trial.count == required - 1)
		trial.record_blade_strike(trial.hero)
		trial.record_blade_strike(trial.hero)
		assert(trial.storms_cast == 1 and trial.count == 1)

	var casts_at_six: int = 0
	for active: int in [6, 12]:
		trial.reset(Combat.Encounter.BOSS)
		trial.active_blades = active
		for tick in 480:
			trial.step(1.0 / 60.0, Vector2.ZERO)
		var strikes: int = trial.storms_cast * trial.storm_strikes_required() + trial.count
		@warning_ignore("integer_division")
		var previous_casts: int = strikes / 18
		print("Storm balance: %d blades, %d strikes, %d casts (previous threshold: %d)" %
			[active, strikes, trial.storms_cast, previous_casts])
		if active == 6:
			casts_at_six = trial.storms_cast
			assert(casts_at_six == previous_casts and casts_at_six > 0)
		else:
			assert(trial.storms_cast > casts_at_six and trial.storms_cast < previous_casts)

	assert(is_equal_approx(Combat.mastery_effect(1.0), 1.0))
	assert(is_equal_approx(Combat.mastery_effect(1.5), 4.0 / 3.0))
	assert(is_equal_approx(Combat.mastery_effect(2.0), 1.5))
	print("PASS fan cadence, adaptive split and convergence, range, anchored storm, swarm scale, Mastery Effect")
	quit()


func test_stat_math() -> void:
	assert(is_equal_approx(CombatMath.pre_mitigation(100.0, 1.5, 0.2),180.0))
	assert(is_equal_approx(CombatMath.expected_critical(0.25,2.0),1.25))
	assert(is_equal_approx(CombatMath.expected_critical(2.0,2.0),2.0))
	for pair: Vector2 in [Vector2(0,0),Vector2(1000,0.75),Vector2(2000,0.875),Vector2(5000,0.95),Vector2(25000,0.99)]:
		assert(is_equal_approx(CombatMath.armor_reduction(pair.x),pair.y))
	assert(CombatMath.armor_reduction(1e18) < 1.0)
	assert(is_equal_approx(CombatMath.mitigate(100.0,1000.0,0.2,0.0),40.0))
	assert(is_equal_approx(CombatMath.mitigate(100.0,1000.0,0.0,0.2),20.0))
	assert(is_equal_approx(CombatMath.mitigate(100.0,1000.0,1.0,0.0),47.5))
	for pair: Vector2 in [Vector2(0.4,0.4),Vector2(0.6,0.5),Vector2(1.0,0.6),Vector2(1.4,0.65),Vector2(10.0,0.65)]:
		assert(is_equal_approx(CombatMath.dodge(pair.x),pair.y))
	var model: Combat = Combat.new()
	var initial_hit: float = model.raw_damage(Combat.SWEEP_COEFF)
	var initial_skill: float = model.raw_damage(Combat.NOVA_COEFF,true)
	model.raw_mastery = 2.0
	assert(is_equal_approx(model.raw_damage(Combat.SWEEP_COEFF),initial_hit))
	assert(is_equal_approx(model.raw_damage(Combat.NOVA_COEFF,true),initial_skill))
	assert(is_equal_approx(model.max_hp(),300.0))
	model.ranks[12] = 2
	assert(is_equal_approx(model.raw_damage(Combat.SWEEP_COEFF),initial_hit*1.25))
	assert(is_equal_approx(model.raw_damage(Combat.NOVA_COEFF,true),initial_skill*1.25))
	model.ranks[0] = 1
	assert(is_equal_approx(model.raw_damage(Combat.SWEEP_COEFF),initial_hit*1.45))
	assert(is_equal_approx(model.raw_damage(Combat.NOVA_COEFF,true),initial_skill*1.25))
	model.ranks[3] = 5
	assert(is_equal_approx(model.primary_coefficient(Combat.CASCADE_COEFF),Combat.CASCADE_COEFF*2.0))
	assert(is_equal_approx(model.raw_damage(Combat.NOVA_COEFF,true),initial_skill*1.25))
	model.weapon_damage *= 2.0
	assert(is_equal_approx(model.raw_damage(Combat.NOVA_COEFF,true),initial_skill*2.5))
	model.ranks[14] = 4
	model.ranks[2] = 3
	model.ranks[9] = 5
	model.ranks[16] = 3
	model.ranks[7] = 3
	model.ranks[8] = 1
	assert(is_equal_approx(model.max_hp(),525.0))
	assert(is_equal_approx(model.armor_rating(),300.0))
	assert(is_equal_approx(model.penetration(),0.25))
	assert(is_equal_approx(model.regen_rate(),0.02))
	model.reset(Combat.Encounter.BOSS)
	model.enemies.clear()
	model.enemies.append(Combat.Enemy.new(model.hero+Vector2.UP*50.0,1000.0))
	model.guard()
	assert(is_equal_approx(model.damage_reduction(),0.30))
	var before: float = model.health
	model.take_damage(100.0,0.0,false)
	assert(is_equal_approx(before-model.health,54.25))
	assert(model.casts[3] == 1)
	model.take_damage(100.0,0.0,false)
	assert(model.casts[3] == 1)
	model.guard()
	model.take_damage(100.0,0.0,false)
	assert(model.casts[3] == 2)
	model.step(2.1,Vector2.ZERO)
	assert(model.guard_time == 0.0 and model.damage_reduction() == 0.0)
	model.ranks[9] = 0
	model.ranks[12] = 0
	model.ranks[0] = 0
	model.weapon_damage = 100.0
	var dummy: Combat.Enemy = Combat.Enemy.new(Vector2.ZERO,1000.0)
	dummy.armor = 1000.0
	model.random.seed = 6801
	var first: float = dummy.health
	model.hit(dummy,1.0)
	var without_pen: float = first-dummy.health
	dummy.health = first
	model.ranks[9] = 4
	model.random.seed = 6801
	model.hit(dummy,1.0)
	assert(is_equal_approx(first-dummy.health,without_pen*1.6))
	print("PASS unified damage, category scaling, Mastery Effect, armor, penetration, dodge, regeneration, guard")

func test_paths() -> void:
	var probe: Combat = Combat.new()
	probe.ranks[3] = 1
	probe.reset(Combat.Encounter.BOSS)
	probe.cascade(probe.enemies[0])
	assert(probe.skill_hits == 5)
	probe.style = Combat.Style.RANGED
	probe.ranks[18] = 1
	probe.ranks[19] = 1
	probe.active_blades = 12
	var runs: int = 0
	for tree in 3:
		for mask in 32:
			probe.paths = [1,17,10]
			probe.paths[tree] = mask
			for encounter in [Combat.Encounter.BOSS,Combat.Encounter.MIXED,Combat.Encounter.PACK,Combat.Encounter.ARMORED]:
				probe.reset(encounter)
				for tick in 360:
					if probe.finished():
						break
					probe.step(1.0/60.0,Vector2.ZERO)
				var total: float = 0.0
				for entry: Combat.Contribution in probe.ledger.values():
					total += entry.total
				assert(is_equal_approx(total,probe.skill_total+probe.basic_total))
				assert(probe.casts[tree] > 0)
				runs += 1
	print("PASS specialization matrix ",runs," cases and five innate rays")

func test_training() -> void:
	for mode in [Combat.Style.MELEE,Combat.Style.RANGED]:
		var sim: Combat = Combat.new()
		sim.style = mode
		sim.reset(Combat.Encounter.TRAINING)
		assert(sim.enemies.size() == 18)
		var target: Combat.Enemy = sim.enemies[0]
		for dummy in sim.enemies:
			assert(sim.hero.distance_to(dummy.position) > Combat.PLAYER_DETECTION)
		for frame in 300:
			sim.step(1.0/60.0,Vector2.ZERO)
		assert(sim.measured_time == 0 and sim.ledger.is_empty())
		sim.ranks.fill(0)
		sim.ranks[7] = 3
		sim.ranks[8] = 1
		assert(sim.valid_build(sim.ranks))
		sim.hero = Vector2(-30,155)
		for strike in 4:
			sim.sweep()
		assert(sim.guard_time > 0 and sim.cascades == 0)
		sim.guard_time = 0
		for strike in sim.storm_strikes_required():
			sim.record_blade_strike(target.position)
		assert(sim.guard_time > 0 and sim.storms_cast == 0)
		sim.hit(target,10000.0)
		assert(target.last_damage > target.maximum and target.health == target.maximum)
		for at: Vector2 in [Vector2(-30,155),Vector2(-30,630),Vector2(400,650)]:
			sim.hero = at
			var prior: float = sim.basic_total
			for frame in 1800:
				sim.step(1.0/60.0,Vector2.ZERO)
			assert(sim.basic_total > prior and not sim.finished())
		assert(target.position == Vector2(-30,105) and sim.health == sim.max_hp())
		for dummy in sim.enemies:
			assert(dummy.health == dummy.maximum)
		sim.reset(Combat.Encounter.PACK)
		assert(not sim.training and sim.basic_total == 0.0)
	print("PASS training: both modes, 90 seconds, 3 stations and reset")

func score_paths(mode: Combat.Style, pack: bool, plan: Array[int], seconds: int = 20, extra: int = 0) -> float:
	var sim: Combat = Combat.new()
	sim.style = mode
	sim.ranks = [5,5,5,5,3,5,5,3,1,5,5,0,5,3,0,0,0,0,1,1]
	sim.ranks[16 if mode == Combat.Style.MELEE else 14] = 3-extra
	sim.extra_rank = extra
	sim.active_blades = 12
	sim.paths = plan.duplicate()
	sim.collecting = false
	sim.reset(Combat.Encounter.TRAINING)
	sim.hero = Vector2(400,650) if pack else Vector2(-30,155)
	if not pack:
		sim.enemies[0].boss = true
		sim.enemies[0].armor = 200.0
	for tick in seconds*60:
		sim.step(1.0/60.0,Vector2.ZERO)
	return (sim.basic_total+sim.skill_total)/float(seconds)


func test_pair() -> void:
	var fan_sim: Combat = Combat.new()
	fan_sim.style = Combat.Style.RANGED
	fan_sim.paths = [1,0,1]
	fan_sim.active_blades = 12
	fan_sim.reset(Combat.Encounter.TRAINING)
	fan_sim.hero = Vector2(-30,155)
	for i in 12:
		fan_sim.blades[i].position = fan_sim.dock(i)
	var group: Array[Combat.Enemy] = [fan_sim.enemies[0]]
	fan_sim.relay(group)
	for fx in fan_sim.effects:
		if fx.kind == &"arc":
			assert(fx.from != fan_sim.hero and fx.to != fan_sim.hero)
	for pack in [false,true]:
		var scores: Array[float] = []
		for focus in [false,true]:
			var sim: Combat = Combat.new()
			sim.pistols = true
			sim.focused_pair = focus
			sim.style = Combat.Style.RANGED
			sim.ranks = Combat.pair_build(focus)
			sim.paths = Combat.duo_paths(focus)
			sim.extra_rank = 0 if focus else 2
			assert(sim.valid_build(sim.ranks))
			var spent: int = sim.extra_rank
			for rank in sim.ranks:
				spent += rank
			assert(spent == 60)
			sim.reset(Combat.Encounter.TRAINING)
			for tick in 90:
				sim.step(1.0/60.0,Vector2.ZERO)
			assert(sim.actions == 0)
			sim.hero = Vector2(400,650) if pack else Vector2(-30,155)
			if not pack:
				sim.enemies[0].boss = true
				sim.enemies[0].armor = 200
			for tick in 1800:
				sim.step(1.0/60.0,Vector2.ZERO)
			assert(sim.pair[0].fired > 5 and sim.pair[1].fired > 5)
			assert(sim.ledger.has("Viper") and sim.ledger.has("Titan") and sim.ledger.has("Twin Surge") == focus)
			assert(sim.pair[0].fired > sim.pair[1].fired)
			assert(sim.casts[0] == floori(sim.actions/20.0))
			var bonus_hits: int = sim.ledger["Extra Target"].hits if sim.ledger.has("Extra Target") else 0
			assert((bonus_hits > 0) == (pack and not focus))
			assert(sim.actions == sim.basic_hits - bonus_hits and sim.spirits.size() == 2)
			for i in 2:
				assert(sim.casts[i+1] == floori(float(sim.actions)/sim.summon_limit(i)))
			assert(sim.ledger.has("Phantom Sniper") and sim.ledger.has("Spectral Launcher") and sim.ledger.has("Mark & Impact"))
			var total: float = 0.0
			for entry: Combat.Contribution in sim.ledger.values():
				total += entry.total
			assert(is_equal_approx(total,sim.basic_total+sim.skill_total))
			print("RESULT sources ",sim.ledger.keys()," direct=",sim.actions," casts=",sim.casts)
			assert(sim.ledger.has("Ricochet") == (pack and not focus))
			assert(sim.storms_cast == 0 and sim.cascades == 0)
			scores.append((sim.basic_total+sim.skill_total)/30.0)
			sim.hero = Vector2(200,355)
			for tick in 480:
				sim.step(1.0/60.0,Vector2.ZERO)
			assert(sim.spirits[0].life == 0 and sim.spirits[1].life == 0 and sim.drive == 0)
			sim.reset(Combat.Encounter.TRAINING)
			assert(sim.sparks.is_empty() and sim.actions == 0)
		print("RESULT Dual Pistols pack=",pack," AoE vs Boss ",scores)
		assert(scores[0] > scores[1] if pack else scores[1] > scores[0])
	var base: Combat = Combat.new()
	base.pistols = true
	base.style = Combat.Style.RANGED
	base.reset(Combat.Encounter.TRAINING)
	base.hero = Vector2(-30,155)
	for tick in 1200:
		base.step(1.0/60.0,Vector2.ZERO)
	assert(base.actions > 35 and base.drive == 0 and base.spirits[0].fired == 0 and base.spirits[1].fired == 0)
	print("PASS pair and arc origins")

func test_extra() -> void:
	for duo in [false,true]:
		for grouped in [false,true]:
			var baseline: float = 0
			var triggers: int = 0
			for rank in 3:
				var sim: Combat = Combat.new()
				sim.style = Combat.Style.RANGED
				sim.pistols = duo
				sim.extra_rank = rank
				sim.ranks[3] = 1
				sim.ranks[18] = 1
				sim.ranks[19] = 1
				sim.reset(Combat.Encounter.TRAINING)
				sim.hero = Vector2(400,650) if grouped else Vector2(-30,155)
				for tick in 900:
					sim.step(1.0/60.0,Vector2.ZERO)
				var damage: float = sim.basic_total + sim.skill_total
				if rank == 0:
					baseline = damage
					triggers = sim.casts[0]+sim.casts[1]+sim.casts[2]
				assert(triggers == sim.casts[0]+sim.casts[1]+sim.casts[2])
				assert(sim.ledger.has("Extra Target") == (rank > 0 and grouped))
				if not grouped:
					assert(is_equal_approx(baseline,damage))
				elif rank > 0:
					assert(is_equal_approx(damage-baseline,sim.ledger["Extra Target"].total))
	var sample: Combat = Combat.new()
	sample.style = Combat.Style.RANGED
	sample.extra_rank = 2
	sample.reset(Combat.Encounter.TRAINING)
	sample.hero = Vector2(400,650)
	var first: Combat.Enemy = sample.enemies[6]
	sample.send_extras(first,first.position)
	assert(sample.echoes.size() == 2 and sample.echoes[0].target != sample.echoes[1].target)
	assert(sample.echoes[0].target != first and sample.echoes[1].target != first)
	sample.tick_extras(1.0)
	assert(sample.basic_hits == 2 and sample.actions == 0)
	print("PASS extra targets, isolated triggers, distinct targets, solo parity")

func test_duo_paths() -> void:
	var runs: int = 0
	for boss in [false,true]:
		for tree in 3:
			for mask in 32:
				var sim: Combat = Combat.new()
				sim.pistols = true
				sim.style = Combat.Style.RANGED
				sim.paths = Combat.duo_paths(boss)
				sim.paths[tree] = mask
				sim.ranks = Combat.pair_build(boss)
				sim.extra_rank = 0 if boss else 2
				sim.reset(Combat.Encounter.TRAINING)
				sim.hero = Vector2(-30,155) if boss else Vector2(400,650)
				for tick in 480:
					sim.step(1.0/60.0,Vector2.ZERO)
				assert(sim.casts[tree] > 0 and sim.spirits.size() == 2)
				var damage: float = 0
				for entry: Combat.Contribution in sim.ledger.values():
					damage += entry.total
				assert(is_equal_approx(damage,sim.basic_total+sim.skill_total))
				assert(sim.casts[0] == floori(sim.actions/20.0))
				runs += 1
	print("PASS duo paths ",runs)

func test_specialists() -> void:
	var sim: Combat = Combat.new()
	sim.pistols = true
	sim.style = Combat.Style.RANGED
	sim.reset(Combat.Encounter.TRAINING)
	sim.hero = Vector2(-30,155)
	var sniper: Combat.Wisp = sim.spirits[0]
	sniper.life = 7.0
	for tick in 89:
		sim.tick_spirits(1.0/60.0)
	assert(sniper.fired == 0 and sniper.target == sim.enemies[0])
	sim.hero = Vector2(200,355)
	sim.tick_spirits(1.0/60.0)
	assert(sniper.target == null and sniper.aim == 0.0)
	sim.hero = Vector2(-30,155)
	for tick in 89:
		sim.tick_spirits(1.0/60.0)
	assert(sniper.fired == 0)
	sim.tick_spirits(1.0/60.0)
	assert(sniper.fired == 1 and sim.sparks.size() == 1)
	var shot: Combat.Spark = sim.sparks[0]
	var first: Combat.Enemy = sim.enemies[0]
	var second: Combat.Enemy = sim.enemies[1]
	second.position = first.position + shot.direction*20
	sim.spirit_hit(shot)
	assert(sim.headshots == 1 and second.last_damage > 0)
	var main: float = first.last_damage/(sim.critical_multiplier() if first.last_crit else 1.0)
	var pierce: float = second.last_damage/(sim.critical_multiplier() if second.last_crit else 1.0)
	assert(is_equal_approx(main,3.0*pierce))
	shot.spirit = 1
	sim.enemies[2].position = first.position+Vector2(35,0)
	sim.spirit_hit(shot)
	assert(sim.crowd_blasts == 0)
	var normal: float = first.last_damage/(sim.critical_multiplier() if first.last_crit else 1.0)
	sim.enemies[3].position = first.position+Vector2(0,40)
	sim.spirit_hit(shot)
	assert(sim.crowd_blasts == 1)
	for j in 4:
		var enemy: Combat.Enemy = sim.enemies[j]
		assert(is_equal_approx(enemy.last_damage/(sim.critical_multiplier() if enemy.last_crit else 1.0),normal*1.35))
	print("PASS specialists lock, cancel, piercing and crowd threshold")

func test_dominion() -> void:
	for pack in [false,true]:
		var damage: Array[float] = []
		for mask in 4:
			var sim := Combat.new()
			sim.scythe = true
			sim.ranks = Combat.reaper_build(false)
			sim.rites = Combat.reaper_rites(false)
			sim.rites[3] = 18 + (mask & 1)
			sim.rites[4] = 16 + ((mask >> 1) & 1)
			sim.reset(Combat.Encounter.TRAINING)
			sim.hero = Vector2(400,650) if pack else Vector2(-30,155)
			for n in 4:
				sim.raise_minion(Combat.Undead.SKELETON)
				sim.raise_minion(Combat.Undead.IMP)
			assert(sim.legion.size() == [10,8,8,6][mask])
			assert(sim.command_points() == 10 and is_equal_approx(sim.army_bonus(),0.2))
			assert(is_equal_approx(sim.dominion(),0.4))
			for tick in 420:
				sim.tick_legion(1.0/60)
			assert(sim.ledger.has("Swarm Strike") == (pack and mask != 3))
			damage.append(sim.skill_total/7.0)
			sim.hero = Vector2(200,355)
			sim.tick_legion(1.0/60)
			for warrior in sim.legion:
				assert(warrior.streak == 0)
			sim.legion[3].life = 0.001
			sim.tick_legion(1.0/60)
			assert(sim.command_points() == (7 if mask & 1 else 9))
		print("RESULT Dominion pack=",pack," swarm, lord, greater, elite ",damage)
		assert(damage[0] > damage[3] if pack else damage[3] > damage[0])
	print("PASS dominion")

func test_staff() -> void:
	var sim := Combat.new()
	sim.staff = true
	sim.style = Combat.Style.RANGED
	sim.reset(Combat.Encounter.TRAINING)
	for frame in 120:
		sim.step(1.0/60,Vector2.ZERO)
	assert(sim.actions == 0)
	sim.hero = Vector2(-30,155)
	for frame in 240:
		sim.step(1.0/60,Vector2.ZERO)
	assert(sim.actions == sim.basic_hits and sim.actions > 4 and sim.skill_hits == 0)
	sim.ranks[3] = 1
	sim.ranks[18] = 1
	sim.reset(Combat.Encounter.TRAINING)
	sim.hero = Vector2(-30,155)
	for frame in 240:
		sim.step(1.0/60,Vector2.ZERO)
	assert(sim.casts[0] > 0 and sim.casts[1] > 0 and sim.blast_count == 0)
	assert(sim.casts[3] == 0 and sim.meteors.is_empty())
	sim.ranks[8] = 1
	sim.paths = Combat.staff_paths(true)
	sim.reset(Combat.Encounter.TRAINING)
	sim.hero = Vector2(-30,155)
	for frame in 400:
		sim.step(1.0/60,Vector2.ZERO)
		if sim.actions == 8:
			break
	assert(sim.meteors.size() == 1 and sim.hits[3] == 0)
	sim.fall_meteors(0.91)
	assert(sim.hits[3] == 1)
	sim.call_meteor()
	sim.reset(Combat.Encounter.TRAINING)
	assert(sim.meteors.is_empty())
	for pack in [false,true]:
		var scores: Array[float] = []
		for boss in [false,true]:
			sim.ranks = Combat.staff_build(boss)
			sim.paths = Combat.staff_paths(boss)
			assert(sim.valid_build(sim.ranks) and sim.ranks.reduce(func(a: int,b: int) -> int: return a+b,0) == 60)
			sim.reset(Combat.Encounter.TRAINING)
			sim.hero = Vector2(400,650) if pack else Vector2(-30,155)
			if not pack:
				sim.enemies[0].boss = true
				sim.enemies[0].armor = 200
			for frame in 1800:
				sim.step(1.0/60,Vector2.ZERO)
			assert(sim.actions == sim.basic_hits+sim.casts[0]+sim.casts[1])
			assert(sim.casts[1] > 0 and sim.hits[1] <= sim.casts[1]*sim.arc_limit())
			assert(sim.blast_count > 0 and sim.ledger.has("Stormbreak"))
			assert(sim.casts[3] == floori(sim.actions/8.0) and sim.ledger.has("Meteor"))
			assert(sim.hits[2] <= sim.blast_count*(12 if pack else 1))
			if pack:
				assert(sim.hits[2] > sim.blast_count and sim.hits[1] > sim.casts[1])
			var total: float = 0
			for entry: Combat.Contribution in sim.ledger.values():
				total += entry.total
			assert(is_equal_approx(total,sim.basic_total+sim.skill_total))
			scores.append(total/30)
		print("RESULT Staff pack=",pack," AoE vs Boss ",scores)
		assert(scores[0] > scores[1] if pack else scores[1] > scores[0])
	sim.paths = Combat.staff_paths(false)
	sim.paths[3] = Combat.BASE_VOLLEY
	for n in [1,2,3]:
		sim.reset(Combat.Encounter.TRAINING)
		sim.enemies.clear()
		for i in n:
			sim.enemies.append(Combat.Enemy.new(Vector2(160,i*35),100000,n == 1))
		sim.staff_target = sim.enemies[0]
		sim.call_meteor()
		assert(sim.meteors.size() == 3)
		for i in 3:
			assert(sim.meteors[i].center == sim.enemies[i % int(n)].position)
		if n == 1:
			for interval in [0.56,0.16,0.16]:
				var previous: int = sim.hits[3]
				sim.fall_meteors(float(interval))
				assert(sim.hits[3] == previous+1)
			assert(sim.hits[3] == 3 and sim.meteors.is_empty())
	sim.paths = Combat.staff_paths(false)
	sim.reset(Combat.Encounter.TRAINING)
	sim.enemies.clear()
	var boss_dummy := Combat.Enemy.new(Vector2.ZERO,100000,true)
	sim.enemies.append(boss_dummy)
	sim.staff_target = boss_dummy
	sim.call_meteor()
	assert(sim.meteors.size() == 6)
	var sites: Array[Vector2] = []
	for rock: Combat.Meteor in sim.meteors:
		assert(rock.center not in sites and rock.center != boss_dummy.position)
		assert(rock.center.distance_to(boss_dummy.position) < rock.radius*0.52)
		sites.append(rock.center)
	sim.fall_meteors(1.5)
	assert(sim.ledger["Meteor"].hits == 6 and sim.fields.size() == 6 and sim.shards_cast == 18)
	sim.fall_meteors(0.5)
	assert(sim.ledger["Molten Ground"].hits == 1)
	boss_dummy.position = Vector2(200,0)
	sim.fall_meteors(0.5)
	assert(sim.ledger["Molten Ground"].hits == 1)
	boss_dummy.position = Vector2.ZERO
	sim.fall_meteors(3.0)
	assert(sim.ledger["Molten Ground"].hits == 7 and sim.fields.is_empty())
	sim.call_meteor()
	assert(sim.meteors[0].center != sites[0])
	sim.meteors.clear()
	print("PASS staggered shower centers")
	sim.training = false
	var weak := Combat.Enemy.new(Vector2.ZERO,1)
	sim.enemies.append(weak)
	sim.enemies.append(Combat.Enemy.new(Vector2(61,0),100000))
	sim.mark_meteor(weak,0)
	sim.fall_meteors(0.56)
	assert(sim.ledger.has("Wildfire") and sim.ledger.has("Meteor Fragments"))
	sim.reset(Combat.Encounter.TRAINING)
	assert(sim.fields.is_empty() and sim.shards_cast == 0)
	print("PASS staff and fixed shower count, fragments, fields and wildfire")

func test_decree() -> void:
	var sim := Combat.new()
	sim.scythe = true
	sim.reset(Combat.Encounter.TRAINING)
	sim.hero = Vector2(-30,155)
	for i in 4:
		sim.harvest()
	assert(sim.decree_count == 0)
	sim.ranks[6] = 1
	for i in 4:
		sim.harvest()
	assert(sim.decree_target == sim.enemies[0] and sim.decree_stage == 0)
	sim.answer_decree(sim.legion[2],sim.enemies[0])
	assert(sim.decree_stage == 0)
	for tick in 210:
		sim.tick_legion(1.0/60)
	assert(sim.decree_finished == 1 and sim.ledger["Royal Decree"].hits == 1)
	assert(sim.souls == 0 and sim.legion.size() == 3)
	sim.begin_decree()
	sim.hero = Vector2(200,355)
	sim.tick_legion(1.0/60)
	assert(sim.decree_target == sim.enemies[0] and sim.decree_left > 3.4)
	for frame in 210:
		sim.tick_legion(1.0/60)
	assert(sim.decree_target == null and sim.decree_finished == 2)
	sim.hero = Vector2(-30,155)
	sim.begin_decree()
	assert(sim.decree_target != null)
	sim.hero = Vector2(400,650)
	sim.tick_legion(3.51)
	assert(sim.decree_target == null and sim.decree_finished == 2)
	sim.reset(Combat.Encounter.TRAINING)
	assert(sim.decree_count == 0 and sim.decree_finished == 0)
	print("PASS decree")

func test_legacy() -> void:
	var sim := Combat.new()
	sim.scythe = true
	sim.reset(Combat.Encounter.TRAINING)
	sim.raise_minion(Combat.Undead.IMP)
	sim.legion[3].life = 0.01
	sim.tick_legion(0.02)
	assert(sim.inherited_total == 0)
	for boss in [false,true]:
		sim.ranks = Combat.reaper_build(boss)
		sim.rites = Combat.reaper_rites(boss)
		sim.reset(Combat.Encounter.TRAINING)
		for n in 5:
			sim.raise_minion(Combat.Undead.SKELETON)
			sim.raise_minion(Combat.Undead.IMP)
		assert(sim.inherited_total == 0)
		for unit in sim.legion:
			if unit.kind >= Combat.Undead.SKELETON:
				unit.life = 0.01
				unit.position = sim.legion[0].position
		sim.tick_legion(0.02)
		assert(sim.inherited_total == 7 and sim.command_points() == 3)
		assert(sim.legion[0].inherited.size() == 3)
		for ally in sim.legion:
			assert(ally.inherited.size() <= 3)
		sim.hero = Vector2(-30,155)
		for frame in 300:
			sim.tick_legion(1.0/60)
		assert(sim.inherited_spent == 7 and sim.ledger["Soul Inheritance"].hits == 7)
		assert(sim.actions == 0 and sim.legion.size() == 3)
		sim.reset(Combat.Encounter.TRAINING)
		assert(sim.inherited_total == 0 and sim.inherited_spent == 0)
		sim.raise_minion(Combat.Undead.SKELETON)
		sim.legion[3].life = 0.01
		for frame in 370:
			sim.tick_legion(1.0/60)
		assert(sim.inherited_expired == sim.inherited_total and sim.inherited_spent == 0)
	print("PASS legacy")

func test_scythe() -> void:
	test_legacy()
	test_decree()
	test_dominion()
	var army := Combat.new()
	army.scythe = true
	army.ranks = Combat.reaper_build(false)
	army.rites = Combat.reaper_rites(false)
	army.reset(Combat.Encounter.TRAINING)
	army.hero = Vector2(-30,155)
	for n in 4:
		army.raise_minion(Combat.Undead.IMP)
	var first: Combat.Revenant = army.legion[3]
	first.position = army.enemies[0].position
	first.life = 0.01
	army.raise_minion(Combat.Undead.IMP)
	assert(first.life == 0.01)
	army.tick_legion(0.02)
	assert(army.ledger.has("Imp Burst") and not army.legion.has(first))
	army.rites = Combat.reaper_rites(true)
	army.reset(Combat.Encounter.TRAINING)
	for n in 6:
		army.raise_minion(Combat.Undead.SKELETON)
		army.raise_minion(Combat.Undead.IMP)
	assert(army.legion.size() == 6)
	army.legion[3].life = 0.3
	army.raise_minion(Combat.Undead.SKELETON)
	assert(army.legion[3].life == 12.0)
	print("PASS rites")
	var check := Combat.new()
	check.scythe = true
	check.reset(Combat.Encounter.TRAINING)
	check.hero = Vector2(-30,155)
	for frame in 600:
		check.step(1.0/60,Vector2.ZERO)
	assert(check.legion.size() == 3 and check.imp_calls == 0 and check.souls == 0)
	check.ranks[18] = 1
	check.ranks[19] = 1
	for frame in 600:
		check.step(1.0/60,Vector2.ZERO)
	assert(check.casts[1] > 0 and check.casts[2] == check.casts[1])
	check.hero = Vector2(200,355)
	for frame in 180:
		check.step(1.0/60,Vector2.ZERO)
	for ally in check.legion:
		assert(ally.target == null and ally.position.distance_to(check.hero) < 115.0)
	for pack in [false,true]:
		var results: Array[float] = []
		for focus in [false,true]:
			var sim: Combat = Combat.new()
			sim.scythe = true
			sim.duelist = focus
			sim.ranks = Combat.reaper_build(focus)
			sim.rites = Combat.reaper_rites(focus)
			assert(sim.valid_build(sim.ranks) and sim.ranks.reduce(func(a: int,b: int) -> int: return a+b,0) == 60)
			sim.reset(Combat.Encounter.TRAINING)
			for frame in 120:
				sim.step(1.0/60,Vector2.ZERO)
			assert(sim.basic_hits == 0 and sim.legion.size() == 3)
			var court: Array[Combat.Revenant] = sim.legion.duplicate()
			assert(is_equal_approx(sim.dominion(),0.12))
			for tick in 30:
				sim.step(1.0/60,Vector2.RIGHT)
			for i in 3:
				assert(court[i].position.distance_to(sim.hero) < 115.0)
			assert(court[2].position.x > sim.hero.x)
			sim.hero = Vector2(400,650) if pack else Vector2(-30,155)
			if not pack:
				sim.enemies[0].armor = 200
				sim.enemies[0].boss = true
			for frame in 1800:
				sim.step(1.0/60,Vector2.ZERO)
				assert(sim.legion.size() <= sim.army_limit() and sim.legion.size() >= 3)
				assert(sim.command_points() >= sim.legion.size() and sim.command_points() <= 10)
				assert(is_equal_approx(sim.dominion(),sim.command_points()*0.04))
			assert(sim.casts[0] == floori(sim.actions/4.0) and sim.souls == sim.actions%4)
			print("RESULT Legacy ",sim.inherited_spent,"/",sim.inherited_total)
			print("RESULT Decree ",sim.decree_finished,"/",sim.decree_count)
			assert(sim.decree_finished > 0 and sim.decree_finished <= sim.decree_count)
			assert(sim.ledger["Royal Decree"].hits <= sim.decree_finished * (1 if focus else 4))
			assert(sim.ledger.has("Bleed") and sim.ledger.has("Poison"))
			assert(sim.ledger.has("Bone Legion") and sim.ledger.has("Death Sentence" if focus else "Soul Harvest"))
			assert(sim.imp_calls > 0 and sim.imp_calls <= sim.basic_hits and sim.cascades == 0)
			for key in Combat.LEGION_NAMES:
				assert(sim.ledger.has(key))
			var damage: float = 0.0
			for entry: Combat.Contribution in sim.ledger.values():
				damage += entry.total
			assert(is_equal_approx(damage,sim.basic_total+sim.skill_total))
			results.append((sim.skill_total+sim.basic_total)/30)
			sim.hero = Vector2(200,355)
			for frame in 750:
				sim.step(1.0/60,Vector2.ZERO)
			assert(sim.legion == court and is_equal_approx(sim.dominion(),0.12))
			sim.rites.clear()
			for spawn in 10:
				sim.raise_minion(Combat.Undead.SKELETON)
				sim.raise_minion(Combat.Undead.IMP)
			assert(sim.legion.size() == 10 and is_equal_approx(sim.dominion(),0.4))
			var roster: Array[Combat.Revenant] = sim.legion.duplicate()
			var imp: Combat.Revenant = roster[9]
			var bone: Combat.Revenant = roster[7]
			imp.life = 0.25
			bone.life = 0.5
			imp.wait = 0.37
			imp.position = Vector2(41,53)
			var fx_count: int = sim.effects.size()
			sim.raise_minion(Combat.Undead.SKELETON)
			assert(bone.life == 12.0 and imp.life == 0.25)
			sim.raise_minion(Combat.Undead.IMP)
			assert(imp.life == 8.0 and imp.wait == 0.37 and imp.position == Vector2(41,53))
			assert(sim.legion == roster and sim.effects.size() == fx_count)
			sim.reset(Combat.Encounter.TRAINING)
			assert(sim.souls == 0 and sim.ledger.is_empty())
		print("RESULT Scythe pack=",pack," AoE vs Boss ",results)
		assert(results[0] > results[1] if pack else results[1] > results[0])
	print("PASS scythe")

func test_effect_ranges() -> void:
	var sim := Combat.new()
	sim.staff = true
	sim.style = Combat.Style.RANGED
	sim.paths = Combat.staff_paths(false)
	sim.ranks = Combat.staff_build(false)
	sim.reset(Combat.Encounter.TRAINING)
	sim.hero = Vector2.ZERO
	sim.enemies.clear()
	var first := Combat.Enemy.new(Vector2(160,0),100000)
	var second := Combat.Enemy.new(Vector2(210,0),100000)
	var third := Combat.Enemy.new(Vector2(302,0),100000)
	var far := Combat.Enemy.new(Vector2(395,0),100000)
	sim.enemies.assign([first,second,third,far])
	sim.tick_staff(0.1)
	assert(sim.staff_target == first and sim.staff_pool.size() == 1)
	assert(second.frozen > 0 and third.frozen == 0)
	sim.attack_timer = 0
	sim.actions = 2
	sim.tick_staff(0.1)
	assert(third.shocked > 0 and far.shocked == 0 and sim.hits[2] == 2)
	sim.paths[3] = Combat.BASE_VOLLEY | 5
	sim.call_meteor()
	assert(sim.meteors.size() == 3 and sim.meteors[2].center == first.position)
	sim.hero = Vector2(-600,0)
	sim.fall_meteors(1.0)
	assert(sim.ledger["Meteor"].hits == 3)
	sim.attack_timer = 0
	sim.tick_staff(0.1)
	assert(sim.staff_target == null and sim.actions == 3)
	sim.hero = Vector2.ZERO
	sim.staff = false
	sim.pistols = true
	assert(sim.pair_target(sim.hero,[]) == first)
	assert(sim.pair_target(first.position,[first]) == second)
	var rocket := Combat.Spark.new()
	rocket.target = first
	rocket.spirit = 1
	sim.hero = Vector2(-600,0)
	var before: int = sim.hits[2]
	sim.spirit_hit(rocket)
	assert(sim.hits[2] == before+2)
	sim.pistols = false
	sim.hero = Vector2.ZERO
	sim.paths = [1,2,1]
	before = sim.hits[1]
	sim.relay([first])
	assert(sim.hits[1] >= before+3 and far.last_damage == 0)
	sim.scythe = true
	var imp := Combat.Revenant.new()
	imp.kind = Combat.Undead.IMP
	imp.position = first.position
	before = sim.hits[0]
	sim.death_burst(imp)
	assert(sim.hits[0] == before+2 and sim.flank_target(first) == second)
	print("PASS local effect ranges")

func test_lingering_damage() -> void:
	var sim := Combat.new()
	sim.style = Combat.Style.RANGED
	sim.reset(Combat.Encounter.TRAINING)
	var foe: Combat.Enemy = sim.enemies[0]
	sim.hero = foe.position + Vector2.DOWN*40
	foe.bleed_left = 6
	foe.bleed_wait = 0.5
	foe.venom = 2
	foe.venom_ticks = 6
	foe.venom_wait = 0.5
	foe.burn_ticks = 4
	foe.burn_source = 2
	foe.burn_wait = 0.5
	sim.hero = Vector2(400,650)
	assert(not sim.eligible(foe) and sim.eligible(sim.enemies.back()))
	sim.step(1.05,Vector2.ZERO)
	assert(foe.bleed_left == 4 and foe.venom_ticks == 4 and foe.burn_ticks == 2)
	for frame in 180:
		sim.step(1.0/60,Vector2.ZERO)
	assert(sim.ledger["Bleed"].hits == 6 and sim.ledger["Poison"].hits == 6)
	assert(sim.ledger["Skyfall Burn"].hits == 4 and foe.venom == 0)
	sim.training = false
	foe.health = 0.01
	foe.bleed_left = 1
	foe.bleed_wait = 0.01
	sim.step(0.02,Vector2.ZERO)
	assert(foe.health == 0)
	print("PASS lingering damage after changing packs")
