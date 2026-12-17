extends "res://original_trial.gd"

func draw_fiend(foe: Combat.Enemy) -> void:
	super.draw_fiend(foe)
	if foe.boss and foe.health > 0.0 and foe.bleed_left > 0:
		var stacks: int = combat.wounds.get(foe, 0)
		if stacks > 0:
			var label: String = "Bleed  +%d%% DMG" % (2 * stacks)
			var at: Vector2 = foe.position + Vector2(-53, 46)
			draw_rect(Rect2(at - Vector2(2, 12), Vector2(110, 16)), Color("#200e19"))
			draw_string(ThemeDB.fallback_font, at, label, HORIZONTAL_ALIGNMENT_CENTER, 106, 11, Color("#ff93a4"))

const Talons = preload("res://claws.gd")
var claws: Talons = Talons.new()
var old_combat: Combat
var claw_mode: bool = false
var claw_tab: Button
var old_tabs: Array[Button] = []
var previous_ui: Array[CanvasItem] = []
var claw_ui: Control
var claw_sheet: ColorRect
var claw_go: Button
var claw_options: Array[Button] = []
var claw_encounter: Combat.Encounter = Combat.Encounter.PACK
var claw_map: Button
var claw_note: Label
var claw_rows: Array[Button] = []
var claw_plus: Array[Button] = []
var claw_minus: Array[Button] = []
var claw_balance: Label
var claw_pending: int = -1
var claw_refund: Button
var claw_draft: Array[int] = []
var claw_stats: Label
var claw_build: Label

func _ready() -> void:
	super._ready()
	old_combat = combat
	old_tabs.assign([style_buttons[0], style_buttons[1], pair_button, reap_button, staff_button])
	for item: Node in get_children():
		if item is Button and item.text.ends_with("· Stats"):
			item.text = "V97 · Stats"
	for i: int in 5:
		var tab: Button = old_tabs[i]
		tab.position.x = [5,75,153,213,273][i]
		tab.add_theme_font_size_override("font_size", 10)
		_trim_tab(tab)
		tab.custom_minimum_size = Vector2.ZERO
		tab.size.x = [68,76,58,58,58][i]
	claw_tab = make_button(Vector2(333,53), Vector2(62,35), "Claws")
	_trim_tab(claw_tab)
	claw_tab.pressed.connect(_equip_claws)
	claw_ui = Control.new()
	claw_ui.size = Vector2(400,720)
	claw_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(claw_ui)
	claw_ui.hide()
	_build_claw_ui()
	_equip_claws()

func _claw_button(parent: Control, x: int, y: int, w: int, caption: String, action: Callable) -> Button:
	var b: Button = make_button(Vector2(x,y), Vector2(w,35), caption)
	b.reparent(parent,false)
	b.add_theme_font_size_override("font_size",12)
	b.pressed.connect(action)
	return b

