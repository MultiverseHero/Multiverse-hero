extends RefCounted
const CAPS: Array[int] = [5, 5, 5, 5, 3, 5, 1, 3, 1, 5, 5, 4, 2, 3, 5, 2, 4, 1, 1, 1, 1, 1]
const NEED: Array[int] = [-1, -1, -1, -1, 3, -1, -1, -1, 7, -1, -1, -1, 9, 10, -1, 14, -1, 15, 4, 5, 6, 20]
const CLOSE=["Steel Arc","Quick Wrist","Folded Guard","Glacial Cascade","Wider Cascade","Frost Pressure","Extra Blade I","Braced Pivot","Frost Guard","Force","Keen Eye","Light Step","Full Bloom","Precision","Endurance","Moving Guard","Renewal","Second Breath","Ice Nova","Frost Fang","Extra Blade II","Extra Blade III"]
const FAR=["Honed Edge","Gale","Evasion","Lightning Storm","Storm Reach","Conductivity","Extra Blade I","Storm Shelter","Static Guard","Force","Keen Eye","Light Step","Full Bloom","Precision","Endurance","Moving Guard","Renewal","Second Breath","Blade Relay","Skyfall","Extra Blade II","Extra Blade III"]
const PATH=["Drift","Anchor","Conductor","Forked Sky","Static Reserve","Winter Front","Thunder Collapse","Lightning Rod","Afterglow","Rolling Thunder","Intercept","Pursuit","Long Chain","Rebound","Cold Edge","Open Seam","Final Cut","Crossfire","Recall","Resonance","Lock On","Fault Line","Crater","Piercing Core","Flashpoint","Embers","Double Impact","Scatter","Seismic Echo","Pressure Seal","Sharp Ice","Wide Wake","Deep Chill","Fracture","Ice Fragments","Ice Echo","Convergence","Through Ice","Static Frost","Hard Ice","Wide Ring","Cold Core","Heavy Snow","Storm Ring","Solitude","Outer Ring","Crack","Long Winter","Flash","Second Pulse","Pack","Focus","Keen Fang","Live Wire","Shatter","Second Bite","Duel","Splinter","Charged Bite","Cold Snap"]
const INFO=["Follow nearby foes up to half a radius.","+12% per repeat hit in this storm.","Strike the strongest initial foe at the end.","Arc to two nearby foes outside the storm.","First pulse guarantees Shock.","Last pulse can freeze shocked foes (70%).","Finish with a wide blast.","+45% when a pulse hits one enemy.","Another skill discharges a spark within 3s.","Store 25% for a stronger delayed pulse.","Start near you with +40% damage.","Mark the strongest foe for +50% next basic.","Jump to six targets at longer range.","Bounce back if the chain ends early.","Slow foes or freeze shocked foes (75%).","Bleed over three ticks. Refresh on hit.","One target takes an extra strike.","Cut enemies between jumps once.","Hit foes on the return path.","Echo after 0.6s. Another hit boosts it.","Follow the marked foe until impact.","Strike the ground before a fixed impact.","Expand the impact radius from 48 to 78.","+75% on the marked foe near the center.","Front-load Burn or boost direct damage.","Extend Burn or leave a delayed ember.","Hit a lone target again after 0.3s.","Send shards to three nearby targets.","Repeat a ground shockwave after 0.8s.","Next hit detonates a seal. Half after 2s.","+18% ray damage.","+10 ray width.","Freeze struck targets for at least 1s.","+35% vs frozen foes.","Hits splash nearby after 0.25s.","Repeat a hit after 0.3s per foe.","+45% against a lone target.","+45 reach and +50% on pass-through hits.","Shock struck foes for 1.4s.","+18% direct ray damage.","Radius grows to 138.","+55% within 45 of center.","+20% Nova damage.","Shock before impact for 1.5s.","+50% if only one foe is hit.","+45% beyond 45 from center.","+30% vs frozen foes.","Freeze for at least 2s.","+25% immediate damage.","Repeat 35% after 0.45s.","Bite up to 5. Four or more cost 20% per bite.","One bite with +30% power.","+18% bite damage.","Always trigger Shock after biting.","+40% vs frozen or brittle foes.","Repeat 30% after 0.4s.","+60% vs one foe in range.","Each bite splashes 26% after 0.2s.","+35% vs shocked foes.","Freeze for at least 1.8s."]
const GRID:=[20,21,15,0,4,12,1,2,6,13,10,18,17,14,3,7,19,11,8,16,5,9]
const BLADE_NODES:=[6,20,21]
const BASE_BLADES:=3
const GATES:=[10,20,40]
var gear_blades:=0
var preview:=false
var preview_melee:=false
var returned:=0
func extras(plan:Array) -> int:
 return int(plan[6])+int(plan[20])+int(plan[21])
