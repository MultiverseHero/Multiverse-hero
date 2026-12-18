extends Node3D

const UP:=Vector3.UP
const GOLD:="#e8a74a"
const STONE:="#f5d5a6"
const DARK:="#283452"
const SEA:="#166470"
const LIGHT:="#78ffff"
const SHRINES:=[Vector3(0,2,-18),Vector3(15,0,0),Vector3(0,-1,-0.0+16)]
var meshes:Dictionary[String,Mesh]={}
var groups:Dictionary[String,Array]={}
var rng:=RandomNumberGenerator.new()
var hero:=Node3D.new()
var body:=Node3D.new()
var camera:=Camera3D.new()
var swords:Array[Node3D]=[]
var shards:Array[Node3D]=[]
var time:float=0.0
var finger:int=-1
var anchor:=Vector2.ZERO
var stick:=Vector2.ZERO
var hud:=Control.new()
var title:=Label.new()
var hint:=Label.new()
var lens:=Button.new()
var zoom:=Button.new()
var near_view:bool=false
var ortho:bool=true
var phase:float=0.0
var legs:Array[Node3D]=[]
var leaves:Array[Node3D]=[]

func shape(kind:String,tint:String,p:Vector3,sz:Vector3,rot:Vector3=Vector3.ZERO,parent:Node3D=null) -> Node3D:
 var key:String=kind+tint
 if not meshes.has(key):
  var mesh:PrimitiveMesh
  if kind=="box":
   mesh=BoxMesh.new()
  elif kind=="orb":
   var ball:=SphereMesh.new()
   ball.radial_segments=9
   ball.rings=4
   mesh=ball
  elif kind=="ring":
   var hoop:=TorusMesh.new()
   hoop.inner_radius=0.466
   hoop.outer_radius=0.5
   hoop.rings=48
   hoop.ring_segments=6
   mesh=hoop
  else:
   var tube:=CylinderMesh.new()
   tube.height=1
   tube.radial_segments=48 if kind=="disc" else 7
   if kind=="cone":
    tube.top_radius=0
   if kind=="rock":
    tube.bottom_radius=0.22
   mesh=tube
  var mat:=StandardMaterial3D.new()
  mat.albedo_color=Color(tint)
  mat.roughness=0.78
  if tint in [LIGHT,"#dfacff","#ffed86"]:
   mat.emission_enabled=true
   mat.emission=Color(tint)
   mat.emission_energy_multiplier=1.15
  mesh.material=mat
  meshes[key]=mesh
  groups[key]=[]
 var xform:=Transform3D(Basis.from_euler(rot).scaled_local(sz),p)
 if parent==null:
  groups[key].append(xform)
  return null
 var part:=MeshInstance3D.new()
 part.mesh=meshes[key]
 parent.add_child(part)
 part.transform=xform
 return part

func batch() -> void:
 for key:String in groups:
  var data:Array=groups[key]
  if data.is_empty():
   continue
  var m:=MultiMesh.new()
  m.transform_format=MultiMesh.TRANSFORM_3D
  m.mesh=meshes[key]
  m.instance_count=data.size()
  for j:int in data.size():
   m.set_instance_transform(j,data[j])
  var cluster:=MultiMeshInstance3D.new()
  cluster.multimesh=m
  add_child(cluster)
 groups.clear()

func post(p:Vector3,h:float) -> void:
 shape("tube",STONE,p+UP*h*0.5,Vector3(0.43,h,0.43))
 for y:float in [0.12,h]:
  shape("tube",GOLD,p+UP*y,Vector3(0.56,0.14,0.56))
 shape("orb","#ffed86",p+UP*(h+0.17),Vector3.ONE*0.28)

