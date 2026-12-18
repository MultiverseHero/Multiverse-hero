extends Node2D
const Combat = preload("res://combat.gd")
const CombatMath = preload("res://combat_math.gd")
const GOLD: Color = Color("#efd6a4")
const PALE: Color = Color("#e2eef1")
const BLUE: Color = Color("#7ddcf7")
const Talons = preload("res://claws.gd")
var claws: Talons
var claw_tab: Button
const CLAW_PATHS: Array[String] = [
 "Ricochet\n8 hits · up to 5 foes","Fixation\nOne foe · +12% impact",
 "Toxic vortex\nStack poison on hit","Wide vortex\n+24 radius · no poison",
 "Open wounds\nEcho remaining bleed","Deep rupture\n240% extra on bleed"]
const CLAW_TRADE: Array[String] = [
 "Edge\n+10% hit","Keen\n+15% crit chance",
 "Momentum\n+20% speed after · 2s","Bloodlust\n+3 Fury per main crit",
 "Deep cuts\n+2 bleed ticks","Finisher\nLast strike +75%",
 "Rhythm\n3.0s cooldown","Frenzy\n+25% hit in Rampage",
 "Sharp winds\n+10% hit","Keen winds\n+15% crit chance",
 "Surge\nFirst 4 ticks +25%","Undertow\nLast 3 ticks +40%",
 "Razor ring\n+15% beyond 60","Eye\n+15% within 60",
 "Siphon\n+1 Fury per active tick","Corrosion\n+18% at 3 poison",
 "Heavy cut\n+10% hit","Precision\n+15% crit chance",
 "Pressure\n+12% hit","Hunter\n+22% boss only",
 "Recovery\nHeal 5% · 3s CD","Expose\n+4% / wound · Heal 2.5%",
 "Instinct\n+8 extra Fury","Carnage\n+25% hit in Rampage"]
func select_claws() -> void:
 if running or combat == claws:
  return
 fan.raw_mastery = combat.raw_mastery
 if claws == null:
  claws = Talons.new()
  claws.preset(last_boss)
 combat = claws
 combat.raw_mastery = fan.raw_mastery
 draft = combat.ranks.duplicate()
 reset()
var fan: Combat = Combat.new()
var combat: Combat = fan
var title_label: Label
var pair_button: Button
var staff_button: Button
var wand: Combat
var reap_button: Button
var encounter: Combat.Encounter = Combat.Encounter.TRAINING
var warning_layer: ColorRect
var refund_text: Label
var refund_action: Button
var pending: Array[int] = []
var pending_slot: int = -1
var menu: ColorRect
var draft: Array[int] = []
var cells: Array[Button] = []
const ROWS: Array[int] = [0, 1, 3, 4, 5, 6, 2, 7, 8, 0, 2, 4, 1, 3, 5, 6, 8, 7, 9, 9]
var dismiss: Button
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
var stats_panel: ColorRect
var stat_text: Label
var boss_dps: float = 0.0
const BENCHMARK_SECONDS: float = 30.0
var economy: bool = false
var slow_windows: int = 0
var visual_tick: int = 0
func _ready() -> void:
 economy = OS.get_cmdline_user_args().has("--economy")
 if OS.has_feature("web"):
  Engine.max_fps = 0
 prepare_sprites()
 prepare_floor()
 gear_load()
 create_interface()
 build_menu()
 build_gear()
 load_preset()
 select_claws()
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
 for state: StringName in ["normal", "hover", "pressed", "disabled"]:
  var box: StyleBoxFlat = StyleBoxFlat.new()
  box.bg_color = Color("#173143") if state == "normal" else Color("#284e60")
  if state == "pressed":
   box.bg_color = Color("#614b31")
  if state == "disabled":
   box.bg_color = Color("#142532")
  box.border_color = Color("#49616b") if state != "pressed" else GOLD
  box.set_border_width_all(1)
  box.set_corner_radius_all(7)
  box.content_margin_left = 10
  box.content_margin_right = 10
  button.add_theme_stylebox_override(state, box)
 button.add_theme_font_size_override("font_size", 14)
 add_child(button)
 return button
func create_interface() -> void:
 combat.paths = preset_paths(false)
 title_label = make_label(Vector2(12, 16), "BLADED FAN", 17, GOLD)
 var gear_button: Button = make_button(Vector2(140,13),Vector2(60,32),"Gear")
 gear_button.pressed.connect(open_gear)
 var stat_button: Button = make_button(Vector2(205, 13), Vector2(106, 32), "V112 · Stats")
 stat_button.pressed.connect(open_stats)
 var reset_button: Button = make_button(Vector2(317, 13), Vector2(67, 32), "Reset")
 reset_button.pressed.connect(reset)
 var style_group: ButtonGroup = ButtonGroup.new()
 for index in 2:
  var button: Button = make_button(Vector2(10 + index * 76, 53), Vector2(73, 35),
   "Fan Melee" if index == 0 else "Fan Ranged")
  button.add_theme_font_size_override("font_size", 11)
  button.toggle_mode = true
  button.button_group = style_group
  var selected_style: Combat.Style = Combat.Style.MELEE if index == 0 else Combat.Style.RANGED
  button.pressed.connect(select_style.bind(selected_style))
  style_buttons.append(button)
  options.append(button)
 pair_button = make_button(Vector2(162, 53), Vector2(73, 35), "Pistols")
 pair_button.add_theme_font_size_override("font_size", 11)
 reap_button = make_button(Vector2(238, 53), Vector2(73, 35), "Scythe")
 reap_button.add_theme_font_size_override("font_size", 11)
 reap_button.toggle_mode = true
 reap_button.button_group = style_group
 reap_button.pressed.connect(select_reaper)
 pair_button.toggle_mode = true
 pair_button.button_group = style_group
 pair_button.pressed.connect(select_pair)
 staff_button = make_button(Vector2(314, 53), Vector2(74, 35), "Staff")
 staff_button.add_theme_font_size_override("font_size", 11)
 staff_button.toggle_mode = true
 staff_button.button_group = style_group
 staff_button.pressed.connect(select_staff)
 claw_tab = make_button(Vector2(333,53),Vector2(62,35),"Claws")
 claw_tab.toggle_mode = true
 claw_tab.button_group = style_group
 claw_tab.pressed.connect(select_claws)
 var tabs: Array[Button] = [style_buttons[0],style_buttons[1],pair_button,reap_button,staff_button,claw_tab]
 for i: int in tabs.size():
  var tab: Button = tabs[i]
  tab.add_theme_font_size_override("font_size",10)
  for state: StringName in [&"normal",&"hover",&"pressed",&"disabled",&"focus"]:
   var skin: StyleBox = tab.get_theme_stylebox(state).duplicate() as StyleBox
   skin.content_margin_left = 1
   skin.content_margin_right = 1
   tab.add_theme_stylebox_override(state,skin)
  tab.position.x = [5,75,153,213,273,333][i]
  tab.size.x = [68,76,58,58,58,62][i]
 ability_label = make_label(Vector2(16, 96), "", 13, PALE)
 charge_label = make_label(Vector2(16, 120), "", 13, BLUE)
 stats_label = make_label(Vector2(231, 120), "", 13, PALE)
 make_label(Vector2(16, 630), "Training Ground", 15, GOLD)
 var mastery_selector: OptionButton = OptionButton.new()
 mastery_selector.position = Vector2(174, 624)
 mastery_selector.size = Vector2(116, 34)
 mastery_selector.add_theme_font_size_override("font_size",12)
 mastery_selector.fit_to_longest_item = false
 mastery_selector.clip_text = true
 mastery_selector.focus_mode = Control.FOCUS_NONE
 for value: String in ["0% Effect", "100% Effect", "200% Effect"]:
  mastery_selector.add_item(value)
 mastery_selector.item_selected.connect(select_mastery)
 add_child(mastery_selector)
 options.append(mastery_selector)
 play_button = make_button(Vector2(303, 624), Vector2(81, 34), "Start")
 play_button.pressed.connect(toggle_run)
 mastery_button = make_button(Vector2(16, 667), Vector2(184, 35), "Fan Mastery")
 mastery_button.pressed.connect(open_menu)
 for i in 3:
  var btn: Button = make_button(Vector2(203 + 61 * i, 667), Vector2(59, 35), ["AoE","Boss","Hybrid"][i])
  btn.add_theme_font_size_override("font_size", 12)
  if i == 2:
   btn.pressed.connect(load_hybrid)
  else:
   btn.pressed.connect(load_preset.bind(i == 1))
  preset_buttons.append(btn)
 build_report()
 build_stats_panel()
func benchmark(plan: Array[int], kit: Array[int] = []) -> float:
 var probe: Combat = Talons.new() if combat == claws else Combat.new()
 bind_stats(probe,worn if kit.is_empty() else kit)
 probe.extra_rank = combat.extra_rank
 probe.collecting = false
 probe.style = combat.style
 probe.scythe = combat.scythe
 probe.staff = combat.staff
 probe.duelist = combat.duelist
 probe.pistols = combat.pistols
 probe.focused_pair = combat.focused_pair
 probe.ranks = plan.duplicate()
 probe.fang_style = combat.fang_style
 probe.raw_mastery = combat.raw_mastery
 probe.weapon_damage = combat.weapon_damage
 probe.paths = combat.paths.duplicate()
 probe.rites = combat.rites.duplicate()
 var counts: Array[int] = [7, 8, 9, 10, 12]
 probe.active_blades = counts[plan[6] - 1] if plan[6] > 0 else 6
 probe.reset(Combat.Encounter.BOSS)
 probe.enemies[0].position = probe.hero + Vector2.UP * 30.0
 if encounter == Combat.Encounter.ARMORED:
  probe.enemies[0].armor = 60.0
  probe.enemies[0].attack_wait = 999.0
 probe.enemies[0].maximum = 1000000000.0
 probe.enemies[0].health = probe.enemies[0].maximum
 for tick in int(BENCHMARK_SECONDS * 60.0):
  probe.step(1.0 / 60.0, Vector2.ZERO)
  probe.health = probe.max_hp()
 return (probe.basic_total + probe.skill_total) / BENCHMARK_SECONDS
var lab_values: Array[float] = [0,0,0,0,0,0,0,0]
var lab_inputs: Array[SpinBox] = []
var lab_panel: ColorRect
const LAB_NAMES: Array[String] = ["Base","Early","Mid","End","Max"]
const LAB_DATA: Array = [[0,0,0,0,0,0,0,0],[25,25,5,20,0,10,1,1],[100,100,25,80,3,50,5,3],[500,350,100,300,12,180,20,10],[500,350,100,300,60,250,20,10]]
func lab_select(index: int) -> void:
 for i in 8:
  lab_inputs[i].value = LAB_DATA[index][i]
func lab_apply() -> void:
 for i in 8:
  lab_values[i] = lab_inputs[i].value
 lab_panel.hide()
 stats_panel.hide()
 reset()
func build_lab() -> void:
 var launch: Button = make_button(Vector2(188,13),Vector2(108,34),"Scaling Lab")
 launch.reparent(stats_panel,false)
 lab_panel = ColorRect.new()
 lab_panel.size = Vector2(400,720)
 lab_panel.color = Color("#0c1925")
 stats_panel.add_child(lab_panel)
 lab_panel.hide()
 launch.pressed.connect(func () -> void:
  for i in 8:
   lab_inputs[i].value = lab_values[i]
  lab_panel.show())
 make_label(Vector2(18,20),"Combat Scaling Lab",22,GOLD).reparent(lab_panel,false)
 make_label(Vector2(18,61),"Simulated bonuses  ·  Added to Mastery",15,PALE).reparent(lab_panel,false)
 for i in 5:
  var btn: Button = make_button(Vector2(15+75*i,102),Vector2(70,39),LAB_NAMES[i])
  btn.reparent(lab_panel,false)
  btn.pressed.connect(lab_select.bind(i))
 for i in 8:
  var field: SpinBox = SpinBox.new()
  field.max_value = [1000,350,100,500,60,250,100,100][i]
  field.allow_greater = i in [0,3,6,7]
  field.position = Vector2(243,162+51*i)
  field.size = Vector2(137,38)
  lab_panel.add_child(field)
  lab_inputs.append(field)
  make_label(Vector2(20,171+51*i),["Damage %","Attack Speed %","Crit Chance %","Crit Multiplier %","Armor Penetration","Movement Speed %","Regen HP/s","Leech HP/hit"][i],16,PALE).reparent(lab_panel,false)
 make_label(Vector2(18,581),"Armor  0 dummy  /  30 boss  /  60 fortified\nMax tests limits. Apply resets the fight.",15,GOLD).reparent(lab_panel,false)
 var cancel: Button = make_button(Vector2(18,650),Vector2(150,44),"Cancel")
 cancel.reparent(lab_panel,false)
 cancel.pressed.connect(lab_panel.hide)
 var apply: Button = make_button(Vector2(180,650),Vector2(200,44),"Apply & Reset")
 apply.reparent(lab_panel,false)
 apply.pressed.connect(lab_apply)
func build_stats_panel() -> void:
 stats_panel = ColorRect.new()
 stats_panel.size = Vector2(400, 720)
 stats_panel.color = Color("#0c1925")
 add_child(stats_panel)
 var heading: Label = make_label(Vector2(16, 19), "Combat stats", 24, GOLD)
 heading.reparent(stats_panel, false)
 var close: Button = make_button(Vector2(307, 13), Vector2(77, 34), "Close")
 close.reparent(stats_panel, false)
 close.pressed.connect(func () -> void: stats_panel.hide())
 stat_text = make_label(Vector2(20, 78), "", 16, PALE)
 stat_text.reparent(stats_panel, false)
 stat_text.add_theme_constant_override("line_spacing", 6)
 build_lab()
 stats_panel.hide()
func open_stats() -> void:
 if running:
  running = false
  dragging = false
  input_vector = Vector2.ZERO
  refresh()
 var basic: float = combat.sweep_power(1) if combat.style == Combat.Style.MELEE else Combat.BLADE_COEFF
 if combat == claws:
  basic = 1.45
 if combat.pistols:
  basic = 1.0
 if combat.scythe:
  basic = 2.6 if combat.duelist else 1.75
 if combat.staff:
  basic = 3.0
 var raw_guard: float = 0.0 if combat == claws or combat.staff or combat.pistols or combat.scythe else minf(combat.bonus(0.04, 7), CombatMath.REDUCTION_CAP)
 stat_text.text = "Boss DPS estimate   %.1f\n30s single boss · fixed seed · no death\n\nEffective Weapon Damage   %.1f\nDamage   +%.1f%% (all sources)\nBasic-only bonus   +%.1f%%\nBasic hit   %.1f raw\nAttack Speed   +%.1f%%\nCrit Chance   %.1f%%\nCrit Multiplier   ×%.2f\nArmor Penetration   %.1f / 60\n\nHealth   %.0f\nArmor   %.0f  (%.2f%% reduction)\nDamage Reduction   %.1f%% during Guard\nDodge   %.1f%%\nRegen   %.2f%%/s  (%.1f HP/s)\nMastery Effect   %.0f%% effective" % [
  boss_dps, combat.weapon_power(), combat.damage_bonus(true) * 100.0, combat.bonus(0.08, 0) * 100.0,
  combat.raw_damage(basic), combat.attack_speed_bonus() * 100.0, combat.critical_chance() * 100.0,
  combat.critical_multiplier(), combat.penetration(), combat.max_hp(), combat.armor_rating(),
  minf(99.99, CombatMath.armor_reduction(combat.armor_rating()) * 100.0), raw_guard * 100.0, combat.dodge_chance() * 100.0,
  combat.regen_rate() * 100.0, combat.regen_rate() * combat.max_hp(), Combat.mastery_effect(combat.raw_mastery+combat.gear_mastery) * 100.0]
 if combat.pistols:
  stat_text.text = stat_text.text.replace("Basic hit   %.1f raw" % combat.raw_damage(basic), "Viper %.1f · Titan %.1f raw" % [combat.raw_damage(0.75), combat.raw_damage(1.4)]).replace("Damage Reduction   0.0% during Guard", "Viper +10% Crit · Marks for 3s")
 if combat.scythe:
  stat_text.text = stat_text.text.replace("Basic hit   %.1f raw" % combat.raw_damage(basic), "Swipe   %.1f raw" % CombatMath.pre_mitigation(combat.weapon_power(), basic, combat.damage_bonus(false) + combat.dominion())).replace("Damage Reduction   0.0% during Guard", "Dominion   +%.0f%% to Scythe" % (100.0 * combat.dominion()))
  stat_text.text += "\n\nCourt   Knight · Lich · Hellhound\nBone Legion   %d/5 · Blood Imp   %d/5\nHarvest   %d/5 · Sentence   %d/5\nDominion %d/10   ·   Army +%.0f%%" % [combat.ranks[3], combat.ranks[4], combat.ranks[18], combat.ranks[19], combat.command_points(), combat.army_bonus() * 100.0]
 if combat.staff:
  stat_text.text = stat_text.text.replace("Damage Reduction   0.0% during Guard", "Staff reach   178")
  stat_text.text += "\n\nCold · Bolt · Lightning · Bolt\nFrost radius   %.0f   ·   Arc cap   %d\nStormbreak   %d reactions" % [combat.frost_radius(), combat.arc_limit(), combat.blast_count]
 if combat == claws:
  stat_text.text = stat_text.text.replace("Damage Reduction   0.0% during Guard","Claw reach   %.0f" % claws.sweep_range())
  stat_text.text += "\n\n100 Fury · Rampage 4s + up to 1.5s\nBleed   +2% per tick vs boss · max 10%\nCrit +4 · Hit +2 · 4th strike doubles"
 stat_text.text += "\nMovement +%.0f%%   ·   Leech %.1f HP" % [combat.walk_bonus()*100.0,combat.lab[7]]
 if combat == fan and combat.style == Combat.Style.MELEE:
  stat_text.text += "\nSweep · +410% split across targets"
 if combat.scythe:
  stat_text.text += "\nArmy inherits 68% of attack speed bonus"
 if combat == fan and combat.style == Combat.Style.RANGED:
  stat_text.text += "\nStorm · 3+ foes: +%.1f%% pulse damage" % (15+12*combat.attack_speed_bonus())
 stats_panel.show()
func node_value(slot: int, rank: int) -> String:
 var scale_factor: float = combat.mastery_scale()
 var amplified: float = float(rank) * scale_factor
 if combat == claws:
  match slot:
   1: return "+%.1f%% attack speed" % (5*amplified)
   3: return "8 hits · %.0f%% each" % (67+9*amplified) if rank>0 else "Inactive"
   4: return "+%.1f%% bleed damage" % (12*amplified)
   5: return "Inactive" if rank==0 else "3 hits · %.0f%% each" % (80+80*amplified)
   6: return "%.1f reach" % (96+4*amplified)
   7: return "+%.1f%% skill damage" % (6*amplified)
   8: return "%d ticks · +%.0f%% base/depth" % [4+ceili(rank*1.5),13*amplified]
   18: return "Inactive" if rank==0 else "10 ticks · %.0f%% each" % (40+17*amplified)
   19: return "%.0f%% + wound depth" % ((250+220*amplified)*1.25*(1.0+0.32*combat.critical_chance())) if rank>0 else "Inactive"
 if combat.staff:
  match slot:
   2: return "+%.0f Armor · +%.1f%% HP" % [40 * amplified, 100 * amplified / 30]
   3, 18, 19: return "Inactive" if rank == 0 else "+%.1f%% skill damage" % (12 * amplified)
   4: return "+%d frost radius" % (15 * rank)
   5: return "+%.1f%% solo spell damage" % (12 * amplified)
   6: return "+%d chain targets" % ceili(5.0*rank/3.0)
   7: return "+%.1f%% Bolt vs status" % (60 * amplified)
   8: return "Inactive" if rank == 0 else "+%.1f%% Meteor" % (12 * amplified)
 if combat.scythe:
  match slot:
   3, 4, 18, 19:
    if rank == 0:
     return "Inactive"
    return "Active · +%.1f%% damage" % ((8.0 if slot < 5 else 12.0) * (rank - 1) * scale_factor)
   5: return "+%.1f%% all minion damage" % (6 * amplified)
   6: return "+%.1f%% court damage" % (6 * amplified)
   7: return "+%.1f%% army attack rate" % (10 * amplified)
   8: return "+%.1f%% soul skill damage" % (8 * amplified)
 if combat.pistols:
  match slot:
   2: return "+%.1f%% summon damage" % (12 * amplified)
   3: return "+%.1f%% speed for 4s" % (8 * amplified)
   4: return "+%.1fs summon duration" % (0.75 * rank)
   5: return "+%.1f%% burst damage" % (16 * amplified)
   6: return "+%.1f%% summon speed" % (10 * amplified)
   7: return "%d extra targets" % rank
   8: return "+%.1f%% every fifth shot" % (90 * amplified)
   11: return "Summons after %d / %d hits" % [25 - rank, 35 - rank]
   17: return "10% chance to stun for 0.6s"
   18, 19: return "+%.1f%% damage · %.1fs" % ([22 * amplified, 6.0 + 0.75 * draft[4]])
 var melee: bool = combat.style == Combat.Style.MELEE
 match slot:
  0: return "+%.1f%% basic damage" % (8.0 * amplified)
  1: return "+%.1f%% attack speed" % (6.0 * amplified)
  2:
   if melee:
    return "+%.1f%% Health · +%.0f Armor" % [100.0 * amplified / 30.0, 40.0 * amplified]
   return "+%.1f blade flight speed" % (25.0 * amplified)
  3: return "Locked" if rank == 0 else "%s · +%.1f%% coefficient" % ["4 sweeps" if melee else "18–30 hits", 10.0 * float(maxi(0, rank - 1)) * scale_factor]
  4: return "+%d spread" % (2*rank) if melee else "+%d storm radius" % (4*rank)
  5:
   return "+%d%% freeze duration" % (10 * rank) if melee else "+%.1f%% Shock chance" % (3.0 * amplified)
  7: return "%.1f%% damage reduction for 2s" % (100.0 * minf(0.04 * amplified, CombatMath.REDUCTION_CAP))
  9: return "+%.1f%% all damage" % amplified
  10: return "%.1f%% total Crit Chance" % (100.0 * minf(0.07 + 0.02 * amplified, 1.0))
  11: return "+%.1f move speed" % (6.0 * amplified)
  12: return "+%.1f%% Damage" % (12.5 * amplified)
  13: return "×%.2f total Crit Multiplier" % (1.5 + 0.1 * amplified)
  14: return "+%.1f%% Health" % (5.0 * amplified)
  15: return "%.1f%% effective Dodge" % (100.0 * CombatMath.dodge(0.045 * amplified))
  16: return "%.2f%% total Health regen/s" % (100.0 * (0.005 + amplified / 300.0 + combat.lab[6]/combat.max_hp()))
  17: return "%.1f HP healed" % (20.0 * amplified)
 return ""
func select_mastery(index: int) -> void:
 combat.raw_mastery = float(index)
 reset()
