extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 for style:int in [1,0]:
  if g.fan.melee!=(style==1):g.fan.book.swap(g,style==1)
  for rp:int in [70,100]:
   for grade:int in [1,2,3,4,6,8,11,14,15]:
    for i:int in 12:
     g.install([i,rp,180 if grade==15 and OS.get_cmdline_user_args().has("matched") else g.CAPS[grade],0,0,0,style if g.ARMOR_SLOT[i]>=0 else 0,grade,i+1])
     g.worn[i]=true
    g.apply_gear()
    var w:=g.fan
    var factor:=1.0+w.crit_rate*(w.crit_factor-1.0)
    print("%d %d %s power %.1f chance %.2f crit %.2f tempo %.2f expected %.1f armor %.0f"%[style,rp,g.TIERS[grade],w.strike_power+w.fraction,w.crit_rate,w.crit_factor,w.tempo,(w.strike_power+w.fraction)*factor,g.armor])
 quit()
