extends SceneTree
const Scene:=preload("res://sanctuary.tscn")
func _initialize() -> void:
 check.call_deferred()
func check() -> void:
 # Use a clean, isolated XDG_DATA_HOME only.
 if FileAccess.file_exists("user://sanctuary_127_6.cfg") or FileAccess.file_exists("user://sanctuary_127_5.cfg"):
  quit(2)
  return
 var legacy:=ConfigFile.new()
 legacy.set_value("charms","found",3)
 legacy.set_value("charms","active",0)
 legacy.set_value("bag","shards",93)
 legacy.set_value("hero","xp",40)
 legacy.set_value("fan","xp",20)
 assert(legacy.save("user://sanctuary_127_5.cfg")==OK)
 var first:Node=Scene.instantiate()
 root.add_child(first)
 assert(first.shards==93)
 first.hero.position=first.hero.CHECKS[1]
 first.hero.remember_ground()
 first.legacy_cores=2
 first.ranks[0]=80
 first.defeat()
 first.free()
 var second:Node=Scene.instantiate()
 root.add_child(second)
 assert(second.dead and second.health==0 and second.legacy_cores==2 and second.ranks[0]==80)
 second.respawn()
 assert(second.dead)
 second.death_tick(80)
 assert(second.dead and second.revive.visible)
 second.revive.pressed.emit()
 assert(not second.dead and second.hero.position==second.hero.CHECKS[1])
 assert(not second.has_method("refine_item"))
 assert(second.ranks[0]==80 and second.legacy_cores==2 and second.shards==93)
 second.free()
 var third:Node=Scene.instantiate()
 root.add_child(third)
 assert(not third.dead and third.player_xp==40 and third.weapon_xp==20 and third.shards==93)
 assert(legacy.load("user://sanctuary_127_5.cfg")==OK and not legacy.has_section_key("hero","fallen"))
 legacy.clear()
 assert(legacy.load("user://sanctuary_127_6.cfg")==OK and not legacy.has_section("charms"))
 print("RELOAD_PASS")
 quit()