func gate(i:int) -> int:
 var j:=BLADE_NODES.find(i)
 return 0 if j<0 else GATES[j]
# Only points invested before buying a node qualify, including earlier blades.
func trim_blades(plan:Array) -> void:
 var prior:=spent(plan)-extras(plan)
 for id:int in BLADE_NODES:
  if prior<gate(id) or (NEED[id]>=0 and plan[NEED[id]]==0):
   plan[id]=0
  prior+=int(plan[id])



const PRESETS=[[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 0, 1, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 4, 0, 0, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 1, 0, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 0, 0, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 1, 2, 3, 5, 0, 0, 0, 1, 1]]
var ranks:Array[int]=[]
var paths:Array[int]=[-1,-1,-1]
var raw:=0.0
var mult:=1.0
var level:=1
func _init() -> void:
 ranks.resize(CAPS.size())
 ranks.fill(0)
func configure(lv:int,effect:float) -> void:
 level=lv
 raw=maxf(0,effect)
 var excess:=maxf(0,raw-1)
 mult=1.0+minf(1,raw)+excess/(1+excess)
func spent(plan:Array) -> int:
 var total:=0
 for n:int in plan:
  total+=n
 return total
func left() -> int:
 return mini(level,60)-spent(ranks)
func valid(plan:Array) -> bool:
 if plan.size()!=CAPS.size():
  return false
 for i:int in CAPS.size():
  if not (plan[i] is int) or plan[i]<0 or plan[i]>CAPS[i]:
   return false
  if plan[i]>0 and NEED[i]>=0 and plan[NEED[i]]<CAPS[NEED[i]]:
   return false
 var checked:=plan.duplicate()
 trim_blades(checked)
 return checked==plan and spent(plan)<=mini(level,60)
func reduce(i:int) -> Array[int]:
 var p:=ranks.duplicate()
 p[i]=maxi(0,p[i]-1)
 for loop:int in 3:
  for j:int in CAPS.size():
   if NEED[j]>=0 and p[NEED[j]]<CAPS[NEED[j]]:
    p[j]=0
 trim_blades(p)
 return p
func load_data(cfg:ConfigFile,lv:int,known:bool) -> void:
 configure(lv,float(cfg.get_value("fan","effect",0.0)))
 var planned:Array=[]
 for i:int in CAPS.size():
  planned.append(int(cfg.get_value("fan","node"+str(i),int(i==3 and known))))
 # Migrate the legacy five-rank node once without consuming additional SP.
 var old:=0
 if not cfg.has_section_key("fan","node20"):
  old=clampi(int(planned[6]),0,5)
  for j:int in 3:planned[BLADE_NODES[j]]=int(j<old)
 var before:=spent(planned)+maxi(0,old-3)
 trim_blades(planned)
 if valid(planned):
  ranks.assign(planned)
  returned=before-spent(ranks)

 elif known:
  ranks[3]=1
 for k:int in 3:
  paths[k]=clampi(int(cfg.get_value("fan","path"+str(k),-1)),-1,1023)
func save_data(cfg:ConfigFile) -> void:
 cfg.set_value("fan","effect",raw)
 for i:int in CAPS.size():
  cfg.set_value("fan","node"+str(i),ranks[i])
 for k:int in 3:
  cfg.set_value("fan","path"+str(k),paths[k])
func bonus(i:int) -> float:
 return ranks[i]*mult
func signature() -> float:
 return 1+maxi(0,ranks[3]-1)*0.10*mult
