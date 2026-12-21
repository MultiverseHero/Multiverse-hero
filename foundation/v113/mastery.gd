extends RefCounted
const CAPS: Array[int] = [5, 5, 5, 5, 3, 5, 1, 3, 1, 5, 5, 4, 2, 3, 5, 2, 4, 1, 1, 1, 1, 1]
const NEED: Array[int] = [-1, -1, -1, -1, 3, -1, -1, -1, 7, -1, -1, -1, 9, 10, -1, 14, -1, 15, 4, 5, 6, 20]
const CLOSE=["Steel Arc","Quick Wrist","Folded Guard","Glacial Cascade","Wider Cascade","Frost Pressure","Extra Blade I","Braced Pivot","Frost Guard","Force","Keen Eye","Light Step","Full Bloom","Precision","Endurance","Moving Guard","Renewal","Second Breath","Ice Nova","Frost Fang","Extra Blade II","Extra Blade III"]
const FAR=["Honed Edge","Gale","Evasion","Lightning Storm","Storm Reach","Conductivity","Extra Blade I","Storm Shelter","Static Guard","Force","Keen Eye","Light Step","Full Bloom","Precision","Endurance","Moving Guard","Renewal","Second Breath","Blade Relay","Skyfall","Extra Blade II","Extra Blade III"]
const PATH=["Drift","Anchor","Conductor","Forked Sky","Static Reserve","Winter Front","Thunder Collapse","Lightning Rod","Afterglow","Rolling Thunder","Intercept","Pursuit","Long Chain","Rebound","Cold Edge","Open Seam","Final Cut","Crossfire","Recall","Resonance","Lock On","Fault Line","Crater","Piercing Core","Flashpoint","Embers","Double Impact","Scatter","Seismic Echo","Pressure Seal","Sharp Ice","Wide Wake","Deep Chill","Fracture","Ice Fragments","Ice Echo","Convergence","Through Ice","Static Frost","Hard Ice","Wide Ring","Cold Core","Heavy Snow","Storm Ring","Solitude","Outer Ring","Crack","Long Winter","Flash","Second Pulse","Pack","Focus","Keen Fang","Live Wire","Shatter","Second Bite","Duel","Splinter","Charged Bite","Cold Snap"]
const INFO=["Follow nearby foes up to half a radius.","+12% per repeat hit in this storm.","Strike the strongest initial foe at the end.","Arc to two nearby foes outside the storm.","First pulse guarantees Shock.","Last pulse can freeze shocked foes (70%).","Finish with a wide blast.","+45% when a pulse hits one enemy.","Another skill discharges a spark within 3s.","Store 25% for a stronger delayed pulse.","Start near you with +40% damage.","Mark the strongest foe for +50% next basic.","Jump to six targets at longer range.","Bounce back if the chain ends early.","Slow foes or freeze shocked foes (75%).","Bleed over three ticks. Refresh on hit.","One target takes an extra strike.","Cut enemies between jumps once.","Hit foes on the return path.","Echo after 0.6s. Another hit boosts it.","Follow the marked foe until impact.","Strike the ground before a fixed impact.","Expand the impact radius from 48 to 78.","+75% on the marked foe near the center.","Front-load Burn or boost direct damage.","Extend Burn or leave a delayed ember.","Hit a lone target again after 0.3s.","Send shards to three nearby targets.","Repeat a ground shockwave after 0.8s.","Next hit detonates a seal. Half after 2s.","+18% ray damage.","+10 ray width.","Freeze struck targets for at least 1s.","+35% vs frozen foes.","Hits splash nearby after 0.25s.","Repeat a hit after 0.3s per foe.","+45% against a lone target.","+45 reach and +50% on pass-through hits.","Shock struck foes for 1.4s.","+18% direct ray damage.","Radius grows to 138.","+55% within 45 of center.","+20% Nova damage.","Shock before impact for 1.5s.","+50% if only one foe is hit.","+45% beyond 45 from center.","+30% vs frozen foes.","Freeze for at least 2s.","+25% immediate damage.","Repeat 35% after 0.45s.","Bite up to 5. Four or more cost 20% per bite.","One bite with +30% power.","+18% bite damage.","Always trigger Shock after biting.","+40% vs frozen or brittle foes.","Repeat 30% after 0.4s.","+60% vs one foe in range.","Each bite splashes 26% after 0.2s.","+35% vs shocked foes.","Freeze for at least 1.8s."]
const ROWS:=[[0,1,3,2],[9,5,4,11],[12,19,18,6],[14,7,10,20],[15,8,13,-1],[17,-1,16,21]]
const TREE_SP: Array[int]=[0,4,8,11,16,19]
func row_of(i:int) -> int:
 for r:int in ROWS.size():
  if ROWS[r].has(i):return r
 return -1
