extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 for size:int in [390,720]:
  var cfg:=ConfigFile.new()
  assert(cfg.load("/tmp/to"+str(size))==OK)
  assert(cfg.save("user://sanctuary_131.cfg")==OK)
  var game:Node=preload("res://sanctuary.tscn").instantiate()
  root.add_child(game)
  assert(game.fan.melee==(size==720) and game.fan.cascade_known)
  assert(game.player_xp==(49 if size==720 else 37) and game.weapon_xp==(22 if size==720 else 27))
  assert(game.east_stage==(1 if size==720 else 2) and game.worn[1] and game.tiers[1]==2 and game.gear_levels[1]==11 and game.spares.size()==2 and game.item_style(game.spares[1])==2)
  game.save_progress()
  assert(FileAccess.get_file_as_string("user://sanctuary_131.cfg")==FileAccess.get_file_as_string("/tmp/to"+str(size)))
  game.free()
  print("PASS restore ",size)
 quit()
