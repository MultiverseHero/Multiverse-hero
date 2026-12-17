extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var t: Node = load("res://trial.tscn").instantiate()
 root.add_child(t)
 await process_frame
 var buttons: Array = [t.style_buttons[0],t.style_buttons[1],t.pair_button,t.reap_button,t.staff_button,t.claw_tab]
 for btn: Button in buttons:
  btn.pressed.emit()
  await process_frame
  for p: int in 3:
   t.preset_buttons[p].pressed.emit()
   var g: RefCounted = t.combat
   var points: int = g.extra_rank
   for rank: int in g.ranks:
    points+=rank
   assert(points==60 and g.valid_build(g.ranks) and t.preset_buttons[p].text.begins_with("•"))
   for y: int in [580,165]:
    g.reset(5)
    g.hero=Vector2(200,y)
    var burst: float=0
    for frame: int in 1800:
     g.step(1.0/60,Vector2.ZERO)
     if frame==299:
      burst=(g.basic_total+g.skill_total)/5.0
    for j: int in 13:
     if (j==0)==(y==580):
      assert(g.enemies[j].last_damage==0)
    assert(g.basic_total+g.skill_total>0)
    print("RESULT ",btn.text," ",p," ",y," ",burst," ",(g.basic_total+g.skill_total)/30.0)
   t.reset()
 print("ALL_PASS")
 quit()
