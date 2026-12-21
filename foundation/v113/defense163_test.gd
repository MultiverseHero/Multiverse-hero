extends SceneTree
const World:=preload("res://sanctuary.gd")
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var g:=World.new()
 root.add_child(g)
 g.inspect_fan()
 g.make_bond()
 g.install([9,100,200,0,0,0,0,15,233])
 g.worn[9]=true
 g.apply_gear()
 assert(g.damage_reduction==20.0 and g.amount_text(7,20)=="20%")
 g.refresh_stats_panel()
 assert(g.stat_values[15].text=="20%")
 g.armor=810
 g.damage_reduction=15
 assert(g.incoming_damage(10000,0)==850)
 assert(g.incoming_damage(10000,0.5)==425)
 assert(g.incoming_damage(1,0)==1)
 g.health_limit=1000
 g.health=500
 g.extra_regen=0
 g.grace=0
 g.dodge=0
 g.armor=0
 g.damage_reduction=0
 g.regen_fraction=0.5
 g.record_strike(true)
 assert(g.health==488 and g.regen_wait==4)
 g.recover_health(0.25)
 assert(g.health==489)
 g.recover_health(3.5)
 g.grace=0
 g.dodge=1
 g.record_strike(true)
 assert(g.health==496 and g.regen_wait==0.25)
 g.recover_health(0.5)
 assert(g.health==498 and g.regen_rate()==6)
 g.recover_health(1)
 assert(g.health==504)
 g.dead=true
 g.recover_health(1)
 assert(g.health==504)
 print("PASS defense, belt, Fan guard, continuous regen, dodge, crossing 4s, death")
 quit()
