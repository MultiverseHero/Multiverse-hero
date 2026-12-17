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