# Replay purchases from zero. A late node cannot pay for its own unlock
# or support another inaccessible node after a refund.
func reconcile(plan:Array) -> void:
 var accepted:Array[int]=[]
 accepted.resize(CAPS.size())
 accepted.fill(0)
 var total:=0
 for pass_id:int in CAPS.size():
  var previous:=total
  for i:int in CAPS.size():
   if plan[i]<=0 or accepted[i]>0 or total<gate(i):continue
   var parent:=NEED[i]
   if parent>=0 and accepted[parent]<CAPS[parent]:continue
   accepted[i]=int(plan[i])
   total+=accepted[i]
  if total==previous:break
 plan.assign(accepted)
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
 return TREE_SP[row_of(i)] if j<0 else GATES[j]
const PRESETS=[[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 0, 1, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 4, 0, 0, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 1, 0, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 0, 0, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 1, 2, 3, 5, 0, 0, 0, 1, 1]]
var ranks:Array[int]=[]
var paths:Array[int]=[-1,-1,-1]
# The equipped allocation is always in ranks / paths, the other is parked.
var other_ranks:Array[int]=[]
var other_paths:Array[int]=[-1,-1,-1]
func exchange() -> void:
 var previous:=ranks
 var choices:=paths
 ranks=other_ranks
 paths=other_paths
 other_ranks=previous
 other_paths=choices

func switch_tree() -> void:
 pending.clear()
 pending_paths.clear()
 branch=-1
 exchange()

func budget() -> int:
 return clampi(level-1,0,60)
# Migrate a fully spent pre-V151 tree by removing a leaf rank, preserving
# linked skills and specializations whenever possible.
func fit_budget(plan:Array) -> void:
 if spent(plan)!=budget()+1:return
 for preserve:int in 2:
  for i:int in range(CAPS.size()-1,-1,-1):
   if plan[i]<=0 or (preserve==0 and i in SKILL_IDS):continue
   var trial:=plan.duplicate()
   trial[i]-=1
   if valid(trial):
    plan.assign(trial)
    return
func free_points(plan:Array[int]) -> int:
 return budget()-spent(plan)
var raw:=0.0
var mult:=1.0
var level:=1
func _init() -> void:
 other_ranks.resize(CAPS.size())
 other_ranks.fill(0)
 ranks.resize(CAPS.size())
 ranks.fill(0)
func configure(lv:int,effect:float,gear_effect:float=0.0) -> void:
 level=lv
 raw=maxf(0,effect)
 var combined:=raw+gear_effect
 var excess:=maxf(0,combined-1)
 mult=1.0+minf(1,combined)+excess/(1+excess)
func spent(plan:Array) -> int:
 var total:=0
 for n:int in plan:
  total+=n
 return total
func left() -> int:
 return budget()-spent(ranks)
func valid(plan:Array) -> bool:
 if plan.size()!=CAPS.size():
  return false
 for i:int in CAPS.size():
  if not (plan[i] is int) or plan[i]<0 or plan[i]>CAPS[i]:
   return false
  if plan[i]>0 and NEED[i]>=0 and plan[NEED[i]]<CAPS[NEED[i]]:
   return false
 var checked:=plan.duplicate()
 reconcile(checked)
 return checked==plan and spent(plan)<=budget()
func reduce(i:int) -> Array[int]:
 var p:=ranks.duplicate()
 p[i]=maxi(0,p[i]-1)
 reconcile(p)
 return p