func _claw_label(parent: Control, x: int, y: int, caption: String, px: int, tint: Color) -> Label:
	var l: Label = make_label(Vector2(x,y),caption,px,tint)
	l.reparent(parent,false)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build_claw_ui() -> void:
	_claw_label(claw_ui,14,10,"CLAWS",23,GOLD)
	_claw_label(claw_ui,125,18,"V97",12,JADE)
	_claw_button(claw_ui,311,11,80,"Reset",_reset_claws)
	_claw_button(claw_ui,201,11,104,"Damage",_claw_report)
	for i: int in 5:
		var tab: Button = _claw_button(claw_ui,[5,75,153,213,273][i],53,62,old_tabs[i].text,_leave_claws.bind(i))
		tab.add_theme_font_size_override("font_size",10)
		_trim_tab(tab)
		tab.size.x = [68,76,58,58,58][i]
		claw_options.append(tab)
	var selected: Button = _claw_button(claw_ui,333,53,62,"Claws",func() -> void: pass)
	_trim_tab(selected)
	selected.toggle_mode = true
	selected.button_pressed = true
	claw_stats = _claw_label(claw_ui,14,92,"",13,Color("#e7f3f9"))
	claw_build = _claw_label(claw_ui,14,117,"",12,JADE)
	claw_map = _claw_button(claw_ui,10,620,180,"Pack",_next_claw_map)
	claw_options.append(claw_map)
	claw_go = _claw_button(claw_ui,198,620,193,"Start",toggle_run)
	claw_options.append(_claw_button(claw_ui,10,666,179,"Claw Mastery",_open_claws))
	claw_options.append(_claw_button(claw_ui,197,666,93,"AoE",_claw_preset.bind(false)))
	claw_options.append(_claw_button(claw_ui,298,666,93,"Boss",_claw_preset.bind(true)))
	claw_sheet = ColorRect.new()
	claw_sheet.z_index = 5
	claw_ui.add_child(claw_sheet)
	claw_sheet.color = Color("#0b1b29")
	claw_sheet.position = Vector2(6,64)
	claw_sheet.size = Vector2(388,595)
	claw_sheet.hide()
	claw_balance = _claw_label(claw_sheet,12,9,"",16,GOLD)
	for i: int in 9:
		var y: int = 49 + 44*i + 9*floori(i/3.0)
		claw_rows.append(_claw_button(claw_sheet,12,y,258,"",_claw_hint.bind(i)))
		claw_minus.append(_claw_button(claw_sheet,277,y,45,"−",_edit_claw.bind(i,-1)))
		claw_plus.append(_claw_button(claw_sheet,329,y,45,"+",_edit_claw.bind(i,1)))
	claw_note = _claw_label(claw_sheet,14,473,"",12,JADE)
	claw_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	claw_note.size = Vector2(358,65)
	claw_refund = _claw_button(claw_sheet,12,548,116,"Refund All",_refund_claw)
	_claw_button(claw_sheet,135,548,108,"Cancel",claw_sheet.hide)
	_claw_button(claw_sheet,251,548,123,"Apply",_apply_claws)

func _equip_claws() -> void:
	if running or claw_mode:
		return
	previous_ui.clear()
	for child: Node in get_children():
		if child is CanvasItem and child.visible and not child is SubViewport and child != claw_ui:
			previous_ui.append(child)
			child.hide()
	claw_mode = true
	combat = claws
	claw_ui.show()
	_reset_claws()

func _leave_claws(index: int) -> void:
	if running or claw_sheet.visible:
		return
	claw_mode = false
	claw_ui.hide()
	combat = old_combat
	for item: CanvasItem in previous_ui:
		item.show()
	reset()
	old_tabs[index].pressed.emit()
	refresh()
	queue_redraw()

func _claw_preset(single: bool) -> void:
	claws.preset(single)
	claw_encounter = Combat.Encounter.BOSS if single else Combat.Encounter.PACK
	_reset_claws()

func _next_claw_map() -> void:
	var modes: Array[Combat.Encounter] = [Combat.Encounter.PACK, Combat.Encounter.BOSS, Combat.Encounter.ARMORED, Combat.Encounter.TRAINING, Combat.Encounter.MIXED]
	claw_encounter = modes[(modes.find(claw_encounter)+1)%modes.size()]
	_reset_claws()

func _reset_claws() -> void:
	running = false
	dragging = false
	input_vector = Vector2.ZERO
	claw_sheet.hide()
	claws.reset(claw_encounter)
	claw_map.text = ["Pack · 16","Boss","Elite + Pack","Tough","Armored Boss","Training"][claw_encounter] + "  ›"
	refresh()
	queue_redraw()

func _claw_report() -> void:
	var was_open: bool = _show_breakdown
	running = false
	dragging = false
	input_vector = Vector2.ZERO
	refresh()
	claw_sheet.hide()
	claw_stats.text = "Hits %d    Finishers %d    %.1fs" % [claws.swings,claws.finishers,claws.elapsed]
	claw_build.text = ""
	_show_breakdown = not was_open
	if was_open:
		refresh_counters()
	queue_redraw()

var _show_breakdown: bool = false

func refresh() -> void:
	if not claw_mode:
		super.refresh()
		if is_instance_valid(claw_tab):
			claw_tab.disabled = running
		return
	_show_breakdown = false
	for b: Button in claw_options:
		b.disabled = running
	claw_go.text = "Pause" if running else ("Restart" if claws.finished() else ("Resume" if claws.elapsed>0 else "Start"))
	refresh_counters()
	queue_redraw()

