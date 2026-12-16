extends Node2D

const Combat = preload("res://combat.gd")
const GOLD: Color = Color("#efd6a4")
const PALE: Color = Color("#e2eef1")
const BLUE: Color = Color("#7ddcf7")

var combat: Combat = Combat.new()
var encounter: Combat.Encounter = Combat.Encounter.PACK
var warning_layer: ColorRect
var refund_text: Label
var refund_action: Button
var pending: Array[int] = []
var pending_slot: int = -1
var menu: ColorRect
var draft: Array[int] = []
var cells: Array[Button] = []
const ROWS: Array[int] = [0,1,3,4,5,6,2,7,8,0,2,4,1,3,5,6,8,7]
var path_button: Button
var info: Label
var budget: Label
var chosen: int = 3
var mastery_button: Button
var plus: Array[Button] = []
var minus: Array[Button] = []
var running: bool = false
var drag_origin: Vector2
var dragging: bool = false
var input_vector: Vector2 = Vector2.ZERO
var charge_label: Label
var stats_label: Label
var ability_label: Label
var style_buttons: Array[Button] = []
var options: Array[Control] = []
var play_button: Button
var blade_selector: OptionButton
var split_button: Button

func _ready() -> void:
	create_interface()
	build_menu()
	reset()
	queue_redraw()

