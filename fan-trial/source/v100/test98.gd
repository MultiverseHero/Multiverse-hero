extends SceneTree
func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var t: Node = load("res://trial.tscn").instantiate()
	root.add_child(t)
	await process_frame
	var buttons: Array = [t.style_buttons[0],t.style_buttons[1],t.pair_button,t.reap_button,t.staff_button,t.claw_tab]
	var panel: Node = t.menu
	var report: Node = t.report
	var stats: Node = t.stats_panel
	for btn: Button in buttons:
		btn.pressed.emit()
		await process_frame
		assert(t.menu==panel and t.stats_panel==stats and t.report==report)
		for boss: bool in [false,true]:
			t.load_preset(boss)
			var g: RefCounted = t.combat
			print(btn.text," ",boss," ",t.boss_dps)
			assert(g.training and g.enemies.size()==13 and g.enemies[0].boss)
			for i: int in 12:
				assert(g.enemies[i+1].position==Vector2(140+40*(i%4),610+40*floori(i/4.0)))
			for frame: int in 90:
				g.step(1.0/60,Vector2.ZERO)
			assert(g.basic_hits+g.skill_hits==0)
			g.hero=Vector2(200,165 if boss else 570)
			for frame: int in 720:
				g.step(1.0/60,Vector2.ZERO)
			assert(g.basic_total+g.skill_total>0)
			if boss:
				for i: int in 12:
					assert(g.enemies[i+1].last_damage==0)
			else:
				assert(g.enemies[0].last_damage==0)
			t.refresh()
			assert(t.report.visible and t.report_table.get_child_count()>0)
			await process_frame
			t.reset()
			t.open_stats()
			assert(t.stats_panel.visible)
			t.stats_panel.hide()
			t.open_menu()
			assert(t.menu.visible and t.cells.size()==20)
			t.pick(3)
			t.open_paths(3)
			await process_frame
			t.path_panel.hide()
			t.menu.hide()
	t.load_preset(false)
	t.open_menu()
	for i: int in 20:
		t.pick(i)
		assert(t.info.text.begins_with(t.rank_name(i)))
	for slot: int in [3,18,19]:
		t.load_preset(slot==19)
		t.pick(slot)
		t.open_paths(slot)
		assert(t.path_panel.visible)
		for i: int in [1,3,5,7,9]:
			t.choose_path(i)
		assert(t.combat.paths[t.path_index]==31)
		t.path_panel.hide()
	t.load_preset(false)
	t.edit_rank(3,-1)
	assert(t.warning_layer.visible)
	t.accept_refund()
	assert(t.combat.ranks[3]==9 and t.combat.ranks[18]==0 and t.combat.ranks[5]==0)
	t.edit_rank(3,1)
	assert(t.combat.ranks[3]==10)
	print("PASS")
	quit()