func load_data(cfg:ConfigFile,lv:int,known:bool) -> void:
 configure(lv,float(cfg.get_value("fan","effect",0.0)))
 ranks.fill(0)
 paths.fill(-1)
 other_ranks.fill(0)
 other_paths.fill(-1)
 returned=0
 # Legacy files have only the equipped allocation. Do not auto-spend the new tree.
 if cfg.has_section_key("fan","alt_node0"):
  for i:int in CAPS.size():
   other_ranks[i]=int(cfg.get_value("fan","alt_node"+str(i),0))
  var stored:=spent(other_ranks)
  reconcile(other_ranks)
  fit_budget(other_ranks)
  returned+=stored-spent(other_ranks)
  if valid(other_ranks):
   for k:int in 3:
    other_paths[k]=clampi(int(cfg.get_value("fan","alt_path"+str(k),-1)),-1,1023)
   other_paths=normalized(other_paths,other_ranks)
  else:
   other_ranks.fill(0)
 var planned:Array=[]
 for i:int in CAPS.size():
  planned.append(int(cfg.get_value("fan","node"+str(i),int(i==3 and known))))
 # Migrate the legacy five-rank node once without consuming additional SP.
 var old:=0
 if not cfg.has_section_key("fan","node20"):
  old=clampi(int(planned[6]),0,5)
  for j:int in 3:planned[BLADE_NODES[j]]=int(j<old)
 var before:=spent(planned)+maxi(0,old-3)
 reconcile(planned)
 fit_budget(planned)
 if valid(planned):
  ranks.assign(planned)
  returned+=before-spent(ranks)

 elif known and budget()>0:
  ranks[3]=1
 for k:int in 3:
  paths[k]=clampi(int(cfg.get_value("fan","path"+str(k),-1)),-1,1023)
 paths=normalized(paths,ranks)
func save_data(cfg:ConfigFile) -> void:
 cfg.set_value("fan","effect",raw)
 for i:int in CAPS.size():
  cfg.set_value("fan","node"+str(i),ranks[i])
  cfg.set_value("fan","alt_node"+str(i),other_ranks[i])
 for k:int in 3:
  cfg.set_value("fan","path"+str(k),paths[k])
  cfg.set_value("fan","alt_path"+str(k),other_paths[k])
func bonus(i:int) -> float:
 return ranks[i]*mult
func signature() -> float:
 return 1+maxi(0,ranks[3]-1)*0.10*mult
func blades() -> int:
 return BASE_BLADES+gear_blades+extras(ranks)
const SPEC_LEVELS:=[10,30,60,100,150]
const SPEC_GRANTS:=[1,2,4,4,4]
const SKILL_IDS:=[3,18,19]
func spec_budget() -> int:
 var earned:=0
 for i:int in SPEC_LEVELS.size():
  if level>=SPEC_LEVELS[i]:earned+=SPEC_GRANTS[i]
 return mini(15,earned)
func spec_used(k:int) -> int:
 var total:=0
 for row:int in 5:
  if read_choice(paths[k],row)>=0:total+=1
 return total
func spec_left() -> int:
 return maxi(0,spec_budget()-spec_used(0)-spec_used(1)-spec_used(2))
func next_spec() -> String:
 for i:int in SPEC_LEVELS.size():
  if level<SPEC_LEVELS[i]:return "+%d at Fan Lv.%d"%[SPEC_GRANTS[i],SPEC_LEVELS[i]]
 return "All 15 earned"
func normalized(options:Array[int],plan:Array[int]) -> Array[int]:
 var result:Array[int]=[-1,-1,-1]
 var remaining:=spec_budget()
 for k:int in 3:
  var node:int=SKILL_IDS[k]
  if plan[node]<CAPS[node]:continue
  var output:=0
  for row:int in 5:
   var side:=read_choice(options[k],row)
   if side<0 or remaining==0:continue
   output|=(32|side)<<row
   remaining-=1
  if output!=0:result[k]=output
 return result
func read_choice(bits:int,row:int) -> int:
 if bits<0 or (bits>31 and (bits&(32<<row))==0):return -1
 return (bits>>row)&1
func path(k:int,row:int) -> int:
 var node:int=SKILL_IDS[k]
 if ranks[node]<CAPS[node] or spec_budget()==0:return -1
 return read_choice(paths[k],row)