func make_label(at: Vector2, value: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.position = at
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label

func make_button(at: Vector2, button_size: Vector2, value: String) -> Button:
	var button: Button = Button.new()
	button.position = at
	button.size = button_size
	button.text = value
	button.focus_mode = Control.FOCUS_NONE
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color("#173143") if state == &"normal" else Color("#284e60")
		if state == &"pressed":
			box.bg_color = Color("#614b31")
		if state == &"disabled":
			box.bg_color = Color("#142532")
		box.border_color = Color("#49616b") if state != &"pressed" else GOLD
		box.set_border_width_all(1)
		box.set_corner_radius_all(7)
		box.content_margin_left = 10
		box.content_margin_right = 10
		button.add_theme_stylebox_override(state, box)
	button.add_theme_font_size_override("font_size", 14)
	add_child(button)
	return button

func create_interface() -> void:
	make_label(Vector2(16, 10), "BLADED FAN", 26, GOLD)
	make_label(Vector2(201, 19), "v57 · 62% zoom", 12, BLUE)
	var reset_button: Button = make_button(Vector2(317, 13), Vector2(67, 32), "Reset")
	reset_button.pressed.connect(reset)

	var style_group: ButtonGroup = ButtonGroup.new()
	for index in 2:
		var button: Button = make_button(Vector2(16 + index * 188, 53), Vector2(180, 35),
			"Melee  ·  Cascade" if index == 0 else "Ranged  ·  Swarm")
		button.toggle_mode = true
		button.button_group = style_group
		var selected_style: Combat.Style = Combat.Style.MELEE if index == 0 else Combat.Style.RANGED
		button.pressed.connect(select_style.bind(selected_style))
		style_buttons.append(button)
		options.append(button)

	ability_label = make_label(Vector2(16, 96), "", 13, PALE)
	charge_label = make_label(Vector2(16, 120), "", 13, BLUE)
	stats_label = make_label(Vector2(231, 120), "", 13, PALE)

	var selector: OptionButton = OptionButton.new()
	selector.position = Vector2(16, 624)
	selector.size = Vector2(147, 34)
	selector.focus_mode = Control.FOCUS_NONE
	for value: String in ["Monster Pack", "Boss", "Boss + Minions"]:
		selector.add_item(value)
	selector.item_selected.connect(select_encounter)
	add_child(selector)
	options.append(selector)

	var mastery_selector: OptionButton = OptionButton.new()
	mastery_selector.position = Vector2(174, 624)
	mastery_selector.size = Vector2(116, 34)
	mastery_selector.focus_mode = Control.FOCUS_NONE
	for value: String in ["0% Effect", "100% Effect", "200% Effect"]:
		mastery_selector.add_item(value)
	mastery_selector.item_selected.connect(select_mastery)
	add_child(mastery_selector)

	play_button = make_button(Vector2(303, 624), Vector2(81, 34), "Start")
	play_button.pressed.connect(toggle_run)
	split_button = make_button(Vector2(16, 667), Vector2(142, 29), "Cascade Split ×5")
	split_button.toggle_mode = true
	split_button.button_pressed = combat.split
	split_button.toggled.connect(func(enabled: bool) -> void:
		combat.split = enabled)
	options.append(split_button)

	blade_selector = OptionButton.new()
	blade_selector.position = Vector2(16, 667)
	blade_selector.size = Vector2(143, 29)
	blade_selector.focus_mode = Control.FOCUS_NONE
	for value: String in ["3 active blades", "6 active blades", "12 active blades"]:
		blade_selector.add_item(value)
	blade_selector.select(1)
	blade_selector.item_selected.connect(func(index: int) -> void:
		var blade_options: Array[int] = [3, 6, 12]
		combat.active_blades = blade_options[index]
		refresh())
	add_child(blade_selector)
	options.append(blade_selector)
	mastery_button = make_button(Vector2(174, 667), Vector2(210, 35), "Fan Mastery")
	mastery_button.pressed.connect(open_menu)

func select_encounter(index: int) -> void:
	match index:
		1: encounter = Combat.Encounter.BOSS
		2: encounter = Combat.Encounter.MIXED
		_: encounter = Combat.Encounter.PACK
	reset()

func select_mastery(index: int) -> void:
	combat.raw_mastery = float(index)
	refresh()

func select_style(new_style: Combat.Style) -> void:
	if running or new_style == combat.style:
		return
	combat.style = new_style
	reset()

func reset() -> void:
	running = false
	combat.reset(encounter)
	dragging = false
	input_vector = Vector2.ZERO
	refresh()
	queue_redraw()

func toggle_run() -> void:
	if combat.finished():
		reset()
	running = not running
	dragging = false
	input_vector = Vector2.ZERO
	refresh()

func refresh() -> void:
	queue_redraw()
	var melee: bool = combat.style == Combat.Style.MELEE
	for option in options:
		if option is BaseButton:
			(option as BaseButton).disabled = combat.elapsed > 0.0 and not combat.finished()
	mastery_button.disabled = combat.elapsed > 0.0 and not combat.finished()
	split_button.visible = melee
	split_button.disabled = mastery_button.disabled or combat.ranks[4] == 0
	blade_selector.disabled = mastery_button.disabled or combat.ranks[6] > 0
	if combat.ranks[6] > 0:
		blade_selector.text = "%d active blades" % combat.active_blades
	else:
		blade_selector.text = blade_selector.get_item_text(blade_selector.selected)
	blade_selector.visible = not melee
	style_buttons[0].set_pressed_no_signal(melee)
	style_buttons[1].set_pressed_no_signal(not melee)
	for index in style_buttons.size():
		var button: Button = style_buttons[index]
		if button.button_pressed:
			button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("pressed"))
		else:
			button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("normal"))
	ability_label.text = ("%s · %.1f damage" %
		["Glacial Cascade" if melee else ("Storm · R%d" % combat.storm_radius()), combat.skill_damage(40.0 if melee else 13.0)])
	charge_label.text = "%s  %d/%d   ·   Casts %d" % [
		"Sweeps" if melee else "Blade strikes", combat.count, 4 if melee else combat.storm_strikes_required(),
		combat.cascades if melee else combat.storms_cast]
	stats_label.text = "HP %d/%d · %.1fs" % [combat.health, combat.max_hp(), combat.elapsed]
	if combat.shield > 0.0:
		stats_label.text = "HP %d · Shield %d" % [combat.health, combat.shield]
	if combat.ranks[3] == 0:
		ability_label.text = "Basic attacks only"
		charge_label.text = "Unlock skill in Fan Mastery"
	if combat.finished():
		play_button.text = "Retry"
		ability_label.text += "   ·   " + ("Cleared" if combat.health > 0.0 else "Defeated")
	else:
		play_button.text = "Pause" if running else ("Resume" if combat.elapsed > 0.0 else "Start")