func tree(p:Vector3,k:float) -> void:
 shape("cone","#643d40",p+UP*1.6*k,Vector3(0.68,3.8,0.68)*k,Vector3(0,0,0.12))
 for i:int in 6:
  var a:float=i*TAU/6
  var d:=Vector3(cos(a),0,sin(a))
  shape("tube","#723e37",p+(d*0.47+UP*1.68)*k,Vector3(0.22,1.95,0.22)*k,Vector3(0,-a,-0.75))
  var crown:Vector3=p+(d*1.01+UP*rng.randf_range(2.15,2.94))*k
  shape("tube","#be3433",crown,Vector3(2.02,0.53,1.74)*k,Vector3(0.08,a,0.13))
  shape("cone","#f35934" if i%2 else "#ff8538",crown+UP*0.61*k,Vector3(2.17,0.92,1.97)*k,Vector3(0,a,0.13))
  shape("rock","#8a5540",p+(d*0.35+UP*0.1)*k,Vector3(0.28,0.98,0.28)*k,Vector3(0,-a,1.15))
 shape("cone","#ff7536",p+UP*3.52*k,Vector3(2.66,1.47,2.45)*k)

func island(p:Vector3,r:float) -> void:
 shape("rock","#587288",p-UP*3.54,Vector3(2*r,7,2*r))
 shape("disc","#c79977",p-UP*0.41,Vector3(2*r,0.78,2*r))
 shape("disc","#95b959",p-UP*0.09,Vector3(2*r,0.18,2*r))
 shape("disc","#eac89e",p-UP*0.05,Vector3(1.64*r,0.14,1.64*r))
 for i:int in 56:
  var a:float=TAU*i/56
  var d:=Vector3(cos(a),0,sin(a))
  if absf(d.x)*r<2.0 or absf(d.z)*r<2.0:
   continue
  var rim:Vector3=p+d*(r-0.24)
  shape("box",STONE,rim,Vector3(0.52,0.32,r*0.107),Vector3(0,-a,0))
  shape("rock","#536884",rim-UP*2.6,Vector3(r*0.21,4.75,r*0.25),Vector3(0,a,0))
  if i%5==0:
   post(rim,0.8)
  if i%9==0:
   tree(rim,0.89)
  for j:int in 6:
   var bud:=rim-d*rng.randf_range(0.32,1.46)+Vector3(rng.randf_range(-0.35,0.35),0,0)
   var size:float=rng.randf_range(0.17,0.52)
   shape("orb","#639853" if j%2 else "#b2c952",bud,Vector3(size,0.42*size,size))
   if j<2:
    shape("tube","#9b78c4",bud+UP*0.15,Vector3(0.045,0.29,0.045))
    shape("orb","#dfacff",bud+UP*0.31,Vector3(0.26,0.15,0.26))
 for i:int in 84:
  var a:float=rng.randf()*TAU
  var v:float=rng.randf_range(0.8,r*0.81)
  shape("box","#f2cfa3" if i%2 else "#e4bd94",p+Vector3(v*cos(a),0.021,v*sin(a)),Vector3(0.54,0.006,0.25),Vector3(0,a,0))

func bridge(from:Vector3,to:Vector3) -> void:
 var delta_pos:=to-from
 var yaw:float=atan2(delta_pos.x,delta_pos.z)
 var pitch:float=-atan2(delta_pos.y,Vector2(delta_pos.x,delta_pos.z).length())
 var side:=Vector3(cos(yaw),0,-sin(yaw))
 for j:int in 16:
  var p:Vector3=from.lerp(to,(j+0.5)/16)
  shape("box",STONE if j%2 else "#eac89e",p-UP*0.2,Vector3(3.75,0.46,delta_pos.length()/16+0.02),Vector3(pitch,yaw,0))
  for sign_x:int in [-1,1]:
   var edge:Vector3=p+side*1.76*sign_x
   shape("box","#c08b5d",edge,Vector3(0.24,0.42,delta_pos.length()/16+0.02),Vector3(pitch,yaw,0))
   if j%5==0:
    post(edge,0.64)
