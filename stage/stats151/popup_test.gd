extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func press(panel:Panel,caption:String) -> void:
 for child:Node in panel.get_children():
  if child is Button and child.text==caption and not child.disabled:
   child.pressed.emit()
   return
 assert(false,caption)
func run() -> void:
 const World:=preload("res://sanctuary.gd")
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 var b:=g.fan.book
 b.show_book(g)
 assert(b.preview and not b.detail)
 b.ui.get_node("Skill3").pressed.emit()
 assert(b.detail)
 b.dismiss(g)
 g.close_tree()
 g.make_bond()
 g.weapon_level=30
 g.apply_gear()
 b.show_book(g)
 for melee:bool in [true,false]:
  b.swap(g,melee)
  for i:int in b.CAPS.size():
   b.ui.get_node("Skill%d"%i).pressed.emit()
   assert(b.detail and b.picked==i)
   var body:=b.ui.get_node("CardBody") as Label
   assert(body.size.x<=512 and body.get_line_count()<=3)
   b.dismiss(g)
  assert(b.left()==29)
  press(b.ui,"?")
  assert(b.help_open)
  b.dismiss(g)
  b.ui.get_node("Skill3").pressed.emit()
  for j:int in 5:press(b.ui,"+")
  assert(b.ranks[3]==5)
  press(b.ui,"Specialization")
  b.inspect_option(g,0)
  assert(b.spec_left()==3)
  press(b.ui,"Learn")
  assert(b.spec_left()==2)
  press(b.ui,"Back")
  press(b.ui,"−")
  assert(not b.pending.is_empty())
  press(b.ui,"Cancel")
  b.dismiss(g)
  assert(b.ranks[3]==5 and not b.detail)
  await process_frame
 print("PASS 44 cards, preview, inspect without spending, specialization, help and cancel")
 quit()