var melee_plan: Array[int] = []
var ranged_plan: Array[int] = []
var preset_buttons: Array[Button] = []
var saved_paths: Array[Array] = [[], []]
var last_boss: bool = false
func preset_paths(boss: bool) -> Array[int]:
 if combat.style == Combat.Style.MELEE:
  if boss:
   return [4, 19, 1]
  return [8, 22, 8]
 if boss:
  return [9, 3, 3]
 return [5, 24, 13]
var fan_extra: int = 0
var extra_caption: Label
var extra_note: Label
var extra_plus: Button
var extra_minus: Button
func preset_ranks(boss: bool) -> Array[int]:
 if boss:
  return [5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 0, 1, 0, 1, 1]
 if combat.style==Combat.Style.RANGED:
  return [5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 4, 0, 0, 0, 1, 1]
 return [5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 1, 0, 0, 1, 1]
var reaper: Combat
var arsenal: Combat
func select_staff() -> void:
 if running or combat.staff:
  return
 fan.raw_mastery = combat.raw_mastery
 if wand == null:
  wand = Combat.new()
  wand.staff = true
  wand.style = Combat.Style.RANGED
  wand.raw_mastery = fan.raw_mastery
  combat = wand
  load_preset(last_boss)
  return
 combat = wand
 combat.raw_mastery = fan.raw_mastery
 draft = combat.ranks.duplicate()
 reset()
func select_reaper() -> void:
 if running or combat.scythe:
  return
 fan.raw_mastery = combat.raw_mastery
 if reaper != null:
  combat = reaper
  combat.raw_mastery = fan.raw_mastery
  draft = combat.ranks.duplicate()
  reset()
  return
 reaper = Combat.new()
 combat = reaper
 combat.scythe = true
 combat.raw_mastery = fan.raw_mastery
 load_preset(last_boss)
func select_pair() -> void:
 if running or combat.pistols:
  return
 fan.raw_mastery = combat.raw_mastery
 if arsenal != null:
  combat = arsenal
  combat.raw_mastery = fan.raw_mastery
  draft = combat.ranks.duplicate()
  reset()
  return
 arsenal = Combat.new()
 combat = arsenal
 combat.style = Combat.Style.RANGED
 combat.pistols = true
 combat.raw_mastery = fan.raw_mastery
 load_preset(last_boss)
func hybrid_ranks() -> Array[int]:
 if combat==claws:
  return [5, 5, 0, 5, 5, 1, 4, 4, 2, 5, 5, 0, 2, 3, 5, 2, 2, 1, 3, 1]
 if combat.staff:
  return [5, 5, 0, 5, 2, 4, 3, 1, 5, 5, 5, 0, 2, 3, 5, 0, 0, 0, 5, 5]
 if combat.scythe:
  return [5, 5, 3, 5, 5, 5, 4, 2, 4, 5, 5, 2, 2, 3, 0, 0, 0, 0, 3, 2]
 if combat.pistols:
  return [5, 5, 5, 5, 2, 5, 2, 3, 2, 5, 5, 0, 2, 3, 0, 0, 0, 1, 5, 5]
 if combat.style==Combat.Style.RANGED:
  return [5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 0, 0, 0, 1, 1]
 return [5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 1, 2, 3, 5, 0, 0, 0, 1, 1]
func hybrid_paths() -> Array[int]:
 if combat == claws:
  return [0,16,8]
 if combat.staff:
  return [2,31,2,31]
 if combat.scythe:
  return [13,2,12,18,0,15,0,31]
 if combat.pistols:
  return [13,6,29]
 if combat.style == Combat.Style.MELEE:
  return [8,19,1]
 return [5,3,13]
func hybrid_extra() -> int:
 return 1 if combat == fan and combat.style == Combat.Style.RANGED else 0
func load_hybrid() -> void:
 if running:
  return
 draft = hybrid_ranks()
 combat.extra_rank = hybrid_extra()
 if combat.scythe:
  combat.rites = hybrid_paths()
 else:
  combat.paths = hybrid_paths()
 apply_build()
 if menu.visible:
  pick(chosen)
  card.hide()
func load_preset(boss: bool = false) -> void:
 if running:
  return
 last_boss = boss
 if combat == claws:
  claws.preset(boss)
  draft = claws.ranks.duplicate()
  apply_build()
  if menu.visible:
   pick(chosen)
   card.hide()
  return
 if combat.staff:
  draft = Combat.staff_build(boss)
  combat.paths = Combat.staff_paths(boss)
  apply_build()
  if menu.visible:
   pick(chosen)
   card.hide()
  return
 if combat.scythe:
  draft = Combat.reaper_build(boss)
  combat.rites = Combat.reaper_rites(boss)
  apply_build()
  if menu.visible:
   pick(chosen)
   card.hide()
  return
 combat.extra_rank = 2 if not boss and combat.style == Combat.Style.RANGED else 0
 if combat.pistols:
  combat.paths = Combat.duo_paths(boss)
  draft = Combat.pair_build(boss)
  apply_build()
  pick(chosen)
  card.hide()
  return
 draft = preset_ranks(boss)
 combat.paths = preset_paths(boss)
 apply_build()
 pick(chosen)
 card.hide()
func select_style(new_style: Combat.Style) -> void:
 if running:
  return
 if combat == claws or combat.pistols or combat.scythe or combat.staff:
  fan.raw_mastery = combat.raw_mastery
  combat = fan
  if new_style == combat.style:
   reset()
   return
 if new_style == combat.style:
  return
 if combat.style == Combat.Style.MELEE:
  melee_plan = combat.ranks.duplicate()
 else:
  ranged_plan = combat.ranks.duplicate()
  fan_extra = combat.extra_rank
 saved_paths[combat.style] = combat.paths.duplicate()
 combat.style = new_style
 combat.extra_rank = fan_extra if new_style == Combat.Style.RANGED else 0
 draft = melee_plan.duplicate() if new_style == Combat.Style.MELEE else ranged_plan.duplicate()
 if draft.is_empty():
  load_preset(last_boss)
 else:
  combat.paths.assign(saved_paths[new_style])
  apply_build()
func reset() -> void:
 bind_stats(combat,worn)
 report_elite = false
 report_focus = ""
 running = false
 combat.reset(encounter)
 boss_dps = benchmark(combat.ranks)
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
 report.visible = not running and combat.elapsed > 0.0
 if report.visible:
  update_report()
 queue_redraw()
 var melee: bool = combat.style == Combat.Style.MELEE
 for option in options:
  if option is BaseButton:
   (option as BaseButton).disabled = combat.elapsed > 0.0 and not combat.finished()
 reap_button.disabled = running
 pair_button.disabled = running
 staff_button.disabled = running
 staff_button.set_pressed_no_signal(combat.staff)
 title_label.text = "RUNE STAFF" if combat.staff else "SCYTHE" if combat.scythe else "DUAL PISTOLS" if combat.pistols else "BLADED FAN"
 for btn in style_buttons:
  btn.disabled = running
 mastery_button.disabled = running or (combat.elapsed > 0 and not combat.finished())
 for i in preset_buttons.size():
  var selected: bool = combat.ranks == preset_ranks(i == 1) and combat.paths == preset_paths(i == 1)
  if combat.pistols:
   selected = combat.ranks == Combat.pair_build(i == 1) and combat.paths == Combat.duo_paths(i == 1)
  selected = selected and combat.extra_rank == (2 if not melee and i == 0 else 0)
  if combat.scythe:
   selected = combat.ranks == Combat.reaper_build(i == 1) and combat.rites == Combat.reaper_rites(i == 1)
  if combat.staff:
   selected = combat.ranks == Combat.staff_build(i == 1) and combat.paths == Combat.staff_paths(i == 1)
  if combat == claws:
   selected = combat.ranks == Talons.plan(i == 1) and combat.paths == Talons.loadout(i==1)
  if i == 2:
   selected = combat.ranks == hybrid_ranks() and combat.extra_rank == hybrid_extra() and (combat.rites if combat.scythe else combat.paths) == hybrid_paths()
  preset_buttons[i].disabled = running
  preset_buttons[i].text = ("• " if selected else "") + ["AoE","Boss","Hybrid"][i]
 mastery_button.text = "Fan Mastery  ·  %d free" % (60 - combat.extra_rank - int(combat.ranks.reduce(func (a: int, b: int) -> int: return a + b, 0)))
 if combat.pistols:
  mastery_button.text = mastery_button.text.replace("Fan", "Duo")
 if combat.scythe:
  mastery_button.text = "Scythe Mastery · %d free" % (60 - int(combat.ranks.reduce(func (a: int, b: int) -> int: return a + b, 0)))
 if combat.staff:
  mastery_button.text = mastery_button.text.replace("Fan", "Staff")
 claw_tab.disabled = running
 claw_tab.set_pressed_no_signal(combat == claws)
 if combat == claws:
  title_label.text = "CLAWS"
  mastery_button.text = mastery_button.text.replace("Fan","Claw")
 reap_button.set_pressed_no_signal(combat.scythe)
 style_buttons[0].set_pressed_no_signal(melee and not combat.scythe and combat != claws)
 style_buttons[1].set_pressed_no_signal(not melee and not combat.pistols and not combat.staff)
 pair_button.set_pressed_no_signal(combat.pistols)
 for index in style_buttons.size():
  var button: Button = style_buttons[index]
  if button.button_pressed:
   button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("pressed"))
  else:
   button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("normal"))
 refresh_counters()
func refresh_counters() -> void:
 var melee: bool = combat.style == Combat.Style.MELEE
 var coefficient: float = Combat.CASCADE_COEFF * 1.25 if melee else Combat.STORM_COEFF
 ability_label.text = "%s · %.1f raw %s" % ["Cascade" if melee else "Storm", combat.raw_damage(combat.primary_coefficient(coefficient), true), "total" if melee else "per tick"]
 charge_label.text = "%s  %d/%d   ·   Casts %d" % [
  "Sweeps" if melee else "Blade strikes", combat.count, 4 if melee else combat.storm_strikes_required(),
  combat.cascades if melee else combat.storms_cast]
 stats_label.text = "HP %d/%d" % [combat.health, combat.max_hp()]
 if combat.ranks[3] == 0:
  ability_label.text = "Basic attacks only" if combat.ranks[18] + combat.ranks[19] == 0 else "Auto skills active"
  charge_label.text = "Select skills in Fan Mastery"
 if combat.pistols:
  charge_label.text = ("Overdrive  %.1fs" % combat.drive if combat.drive > 0 else "Overdrive  %d / 20" % (combat.actions % 20)) if combat.ranks[3] > 0 else "Direct hits  %d" % combat.actions
 if combat.scythe:
  stats_label.text = "Dominion %d/10 · +%.0f%%" % [combat.command_points(), 100.0 * combat.dominion()]
  charge_label.text = "Souls %d/4  ·  Army %d/%d" % [combat.souls, combat.legion.size(), combat.army_limit()]
  if combat.ranks[3] + combat.ranks[6] + combat.ranks[18] + combat.ranks[19] == 0:
   charge_label.text = "Army %d/%d" % [combat.legion.size(), combat.army_limit()]
 if combat.staff:
  charge_label.text = "Next · " + ("Hoarfrost" if combat.staff_element() == 0 else "Chain Spark" if combat.staff_element() == 1 else "Rune Bolt")
  stats_label.text = ("Meteor %d/8" % (combat.actions % 8) if combat.ranks[8] > 0 else "Stormbreak × %d" % combat.blast_count)
 if combat == claws:
  charge_label.text = ("Rampage   %.1fs" % claws.rampage) if claws.rampage>0 else ("Fury  %d/100   ·   +%d%%" % [claws.fury,10*floori(claws.fury/25.0)])
 if encounter == Combat.Encounter.MIXED:
  ability_label.text = "Elite · %.0f HP  |  Burst damage %.1f" % [combat.enemies[0].health, combat.elite_burst]
 if combat.training:
  ability_label.text = "Boss / 12 targets  ·  %.1fs  ·  %.1f DPS" % [combat.measured_time, (combat.basic_total + combat.skill_total) / maxf(combat.measured_time, 0.001)]
 if combat.anchored:
  ability_label.text = "Armor 60  ·  %.1f%% reduction  ·  Avoided %d" % [(1.0-combat.enemy_factor(60)) * 100, combat.avoided]
 if combat.finished():
  play_button.text = "Retry"
  ability_label.text += "   ·   " + ("Cleared" if combat.health > 0.0 else "Defeated")
 else:
  play_button.text = "Pause" if running else("Resume" if combat.elapsed > 0.0 else "Start")
func _unhandled_input(event: InputEvent) -> void:
 if menu.visible or stats_panel.visible or gear_panel.visible:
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
 var started: int = Time.get_ticks_usec()
 combat.step(delta, movement)
 sim_usec += Time.get_ticks_usec() - started
 if combat.finished():
  running = false
  refresh()
  return
 visual_tick += 1
 if visual_tick % 6 == 0:
  refresh_counters()
 queue_redraw()
func facet(p: Vector2, a: Vector2, b: Vector2, c: Vector2, tint: Color) -> void:
 draw_colored_polygon(PackedVector2Array([p + a, p + b, p + c]), tint)
func jewel(p: Vector2, axis: Vector2, width: float, light: Color, dark: Color) -> void:
 var side: Vector2 = axis.orthogonal().normalized() * width
 facet(p, - axis, side, axis, light)
 facet(p, - axis, - side, axis, dark)
func glow(p: Vector2, r: float, tint: Color) -> void:
 if economy:
  return
 for i in range(4, 0, -1):
  draw_circle(p, r * float(i) * 0.25, tint)
class ArenaSprites extends Node2D:
 func _draw() -> void:
  for i in 6:
   var base:= Vector2(24 + i * 48, 24)
   var rim: Color = [Color("#e6a966"), Color("#8beaff"), Color("#ffe568")][i % 3]
   var hub: Color = Color("#ef5240") if i < 3 else Color("#ffac21")
   draw_set_transform(base + Vector2(0, 14), 0, Vector2(1, 0.33))
   draw_circle(Vector2.ZERO, 16, Color("#050c1699"))
   draw_set_transform(base, 0)
   draw_line(Vector2.ZERO, Vector2(0, 14), Color("#6c4033"), 7)
   draw_line(Vector2(-10, 14), Vector2(10, 14), Color("#281f26"), 6)
   draw_line(Vector2(-10, 13), Vector2(10, 13), rim.darkened(0.32), 3)
   var c:= Vector2(0, -4)
   draw_circle(c + Vector2.DOWN * 2, 16, Color("#170f1a"))
   draw_circle(c, 15, rim)
   draw_circle(c, 13, Color("#412337"))
   draw_circle(c, 11, Color("#a73f3e"))
   draw_circle(c, 8, Color("#ffe5ae"))
   draw_circle(c, 5, hub)
   draw_arc(c, 14, 3.6, 5.6, 20, Color("#fff2c4"), 1.6, true)
   for j in 4:
    draw_circle(c + Vector2.from_angle(j * PI / 2) * 12, 1.2, rim)
  draw_set_transform(Vector2(312, 24), 0)
  draw_colored_polygon(PackedVector2Array([Vector2(-7, 0), Vector2(0, -3), Vector2(13, -2)]), Color("#ffe4a1"))
  draw_colored_polygon(PackedVector2Array([Vector2(-7, 0), Vector2(0, 3), Vector2(13, -2)]), Color("#54d9c3"))
  draw_line(Vector2(0, 3), Vector2(13, -2), Color("#f3ffff"), 1.2, true)
  draw_circle(Vector2(-5, 0), 2, Color("#efd6a4"))
  draw_set_transform(Vector2(360, 24), 0)
  draw_circle(Vector2.ZERO, 8, Color("#104959"))
  draw_circle(Vector2.UP, 7, Color("#41c6bd"))
  draw_circle(Vector2(0, -11), 11, Color("#134556"))
  draw_circle(Vector2(0, -12), 10, Color("#90e9e7"))
  draw_circle(Vector2(0, -14), 8, Color("#e6fffa"))
  draw_arc(Vector2(0, -13), 9, 3.6, 5.6, 20, Color.WHITE, 1.5, true)
  for sign_x: float in [-1.0, 1.0]:
   draw_circle(Vector2(3.7 * sign_x, -11), 1.8, Color("#115064"))
  var bone:= Color("#f7e8c3")
  var shade:= Color("#2b1c42")
  for k in 2:
   var flip: float = 1.0 if k == 0 else -1.0
   var p:= Vector2(24 + 48 * k, 72)
   draw_set_transform(Vector2.ZERO, 0)
   draw_circle(p, 17, Color("#c584ff33"))
   facet(p, Vector2(-13, 13), Vector2(0, -17), Vector2(13, 13), Color("#8650cc"))
   draw_circle(p + Vector2.UP * 7, 9, shade)
   for eye in [-3, 3]:
    draw_circle(p + Vector2(eye, -7), 1.8, JADE)
   var staff: Vector2 = p + Vector2(12 * flip, -12)
   draw_line(staff, staff + Vector2.DOWN * 25, GOLD, 2, true)
   jewel(staff, Vector2.UP * 8, 5, Color.WHITE, Color("#c888ff"))
   p.x += 96
   draw_line(p + Vector2(-10, 0), p + Vector2(10, 0), shade, 14, true)
   draw_line(p - Vector2(flip * 8, 0), p - Vector2(flip * 19, 10), AMBER, 3, true)
   var head: Vector2 = p + Vector2(flip * 11, -5)
   draw_circle(head, 8, Color("#732e46"))
   facet(head, Vector2(-6, 0), Vector2(-5 * flip, -14), Vector2(5, 0), AMBER)
   draw_circle(head + Vector2(4 * flip, 0), 2.5, GOLD)
   p.x = 216 + 48 * k
   draw_circle(p, 9, shade)
   for j in 3:
    draw_line(p + Vector2(-5, -3 + j * 3), p + Vector2(5, -3 + j * 3), bone, 1.5, true)
   var skull: Vector2 = p + Vector2.UP * 11
   draw_circle(skull, 9, shade)
   draw_circle(skull, 7, bone)
   for side: float in [-1.0, 1.0]:
    draw_circle(skull + Vector2(3 * side, 1), 2.4, shade)
    draw_circle(skull + Vector2(3 * side, 1), 1.3, JADE)
   if k == 1:
    draw_arc(skull, 10, PI, TAU, 18, GOLD, 5, true)
    draw_circle(p + Vector2(-8, 1), 9, GOLD)
    draw_circle(p + Vector2(-8, 1), 7, shade)
    jewel(p + Vector2(-8, 1), Vector2.UP * 6, 3, JADE, GOLD)
  for frame in 2:
   var p:= Vector2(312 + 48 * frame, 72)
   for wing in [-1, 1]:
    facet(p, Vector2.ZERO, Vector2(wing * 15, -10 + (-4 if frame == 0 else 4)), Vector2(wing * 9, 5), Color("#c54066"))
    draw_line(p + Vector2(wing * 4, -3), p + Vector2(wing * 7, -11), GOLD, 2, true)
   draw_circle(p, 7, Color("#721d4d"))
 func facet(p: Vector2, a: Vector2, b: Vector2, c: Vector2, tint: Color) -> void:
  draw_colored_polygon(PackedVector2Array([p + a, p + b, p + c]), tint)
 func jewel(p: Vector2, axis: Vector2, width: float, light: Color, dark: Color) -> void:
  var side: Vector2 = axis.orthogonal().normalized() * width
  facet(p, - axis, side, axis, light)
  facet(p, - axis, - side, axis, dark)
var sprites: SubViewport
var atlas: Texture2D
func prepare_sprites() -> void:
 sprites = SubViewport.new()
 sprites.disable_3d = true
 sprites.transparent_bg = true
 sprites.size = Vector2i(1152, 288)
 sprites.render_target_update_mode = SubViewport.UPDATE_ONCE
 add_child(sprites)
 var art:= ArenaSprites.new()
 art.scale = Vector2(3, 3)
 sprites.add_child(art)
 atlas = sprites.get_texture()
func stamp(index: int, p: Vector2) -> void:
 draw_texture_rect_region(atlas, Rect2(p - Vector2(24, 24), Vector2(48, 48)), Rect2((index % 8) * 144, 144 if index >= 8 else 0, 144, 144))
class TempleFloor extends Node2D:
 func facet(p: Vector2, a: Vector2, b: Vector2, c: Vector2, tint: Color) -> void:
  draw_colored_polygon(PackedVector2Array([p + a, p + b, p + c]), tint)
 func jewel(p: Vector2, axis: Vector2, width: float, light: Color, dark: Color) -> void:
  var side: Vector2 = axis.orthogonal().normalized() * width
  facet(p, - axis, side, axis, light)
  facet(p, - axis, - side, axis, dark)
 func glow(p: Vector2, r: float, tint: Color) -> void:
  for i in range(4, 0, -1):
   draw_circle(p, r * float(i) * 0.25, tint)
 func _draw() -> void:
  var origin:= Vector2(200, 376)
  draw_rect(Rect2(-135, -5, 670, 760), Color("#101e28"))
  for row in 17:
   for col in 10:
    var x: float = -180 + col * 78 + (row % 2) * 39
    var y: float = -12 + row * 47
    var block:= Vector2(x, y)
    var depth: float = clampf((block + Vector2(39, 23)).distance_to(origin) / 420.0, 0.0, 1.0)
    var tint: Color = Color("#34504d").lerp(Color("#12232e"), depth).lightened(0.009 * ((row * 17 + col * 7) % 5))
    draw_rect(Rect2(block, Vector2(76, 45)), tint)
    draw_line(block, block + Vector2(75, 0), Color("#9fc5aa26"), 1.3)
    draw_line(block + Vector2(1, 44), block + Vector2(74, 44), Color("#000c1970"), 2)
    if (row * 3 + col) % 7 == 0:
     draw_polyline(PackedVector2Array([block + Vector2(20, 0), block + Vector2(34, 10), block + Vector2(29, 13), block + Vector2(43, 23)]), Color("#0b1b265e"), 1.5)
  for ring in 28:
   draw_circle(origin, 300.0 - ring * 10.0, Color("#33b1a503"))
  for r: float in [65.0, 72.0, 183.0, 196.0, 202.0, 282.0, 287.0]:
   draw_arc(origin, r, 0, TAU, 112, Color("#0a192994"), 5, true)
   draw_arc(origin, r, 0, TAU, 112, Color("#bca36d80"), 1.5, true)
  for i in 24:
   var axis:= Vector2.from_angle(i * TAU / 24.0)
   var side:= axis.orthogonal()
   jewel(origin + axis * 190, axis * 5, 3, Color("#beaa72"), Color("#6e775e"))
   draw_line(origin + axis * 204, origin + axis * 280, Color("#0c223188"), 2, true)
   if i % 2 == 0:
    var petal:= PackedVector2Array([origin + axis * 24, origin + axis * 107 + side * 27, origin + axis * 173, origin + axis * 107 - side * 27, origin + axis * 24])
    draw_polyline(petal, Color("#b09d675e"), 2, true)
    jewel(origin + axis * 130, axis * 32, 9, Color("#4c807469"), Color("#132c3466"))
  for i in 8:
   var ray:= Vector2.from_angle(i * TAU / 8.0)
   jewel(origin + ray * 31, ray * 29, 9, Color("#a595694f"), Color("#12263191"))
  for x: float in [-94.0, 494.0]:
   for y: float in [49.0, 251.0, 501.0, 703.0]:
    var p:= Vector2(x, y)
    draw_circle(p + Vector2(0, 7), 24, Color("#08171faa"))
    jewel(p, Vector2(0, 24), 23, Color("#546b62"), Color("#192f38"))
    jewel(p, Vector2(0, 18), 16, Color("#ca9960"), Color("#624931"))
    glow(p, 62, Color("#ef9d3824"))
    for halo in 12:
     draw_circle(p, 86.0 - halo * 6, Color("#ffa94b05"))
    jewel(p - Vector2(0, 9), Vector2(2, 13), 8, Color("#ffd384"), Color("#ff9447"))
    draw_circle(p - Vector2(0, 6), 5, Color("#fff6bc"))