func blades() -> int:
 return BASE_BLADES+gear_blades+extras(ranks)
func path(k:int,row:int) -> int:
 var bits:=paths[k]
 if bits<0 or (bits>31 and (bits&(32<<row))==0):return -1
 return (bits>>row)&1
func value(i:int,n:int,m:bool) -> String:
 var a:=n*mult
 match i:
  0:return "+%.2f%% basic damage"%(a*8)
  1:return "+%.2f%% attack speed"%(a*6)
  2:return "+%.2f%% HP, %.1f armor"%[a*100/30,a*40] if m else "+%s%% dodge"%str(snappedf(a,0.01))
  3:return "Inactive" if n==0 else ("4 sweeps" if m else "Blade hits")+" · +%.1f%% power"%((n-1)*10*mult)
  4:return "+%d width"%(2*n) if m else "+%d radius"%(4*n)
  6,20,21:return ("+1 blade" if n>0 else "+0 blades")+("  ·  +%d reach"%(5*n) if m else "")
  5:return "+%d%% freeze time"%(10*n) if m else "+%.2f%% Shock"%(3*a)
  7:return "%.1f%% reduction for 2s"%(4*a)
  8:return "First hit counters" if n else "No counter"
  9:return "+%.2f%% damage"%a
  10:return "+%.2f%% critical chance"%(2*a)
  11:return "+%.2f%% movement"%(600*a/145)
  12:return "+%.2f%% damage"%(12.5*a)
  13:return "+%.2f crit multiplier"%(0.1*a)
  14:return "+%.2f%% health"%(5*a)
  15:return "+%.2f%% dodge"%(4.5*a)
  16:return "+%.2f%% HP/s"%(a/3)
  17:return "%.1f HP on dodge · 5s"%(20*a)
  18:return ("Nova every 5 sweeps" if m else "Relay every %d hits"%(10+blades()-6)) if n else "Inactive"
  19:return ("Fang every 7 sweeps" if m else "Skyfall every %d hits"%(21+blades()-6)) if n else "Inactive"
 return ""

var ui:=Panel.new()
var picked:=3
var branch:=-1
var pending:Array[int]=[]
var pending_paths:Array[int]=[]
var hint:=""

func button(g:Node,x:int,y:int,w:int,h:int,caption:String,cb:Callable,state:int=0,size:int=18) -> Button:
 var b:=Button.new()
 ui.add_child(b)
 g.configure_button(b,Vector2(x,y),Vector2(w,h),caption)
 g.finish_button(b,["#292337","#14393d","#493128","#201b2c"][state],["#81728a","#58d8cb","#ecc374","#484155"][state])
 b.add_theme_font_size_override("font_size",size)
 b.add_theme_color_override("font_color",Color(["#ffedcb","#92fff0","#ffe4a8","#b1a6b8"][state]))
 b.pressed.connect(cb)
 return b
func label(y:int,caption:String,tint:String="#f7dfb3",size:int=20) -> void:
 var t:=Label.new()
 ui.add_child(t)
 t.position=Vector2(8,y)
 t.size=Vector2(640,26)
 t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 t.add_theme_font_size_override("font_size",size)
 t.add_theme_color_override("font_color",Color(tint))
 t.text=caption.replace(".00%","%").replace(".0%","%")
 t.mouse_filter=Control.MOUSE_FILTER_IGNORE
func show_book(g:Node) -> void:
 if ui.z_index!=13:
  ui.position=Vector2(32,81)
  ui.size=Vector2(656,1070)
  ui.add_theme_stylebox_override("panel",g.style_box("#171226fc","#c19b65"))
  ui.z_index=13
 preview=g.opening
 preview_melee=g.fan.melee
 ui.show()
 g.bag.hide()
 hint="%d SP returned · Blade tree updated"%returned if returned>0 and not preview else ""
 returned=0
 branch=-1
 pending.clear()
 paint(g)
 g.update_nav()
func choose(g:Node,i:int) -> void:
 picked=i
 hint=""
 paint(g)
