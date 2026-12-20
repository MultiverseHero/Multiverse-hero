extends RefCounted
const CAPS: Array[int] = [5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 4, 2, 3, 5, 2, 4, 1, 1, 1]
const NEED: Array[int] = [-1, -1, -1, -1, 3, -1, -1, -1, 7, -1, -1, -1, 9, 10, -1, 14, -1, 15, 4, 5]
const CLOSE=["Steel Arc","Quick Wrist","Folded Guard","Glacial Cascade","Wider Cascade","Frost Pressure","Wide Arc","Braced Pivot","Frost Guard","Force","Keen Eye","Light Step","Full Bloom","Precision","Endurance","Moving Guard","Renewal","Second Breath","Ice Nova","Frost Fang"]
const FAR=["Honed Edge","Gale","Slipstream","Lightning Storm","Storm Reach","Conductivity","Swarm Training","Storm Shelter","Static Guard","Force","Keen Eye","Light Step","Full Bloom","Precision","Endurance","Moving Guard","Renewal","Second Breath","Blade Relay","Skyfall"]
const PATH=["Drift","Anchor","Conductor","Forked Sky","Static Reserve","Winter Front","Thunder Collapse","Lightning Rod","Afterglow","Rolling Thunder","Intercept","Pursuit","Long Chain","Rebound","Cold Edge","Open Seam","Final Cut","Crossfire","Recall","Resonance","Lock On","Fault Line","Crater","Piercing Core","Flashpoint","Embers","Double Impact","Scatter","Seismic Echo","Pressure Seal","Sharp Ice","Wide Wake","Deep Chill","Fracture","Ice Fragments","Ice Echo","Convergence","Through Ice","Static Frost","Hard Ice","Wide Ring","Cold Core","Heavy Snow","Storm Ring","Solitude","Outer Ring","Crack","Long Winter","Flash","Second Pulse","Pack","Focus","Keen Fang","Live Wire","Shatter","Second Bite","Duel","Splinter","Charged Bite","Cold Snap"]
const INFO=["Follow nearby foes up to half a radius.","+12% per repeat hit in this storm.","Strike the strongest initial foe at the end.","Arc to two nearby foes outside the storm.","First pulse guarantees Shock.","Last pulse can freeze shocked foes (70%).","Finish with a wide blast.","+45% when a pulse hits one enemy.","Another skill discharges a spark within 3s.","Store 25% for a stronger delayed pulse.","Start near you with +40% damage.","Mark the strongest foe for +50% next basic.","Jump to six targets at longer range.","Bounce back if the chain ends early.","Slow foes or freeze shocked foes (75%).","Bleed over three ticks. Refresh on hit.","One target takes an extra strike.","Cut enemies between jumps once.","Hit foes on the return path.","Echo after 0.6s. Another hit boosts it.","Follow the marked foe until impact.","Strike the ground before a fixed impact.","Expand the impact radius from 48 to 78.","+75% on the marked foe near the center.","Front-load Burn or boost direct damage.","Extend Burn or leave a delayed ember.","Hit a lone target again after 0.3s.","Send shards to three nearby targets.","Repeat a ground shockwave after 0.8s.","Next hit detonates a seal. Half after 2s.","+18% ray damage.","+10 ray width.","Freeze struck targets for at least 1s.","+35% vs frozen foes.","Hits splash nearby after 0.25s.","Repeat a hit after 0.3s per foe.","+45% against a lone target.","+45 reach and +50% on pass-through hits.","Shock struck foes for 1.4s.","+18% direct ray damage.","Radius grows to 138.","+55% within 45 of center.","+20% Nova damage.","Shock before impact for 1.5s.","+50% if only one foe is hit.","+45% beyond 45 from center.","+30% vs frozen foes.","Freeze for at least 2s.","+25% immediate damage.","Repeat 35% after 0.45s.","Bite up to 5. Four or more cost 20% per bite.","One bite with +30% power.","+18% bite damage.","Always trigger Shock after biting.","+40% vs frozen or brittle foes.","Repeat 30% after 0.4s.","+60% vs one foe in range.","Each bite splashes 26% after 0.2s.","+35% vs shocked foes.","Freeze for at least 1.8s."]
const GRID=[3,4,18,0,5,19,6,1,7,8,2,11,9,12,10,13,14,15,17,16]
const PRESETS=[[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 0, 1, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 4, 0, 0, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 1, 0, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 0, 2, 3, 5, 0, 0, 0, 1, 1],[5, 5, 5, 5, 3, 5, 5, 3, 1, 5, 5, 1, 2, 3, 5, 0, 0, 0, 1, 1]]
var ranks:Array[int]=[]
var paths:Array[int]=[-1,-1,-1]
var raw:=0.0
var mult:=1.0
var level:=1
func _init() -> void:
 ranks.resize(20)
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
 if plan.size()!=20:
  return false
 for i:int in 20:
  if not (plan[i] is int) or plan[i]<0 or plan[i]>CAPS[i]:
   return false
  if plan[i]>0 and NEED[i]>=0 and plan[NEED[i]]<CAPS[NEED[i]]:
   return false
 return spent(plan)<=mini(level,60)