var floor_cache: SubViewport
func prepare_floor() -> void:
 floor_cache = SubViewport.new()
 floor_cache.disable_3d = true
 floor_cache.size = Vector2i(838, 950)
 floor_cache.render_target_update_mode = SubViewport.UPDATE_ONCE
 add_child(floor_cache)
 var tiles:= TempleFloor.new()
 tiles.scale = Vector2(838.0 / 670.0, 950.0 / 760.0)
 tiles.position = Vector2(135, 5) * tiles.scale
 floor_cache.add_child(tiles)
func view_scale() -> float:
 return 0.51 if combat.training else 0.62
func view_origin() -> Vector2:
 return Vector2(98,183) if combat.training else Vector2(76,143.45)
func temple() -> void:
 draw_texture_rect(floor_cache.get_texture(), Rect2(-195,-62,790,900) if combat.training else Rect2(-135,-5,670,760), false)
 if combat.training:
  for area: int in 2:
   var center: Vector2 = Vector2(200,110+540*area)
   var hue: Color = GOLD if area==0 else JADE
   draw_arc(center,118,0,TAU,80,Color(hue,0.34),2)
   draw_string(ThemeDB.fallback_font,center+Vector2(-120,150 if area==0 else -136),"BOSS" if area==0 else "12 TARGETS",HORIZONTAL_ALIGNMENT_CENTER,240,20,hue)
 if economy:
  return
 for x: float in [-94.0, 494.0]:
  for y: float in [49.0, 251.0, 501.0, 703.0]:
   var p:= Vector2(x, y)
   var flame: float = 13.0 + 3.0 * sin(combat.elapsed * 7.0 + y)
   jewel(p - Vector2(0, 9), Vector2(2, flame), 8, Color("#ffd384"), Color("#ff9447"))
   draw_circle(p - Vector2(0, 6), 5, Color("#fff6bc"))
 for i in 24:
  var pos:= Vector2(-105 + (i * 113) % 615, 20 + (i * 79) % 708)
  pos += Vector2(sin(combat.elapsed + i), cos(combat.elapsed * 0.7 + i)) * 9
  draw_circle(pos, 1.7, Color("#ffe09c99"))
func draw_falling_meteor(rock: Combat.Meteor) -> void:
 var flight: float = minf(rock.duration, 0.55)
 if rock.remaining > flight:
  return
 var progress: float = clampf(1.0 - rock.remaining / flight, 0.0, 1.0)
 var height: float = (248.0 + 16.0 * sin(rock.order * 2.3)) * (1.0 - progress * (0.46 + 0.54 * progress))
 var core: Vector2 = rock.center + Vector2.UP * height
 var r: float = 23.0 if rock.power >= 10.0 else 15.0 if rock.power >= 5.0 else 11.5
 draw_arc(rock.center, rock.radius, 0, TAU, 28, Color(1, 0.42, 0.13, 0.55), 1.2, not economy)
 draw_arc(rock.center, rock.radius * (1.0 - progress), 0, TAU, 24, Color(1, 0.76, 0.31, 0.8), 1.4, not economy)
 var wake: float = r * (1.7 + 1.9 * progress + 0.18 * sin(rock.order * 3.7 + progress * 19.0))
 var layers: int = 5 if economy else 9
 for i in range(layers, 0, -1):
  var fraction: float = float(i) / float(layers)
  var tail: Vector2 = core + Vector2.UP * wake * fraction
  draw_circle(tail, r * (1.0 - 0.76 * fraction), Color(1.0, 0.55 - 0.38 * fraction, 0.04, 0.68 - 0.58 * fraction))
 if not economy:
  draw_circle(core, r * 1.65, Color(1, 0.24, 0.02, 0.12))
  for i in 3:
   var age: float = fposmod(progress * 2.7 + i * 0.33 + rock.order * 0.43, 1.0)
   var spark: Vector2 = core + Vector2((-1.0 if i % 2 == 0 else 1.0) * r * (0.65 + age * 0.5), - age * wake)
   draw_circle(spark, 1.7 * (1.0 - age), Color(1, 0.83, 0.32, 1.0 - age))
 draw_circle(core, r * 1.24, Color(1, 0.37, 0.03, 0.34))
 draw_circle(core, r, Color("#ffb536"))
 draw_circle(core, r * 0.9, Color("#d53c12"))
 var light: Vector2 = Vector2(-0.24, 0.49) * r
 draw_circle(core + light * 0.19, r * 0.78, Color("#f45013"))
 draw_circle(core + light * 0.38, r * 0.58, Color("#ffbf47"))
 draw_circle(core + light * 0.58, r * 0.37, Color("#fff4ad"))
 draw_circle(core + light * 0.76, r * 0.16, Color("#fffde0"))
func draw_vessel() -> void:
 var p: Vector2 = combat.hero
 var wave: float = sin(combat.elapsed * 3.5)
 draw_circle(p + Vector2(0, 10), 12, Color("#03171b99"))
 if combat.guard_time > 0.0:
  draw_arc(p + Vector2(0, 9), 22, 0, TAU, 40, GOLD, 2, true)
 p.y += wave * 2
 glow(p, 25, Color("#3bffda20"))
 for d: float in [-1.0, 1.0]:
  draw_line(p + Vector2(4 * d, 2), p + Vector2(6 * d, 13 + wave * d), Color("#40ccbd"), 5, true)
  draw_line(p + Vector2(5 * d, -3), p + Vector2(10 * d, 5 + wave * d), Color("#8efce6"), 4, true)
 stamp(7, p)
func extra_fx(fx: Combat.Effect) -> void:
 var fade: float = clampf(fx.life / 0.48, 0.0, 1.0)
 var p: Vector2 = fx.to
 var frost:= Color(0.54, 0.95, 1.0, fade)
 var volt: Color = Color(fx.color, fade) if fx.color != Color.WHITE else Color(1.0, 0.81, 0.27, fade)
 match fx.kind:
  "rune", "staff_frost":
   var ice: bool = fx.kind == "staff_frost"
   var hue: Color = BLUE if ice else GOLD
   draw_line(fx.from, p, Color(hue, fade * fade), 2.0, not economy)
   if ice:
    var radius: float = combat.frost_radius() * (1.0 - fade * fade)
    draw_circle(p, radius, Color(BLUE, 0.16 * fade))
    for shard in 8:
     var ray: Vector2 = Vector2.from_angle(shard * TAU / 8)
     jewel(p + ray * radius, ray * 11, 4, Color(Color.WHITE, fade), Color(BLUE, fade))
   else:
    jewel(p, Vector2.UP * 11 * fade, 5, Color(hue, fade), Color(Color.WHITE, fade))
  "meteor_shard":
   draw_line(fx.from, p, Color(1, 0.5, 0.1, fade * 0.75), 2)
   draw_circle(p, 4 * fade, Color(1, 0.85, 0.35, fade))
   if not economy:
    draw_arc(p, 28 * (1.0 - fade * fade), 0, TAU, 14, Color(1, 0.45, 0.1, fade), 1.5)
  "meteor":
   var edge: float = fx.from.distance_to(p) * (1.0 - fade * fade)
   var flash_strength: float = maxf(0.0, 1.0 - (1.0 - fade) * 4.0)
   if flash_strength > 0.0:
    draw_circle(p, fx.from.distance_to(p) * 0.46, Color(1, 0.76, 0.22, 0.52 * flash_strength))
    draw_circle(p, fx.from.distance_to(p) * 0.25, Color(1, 0.98, 0.78, 0.96 * flash_strength))
   draw_circle(p, edge, Color(1, 0.26, 0.04, 0.32 * fade))
   draw_arc(p, edge, 0, TAU, 28, Color(1, 0.65, 0.12, fade), 4, not economy)
  "staff_burst":
   var radius: float = (64.0 if combat.right(2, 0) else 80.0) * (1.0 - fade * fade)
   draw_arc(p, radius, 0, TAU, 28, Color(0.85, 0.59, 1, fade), 4, not economy)
  "inherit", "legacy_hit":
   var transfer: bool = fx.kind == "inherit"
   var t: float = 1.0 - fade
   var soul: Vector2 = fx.from.lerp(p, t) + Vector2.UP * sin(t * PI) * (18.0 if transfer else 6.0)
   draw_line(fx.from.lerp(soul, 0.65), soul, Color(0.8, 0.49, 1.0, fade), 2.0)
   draw_circle(soul, 4.0, Color("#c68aff"))
   draw_circle(soul, 2.0, Color.WHITE)
  "decree_cut", "decree_hex":
   var tint: Color = Color("#ef527a") if fx.kind == "decree_cut" else Color("#b4fa51")
   draw_line(fx.from, p, Color(tint, fade), 2.5, not economy)
   draw_arc(p, 25.0 - 8.0 * fade, 0, TAU, 24, Color(tint, fade), 2, not economy)
  "decree_end":
   var reach: float = 28.0 if combat.duelist else 80.0
   draw_arc(p, reach * minf(1.0, (0.8 - fx.life) * 5.0), 0, TAU, 32, Color(GOLD, fade), 3, not economy)
  "imp_burst", "bone_burst":
   var heat: Color = AMBER if fx.kind == "imp_burst" else JADE
   var reach: float = 78.0 if fx.kind == "imp_burst" else 65.0
   var ring: float = reach * minf(1.0, (0.8 - fx.life) * 5.0)
   draw_circle(p, ring, Color(heat, fade * 0.32))
   draw_arc(p, ring, 0, TAU, 32, Color(heat, fade), 4, not economy)
  "rise", "cleave":
   var size: float = 54.0 if fx.kind == "cleave" else 18.0
   draw_arc(p, size * (1.0 - fade * fade), 0, TAU, 28, Color(JADE, fade), 2, not economy)
  "hex":
   var orb: Vector2 = fx.from.lerp(p, minf(1.0, (1.0 - fade) * 3.0))
   draw_circle(orb, 10, Color(0.6, 0.3, 1, fade * 0.5))
   draw_circle(orb, 5, Color(0.95, 0.75, 1, fade))
  "harvest":
   var radius: float = Combat.REACH if combat.rite(6, 0) else 129.0
   draw_circle(p, radius, Color(JADE, fade * 0.14))
   draw_arc(p, radius * (1.0 - fade * fade), 0, TAU, 48, Color(JADE, fade), 5, not economy)
  "detonate", "rocket", "volley", "crowd":
   var hue: Color = AMBER if fx.kind in ["rocket", "crowd"] else JADE
   if fx.kind == "volley":
    hue = Color("#cf97ff")
   var size: float = (85.0 if fx.kind == "volley" else combat.rocket_radius() if fx.kind in ["rocket", "crowd"] else combat.impact_radius()) * (1.0 - fade * fade)
   if fx.kind == "crowd":
    hue = Color("#ff582b")
    draw_arc(p, size * 0.72, 0, TAU, 42, Color(GOLD, fade), 5, not economy)
   draw_circle(p, size, Color(hue, fade * 0.22))
   draw_arc(p, size, 0, TAU, 42, Color(hue, fade), 4, not economy)
   for j in range(0, 9, 3 if economy else 1):
    var ray: Vector2 = Vector2.from_angle(TAU * j / 9.0)
    draw_line(p + ray * size * 0.55, p + ray * size, Color(GOLD, fade), 2, not economy)
  "nova":
   var r: float = 105.0 * (1.0 - fade * fade)
   draw_arc(p, r, 0, TAU, 56, frost, 4, not economy)
   for i in range(0, 16, 3 if economy else 1):
    var axis:= Vector2.from_angle(TAU * i / 16.0)
    jewel(p + axis * r, axis * 14, 5, frost, Color(0.18, 0.52, 1, fade))
  "fang", "shatter":
   var fiery: bool = fx.color == Combat.COLORS[3]
   if fiery:
    frost = Color(Combat.COLORS[3], fade)
   var close: float = clampf((fade - 0.68) * 3.2, 0.0, 1.0)
   var bright:= Color(0.96, 1, 1, fade)
   var edge: Color = Color(1, 0.2, 0.03, fade) if fiery else Color(0.12, 0.47, 1, fade)
   draw_arc(p, 24 + close * 18, 0, TAU, 40, frost, 2, not economy)
   for d: float in [-1.0, 1.0]:
    var jaw: Vector2 = p + Vector2(0, d * (18 + close * 30))
    draw_line(jaw + Vector2(-22, 0), jaw + Vector2(22, 0), edge, 5, not economy)
    for tooth: float in [-17.0, 0.0, 17.0]:
     var root: Vector2 = jaw + Vector2(tooth, 0)
     var tip:= Vector2(- tooth * 0.4, - d * (25.0 if tooth != 0 else 14.0))
     facet(root, Vector2(-7, 0), Vector2(7, 0), tip, bright)
     facet(root, Vector2.ZERO, Vector2(7, 0), tip, frost)
   if fx.kind == "shatter":
    for i in range(0, 12, 3 if economy else 1):
     var axis:= Vector2.from_angle(TAU * i / 12.0)
     jewel(p + axis * 65 * (1.0 - fade), axis * 9, 4, bright, edge)
   if not fx.show_caption:
    return
   var caption: String = "SHATTER" if fx.kind == "shatter" else "FROST FANG"
   if fiery:
    caption = "CINDER FANG"
   draw_string(ThemeDB.fallback_font, p + Vector2(-75, -54), caption, HORIZONTAL_ALIGNMENT_CENTER, 150, 17, bright)
  "arc":
   var path:= PackedVector2Array([fx.from])
   var side: Vector2 = fx.from.direction_to(p).orthogonal()
   for i in range(1, 8):
    path.append(fx.from.lerp(p, i / 8.0) + side * sin(i * 4.1 + fade * 6) * 7)
   path.append(p)
   if not economy:
    draw_polyline(path, Color(volt, fade * 0.5), 6, not economy)
   draw_polyline(path, volt, 2.5, not economy)
   draw_circle(fx.from, 4.0, Color(0.8, 1, 1, fade))
  "impact":
   draw_circle(p, 48, Color(volt, fade * 0.36))
   draw_arc(p, 48, 0, TAU, 40, volt, 3, not economy)
   for i in range(0, 6, 3 if economy else 1):
    var axis:= Vector2.from_angle(i * TAU / 6.0)
    draw_line(p, p + axis * 44, volt, 3, not economy)
   draw_polyline(PackedVector2Array([p + Vector2(24, -124), p + Vector2(-14, -60), p + Vector2(9, -65), p]), volt, 7, not economy)
func draw_fiend(foe: Combat.Enemy) -> void:
 var scale_factor: float = 1.65 if foe.boss else(1.42 if foe.elite else 1.0)
 var p: Vector2 = foe.position
 if combat.training and not foe.boss:
  var variant_id: int = 1 if foe.frozen > 0.0 else(2 if foe.shocked > 0.0 else 0)
  stamp(variant_id + (3 if foe.burn_ticks > 0 else 0), p)
  if combat.staff and foe.frozen > 0 and foe.shocked > 0:
   draw_arc(p, 19.0, 0, TAU, 16, Color("#d7a6ff"), 2.0, not economy)
  if foe == combat.decree_target:
   var crown: Color = [GOLD, Color("#ef527a"), Color("#b4fa51")][combat.decree_stage]
   var peak: Vector2 = p + Vector2.UP * 27
   draw_polyline(PackedVector2Array([peak + Vector2(-10, -8), peak + Vector2(-7, 0), peak + Vector2(7, 0), peak + Vector2(10, -8), peak + Vector2(4, -4), peak + Vector2(0, -11), peak + Vector2(-4, -4), peak + Vector2(-10, -8)]), crown, 2, not economy)
  if (combat == claws or combat.scythe) and foe.bleed_left > 0:
   draw_circle(p + Vector2(-8, -21), 3.8, Color("#ff4869"))
  for pip in foe.venom:
   draw_circle(p + Vector2(1 + pip * 6, -21), 2.6, Color("#b4fa51"))
  return
 var dark:= Color("#301934") if foe.boss else Color("#251e3b")
 var light:= Color("#da4c45") if foe.boss else Color("#a36fbf")
 if foe.frozen > 0.0:
  light = BLUE
  dark = Color("#274a83")
 draw_circle(p + Vector2(0, 6), 14 * scale_factor, Color("#060d19ac"))
 var bob: float = sin(combat.elapsed * 5.0 + p.x * 0.07)
 p.y += bob * 2
 for d: float in [-1.0, 1.0]:
  var edge:= Vector2(d * scale_factor, scale_factor)
  facet(p, edge * Vector2(3, -5), edge * Vector2(19, -8 + bob), edge * Vector2(12, 12), dark)
  facet(p, edge * Vector2(9, -4), edge * Vector2(19, -8 + bob), edge * Vector2(13, 2), light)
  facet(p, edge * Vector2(3, -7), edge * Vector2(14, -19), edge * Vector2(11, -2), GOLD if foe.boss else light)
  if foe.boss:
   jewel(p + edge * Vector2(15, 1), Vector2(0, 10), 7, Color("#8a3446"), Color("#451d37"))
   draw_line(p + edge * Vector2(10, -3), p + edge * Vector2(20, -6), GOLD, 2, not economy)
 jewel(p, Vector2(0, 16) * scale_factor, 13 * scale_factor, light, dark)
 facet(p, Vector2(-11, -4) * scale_factor, Vector2(11, -4) * scale_factor, Vector2(0, 12) * scale_factor, Color("#170f25"))
 for d: float in [-1.0, 1.0]:
  draw_line(p + Vector2(d * 2, 2) * scale_factor, p + Vector2(d * 7, -1) * scale_factor, Color("#ffdf76"), 2.5 * scale_factor, not economy)
 if foe.boss:
  for pip: int in foe.venom:
   draw_circle(p+Vector2(36,-12+pip*9),3.5,Color("#adfc62"))
  jewel(p - Vector2(0, 18), Vector2(0, 13), 6, GOLD, Color("#ff674b"))
 if foe.burn_ticks > 0:
  draw_arc(p, 21 * scale_factor, 0, TAU, 32, Combat.COLORS[3], 3, not economy)
  for spark in 3:
   var base: Vector2 = p + Vector2(spark * 9 - 9, -12)
   facet(base, Vector2(-4, 0), Vector2(4, 0), Vector2(2, -13 - 5 * sin(combat.elapsed * 12 + spark)), Combat.COLORS[3])
 if foe.brittle > 0.0:
  jewel(p - Vector2(0, 31 * scale_factor), Vector2(0, 6), 4, Color.WHITE, BLUE)
 if foe.shocked > 0.0:
  draw_polyline(PackedVector2Array([p + Vector2(14, -36), p + Vector2(7, -24), p + Vector2(16, -26), p + Vector2(10, -15)]), GOLD, 3, not economy)
 if foe.shocked > 0.0 or foe.exposed > 0.0:
  draw_arc(p, 18 * scale_factor, 0, TAU, 30, BLUE, 1.8, not economy)
 if foe.elite:
  draw_arc(p, 26, 0, TAU, 40, GOLD, 2, not economy)
  draw_string_outline(ThemeDB.fallback_font, p + Vector2(-45, -48), "ELITE", HORIZONTAL_ALIGNMENT_CENTER, 90, 16, 5, Color.BLACK)
  draw_string(ThemeDB.fallback_font, p + Vector2(-45, -48), "ELITE", HORIZONTAL_ALIGNMENT_CENTER, 90, 16, GOLD)
 var width: float = 49 if foe.boss or foe.elite else 28
 var bar: Vector2 = p - Vector2(width * 0.5, 22 * scale_factor + 4)
 draw_rect(Rect2(bar - Vector2.ONE, Vector2(width + 2, 6)), Color("#100e1d"))
 draw_rect(Rect2(bar, Vector2(width * foe.health / foe.maximum, 4)), Color("#ff7867") if foe.boss else Color("#e39dc8"))
func draw_blade(at: Vector2, direction: Vector2) -> void:
 draw_set_transform(view_origin() + at * view_scale(), direction.angle() if not direction.is_zero_approx() else - PI * 0.5, Vector2.ONE * view_scale())
 stamp(6, Vector2.ZERO)
const JADE: Color = Color("#38f5d5")
const AMBER: Color = Color("#ff934d")
func draw_scythe() -> void:
 var bone:= Color("#f7e8c3")
 var shade:= Color("#2b1c42")
 for warrior in combat.legion:
  var p: Vector2 = warrior.position
  var d: Vector2 = warrior.facing
  var stride: float = sin(combat.elapsed * 14.0) * 3.0 if warrior.walking else 0.0
  var flip: float = -1.0 if d.x < 0 else 1.0
  for charge in warrior.inherited.size():
   var bead: Vector2 = p + Vector2(6 * charge - 3 * (warrior.inherited.size() - 1), -26)
   draw_circle(bead, 3.5, Color("#32194c"))
   draw_circle(bead, 2.6, Color("#d39eff") if warrior.inherited[charge] > 1.0 else Color("#9872ab"))
  if warrior.kind >= Combat.Undead.SKELETON:
   if combat.rite(warrior.kind, 0):
    draw_arc(p, 20, 0, TAU, 20, GOLD, 2)
   if warrior.life < 1.0 and combat.volatile_unit(warrior.kind):
    draw_circle(p, 16 + 6 * sin(combat.elapsed * 20), Color("#ff784768"))
  if warrior.kind == Combat.Undead.LICH:
   p.y += sin(combat.elapsed * 3.5) * 3
   stamp(8 if flip > 0 else 9, p)
   continue
  if warrior.kind == Combat.Undead.HOUND:
   p += d * warrior.flash * 30
   for leg in [-7, 7]:
    draw_line(p + Vector2(leg, 0), p + Vector2(leg + stride, 10), shade, 5, not economy)
   stamp(10 if flip > 0 else 11, p)
   continue
  if warrior.kind == Combat.Undead.IMP:
   p.y += 3 * sin(combat.elapsed * 7.0 + p.x)
   stamp(14 if sin(combat.elapsed * 12) < 0 else 15, p)
   draw_circle(p + d * 4, 2.5, Color.WHITE)
   if warrior.flash > 0:
    draw_line(p, p + d * 24, AMBER, 3, not economy)
   draw_line(p + Vector2(-8, 11), p + Vector2(-8 + 2 * warrior.life, 11), AMBER, 2, not economy)
   continue
  draw_circle(p + Vector2.DOWN * 10, 11, Color(0, 0, 0, 0.4))
  for side: float in [-1.0, 1.0]:
   draw_line(p, p + Vector2(side * 5, 11 + stride * side), bone, 3, not economy)
  stamp(13 if warrior.kind == Combat.Undead.KNIGHT else 12, p)
  var sword: Vector2 = d.rotated(warrior.flash * 6.0)
  draw_line(p, p + sword * 10, bone, 4, not economy)
  draw_line(p + sword * 10, p + sword * 24, JADE, 3, not economy)
  if warrior.flash > 0:
   draw_arc(p, 24, d.angle() - 0.5, d.angle() + 1.2, 14, Color(JADE, warrior.flash * 4), 3, not economy)
  if warrior.kind != Combat.Undead.KNIGHT:
   draw_line(p + Vector2(-9, 17), p + Vector2(-9 + 18 * warrior.life / 12.0, 17), JADE, 2, not economy)
 var axis:= Vector2.from_angle(combat.reap_angle)
 var across:= axis.orthogonal() * combat.clockwise
 var swinging: bool = combat.reap_state == Combat.ReapState.SWING
 var pivot: Vector2 = combat.hero
 var tip: Vector2 = pivot + axis * (88.0 if swinging else 59.0)
 if swinging:
  for j in range(0, 12, 3 if economy else 1):
   var a: float = combat.reap_angle - combat.clockwise * minf(1.4, combat.reap_elapsed * 11) * j / 12.0
   draw_line(pivot + Vector2.from_angle(a) * 33, pivot + Vector2.from_angle(a) * 91, Color(JADE, 0.42 - j * 0.032), 8, not economy)
 draw_line(pivot + axis * 17, tip, shade, 9, not economy)
 draw_line(pivot + axis * 17, tip, GOLD, 3, not economy)
 var edge:= PackedVector2Array([tip - axis * 8 - across * 10, tip + axis * 6 - across * 5, tip + axis * 7 + across * 10, tip + across * 26, tip - axis * 22 + across * 40, tip - axis * 9 + across * 22, tip - axis * 6 + across * 7])
 draw_colored_polygon(edge, Color("#82dcbd"))
 draw_polyline(edge.slice(0, 5), Color.WHITE, 2, not economy)
 draw_circle(tip - axis * 3, 6, shade)
 draw_circle(tip - axis * 3, 3, JADE)
