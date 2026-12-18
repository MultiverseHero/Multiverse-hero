extends SceneTree
func _initialize() -> void:
 test.call_deferred()
func test() -> void:
 var world:Node=load("res://field.tscn").instantiate()
 root.add_child(world)
 await process_frame
 world.lens.pressed.emit()
 world.zoom.pressed.emit()
 assert(not world.ortho and world.near_view)
 world.lens.pressed.emit()
 world.zoom.pressed.emit()
 for p:Vector2 in [Vector2(0,-18),Vector2.ZERO,Vector2(15,0),Vector2.ZERO,Vector2(0,16)]:
  for i:int in 440:
   var pos:=Vector2(world.hero.position.x,world.hero.position.z)
   world.walk((p-pos).limit_length(0.09))
  await process_frame
  assert(Vector2(world.hero.position.x,world.hero.position.z).distance_to(p)<0.01)
 await process_frame
 assert(world.title.text.contains("COMPLETE"))
 print("FIELD_PASS")
 quit()