func value(i:int,n:int,m:bool) -> String:
 var a:=n*mult
 match i:
  0:return "+%d attack  ·  +%.2f%% basic damage"%[roundi(a),a*4]
  1:return "+%.2f%% attack speed"%(a*6)
  2:return "+%.2f%% HP, %.1f armor"%[a*100/30,a*40] if m else "+%d HP  ·  +%s%% dodge"%[roundi(5*a),str(snappedf(a,0.01))]
  3:return "Inactive" if n==0 else ("4 sweeps" if m else "Blade hits")+" · +%.1f%% power"%((n-1)*10*mult)
  4:return "+%d width"%(2*n) if m else "+%d radius"%(4*n)
  6,20,21:return ("+1 blade" if n>0 else "+0 blades")+("  ·  +%d reach"%(5*n) if m else "")
  5:return "+%d%% freeze time"%(10*n) if m else "+%.2f%% Shock"%(3*a)
  7:return "%.1f%% reduction for 2s"%(4*a)
  8:return "First hit counters" if n else "No counter"
  9:return "+%.2f%% damage"%a
  10:return "%.2f%% increased crit chance"%(2*a)
  11:return "+%.2f%% movement"%(600*a/145)
  12:return "+%.2f%% damage"%(12.5*a)
  13:return "+%.2f crit multiplier"%(0.1*a)
  14:return "+%d HP  ·  +%.2f%% health"%[roundi(6*a),3*a]
  15:return "+%.2f%% dodge"%(4.5*a)
  16:return "+%.2f HP/s  ·  +%.2f%% HP/s"%[a,a/3]
  17:return "%.1f HP on dodge · 5s"%(20*a)
  18:return ("Nova every 5 sweeps" if m else "Relay every %d hits"%(10+blades()-6)) if n else "Inactive"
  19:return ("Fang every 7 sweeps" if m else "Skyfall every %d hits"%(21+blades()-6)) if n else "Inactive"
 return ""

var ui:=Panel.new()
var detail:=false
var help_open:=false
var spec_detail:=-1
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
 detail=false
 help_open=false
 spec_detail=-1
 preview=g.opening
 preview_melee=g.fan.melee
 ui.show()
 g.bag.hide()
 hint="%d legacy SP adjusted · First SP at Lv.2"%returned if returned>0 and not preview else ""
 returned=0
 branch=-1
 pending.clear()
 paint(g)
 g.update_nav()
func choose(g:Node,i:int) -> void:
 detail=true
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
  if spent(ranks)-spent(p)>1 or normalized(paths,p)!=paths:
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
 paths=normalized(options,ranks)
 g.fan.cascade_known=ranks[3]>0
 g.fan.contacts=0
 g.fan.storm_meter=0
 g.fan.shelter_meter=0
 g.apply_gear()
 g.save_progress()
 hint=""
func swap(g:Node,m:bool) -> void:
 if not pending.is_empty():return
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
  var points:=budget()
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
 spec_detail=-1
 detail=k<0
 branch=k
 hint=""
 paint(g)
func specialize(g:Node,row:int,side:int) -> void:
 if preview or branch<0 or branch>2 or row<0 or row>4 or side not in [0,1]:return
 var skill:int=SKILL_IDS[branch]
 if ranks[skill]<CAPS[skill] or (path(branch,row)<0 and spec_left()==0):return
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
 var r:=row_of(i)
 return Vector2(94+156*ROWS[r].find(i),214+136*r)
func connector(layer:Control,plan:Array[int]) -> void:
 for i:int in CAPS.size():
  var parent:int=NEED[i]
  if parent<0:continue
  var ink:=Color("#e7be77" if plan[parent]==CAPS[parent] else "#665371")
  layer.draw_line(center(parent),center(i),ink,5,true)