func draw_pair() -> void:
 if combat.drive > 0:
  draw_arc(combat.hero, 43, 0, TAU * combat.drive / 4.0, 56, AMBER, 3, not economy)
 for i in 2:
  var ally: Combat.Wisp = combat.spirits[i]
  if ally.life <= 0:
   continue
  var glow: Color = Color("#ba94ff") if i == 0 else AMBER
  var p: Vector2 = ally.position
  var d: Vector2 = ally.heading
  var n: Vector2 = d.orthogonal()
  draw_circle(p, 22, Color(glow, 0.15))
  draw_arc(p, 21, - PI * 0.5, TAU * ally.life / (6.0 + 0.75 * combat.ranks[4]) - PI * 0.5, 40, glow, 1.8, not economy)
  if i == 0:
   draw_line(p - d * 15, p + d * 20, glow, 6, not economy)
   draw_line(p - d * 12, p + d * 3, Color("#563889"), 10, not economy)
   draw_line(p - d * 5 + n * 7, p + d * 6 + n * 7, glow, 4, not economy)
   draw_circle(p + n * 7, 3, Color.WHITE)
  else:
   draw_line(p - d * 15, p + d * 14, glow, 15, not economy)
   draw_line(p - d * 9, p + d * 9, Color("#863841"), 11, not economy)
   draw_line(p - d * 6, p + d * 6, GOLD, 3, not economy)
  if ally.flash > 0:
   jewel(p + d * 18, d * 15, 7, Color.WHITE, glow)
 for i in 2:
  var unit: Combat.Wisp = combat.pair[i]
  var ink: Color = JADE if i == 0 else AMBER
  var axis: Vector2 = unit.heading
  var side: Vector2 = axis.orthogonal()
  var p: Vector2 = unit.position - axis * unit.flash * 48
  draw_circle(p, 17, Color(ink, 0.12))
  draw_line(p - axis * 6, p - axis * 10 + side * 13, Color("#1e1219"), 9, not economy)
  draw_line(p - axis * 6, p - axis * 10 + side * 13, ink.darkened(0.42), 5, not economy)
  draw_line(p - axis * 10, p + axis * 16, Color("#0d1623"), 13, not economy)
  draw_line(p - axis * 9, p + axis * 15, ink, 8, not economy)
  draw_line(p - axis * 3, p + axis * 12, Color("#24425c"), 3, not economy)
  draw_circle(p - axis * 6, 3, Color.WHITE)
  if unit.flash > 0:
   jewel(p + axis * 17, axis * 13, 6, Color.WHITE, ink)
 var sniper: Combat.Wisp = combat.spirits[0]
 if sniper.aim > 0 and combat.eligible(sniper.target, Combat.PAIR_RANGE):
  var lock_center: Vector2 = sniper.target.position + Vector2.UP * 4
  var fraction: float = clampf(sniper.aim / Combat.AIM_SECONDS, 0, 1)
  var ring: float = lerpf(40, 18, fraction)
  var scope: Color = Color("#e9afff").lerp(Color("#ff5950"), fraction)
  draw_arc(lock_center, ring, - PI / 2, - PI / 2 + TAU * fraction, 48, scope, 3, not economy)
  for j in 4:
   var ray: Vector2 = Vector2.from_angle(j * PI / 2)
   draw_line(lock_center + ray * (ring - 6), lock_center + ray * (ring + 6), scope, 2, not economy)
  draw_circle(lock_center, 2.5, scope)
 for spark in combat.sparks:
  var tint: Color = JADE if spark.side == 0 else AMBER
  if spark.spirit == 0:
   tint = Color("#ba94ff")
   draw_line(spark.position - spark.direction * 29, spark.position, Color(tint, 0.7), 5, not economy)
  if spark.spirit == 1:
   tint = AMBER
   draw_circle(spark.position, 7, AMBER)
  if spark.surge:
   draw_arc(spark.position, 8, 0, TAU, 16, Color.WHITE, 1.5, not economy)
  draw_circle(spark.position, 9, Color(tint, 0.24))
  draw_line(spark.position - spark.direction * 10, spark.position, tint, 5, not economy)
  draw_circle(spark.position, 4.0 if spark.surge else 2.8, Color.WHITE)
var sample_start: int = 0
var frames_drawn: int = 0
var sim_usec: int = 0
var last_draw: int = 0
var worst_gap: int = 0
func sample_frame() -> void:
 if not OS.has_feature("web"):
  return
 var now: int = Time.get_ticks_msec()
 if not running or last_draw == 0 or now - last_draw > 2000:
  sample_start = now
  frames_drawn = 0
  sim_usec = 0
  worst_gap = 0
  last_draw = now if running else 0
  if not running:
   JavaScriptBridge.eval("window.mvhMeter?.(0,0,0)", true)
  return
 worst_gap = maxi(worst_gap, now - last_draw)
 last_draw = now
 frames_drawn += 1
 var span: int = now - sample_start
 if span >= 1000:
  if not economy:
   slow_windows = slow_windows + 1 if frames_drawn * 1000 < span * 48 else 0
   if slow_windows >= 2:
    economy = true
  JavaScriptBridge.eval("window.mvhMeter?.(%d,%d,%.2f,%d)" % [roundi(frames_drawn * 1000.0 / span), worst_gap, sim_usec * 0.001 / frames_drawn, int(economy)], true)
  sample_start = now
  frames_drawn = 0
  sim_usec = 0
  worst_gap = 0
func _draw() -> void:
 sample_frame()
 if combat.blades.is_empty():
  return
 draw_set_transform(view_origin(), 0.0, Vector2.ONE * view_scale())
 temple()
 if combat.anchored:
  var center: Vector2 = combat.enemies[0].position
  draw_arc(center, 36, 0, TAU, 48, GOLD, 3, not economy)
  for point in combat.danger:
   draw_circle(point, Combat.DANGER_RADIUS, Color("#fa342c66"))
   draw_arc(point, Combat.DANGER_RADIUS, 0, TAU, 48, Color("#ff7263"), 2, not economy)
   draw_arc(point, Combat.DANGER_RADIUS * combat.warning_time / 1.25, 0, TAU, 48, Color.WHITE, 2, not economy)
 var range_radius: float = combat.sweep_range() if combat.style == Combat.Style.MELEE else Combat.RANGED_RANGE
 if combat.staff:
  range_radius = Combat.STAFF_RANGE
 if combat.scythe:
  range_radius = Combat.REACH
 if combat.pistols:
  range_radius = Combat.PAIR_RANGE
 draw_arc(combat.hero, range_radius, 0, TAU, 40 if economy else 81, Color("#7ddcf752"), 1.0, not economy)
 if combat.style == Combat.Style.MELEE and not combat.scythe and combat != claws:
  draw_arc(combat.hero, Combat.PLAYER_DETECTION, 0, TAU, 96, Color("#f4c77e99"), 1.6, not economy)
 for storm in combat.storms:
  var radius: float = combat.storm_radius()
  var charge: float = clampf(storm.wait / 0.75, 0.0, 1.0)
  draw_circle(storm.position, radius, Color(0.27, 0.19, 0.86, 0.22 + 0.28 * charge))
  draw_arc(storm.position, radius, 0, TAU, 56, Color("#a897ff"), 2, not economy)
  draw_arc(storm.position, radius * (1.0 - charge), 0, TAU, 44, Color(0.55, 0.94, 1, charge), 2, not economy)
  for i in (1 if economy else 4):
   var phase: float = combat.elapsed * 2.7 + i * PI * 0.5
   var fork:= PackedVector2Array()
   for j in 9:
    fork.append(storm.position + Vector2.from_angle(phase + j * 0.13) * radius * (0.75 + 0.13 * sin(j * 7.8 + phase * 4)))
   if not economy:
    draw_polyline(fork, Color("#7861ffd0"), 5, not economy)
   draw_polyline(fork, Color("#bfefff"), 1.6, not economy)
 if combat.mark_time > 0.0:
  draw_arc(combat.mark, 48, 0, TAU, 48, GOLD, 2, not economy)
  draw_arc(combat.mark, 48 * combat.mark_time / 0.45, 0, TAU, 48, Color.WHITE, 2, not economy)
 for field: Combat.EmberField in combat.fields:
  var glow: float = minf(1.0, field.life * 2.0)
  draw_circle(field.center, field.radius, Color(0.97, 0.21, 0.03, 0.1 * glow))
  draw_arc(field.center, field.radius, 0, TAU, 24, Color(1, 0.34, 0.05, 0.43 * glow), 1.4)
  for ember in 4:
   var phase: float = fposmod(combat.elapsed * 1.5 + ember * 0.29, 1.0)
   var pos: Vector2 = field.center + Vector2.from_angle(ember * 2.4) * field.radius * 0.68
   draw_line(pos, pos + Vector2.UP * (3 + phase * 10), Color(1, 0.63, 0.12, glow * (1 - phase)), 2)
 for effect in combat.effects:
  if effect.kind != "":
   if effect.kind != "fang" and effect.kind != "shatter":
    extra_fx(effect)
   continue
  var tint: Color = effect.color
  tint.a = clampf(effect.life * 3, 0.0, 1.0)
  if effect.bolt_damage >= 0.0:
   continue
  if effect.from == effect.to:
   var sweep_size: float = combat.sweep_range() * (1.0 - tint.a * 0.5)
   var spin: float = (1.0 - tint.a) * TAU
   draw_arc(effect.from, sweep_size, spin, spin + PI * 1.6, 44, tint, 3, not economy)
   if not economy:
    draw_arc(effect.from, sweep_size - 6, spin + 1.2, spin + PI * 1.6, 36, Color(0.1, 1, 0.87, tint.a * 0.5), 5, not economy)
  else:
   draw_line(effect.from, effect.to, tint, 3.0, not economy)
   if effect.from.distance_to(effect.to) > 200.0:
    var axis: Vector2 = effect.from.direction_to(effect.to)
    for shard in range(0, 9, 3 if economy else 1):
     var point: Vector2 = effect.from.lerp(effect.to, float(shard + 1) / 10.0)
     var length_px: float = 8.0 + 6.0 * sin(shard * 2.3 + tint.a)
     jewel(point, axis * length_px, 4.5, tint, tint.darkened(0.4))
 for enemy in combat.enemies:
  if enemy.health <= 0.0:
   continue
  draw_fiend(enemy)
  if enemy.boss and enemy.bleed_left>0:
   var stacks: int = combat.wounds.get(enemy,0)
   if stacks>0:
    draw_string(ThemeDB.fallback_font,enemy.position+Vector2(-100,60),("Bleed %d/5 · +%d%% taken" % [stacks,2*stacks] if combat==claws else "Bleed +%d%%" % (2*stacks)),HORIZONTAL_ALIGNMENT_CENTER,200,19,Color("#ff93a4"))
  if enemy.seal > 0:
   var tip: Vector2 = enemy.position + Vector2.UP * 29
   jewel(tip, Vector2.UP * 9, 6, JADE, Color.WHITE)
   draw_arc(enemy.position, 19, 0, TAU * enemy.seal / 3, 32, JADE, 2, not economy)
 for fx in combat.effects:
  if fx.kind == "fang" or fx.kind == "shatter":
   extra_fx(fx)
 draw_vessel()
 if combat.staff:
  for rock: Combat.Meteor in combat.meteors:
   draw_falling_meteor(rock)
  var axis:= Vector2.from_angle(combat.staff_angle)
  var side:= axis.orthogonal()
  var tip: Vector2 = combat.staff_pos + axis * 22
  var shade: Color = BLUE if combat.staff_element() == 0 else Color("#cb94ff") if combat.staff_element() == 1 else GOLD
  draw_line(tip - axis * 46, tip, Color("#392940"), 7, not economy)
  draw_line(tip - axis * 46, tip, GOLD, 3, not economy)
  draw_arc(tip, 12, combat.staff_angle + 0.8, combat.staff_angle + TAU - 0.8, 22, GOLD, 2.6, not economy)
  for flank in [-1, 1]:
   jewel(tip + side * 12 * flank, axis * 7, 3, GOLD, shade)
  draw_circle(tip, 8 + combat.staff_flash * 44, Color(shade, 0.22))
  jewel(tip, axis * 12, 6, Color.WHITE, shade)
 elif combat.scythe:
  draw_scythe()
 elif combat == claws:
  draw_predator()
  for index: int in 2:
   _draw_talon(index)
 elif combat.pistols:
  draw_pair()
 else:
  var hinge: Vector2 = combat.hero + Vector2(28, -7)
  for rib in Combat.BLADE_COUNT:
   var rest: Vector2 = combat.dock(rib)
   if combat.blades[rib].position.distance_to(rest) < 3.0:
    draw_line(hinge, rest, Color("#f6c878bb"), 1.4, not economy)
  draw_circle(hinge, 4, GOLD)
  draw_circle(hinge, 2, Color("#125957"))
  for index in Combat.BLADE_COUNT:
   var blade: Combat.Blade = combat.blades[index]
   var direction: Vector2 = blade.position - (combat.hero + Vector2(28, -7))
   if combat.eligible(blade.target):
    direction = blade.target.position - blade.position
   if blade.position.distance_to(combat.dock(index)) > 8.0:
    draw_line(blade.position - direction.normalized() * 18, blade.position, Color("#74ebec81"), 3, not economy)
   draw_blade(blade.position, direction)
   draw_set_transform(view_origin(), 0, Vector2.ONE * view_scale())
 for echo in combat.echoes:
  var hue: Color = JADE if echo.side == 0 else AMBER if echo.side == 1 else BLUE
  draw_line(echo.position - echo.direction * 14, echo.position, Color(hue, 0.65), 3, not economy)
  if combat.pistols:
   draw_circle(echo.position, 4, hue)
   draw_circle(echo.position, 2, Color.WHITE)
  else:
   jewel(echo.position, echo.direction * 10, 3, Color.WHITE, hue)
 for bolt in combat.effects:
  if bolt.bolt_damage < 0.0:
   continue
  var fade: float = clampf(bolt.life / 0.32, 0.0, 1.0)
  var point: Vector2 = bolt.to
  var arc:= PackedVector2Array([bolt.from, point + Vector2(-8, -36), point + Vector2(6, -39), point + Vector2(-4, -18), point + Vector2(4, -21), point])
  if not economy:
   draw_polyline(arc, Color(1.0, 0.65, 0.04, fade * 0.65), 6.0, not economy)
  draw_polyline(arc, Color(1, 1, 1, fade), 2.0, not economy)
  draw_arc(point, 5.0 + 17.0 * (1.0 - fade), 0, TAU, 24, Color(0.6, 0.95, 1, fade), 2, not economy)
  var label_pos: Vector2 = point + Vector2(7, -23 - 18 * (1.0 - fade))
  var amount: String = "%.1f" % bolt.bolt_damage
  draw_string_outline(ThemeDB.fallback_font, label_pos, amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, fade))
  draw_string(ThemeDB.fallback_font, label_pos, amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.86, 0.28, fade))
 for flash in combat.effects:
  if flash.kind == "rupture":
   var progress: float = 1.0 - flash.life / 0.8
   var radius_fx: float = 75.0 * minf(1.0, progress * 3.0)
   draw_circle(flash.to, radius_fx, Color(0.55, 0.24, 1.0, 0.36 * (1.0 - progress)))
   draw_arc(flash.to, radius_fx, 0, TAU, 48, Color(BLUE, 1.0 - progress), 4, not economy)
   for ray in range(0, 10, 3 if economy else 1):
    var dir: Vector2 = Vector2.from_angle(TAU * ray / 10.0)
    draw_line(flash.to + dir * radius_fx * 0.55, flash.to + dir * radius_fx, Color(Combat.COLORS[2], 1.0 - progress), 3, not economy)
 draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
 for flash in combat.effects:
  if combat==claws and flash.kind in ["Bleed","Poison","Crimson Cyclone"] and flash.life<0.58:
   continue
  if flash.amount <= 0.0:
   continue
  var fire: bool = flash.kind == "burn_tick"
  var flame: bool = flash.kind == "fire_number"
  var ice: bool = flash.kind == "ice_number"
  var color: Color = Combat.COLORS[3] if fire or flame else BLUE if ice else Color("#ffe76d")
  var label: String = ("Burn " if fire else "Fire " if flame else "Ice " if ice else "Burst ") + ("%.1f" % flash.amount)
  if flash.kind in ["imp_burst", "bone_burst"]:
   label = ("Imp " if flash.kind == "imp_burst" else "Bone ") + ("%.0f" % flash.amount)
   color = AMBER if flash.kind == "imp_burst" else JADE
  if flash.kind == "decree_end":
   label = "Decree %.0f" % flash.amount
   color = GOLD
  if flash.kind == "sentence":
   label = "Reap %.0f" % flash.amount
   color = JADE
  var pos: Vector2 = view_origin() + flash.to * view_scale() + Vector2(-50, (-12 if fire else -32 if ice else -52) - 30 * (1.0 - flash.life / 0.8))
  if combat.pistols:
   pos.y = maxf(178, pos.y + 27.0)
   label = "%.0f" % flash.amount
   if flash.kind in ["headshot", "crowd_hit"]:
    label = ("HEADSHOT " if flash.kind == "headshot" else "SWARM +35%  ") + label
    color = Color("#f3c9ff") if flash.kind == "headshot" else GOLD
    pos.x = clampf(pos.x - 30, 0, 240)
    pos.y = clampf(pos.y - 26, 195, 590)
    draw_string_outline(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 5, Color.BLACK)
    draw_string(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, color)
    continue
   if flash.kind == "sniper_number":
    color = Color("#ceafff")
   elif flash.kind == "rocket_number":
    color = AMBER
   else:
    color = JADE
  if combat == claws:
   label = "%.1f" % flash.amount
   if flash.kind in ["Evisceration","Open Wounds","Deep Rupture"]:
    pos.y -= 18 if flash.kind=="Evisceration" else 0
    label = ("Rip " if flash.kind=="Evisceration" else "Echo ") + label
   color = JADE if flash.kind in ["Poison","Blade Dance","Crimson Cyclone"] else (Color("#ff849d") if flash.kind in ["Bleed","Evisceration","Open Wounds","Blood Hunt"] else Color.WHITE)
   pos.y += 29
   pos.x += 12 if flash.kind=="Bleed" else (-13 if flash.kind=="Poison" else 0)
  pos.y = clampf(pos.y,190,593)
  pos.x = clampf(pos.x, 0, 300)
  draw_string_outline(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, 100, 12 if fire else 15, 5, Color.BLACK)
  draw_string(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, 100, 12 if fire else 15, color)
 draw_rect(Rect2(0, 0, 400, 151), Color("#0c1925"))
 draw_rect(Rect2(0, 604, 400, 116), Color("#0c1925"))
 draw_rect(Rect2(0, 147, 400, 4), Color("#261e2a"))
 draw_rect(Rect2(0, 147, 400 * combat.health / combat.max_hp(), 4), Color("#ec7367"))
 var threshold: int = 4 if combat.style == Combat.Style.MELEE else combat.storm_strikes_required()
 var progress: float = float(combat.souls) / 4.0 if combat.scythe else float(combat.count) / threshold
 if combat.pistols:
  progress = float(combat.actions % 20) / 20.0 if combat.ranks[3] > 0 else 0.0
 if combat.staff:
  progress = (combat.actions % 4) / 4.0
 if combat == claws:
  progress = minf(1.0,claws.rampage/4.0) if claws.rampage>0 else claws.fury/100.0
 draw_rect(Rect2(0, 151, 400.0 * progress, 3), (Color("#ff562d") if claws.rampage>0 else GOLD) if combat==claws else BLUE)
 draw_line(Vector2(0, 604), Vector2(400, 604), Color("#725d45"))
 if combat.pistols:
  for i in 2:
   if combat.ranks[18 + i] == 0:
    continue
   var spirit: Combat.Wisp = combat.spirits[i]
   var label: String = ("Sniper" if i == 0 else "Launcher") + (" · %.1fs" % spirit.life if spirit.life > 0 else " · %d / %d" % [combat.actions % combat.summon_limit(i), combat.summon_limit(i)])
   if i == 0 and spirit.aim > 0:
    label = "Lock  %.1fs" % (Combat.AIM_SECONDS - spirit.aim)
   draw_string(ThemeDB.fallback_font, Vector2(15 + 190 * i, 173), label, HORIZONTAL_ALIGNMENT_CENTER, 180, 13, GOLD if i == 0 else BLUE)
 elif combat.staff:
  for stage in 4:
   var name_text: String = "Frost" if stage == 0 and combat.ranks[3] > 0 else "Spark" if stage == 2 and combat.ranks[18] > 0 else "Bolt"
   var active: bool = stage == combat.actions % 4
   draw_string(ThemeDB.fallback_font, Vector2(10 + 95 * stage, 174), ("› " if active else "") + name_text, HORIZONTAL_ALIGNMENT_CENTER, 95, 13, GOLD if active else PALE)
 elif combat.scythe:
  var stance: String = ("Focus" if combat.duelist else "Cleave") + ("  ·  Harvest" if combat.ranks[18] > 0 else "") + ("  ·  Sentence" if combat.ranks[19] > 0 else "")
  if combat.decree_target != null:
   stance = "Royal Decree   ·   " + str(["Knight → Bleed", "Lich → Poison", "Hound → Finish"][combat.decree_stage])
  draw_string(ThemeDB.fallback_font, Vector2(12, 173), stance, HORIZONTAL_ALIGNMENT_CENTER, 376, 13, GOLD)
 elif combat == claws:
  var banner: String = "Predator Leap   ·   Move into range"
  if claws.swings>0:
   banner = "Savage Claws   ·   %d / 4" % (claws.swings%4)
  if claws.spin_left>0:
   banner = "Crimson Cyclone   %.1fs" % claws.spin_left
  if claws.banner_left>0:
   banner = claws.banner
  if claws.rampage>0:
   banner = "RAMPAGE    /    "+banner
  if claws.rage_flash>0:
   banner = "PRIMAL RAMPAGE"
  draw_string(ThemeDB.fallback_font,Vector2(12,173),banner,HORIZONTAL_ALIGNMENT_CENTER,376,13,GOLD)
 elif not menu.visible:
  for slot: int in [1, 2]:
   if combat.ranks[17 + slot] == 0:
    continue
   var name_text: String = ("Ice Nova" if slot == 1 else "Frost Fang") if combat.style == Combat.Style.MELEE else("Blade Relay" if slot == 1 else "Skyfall")
   var threshold_hits: int = combat.interval(slot)
   var x_pos: float = 12.0 if slot == 1 else 206.0
   draw_rect(Rect2(x_pos, 157, 182, 23), Color("#061321d0"))
   draw_string(ThemeDB.fallback_font, Vector2(x_pos, 173), "%s   %d / %d" % [name_text, combat.actions % threshold_hits, threshold_hits], HORIZONTAL_ALIGNMENT_CENTER, 182, 12, BLUE if slot == 1 else GOLD)
 if dragging:
  draw_arc(drag_origin, 25, 0, TAU, 32, Color("#e2eef166"), 1.0, true)
  draw_circle(drag_origin + input_vector * 24, 8, Color("#e2eef199"))
