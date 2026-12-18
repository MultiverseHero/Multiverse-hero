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
 world.hero.position=Vector3.ZERO
 world.camera.span=39.0
 await process_frame
 await process_frame
 for point:Vector3 in [Vector3(-7,1,0),Vector3(7,1,0),Vector3(0,1,-7),Vector3(0,1,7)]:
  assert(world.camera.is_position_in_frustum(point))
 world.hero.pointer(0,Vector2(360,960),true)
 var drag:=InputEventScreenDrag.new()
 drag.index=0
 drag.position=Vector2(440,960)
 world.hero._input(drag)
 world.hero._physics_process(0.1)
 assert(world.hero.position.x>0.45)
 world.hero.pointer(0,drag.position,false)
 assert(world.hero.stick==Vector2.ZERO)
 print("FIELD_PASS")
 quit()