func glyph(b:Button,i:int,m:bool,locked:bool,shown:int) -> void:
 var ink:=Color("#7de9ff" if m else "#c3abff")
 if i in [0,1,9,10,12,13]:ink=Color("#ffd18c")
 if i in [2,7,8,14,15,16,17]:ink=Color("#76edc3")
 if locked:ink=Color("#948fa3")
 var c:=Vector2(55,48)
 for r:int in 5:
  b.draw_circle(c,44-r*6,Color(ink,0.045))
 b.draw_arc(c,42,0.3,PI-0.3,40,Color(ink,0.38),2,true)
 b.draw_arc(c,42,PI+0.3,TAU-0.3,40,Color(ink,0.38),2,true)
 b.draw_set_transform(c,0,Vector2.ONE*1.94)
 var p:=Vector2.ZERO
 if i==3 and m:
  for j:int in 3:
   var x:=float(11*j-11)
   var h:=float(8*j+12)
   b.draw_colored_polygon(PackedVector2Array([Vector2(x-5,11),Vector2(x+2,11-h),Vector2(x+5,11)]),ink)
   b.draw_line(Vector2(x,11),Vector2(x+2,14-h),Color("#37425c"),1.2,true)
  b.draw_line(Vector2(-17,14),Vector2(17,14),ink,1.7,true)
 elif i==4:
  for d:float in [-1.0,1.0]:
   b.draw_polyline(PackedVector2Array([Vector2(d*9,-6),Vector2(d*16,0),Vector2(d*9,6)]),ink,2,true)
  b.draw_arc(p,6,0,TAU,20,ink,2,true)
 elif i==7:
  draw_stat_icon(b,p,2,ink)
  b.draw_arc(p,18,PI,TAU,24,ink,1.8,true)
 elif i==18:
  for j:int in 6:
   var ray:=Vector2.from_angle(j*TAU/6.0)
   b.draw_line(ray*6,ray*16,ink,2,true)
   b.draw_circle(ray*16,2,ink)
  b.draw_circle(p,4,ink)
 elif i==3 and not m:
  b.draw_colored_polygon(PackedVector2Array([Vector2(3,-17),Vector2(-11,2),Vector2(-2,2),Vector2(-6,17),Vector2(12,-5),Vector2(3,-5)]),ink)
 elif i in [0,3,4,5,6,20,21,18,19]:
  var rays:=4+BLADE_NODES.find(i) if i in BLADE_NODES else (8 if i in [5,18] else 3)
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
 var badge:=Rect2(53,78,56,31)
 b.draw_rect(badge,Color("#120f20"))
 b.draw_rect(badge,Color("#edd098" if shown==CAPS[i] else "#66597b"),false,1.5)
 b.draw_string(ThemeDB.fallback_font,Vector2(53,101),"%d/%d"%[shown,CAPS[i]],HORIZONTAL_ALIGNMENT_CENTER,56,21,Color("#ffe09e") if shown==CAPS[i] else (Color("#99f7d9") if shown>0 else Color("#cec8d8")))
 if locked:
  b.draw_arc(Vector2(95,14),5,PI,TAU,12,ink,2,true)
  b.draw_rect(Rect2(88,14,14,10),ink)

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
func spec_links(surface:Control,choices:Array[int]) -> void:
 for row:int in 5:
  var top:=252+row*126
  var p:=Vector2(328,top+54)
  if row<4:surface.draw_line(p,p+Vector2(0,126),Color("#937350"),3,true)
  surface.draw_line(p-Vector2(17,0),p+Vector2(17,0),Color("#efc887"),3,true)
  var marker:=PackedVector2Array([p+Vector2.UP*7,p+Vector2.RIGHT*6,p+Vector2.DOWN*7,p+Vector2.LEFT*6])
  surface.draw_colored_polygon(marker,Color("#79efcd" if read_choice(choices[branch],row)>=0 else "#b69162"))