var report: ColorRect
var report_table: VBoxContainer
var report_summary: Label
var report_detail: Label
var report_filter: Button
var report_headers: Array[Button] = []
var report_focus: String = ""
var report_elite: bool = false
var descending: bool = true
const HEADINGS: Array[String] = ["Source", "Total", "DPS", "Hits", "%"]
const WIDTHS: Array[int] = [133, 68, 61, 48, 56]
func report_btn(x: int, y: int, w: int, title: String) -> Button:
 var btn: Button = make_button(Vector2(x, y), Vector2(w, 32), title)
 btn.reparent(report, false)
 for key: StringName in ["normal", "hover", "disabled", "pressed"]:
  var box: StyleBox = btn.get_theme_stylebox(key)
  box.content_margin_left = 2
  box.content_margin_right = 2
 btn.add_theme_font_size_override("font_size", 11)
 return btn
func build_report() -> void:
 report = ColorRect.new()
 report.position = Vector2(6, 154)
 report.size = Vector2(388, 449)
 report.color = Color("#091925fc")
 add_child(report)
 report.hide()
 report_summary = make_label(Vector2(10, 7), "", 14, GOLD)
 report_summary.reparent(report, false)
 report_filter = report_btn(280, 8, 98, "All targets")
 report_filter.pressed.connect(func () -> void:
  report_elite = not report_elite
  report_focus = ""
  update_report())
 var x: int = 6
 for i in 5:
  var btn: Button = report_btn(x, 52, WIDTHS[i] - 2, HEADINGS[i])
  report_headers.append(btn)
  if i == 2:
   btn.pressed.connect(sort_report)
  else:
   btn.disabled = true
   btn.add_theme_color_override("font_disabled_color", PALE)
  x += WIDTHS[i]
 var scroller: ScrollContainer = ScrollContainer.new()
 scroller.position = Vector2(6, 88)
 scroller.size = Vector2(381, 251)
 scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 report.add_child(scroller)
 report_table = VBoxContainer.new()
 report_table.add_theme_constant_override("separation", 2)
 scroller.add_child(report_table)
 report_detail = make_label(Vector2(10, 346), "", 12, PALE)
 report_detail.reparent(report, false)
 report_detail.add_theme_constant_override("line_spacing", 3)
func sort_report() -> void:
 descending = not descending
 update_report()
func focus_source(key: String) -> void:
 report_focus = key
 update_report()
func update_report() -> void:
 var book: Dictionary[String, Combat.Contribution] = combat.elite_ledger if report_elite else combat.ledger
 var duration: float = maxf(combat.measured_time, 1e-05)
 var total: float = 0.0
 for entry: Combat.Contribution in book.values():
  total += entry.total
 report_filter.visible = encounter == Combat.Encounter.MIXED
 report_filter.text = "Elite only" if report_elite else "All targets"
 report_summary.text = "%.1f Combat DPS   ·   %.2f s\n%.1f damage   ·   %d sources" % [total / duration, duration, total, book.size()]
 for i in 5:
  report_headers[i].text = HEADINGS[i] + ((" v" if descending else " ^") if i == 2 else "")
 for child in report_table.get_children():
  report_table.remove_child(child)
  child.queue_free()
 var keys: Array[String] = book.keys()
 keys.sort_custom(func (a: String, b: String) -> bool:
  var left: float = book[a].total
  var right: float = book[b].total
  if left == right:
   return a < b
  return left > right if descending else left < right)
 if not book.has(report_focus):
  report_focus = keys[0] if not keys.is_empty() else ""
 for key in keys:
  var item: Combat.Contribution = book[key]
  var selected: bool = key == report_focus
  var row: Button = report_btn(0, 0, 366, "")
  row.reparent(report_table, false)
  row.custom_minimum_size = Vector2(366, 33)
  row.toggle_mode = true
  row.set_pressed_no_signal(selected)
  row.pressed.connect(focus_source.bind(key))
  var share: float = item.total / maxf(total, 1e-05)
  var stripe: ColorRect = ColorRect.new()
  stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
  stripe.position = Vector2(4, 29)
  stripe.size = Vector2(358 * share, 2)
  stripe.color = GOLD if selected else BLUE
  row.add_child(stripe)
  var values: Array[String] = [key, "%.1f" % item.total, "%.1f" % (item.total / duration), str(item.hits), "<0.1%" if share < 0.001 else "%.1f%%" % (share * 100)]
  var x: int = 0
  for i in 5:
   var cell: Label = make_label(Vector2(x + 4, 7), values[i], 11, GOLD if selected else PALE)
   cell.reparent(row, false)
   cell.size = Vector2(WIDTHS[i] - 9, 19)
   cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
   x += WIDTHS[i]
 if report_focus.is_empty():
  report_detail.text = "No damage recorded for this target yet."
  return
 var source: Combat.Contribution = book[report_focus]
 var note: String = "Direct damage"
 if PATH_NAMES.has(report_focus):
  note = ["Lightning Storm", "Blade Relay", "Skyfall", "Blade Cascade", "Ice Nova", "Frost Fang", "Overdrive", "Phantom Sniper", "Spectral Launcher"][floori(PATH_NAMES.find(report_focus) / 10.0)]
 match report_focus:
  "Predator Leap": note = "Opener · Haste for 1.5s"
  "Savage Claws": note = "Every fourth attack hits twice"
  "Blade Dance": note = "8 cuts · Pierces on the way"
  "Blood Hunt": note = "Bleeding kill · Three cuts"
  "Crimson Cyclone": note = "Full circle · 10 ticks in 2.5s"
  "Evisceration": note = "Bleed · +32% × crit chance"
  "Open Wounds": note = "Echoes bleed without consuming it"
  "Deep Rupture": note = "Bonus damage on bleeding foes"
  "Primal Rampage": note = "Close-range cleave"
  "Poison": note = "Half-second ticks · 3 stacks"
  "Bleed": note = "0.5s ticks · 5 boss wound levels" if combat==claws else "Half-second ticks · Boss vulnerability"
  "Hoarfrost": note = "Freeze · Step 1"
  "Chain Spark": note = "Shock · Step 3"
  "Stormbreak": note = "Freeze + Shock · %d bursts" % combat.blast_count
  "Meteor Fragments": note = "%d shards · 32%% each" % combat.shards_cast
  "Molten Ground": note = "4s · Strongest field per tick"
  "Wildfire": note = "Scorched enemy death"
  "Meteor": note = "%d volleys · %d drops each" % [combat.casts[3], combat.meteor_count()]
  "Rune Bolt": note = "Basic staff attack"
  "Soul Inheritance": note = "%d / %d used" % [combat.inherited_spent, combat.inherited_total]
  "Royal Decree": note = "%d / %d finished" % [combat.decree_finished, combat.decree_count]
  "Reaper Scythe": note = "One soul per successful swing"
  "Grave Knight": note = "Permanent · Cleave"
  "Lich": note = "Permanent · Ranged magic"
  "Hellhound": note = "Permanent · Fast pursuit"
  "Blood Imp": note = "20% per hit · %d summons" % combat.imp_calls
  "Bone Legion": note = "4 souls · 12s · Max %d" % combat.limit_for(Combat.Undead.SKELETON)
  "Soul Harvest": note = "Four souls · Area damage"
  "Death Sentence": note = "Four souls · Single target"
  "Extra Target": note = "Full basic damage · No triggers"
  "Ricochet": note = "Up to three extra targets per shot"
  "Twin Surge": note = "Every fifth shot per pistol"
  "Viper": note = "Fast hits · Critical hits mark"
  "Titan": note = "Heavy hits · Consumes marks"
  "Mark & Impact": note = "Titan hit a marked target"
  "Phantom Sniper": note = "%d Headshots · x3" % combat.headshots
  "Spectral Launcher": note = "%d Swarm blasts · +35%%" % combat.crowd_blasts
  "Kill Burst": note = "On-kill explosions · %d triggered" % combat.death_count
  "Freeze + Shock": note = "Elemental bursts · %d triggered" % (combat.blast_count - combat.death_count)
  "Fang Shatter": note = "Splash on frozen or Brittle targets"
  "Skyfall Burn": note = "Burn ticks on a shocked target"
  "Lightning Storm": note = "Storm pulses · %d storms cast" % combat.casts[0]
  "Static Guard", "Frost Guard": note = "Retaliation during Guard"
 report_detail.text = "%s   ·   %s\nAvg %.1f   ·   Peak %.1f   ·   Crits %d   ·   Kills %d\nShock bonus included: %.1f\nKill bursts %d   ·   Freeze + Shock %d" % [report_focus, note, source.total / source.hits, source.peak, source.crits, source.kills, source.shock_bonus, combat.death_count, combat.blast_count - combat.death_count]
const LEFT: Array[String] = ["Steel Arc", "Quick Wrist", "Folded Guard", "Blade Cascade", "Wider Cascade", "Frost Pressure", "Wide Arc", "Braced Pivot", "Frost Guard"]
const RIGHT: Array[String] = ["Honed Edge", "Gale", "Slipstream", "Lightning Storm", "Storm Reach", "Conductivity", "Swarm Training", "Storm Shelter", "Static Guard"]
const BOTH: Array[String] = ["Force", "Keen Eye", "Light Step", "Full Bloom", "Precision", "Endurance", "Moving Guard", "Renewal", "Second Breath"]
const M: Array[String] = ["Sweep damage", "Attack speed", "Health and armor", "Every 4 sweeps", "+2 width per ray per rank", "+10% freeze duration per rank", "+5 sweep radius per rank", "2s Guard every 4 sweeps", "First hit taken during Guard: cold burst"]
const R: Array[String] = ["Blade damage", "Attack speed (blade recovery)", "Blade flight speed", "18–30 blade hits", "56 radius, then +6 per extra rank", "+3% Shock chance per rank", "Active blades by rank  7 / 8 / 9 / 10 / 12", "2s Guard every 18–30 blade hits", "First hit taken during Guard: lightning arc"]
const B: Array[String] = ["Damage (all attacks and skills)", "Critical chance", "Movement speed", "Damage (all attacks and skills)", "Critical multiplier", "Health", "Dodge", "Health regeneration", "Healing on dodge (5s cooldown)"]
func menu_button(x: float, y: float, w: float, title: String) -> Button:
 var btn: Button = make_button(Vector2(x, y), Vector2(w, 38), title)
 btn.reparent(menu, false)
 for state: StringName in ["normal", "hover", "pressed", "disabled"]:
  var skin: StyleBox = btn.get_theme_stylebox(state)
  skin.content_margin_left = 1
  skin.content_margin_right = 1
 btn.add_theme_font_size_override("font_size", 12)
 return btn
func menu_label(x: float, y: float, title: String, tint: Color) -> Label:
 var line: Label = make_label(Vector2(x, y), title, 13, tint)
 line.reparent(menu, false)
 return line
func build_menu() -> void:
 menu = ColorRect.new()
 menu.size = Vector2(400, 720)
 menu.color = Color("#0c1925")
 add_child(menu)
 menu.hide()
 budget = menu_label(34, 96, "", GOLD)
 menu_button(298, 85, 68, "Close").pressed.connect(func () -> void: menu.hide())
 budget.add_theme_font_size_override("font_size", 14)
 for i in combat.caps().size():
  var pos: Vector2 = node_center(i)
  var dec: Button = menu_button(292, 477, 44, "−")
  var btn: Button = menu_button(pos.x - 23, pos.y - 22, 56, "")
  var inc: Button = menu_button(342, 477, 44, "+")
  btn.draw.connect(draw_icon.bind(i))
  for step_button: Button in [dec, inc]:
   step_button.add_theme_font_size_override("font_size", 14)
   step_button.size = Vector2(29, 27)
  btn.size = Vector2(56, 52)
  btn.scale = Vector2(0.83, 0.83)
  btn.clip_text = false
  dec.pressed.connect(edit_rank.bind(i, -1))
  inc.pressed.connect(edit_rank.bind(i, 1))
  minus.append(dec)
  plus.append(inc)
  btn.toggle_mode = true
  btn.pressed.connect(select_node.bind(i))
  cells.append(btn)
 info = menu_label(16, 475, "", PALE)
 info.add_theme_font_size_override("font_size", 14)
 info.add_theme_constant_override("line_spacing", 2)
 menu.draw.connect(draw_paths)
 menu_button(34, 572, 62, "AoE").pressed.connect(load_preset.bind(false))
 menu_button(102, 572, 64, "Boss").pressed.connect(load_preset.bind(true))
 menu_button(172, 572, 80, "Hybrid").pressed.connect(load_hybrid)
 menu_button(258, 572, 108, "Refund All").pressed.connect(func () -> void:
  combat.extra_rank = 0
  draft.fill(0)
  apply_build()
  pick(chosen))
 for i in 4:
  var companion: Button = menu_button(34 + i * 84, 632, 80, ["Knight", "Lich", "Hound", "Scythe"][i])
  companion.pressed.connect(open_rite.bind(i if i < 3 else 5))
  rite_buttons.append(companion)
 extra_caption = menu_label(35, 633, "", GOLD)
 extra_note = menu_label(35, 671, "100% damage · Other targets · No triggers", PALE)
 extra_minus = menu_button(264, 621, 44, "−")
 extra_plus = menu_button(322, 621, 44, "+")
 extra_minus.pressed.connect(edit_extra.bind(-1))
 extra_plus.pressed.connect(edit_extra.bind(1))
 build_card()
 build_paths()
 warning_layer = ColorRect.new()
 warning_layer.size = Vector2(400, 720)
 warning_layer.color = Color("#020810e8")
 warning_layer.mouse_filter = Control.MOUSE_FILTER_STOP
 menu.add_child(warning_layer)
 var panel:= ColorRect.new()
 panel.position = Vector2(15, 165)
 panel.size = Vector2(370, 390)
 panel.color = Color("#122839")
 warning_layer.add_child(panel)
 var heading: Label = menu_label(34, 190, "Reset dependent nodes?", GOLD)
 heading.reparent(warning_layer, false)
 heading.add_theme_font_size_override("font_size", 20)
 refund_text = menu_label(34, 235, "", PALE)
 refund_text.reparent(warning_layer, false)
 refund_text.add_theme_font_size_override("font_size", 15)
 refund_text.add_theme_constant_override("line_spacing", 6)
 var cancel: Button = menu_button(34, 487, 142, "Cancel")
 cancel.reparent(warning_layer, false)
 cancel.pressed.connect(cancel_refund)
 refund_action = menu_button(184, 487, 181, "Refund")
 refund_action.reparent(warning_layer, false)
 refund_action.pressed.connect(accept_refund)
 warning_layer.hide()
const DUO_NAMES: Array[String] = ["Bullet Damage", "Quick Draw", "Summon Power", "Overdrive", "Long Watch", "Mark & Impact", "Summon Speed", "Ricochet", "Twin Surge", "Force", "Keen Eye", "Efficiency", "Full Bloom", "Precision", "Health", "Moving Guard", "Renewal", "Titan Stun", "Phantom Sniper", "Spectral Launcher"]
const REAPER_NAMES: Array[String] = ["Reaper Edge", "Quick Swing", "Bone Armor", "Bone Legion", "Blood Imp", "Army Might", "Royal Court", "Dark Haste", "Soul Power", "Force", "Keen Eye", "Fleet Step", "Power", "Precision", "Vitality", "Evasion", "Renewal", "Second Wind", "Soul Harvest", "Death Sentence"]
const STAFF_NAMES: Array[String] = ["Rune Power", "Haste", "Ward", "Hoarfrost", "Ice Field", "Solitude", "Conduit", "Resonance", "Meteor", "Force", "Keen Eye", "Fleet Step", "Power", "Precision", "Vitality", "Evasion", "Renewal", "Second Wind", "Chain Spark", "Stormbreak"]
func rank_name(slot: int) -> String:
 if combat == claws:
  return Talons.NAMES[slot]
 if combat.staff:
  return STAFF_NAMES[slot]
 if combat.scythe:
  return REAPER_NAMES[slot]
 if combat.pistols:
  return DUO_NAMES[slot]
 if slot >= 18:
  if slot == 18:
   return "Ice Nova" if combat.style == Combat.Style.MELEE else "Blade Relay"
  return "Frost Fang" if combat.style == Combat.Style.MELEE else "Skyfall"
 if slot >= 9:
  return BOTH[slot - 9]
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
 card.hide()
func allowed(slot: int, change: int) -> bool:
 var plan: Array[int] = draft.duplicate()
 plan[slot] += change
 return combat.valid_build(plan)
func edit_extra(change: int) -> void:
 if combat.style != Combat.Style.RANGED or warning_layer.visible:
  return
 var old: int = combat.extra_rank
 combat.extra_rank += change
 if not combat.valid_build(draft):
  combat.extra_rank = old
  return
 apply_build()
 pick(chosen)
 card.hide()
func edit_rank(slot: int, change: int) -> void:
 if warning_layer.visible:
  return
 if change == -1 and draft[slot] > 0 and not allowed(slot, change):
  pending = draft.duplicate()
  pending_slot = slot
  pending[slot] -= 1
  var changed: bool = true
  while changed:
   changed = false
   for i in pending.size():
    var parent: int = combat.needs()[i]
    if pending[i] > 0 and parent >= 0 and pending[parent] < combat.caps()[combat.needs()[i]]:
     pending[i] = 0
     changed = true
  var points: int = 1
  var lines: String = "%s   %d → %d\nBelow required rank %d. Resets:\n" % [rank_name(slot), draft[slot], pending[slot], draft[slot]]
  for i in pending.size():
   if i != slot and draft[i] != pending[i]:
    points += draft[i]
    lines += "\n%s   %d → 0" % [rank_name(i), draft[i]]
  refund_text.text = lines
  refund_action.text = "Refund %d points" % points
  warning_layer.show()
  return
 if allowed(slot, change):
  draft[slot] += change
  apply_build()
  pick(slot)
func missing_points(slot: int) -> int:
 var parent: int = combat.needs()[slot]
 var missing: int = 0
 while parent >= 0:
  missing += combat.caps()[parent] - draft[parent]
  parent = combat.needs()[parent]
 return missing
const FAN_GRID: Array[int] = [18, 9, 17, 0, 4, 12, 13, 1, 5, 2, 10, 19, 6, 14, 3, 7, 15, 11, 8, 16]
const PAIR_GRID: Array[int] = [0, 19, 1, 12, 5, 18, 9, 16, 4, 2, 10, 15, 6, 14, 3, 7, 11, 8, 13, 17]
const REAPER_GRID: Array[int] = [18, 13, 17, 8, 12, 0, 16, 4, 1, 2, 10, 19, 6, 14, 3, 7, 15, 11, 5, 9]
const STAFF_GRID: Array[int] = [16, 17, 18, 0, 4, 12, 5, 9, 8, 2, 10, 19, 6, 14, 3, 7, 15, 11, 1, 13]
const CLAWS_GRID: Array[int] = [12, 16, 18, 0, 1, 8, 13, 17, 5, 2, 10, 19, 6, 14, 3, 7, 15, 11, 4, 9]
func node_center(i: int) -> Vector2:
 var pos:int=CLAWS_GRID[i] if combat==claws else STAFF_GRID[i] if combat.staff else REAPER_GRID[i] if combat.scythe else PAIR_GRID[i] if combat.pistols else FAN_GRID[i]
 return Vector2(80 + 80 * (pos % 4), 174 + 82 * floori(pos / 4.0))
func draw_paths() -> void:
 menu.draw_rect(Rect2(32, 134, 336, 408), Color("#081520"))
 menu.draw_line(Vector2(32, 542), Vector2(368, 542), Color("#826d48"), 1.5)
 for i in combat.caps().size():
  var parent: int = combat.needs()[i]
  if parent >= 0:
   menu.draw_line(node_center(i), node_center(parent), GOLD if missing_points(i) == 0 else Color("#344553"), 3, true)