func edit(g:Node,delta:int) -> void:
 if preview:return
 if g.in_combat():
  hint="Leave combat to change your build."
  paint(g)
  return
 var p:=ranks.duplicate()
 if delta>0:
  p[picked]+=1
 else:
  p=reduce(picked)
 if valid(p):
  if spent(ranks)-spent(p)>1:
   pending=p
   pending_paths=paths.duplicate()
  else:
   commit(g,p,paths)
 paint(g)
func commit(g:Node,plan:Array[int],options:Array[int]) -> void:
 if preview or not valid(plan) or g.in_combat():
  hint="Leave combat to change your build."
  return
 ranks=plan.duplicate()
 paths=options.duplicate()
 for i:int in 3:
  if ranks[[3,18,19][i]]==0:
   paths[i]=-1
 g.fan.cascade_known=ranks[3]>0
 g.fan.contacts=0
 g.fan.storm_meter=0
 g.fan.shelter_meter=0
 g.apply_gear()
 g.save_progress()
 hint=""
func swap(g:Node,m:bool) -> void:
 if preview:
  preview_melee=m
  paint(g)
  return
 if g.in_combat():
  hint="Leave combat to change style."
 else:
  g.fan.change_stance(m)
  g.apply_gear()
  g.save_progress()
  hint=""
 paint(g)
func confirm(g:Node,yes:bool) -> void:
 if yes:
  commit(g,pending,pending_paths)
 pending.clear()
 paint(g)
func preset(g:Node,id:int) -> void:
 if g.in_combat():
  hint="Leave combat to change your build."
  paint(g)
  return
 var plan:=ranks.duplicate()
 plan.fill(0)
 var choices:Array[int]=[-1,-1,-1]
 if id>=0:
  var m:bool=g.fan.melee
  var index:int=[2 if m else 1,0,4 if m else 3][id]
  var target:Array=PRESETS[index]
  var points:=mini(level,60)
  for i:int in [3,0,1,4,18,5,19,7,8,9,12,10,13,14,15,17,16,2,11]:

   for extra:int in BLADE_NODES:
    if points>0 and plan[extra]==0 and spent(plan)>=gate(extra):
     plan[extra]=1
     points-=1
   if NEED[i]<0 or plan[NEED[i]]>=CAPS[NEED[i]]:
    plan[i]=mini(points,int(target[i]))
    points-=plan[i]
  choices.assign(([[8,22,8],[4,19,1],[8,19,1]] if m else [[5,24,13],[9,3,3],[5,3,13]])[id])

 pending=plan
 pending_paths=choices
 paint(g)
func select_branch(g:Node,k:int) -> void:
 branch=k
 hint=""
 paint(g)
func specialize(g:Node,row:int,side:int) -> void:
 if preview or branch<0 or ranks[[3,18,19][branch]]==0:return
 if g.in_combat():
  hint="Leave combat to specialize."
 else:
  var options:=paths.duplicate()
  var bits:=0
  for j:int in 5:
   var choice:=path(branch,j)
   if j==row:choice=-1 if choice==side else side
   if choice>=0:bits|=(32|choice)<<j
  options[branch]=bits if bits else -1
  commit(g,ranks,options)
  hint=""
 paint(g)
func center(i:int) -> Vector2:
 var pos:int=GRID[i]
 return Vector2(94+156*(pos%4),196+101*floori(pos/4.0))
func connector(layer:Control) -> void:
 for i:int in CAPS.size():
  var parent:int=NEED[i]
  if parent<0:continue
  var ink:=Color("#e7be77" if ranks[parent]==CAPS[parent] else "#665371")
  layer.draw_line(center(parent),center(i),ink,5,true)