func refresh_counters() -> void:
	if not claw_mode:
		super.refresh_counters()
		return
	var result: String = "Defeated" if claws.health <= 0 else ("Cleared" if claws.finished() else "Combo %d/6" % claws.chain)
	claw_stats.text = "%s     HP %.0f     %.1fs     %.1f DPS" % [result, claws.health, claws.elapsed, (claws.basic_total+claws.skill_total)/maxf(0.01,claws.measured_time)]
	var spec: String = "Boss" if claws.points[8]>0 else ("AoE" if claws.points[4]>0 else "Custom")
	claw_build.text = "%s   ·   Crit %.0f%%   ·   Finishers %d   ·   Crit adds 2" % [spec,claws.critical_chance()*100,claws.finishers]

func toggle_run() -> void:
	if not claw_mode:
		super.toggle_run()
		return
	if claw_sheet.visible:
		return
	if claws.finished():
		_reset_claws()
	running = not running
	dragging = false
	input_vector = Vector2.ZERO
	refresh()

func _open_claws() -> void:
	_show_breakdown = false
	claw_draft.assign(claws.points)
	claw_sheet.show()
	_claw_hint(0)
	queue_redraw()

func _claw_hint(i: int) -> void:
	claw_pending = -1
	claw_note.text = Talons.NOTES[i] + " per rank. " + ("Max the previous node first." if i%3>0 else "Base attack unlocked.")
	_sync_claws()

func _sync_claws() -> void:
	var left: int = 60
	for value: int in claw_draft:
		left -= value
	claw_balance.text = "CLAW MASTERY     ·     %d / 60 free" % left
	for i: int in 9:
		var locked: bool = i%3 != 0 and claw_draft[i-1]<10
		claw_rows[i].text = ("↳  " if i%3!=0 else "") + Talons.NAMES[i] + ("   ·   Locked" if locked else "   ·   %d/10" % claw_draft[i])
		claw_rows[i].add_theme_color_override("font_color",[GOLD,JADE,Color("#ff94a6")][floori(i/3.0)])
		claw_minus[i].disabled = claw_draft[i]<=0
		claw_plus[i].disabled = locked or left<=0 or claw_draft[i]>=10

func _edit_claw(i: int, change: int) -> void:
	if change<0 and i%3<2 and claw_draft[i+1]>0:
		if claw_pending != i:
			claw_pending = i
			claw_note.text = "This removes dependent ranks. Press − again to refund this branch."
			return
		for j: int in range(i+1,i+3-i%3):
			claw_draft[j] = 0
	claw_draft[i] += change
	_claw_hint(i)

func _refund_claw() -> void:
	claw_draft.fill(0)
	_claw_hint(0)

func _apply_claws() -> void:
	claws.points.assign(claw_draft)
	_reset_claws()

func _trim_tab(tab: Button) -> void:
	for state: StringName in [&"normal",&"hover",&"pressed",&"disabled",&"focus"]:
		var skin: StyleBox = tab.get_theme_stylebox(state).duplicate() as StyleBox
		skin.content_margin_left = 1
		skin.content_margin_right = 1
		tab.add_theme_stylebox_override(state,skin)
	tab.size.x = 62

