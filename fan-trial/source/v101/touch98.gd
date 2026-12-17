extends SceneTree
func _initialize() -> void:
	go.call_deferred()
func tap(at: Vector2) -> void:
	for down: bool in [true,false]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=at
		e.pressed=down
		root.push_input(e,true)
func go() -> void:
	var t: Node=load("res://trial.tscn").instantiate()
	root.add_child(t)
	await process_frame
	for x: int in [40,110,178,238,300,365]:
		tap(Vector2(x,68))
		print(t.title_label.text," ",t.mastery_button.text)
		await process_frame
	tap(Vector2(101,681))
	await process_frame
	assert(t.menu.visible)
	tap(t.node_center(3))
	await process_frame
	assert(t.card.visible and t.fang_button.visible)
	tap(t.fang_button.get_global_rect().get_center())
	await process_frame
	assert(t.path_panel.visible)
	tap(t.path_choices[1].get_global_rect().get_center())
	assert(t.combat.paths[0]==1)
	print(t.path_title.text, " ",t.path_choices[1].text)
	tap(Vector2(340,40))
	await process_frame
	tap(Vector2(325,101))
	await process_frame
	assert(not t.menu.visible)
	tap(Vector2(340,638))
	assert(t.running)
	for i: int in 110:
		t.input_vector=Vector2.DOWN
		t._physics_process(1.0/60)
	for i: int in 300:
		t.input_vector=Vector2.ZERO
		t._physics_process(1.0/60)
	tap(Vector2(340,638))
	await process_frame
	print(t.report_summary.text)
	assert(t.report.visible and t.report_table.get_child_count()>0)
	print("PASS")
	quit()