func draw_icon(i: int) -> void:
 if draft.size() != 20:
  return
 var b: Button = cells[i]
 var active: bool = draft[i] > 0
 var hue: Color = (BLUE if combat.style == Combat.Style.MELEE else Color("#bea1ff")) if i < 9 or i >= 18 else(Color("#82e1ba") if i >= 14 else GOLD)
 if combat.scythe and i in [3, 4, 5, 6, 7, 8, 18, 19]:
  hue = JADE if i in [3, 4, 5, 6, 7] else Color("#d2adff")
 if combat.pistols and (i < 9 or i >= 18):
  hue = AMBER if i in [5, 8, 19] else JADE
 var ink: Color = hue if active else Color("#526377") if missing_points(i) > 0 else Color("#9daebd")
 var p:= Vector2(28, 21)
 b.draw_rect(Rect2(2, 2, 52, 48), Color("#102333"))
 b.draw_rect(Rect2(1, 1, 54, 50), Color.WHITE if chosen == i and card.visible else ink.darkened(0.3), false, 2.0)
 b.draw_circle(p, 17, Color(ink, 0.11))
 var rays: int = 3 + i % 5
 if i == 19:
  rays = 3
 if combat == claws:
  var labels: Array[String] = ["Edge","Tempo","Hide","Dance","Bleed","Hunt","Lunge","Flow","Cut","Force","Crit","Step","Power","Crit ×","HP","Dodge","Regen","Heal","Spin","Rip"]
  b.draw_string(ThemeDB.fallback_font,Vector2(2,25),labels[i],HORIZONTAL_ALIGNMENT_CENTER,52,11,ink)
 elif combat.staff:
  var glyphs: Array[String] = ["Bolt", "Haste", "Ward", "Frost", "Field", "Solo", "Chain", "Echo", "Meteor", "Force", "Crit", "Step", "Power", "Crit ×", "HP", "Dodge", "Regen", "Heal", "Spark", "Burst"]
  b.draw_string(ThemeDB.fallback_font, Vector2(2, 25), glyphs[i], HORIZONTAL_ALIGNMENT_CENTER, 52, 11, ink)
 elif combat.scythe:
  var names: Array[String] = ["Edge", "Swing", "Armor", "Bones", "Imps", "Army", "Court", "Haste", "Souls", "Force", "Crit", "Step", "Power", "Crit ×", "HP", "Dodge", "Regen", "Heal", "Harvest", "Death"]
  b.draw_string(ThemeDB.fallback_font, Vector2(2, 25), names[i], HORIZONTAL_ALIGNMENT_CENTER, 52, 11, ink)
 elif combat.pistols and (i < 9 or i in [11, 17, 18, 19]):
  var marks: Array[String] = ["DMG", "SPD", "SUM", "OD", "SEC", "M+", "HST", "R", "×2", "", "", "−H", "", "", "", "", "", "ST", "S", "L"]
  if i == 18:
   b.draw_arc(p, 11, 0, TAU, 30, ink, 2, true)
   for j in 4:
    var dir: Vector2 = Vector2.from_angle(j * PI / 2)
    b.draw_line(p + dir * 5, p + dir * 15, ink, 2, true)
  elif i == 19 or i == 5:
   for j in 8:
    var dir: Vector2 = Vector2.from_angle(j * PI / 4)
    b.draw_line(p + dir * 6, p + dir * (16 if j % 2 == 0 else 11), ink, 2, true)
   b.draw_circle(p, 4, ink)
  else:
   b.draw_string(ThemeDB.fallback_font, p + Vector2(-20, 5), marks[i], HORIZONTAL_ALIGNMENT_CENTER, 40, 13, ink)
 elif i in [0, 4, 5, 18, 19]:
  for j in rays:
   var angle: float = TAU * j / rays if i in [5, 18] else lerpf(-2.5, -0.64, float(j) / (rays - 1))
   var axis: Vector2 = Vector2.from_angle(angle)
   var root: Vector2 = p if i in [5, 18] else p + Vector2(0, 10)
   if i == 19:
    axis = - axis
    root = p + Vector2(0, -10)
   var tip: Vector2 = root + axis * (16 if i in [5, 18] else 26)
   var side: Vector2 = axis.orthogonal() * 3.2
   b.draw_colored_polygon(PackedVector2Array([root, root.lerp(tip, 0.65) + side, tip, root.lerp(tip, 0.65) - side]), ink)
   b.draw_line(root, tip, ink.lightened(0.4), 1, true)
 else:
  draw_stat_icon(b, p, i, ink)
 b.draw_rect(Rect2(9, 39, 38, 17), Color("#07131e"))
 b.draw_string(ThemeDB.fallback_font, Vector2(9, 52), "%d/%d" % [draft[i], combat.caps()[i]], HORIZONTAL_ALIGNMENT_CENTER, 38, 12, Color("#9fe2aa") if draft[i] == combat.caps()[i] else PALE)
func pick(slot: int) -> void:
 chosen = slot
 var melee: bool = combat.style == Combat.Style.MELEE
 var left: int = 60 - combat.extra_rank
 for i in combat.caps().size():
  left -= draft[i]
  minus[i].visible = i == slot
  plus[i].visible = i == slot
  minus[i].disabled = draft[i] == 0
  plus[i].disabled = not allowed(i, 1)
  cells[i].position = node_center(i) - Vector2(23,22)
  cells[i].tooltip_text = ""
  cells[i].queue_redraw()
  cells[i].set_pressed_no_signal(i == slot)
  var locked: bool = combat.needs()[i] >= 0 and draft[combat.needs()[i]] < combat.caps()[combat.needs()[i]]
  cells[i].add_theme_color_override("font_color", Color("#8495a3") if locked else(GOLD if draft[i] > 0 else PALE))
 for companion in rite_buttons:
  companion.visible = combat.scythe
 extra_caption.visible = not melee and not combat.staff
 extra_note.visible = not melee and not combat.staff
 extra_plus.visible = not melee and not combat.staff
 extra_minus.visible = not melee and not combat.staff
 extra_caption.text = "Extra Target    %d / 2" % combat.extra_rank
 extra_minus.disabled = combat.extra_rank <= 0
 extra_plus.disabled = left <= 0 or combat.extra_rank >= 2
 budget.text = "%s Mastery   ·   %d / 60 free" % ["Claw" if combat == claws else "Staff" if combat.staff else "Scythe" if combat.scythe else "Duo" if combat.pistols else("Melee" if melee else "Ranged"), left]
 var detail: String = node_value(slot, draft[slot])
 var note: String = ""
 if slot == 18:
  detail = "Every 5 sweeps" if melee else "Every 10–16 hits"
  note = "Target nova · Brittle for 2s" if melee else "Jumps to up to four foes"
 elif slot == 19:
  detail = "Every 7 sweeps" if melee else "Every 21–27 hits"
  note = "Prioritizes frozen or Brittle targets" if melee else "Marks the strongest foe for 0.45s"
 elif detail.is_empty():
  detail = M[slot] if melee else R[slot]
 elif draft[slot] < combat.caps()[slot]:
  note = "Next: " + node_value(slot, draft[slot] + 1)
 else:
  note = "Max rank"
 if slot == 19:
  note = "Frozen foes trigger Shock" if melee else "Shocked foes ignite on impact"
 if slot == 7:
  note = "Every 4 sweeps" if melee else "Every %d blade hits" % combat.storm_strikes_required()
  note += "\nDummies do not attack."
 if slot == 3 and melee:
  note = "5 piercing rays"
 if slot == 18 and not melee:
  note = "Jumps between targets"
 if combat.pistols:
  detail = node_value(slot, draft[slot])
  note = "Max rank" if draft[slot] == combat.caps()[slot] else "Next: " + node_value(slot, draft[slot] + 1)
  match slot:
   3: note = "20 hits · Both can mark on crit"
   5: note = "Viper crit marks for 3s.\nTitan detonates the mark."
   7: note = "No repeat targets or procs"
   8: note = "Counted separately per side"
   17: note = "Titan hits · Bosses immune"
   18: note = "%d hits · 1.5s aim · x3 main" % combat.summon_limit(0)
   19: note = "%d hits · 4+ targets: +35%%" % combat.summon_limit(1)
 if combat.scythe:
  detail = node_value(slot, draft[slot])
  note = "Max rank" if draft[slot] == combat.caps()[slot] else "Next: " + node_value(slot, draft[slot] + 1)
  match slot:
   3: note = "4 souls · 12s · max %d" % combat.limit_for(Combat.Undead.SKELETON)
   4: note = "20%% per hit · 8s · max %d" % combat.limit_for(Combat.Undead.IMP)
   5: note = "Soul Inheritance · 6s\n1 charge per lost Dominion\nMax 3 per court ally"
   6: note = "4 souls · Royal Decree\nBleed → Poison → Bite"
   8: note = "Harvest and Sentence"
   17: note = "On dodge · 5s cooldown"
   18: note = "4 souls · All in reach\nTied ranks favor cleave"
   19: note = "4 souls · One target\nOutrank Harvest to focus"
 if combat.staff:
  detail = node_value(slot, draft[slot])
  note = "Max rank" if draft[slot] == combat.caps()[slot] else "Next: " + node_value(slot, draft[slot] + 1)
  match slot:
   3: note = "Step 1 · Freeze nearby foes"
   4: note = "Boosts Hoarfrost"
   5: note = "One foe in staff range"
   6: note = "Chain Spark · Max 8 hits"
   7: note = "Frozen or shocked foes"
   8: note = "Every 8 casts · Ground hit"
   17: note = "On dodge · 5s cooldown"
   18: note = "Step 3 · Chain and shock"
   19: note = "Needs Frost + Spark\nHits each victim once"
 if combat == claws:
  detail = node_value(slot,draft[slot])
  note = "Max rank" if draft[slot]==combat.caps()[slot] else "Next " + node_value(slot,draft[slot]+1)
  if slot==0:
   note = "Every fourth strike doubles"
  if slot==6:
   note = "Leap on entry · 1.5s haste"
  if slot==5:
   note = "Bleeding kill · 2% heal\nDummy proc per 1,000 dmg"
  if slot==17:
   note = "On dodge · 5s cooldown"
  if slot in [3,18,19]:
   note = ("4 strikes · 3.4s CD" if claws.right(0,4) else "4 strikes · 3s CD") if slot == 3 else ("2.5s vortex · 4.6s CD" if slot==18 else ("Bleed · 4s CD · Heal 2.5%" if claws.right(2,3) else "Bleed · 4s CD · Heal 5%"))
  if slot==19:
   note+="\n+25% hit included · Cost 15% max HP\nCost stops at 30% HP · Full damage"
 info.text = "%s   %d/%d\n%s\n%s" % [rank_name(slot), draft[slot], combat.caps()[slot], detail, note]
 var dep: int = combat.needs()[slot]
 menu.queue_redraw()
 card.position = popup_origin(node_center(slot))
 card.show()
 fang_button.visible = draft[slot] > 0 and (slot in [3, 18, 19] or (combat.scythe and slot == 4) or (combat.staff and slot == 8))
 fang_button.text = "Specialization   5 / 5"
 if dep >= 0 and missing_points(slot) > 0:
  info.text += "\nRequires %s %d/%d" % [rank_name(dep), draft[dep], combat.caps()[dep]]
 fit_card()
func apply_build() -> void:
 if not combat.valid_build(draft):
  return
 combat.ranks = draft.duplicate()
 var counts: Array[int] = [7, 8, 9, 10, 12]
 combat.active_blades = counts[draft[6] - 1] if draft[6] > 0 else 6
 reset()
var card: Panel
var fang_button: Button
func popup_origin(at: Vector2) -> Vector2:
 return Vector2(clampf(at.x - card.size.x * 0.5, 8, 392 - card.size.x), at.y + 32 if at.y < 340 else at.y - 32 - card.size.y)
func fit_card() -> void:
 var extent: Vector2 = info.get_combined_minimum_size()
 info.size = extent
 var width: float = clampf(extent.x + 43.0, 185.0, 255.0)
 var y: float = 12.0 + extent.y
 minus[chosen].position = Vector2(width * 0.5 - 33, y)
 plus[chosen].position = Vector2(width * 0.5 + 4, y)
 dismiss.position = Vector2(width - 29, 4)
 y += 32.0
 if fang_button.visible:
  fang_button.position = Vector2(7, y)
  fang_button.size = Vector2(width - 14, 28)
  y += 33.0
 card.size = Vector2(width, y + 2)
 card.position = popup_origin(node_center(chosen))
func _input(event: InputEvent) -> void:
 if not is_instance_valid(card) or not menu.visible or not card.visible or warning_layer.visible:
  return
 var at: Vector2
 if event is InputEventMouseButton and event.pressed:
  at = event.position
 elif event is InputEventScreenTouch and event.pressed:
  at = event.position
 else:
  return
 if card.get_global_rect().has_point(at):
  return
 for node in cells:
  if node.get_global_rect().has_point(at):
   return
 card.hide()
 cells[chosen].queue_redraw()
func select_node(slot: int) -> void:
 if card.visible and chosen == slot:
  card.hide()
  cells[slot].queue_redraw()
  return
 pick(slot)
func build_card() -> void:
 card = Panel.new()
 card.size = Vector2(300, 214)
 var skin:= StyleBoxFlat.new()
 skin.bg_color = Color("#102435")
 skin.border_color = Color("#ad9061")
 skin.set_border_width_all(1)
 skin.set_corner_radius_all(10)
 skin.shadow_size = 9
 skin.shadow_color = Color("#00000088")
 card.add_theme_stylebox_override("panel", skin)
 menu.add_child(card)
 info.reparent(card, false)
 info.position = Vector2(9, 7)
 info.add_theme_font_size_override("font_size", 10)
 dismiss = menu_button(252, 5, 24, "×")
 dismiss.reparent(card, false)
 dismiss.add_theme_font_size_override("font_size", 13)
 dismiss.size = Vector2(24, 24)
 dismiss.pressed.connect(func () -> void:
  card.hide()
  cells[chosen].queue_redraw())
 for i in combat.caps().size():
  minus[i].reparent(card, false)
  plus[i].reparent(card, false)
  minus[i].position = Vector2(98, 94)
  plus[i].position = Vector2(158, 94)
 fang_button = menu_button(10, 153, 280, "Targeting")
 fang_button.reparent(card, false)
 fang_button.pressed.connect(func () -> void: open_paths(chosen))
 card.hide()
func draw_stat_icon(b: Button, p: Vector2, i: int, ink: Color) -> void:
 match i:
  1, 11, 15:
   for j in (3 if i == 1 else 2):
    var q: Vector2 = p + Vector2(j * 8 - 10, 0)
    b.draw_polyline(PackedVector2Array([q + Vector2(-3, -10), q + Vector2(6, 0), q + Vector2(-3, 10)]), ink, 3, true)
   if i == 15:
    b.draw_arc(p, 16, 0, TAU, 32, ink, 1.4, true)
  2, 7, 8, 9:
   b.draw_polyline(PackedVector2Array([p + Vector2(-12, -10), p + Vector2(0, -14), p + Vector2(12, -10), p + Vector2(10, 5), p + Vector2(0, 15), p + Vector2(-10, 5), p + Vector2(-12, -10)]), ink, 2, true)
   if i == 9:
    b.draw_line(p + Vector2(-15, 15), p + Vector2(15, -15), ink, 3, true)
   elif i == 8:
    b.draw_line(p + Vector2(-6, 0), p + Vector2(6, 0), ink, 3, true)
   else:
    b.draw_line(p + Vector2(0, -9), p + Vector2(0, 8), ink, 3, true)
  10, 13:
   b.draw_arc(p, 12, 0, TAU, 32, ink, 2, true)
   b.draw_circle(p, 4, ink)
   for j in 4:
    var axis: Vector2 = Vector2.from_angle(j * PI / 2)
    b.draw_line(p + axis * 7, p + axis * 17, ink, 2, true)
   if i == 13:
    b.draw_arc(p, 8, 0, TAU, 32, ink, 1, true)
  14, 16, 17:
   if i != 16:
    b.draw_circle(p + Vector2(-6, -5), 8, ink)
    b.draw_circle(p + Vector2(6, -5), 8, ink)
    b.draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -2), p + Vector2(13, -2), p + Vector2(0, 14)]), ink)
   if i != 14:
    var mark_color: Color = ink if i == 16 else Color("#102333")
    var length_px: float = 12.0 if i == 16 else 6.0
    b.draw_line(p - Vector2.RIGHT * length_px, p + Vector2.RIGHT * length_px, mark_color, 4, true)
    b.draw_line(p - Vector2.UP * length_px, p + Vector2.UP * length_px, mark_color, 4, true)
  6:
   for radius: float in [8.0, 15.0]:
    b.draw_arc(p + Vector2(0, 6), radius, PI, TAU, 20, ink, 3, true)
  _:
   for d: float in [-1.0, 1.0]:
    b.draw_line(p + Vector2(-10 * d, 12), p + Vector2(10 * d, -12), ink, 3, true)
    b.draw_line(p + Vector2(-11 * d, 3), p + Vector2(-2 * d, 11), ink, 2, true)
const PATH_NAMES: Array[String] = [
 "Drift", "Anchor", "Conductor", "Forked Sky", "Static Reserve", "Winter Front", "Thunder Collapse", "Lightning Rod", "Afterglow", "Rolling Thunder",
 "Intercept", "Pursuit", "Long Chain", "Rebound", "Cold Edge", "Open Seam", "Final Cut", "Crossfire", "Recall", "Resonance",
 "Lock On", "Fault Line", "Crater", "Piercing Core", "Flashpoint", "Embers", "Double Impact", "Scatter", "Seismic Echo", "Pressure Seal",
 "Sharp Ice", "Wide Wake", "Deep Chill", "Fracture", "Ice Fragments", "Ice Echo", "Convergence", "Through Ice", "Static Frost", "Hard Ice",
 "Wide Ring", "Cold Core", "Heavy Snow", "Storm Ring", "Solitude", "Outer Ring", "Crack", "Long Winter", "Flash", "Second Pulse",
 "Pack", "Focus", "Keen Fang", "Live Wire", "Shatter", "Second Bite", "Duel", "Splinter", "Charged Bite", "Cold Snap",
 "Hot Barrel", "Spirit Link", "Tracer", "Keen Sight", "Core Break", "Ripple", "Quick Hands", "Fast Crew", "Ring Burst", "Dead Center",
 "High Ground", "Bounty", "Broadside", "Bullseye", "Spotter", "Eagle Eye", "Soloist", "Starburst", "Heavy Round", "Ghost Round",
 "Wide Blast", "Direct Hit", "Fuse", "Beacon", "Quick Cycle", "Heavy Payload", "Siege", "Blast Wave", "Aftershock", "Lucky Strike"]
const PATH_TEXT: Array[String] = [
 "Follow nearby foes up to half a radius.", "+12% per repeat hit in this storm.",
 "Strike the strongest initial foe at the end.", "Arc to two nearby foes outside the storm.",
 "First pulse guarantees Shock.", "Last pulse can freeze shocked foes (70%).",
 "Finish with a wide blast.", "+45% when a pulse hits one enemy.",
 "Another skill discharges a spark within 3s.", "Store 25% for a stronger delayed pulse.",
 "Start near you with +40% damage.", "Mark the strongest foe for +50% next basic.",
 "Jump to six targets at longer range.", "Bounce back if the chain ends early.",
 "Slow foes or freeze shocked foes (75%).", "Bleed over three ticks. Refresh on hit.",
 "One target takes an extra strike.", "Cut enemies between jumps once.",
 "Hit foes on the return path.", "Echo after 0.6s. Another hit boosts it.",
 "Follow the marked foe until impact.", "Strike the ground before a fixed impact.",
 "Expand the impact radius from 48 to 78.", "+75% on the marked foe near the center.",
 "Front-load Burn or boost direct damage.", "Extend Burn or leave a delayed ember.",
 "Hit a lone target again after 0.3s.", "Send shards to three nearby targets.",
 "Repeat a ground shockwave after 0.8s.", "Next hit detonates a seal. Half after 2s.",
 "+18% ray damage.", "+10 ray width.",
 "Freeze struck targets for at least 1s.", "+35% vs frozen foes.",
 "Hits splash nearby after 0.25s.", "Repeat a hit after 0.3s per foe.",
 "+45% against a lone target.", "+45 reach and +50% on pass-through hits.",
 "Shock struck foes for 1.4s.", "+18% direct ray damage.",
 "Radius grows to 138.", "+55% within 45 of center.",
 "+20% Nova damage.", "Shock before impact for 1.5s.",
 "+50% if only one foe is hit.", "+45% beyond 45 from center.",
 "+30% vs frozen foes.", "Freeze for at least 2s.",
 "+25% immediate damage.", "Repeat 35% after 0.45s.",
 "Bite up to 5. Four or more cost 20% per bite.", "One bite with +30% power.",
 "+18% bite damage.", "Always trigger Shock after biting.",
 "+40% vs frozen or brittle foes.", "Repeat 30% after 0.4s.",
 "+60% vs one foe in range.", "Each bite splashes 26% after 0.2s.",
 "+35% vs shocked foes.", "Freeze for at least 1.8s.",
 "+18% pistol shot damage.", "+20% summon shot damage.",
 "Every third Viper hit marks during Drive.", "+10% pistol crit chance.",
 "Mark blast hits its main target 55% harder.", "Mark blast radius grows from 62 to 90.",
 "Fire pistols 12% faster.", "Summons fire 20% faster.",
 "On activation hit within 85 for 125%.", "On activation hit one foe for 350%.",
 "Prefer high HP. +15% damage.", "Prefer marked foes. +40% vs marks.",
 "Widen the piercing shot to 28.", "+45% to the first target.",
 "Mark each foe hit for 3s.", "+25% crit chance.",
 "+50% when only one foe is hit.", "Splash 32% base power within 85.",
 "+25% immediate damage.", "Repeat 28% after 0.36s.",
 "Expand blast radius from 76 to 104.", "+80% to the main target.",
 "+55% vs marked enemies.", "Mark all foes hit for 3s.",
 "Launch 25% faster.", "+25% impact damage.",
 "+65% if only one enemy is hit.", "+30% to secondary targets.",
 "Repeat 22% after 0.5s.", "+30% crit chance."]
var path_panel: ColorRect
var path_title: Label
var path_summary: Label
var path_choices: Array[Button] = []
var path_index: int = 0
func build_paths() -> void:
 path_panel = ColorRect.new()
 path_panel.size = Vector2(400, 720)
 path_panel.color = Color("#091926")
 menu.add_child(path_panel)
 path_panel.hide()
 path_title = menu_label(19, 32, "", GOLD)
 path_title.reparent(path_panel, false)
 path_title.add_theme_font_size_override("font_size", 19)
 var back: Button = menu_button(300, 24, 80, "Back")
 back.reparent(path_panel, false)
 back.pressed.connect(func () -> void:
  path_panel.hide()
  pick(chosen)
  if combat.scythe:
   card.hide())
 path_summary = menu_label(20, 73, "", BLUE)
 path_summary.reparent(path_panel, false)
 for i in 10:
  var choice: Button = menu_button(14 + 189 * (i % 2), 116 + 108 * floori(i / 2.0), 182, "")
  choice.reparent(path_panel, false)
  choice.toggle_mode = true
  choice.size = Vector2(182, 96)
  choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  choice.add_theme_font_size_override("font_size", 12)
  choice.pressed.connect(choose_path.bind(i))
  path_choices.append(choice)
 var hint: Label = menu_label(22, 668, "One per row   ·   Tap to switch freely", PALE)
 hint.reparent(path_panel, false)
var rite_buttons: Array[Button] = []
const RITE_TITLES: Array[String] = ["Grave Knight", "Lich", "Hellhound", "Bone Legion", "Blood Imp", "Reaper Scythe", "Soul Harvest", "Death Sentence"]
const SIGNATURES: Array[String] = [
 "Cleave\nStrike nearby foes", "Crush\nOne foe · ×1.75 power",
 "Forked Hex\nHit a second foe nearby", "Black Lance\nOne foe · ×1.55 power",
 "Frenzy\nBite every 0.39s base", "Maul\n×1.6 power every 0.62s",
 "Legion\n3 × 1 Dominion\n55% power to a nearby foe", "Bone Lord\n×2.8 · 3 Dominion\nRepeat hits +10% up to 30%",
 "Swarm\n4 × 1 Dominion\n55% power to a nearby foe", "Greater Imps\n2 × 2 Dominion · ×1.95\nRepeat hits +10% up to 30%",
 "Quick Reap\n+14% swing speed", "Heavy Reap\n+22% hit damage",
 "Far Harvest\n129 radius", "Deep Harvest\n94 radius · +42% damage",
 "Split Verdict\nSecond foe at 70% power", "Final Verdict\nOne foe · +42% damage"]
