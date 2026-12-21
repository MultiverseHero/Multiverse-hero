extends SceneTree
const World:=preload("res://sanctuary.gd")
const Route:=preload("res://route.gd")
func _initialize() -> void:
 run.call_deferred()
func walkable(a:Vector2,b:Vector2) -> void:
 for i:int in 151:
  var sample:=a.lerp(b,i/150.0)
  assert(Route.height(sample)>=0.0,str(sample))
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 for edge:Vector2 in [Vector2(-18,1),Vector2(0,7),Vector2(2.5,-4.1),Vector2(-3.35,3.25)]:
  walkable(Vector2.ZERO,edge)
 walkable(Vector2.ZERO,Vector2(6.35,-2.1))
 for side:int in [-1,1]:
  walkable(Vector2(6,2.1*side),Vector2(13,2.1*side))
 walkable(Vector2(13,0),Vector2(24,1.2))
 walkable(Vector2(13,0),Vector2(13,-5.25))
 assert(Route.height(Vector2(13,-5.4))<0)
 var last:=Vector2(13,-Route.EAST_RADIUS)
 for j:int in Route.ISLES.size():
  var spot:Vector2=Route.ISLES[j]
  assert(is_equal_approx(Route.height(spot),Route.RISE[j]))
  var between:=last.lerp(spot,0.5)
  if j==0:between=last.lerp(spot,0.2)
  assert(Route.height(between)<0.0)
  last=spot
 assert(g.pack[8].elite and g.pack[8].zone_level==5)
 assert(g.pack[3].zone_level==1)
 for i:int in g.pack.size():
  var actor:=g.pack[i]
  if i in [3,4,5]:assert(actor.zone_level==1)
  if actor.zone_level>1:assert(not actor.in_territory(Vector3.ZERO))
  for j:int in range(i+1,g.pack.size()):
   var other:=g.pack[j]
   if actor.home.distance_to(other.home)<5.5:
    assert(absi(actor.zone_level-other.zone_level)<=1)
 assert(g.pack[8].hp==1281)
 for m in g.pack:
  assert(m.position.distance_to(g.PRACTICE_AT)>6.11)
  for j:int in 64:
   var a:float=TAU*j/64.0
   var point:Vector3=m.bound(m.position+Vector3(cos(a),0,sin(a))*9,6.55)
   assert(absf(Route.height(Vector2(point.x,point.z))-point.y)<0.1,str(point))
 g.hero.position=Vector3(0,0.05,0)
 for i:int in 1200:
  g.hero.walk(Vector2(-0.015,1.0/1200))
 assert(g.hero.position.distance_to(g.SPOTS[0])<0.2)
 g.hero.position=Vector3(13,0.05,0)
 for i:int in 1100:
  g.hero.walk(Vector2(0.01,1.2/1100))
 assert(g.hero.position.distance_to(g.pack[8].home)<0.2)
 g.camera.frame(g.hero.position)
 g.mob_tags.queue_redraw()
 await process_frame
 await process_frame
 print("PASS playable routes, 7 island gaps, hero travel, encounter bounds and markers")
 quit()
