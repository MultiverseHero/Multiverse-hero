extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 const World:=preload("res://practice_world.gd")
 const Arena:=preload("res://dojo.gd")
 var w:=World.new()
 root.add_child(w)
 assert(w.opening and not w.near_dojo())
 w.inspect_fan()
 w.make_bond()
 w.hero.position=w.DOJO_POS
 w.update_dojo()
 assert(w.dojo_prompt.visible)
 var hp:=w.health
 var saved:=FileAccess.get_sha256(w.SLOT)
 for stance:bool in [false,true]:
  w.fan.change_stance(stance)
  w.apply_gear()
  w.dojo_prompt.pressed.emit()
  await process_frame
  await process_frame
  var a:=root.get_child(-1) as Arena
  assert(a!=null and a.fan.melee==stance)
  assert(a.fan.strike_power==w.fan.strike_power and a.fan.book.ranks==w.fan.book.ranks)
  a.hero.position.z=1.5
  for n:int in [1,3,12]:
   assert(a.pack.size()==n)
   for i:int in 120:a._physics_process(1.0/60)
   assert(a.fan.damage>0)
   a.next_group()
  a.leave_arena()
  await process_frame
  assert(w.hero.position.distance_to(w.DOJO_POS)<0.15 and w.health==hp and w.camera.current)
  assert(saved==FileAccess.get_sha256(w.SLOT))
 print("PASS portal")
 quit()
