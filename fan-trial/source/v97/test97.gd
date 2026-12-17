extends SceneTree
func _initialize() -> void:
	_test.call_deferred()

func _test() -> void:
	var trial: Node = load("res://trial.tscn").instantiate()
	root.add_child(trial)
	await process_frame
	assert(trial.claw_mode)
	for i: int in 5:
		trial._leave_claws(i)
		await process_frame
		print(i," ",trial.title_label.text)
		assert(trial.combat!=trial.claws)
		trial.claw_tab.pressed.emit()
		assert(trial.claw_mode)
		await process_frame
	trial._open_claws()
	await process_frame
	print("mastery ",trial.claw_sheet.size,trial.claw_rows[0].size,trial.claw_note.size)
	trial.claw_minus[3].pressed.emit()
	assert(trial.claw_draft[3]==10)
	trial.claw_minus[3].pressed.emit()
	assert(trial.claw_draft[3]==9 and trial.claw_draft[4]==0 and trial.claw_draft[5]==0)
	trial._refund_claw()
	trial.claw_plus[0].pressed.emit()
	trial._apply_claws()
	assert(trial.claws.points[0]==1)
	for mode: bool in [false,true]:
		trial._claw_preset(mode)
		trial.claw_go.pressed.emit()
		for i: int in 1200:
			trial._physics_process(1.0/60)
			if not trial.running:break
		print(trial.claw_stats.text)
		assert(trial.claws.finished() and trial.claws.health>0)
		trial._claw_report()
		await process_frame
		trial._claw_report()
		assert(not trial._show_breakdown)
		trial.claw_go.pressed.emit()
		assert(trial.running and trial.claws.elapsed==0)
		trial._reset_claws()
	var c: RefCounted = trial.claws
	c.reset(1)
	c.enemies[0].stun=20.0
	for i: int in 125:c.step(1.0/60,Vector2.ZERO)
	var hp: float = c.enemies[0].health
	var strikes: int = c.swings
	c.hero=Vector2(480,690)
	for i: int in 360:c.step(1.0/60,Vector2.ZERO)
	assert(c.swings==strikes and c.enemies[0].health<hp and c.wounds.is_empty())
	assert(c.enemies[0].venom==0 and c.enemies[0].bleed_left==0)
	print("PASS")
	quit()