func spec_icon(cell:Button,index:int,active:bool,locked:bool) -> void:
 var p:=Vector2(33,53)
 var ink:=Color("#a7a0b6" if locked else ("#89ffda" if active else "#ffce83"))
 cell.draw_circle(p,24,Color(ink,0.09))
 cell.draw_arc(p,23,0,TAU,40,ink,1.6,true)
 var code:=int([0,1,2,3,2,4,5,1,6,7, 8,1,3,0,4,9,8,3,0,7, 1,5,5,8,2,9,7,3,5,6, 8,5,4,3,3,7,1,8,2,4, 5,1,4,2,1,5,3,4,2,7, 3,1,8,2,4,7,1,3,2,4][index])
 match code:
  0,7:
   for j:int in 1+int(code==7):
    cell.draw_arc(p,15-j*7,0.4,5.8,24,ink,2.6,true)
   cell.draw_polyline(PackedVector2Array([p+Vector2(5,-7),p+Vector2(14,-6),p+Vector2(13,-15)]),ink,2.4,true)
  1,5:
   for r:int in [6,13]:cell.draw_arc(p,r,0,TAU,28,ink,2.0,true)
   for j:int in 4:
    var d:=Vector2.RIGHT.rotated(j*PI*0.5)
    cell.draw_line(p+d*9,p+d*18,ink,2,true)
   if code==1:cell.draw_circle(p,3,ink)
  2:
   cell.draw_colored_polygon(PackedVector2Array([p+Vector2(5,-18),p+Vector2(-10,3),p+Vector2(-2,2),p+Vector2(-6,17),p+Vector2(11,-4),p+Vector2(2,-3)]),ink)
  4,3:
   for j:int in (6 if code==4 else 3):
    var d:=Vector2.UP.rotated(j*PI/3 if code==4 else (j-1)*0.78)
    var root:=p if code==4 else p+Vector2.DOWN*9
    cell.draw_line(root,root+d*17,ink,2.3,true)
    for signum:int in [-1,1]:cell.draw_line(root+d*10,root+d*(14 if code==4 else 6)+d.orthogonal()*5*signum,ink,2,true)
  _:
   var axis:=Vector2.UP.rotated(0.62 if code==8 else 0.0)
   cell.draw_colored_polygon(PackedVector2Array([p+axis*18,p+axis.orthogonal()*8,p-axis*15,p-axis.orthogonal()*8]),ink)
   cell.draw_line(p-axis*10,p+axis*7,ink.darkened(0.5),2,true)
   if code==9:cell.draw_circle(p+Vector2(10,9),3,ink)
 if active:
  cell.draw_circle(Vector2(275,15),8,ink)
  cell.draw_polyline(PackedVector2Array([Vector2(271,15),Vector2(274,18),Vector2(279,12)]),Color("#153435"),2,true)
 elif locked:
  cell.draw_arc(Vector2(275,13),5,PI,TAU,12,ink,2,true)
  cell.draw_rect(Rect2(269,13,12,9),ink)
func paint(g:Node) -> void:
 # Read the other pages only during synchronous layout; preview never equips a style.
 var viewing_other:bool=preview and preview_melee!=g.fan.melee
 if viewing_other:exchange()
 layout_tree(g)
 if viewing_other:exchange()
func dismiss(g:Node) -> void:
 detail=false
 help_open=false
 spec_detail=-1
 hint=""
 paint(g)
func explain(g:Node) -> void:
 help_open=true
 paint(g)
func inspect_option(g:Node,n:int) -> void:
 spec_detail=n
 paint(g)
func popup(g:Node,title:String) -> void:
 var shade:=ColorRect.new()
 ui.add_child(shade)
 shade.size=ui.size
 shade.color=Color("#070511aa")
 var backdrop:=Button.new()
 shade.add_child(backdrop)
 backdrop.flat=true
 backdrop.size=ui.size
 backdrop.focus_mode=Control.FOCUS_NONE
 backdrop.pressed.connect(dismiss.bind(g))
 var card:=Panel.new()
 ui.add_child(card)
 card.position=Vector2(38,325)
 card.size=Vector2(580,420)
 card.mouse_filter=Control.MOUSE_FILTER_STOP
 card.add_theme_stylebox_override("panel",g.style_box("#201a30","#d9b57b"))
 label(353,title,"#ffe3ab",28)
 button(g,547,337,58,58,"×",dismiss.bind(g),0,26)
func body(y:int,copy:String) -> void:
 var t:=Label.new()
 t.name="CardBody"
 t.mouse_filter=Control.MOUSE_FILTER_IGNORE
 t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 t.add_theme_font_size_override("font_size",23)
 t.add_theme_color_override("font_color",Color("#f6eefb"))
 t.position=Vector2(72,y)
 t.size=Vector2(512,110)
 t.text=copy.replace(".00%","%").replace(".0%","%")
 ui.add_child(t)
