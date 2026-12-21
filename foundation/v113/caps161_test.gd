extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 for style:int in [1,0,2]:
  if g.fan.melee!=(style==1):g.fan.book.swap(g,style==1)
  var reached:=[-1,-1,-1]
  for rp:int in range(101):
   for grade:int in [15]:
    for i:int in 12:
     g.install([i,rp,200,0,0,0,mini(style,1) if g.ARMOR_SLOT[i]>=0 else (2 if style==2 and i==3 else 0),grade,i+1])
     g.worn[i]=true
    g.apply_gear()
    var raw:=g.build_stats()
    var chance:float=g.claws.crit_rate if style==2 else g.fan.crit_rate
    var attack:float=g.claws.tempo if style==2 else g.fan.tempo
    var speed:float=g.hero.move_speed_multiplier
    assert(is_equal_approx(chance,minf(1.0,(0.1 if style==2 else 0.07)*(1.0+raw[2]/100))))
    assert(is_equal_approx(attack,minf(3.0,1.0+raw[1]/100)))
    assert(is_equal_approx(speed,minf(2.5,1.0+raw[4]/100)))
    for k:int in 3:
     if [chance==1.0,attack==3.0,speed==2.5][k] and reached[k]<0:reached[k]=rp
    if rp==100:
     g.refresh_stats_panel()
     assert(g.stat_values[6].text=="100%" and g.stat_values[4].text=="300%" and g.stat_values[20].text=="250%")
     assert(chance==1.0 and attack==3.0 and speed==2.5)
  print(style," crit / attack / movement thresholds ",reached)
 print("PASS 303 gear-only cases")
 quit()
