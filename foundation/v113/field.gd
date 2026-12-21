extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var w=load("res://sanctuary.gd").new()
 root.add_child(w)
 w.inspect_fan()
 w.make_bond()
 w.fan.change_stance(OS.get_environment("STYLE")=="Melee")
 w.fan.combat_rng.seed=143
 w.apply_gear()
 var low:int=w.health
 var start:=-1
 var first:=-1
 var deaths:=0
 var elapsed:=0
 for i:int in 2700:
  elapsed=i
  var motion:=Vector2.DOWN
  if w.hero.position.z> -5.3:
   var target:=Vector2(2.1,-3.1)+Vector2(cos(i/80.0),sin(i/80.0))*1.8
   motion=(target-Vector2(w.hero.position.x,w.hero.position.z)).limit_length()
  w.hero.stick=motion
  await physics_frame
  if w.fan.damage>0 and start<0:start=i
  low=mini(low,w.health)
  deaths=0
  for n:int in [3,4,5]:
   if w.pack[n].hp<=0:deaths+=1
  if deaths>0 and first<0:first=i
  if deaths==3 or w.dead:break
 print("CHECK FIELD ",OS.get_environment("STYLE")," damage=",w.fan.strike_power," first=",(first-start)/60.0," end=",(elapsed-start)/60.0," low=",low," kills=",deaths)
 quit()
