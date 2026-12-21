extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 g.toggle_bag()
 g.collect_item(1,63,1,4)
 g.open_item(0)
 assert(g.chosen==1)
 var key:=g.stamp(g.viewed())
 g.lock_btn.pressed.emit()
 var count:=g.spares.size()
 var shards:=g.shards
 g.dismantle()
 assert(g.spares.size()==count and g.shards==shards and g.salvage_btn.disabled)
 g.use_copy()
 assert(g.protected_slot(1))
 g.select_slot(1)
 g.use_copy()
 g.dismantle()
 assert(g.worn[1] and g.serials[1]==key)
 g.select_slot(-1)
 g.collect_item(1,70,0,8)
 g.open_item(0)
 assert(g.equip_btn.disabled and not g.locked_item(g.viewed()))
 g.use_copy()
 assert(g.serials[1]==key)
 g.toggle_lock()
 g.cycle_order()
 g.save_progress()
 var other:=World.new()
 root.add_child(other)
 assert(other.protected_slot(1) and other.locked_item(other.spares[0]))
 other.queue_free()
 g.toggle_lock()
 g.select_slot(1)
 g.toggle_lock()
 assert(not g.protected_slot(1))
 g.use_copy()
 assert(not g.worn[1])
 g.collect_item(0,60,0,15)
 g.open_item(0)
 assert(g.suffix_ranges.size()==14)
 assert(g.rank_numeral(11)=="" and g.rank_numeral(12)=="I" and g.rank_numeral(13)=="II" and g.rank_numeral(14)=="III")
 await process_frame
 await process_frame
 for button:Button in [g.lock_btn,g.salvage_btn,g.inventory_close]:
  assert(button.is_visible_in_tree())
  assert(not button.get_rect().intersects(g.detail.get_rect()),button.text)
 assert(g.suffix_scroll.get_v_scroll_bar().max_value>480)
 assert(g.lock_btn.text.is_empty() and g.salvage_btn.text.is_empty())
 assert(g.bag_info.text.contains("Shards"))
 assert(not g.salvage_btn.get_rect().intersects(g.bag_info.get_rect()))
 assert(g.inventory_close.position.y<90)
 g.inventory_close.pressed.emit()
 assert(g.bag.visible and g.chosen==-1 and not g.sheet139.visible)
 g.inventory_close.pressed.emit()
 assert(not g.bag.visible)
 g.toggle_bag()
 g.open_item(0)
 for idx:int in [0,3,9,10,11]:
  for style:int in ([0,2] if idx==3 else [0]):
   for grade:int in range(1,16):
    var a:Array=[idx,70,g.CAPS[grade],0,0,0,style,grade,998]
    g.chosen=idx
    g.describe(a)
    var expected:=g.fixed_values(a)
    for row:int in range(1,15):
     var stat:=g.line_stat(a,row)
     var cap:=g.ceiling_for(stat,row)
     assert(cap>0 and g.lines139[3+row].get_meta("inactive")== (row>=grade))
     var limits:=g.suffix_ranges[row-1]
     assert(limits.text=="(%s – %s)"%[g.amount_text(stat,cap*0.25),g.amount_text(stat,cap)])
     assert(limits.get_theme_font("font").get_string_size(limits.text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=limits.size.x)
     assert(limits.horizontal_alignment==HORIZONTAL_ALIGNMENT_RIGHT)
     assert(limits.position.x>=360 and limits.position.x+limits.size.x<=g.lines139[row+3].size.x)
     if row<grade:expected[stat]+=g.resonance_value(cap,70)
    assert(g.modifiers(a)==expected)
    for label:Label in g.lines139:
     if not label.visible:continue
     for line:String in label.text.split("\n"):
      assert(label.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x<=(355 if label.get_index()<14 and label.get_parent()!=g.sheet139 else 524),line)
 var helm:Array=[1,23,1,0,0,0,1,2,888]
 g.chosen=1
 g.describe(helm)
 assert(g.lines139[4].text.contains("1.69%") and not g.lines139[4].get_meta("inactive"))
 assert(g.lines139[5].get_meta("inactive") and not g.lines139[5].text.contains("Locked"))
 assert(is_equal_approx(g.modifiers(helm)[10]-g.fixed_values(helm)[10],1.69))
 assert(g.modifiers(helm)[9]==g.fixed_values(helm)[9])
 helm[7]=3
 g.describe(helm)
 assert(not g.lines139[5].get_meta("inactive"))
 assert(is_equal_approx(g.modifiers(helm)[9]-g.fixed_values(helm)[9],9.30))
 helm[1]=0
 helm[7]=2
 g.describe(helm)
 assert(g.suffix_ranges[0].text=="(1% – 4%)")
 assert(is_equal_approx(g.modifiers(helm)[10]-g.fixed_values(helm)[10],1.0))
 assert(g.modifiers(helm)[9]==g.fixed_values(helm)[9])
 helm[1]=100
 helm[2]=110
 helm[7]=11
 g.describe(helm)
 assert(g.lines139[3].text=="Resonance  100%")
 assert(g.lines139[3].get_meta("resonance")==100)
 assert(not g.lines139[13].get_meta("inactive"))
 for j:int in range(14,18):
  assert(g.lines139[j].get_meta("inactive"))
  assert(g.lines139[j].get_theme_color("font_color")==Color("#938c9c"))
  assert(g.lines139[j].get_meta("grade")==j-2)
 for grade:int in range(1,16):
  for as_text:bool in [false,true]:
   assert(g.grade_tint(grade,true,as_text).get_luminance()<g.grade_tint(grade,false,as_text).get_luminance())
 assert(g.grade_tint(4,true)!=g.grade_tint(6,true))
 for stat:int in g.CEILINGS:
  var last:=0.0
  for row:int in range(1,15):
   var full:=g.ceiling_for(stat,row)
   assert(full==roundf(full))
   for rp:int in 101:
    assert(is_equal_approx(g.resonance_value(full,rp),floorf(full*(0.25+0.75*rp/100.0)*100.0+0.500001)/100.0))
   if not g.minor_row(row):
    var value:=g.ceiling_for(stat,row)
    assert(value>=last)
    last=value
 assert(g.ceiling_for(5,14)==100.0 and g.resonance_value(100,70)==77.5)
 print("PASS lock, swap, dismantle, reload, ranges, 90 non-armor combinations, growth")
 quit()