func landscape() -> void:
 island(Vector3.ZERO,8.2)
 for p:Vector3 in SHRINES:
  island(p,5.0)
  var shard:=Node3D.new()
  add_child(shard)
  shard.position=p
  shards.append(shard)
  for side:int in [-1,1]:
   shape("cone","#dfacff",UP*0.3*side,Vector3(0.77,0.6,0.77),Vector3(0,0,PI if side<0 else 0.0),shard)
  shape("ring",GOLD,p+UP*0.05,Vector3.ONE*2.7)
 bridge(Vector3(0,0,-6.3),Vector3(0,2,-14))
 bridge(Vector3(0,0,6.3),Vector3(0,-1,12))
 bridge(Vector3(6.3,0,0),Vector3(11,0,0))
 for r:float in [4.0,4.28]:
  shape("ring",GOLD,UP*0.011,Vector3(r*2,0.95,r*2))
 for i:int in 16:
  var a:float=TAU*i/16
  shape("box",GOLD,Vector3(sin(a)*4.46,0.034,cos(a)*4.46),Vector3(0.13,0.02,0.62 if i%4==0 else 0.31),Vector3(0,a,0))
 for side:int in [-1,1]:
  var pillar:=Vector3(side*2.45,0,-6.3)
  shape("box",STONE,pillar+UP*1.52,Vector3(0.68,3.2,0.78))
  for y:float in [0.32,2.75,3.13]:
   shape("box",GOLD,pillar+UP*y,Vector3(0.82,0.16,0.9))
  tree(Vector3(4.55*side,0,-5.37),1.23)
  tree(Vector3(5.54*side,0,5.26),1.02)
  shape("box",SEA,pillar+Vector3(0,1.88,0.46),Vector3(0.84,1.68,0.07))
  shape("ring",GOLD,pillar+Vector3(0,2.08,0.52),Vector3.ONE*0.54,Vector3(PI/2,0,0))
 for j:int in 15:
  var a:float=(j+0.5)*PI/15
  shape("box",STONE if j!=7 else GOLD,Vector3(2.45*cos(a),3.12+2.45*sin(a),-6.3),Vector3(0.52,0.51,0.64),Vector3(0,0,a))
 var core:=Vector3(0,4.35,-5.91)
 for j:int in 3:
  shape("ring",GOLD,core,Vector3.ONE*(2.7+0.36*j),Vector3(0.6+j*0.4,0,j*0.86))
 shape("orb","#ffed86",core,Vector3.ONE*0.6)
 for i:int in 12:
  var a:float=0.68+i*0.45
  shape("orb","#dfacff",core+Vector3(0.38*cos(a),0.46*sin(a),0.86),Vector3.ONE*(0.07+0.17*sin(i*PI/11)))
 for i:int in 44:
  var p:=Vector3(rng.randf_range(-30,30),rng.randf_range(-19,-10),rng.randf_range(-41,24))
  var r:float=rng.randf_range(1.6,4.7)
  if i%3==0:
   shape("rock","#4686a0",p-UP*3,Vector3(r,6,r))
   shape("disc","#84b887",p,Vector3(r,0.25,r))
   post(p,1.4)
  else:
   for j:int in 4:
    shape("orb","#bde9e6",p+Vector3(j*1.46,0,cos(j)),Vector3(r,2.4,r))