func reduce(i:int) -> Array[int]:
 var p:=ranks.duplicate()
 p[i]=maxi(0,p[i]-1)
 for loop:int in 3:
  for j:int in 20:
   if NEED[j]>=0 and p[NEED[j]]<CAPS[NEED[j]]:
    p[j]=0
 return p
func load_data(cfg:ConfigFile,lv:int,known:bool) -> void:
 configure(lv,float(cfg.get_value("fan","effect",0.0)))
 var planned:Array=[]
 for i:int in 20:
  planned.append(int(cfg.get_value("fan","node"+str(i),int(i==3 and known))))
 if valid(planned):
  ranks.assign(planned)
 elif known:
  ranks[3]=1
 for k:int in 3:
  paths[k]=clampi(int(cfg.get_value("fan","path"+str(k),-1)),-1,31)
func save_data(cfg:ConfigFile) -> void:
 cfg.set_value("fan","effect",raw)
 for i:int in 20:
  cfg.set_value("fan","node"+str(i),ranks[i])
 for k:int in 3:
  cfg.set_value("fan","path"+str(k),paths[k])
func bonus(i:int) -> float:
 return ranks[i]*mult
func signature() -> float:
 return 1+maxi(0,ranks[3]-1)*0.10*mult
func blades() -> int:
 return [6,7,8,9,10,12][ranks[6]]
func path(k:int,row:int) -> int:
 return -1 if paths[k]<0 else (paths[k]>>row)&1
func value(i:int,n:int,m:bool) -> String:
 var a:=n*mult
 match i:
  0:return "+%.2f%% basic damage"%(a*8)
  1:return "+%.2f%% attack speed"%(a*6)
  2:return "+%.2f%% HP, %.1f armor"%[a*100/30,a*40] if m else "+%.1f flight speed"%(a*25)
  3:return "Inactive" if n==0 else ("4 sweeps" if m else "Blade hits")+" · +%.1f%% power"%((n-1)*10*mult)
  4:return "+%d width"%(2*n) if m else "+%d radius"%(4*n)
  5:return "+%d%% freeze time"%(10*n) if m else "+%.2f%% Shock"%(3*a)
  6:return "+%d reach"%(5*n) if m else "%d active blades"%[6,7,8,9,10,12][n]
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
 t.text=caption
 t.mouse_filter=Control.MOUSE_FILTER_IGNORE
func show_book(g:Node) -> void:
 if ui.z_index!=13:
  ui.position=Vector2(32,81)
  ui.size=Vector2(656,1070)
  ui.add_theme_stylebox_override("panel",g.style_box("#171226fc","#c19b65"))
  ui.z_index=13
 ui.show()
 g.bag.hide()
 hint=""
 branch=-1
 pending.clear()
 paint(g)
 g.update_nav()
func choose(g:Node,i:int) -> void:
 picked=i
 hint=""
 paint(g)
func edit(g:Node,delta:int) -> void:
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
 if not valid(plan) or g.in_combat():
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
 g.apply_gear()
 g.save_progress()
 hint=""
func swap(g:Node,m:bool) -> void:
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
  for i:int in [3,0,1,4,18,5,19,6,7,8,9,12,10,13,14,15,17,16,2,11]:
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
 if g.in_combat():
  hint="Leave combat to specialize."
 else:
  var options:=paths.duplicate()
  options[branch]=(maxi(0,options[branch])&~(1<<row))|(side<<row)
  commit(g,ranks,options)
  hint=INFO[(30 if g.fan.melee else 0)+branch*10+row*2+side]
 paint(g)