const SHARED_RITES: Array[String] = [
 "Bleed\nRefresh a 2s wound", "Poison\n3s · stacks up to 3",
 "Sepsis\n+24% vs bleeding and poisoned foes", "Precision\n+12% crit chance",
 "Massacre\n+25% with 3+ foes in range", "Duel\n+25% with 1 foe in range"]
func open_rite(index: int) -> void:
 if not combat.scythe or index < 0 or index >= 8:
  return
 path_index = index
 path_panel.show()
 card.hide()
 path_title.text = RITE_TITLES[index]
 path_summary.text = "Choose one per row   ·   5 / 5"
 if index in [3, 4]:
  path_summary.text = "Per Dominion: +4% Scythe · +2% army"
 for i in 10:
  var btn: Button = path_choices[i]
  var active: bool = combat.rite(index, floori(i / 2.0)) == (i % 2 == 1)
  btn.set_pressed_no_signal(active)
  var title: String
  if i < 2:
   title = SIGNATURES[index * 2 + i]
  elif i < 8:
   title = SHARED_RITES[i - 2]
  elif index in [3, 4]:
   title = "Last Breath\nExplode on expiry. No refresh." if i == 8 else "Undying\nRefresh shortest timer at cap."
  elif index < 3:
   title = "Haste\n×1.16 attack rate" if i == 8 else "Might\n+22% damage"
  else:
   title = "Resolve\n+14% damage" if i == 8 else "Tribute\n+2.5% per Dominion"
  btn.text = ("• " if active else "") + title
  btn.add_theme_color_override("font_pressed_color", GOLD)
const METEOR_OPTIONS: Array[String] = [
 "Caldera\n+30% radius", "Dense Core\n+25% damage",
 "Shattering Impact\n3 fragments · 32% each", "Gravity\n0.90s · +22% damage",
 "Molten Ground\n4s fire · no stacking", "Flashpoint\n+32% vs Frost or Shock",
 "Meteor Shower\n6 small · 2.8× each", "Extinction\n1 giant · 22×",
 "Wildfire\nScorched foes burst on death", "Meltdown\n+10% per hit · 5s · cap 40%"]
const STAFF_OPTIONS: Array[String] = [
 "Wide Ice\n70 base radius", "Ice Lance\n58 radius · +30% primary",
 "Deep Freeze\nFreeze for 2s", "Flash Frost\n1.65s · +18% damage",
 "Forked Current\n2 more jumps", "Lightning Rod\n+30% primary damage",
 "Static Field\nShock for 2s", "Short Circuit\n1.65s · +18% damage",
 "Shockwave\n80 blast radius", "Implosion\n64 radius · +30% primary",
 "Unstable\n+18% crit chance", "Steady\n+18% damage"]
const STAFF_SHARED: Array[String] = ["Force\n+14% damage", "Catalyst\n+25% vs Shock or Freeze", "Scatter\n+35% secondary damage", "Pinpoint\n+40% primary damage", "Crowd\n+30% with 3+ enemies", "Duel\n+38% with one enemy"]
func open_paths(slot: int) -> void:
 if combat.scythe:
  if slot in [3, 4, 18, 19] and combat.ranks[slot] > 0:
   open_rite(slot if slot < 5 else slot - 12)
  return
 if (slot not in [3, 18, 19] and not (combat.staff and slot == 8)) or combat.ranks[slot] <= 0:
  return
 path_index = 3 if slot == 8 else 0 if slot == 3 else slot - 17
 path_panel.show()
 card.hide()
 path_title.text = rank_name(slot)
 path_summary.text = "%d active blades" % combat.active_blades
 if combat.staff:
  path_summary.text = "Secondary power 65%"
 if combat.staff and slot == 8:
  path_summary.text = "%d drops · Tap selected volley again for base 3" % combat.meteor_count()
 if combat.pistols:
  path_summary.text = "During Overdrive" if slot == 3 else "1.5s lock · x3" if slot == 18 else "4+ hits · +35%"
 if combat == claws:
  path_summary.text = "15% max HP per hit · 30% floor · Full damage" if path_index==2 else "One choice per row"
 for i in 10:
  var btn: Button = path_choices[i]
  var active: bool = combat.right(path_index, floori(i / 2.0)) == (i % 2 == 1)
  if combat.staff and path_index == 3 and i in [6, 7] and combat.meteor_count() == 3:
   active = false
  var key: int = path_index * 10 + i + (60 if combat.pistols else 30 if combat.style == Combat.Style.MELEE else 0)
  btn.set_pressed_no_signal(active)
  btn.text = ("%s%s\n\n%s" % ["• " if active else "", PATH_NAMES[key], PATH_TEXT[key]])
  if combat.staff:
   btn.text = ("• " if active else "") + (METEOR_OPTIONS[i] if path_index == 3 else STAFF_OPTIONS[path_index * 4 + i] if i < 4 else STAFF_SHARED[i - 4])
  if combat == claws:
   btn.text = ("• " if active else "") + (CLAW_PATHS[path_index*2+i] if i<2 else CLAW_TRADE[path_index*8+i-2])
  btn.add_theme_color_override("font_pressed_color", GOLD)
  btn.add_theme_color_override("font_color", PALE)
func choose_path(i: int) -> void:
 if not path_panel.visible or i < 0 or i >= 10:
  return
 var bit: int = 1 << floori(i / 2.0)
 if combat.scythe:
  var mask: int = combat.rites[path_index]
  combat.rites[path_index] = mask | bit if i % 2 == 1 else mask & ~ bit
  reset()
  open_rite(path_index)
  return
 var plan: int = combat.paths[path_index]
 if combat.staff and path_index == 3 and i in [6, 7]:
  if combat.meteor_count() != 3 and combat.fire_choice(3) == (i == 7):
   plan |= Combat.BASE_VOLLEY
  else:
   plan &= ~ Combat.BASE_VOLLEY
 combat.paths[path_index] = plan | bit if i % 2 == 1 else plan & ~ bit
 reset()
 open_paths(chosen)

func _draw_talon(index: int) -> void:
 var side: float = -1.0 if index == 0 else 1.0
 var tint: Color = Color("#bafa73") if index == 0 else Color("#ff788e")
 var axis: Vector2 = Vector2.UP
 if is_instance_valid(claws.focus) and claws.eligible(claws.focus,claws.sweep_range()):
  axis = claws.hero.direction_to(claws.focus.position)
 var base: Vector2 = claws.hero+axis.orthogonal()*side*31+axis*(6+5*sin(4*claws.elapsed+index*PI))
 if claws.duration>0:
  var u: float = clampf(claws.phase/claws.duration,0,1)
  var dir: Vector2 = claws.origin.direction_to(claws.goal)
  if dir.is_zero_approx():
   dir = Vector2.UP
  match claws.hunt:
   Talons.Hunt.LEAP:
    var leap: float = minf(1.0,u/0.75)
    base = claws.origin.lerp(claws.goal,leap)+dir.orthogonal()*side*(20+48*sin(PI*leap))+Vector2.UP*70*sin(PI*leap)
    axis = base.direction_to(claws.goal)
    draw_line(base,base-dir*38,Color("#ffa64c99"),6)
   Talons.Hunt.DANCE,Talons.Hunt.HUNT:
    var part: float = fmod(u*(8 if claws.hunt==Talons.Hunt.DANCE else 3),1.0)
    var radial: Vector2 = Vector2.from_angle(u*TAU*3.0)*side
    base = claws.origin.lerp(claws.goal,part)+radial*42
    axis = -radial
    tint = JADE if claws.hunt==Talons.Hunt.DANCE else Color("#ff3763")
    draw_line(claws.origin,base,Color(tint,0.6),5,true)
   Talons.Hunt.EXECUTE:
    var gap: float = 85-70*sin(PI*minf(u/1.5,0.5)) if u<0.75 else 15+320*(u-0.75)
    base = claws.goal+Vector2.RIGHT*side*gap
    axis = Vector2.LEFT*side
    tint = Color("#ff2859")
    draw_line(base,claws.goal,Color(tint,0.75),5,true)
 elif claws.slash_left>0 and (claws.hand==index or claws.double_hit):
  var t: float = 1-claws.slash_left/0.16
  var thrust: float = sin(t*PI)
  axis = claws.hero.direction_to(claws.strike_at).rotated(side*(t-0.5)*1.8)
  base = base.lerp(claws.strike_at-axis*14,thrust)
  for lane: int in range(-1,2):
   var center: Vector2 = claws.strike_at+axis*lane*7
   draw_arc(center,24,axis.angle()-0.95,axis.angle()+0.95,14,Color(tint,thrust),3)
 if axis.is_zero_approx():
  axis = Vector2.UP
 if claws.rampage>0:
  axis *= 1.42
  tint = Color("#ffb845")
  draw_circle(base,24,Color("#ff4b2435"))
 var normal: Vector2 = axis.orthogonal()
 jewel(base-axis*5,axis*15,12,tint,Color("#243247"))
 for finger: int in range(-1,2):
  var knuckle: Vector2 = base+normal*8*finger
  var tip: Vector2 = knuckle+axis*(28-5*absi(finger))-normal*4*side
  var mid: Vector2 = knuckle+axis*15+normal*3*side
  facet(Vector2.ZERO,knuckle-normal*4,mid,tip,tint)
  facet(Vector2.ZERO,knuckle+normal*3,mid,knuckle-normal*4,Color("#8193ae"))
  draw_line(mid,tip,Color.WHITE,1.5)


func draw_predator() -> void:
 if claws.spin_left>0:
  var center: Vector2 = claws.spin_center
  var radius: float = claws.spin_radius()
  var angle: float = claws.elapsed*9.0
  var pulse: float = 1.0-fmod(2.5-claws.spin_left,0.25)*4.0
  draw_circle(center,radius,Color(0.94,0.05,0.17,0.10+0.14*pulse))
  draw_circle(center,12+35*(1-pulse),Color(1,0.28,0.1,0.36*pulse))
  for strand: int in 3:
   var trail: PackedVector2Array = PackedVector2Array()
   for point: int in 25:
    var t: float = point/24.0
    trail.append(center+Vector2.from_angle(angle+TAU*strand/3.0-3.6*t)*radius*t)
   draw_polyline(trail,Color(1,0.48,0.29,0.45+0.45*pulse),3.0,true)
  for arm: int in 2:
   var a: float = angle+PI*arm
   for lane: int in 3:
    var r: float = radius-10*lane
    draw_arc(center,r,a-2.5,a,32,Color("#ff375a88"),7,true)
    draw_arc(center,r,a-1.2,a,16,Color("#ffe0ab"),2,true)
    var tip: Vector2 = center+Vector2.from_angle(a)*r
    jewel(tip,Vector2.from_angle(a+PI/2)*17,5,Color.WHITE,Color("#ff3355"))
 if claws.landing>0:
  var k: float=claws.landing/0.33
  draw_arc(claws.landing_at,18+74*(1-k),0,TAU,48,Color(1,0.32,0.08,k),7*k)
  draw_circle(claws.landing_at,34*k,Color(1,0.88,0.58,0.54*k))
 for cut: Talons.Cut in claws.marks:
  var fade: float=cut.life/0.22
  var normal: Vector2=cut.start.direction_to(cut.end).orthogonal()
  for lane: int in [-1,0,1]:
   var shift: Vector2=normal*lane*9.0
   draw_line(cut.start+shift,cut.end+shift,Color(cut.tint,0.6*fade),8*fade,true)
   draw_line(cut.start+shift,cut.end+shift,Color(1,1,0.9,fade),2*fade,true)
 if claws.rampage>0:
  for i: int in 12:
   var axis: Vector2=Vector2.from_angle(i*TAU/12+claws.elapsed*3)
   var p: Vector2=claws.hero+axis*42
   facet(p,axis.orthogonal()*6,-axis.orthogonal()*6,axis*(16+7*sin(i+claws.elapsed*12)),Color("#ff5827bd"))
  if claws.rage_flash>0:
   draw_arc(claws.hero,40+160*(1-claws.rage_flash/0.65),0,TAU,60,Color(1,0.68,0.17,claws.rage_flash),8)


const SLOTS = ["Head","Shoulders","Chest","Pants","Cloak","Gloves","Boots","Necklace","Ring I","Ring II","Belt","Weapon"]
const GRADE=["Common","Uncommon","Rare","Epic","Epic I","Legendary","Legendary I","Mythic","Mythic I","Mythic II","Astral","Astral I","Astral II","Astral III","Nexus"]
const FRAME=["#929BA8","#72E6B1","#55CFFF","#7264FF","#FF49A1","#FF592D","#FFD447","#F4F5FF"]
const TIER=[0,1,2,3,3,4,4,5,5,5,6,6,6,6,7]
const LIMIT=[10,20,30,40,50,60,70,80,90,100,120,140,160,180,200]
const COST=[0,5,20,80,320,960,2880,11520,17280,23040,46080,92160,184320,368640,737280]
const ATTR=["Damage","Attack speed","Crit chance","Crit multiplier","Penetration","Move speed","HP regen","Leech","Health","Armor","Melee damage","Ranged damage","Dodge","Mastery boost"]
const UNIT=[5.0,6.0,2.0,8.0,0.0,6.0,1.5,1.0,5.0,24.0,6.0,6.0,2.0,3.0]
const BASE_LINE = [8,9,9,8,5,1,5,3,2,2,6,0]
const EXTRAS = [0,8,1,3,2,9,5,7,6]
const GEAR_PATH = "user://training_gear_v111.cfg"
# slot, rank, resonance, name, suffix sequence offset
# IDs 0..6 Vanguard, 7..13 Windstalker. Separate training save.
const ITEMS = [
 [0,1,70,"Helm",0],[1,1,70,"Shoulders",0],[2,1,70,"Chest",0],[3,1,70,"Pants",0],
 [4,1,70,"Cloak",0],[5,1,70,"Gloves",0],[6,1,70,"Boots",0],
 [0,1,70,"Hood",1],[1,1,70,"Shoulders",1],[2,1,70,"Chest",1],[3,1,70,"Pants",1],
 [4,1,70,"Cape",1],[5,1,70,"Gloves",1],[6,1,70,"Boots",1]]
const BASE_STATS=[
 [10,9,8,2],[10,9,8],[10,9,8],[10,9,8],[10,8,6],[10,9,1],[10,9,5],
 [11,2,8],[11,9,3],[11,9,8],[11,9,8],[11,1,8],[11,1,2],[11,5,12]]
# One column per upgrade, Uncommon through Nexus.
const BONUSES=[
 [10,9,8,2,10,6,3,8,1,10,9,2,13,3],
 [10,9,8,6,10,1,9,3,8,10,2,9,1,13],
 [10,9,8,7,10,2,9,6,3,10,8,1,9,8],
 [10,9,8,1,10,6,13,9,7,10,3,8,2,8],
 [10,8,6,9,10,3,13,2,8,10,1,6,9,13],
 [10,9,8,1,10,2,7,9,6,10,8,1,7,3],
 [10,9,8,6,10,1,5,8,7,10,9,5,2,6],
 [11,2,8,9,11,1,3,12,6,11,2,8,1,13],
 [11,9,8,3,11,2,13,8,1,11,9,6,2,3],
 [11,9,8,1,11,3,9,8,2,11,12,9,7,13],
 [11,9,8,12,11,1,13,9,6,11,2,8,1,3],
 [11,8,9,1,11,12,2,6,8,11,3,9,13,1],
 [11,1,2,8,11,3,1,12,7,11,9,2,1,3],
 [11,5,9,8,11,6,12,1,3,11,8,5,2,5]]

var worn: Array[int] = []
var levels: Array[int] = []
var gear_on: bool = true
var stages:Array[int]=[]
var locks:Array[bool]=[]
var essence:int=1500000
var scrolls:Array[int]=[500,500,500]
var comparing:bool=false
var future:bool=false
var sheet:ColorRect

var lock_btn:Button
var future_btn:Button
var compare_btn:Button
var bulk_btn:Button

var cost_label:Label
var gear_panel: ColorRect
var gear_slots: Array[Button] = []
var bag_cells: Array[Button] = []

var gear_pick: int = -1
var ring_slot: int = 8
var gear_info: Label
var gear_head: Label
var gear_note: Label
var gear_pager: Label
var gear_toggle: Button
var gear_equip: Button
var gear_upgrade: Button
var gear_ring: Button
var save_ok: bool = true

func active_slot() -> int:
 return 15 if combat == claws else 14 if combat.staff else 13 if combat.scythe else 12 if combat.pistols else 11


func primary_lines(id:int) -> Array[int]:
 var lines:Array[int]=[]
 lines.assign(BASE_STATS[id])
 return lines

func craft(_id:int) -> int:
 return 0

func attack_type() -> int:
 return 10 if combat==claws or combat.scythe or (combat==fan and combat.style==Combat.Style.MELEE) else 11

func irrelevant(stat:int) -> bool:
 return stat in [10,11] and stat!=attack_type()

func base_amount(id:int,stat:int) -> float:
 var scale:float=(1.0+0.035*(levels[id]-1))*(1.0+0.08*int(TIER[stages[id]]))
 var weight:float=0.54
 if stat in [8,9]:
  weight*=1.35 if id%7==2 else 1.0
  if id<7:
   weight*=0.77 if stat==9 else 0.96
 elif stat in [1,2,3]:
  weight*=0.40 if id>=7 else 0.53
 return snappedf(float(UNIT[stat])*weight*scale*(1.0+craft(id)/100.0),0.01)

func major(stage:int) -> bool:
 return stage>0 and TIER[stage]!=TIER[stage-1]

func suffix(id:int,stage:int) -> int:
 return BONUSES[id][stage-1]

func bounds(id:int,stage:int) -> Vector2:
 var stat:int=suffix(id,stage)
 var scale:float=(0.60+0.17*int(TIER[stage]))*(1.0 if major(stage) else 0.22)
 if stat in [1,2,3]:
  scale*=0.32 if id>=7 else 0.65
 if stat==9 and id>=7:
  scale*=1.24
 var upper:float=snappedf(float(UNIT[stat])*scale,0.01)
 return Vector2(snappedf(upper*0.25,0.01),upper)

func rolled(id:int,stage:int) -> float:
 var span:Vector2=bounds(id,stage)
 return snappedf(lerpf(span.x,span.y,float(ITEMS[id][2])/100.0),0.01)

func gear_totals(plan:Array[int]) -> Array[float]:
 var totals:Array[float]=[0,0,0,0,0,0,0,0,0,0,0,0,0,0]
 if gear_on:
  for slot in plan.size():
   var id:int=plan[slot]
   if id<0 or (slot>=11 and slot!=active_slot()):
    continue
   for stat in primary_lines(id):
    totals[stat]+=base_amount(id,stat)
   for stage in range(1,stages[id]+1):
    totals[suffix(id,stage)]+=rolled(id,stage)
 return totals

func bind_stats(model:Combat,plan:Array[int]) -> void:
 var totals:Array[float]=gear_totals(plan)
 model.lab.assign(lab_values)
 for i in 8:
  model.lab[i]+=totals[i]
 model.lab[0]+=totals[attack_type()]
 model.gear_dodge=totals[12]/100.0
 model.gear_mastery=totals[13]/100.0
 model.gear_health=totals[8]
 model.gear_armor=totals[9]

func gear_save() -> void:
 var cfg:ConfigFile=ConfigFile.new()
 for key:String in ["worn","levels","stages","locks","scrolls","essence","gear_on"]:
  cfg.set_value("kit",key,get(key))
 save_ok=cfg.save(GEAR_PATH)==OK

func gear_load() -> void:
 worn.resize(16)
 worn.fill(-1)
 levels.resize(ITEMS.size())
 levels.fill(1)
 locks.resize(ITEMS.size())
 locks.fill(false)
 stages.clear()
 for item:Array in ITEMS:
  stages.append(int(item[1])-1 if item[1]<5 else 5)
 var cfg:ConfigFile=ConfigFile.new()
 if cfg.load(GEAR_PATH)!=OK:
  return
 var kit:PackedInt32Array=PackedInt32Array(cfg.get_value("kit","worn",[]))
 var lv:PackedInt32Array=PackedInt32Array(cfg.get_value("kit","levels",[]))
 if kit.size()!=16:
  return
 for i in 16:
  var id:int=kit[i]
  if id>=0 and id<ITEMS.size() and ITEMS[id][0]==(8 if i==9 else i) and not worn.has(id):
   worn[i]=id
 gear_on=bool(cfg.get_value("kit","gear_on",true))
 var ranks_saved:Array=cfg.get_value("kit","stages",[])
 var saved_locks:Array=cfg.get_value("kit","locks",[])
 for i in mini(stages.size(),ranks_saved.size()):
  stages[i]=clampi(int(ranks_saved[i]),0,14)
 for i in mini(locks.size(),saved_locks.size()):
  locks[i]=bool(saved_locks[i])
 var stock:Array=cfg.get_value("kit","scrolls",[])
 for i in mini(stock.size(),3):
  scrolls[i]=maxi(0,int(stock[i]))
 essence=maxi(0,int(cfg.get_value("kit","essence",0)))
 for i in mini(levels.size(),lv.size()):
  levels[i]=clampi(lv[i],1,200)
  while stages[i]<14 and levels[i]>LIMIT[stages[i]]:
   stages[i]+=1

func scroll_type(id:int) -> int:
 var slot:int=ITEMS[id][0]
 return 2 if slot>=11 else 1 if slot in [7,8] else 0

func enhance_item(id:int,bulk:bool) -> bool:
 var currency:int=scroll_type(id)
 var count:int=mini(int(LIMIT[stages[id]])-levels[id],scrolls[currency])
 if count<1:
  return false
 if not bulk:
  count=1
 levels[id]+=count
 scrolls[currency]-=count
 return true

func ascend_item(id:int) -> bool:
 var stage:int=stages[id]
 if stage>=14 or levels[id]!=LIMIT[stage] or essence<COST[stage+1]:
  return false
 essence-=int(COST[stage+1])
 stages[id]+=1
 return true

func kit_button(x:int,y:int,w:int,h:int,caption:String,action:Callable) -> Button:
 var b: Button=make_button(Vector2(x,y),Vector2(w,h),caption)
 b.reparent(gear_panel,false)
 b.clip_text=true
 b.add_theme_font_size_override("font_size",13)
 b.pressed.connect(action)
 return b

func kit_label(x:int,y:int,caption:String,px:int,tint:Color) -> Label:
 var l: Label=make_label(Vector2(x,y),caption,px,tint)
 l.reparent(gear_panel,false)
 return l