func describe(i:int,n:int,m:bool) -> String:
 var amount:=value(i,n,m)
 match i:
  3:return "Every fourth sweep raises a wave of ice. The final burst hits harder." if m else "Blade hits charge a storm that repeatedly strikes the area."
  4:return "Widen the ice wave." if m else "Expand the storm’s radius."
  5:return "Cascade freezes enemies for longer." if m else "Storm strikes can shock enemies."
  6,20,21:return "Add a blade and extend your sweep." if m else "Launch one more blade per volley."
  7:return "Every fourth sweep reduces incoming damage." if m else "Blade hits build a temporary guard."
  8:return "Counter the first guarded hit with frost." if m else "Shock an enemy on the first guarded hit."
  17:return "Dodging restores health."
  18:return "Every fifth sweep releases an ice nova." if m else "Every %d blade hits, blades chain between targets."%(4+blades())
  19:return "Every seventh sweep strikes foes. Frozen targets take more damage." if m else "Every %d blade hits, strike the foe with the most HP."%(15+blades())
 return amount
func stat_line(i:int,n:int,m:bool) -> String:
 if i==3:return "+%s%% skill power"%str(snappedf((n-1)*10*mult,0.01))
 return value(i,n,m)
func skill_popup(g:Node,m:bool,names:Array) -> void:
 var i:=picked
 var rank:=ranks[i]
 var cap:=CAPS[i]
 var parent:=NEED[i]
 var reason:=""
 if parent>=0 and ranks[parent]<CAPS[parent]:reason="Requires %s %d/%d"%[names[parent],CAPS[parent],CAPS[parent]]
 elif rank==0 and spent(ranks)<gate(i):reason="Invest %d more SP in this tree"%(gate(i)-spent(ranks))
 popup(g,names[i])
 label(401,"Rank %d/%d"%[rank,cap],"#85edcf",21)
 var n:=maxi(1,rank)
 var copy:=describe(i,n,m)
 body(435,copy)
 if copy!=value(i,n,m) and i not in [8,18,19] and (i!=3 or n>1):
  label(548,stat_line(i,n,m),"#93e9fa",20)
 if reason!="":
  label(592,reason,"#ffbf87",19)
 elif rank>0 and rank<cap:
  label(592,"Next   "+stat_line(i,rank+1,m),"#efcf9f",18)
 var k:=SKILL_IDS.find(i)
 if not preview:
  action(g,67,641,108,78,"−",edit.bind(g,-1),0,30).disabled=combat_locked or rank==0
  action(g,190,641,108,78,"+",edit.bind(g,1),1,30).disabled=combat_locked or rank>=cap or reason!="" or left()==0
 if k>=0:button(g,193 if preview else 319,641,270,78,"Specialization",select_branch.bind(g,k),2,21)
func option_popup(g:Node,m:bool) -> void:
 var row:=floori(spec_detail/2.0)
 var side:=spec_detail%2
 var idx:=(30 if m else 0)+branch*10+spec_detail
 var selected:=path(branch,row)
 popup(g,PATH[idx])
 body(424,INFO[idx])
 if preview or ranks[picked]<CAPS[picked]:
  label(577,"Requires max skill rank and Fan Lv.10","#ffce93")
 elif selected<0 and spec_left()==0:
  label(577,next_spec() if spec_budget()<15 else "No points left","#ffce93")
 else:
  action(g,181,631,294,80,"Refund" if selected==side else ("Switch" if selected>=0 else "Learn"),apply_option.bind(g,row,side),1,23)
func apply_option(g:Node,row:int,side:int) -> void:
 spec_detail=-1
 specialize(g,row,side)