func _unhandled_input(event: InputEvent) -> void:
	if menu.visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and running and Rect2(0, 150, 400, 454).has_point(event.position):
			drag_origin = event.position
			dragging = true
		elif not event.pressed:
			dragging = false
			input_vector = Vector2.ZERO
	if event is InputEventMouseMotion and dragging:
		input_vector = ((event.position - drag_origin) / 31.0).limit_length()

func _physics_process(delta: float) -> void:
	if not running:
		return
	var movement: Vector2 = input_vector
	if InputMap.has_action("ui_left") and InputMap.has_action("ui_right") and InputMap.has_action("ui_up") and InputMap.has_action("ui_down"):
		movement = (movement + Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")).limit_length()
	combat.step(delta, movement)
	running = not combat.finished()
	refresh()
	queue_redraw()

func draw_blade(at: Vector2, direction: Vector2) -> void:
	var forward: Vector2 = direction.normalized()
	if forward.is_zero_approx():
		forward = Vector2.UP
	var side: Vector2 = forward.orthogonal()
	var outer: PackedVector2Array = PackedVector2Array([
		at + forward * 8, at - forward * 3 + side * 3, at - forward * 6,
		at - forward * 3 - side * 3])
	draw_colored_polygon(outer, GOLD)
	draw_line(at - forward * 4, at + forward * 6, Color("#fff0c1"), 1.0, true)

func _draw() -> void:
	if combat.blades.is_empty():
		return
	draw_rect(Rect2(0, 0, 400, 720), Color("#0c1925"))
	draw_rect(Rect2(0, 151, 400, 453), Color("#142832"))
	draw_set_transform(Vector2(76.0, 143.45), 0.0, Vector2(0.62, 0.62))
	for y in range(-10, 760, 24):
		for x in range(-137, 560, 24):
			var tone: Color = Color("#172e38") if (x + y) % 3 == 0 else Color("#19323b")
			draw_rect(Rect2(x, y, 22, 22), tone)
	for radius: float in [92.0, 100.0, 157.0, 163.0]:
		draw_arc(Vector2(200, 374), radius, 0, TAU, 80, Color("#39535a"), 1.0, true)
	var range_radius: float = combat.sweep_range() if combat.style == Combat.Style.MELEE else Combat.RANGED_RANGE
	# Draw the world-space ring without painting over the panel edges.
	for index in 80:
		var start: Vector2 = combat.hero + Vector2.from_angle(index * TAU / 80.0) * range_radius
		var end: Vector2 = combat.hero + Vector2.from_angle((index + 1) * TAU / 80.0) * range_radius
		draw_line(start, end, Color("#7ddcf752"), 1.0, true)
	if combat.style == Combat.Style.MELEE:
		draw_arc(combat.hero, Combat.PLAYER_DETECTION, 0, TAU, 96, Color("#f4c77e99"), 1.6, true)
	for storm in combat.storms:
		draw_circle(storm.position, combat.storm_radius(), Color("#7385ff62"))
		draw_arc(storm.position, combat.storm_radius(), 0, TAU, 32, BLUE, 2.0, true)
		for index in 3:
			var direction: Vector2 = Vector2.from_angle(combat.elapsed * 3 + index * TAU / 3.0)
			draw_line(storm.position + direction * 9, storm.position + direction * 52, BLUE, 2, true)
	for effect in combat.effects:
		var tint: Color = effect.color
		tint.a = clampf(effect.life * 3, 0.0, 1.0)
		if effect.bolt_damage >= 0.0:
			continue
		if effect.from == effect.to:
			draw_arc(effect.from, 13 + (0.32 - effect.life) * 145, 0, TAU, 32, tint, 4, true)
		else:
			draw_line(effect.from, effect.to, tint, 3.0, true)
			if effect.color.b > 0.9:
				for index in 5:
					var point: Vector2 = effect.from.lerp(effect.to, float(index + 1) / 5.0)
					draw_circle(point, 5.0, tint)
	for enemy in combat.enemies:
		if enemy.health <= 0.0:
			continue
		var radius: float = 21.0 if enemy.boss else 12.0
		var fill: Color = Color("#ab6777") if enemy.boss else Color("#835785")
		if enemy.frozen > 0.0:
			fill = Color("#4d91b3")
		draw_circle(enemy.position + Vector2(0, 4), radius + 3, Color("#09151a"))
		draw_circle(enemy.position, radius, fill)
		if enemy.shocked > 0.0 or enemy.exposed > 0.0:
			draw_arc(enemy.position, radius + 3, 0, TAU, 24, GOLD, 2 if enemy.shocked > 0.0 else 1, true)
		for offset: float in [-1.0, 1.0]:
			draw_circle(enemy.position + Vector2(offset * radius * 0.32, -2), radius * 0.13, GOLD)
		draw_rect(Rect2(enemy.position + Vector2(-radius, -radius - 8), Vector2(radius * 2, 4)), Color("#09151a"))
		draw_rect(Rect2(enemy.position + Vector2(-radius, -radius - 8),
			Vector2(radius * 2 * enemy.health / enemy.maximum, 4)), Color("#ef8c8a"))
	draw_circle(combat.hero + Vector2(0, 5), 16, Color("#09151a"))
	draw_circle(combat.hero, 13, GOLD)
	draw_circle(combat.hero, 11, Color("#29768a"))
	draw_arc(combat.hero, 7, PI, TAU, 16, PALE, 2.0, true)
	for index in Combat.BLADE_COUNT:
		var blade: Combat.Blade = combat.blades[index]
		var direction: Vector2 = blade.position - (combat.hero + Vector2(28, -7))
		if combat.eligible(blade.target):
			direction = blade.target.position - blade.position
		draw_blade(blade.position, direction)
	for bolt in combat.effects:
		if bolt.bolt_damage < 0.0:
			continue
		var fade: float = clampf(bolt.life / 0.32, 0.0, 1.0)
		var point: Vector2 = bolt.to
		var arc := PackedVector2Array([bolt.from, point + Vector2(-8, -36), point + Vector2(6, -39), point + Vector2(-4, -18), point + Vector2(4, -21), point])
		draw_polyline(arc, Color(0.22, 0.55, 1.0, fade * 0.65), 6.0, true)
		draw_polyline(arc, Color(1, 1, 1, fade), 2.0, true)
		draw_arc(point, 5.0 + 17.0 * (1.0 - fade), 0, TAU, 24, Color(0.6, 0.95, 1, fade), 2, true)
		var label_pos: Vector2 = point + Vector2(7, -23 - 18 * (1.0 - fade))
		var amount: String = "%.1f" % bolt.bolt_damage
		draw_string_outline(ThemeDB.fallback_font, label_pos, amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, fade))
		draw_string(ThemeDB.fallback_font, label_pos, amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.7, 1, 1, fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(0, 0, 400, 151), Color("#0c1925"))
	draw_rect(Rect2(0, 604, 400, 116), Color("#0c1925"))
	draw_line(Vector2(0, 604), Vector2(400, 604), Color("#725d45"))
	if dragging:
		draw_arc(drag_origin, 25, 0, TAU, 32, Color("#e2eef166"), 1.0, true)
		draw_circle(drag_origin + input_vector * 24, 8, Color("#e2eef199"))

	if not running and combat.elapsed > 0.0:
		draw_report()

