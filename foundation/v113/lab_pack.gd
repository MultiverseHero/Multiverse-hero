extends SceneTree
func _initialize() -> void:
 var pack:=PCKPacker.new()
 var dir:String=ProjectSettings.globalize_path("res://")
 var cfg:=FileAccess.open(dir+"lab.cfg",FileAccess.WRITE)
 cfg.store_string(FileAccess.get_file_as_string("res://project.godot").replace("sanctuary.tscn","training.tscn").replace("Celestial Sanctuary V113","MvH Training 144"))
 cfg.close()
 assert(pack.pck_start(dir+"sun.pck")==OK)
 for f:String in [".godot/global_script_class_cache.cfg","project.godot","training.tscn","training.gd","mesh_factory.gd","placeholder_controller.gd","camera_rig.gd","sanctuary.gd","architecture.gd","gardens.gd","sky.gdshader","vital_glass.gdshader","ivory.gdshader","route.gd","sentinel.gd","savage_claws.gd","spectral_fan.gd","fan.scn","mastery.gd"]:
  assert(pack.add_file("res://"+f,dir+("lab.cfg" if f=="project.godot" else f))==OK)
 assert(pack.flush()==OK)
 quit()
