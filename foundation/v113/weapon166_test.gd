extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 g.chosen=3
 assert(g.fan.book.blades()==3)
 for index:int in [-1,0]:
  g.spare_index=index
  for grade:int in range(1,16):
   for style:int in [0,2]:
    g.describe([3,100,g.CAPS[grade],0,0,0,style,grade,99])
    assert(g.lines139[2].text==("Base Blades 3    ·    Base Crit 7%" if style==0 else "Base Crit 10%"))
    assert(g.lines139[1].text.contains("Armor pen")== (grade>=8))
    assert(g.lines139[19].visible==(style==0))
 print("PASS weapon base stats, 60 equipped and preview cases")
 quit()
