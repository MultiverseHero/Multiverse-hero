extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var cfg:=ConfigFile.new()
 cfg.set_value("bond","chosen",true)
 cfg.set_value("bond","hunt",false)
 cfg.set_value("gear","3",0)
 cfg.set_value("worn","3",true)
 cfg.set_value("fan","level",60)
 cfg.set_value("fan","signature",true)
 cfg.set_value("fan","node6",5)
 assert(cfg.save("user://sanctuary_131.cfg")==OK)
 var g:Node=preload("res://sanctuary.tscn").instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 g.hero.set_physics_process(false)
 await process_frame
 for test:int in 4:
  if test<2:
   g.hero.position=Vector3(-6,0,2) if test==0 else Vector3(11,0,2)
   g.stars[0].position=Vector3(-11.25,0,0.8)
   if test==0:
    var pos:Vector3=g.stars[0].position
    g.fan.start_storm(pos)
    g.fan.advance_storm(0.02,g.pack)
    g.fan.erupt(pos,1.5,true,2)
  else:
   g.first_hunt=true
   g.hero.position=Vector3(0,0,2)
   g.pack[3].position=Vector3(-6.5,0,-4.7) if test==2 else Vector3(1,0,0)
  g.camera.frame(g.hero.position)
  for k:int in 4:await process_frame
  await RenderingServer.frame_post_draw
  var img:=root.get_texture().get_image()
  img.resize(360,640)
  img.save_jpg("/tmp/shot"+str(test)+".jpg")
  print("CHECK view ",test," ",g.arrow.visible,g.arrow.position)
 g.free()
 quit()