func make_hero() -> void:
 add_child(hero)
 hero.add_child(body)
 hero.position=Vector3(0,0,1.4)
 var zero:=Vector3.ZERO
 shape("cone","#fff0cb",UP*0.55,Vector3(0.83,1.05,0.73),zero,body)
 shape("orb","#fff5df",UP*1.03,Vector3.ONE*0.72,zero,body)
 shape("orb",DARK,Vector3(0,1.05,-0.21),Vector3(0.57,0.5,0.42),zero,body)
 shape("tube","#e13523",UP*0.82,Vector3(0.77,0.16,0.78),zero,body)
 shape("box","#ed3224",Vector3(0.28,0.75,0.52),Vector3(0.21,0.08,1.14),Vector3(0.2,0.47,0),body)
 for side:int in [-1,1]:
  shape("orb",LIGHT,Vector3(side*0.11,1.1,-0.41),Vector3.ONE*0.064,zero,body)
  legs.append(shape("tube",DARK,Vector3(0.16*side,0.18,0),Vector3(0.23,0.35,0.23),zero,body))
 for i:int in 5:
  var blade:=Node3D.new()
  add_child(blade)
  swords.append(blade)
  shape("cone",LIGHT,Vector3(0,0,-0.29),Vector3(0.166,0.88,0.15),Vector3(-PI/2,0,0),blade)
  shape("box",GOLD,Vector3(0,0,0.13),Vector3(0.38,0.08,0.095),zero,blade)
  shape("box",DARK,Vector3(0,0,0.25),Vector3(0.08,0.09,0.2),zero,blade)
 for i:int in 40:
  leaves.append(shape("box","#fc6128",Vector3(rng.randf_range(-8,8),rng.randf_range(0.1,4.5),rng.randf_range(-9,9)),Vector3(0.15,0.025,0.12),zero,self))

func _ready() -> void:
 rng.seed=113
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("#52c6d6")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#e5eeff")
 env.ambient_light_energy=0.62
 camera.environment=env
 add_child(camera)
 camera.current=true
 var sun:=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-54,-41,0)
 sun.light_color=Color("#fff2d5")
 sun.light_energy=1.28
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=62
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 add_child(sun)
 landscape()
 batch()
 make_hero()
 make_hud()
 for action:String in ["ui_left","ui_right","ui_up","ui_down"]:
  if not InputMap.has_action(action):
   InputMap.add_action(action)
 update_camera()
 print("SUNREACH_READY")

func update_camera() -> void:
 var span:float=23.0 if near_view else 34.0
 var angle:float=deg_to_rad(57.0)
 var distance:float=32.0
 camera.position=hero.position+Vector3(0,distance*sin(angle),distance*cos(angle))
 camera.rotation.x=-angle
 if ortho:
  camera.set_orthogonal(span,0.1,96)
 else:
  camera.set_perspective(rad_to_deg(2.0*atan(span/(2.0*distance))),0.1,100)

func height_at(p:Vector2) -> float:
 if absf(p.x)<1.62:
  if p.y<-6.3 and p.y>=-14:
   return 2*(-p.y-6.3)/7.7
  if p.y>6.3 and p.y<=12:
   return -(p.y-6.3)/5.7
 if p.length()<=6.95 or (absf(p.y)<1.62 and p.x>=6 and p.x<=11):
  return 0.0
 for q:Vector3 in SHRINES:
  if p.distance_to(Vector2(q.x,q.z))<=4.28:
   return q.y
 return -99.0

func walk(d:Vector2) -> void:
 for step:Vector2 in [Vector2(d.x,0),Vector2(0,d.y)]:
  var p:=Vector2(hero.position.x,hero.position.z)+step
  var y:float=height_at(p)
  if absf(y-hero.position.y)<0.32:
   hero.position=Vector3(p.x,y,p.y)

func _physics_process(dt:float) -> void:
 var dir:Vector2=Input.get_vector("ui_left","ui_right","ui_up","ui_down")+stick
 dir+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
 dir=dir.limit_length()
 if dir.length()>0.06:
  walk(dir*dt*5.4)
  body.rotation.y=lerp_angle(body.rotation.y,atan2(-dir.x,-dir.y),minf(dt*16,1))
  phase+=dt*14*dir.length()
  hint.hide()
 legs[0].position.z=sin(phase)*0.17
 legs[1].position.z=-legs[0].position.z
 body.position.y=absf(sin(phase))*0.075
 update_camera()