func glyph(b:Button,i:int,m:bool,locked:bool) -> void:
 var ink:=Color("#81dfbb" if i>=14 and i<=17 else "#ffd388") if i>=9 and i<=17 else Color("#85dbff" if m else "#ceabff")
 if locked:ink=Color("#a498b4")
 var c:=Vector2(67,25)
 b.draw_circle(c,22,Color(ink,0.10))
 b.draw_set_transform(c,0,Vector2.ONE*1.18)
 var p:=Vector2.ZERO
 if i==3 and not m:
  b.draw_colored_polygon(PackedVector2Array([Vector2(3,-17),Vector2(-11,2),Vector2(-2,2),Vector2(-6,17),Vector2(12,-5),Vector2(3,-5)]),ink)
 elif i in [0,3,4,5,6,20,21,18,19]:
  var rays:=3+BLADE_NODES.find(i) if i in BLADE_NODES else (8 if i in [5,18] else 3)
  for j:int in rays:
   var angle:=TAU*j/rays if i in [5,18] else lerpf(-2.55,-0.59,float(j)/(rays-1))
   var axis:=Vector2.from_angle(angle)
   var root:=p if i in [5,18] else Vector2(0,11)
   if i==19:
    root=-root
    axis=-axis
   var tip:=root+axis*(16 if i in [5,18] else 26)
   var side:=axis.orthogonal()*3.2
   b.draw_colored_polygon(PackedVector2Array([root,root.lerp(tip,0.65)+side,tip,root.lerp(tip,0.65)-side]),ink)
   b.draw_line(root,tip,ink.lightened(0.5),1,true)
 else:
  draw_stat_icon(b,p,i,ink)
 b.draw_set_transform(Vector2.ZERO)
 var font:=ThemeDB.fallback_font
 b.draw_string(font,Vector2(0,63),(CLOSE if m else FAR)[i],HORIZONTAL_ALIGNMENT_CENTER,134,15,ink)
 b.draw_string(font,Vector2(0,83),("%d SP"%gate(i) if i in BLADE_NODES and locked else "%d/%d"%[ranks[i],CAPS[i]]),HORIZONTAL_ALIGNMENT_CENTER,134,17,Color("#87f5cc") if ranks[i]>0 else ink)
 if locked:
  b.draw_arc(Vector2(116,16),5,PI,TAU,12,ink,2,true)
  b.draw_rect(Rect2(109,16,14,10),ink)
func draw_stat_icon(b: Button, p: Vector2, i: int, ink: Color) -> void:
 match i:
  1, 11, 15:
   for j in (3 if i == 1 else 2):
    var q: Vector2 = p + Vector2(j * 8 - 10, 0)
    b.draw_polyline(PackedVector2Array([q + Vector2(-3, -10), q + Vector2(6, 0), q + Vector2(-3, 10)]), ink, 3, true)
   if i == 15:
    b.draw_arc(p, 16, 0, TAU, 32, ink, 1.4, true)
  2, 7, 8, 9:
   b.draw_polyline(PackedVector2Array([p + Vector2(-12, -10), p + Vector2(0, -14), p + Vector2(12, -10), p + Vector2(10, 5), p + Vector2(0, 15), p + Vector2(-10, 5), p + Vector2(-12, -10)]), ink, 2, true)
   if i == 9:
    b.draw_line(p + Vector2(-15, 15), p + Vector2(15, -15), ink, 3, true)
   elif i == 8:
    b.draw_line(p + Vector2(-6, 0), p + Vector2(6, 0), ink, 3, true)
   else:
    b.draw_line(p + Vector2(0, -9), p + Vector2(0, 8), ink, 3, true)
  10, 13:
   b.draw_arc(p, 12, 0, TAU, 32, ink, 2, true)
   b.draw_circle(p, 4, ink)
   for j in 4:
    var axis: Vector2 = Vector2.from_angle(j * PI / 2)
    b.draw_line(p + axis * 7, p + axis * 17, ink, 2, true)
   if i == 13:
    b.draw_arc(p, 8, 0, TAU, 32, ink, 1, true)
  14, 16, 17:
   if i != 16:
    b.draw_circle(p + Vector2(-6, -5), 8, ink)
    b.draw_circle(p + Vector2(6, -5), 8, ink)
    b.draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -2), p + Vector2(13, -2), p + Vector2(0, 14)]), ink)
   if i != 14:
    var mark_color: Color = ink if i == 16 else Color("#102333")
    var length_px: float = 12.0 if i == 16 else 6.0
    b.draw_line(p - Vector2.RIGHT * length_px, p + Vector2.RIGHT * length_px, mark_color, 4, true)
    b.draw_line(p - Vector2.UP * length_px, p + Vector2.UP * length_px, mark_color, 4, true)
  6:
   for radius: float in [8.0, 15.0]:
    b.draw_arc(p + Vector2(0, 6), radius, PI, TAU, 20, ink, 3, true)
  _:
   for d: float in [-1.0, 1.0]:
    b.draw_line(p + Vector2(-10 * d, 12), p + Vector2(10 * d, -12), ink, 3, true)
    b.draw_line(p + Vector2(-11 * d, 3), p + Vector2(-2 * d, 11), ink, 2, true)