func _draw() -> void:
	if not claw_mode:
		super._draw()
		return
	sample_frame()
	draw_set_transform(Vector2(76,143.45),0,Vector2(0.62,0.62))
	temple()
	draw_arc(claws.hero,Talons.REACH_C,0,TAU,64,Color("#80e5dd66"),1.8)
	for point: Vector2 in claws.danger:
		draw_circle(point,Combat.DANGER_RADIUS,Color("#fa342c66"))
		draw_arc(point,Combat.DANGER_RADIUS,0,TAU,36,Color("#ff7263"),2)
		draw_arc(point,Combat.DANGER_RADIUS*clampf(claws.warning_time/1.25,0,1),0,TAU,36,Color.WHITE,2)
	for i: int in claws.trail.size():
		var f: float = claws.trail_time[i]/0.32
		var radius: float = (50+7*claws.points[4])*(1.0-f*0.7)
		draw_circle(claws.trail[i],radius,Color(0.5,1,0.12,0.13*f))
		draw_arc(claws.trail[i],radius,0,TAU,48,Color(0.6,1,0.2,f),3)
	for foe: Combat.Enemy in claws.enemies:
		if foe.health<=0:
			continue
		draw_fiend(foe)
		if foe.bleed_left>0:
			jewel(foe.position+Vector2(-11,-29),Vector2.DOWN*7,4,Color("#ff788d"),Color("#bd1f52"))
		for pip: int in foe.venom:
			draw_circle(foe.position+Vector2(2+pip*7,-29),3,Color("#adfc62"))
	draw_vessel()
	for index: int in 2:
		_draw_talon(index)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for fx: Combat.Effect in claws.effects:
		if fx.amount<=0 or fx.life<0.24:
			continue
		var at: Vector2 = Vector2(76,143.45)+fx.from*0.62
		var color: Color = Color("#d9f99d") if fx.kind in [&"Poison",&"Plague",&"Outbreak"] else (Color("#ff849d") if fx.kind in [&"Bleed",&"Rend"] else Color.WHITE)
		at.y -= 18+(0.8-fx.life)*39
		at.x += 12 if fx.kind == &"Bleed" else (-13 if fx.kind == &"Poison" else 0)
		draw_string(ThemeDB.fallback_font,at,"%.1f" % fx.amount,HORIZONTAL_ALIGNMENT_LEFT,-1,11,color)
	if dragging:
		draw_circle(drag_origin,31,Color("#bceaff31"))
		draw_circle(drag_origin+input_vector*31,10,JADE)
	if _show_breakdown:
		draw_rect(Rect2(31,195,338,333),Color("#091825fa"))
		draw_string(ThemeDB.fallback_font,Vector2(52,234),"DAMAGE BY SOURCE",HORIZONTAL_ALIGNMENT_LEFT,-1,17,GOLD)
		var y: int = 272
		for key: String in ["Claws","Rend","Bleed","Poison","Plague","Outbreak"]:
			var value: float = claws.summary.get(key,0.0)
			draw_string(ThemeDB.fallback_font,Vector2(52,y),key,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
			draw_string(ThemeDB.fallback_font,Vector2(202,y),"%.1f" % value,HORIZONTAL_ALIGNMENT_RIGHT,140,14,JADE)
			draw_rect(Rect2(52,y+7,290*value/maxf(1,claws.basic_total+claws.skill_total),3),JADE)
			y += 35
		draw_string(ThemeDB.fallback_font,Vector2(52,504),"Tap Damage to close",HORIZONTAL_ALIGNMENT_LEFT,-1,12,GOLD)

func _draw_talon(index: int) -> void:
	var side: float = -1.0 if index == 0 else 1.0
	var tint: Color = Color("#bafa73") if index == 0 else Color("#ff788e")
	var axis: Vector2 = Vector2.UP
	if is_instance_valid(claws.focus) and claws.eligible(claws.focus,Talons.REACH_C):
		axis = claws.hero.direction_to(claws.focus.position)
	var base: Vector2 = claws.hero+axis.orthogonal()*side*31+axis*(6+5*sin(4*claws.elapsed+index*PI))
	if claws.slash_left>0 and claws.hand==index:
		var t: float = 1-claws.slash_left/0.22
		var thrust: float = sin(t*PI)
		axis = claws.hero.direction_to(claws.strike_at).rotated(side*(t-0.5)*1.8)
		base = base.lerp(claws.strike_at-axis*14,thrust)
		for lane: int in range(-1,2):
			var center: Vector2 = claws.strike_at+axis*lane*7
			draw_arc(center,24,axis.angle()-0.95,axis.angle()+0.95,14,Color(tint,thrust),3)
	if axis.is_zero_approx():
		axis = Vector2.UP
	var normal: Vector2 = axis.orthogonal()
	jewel(base-axis*5,axis*15,12,tint,Color("#243247"))
	for finger: int in range(-1,2):
		var knuckle: Vector2 = base+normal*8*finger
		var tip: Vector2 = knuckle+axis*(28-5*absi(finger))-normal*4*side
		var mid: Vector2 = knuckle+axis*15+normal*3*side
		facet(Vector2.ZERO,knuckle-normal*4,mid,tip,tint)
		facet(Vector2.ZERO,knuckle+normal*3,mid,knuckle-normal*4,Color("#8193ae"))
		draw_line(mid,tip,Color.WHITE,1.5)

func _input(event: InputEvent) -> void:
	if not claw_mode:
		super._input(event)
		return
	if claw_sheet.visible and event is InputEventMouseButton and event.pressed and not claw_sheet.get_global_rect().has_point(event.position):
		claw_sheet.hide()
		get_viewport().set_input_as_handled()
