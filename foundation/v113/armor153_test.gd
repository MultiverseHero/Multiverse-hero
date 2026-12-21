extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 assert(is_equal_approx(g.resonance_value(2,70),1.55) and is_equal_approx(g.resonance_value(2,80),1.7))
 assert(is_equal_approx(g.resonance_value(24,70),18.6))
 assert(is_equal_approx(g.resonance_value(0.4,70),0.31))
 for id:int in 14:
  var slot:=g.ARMOR_SLOT.find(id%7)
  var item:Array=[slot,70,1,0,0,0,int(id<7),1,id+1]
  assert(g.family_id(item)==id)
  g.chosen=slot
  for grade:int in range(1,16):
   item[7]=grade
   item[2]=g.CAPS[grade]
   for rp:int in [0,35,70,100]:
    item[1]=rp
    var expected:=g.fixed_values(item)
    for row:int in range(1,grade):
     var stat:int=g.MAP_STAT[g.ROWS[id][row-1]]
     var maximum:=g.suffix_max(id,row)
     var value:=maximum*0.25+maximum*0.75*rp/100.0
     expected[stat]+=floorf(value*100+0.500001)/100
    assert(g.modifiers(item)==expected)
   g.describe(item)
   for line:Label in g.lines139:
    if line.visible:
     assert(line.get_theme_font("font").get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,line.get_theme_font_size("font_size")).x<=(355 if line.get_index()<14 and line.get_parent()!=g.sheet139 else 524),line.text)
   assert(g.lines139[17].get_meta("inactive")== (grade<15))
 var helm:Array=[1,100,200,0,0,0,1,15,90]
 g.install(helm,1)
 g.worn[1]=true
 g.apply_gear()
 var first:=g.fan.book.mult
 assert(first>1.0 and g.fan.book.raw==0.0)
 g.apply_gear()
 assert(first==g.fan.book.mult)
 g.worn[1]=false
 g.apply_gear()
 assert(g.fan.book.mult==1.0)
 print("PASS 840 armor cases, labels, Mastery equip/reapply/remove")
 quit()
