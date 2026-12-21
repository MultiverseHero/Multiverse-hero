extends SceneTree
func _initialize() -> void:
 var pack:=PCKPacker.new()
 var dir:String=ProjectSettings.globalize_path("res://")
 assert(pack.pck_start(dir+"sun.pck")==OK)
 for f:String in [".godot/global_script_class_cache.cfg","project.godot","sanctuary.tscn","mesh_factory.gd","placeholder_controller.gd","camera_rig.gd","sanctuary.gd","training.gd","dojo.gd","architecture.gd","gardens.gd","sky.gdshader","vital_glass.gdshader","ivory.gdshader","route.gd","sentinel.gd","savage_claws.gd","spectral_fan.gd","fan.scn","mastery.gd"]:
  assert(pack.add_file("res://"+f,dir+("practice_world.gd" if f=="sanctuary.gd" else f))==OK)
 assert(pack.flush()==OK)
 quit()