func layout_tree(g:Node) -> void:
 combat_locked=not preview and g.in_combat()
 combat_tip=null
 tip_left=0.0
 for c:Node in ui.get_children():
  ui.remove_child(c)
  c.queue_free()
 var m:bool=preview_melee if preview else g.fan.melee
 var names:Array=CLOSE if m else FAR
 label(19,"FAN MASTERY   ·   PREVIEW" if preview else "FAN MASTERY    ·    Lv.%d"%level,"#ffe1a9",24)
 if pending.is_empty():button(g,15,10,64,57,"?",explain.bind(g),0,25)
 button(g,577,10,64,57,"×",g.close_tree,0,26)
 for slot:int in 2:
  var close:=slot==0
  var current:=close==m
  var caption:="Melee" if close else "Ranged"
  if not preview:caption+="   ·   %d SP"%free_points(ranks if current else other_ranks)
  var tab:=action(g,18+318*slot,77,302,65,caption,swap.bind(g,close),int(current),20)
  tab.disabled=not pending.is_empty()
 if not pending.is_empty():
  var changed:=PackedStringArray()
  for i:int in CAPS.size():
   if ranks[i]>pending[i]:
    changed.append(names[i])
  label(218,"Change %s only?"%("Melee" if m else "Ranged"),"#ffc184",26)
  label(273,"Points spent   %d → %d"%[spent(ranks),spent(pending)])
  label(322,"Dependent ranks and their specializations may reset.")
  for n:int in ceili(changed.size()/2.0):
   label(370+n*38,"   ·   ".join(changed.slice(2*n,2*n+2)),"#efa88d")
  button(g,18,817,300,83,"Cancel",confirm.bind(g,false))
  action(g,336,817,300,83,"Confirm",confirm.bind(g,true),2)
  return
 if branch>=0:
  var needs_rank:=ranks[picked]<CAPS[picked]
  var remaining:=spec_left()
  label(161,names[picked]+"   ·   Specialization","#ffdf96",23)
  label(201,"%d / 5    ·    %d SP"%[spec_used(branch),remaining],"#9de9e0",20)
  var links:=Control.new()
  ui.add_child(links)
  links.mouse_filter=Control.MOUSE_FILTER_IGNORE
  links.size=ui.size
  links.draw.connect(spec_links.bind(links,paths))
  for n:int in 10:
   var row:=floori(n/2.0)
   var side:=n%2
   var index:=(30 if m else 0)+branch*10+n
   var choice:=path(branch,row)
   var active:=choice==side
   var locked:=needs_rank or (remaining==0 and choice<0)
   var option:=button(g,18+326*side,252+row*126,294,108,"",inspect_option.bind(g,n),3 if locked else int(active))
   option.draw.connect(spec_icon.bind(option,index,active,locked))
   var name_tag:=Label.new()
   option.add_child(name_tag)
   name_tag.position=Vector2(65,8)
   name_tag.size=Vector2(220,92)
   name_tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
   name_tag.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
   name_tag.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
   name_tag.text=PATH[index]
   name_tag.add_theme_font_size_override("font_size",20)
   name_tag.add_theme_color_override("font_color",Color("#a49cad" if locked else ("#92ffdf" if active else "#ffda96")))
  button(g,70,951,516,77,"Back",select_branch.bind(g,-1))
  if spec_detail>=0:option_popup(g,m)
  elif help_open:
   popup(g,"Specialization")
   body(420,"Max the skill first. Choose one upgrade per pair. Tap a learned upgrade to refund it.")
   label(580,next_spec(),"#99ebce")
  return
 var layer:=Control.new()
 ui.add_child(layer)
 layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layer.size=ui.size
 layer.draw.connect(connector.bind(layer,ranks))
 for i:int in CAPS.size():
  var pos:=center(i)-Vector2(55,55)
  var locked:bool=(NEED[i]>=0 and ranks[NEED[i]]<CAPS[NEED[i]]) or (spent(ranks)<gate(i))
  var cell:=button(g,int(pos.x),int(pos.y),110,110,"",choose.bind(g,i),3 if locked else (2 if ranks[i]==CAPS[i] else int(ranks[i]>0)))
  cell.name="Skill%d"%i
  cell.draw.connect(glyph.bind(cell,i,m,locked,ranks[i]))
 if preview:
  button(g,155,975,346,73,"Back",g.close_tree)
 else:
  action(g,155,975,346,73,"Refund "+("Melee" if m else "Ranged"),preset.bind(g,-1)).disabled=combat_locked or spent(ranks)==0
 if detail:
  skill_popup(g,m,names)
 elif help_open:
  popup(g,"Fan Mastery")
  body(410,"Points spent anywhere in this style unlock new rows. Linked skills require a maxed parent.")
  label(557,"Total SP    4  ·  8  ·  11  ·  16  ·  19","#ffdf95",21)
  label(610,"%d blades    ·    %d base + %d gear + %d tree"%[blades(),BASE_BLADES,gear_blades,extras(ranks)],"#92f5dc",20)
  label(660,"Mastery Effect   +%s%%"%str(snappedf((mult-1)*100,0.01)),"#93cfee",20)
 elif hint!="":
  label(946,hint,"#ffce93",17)