func draw_report() -> void:
	var total: float = combat.basic_total + combat.skill_total
	var share: float = combat.skill_total / maxf(total, 0.001)
	var melee: bool = combat.style == Combat.Style.MELEE
	var casts: int = combat.cascades if melee else combat.storms_cast
	var font: Font = ThemeDB.fallback_font
	draw_rect(Rect2(0, 151, 400, 453), Color("#06121b99"))
	draw_rect(Rect2(23, 240, 354, 275), Color("#0c1c29fa"))
	draw_rect(Rect2(23, 240, 354, 275), Color("#416170"), false, 1.0)
	draw_string(font, Vector2(44, 272), "Combat report", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PALE)
	draw_string(font, Vector2(250, 272), "%.1f s" % combat.elapsed, HORIZONTAL_ALIGNMENT_RIGHT, 104, 14, PALE)
	draw_string(font, Vector2(44, 315), "%.1f DPS" % (total / combat.elapsed), HORIZONTAL_ALIGNMENT_LEFT, -1, 23, GOLD)
	draw_string(font, Vector2(191, 314), "%.1f damage" % total, HORIZONTAL_ALIGNMENT_RIGHT, 163, 15, PALE)
	draw_rect(Rect2(44, 335, 310, 8), GOLD)
	draw_rect(Rect2(354 - 310 * share, 335, 310 * share, 8), BLUE)
	for i in 2:
		var source: String = ("Sweep" if melee else "Blade Swarm") if i == 0 else ("Glacial Cascade" if melee else "Lightning Storm")
		var hits: int = combat.basic_hits if i == 0 else combat.skill_hits
		var amount: float = combat.basic_total if i == 0 else combat.skill_total
		var y: float = 376.0 + i * 36.0
		draw_string(font, Vector2(44, y), source, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GOLD if i == 0 else BLUE)
		draw_string(font, Vector2(174, y), "%d hits" % hits, HORIZONTAL_ALIGNMENT_RIGHT, 79, 13, PALE)
		draw_string(font, Vector2(256, y), "%.1f" % amount, HORIZONTAL_ALIGNMENT_RIGHT, 98, 14, PALE)
	draw_line(Vector2(44, 434), Vector2(354, 434), Color("#385566"))
	draw_string(font, Vector2(44, 464), "%d casts    ·    %.1f%% skill damage" % [casts, share * 100.0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, BLUE)
	draw_string(font, Vector2(44, 492), "Damage excludes overkill", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#a6bdc9"))

const LEFT: Array[String] = ["Steel Arc","Quick Wrist","Folded Guard","Glacial Cascade","Splintering Cascade","Frost Pressure","Wide Arc","Braced Pivot","Frost Guard"]
const RIGHT: Array[String] = ["Honed Edge","Gale","Slipstream","Lightning Storm","Storm Reach","Conductivity","Swarm Training","Storm Shelter","Static Guard"]
const BOTH: Array[String] = ["Tempered Steel","Keen Eye","Light Step","Full Bloom","Precision","Endurance","Moving Guard","Renewal","Second Breath"]
const M: Array[String] = ["+8% sweep damage","+6% sweep speed","+10 HP and 3% damage reduction","Every 4 sweeps, then +10% base per rank","5 piercing rays, then +3 width per rank","+10% freeze duration","+5 sweep radius","12 shield for 2s per cast","Shield break hits nearby foes for 25"]
const R: Array[String] = ["+8% blade damage","−0.045s blade recovery","+25 blade flight speed","18–30 hits, then +10% base per rank","56 radius, then +6 per extra rank","+3% Shock chance on exposed targets","Active blades by rank  7 / 8 / 9 / 10 / 12","12 shield for 2s per cast","Shield break arcs to one target for 25"]
const B: Array[String] = ["+1 flat damage per hit","+2% critical chance","+6 movement speed","+5% damage","+0.10 critical multiplier","+15 max HP","+3% dodge chance","+1 HP per second","Dodge heals 20 HP every 5s"]

func menu_button(x: float, y: float, w: float, title: String) -> Button:
	var btn: Button = make_button(Vector2(x,y), Vector2(w,38),title)
	btn.reparent(menu,false)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var skin: StyleBox = btn.get_theme_stylebox(state)
		skin.content_margin_left = 1
		skin.content_margin_right = 1
	btn.add_theme_font_size_override("font_size",12)
	return btn

func menu_label(x: float, y: float, title: String, tint: Color) -> Label:
	var line: Label = make_label(Vector2(x,y),title,13,tint)
	line.reparent(menu,false)
	return line

func build_menu() -> void:
	menu = ColorRect.new()
	menu.size = Vector2(400,720)
	menu.color = Color("#0c1925")
	add_child(menu)
	menu.hide()
	budget = menu_label(16,19,"",GOLD)
	menu_button(307,9,78,"Close").pressed.connect(func() -> void: menu.hide())
	menu_label(16,56,"STYLE",BLUE)
	menu_label(207,56,"SHARED",GOLD)
	for i in 18:
		var x: float = 14.0 if i < 9 else 214.0
		var y: float = 79.0 + 49.0 * ROWS[i]
		var dec: Button = menu_button(x,y,34,"−")
		var btn: Button = menu_button(x+35,y,114,"")
		var inc: Button = menu_button(x+150,y,34,"+")
		for step_button: Button in [dec,inc]:
			step_button.add_theme_font_size_override("font_size",18)
			step_button.size = Vector2(34,44)
		btn.size = Vector2(114,44)
		btn.clip_text = true
		dec.pressed.connect(edit_rank.bind(i,-1))
		inc.pressed.connect(edit_rank.bind(i,1))
		minus.append(dec)
		plus.append(inc)
		btn.toggle_mode = true
		btn.pressed.connect(pick.bind(i))
		cells.append(btn)
	info = menu_label(16,526,"",PALE)
	info.add_theme_constant_override("line_spacing",5)
	menu.draw.connect(draw_paths)
	path_button = menu_button(12,616,376,"")
	path_button.pressed.connect(go_to_requirement)
	menu_button(12,661,376,"Refund All").pressed.connect(func() -> void:
		draft.fill(0)
		apply_build()
		pick(chosen))

	warning_layer = ColorRect.new()
	warning_layer.size = Vector2(400,720)
	warning_layer.color = Color("#020810e8")
	warning_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	menu.add_child(warning_layer)
	var panel := ColorRect.new()
	panel.position = Vector2(15,165)
	panel.size = Vector2(370,390)
	panel.color = Color("#122839")
	warning_layer.add_child(panel)
	var heading: Label = menu_label(34,190,"Reset dependent nodes?",GOLD)
	heading.reparent(warning_layer,false)
	heading.add_theme_font_size_override("font_size",20)
	refund_text = menu_label(34,235,"",PALE)
	refund_text.reparent(warning_layer,false)
	refund_text.add_theme_font_size_override("font_size",15)
	refund_text.add_theme_constant_override("line_spacing",6)
	var cancel: Button = menu_button(34,487,142,"Cancel")
	cancel.reparent(warning_layer,false)
	cancel.pressed.connect(cancel_refund)
	refund_action = menu_button(184,487,181,"Refund")
	refund_action.reparent(warning_layer,false)
	refund_action.pressed.connect(accept_refund)
	warning_layer.hide()

func rank_name(slot: int) -> String:
	if slot >= 9:
		return BOTH[slot-9]
	return LEFT[slot] if combat.style == Combat.Style.MELEE else RIGHT[slot]

func cancel_refund() -> void:
	pending = []
	pending_slot = -1
	warning_layer.hide()

func accept_refund() -> void:
	if pending_slot < 0 or not combat.valid_build(pending):
		return
	var slot: int = pending_slot
	draft = pending.duplicate()
	cancel_refund()
	apply_build()
	pick(slot)

func open_menu() -> void:
	draft = combat.ranks.duplicate()
	menu.show()
	pick(chosen)

func allowed(slot: int, change: int) -> bool:
	var plan: Array[int] = draft.duplicate()
	plan[slot] += change
	return combat.valid_build(plan)

func edit_rank(slot: int, change: int) -> void:
	if warning_layer.visible:
		return
	if change == -1 and draft[slot] > 0 and not allowed(slot,change):
		pending = draft.duplicate()
		pending_slot = slot
		pending[slot] -= 1
		var changed: bool = true
		while changed:
			changed = false
			for i in pending.size():
				var parent: int = Combat.NEED[i]
				if pending[i] > 0 and parent >= 0 and pending[parent] < Combat.CAPS[Combat.NEED[i]]:
					pending[i] = 0
					changed = true
		var points: int = 1
		var lines: String = "%s   %d → %d\nBelow required rank %d. Resets:\n" % [rank_name(slot),draft[slot],pending[slot],draft[slot]]
		for i in pending.size():
			if i != slot and draft[i] != pending[i]:
				points += draft[i]
				lines += "\n%s   %d → 0" % [rank_name(i),draft[i]]
		refund_text.text = lines
		refund_action.text = "Refund %d points" % points
		warning_layer.show()
		return
	if allowed(slot,change):
		draft[slot] += change
		apply_build()
		pick(slot)

func missing_points(slot: int) -> int:
	var parent: int = Combat.NEED[slot]
	var missing: int = 0
	while parent >= 0:
		missing += Combat.CAPS[parent] - draft[parent]
		parent = Combat.NEED[parent]
	return missing

func go_to_requirement() -> void:
	var parent: int = Combat.NEED[chosen]
	if parent >= 0:
		pick(parent)

func draw_paths() -> void:
	if draft.size() != 18:
		return
	for slot in 18:
		var parent: int = Combat.NEED[slot]
		if parent < 0:
			continue
		var x: float = 14.0 if slot < 9 else 214.0
		var y: float = 101.0 + 49.0 * ROWS[slot]
		var start: float = 101.0 + 49.0 * ROWS[parent]
		var active: bool = slot == chosen or parent == chosen
		var tint: Color = GOLD if missing_points(slot) == 0 else Color("#657e8e")
		if active:
			tint = BLUE
		menu.draw_polyline(PackedVector2Array([Vector2(x,start),Vector2(x-10,start),Vector2(x-10,y),Vector2(x-4,y)]),tint,2.0 if active else 1.0,true)
		menu.draw_colored_polygon(PackedVector2Array([Vector2(x-1,y),Vector2(x-6,y-4),Vector2(x-6,y+4)]),tint)

func pick(slot: int) -> void:
	chosen = slot
	var melee: bool = combat.style == Combat.Style.MELEE
	var names: Array[String] = LEFT if melee else RIGHT
	var left: int = 60
	for i in 18:
		left -= draft[i]
		var title: String = names[i] if i < 9 else BOTH[i-9]
		minus[i].disabled = draft[i] == 0
		plus[i].disabled = not allowed(i,1)
		cells[i].add_theme_font_size_override("font_size",10 if title.length() > 16 else 12)
		cells[i].text = "%s\n%d / %d" % [title,draft[i],Combat.CAPS[i]]
		cells[i].set_pressed_no_signal(i == slot)
		var locked: bool = Combat.NEED[i] >= 0 and draft[Combat.NEED[i]] < Combat.CAPS[Combat.NEED[i]]
		cells[i].add_theme_color_override("font_color",Color("#8495a3") if locked else (GOLD if draft[i] > 0 else PALE))
	budget.text = "%s Mastery   ·   %d / 60 free" % ["Melee" if melee else "Ranged",left]
	if slot < 9:
		info.text = "%s Melee   %s\n%s\n%s Ranged   %s\n%s" % ["▶" if melee else "  ",LEFT[slot],M[slot],"  " if melee else "▶",RIGHT[slot],R[slot]]
	else:
		info.text = "Shared   ·   %s\n%s\nApplies to both styles." % [BOTH[slot-9],B[slot-9]]
	var dep: int = Combat.NEED[slot]
	menu.queue_redraw()
	path_button.visible = dep >= 0
	if dep >= 0:
		var missing: int = missing_points(slot)
		var state: String = "Unlocked" if missing == 0 else ("Need %d more" % missing)
		path_button.text = "%s   ·   View %s  %d/%d" % [state,rank_name(dep),draft[dep],Combat.CAPS[dep]]


func apply_build() -> void:
	if not combat.valid_build(draft):
		return
	combat.ranks = draft.duplicate()
	combat.split = draft[4] > 0
	split_button.set_pressed_no_signal(combat.split)
	var counts: Array[int] = [7,8,9,10,12]
	var manual: Array[int] = [3,6,12]
	combat.active_blades = counts[draft[6]-1] if draft[6] > 0 else manual[blade_selector.selected]
	reset()
