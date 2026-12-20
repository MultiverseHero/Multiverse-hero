extends "res://training.gd"
# Live practice uses a private snapshot. The benchmark controls stay in QA.
var home_world:Node
var score_line:=Label.new()
var hint_line:=Label.new()
var target_button:=Button.new()
var exit_button:=Button.new()
var again:=Button.new()
var last_damage:=0
var waiting:=true
func _ready() -> void:
 super._ready()
 desk.hide()
 camera.span=18.5
 camera.frame(Vector3(0,0,0.7))
 hero.process_mode=Node.PROCESS_MODE_INHERIT
 hero.hud.show()
 hero.position=Vector3(0,0.05,3.7)
 var header:=Panel.new()
 add_child(header)
 header.size=Vector2(720,213)
 header.add_theme_stylebox_override("panel",style_box("#171427f5","#bf9465"))
 for line:Label in [score_line,hint_line]:
  header.add_child(line)
  line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  line.size=Vector2(720,44)
  line.position.y=98 if line==score_line else 152
  line.add_theme_font_size_override("font_size",26 if line==score_line else 20)
  line.add_theme_color_override("font_color",Color("#91eedf" if line==score_line else "#ffdeaf"))
 header.add_child(exit_button)
 header.add_child(target_button)
 header.add_child(again)
 configure_button(exit_button,Vector2(18,18),Vector2(184,66),"Leave arena")
 configure_button(target_button,Vector2(218,18),Vector2(278,66),"")
 configure_button(again,Vector2(512,18),Vector2(190,66),"Restart")
 for b:Button in [exit_button,target_button,again]:finish_button(b,"#31253f","#bfa073")
 exit_button.pressed.connect(leave_arena.call_deferred)
 target_button.pressed.connect(next_group)
 again.pressed.connect(practice)
 practice()
func practice() -> void:
 prepare()
 var cfg:=ConfigFile.new()
 home_world.fan.book.save_data(cfg)
 player_level=home_world.player_level
 weapon_level=home_world.weapon_level
 for i:int in SLOTS.size():
  worn[i]=home_world.worn[i]
  if worn[i]:install(home_world.primary(i),i)
 fan.change_stance(home_world.fan.melee)
 fan.book.load_data(cfg,weapon_level,false)
 fan.cascade_known=fan.book.ranks[3]>0
 apply_gear()
 last_damage=0
 waiting=true
 target_button.text="Targets: "+("12 dummies" if group_test else ("3 dummies" if trio else "Boss"))
 score_line.text="Training Ground   ·   Your %s fan   ·   %d blades"%["Melee" if fan.melee else "Ranged",fan.book.blades()]
 hint_line.text="Move close to attack automatically. First hit starts 60s."
func next_group() -> void:
 var old_trio:=trio
 trio=not trio and not group_test
 group_test=old_trio
 practice()
func _input(event:InputEvent) -> void:
 if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:leave_arena.call_deferred()
 if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed and event.position.y<214:
  hero.menus_block_pointer=true
  unblock_pad.call_deferred()
func unblock_pad() -> void:
 hero.menus_block_pointer=false
func leave_arena() -> void:
 if is_queued_for_deletion():return
 home_world.return_from_dojo()
 queue_free()
func _physics_process(_dt:float) -> void:
 hero.position.x=clampf(hero.position.x,-4.3,4.3)
 hero.position.z=clampf(hero.position.z,-4.4,5.6)
 if frames_done>=3600:return
 lab_step()
 if waiting and fan.damage==0:
  frames_done=0
  return
 waiting=false
 if frames_done%6==0 or fan.damage!=last_damage:
  last_damage=fan.damage
  score_line.text="%d damage    ·    %.1f DPS    ·    %.1f / 60s"%[fan.damage,fan.damage*60.0/frames_done,frames_done/60.0]
  hint_line.text=("Complete   ·   " if frames_done==3600 else "")+"%s   ·   %d %s   ·   Practice only, no rewards"%["Melee" if fan.melee else "Ranged",fan.near_casts+fan.far_casts,"cascades" if fan.melee else "storms"]
