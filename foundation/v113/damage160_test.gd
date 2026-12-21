extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 assert(g.attack_value(100,200,200,0)==500)
 assert(g.attack_value(100,200,200,25)==625)
 assert(g.effective_damage(1500,375)==300)
 assert(g.effective_damage(600,600)==300)
 assert(g.weapon_base(1)==8 and g.weapon_base(100)==110 and g.weapon_base(200)==500)
 g.weapon_level=200
 g.claws.level=200
 for style:int in [1,0,2]:
  if g.fan.melee!=(style==1):g.fan.book.swap(g,style==1)
  for rp:int in [70,100]:
   for grade:int in [1,2,3,4,6,8,11,14,15]:
    for i:int in 12:
     g.install([i,rp,180 if grade==15 and OS.get_cmdline_user_args().has("matched") else g.CAPS[grade],0,0,0,mini(style,1) if g.ARMOR_SLOT[i]>=0 else (2 if style==2 and i==3 else 0),grade,i+1])
     g.worn[i]=true
    g.apply_gear()
    var raw:=g.build_stats()
    var typed:=raw[11 if style==0 else 10]
    var general:=raw[3]
    var expected:=g.attack_base*(1+3.75*typed/(375+typed)+3.75*general/(375+general))
    var actual:=float(g.claws.power if style==2 else g.fan.strike_power)+g.fan.fraction
    assert(absf(actual-expected)<0.001)
    assert(is_equal_approx(g.fan.crit_factor,1.5+6*raw[5]/(600+raw[5])))
    g.refresh_stats_panel()
    assert(g.stat_values[1].text==g.stat_percent(g.effective_damage(general,375)))
    assert(g.stat_values[11].text=="0%")
    if grade==15 and rp==100:
     print(style," base ",g.attack_base," attack ",actual," crit ",actual*g.fan.crit_factor)
 print("PASS damage, styles, growth, final multiplier and stats")
 quit()
