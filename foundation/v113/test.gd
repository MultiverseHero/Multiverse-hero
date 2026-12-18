extends SceneTree
func _initialize() -> void:
 test.call_deferred()
func test() -> void:
 var world:Node=load("res://sanctuary.tscn").instantiate()
 root.add_child(world)
 await process_frame
 assert(world.camera.projection==Camera3D.PROJECTION_ORTHOGONAL)
 for dir:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
  world.hero.position=Vector3.ZERO
  world.hero.walk(dir*20)
  await process_frame
  assert(world.hero.position.dot(Vector3(dir.x,0,dir.y))>6.9)
  await process_frame
  assert(world.camera.is_position_in_frustum(world.hero.position))
 print("FIELD_PASS")
 quit()