func _process(dt:float) -> void:
 time+=dt
 for i:int in swords.size():
  var a:float=(i-2)*0.49+sin(time)*0.09
  swords[i].position=hero.position+Vector3(sin(a)*1.31,0.96+sin(time*3+i)*0.12,-cos(a)*1.31)
  swords[i].rotation.y=-a
 for leaf:Node3D in leaves:
  leaf.position+=Vector3(0.21,-0.7,0.17)*dt
  leaf.rotate_x(dt*2)
  leaf.rotate_y(dt*1.3)
  if leaf.position.y<0:
   leaf.position=Vector3(rng.randf_range(-8,7),4.2,rng.randf_range(-7,6))
 var total:int=0
 for i:int in shards.size():
  var shard:Node3D=shards[i]
  shard.position.y=SHRINES[i].y+1.06+0.14*sin(time*2)
  shard.rotation.y=time
  if shard.visible and hero.position.distance_to(SHRINES[i])<1.35:
   shard.hide()
  if not shard.visible:
   total+=1
 title.text="SUNREACH     •     %d / 3" % total if total<3 else "SUNREACH     •     COMPLETE"
func control(at:Vector2,sz:Vector2,widget:Control) -> void:
 hud.add_child(widget)
 widget.position=at
 widget.size=sz

func make_hud() -> void:
 var layer:=CanvasLayer.new()
 add_child(layer)
 layer.add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
 hud.draw.connect(draw_pad)
 var band:=ColorRect.new()
 band.color=Color("#0a2539dc")
 band.mouse_filter=Control.MOUSE_FILTER_IGNORE
 control(Vector2(10,12),Vector2(196,36),band)
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 title.add_theme_font_size_override("font_size",13)
 title.add_theme_color_override("font_color",Color("#ffdf9a"))
 title.mouse_filter=Control.MOUSE_FILTER_IGNORE
 control(Vector2(10,12),Vector2(196,36),title)
 control(Vector2(214,12),Vector2(103,36),lens)
 control(Vector2(323,12),Vector2(67,36),zoom)
 for b:Button in [lens,zoom]:
  b.focus_mode=Control.FOCUS_NONE
  b.add_theme_font_size_override("font_size",12)
 lens.text="Orthographic"
 zoom.text="Far"
 lens.pressed.connect(func() -> void:
  ortho=not ortho
  lens.text="Orthographic" if ortho else "Perspective"
  update_camera())
 zoom.pressed.connect(func() -> void:
  near_view=not near_view
  zoom.text="Near" if near_view else "Far"
  update_camera())
 hint.text="Drag to move  ·  Find crystals north, east and south"
 hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 hint.add_theme_font_size_override("font_size",13)
 hint.add_theme_color_override("font_outline_color",Color("#13223c"))
 hint.add_theme_constant_override("outline_size",5)
 hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
 control(Vector2(0,653),Vector2(400,45),hint)

func draw_pad() -> void:
 if finger!=-1:
  hud.draw_circle(anchor,43,Color("#0f2c4755"))
  hud.draw_arc(anchor,43,0,TAU,40,Color("#ffffffaa"),1.6,true)
  hud.draw_circle(anchor+stick*38,17,Color("#ffde93dc"))

func pointer(id:int,p:Vector2,down:bool) -> void:
 if down and finger==-1 and p.y>55:
  finger=id
  anchor=p
 elif not down and id==finger:
  finger=-1
  stick=Vector2.ZERO
 hud.queue_redraw()

func _input(event:InputEvent) -> void:
 if event is InputEventScreenTouch:
  pointer(event.index,event.position,event.pressed)
 elif event is InputEventScreenDrag and finger==event.index:
  stick=((event.position-anchor)/38).limit_length()
  hud.queue_redraw()
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  pointer(-2,event.position,event.pressed)
 elif event is InputEventMouseMotion and finger==-2:
  stick=((event.position-anchor)/38).limit_length()
  hud.queue_redraw()

func _notification(what:int) -> void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  finger=-1
  stick=Vector2.ZERO
  hud.queue_redraw()