func paint(g:Node) -> void:
 for c:Node in ui.get_children():
  ui.remove_child(c)
  c.queue_free()
 var m:bool=g.fan.melee
 var names:Array=CLOSE if m else FAR
 label(19,"FAN MASTERY    ·    Lv.%d    ·    %d SP"%( [level,left()] ),"#ffe1a9",24)
 button(g,577,10,64,57,"×",g.close_tree,0,26)
 button(g,18,77,302,65,"Melee"+("   •" if m else ""),swap.bind(g,true),int(m))
 button(g,336,77,302,65,"Ranged"+("   •" if not m else ""),swap.bind(g,false),int(not m))
 if not pending.is_empty():
  var changed:=PackedStringArray()
  for i:int in 20:
   if ranks[i]>pending[i]:
    changed.append(names[i])
  label(218,"Replace this allocation?","#ffc184",26)
  label(273,"Points spent   %d → %d"%[spent(ranks),spent(pending)])
  label(322,"Dependent ranks and their specializations may reset.")
  for n:int in ceili(changed.size()/2.0):
   label(370+n*38,"   ·   ".join(changed.slice(2*n,2*n+2)),"#efa88d")
  button(g,18,817,300,83,"Cancel",confirm.bind(g,false))
  button(g,336,817,300,83,"Confirm",confirm.bind(g,true),2)
  return
 if branch>=0:
  label(170,names[picked]+"   ·   Specialization")
  label(211,"First choice sets the other rows to the left option.", "#beb7ce",17)
  for n:int in 10:
   var row:=floori(n/2.0)
   var side:=n%2
   var index:=(30 if m else 0)+branch*10+n
   button(g,18+318*side,255+row*111,302,95,PATH[index],specialize.bind(g,row,side),int(path(branch,row)==side))
  label(831,hint,"#8ce0d3",17)
  button(g,70,951,516,77,"Back to tree",select_branch.bind(g,-1))
  return
 for pos:int in 20:
  var i:int=GRID[pos]
  var row:=floori(pos/4.0)
  var x:=18+158*(pos%4)
  var y:=166+row*99
  var locked:=NEED[i]>=0 and ranks[NEED[i]]<CAPS[NEED[i]]
  if NEED[i]>=0:
   var line:=ColorRect.new()
   ui.add_child(line)
   line.position=Vector2(x-18,y+38)
   line.size=Vector2(18,4)
   line.color=Color("#766078" if locked else "#62dec8")
  var tag:="Lock " if locked else ("+ " if ranks[i]==0 else "")
  button(g,x,y,141,81,"%s\n%s%d/%d"%[names[i],tag,ranks[i],CAPS[i]],choose.bind(g,i),2 if picked==i else (3 if locked else int(ranks[i]>0)),16)
 var rank:=ranks[picked]
 var parent:=NEED[picked]
 var blocked:=parent>=0 and ranks[parent]<CAPS[parent]
 for j:int in 2:
  var style:=j==0
  var same:bool=CLOSE[picked]==FAR[picked]
  if same and j==1:
   continue
  var start:="Shared" if same else ("Melee" if style else "Ranged")
  label(665+33*j,"%s   ·   %s   ·   %s"%[start,(CLOSE if style else FAR)[picked],value(picked,rank,style)],"#77f1da" if same or style==m else "#bbaebe",18)
 label(737,"Next   ·   "+value(picked,rank+1,m) if rank<CAPS[picked] else "Maximum rank","#ffde99",18)
 var msg:="Requires %s %d/%d"%[names[parent],CAPS[parent],CAPS[parent]] if blocked else ("No SP remaining" if left()==0 else "Mastery Effect  +%.1f%%"%((mult-1)*100))
 label(772,hint if hint!="" else msg,"#d4c5d2",18)
 button(g,18,819,98,71,"−",edit.bind(g,-1),0,26).disabled=rank==0
 button(g,128,819,98,71,"+",edit.bind(g,1),1,26).disabled=rank>=CAPS[picked] or blocked or left()==0
 button(g,240,819,200,71,"Refund All",preset.bind(g,-1)).disabled=spent(ranks)==0
 var k:=[3,18,19].find(picked)
 button(g,451,819,187,71,"Specialize",select_branch.bind(g,k),2).disabled=k<0 or rank==0
 label(914,"TEST PRESETS    ·    Uses available points","#bdadc6",16)
 for i:int in 3:
  button(g,18+i*211,958,196,75,["AoE","Single Target","Hybrid"][i],preset.bind(g,i))