var combat_locked:=false
var combat_tip:Label
var tip_left:=0.0
func update_controls(g:Node,dt:float) -> void:
 if preview or not ui.visible:return
 if combat_locked!=g.in_combat():
  hint=""
  paint(g)
 if tip_left>0:
  tip_left-=dt
  if tip_left<=0 and is_instance_valid(combat_tip):combat_tip.hide()
func lock_input(event:InputEvent,b:Button) -> void:
 if not combat_locked:return
 if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT):
  if not is_instance_valid(combat_tip) or combat_tip.get_parent()!=ui:
   combat_tip=Label.new()
   combat_tip.mouse_filter=Control.MOUSE_FILTER_IGNORE
   combat_tip.z_index=3
   combat_tip.size=Vector2(292,43)
   combat_tip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   combat_tip.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
   combat_tip.add_theme_font_size_override("font_size",19)
   combat_tip.add_theme_color_override("font_color",Color("#ffdb9d"))
   var bg:=StyleBoxFlat.new()
   bg.bg_color=Color("#130d20fc")
   bg.border_color=Color("#d49659")
   bg.set_border_width_all(2)
   bg.set_corner_radius_all(9)
   combat_tip.add_theme_stylebox_override("normal",bg)
   combat_tip.text="Unavailable during combat"
   ui.add_child(combat_tip)
  combat_tip.position=Vector2(clampf(b.position.x+b.size.x/2-146,8,356),b.position.y-49)
  combat_tip.show()
  tip_left=1.5
func action(g:Node,x:int,y:int,w:int,h:int,caption:String,cb:Callable,state:int=0,size:int=18) -> Button:
 var b:=button(g,x,y,w,h,caption,cb,state,size)
 if combat_locked:
  b.disabled=true
  b.modulate=Color(0.78,0.75,0.85,0.85)
  var shield:=Control.new()
  shield.name="CombatLock"
  b.add_child(shield)
  shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  shield.mouse_filter=Control.MOUSE_FILTER_STOP
  shield.gui_input.connect(lock_input.bind(b))
 return b
