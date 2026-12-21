extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func check(g:World,copy:String) -> void:
 g.sync_goal()
 g.guide_tick()
 assert(g.objective.text==copy,g.objective.text)
 assert(g.objective.visible==(copy!=""))
 assert(g.objective.size.x<=345 and g.objective.size.y<100)
 assert(g.objective.mouse_filter==Control.MOUSE_FILTER_IGNORE)
 if g.arrow.visible:assert(not g.objective.get_rect().grow(18).has_point(g.arrow.position))
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 assert(not g.objective.visible)
 g.inspect_fan()
 g.make_bond()
 g.first_hunt=true
 g.fan.change_stance(false)
 check(g,"Keep the marked\nguard at range")
 g.fan.change_stance(true)
 check(g,"Move close to the\nmarked guard")
 g.liberated=true
 check(g,"Collect the spark")
 g.first_hunt=false
 g.east_stage=1
 check(g,"Open the bridge cache")
 g.east_stage=2
 check(g,"Defeat the\nCrown Sentinel")
 g.east_stage=3
 check(g,"Visit the west shrine")
 g.crystal_mask=1
 check(g,"Reach the island chest")
 g.claimed=true
 check(g,"Visit the south shrine")
 g.crystal_mask=7
 g.watch_active=true
 g.watch_gear=true
 g.watch_kills=4
 check(g,"Defeat foes   4/6")
 g.bag.show()
 g.guide_tick()
 assert(not g.objective.visible)
 g.bag.hide()
 g.fan.book.show_book(g)
 g.guide_tick()
 assert(not g.objective.visible)
 g.close_tree()
 g.watch_paid=true
 check(g,"Find the shrine past\nthe south garden")
 g.ridge_found=true
 check(g,"")
 print("PASS HUD goals, both styles, size, menus, input passthrough, arrow clearance, finish")
 quit()