func build_gear() -> void:
 gear_panel=ColorRect.new()
 gear_panel.color=Color("#091421")
 gear_panel.size=Vector2(400,720)
 add_child(gear_panel)
 gear_panel.hide()
 kit_label(15,11,"Inventory",21,GOLD)
 gear_toggle=kit_button(180,10,109,36,"Gear ON",toggle_gear)
 kit_button(297,10,88,36,"Close",gear_panel.hide)
 gear_note=kit_label(16,53,"",12,BLUE)
 var stage_view:Panel=plate(gear_panel,14,79,372,285,"#101f32")
 stage_view.name="Vessel"
 stage_view.draw.connect(draw_inventory_vessel.bind(stage_view))
 var spots:Array[Vector2]=[Vector2(20,86),Vector2(20,155),Vector2(20,224),Vector2(20,293),Vector2(309,86),Vector2(309,155),Vector2(309,224)]
 for i in 7:
  var equipped_btn:Button=kit_button(int(spots[i].x),int(spots[i].y),71,63,"",tap_slot.bind(i))
  equipped_btn.draw.connect(draw_piece.bind(equipped_btn,i,true))
  gear_slots.append(equipped_btn)
 kit_button(309,293,71,63,"Clear",wear_set.bind(-1))
 gear_pager=gear_stamp(gear_panel,95,307,210,40,"",14,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
 for family in 2:
  var y:int=381+116*family
  var hue:Color=Color("#ffb685") if family==0 else Color("#78e2dd")
  gear_stamp(gear_panel,16,y,248,32,"Vanguard   /   Melee" if family==0 else "Windstalker   /   Ranged",15,hue)
  kit_button(278,y,106,33,"Equip set",wear_set.bind(family*7))
  for n in 7:
   var i:int=family*7+n
   var cell:Button=kit_button(13+n*54,y+39,50,66,"",tap_bag.bind(i))
   cell.draw.connect(draw_piece.bind(cell,i,false))
   bag_cells.append(cell)
 kit_label(15,614,"Off = damage type inactive for this weapon",13,PALE)
 kit_label(15,634,"Locked pieces stay equipped when switching sets.",12,BLUE)
 kit_button(14,662,159,41,"Refill test supplies",refill_gear)
 kit_label(187,674,"Training · Edits reset fight",12,BLUE)
 sheet=ColorRect.new()
 sheet.color=Color("#030913dc")
 sheet.size=Vector2(400,720)
 gear_panel.add_child(sheet)
 sheet.hide()
 sheet.scale=Vector2(0.82,0.82)
 sheet.position=Vector2(36,64.8)
 var veil:Panel=plate(sheet,-50,-85,500,890,"#030913dc")
 veil.mouse_filter=Control.MOUSE_FILTER_STOP
 plate(sheet,10,22,380,676,"#152232")
 banner=plate(sheet,10,22,380,43,"#39465c")
 gear_head=gear_stamp(sheet,53,23,294,40,"",18,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
 sheet_button(343,24,39,38,"×",sheet.hide)
 grade_tag=gear_stamp(sheet,125,59,150,23,"",14,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
 plate(sheet,125,59,150,23,"#0b1221").move_to_front()
 grade_tag.move_to_front()
 tile=plate(sheet,58,81,74,74,"#19283b")
 tile.scale=Vector2(0.73,0.73)
 tile.draw.connect(draw_emblem)
 sheet_button(17,89,36,40,"‹",cycle.bind(-1))
 sheet_button(347,89,36,40,"›",cycle.bind(1))
 gear_info=gear_stamp(sheet,120,79,225,59,"",13,PALE)
 compare_btn=sheet_button(22,139,102,34,"Compare",compare_gear)
 future_btn=sheet_button(130,139,160,34,"Ranges",future_gear)
 lock_btn=sheet_button(296,139,82,34,"Lock",lock_item)
 plate(sheet,21,178,358,393,"#0b1422")
 viewport_stats=ScrollContainer.new()
 viewport_stats.position=Vector2(23,180)
 viewport_stats.size=Vector2(354,389)
 viewport_stats.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 sheet.add_child(viewport_stats)
 rows_box=Control.new()
 viewport_stats.add_child(rows_box)
 cost_label=gear_stamp(sheet,26,572,244,38,"",12,PALE)
 gear_ring=sheet_button(270,573,108,36,"Ring I",switch_ring)
 gear_upgrade=sheet_button(22,612,171,36,"Enhance",upgrade_gear.bind(false))
 bulk_btn=sheet_button(199,612,179,36,"To cap",upgrade_gear.bind(true))
 gear_equip=sheet_button(22,653,356,38,"Equip",equip_gear)
 for action_btn:Button in [gear_equip,gear_upgrade,bulk_btn]:
  var skin:StyleBoxFlat=action_btn.get_theme_stylebox("normal") as StyleBoxFlat
  skin.bg_color=Color("#15604e") if action_btn==gear_equip else Color("#674719")
  skin.border_color=Color("#55cfa4") if action_btn==gear_equip else Color("#d4a955")

var banner:Panel
var tile:Panel
var grade_tag:Label
var viewport_stats:ScrollContainer
var rows_box:Control

func plate(host:Control,x:int,y:int,w:int,h:int,hex_color:String) -> Panel:
 var pane:Panel=Panel.new()
 pane.position=Vector2(x,y)
 pane.size=Vector2(w,h)
 pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var skin:StyleBoxFlat=StyleBoxFlat.new()
 skin.bg_color=Color(hex_color)
 skin.set_corner_radius_all(9)
 pane.add_theme_stylebox_override("panel",skin)
 host.add_child(pane)
 return pane

func gear_stamp(host:Control,x:int,y:int,w:int,h:int,caption:String,px:int,tint:Color,align:HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
 var tag:Label=Label.new()
 tag.position=Vector2(x,y)
 tag.size=Vector2(w,h)
 tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
 tag.horizontal_alignment=align
 tag.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 tag.clip_text=true
 tag.add_theme_font_size_override("font_size",px)
 tag.add_theme_color_override("font_color",tint)
 tag.text=caption
 host.add_child(tag)
 return tag

func draw_emblem() -> void:
 if gear_pick<0:
  return
 draw_slot_shape(tile,ITEMS[gear_pick][0],rarity_color(stages[gear_pick]).lightened(0.26))

func draw_slot_shape(surface:Control,slot_id:int,hue:Color) -> void:
 var forms:Array=[
  [13,26,21,15,37,10,53,15,61,26,56,57,43,63,43,41,54,34,38,37,20,34,31,41,31,63,18,57],
  [10,20,25,11,37,23,49,11,64,20,54,38,52,58,37,64,22,58,20,38],
  [7,40,17,21,37,12,57,21,67,40,55,56,37,47,19,56],
  [18,12,56,12,61,60,42,63,37,32,32,63,13,60],
  [25,12,49,12,65,62,37,55,9,62],
  [20,59,19,43,9,29,15,25,24,33,22,15,29,13,33,27,34,9,41,9,42,27,47,13,53,16,51,32,58,23,63,27,53,47,48,61],
  [29,12,56,12,50,44,55,60,11,60,12,50,30,40],
  [23,40,37,26,51,40,37,63],
  [],[],[9,25,65,25,65,49,9,49],
  [12,57,24,45,16,37,21,32,30,39,54,12,65,9,62,21,36,45,43,54,38,59,30,51,18,63]]
 var form:Array=forms[2 if slot_id==1 else 1 if slot_id==2 else slot_id]
 var pts:PackedVector2Array=[]
 for j in range(0,form.size(),2):
  pts.append(Vector2(form[j],form[j+1]))
 surface.draw_colored_polygon(pts,hue.darkened(0.33))
 pts.append(pts[0])
 surface.draw_polyline(pts,hue,2,true)
 if slot_id!=11:
  surface.draw_colored_polygon(PackedVector2Array([Vector2(37,32),Vector2(43,39),Vector2(37,48),Vector2(31,39)]),Color.WHITE)

func sheet_button(x:int,y:int,w:int,h:int,caption:String,action:Callable) -> Button:
 var b:Button=kit_button(x,y,w,h,caption,action)
 b.reparent(sheet,false)
 return b

func cycle(direction:int) -> void:
 pick_gear(posmod(gear_pick+direction,ITEMS.size()))

func lock_item() -> void:
 locks[gear_pick]=not locks[gear_pick]
 gear_save()
 draw_gear()

func compare_gear() -> void:
 comparing=not comparing
 draw_gear()

func future_gear() -> void:
 future=not future
 draw_gear()

func open_gear() -> void:
 running=false
 dragging=false
 input_vector=Vector2.ZERO
 refresh()
 gear_panel.show()
 sheet.hide()
 gear_pick=-1

 draw_gear()

func wear_set(first:int) -> void:
 for i in 7:
  if worn[i]<0 or not locks[worn[i]]:
   worn[i]=first+i if first>=0 else -1
 gear_on=true
 update_gear()

func tap_slot(index:int) -> void:
 var slot: int=active_slot() if index==11 else index
 if worn[slot]>=0:
  pick_gear(worn[slot])
  return
 for i in ITEMS.size():
  if ITEMS[i][0]==(8 if slot==9 else slot) and not worn.has(i):
   pick_gear(i)
   return

func tap_bag(index:int) -> void:
 pick_gear(index)

func pick_gear(id:int) -> void:
 if id<0 or id>=ITEMS.size():
  return
 sheet.show()
 comparing=false
 gear_pick=id
 ring_slot=9 if worn[8]>=0 and worn[9]<0 else 8

 draw_gear()

func switch_ring() -> void:
 ring_slot=17-ring_slot
 draw_gear()

func toggle_gear() -> void:
 gear_on=not gear_on
 update_gear()

func refill_gear() -> void:
 essence=maxi(essence,1500000)
 for i in 3:
  scrolls[i]=maxi(scrolls[i],500)
 gear_save()
 draw_gear()

func update_gear() -> void:
 gear_save()
 reset()
 draw_gear()

func kit_plan(id:int) -> Array[int]:
 var plan: Array[int]=worn.duplicate()
 var slot: int=ITEMS[id][0]
 if plan.has(id):
  plan[plan.find(id)]=-1
 elif slot==8:
  plan[ring_slot]=id
 else:
  plan[slot]=id
 return plan

func equip_gear() -> void:
 if gear_pick<0 or not gear_on:
  return
 var slot: int=ITEMS[gear_pick][0]
 if slot>=11 and slot!=active_slot():
  match slot:
   11: select_style(Combat.Style.RANGED)
   12: select_pair()
   13: select_reaper()
   14: select_staff()
   15: select_claws()
  draw_gear()
  return
 var dest:int=ring_slot if slot==8 else slot
 if (worn.has(gear_pick) and locks[gear_pick]) or (not worn.has(gear_pick) and worn[dest]>=0 and locks[worn[dest]]):
  return
 worn=kit_plan(gear_pick)
 comparing=false
 update_gear()

func upgrade_gear(bulk:bool) -> void:
 var id:int=gear_pick
 if id<0:
  return
 if levels[id]==LIMIT[stages[id]]:
  if bulk or not ascend_item(id):
   return
 elif not enhance_item(id,bulk):
  return
 comparing=false
 update_gear()

func rarity_color(stage:int) -> Color:
 return Color(FRAME[TIER[stage]])

func family_name(id:int) -> String:
 return "Vanguard" if id<7 else "Windstalker"

func paint_item(b:Button,id:int,slot_name:String) -> void:
 var hue:Color=rarity_color(stages[id]) if id>=0 else Color("#304660")
 var box:StyleBoxFlat=b.get_theme_stylebox("normal") as StyleBoxFlat
 box.bg_color=Color("#102034").lerp(hue,0.13 if id>=0 else 0.02)
 box.border_color=hue
 box.set_border_width_all(2 if id>=0 and worn.has(id) else 1)
 b.tooltip_text=slot_name if id<0 else "%s %s · %s · Lv. %d" % [family_name(id),ITEMS[id][3],GRADE[stages[id]],levels[id]]
 b.queue_redraw()

func draw_piece(b:Button,index:int,equipped_slot:bool) -> void:
 var id:int=worn[index] if equipped_slot else index
 var slot_id:int=index%7
 var hue:Color=Color("#58728a") if id<0 else rarity_color(stages[id]).lightened(0.32)
 var accent:Color=Color("#ffb685") if id<7 else Color("#78e2dd")
 var size_px:float=42.0 if equipped_slot else 40.0
 b.draw_set_transform(Vector2((b.size.x-size_px)*0.5,4),0,Vector2.ONE*size_px/74.0)
 draw_slot_shape(b,slot_id,hue)
 b.draw_set_transform(Vector2.ZERO)
 var caption:String=str(SLOTS[slot_id]) if equipped_slot else "Lv %d" % levels[id]
 b.draw_string(ThemeDB.fallback_font,Vector2(0,b.size.y-6),caption,HORIZONTAL_ALIGNMENT_CENTER,b.size.x,11,PALE if id>=0 else Color("#86a0bb"))
 if id<0:
  return
 b.draw_line(Vector2(10,2),Vector2(b.size.x-10,2),accent,2)
 if not equipped_slot and worn.has(id):
  b.draw_circle(Vector2(8,9),6,Color("#126652"))
  b.draw_polyline(PackedVector2Array([Vector2(5,9),Vector2(7,11),Vector2(11,6)]),Color.WHITE,1.6)
 if locks[id]:
  var x:float=b.size.x-9
  b.draw_arc(Vector2(x,9),3,PI,TAU,10,GOLD,1.5)
  b.draw_rect(Rect2(x-4,9,8,6),GOLD)

func draw_inventory_vessel(host:Panel) -> void:
 var center:Vector2=Vector2(186,128)
 var hue:Color=Color("#ffb685") if attack_type()==10 else Color("#78e2dd")
 for i in 5:
  host.draw_circle(center,101-i*14,Color(hue,0.032))
 for radius:int in [79,96]:
  host.draw_arc(center,radius,0,TAU,96,Color(hue,0.24),1.0,true)
 for i in 24:
  var axis:Vector2=Vector2.RIGHT.rotated(i*TAU/24.0)
  host.draw_line(center+axis*92,center+axis*99,Color(hue,0.6),1.5)
 for side:int in [-1,1]:
  host.draw_set_transform(center,0,Vector2(side,1))
  host.draw_colored_polygon(PackedVector2Array([Vector2(0,-36),Vector2(43,-16),Vector2(67,76),Vector2(26,60),Vector2(0,88)]),Color("#172338"))
  host.draw_colored_polygon(PackedVector2Array([Vector2(0,-82),Vector2(29,-59),Vector2(36,-29),Vector2(0,-3)]),hue.darkened(0.42))
  host.draw_colored_polygon(PackedVector2Array([Vector2(0,-67),Vector2(23,-40),Vector2(13,-16),Vector2(0,-9)]),Color("#091020"))
  host.draw_line(Vector2(4,-34),Vector2(14,-38),hue,3,true)
  var slot_id:int=1 if side<0 else 4
  var trim:Color=rarity_color(stages[worn[slot_id]]) if worn[slot_id]>=0 else Color("#455774")
  host.draw_colored_polygon(PackedVector2Array([Vector2(0,-2),Vector2(40,-28),Vector2(62,2),Vector2(35,17),Vector2(22,52),Vector2(0,67)]),trim.darkened(0.47))
  host.draw_polyline(PackedVector2Array([Vector2(0,30),Vector2(34,5),Vector2(55,1)]),hue,2,true)
  host.draw_colored_polygon(PackedVector2Array([Vector2(0,3),Vector2(10,18),Vector2(0,36)]),hue)
 host.draw_set_transform(Vector2.ZERO)

func unit_for(stat:int) -> String:
 return "" if stat in [7,9] else "%"

func comparison(id:int) -> String:
 var plan:Array[int]=kit_plan(id)
 var before:Array[float]=gear_totals(worn)
 var after:Array[float]=gear_totals(plan)
 var target:int=ring_slot if ITEMS[id][0]==8 else ITEMS[id][0]
 var other:int=worn[target]
 var out:String="Gear changes · Before caps\n"
 if worn.has(id):
  out+="Removing "+str(ITEMS[id][3])
 elif other>=0:
  out+="Replacing "+family_name(other)+" "+str(ITEMS[other][3])
 else:
  out+="Equipping into an empty slot"
 for i in 14:
  if irrelevant(i):
   continue
  var delta:float=after[i]-before[i]
  if absf(delta)>0.001:
   out+="\n[color=%s]%s   %+.2f%s[/color]" % ["#72E6B1" if delta>0 else "#ff876a",ATTR[i],delta,unit_for(i)]
 var predicted:float=benchmark(combat.ranks,plan)
 if absf(predicted-boss_dps)>0.05:
  out+="\n\n30s single target   %.1f → %.1f DPS" % [boss_dps,predicted]
 return out

func details(id:int,compare_mode:bool) -> void:
 for node:Node in rows_box.get_children():
  rows_box.remove_child(node)
  node.queue_free()
 var y:int=0
 if compare_mode:
  var report:RichTextLabel=RichTextLabel.new()
  report.bbcode_enabled=true
  report.size=Vector2(321,300)
  report.position=Vector2(10,7)
  report.fit_content=true
  report.scroll_active=false
  report.mouse_filter=Control.MOUSE_FILTER_IGNORE
  report.add_theme_font_size_override("normal_font_size",15)
  report.add_theme_constant_override("line_separation",7)
  rows_box.add_child(report)
  report.text=comparison(id)
  y=report.get_content_height()+22
 else:
  for stat in primary_lines(id):
   gear_stamp(rows_box,11,y,180,20,ATTR[stat]+(" · Off" if irrelevant(stat) else ""),14,PALE)
   gear_stamp(rows_box,184,y,145,20,"+%.2f%s" % [base_amount(id,stat),unit_for(stat)],14,Color("#ffa981") if irrelevant(stat) else Color("#76efb2"),HORIZONTAL_ALIGNMENT_RIGHT)
   y+=20
  plate(rows_box,5,y,330,24,"#1b2c40")
  gear_stamp(rows_box,12,y,150,24,"Resonance",13,PALE)
  plate(rows_box,111,y+9,155,6,"#081221")
  if ITEMS[id][2]>0:
   plate(rows_box,111,y+9,roundi(1.55*ITEMS[id][2]),6,"#63dfc2")
  gear_stamp(rows_box,267,y,58,24,"%d%%" % ITEMS[id][2],14,PALE,HORIZONTAL_ALIGNMENT_RIGHT)
  y+=24
  var current:int=stages[id]
  for step_id in range(1,15):
   var locked:bool=step_id>current
   var key:int=suffix(id,step_id)
   var shade:Color=rarity_color(step_id).lightened(0.22)
   var panel:Panel=plate(rows_box,5,y,330,20,"#263348" if step_id==current+1 else "#131f30" if step_id%2 else "#0e1929")
   panel.set_meta("locked",locked)
   if locked:
    var shackle:Panel=plate(panel,7,4,8,10,shade.to_html())
    shackle.name="Padlock"
    plate(panel,9,6,4,6,"#131f30")
    plate(panel,5,9,12,8,shade.to_html())
    plate(panel,10,11,2,4,"#131f30")
   else:
    plate(panel,7,6,8,8,shade.to_html())
   gear_stamp(panel,22,0,87,20,GRADE[step_id],12,shade)
   gear_stamp(panel,111,0,133,20,ATTR[key]+(" · Off" if irrelevant(key) else ""),13,Color("#abb9ce") if locked else PALE)
   gear_stamp(panel,235,0,90,20,"+%.2f%s" % [rolled(id,step_id),unit_for(key)],13,Color("#abb9ce") if locked else Color("#ffa981") if irrelevant(key) else Color("#76efb2"),HORIZONTAL_ALIGNMENT_RIGHT)
   y+=20
   if future:
    var span:Vector2=bounds(id,step_id)
    gear_stamp(rows_box,14,y,315,21,"%s   ·   %s   ·   %.2f – %.2f%s" % ["Locked" if locked else "Active","Major" if major(step_id) else "Minor",span.x,span.y,unit_for(key)],12,Color("#a2b5ce"))
    y+=25
 rows_box.custom_minimum_size=Vector2(335,y+5)
 rows_box.size=rows_box.custom_minimum_size
 viewport_stats.scroll_vertical=0

func draw_gear() -> void:
 gear_toggle.text="Gear ON" if gear_on else "Gear OFF"
 gear_note.text="%d Dimensional Essence   ·   %s" % [essence,"Local" if save_ok else "Save failed"]
 gear_pager.text=("%s    ·    %d / 7" % ["Melee" if attack_type()==10 else "Ranged",7-worn.slice(0,7).count(-1)]) if gear_on else "Gear disabled"
 gear_panel.get_node("Vessel").queue_redraw()
 for i in 7:
  paint_item(gear_slots[i],worn[i],SLOTS[i])
 for i in 14:
  paint_item(bag_cells[i],i,"")
 var id:int=gear_pick
 if id<0:
  return
 var stage:int=stages[id]
 var slot:int=ITEMS[id][0]
 var equipped:bool=worn.has(id)
 var inactive:bool=slot>=11 and slot!=active_slot()
 var at_cap:bool=levels[id]>=LIMIT[stage]
 var final_cap:bool=stage==14 and at_cap
 var kind:int=scroll_type(id)
 var ink:Color=rarity_color(stage)
 gear_head.text=(family_name(id)+" "+str(ITEMS[id][3])).strip_edges()
 var band:StyleBoxFlat=banner.get_theme_stylebox("panel") as StyleBoxFlat
 band.bg_color=ink.darkened(0.52)
 var frame:StyleBoxFlat=tile.get_theme_stylebox("panel") as StyleBoxFlat
 frame.bg_color=ink.darkened(0.79)
 frame.border_color=ink
 frame.set_border_width_all(2)
 tile.queue_redraw()
 grade_tag.text=GRADE[stage]
 grade_tag.add_theme_color_override("font_color",ink.lightened(0.24))
 gear_info.text="Level %d / %d\nCraftsmanship %+.0f%%\n%s" % [levels[id],LIMIT[stage],craft(id),"Equipped" if equipped else SLOTS[mini(11,slot)]]
 lock_btn.text="Unlock" if locks[id] else "Lock"
 gear_ring.visible=slot==8 and not equipped and worn[8]>=0 and worn[9]>=0
 gear_ring.text="Swap "+str(SLOTS[ring_slot])
 compare_btn.text="Details" if comparing else "Compare"
 compare_btn.disabled=inactive or not gear_on
 future_btn.visible=not comparing
 future_btn.text="Hide ranges" if future else "Ranges"
 details(id,comparing and not inactive and gear_on)
 var dest:int=ring_slot if slot==8 else slot
 var blocked:bool=locks[id] if equipped else worn[dest]>=0 and locks[worn[dest]]
 gear_equip.disabled=not gear_on or (blocked and not inactive)
 gear_equip.text="Enable gear first" if not gear_on else "Switch weapon to inspect" if inactive else "Unlock equipped item first" if blocked else "Unequip" if equipped else "Equip"
 cost_label.text="%s Scrolls   %d\nDimensional Essence   %d" % [["Armor","Jewelry","Weapon"][kind],scrolls[kind],essence]
 bulk_btn.visible=not at_cap
 bulk_btn.disabled=scrolls[kind]<=0
 bulk_btn.text="Enhance ×%d" % mini(scrolls[kind],int(LIMIT[stage])-levels[id])
 gear_upgrade.size.x=356 if at_cap else 171
 gear_upgrade.disabled=final_cap or (essence<COST[stage+1] if at_cap and stage<14 else scrolls[kind]<=0)
 gear_upgrade.text="Nexus · Max level" if final_cap else "Ascension → %s   ·   %d Essence" % [GRADE[stage+1],COST[stage+1]] if at_cap else "Enhance · 1 scroll"