func paint(g:Node) -> void:
 combat_locked=not preview and g.in_combat()
 combat_tip=null
 tip_left=0.0
 for c:Node in ui.get_children():
  ui.remove_child(c)
  c.queue_free()
 var m:bool=preview_melee if preview else g.fan.melee
 var names:Array=CLOSE if m else FAR
 label(19,"FAN MASTERY   ·   PREVIEW" if preview else "FAN MASTERY    ·    Lv.%d    ·    %d SP"%( [level,left()] ),"#ffe1a9",24)
 button(g,577,10,64,57,"×",g.close_tree,0,26)
 action(g,18,77,302,65,"Melee"+("   •" if m else ""),swap.bind(g,true),int(m))
 action(g,336,77,302,65,"Ranged"+("   •" if not m else ""),swap.bind(g,false),int(not m))
 if not pending.is_empty():
  var changed:=PackedStringArray()
  for i:int in CAPS.size():
   if ranks[i]>pending[i]:
    changed.append(names[i])
  label(218,"Replace this allocation?","#ffc184",26)
  label(273,"Points spent   %d → %d"%[spent(ranks),spent(pending)])
  label(322,"Dependent ranks and their specializations may reset.")
  for n:int in ceili(changed.size()/2.0):
   label(370+n*38,"   ·   ".join(changed.slice(2*n,2*n+2)),"#efa88d")
  button(g,18,817,300,83,"Cancel",confirm.bind(g,false))
  action(g,336,817,300,83,"Confirm",confirm.bind(g,true),2)
  return
 if branch>=0:
  label(170,names[picked]+"   ·   Specialization")
  label(211,"Preview only" if preview or ranks[picked]==0 else "Pick one per row. Tap it again to remove.", "#beb7ce",17)
  for n:int in 10:
   var row:=floori(n/2.0)
   var side:=n%2
   var index:=(30 if m else 0)+branch*10+n
   var option:=action(g,18+318*side,246+row*123,302,113,"",specialize.bind(g,row,side),int(path(branch,row)==side))
   option.disabled=combat_locked or preview or ranks[picked]==0
   var copy:=Label.new()
   option.add_child(copy)
   copy.position=Vector2(9,3)
   copy.size=Vector2(284,107)
   copy.mouse_filter=Control.MOUSE_FILTER_IGNORE
   copy.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   copy.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
   copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
   copy.text=PATH[index]+"\n"+INFO[index]
   copy.add_theme_font_size_override("font_size",17)
   copy.add_theme_color_override("font_color",Color("#8fffe5" if path(branch,row)==side else "#eddfca"))
  label(875,hint,"#8ce0d3",17)
  button(g,70,951,516,77,"Back to tree",select_branch.bind(g,-1))
  return
 var layer:=Control.new()
 ui.add_child(layer)
 layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layer.size=ui.size
 layer.draw.connect(connector.bind(layer))
 for i:int in CAPS.size():
  var pos:=center(i)-Vector2(67,43)
  var locked:bool=(NEED[i]>=0 and ranks[NEED[i]]<CAPS[NEED[i]]) or (spent(ranks)<gate(i))
  var cell:=button(g,int(pos.x),int(pos.y),134,87,"",choose.bind(g,i),2 if picked==i else (3 if locked else int(ranks[i]>0)))
  cell.draw.connect(glyph.bind(cell,i,m,locked))
 var card:=Panel.new()
 ui.add_child(card)
 card.position=Vector2(17,758)
 card.size=Vector2(622,206)
 card.mouse_filter=Control.MOUSE_FILTER_IGNORE
 card.add_theme_stylebox_override("panel",g.style_box("#231c32","#846b55"))
 var rank:=ranks[picked]
 var parent:=NEED[picked]
 var level_lock:=rank==0 and spent(ranks)<gate(picked)
 var blocked:bool=parent>=0 and ranks[parent]<CAPS[parent]
 for j:int in 2:
  var style:=j==0
  var same:bool=CLOSE[picked]==FAR[picked]
  if same and j==1:
   continue
  var start:="Shared" if same else ("Melee" if style else "Ranged")
  label(772+32*j,"%s   ·   %s   ·   %s"%[start,(CLOSE if style else FAR)[picked],value(picked,rank,style)],"#77f1da" if same or style==m else "#bbaebe",18)
 label(840,"Next   ·   "+value(picked,rank+1,m) if rank<CAPS[picked] else "Maximum rank","#ffde99",18)
 var msg:="Requires %s %d/%d"%[names[parent],CAPS[parent],CAPS[parent]] if blocked else ("No SP remaining" if left()==0 else "Mastery Effect  +%.1f%%"%((mult-1)*100))
 if level_lock:msg="%d / %d SP invested"%[spent(ranks),gate(picked)]+("  ·  Requires "+str(names[parent]) if blocked else "")
 label(877,hint if hint!="" else msg,"#d4c5d2",18)
 label(918,"%d base   +   %d Rare   +   %d Mastery    ·    %d blades"%[BASE_BLADES,gear_blades,extras(ranks),blades()],"#9adbef",18)
 var k:=[3,18,19].find(picked)
 if preview:
  button(g,18,977,300,72,"Back to Fan",g.close_tree)
 else:
  action(g,18,977,95,72,"−",edit.bind(g,-1),0,26).disabled=combat_locked or rank==0
  action(g,122,977,95,72,"+",edit.bind(g,1),1,26).disabled=combat_locked or rank>=CAPS[picked] or blocked or level_lock or left()==0
  action(g,230,977,193,72,"Refund All",preset.bind(g,-1)).disabled=combat_locked or spent(ranks)==0
 if k>=0:
  button(g,435,977,202,72,"Specialization",select_branch.bind(g,k),2)
