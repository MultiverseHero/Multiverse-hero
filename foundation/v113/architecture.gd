extends "res://gardens.gd"
func gate(p:Vector3) -> void:
 for side:int in [-1,1]:
  var foot:=p+Vector3(side*3,0,0)
  shape("tube",STONE,foot+UP*1.45,Vector3(1,3,1))
  for y:float in [0.25,2.7]:
   shape("tube",GOLD,foot+UP*y,Vector3(1.21,0.23,1.21))
  shape("box",SEA,foot+Vector3(-side*0.75,1.6,0.45),Vector3(0.76,1.85,0.08))
  shape("ring",GOLD,foot+Vector3(-side*0.75,1.75,0.52),Vector3.ONE*0.52,Vector3(PI/2,0,0))
 var c:=p+UP*2.9
 for i:int in 17:
  var a:float=(i+0.5)*PI/17
  var d:=Vector3(cos(a),sin(a),0)
  shape("box",STONE if i%3 else "#e9bc94",c+d*3,Vector3(0.81,0.565,0.82),Vector3(0,0,a))
  shape("box",GOLD,c+d*2.58,Vector3(0.16,0.51,0.89),Vector3(0,0,a))
  if i%2==0:
   shape("cone",GOLD,c+d*3.76,Vector3(0.35,1.08,0.35),Vector3(0,0,a-PI/2))
 for sign_x:int in [-1,1]:
  shape("ring",GOLD,c+UP*0.91,Vector3(5.33,2.35,2.74),Vector3(0.65,sign_x*0.42,0))
 for i:int in 5:
  var star:=c+Vector3((i-2)*0.86,0.68-absf(i-2)*0.34,0.65)
  shape("tube",GOLD,star+UP*0.92,Vector3(0.04,1.84,0.04))
  if i!=2:
   gem(star,0.42,"#ffed86")
  else:
   for j:int in 23:
    var angle:float=PI*(0.29+1.42*j/22)
    var arc:=Vector3(cos(angle),sin(angle)*0.63,-sin(angle)*0.78)
    var thick:float=0.075+0.36*sin(j*PI/22)
    shape("orb","#9856e3",star+arc*0.67,Vector3.ONE*thick)
    shape("orb","#dfacff",star+arc*0.59+UP*0.094,Vector3.ONE*thick*0.6)
   gem(star+Vector3(0.38,0.35,-0.18),0.32,LIGHT)
const GATE_Y:=preload("res://route.gd").GATE_Y
func cliff() -> void:
 shape("box",STONE,Vector3(0,-0.21,-7.25),Vector3(5.25,0.42,1.55))
 shape("box","#477987",Vector3(0,-2.45,-10.25),Vector3(6.4,4.9,4.5))
 for row:int in int(GATE_Y*2):
  var split:bool=row%2==1
  var cursor:float=-3.2
  for col:int in (6 if split else 5):
   var width:float=0.64 if split and (col==0 or col==5) else 1.28
   shape("box",STONE if (row+col)%3 else "#e6bd98",Vector3(cursor+width*0.5,0.25+row*0.5,-10.25),Vector3(width,0.5,4.5))
   cursor+=width
 for edge:int in [-1,1]:
  post(Vector3(edge*2.86,GATE_Y,-8.29),0.82)
  for i:int in 7:
   shape("orb","#548851",Vector3(edge*(2.7+0.13*sin(i)),GATE_Y-i*0.22,-7.94),Vector3(0.41,0.47,0.29))
func landscape() -> void:
 shape("disc","#b49175",Vector3(0,-0.46,0),Vector3(18,0.84,18))
 shape("disc","#a6bc58",Vector3(0,-0.14,0),Vector3(18.2,0.27,18.2))
 shape("disc","#b49175",Vector3(0,-0.038,0),Vector3(14.95,0.08,14.95))
 for z:int in range(-9,10):
  var start_x:float=-9.0+rng.randf()
  while start_x<8.0:
   var w:float=rng.randf_range(0.93,1.98)
   var p:=Vector3(start_x+w*0.5,0,z*0.94)
   start_x+=w
   if p.length()>7.95:
    continue
   var shade:String=[STONE,"#e6bd98","#e9c8a7","#e9c19f"][rng.randi_range(0,3)]
   var chip:float=rng.randf_range(0.035,0.16)
   shape("box",shade,p-UP*0.11,Vector3(w-0.025,0.24,0.917-chip))
   shape("box",shade,p-UP*0.116,Vector3(w-chip,0.24,0.917))
   if p.length()>6.6 and (p.x>0 or absf(p.z)>5.1):
    for i:int in 5:
     var sprig:=p+Vector3(rng.randf_range(-0.39,0.39),0.04,0.46)
     shape("orb","#85a74c",sprig,Vector3(0.22,0.11,0.13))
     if i==1:
      shape("orb","#ff6744",sprig+UP*0.08,Vector3(0.18,0.05,0.14))
 shape("ring",GOLD,UP*0.035,Vector3(10,0.09,10))
 for i:int in 12:
  var a:float=i*TAU/12
  var d:=Vector3(cos(a),0,sin(a))
  shape("disc",GOLD,d*4.85+UP*0.031,Vector3(0.51,0.032,0.51))
  shape("disc",SEA,d*4.85+UP*0.052,Vector3(0.33,0.018,0.33))
  shape("box",GOLD,d*5.39+UP*0.027,Vector3(0.41,0.01,0.41),Vector3(0,PI/4-a,0))
 for side:int in [-1,1]:
  if side<0:
   cliff()
  else:
   bridges()
  tree(Vector3(5.27*side,0,-6.65),1.13)
 gate(Vector3(0,GATE_Y,-11.5))
 for j:int in 17:
  var a:float=PI*(0.32+1.36*j/16)
  var width:float=0.05+0.31*sin(PI*j/16)
  shape("orb",GOLD,Vector3(-1.3+0.72*cos(a),0.046,3+0.72*sin(a)),Vector3(width,0.038,0.28),Vector3(0,-a,0))
 gardens()
 terrace(Vector3(-8.2,0,0),false)
 terrace(Vector3(0,2,23),true)
 east_garden()
 sky_path()
 # Broken outer ledges and moss stay beyond the playable inner disk.
 for j:int in 19:
  var a:float=0.51+j*2.4
  var d:=Vector3(cos(a),0,sin(a))
  if (d.x<0 and absf(d.z)<0.68) or absf(d.x)<0.37 or (d.x>0 and absf(d.z)<0.5):
   continue
  var ledge:=d*(9.0+0.51*sin(j*3.7))
  var h:float=2.9+1.16*cos(a*4.0)
  shape("rock","#597d83",ledge-UP*(h*0.5+0.31),Vector3(1.84,h,2.26),Vector3(0,-a,-0.25))
  for n:int in 6:
   shape("orb","#548851",ledge-UP*0.31+d*0.55+Vector3(0.48*sin(n),0,0.42*cos(n)),Vector3(0.75,0.5,0.65))

func bridges() -> void:
 shape("box",STONE,Vector3(0,-0.2,7.5),Vector3(5.55,0.4,2.02))
 for side:int in [-1,1]:
  var x:float=side*preload("res://route.gd").LANE
  for i:int in 10:
   var z:float=8.75+i*0.5
   var y:float=preload("res://route.gd").height(Vector2(x,z))
   var p:=Vector3(x,y,z)
   shape("box","#98583c" if i%2 else "#b67045",p-UP*0.135,Vector3(2.16,0.27,0.502))
   for edge:int in [-1,1]:
    var foot:=p+Vector3(edge*1.01,0,0)
    shape("box",GOLD,foot,Vector3(0.12,0.085,0.5))
    if i%3==0:
     post(foot,0.51)
    shape("box",SEA,foot-UP*0.34,Vector3(0.25,0.44,0.52))
 var top:=Vector3(0,preload("res://route.gd").TOP,16)
 shape("rock","#477987",top-UP*3.52,Vector3(8.8,6.1,6.4))
 shape("box",SEA,top-UP*0.4,Vector3(7.25,0.45,5.05))
 shape("box","#b49175",top-UP*0.08,Vector3(7.18,0.14,4.99))
 for i:int in 5:
  for j:int in 6:
   shape("box",STONE,top+Vector3((j-2.5)*1.2,-0.15,i-2),Vector3(1.18,0.3,0.98))
 shape("ring",GOLD,top+UP*0.025,Vector3(3.86,0.11,3.86))
 for side:int in [-1,1]:
  for i:int in 5:
   var p:=top+Vector3(3.53*side,0,i-2)
   if i%2==0:
    post(p,0.66)
   else:
    gem(p+UP*0.38,0.67,LIGHT)

func east_garden() -> void:
 var c:=Vector3(13,0,0)
 shape("rock","#477987",c-UP*3.31,Vector3(11,6.4,11))
 shape("disc","#8aaf52",c-UP*0.16,Vector3(10.55,0.29,10.55))
 shape("disc",STONE,c-UP*0.08,Vector3(9.24,0.17,9.24))
 shape("ring",GOLD,c+UP*0.02,Vector3(6.2,0.12,6.2))
 for side:int in [-1,1]:
  for i:int in 10:
   var p:=Vector3(5.95+0.49*i,0,side*2.1)
   shape("box",STONE,p-UP*0.19,Vector3(0.495,0.46,2.34))
   for bank:int in [-1,1]:
    var edge:=p+Vector3(0,0,bank*1.1)
    shape("box",GOLD,edge+UP*0.05,Vector3(0.5,0.06,0.11))
    if i==2 or i==7:
     post(edge,0.55)
 for i:int in 38:
  var a:float=i*TAU/38
  var d:=Vector3(cos(a),0,sin(a))
  var rim:=c+d*5.02
  shape("rock","#477987",rim-UP*2.9,Vector3(1.4,5.4,1.32),Vector3(0,-a,-0.23))
  if (d.x<0 and absf(d.z)<0.77) or (d.z<0 and absf(d.x)<0.24):
   continue
  shape("box",STONE,rim,Vector3(0.43,0.38,0.81),Vector3(0,-a,0))
  if i%4==0:
   post(rim,0.92)
  for j:int in 7:
   var bud:=rim-d*0.4+Vector3(sin(j),0,cos(j))*0.22
   shape("orb","#619753" if j%2 else "#b3ce51",bud,Vector3(0.39,0.65,0.36),Vector3(0.4,a,0.6*j))
  if i%3==0:
   gem(rim+UP*0.53,0.68,"#dfacff")
 tree(c+Vector3(3.69,0,-3.19),0.76)

const SkyRoute:=preload("res://route.gd")
func sky_path() -> void:
 for slot:int in SkyRoute.ISLES.size():
  var point:Vector2=SkyRoute.ISLES[slot]
  var c:=Vector3(point.x,SkyRoute.RISE[slot],point.y)
  var w:float=SkyRoute.WIDTH[slot]/1.96
  if SkyRoute.RISE[slot]>0:
   shape("disc",STONE,c-UP*0.81,Vector3(3.88*w,1.56,3.88*w))
   shape("ring",GOLD,c-UP*0.32,Vector3(4.02*w,0.15,4.02*w))
  shape("cone","#416782",c-UP*2.15,Vector3(3.85*w,4.0,3.85*w),Vector3(PI,0,0))
  shape("disc","#648b56",c-UP*0.2,Vector3(3.94*w,0.36,3.94*w))
  shape("disc",STONE,c-UP*0.09,Vector3(3.64*w,0.18,3.64*w))
  shape("ring",GOLD,c+UP*0.012,Vector3(2.76*w,0.08,2.76*w))
  for index:int in range(-3,4):
   var angle:float=index*0.24
   var railing:=c+Vector3(-cos(angle),0,sin(angle))*1.73*w
   shape("box",GOLD,railing+UP*0.42,Vector3(0.09,0.10,0.44),Vector3(0,angle,0))
   if absi(index)==3 or index==0:
    post(railing,0.55)
  for n:int in 12:
   var a:=TAU*n/12.0
   var rim:=Vector3(cos(a),0,sin(a))
   shape("rock","#527e88",c+rim*1.58*w-UP*0.72,Vector3(0.76,1.32,0.73),Vector3(0,-a,-0.29))
   if absf(rim.x)>0.8:
    shape("orb","#96bd56",c+rim*1.71*w,Vector3(0.52,0.33,0.6))
    if n%2==0:
     gem(c+rim*1.66*w+UP*0.28,0.55,"#74f6ff")

func terrace(c:Vector3,south:bool) -> void:
 shape("rock","#426c80",c-UP*3.65,Vector3(13.7,6.4,13.7))
 shape("disc","#91b558",c-UP*0.23,Vector3(12.9,0.38,12.9))
 shape("disc",STONE,c-UP*0.088,Vector3(11.94,0.18,11.94))
 for tile:int in range(-5,6):
  for lane:int in range(-4,5):
   var local:=Vector3(lane*1.25,0,tile*0.96)
   var at:=c+local
   if local.length()>5.39 or (not south and Vector2(at.x,at.z).length()<8.3) or (south and at.z<18.58):
    continue
   shape("box",STONE if (tile+lane)%3 else "#e9c8a7",at-UP*0.098,Vector3(1.24,0.21,0.95))
 var seal:=c if south else c+Vector3.LEFT*1.55
 shape("ring",GOLD,seal+UP*0.026,Vector3.ONE*(6.6 if south else 4.9))
 for j:int in 48:
  var angle:=TAU*j/48
  var normal:=Vector3(cos(angle),0,sin(angle))
  var rim:=c+normal*6.1
  if (south and (normal.z< -0.76 or normal.z>0.85)) or (not south and normal.x>0.21):
   continue
  shape("rock","#54828a",rim-UP*2.34,Vector3(1.28,4.38,1.24),Vector3(0,-angle,-0.14))
  shape("box",STONE,rim,Vector3(0.41,0.44,0.79),Vector3(0,-angle,0))
  if j%6==0:
   post(rim,0.92)
  elif j%4==0:
   gem(rim+UP*0.32,0.74,"#84ecff" if south else "#c890f6")
  else:
   shape("orb","#8bb655",rim-normal*0.21,Vector3(0.66,0.48,0.71))
   shape("orb","#ff904f",rim+UP*0.25-normal*0.22,Vector3(0.17,0.17,0.17))
 if south:
  for i:int in 8:
   var angle:=TAU*i/8
   shape("box",GOLD,c+Vector3(cos(angle)*2.8,0.03,sin(angle)*2.8),Vector3(0.65,0.04,0.18),Vector3(0,-angle,0))
  shape("disc",SEA,c+UP*0.02,Vector3(1.84,0.04,1.84))
  shape("ring",GOLD,c+UP*0.06,Vector3(2.2,0.12,2.2))

func ridge_quad(mesh:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color) -> void:
 var normal:Vector3=(b-a).cross(c-a).normalized()
 for pt:Vector3 in [a,c,b,c,d,b]:
  mesh.set_color(tint)
  mesh.set_normal(normal)
  mesh.add_vertex(pt)

func suncrest() -> void:
 var path_mesh:=SurfaceTool.new()
 path_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var land:=SurfaceTool.new()
 land.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i:int in range(27,60):
  var z:=float(i)
  var edge:=SkyRoute.ridge(z)
  var end:=SkyRoute.ridge(z+1)
  var h:=SkyRoute.ridge_y(z)
  var next:=SkyRoute.ridge_y(z+1)
  var a:=Vector3(edge.x,h,z)
  var b:=Vector3(end.x,next,z+1)
  var c:=Vector3(edge.y,h,z)
  var d:=Vector3(end.y,next,z+1)
  ridge_quad(land,a,b,c,d,Color("#93b763").lerp(Color("#b9ce70"),0.5+0.45*sin(z*0.48)))
  ridge_quad(land,a,a-UP*6,b,b-UP*6,Color("#547881"))
  ridge_quad(land,c,d,c-UP*6,d-UP*6,Color("#476576"))
  if i==59:
   ridge_quad(land,b,b-UP*6,d,d-UP*6,Color("#547881"))
  for side:int in [-1,1]:
   var rim:Vector3=a if side<0 else c
   shape("rock","#496778",rim-UP*3.15,Vector3(1.18,6.1,1.8),Vector3(0,z,side*0.09))
   for k:int in 3:
    var sprig:=rim+Vector3(-side*rng.randf_range(0.12,0.75),0.07,rng.randf_range(0,0.53))
    shape("orb","#6a9e53" if k==0 else "#b8cc59",sprig,Vector3(0.46,0.31,0.5))
    if k==1:
     shape("orb","#fff4ae" if i%2 else "#ff7049",sprig+UP*0.15,Vector3.ONE*0.16)
   if i%5==0:
    gem(rim+UP*0.18,0.83,"#84ecff" if side==1 else "#c890f6")
   var x:float=side*SkyRoute.trail(z)
   var x2:float=side*SkyRoute.trail(z+1)
   if side==1 and x==0 and x2==0:
    continue
   var u:=Vector3(x,h+0.033+(side+1)*0.008,z)
   var v:=Vector3(x2,next+0.033+(side+1)*0.008,z+1)
   var w:=Vector3.RIGHT*1.42
   ridge_quad(path_mesh,u-w,v-w,u+w,v+w,Color("#edcfa4") if i%3 else Color("#eac89d"))
   if i%4==0:
    post(u+w*side*1.18,0.63)
 for col:int in range(-4,5):
  var tip:=Vector3(col*0.82,4,59.85+0.14*cos(col))
  shape("rock","#527982",tip-UP*(3.35+0.28*sin(col)),Vector3(1.55,6.3+0.6*sin(col),1.66),Vector3(0,col,0.04*col))
  shape("orb","#90b54e",tip,Vector3(1.1,0.51,0.85))
  shape("orb","#ffae59",tip+UP*0.22,Vector3.ONE*0.21)
 for n:int in 108:
  var zz:=rng.randf_range(37,57)
  var xx:float=SkyRoute.trail(zz)+rng.randf_range(1.5,2.45)
  if n%2==0:
   xx=-xx
  var bounds:=SkyRoute.ridge(zz)
  if xx>bounds.x+0.15 and xx<bounds.y-0.15:
   var sprout:=Vector3(xx,4.025,zz)
   shape("orb","#87a84b",sprout,Vector3(0.36,0.125,0.31))
   if n%3==0:
    shape("orb","#ffdb93",sprout+UP*0.08,Vector3.ONE*0.12)
 var paving:=ShaderMaterial.new()
 paving.shader=preload("res://ivory.gdshader")
 paving.set_shader_parameter("base_color",Color(STONE))
 paving.set_shader_parameter("trail",true)
 path_mesh.set_material(paving)
 var trail_instance:=MeshInstance3D.new()
 trail_instance.mesh=path_mesh.commit()
 add_child(trail_instance)
 var mat:=ShaderMaterial.new()
 mat.shader=preload("res://ivory.gdshader")
 mat.set_shader_parameter("meadow",true)
 land.set_material(mat)
 var ridge_mesh:=MeshInstance3D.new()
 ridge_mesh.mesh=land.commit()
 add_child(ridge_mesh)
 for p:Vector3 in [Vector3(-9,4,41),Vector3(9,4,46),Vector3(-6,4,51)]:
  tree(p,0.87)
 for i:int in 9:
  var angle:float=i*2.4
  var stone:=Vector3(1.8*cos(angle),4,44+3.3*sin(angle))
  shape("rock","#a58c72",stone,Vector3(1.5,1.0+0.6*cos(angle),1.33),Vector3(0,angle,0.23))
  gem(stone+UP*0.48,1.2,"#dfacff")
 var shrine:=Vector3(0,4.07,57)
 shape("disc",STONE,shrine-UP*0.08,Vector3(5.6,0.17,5.6))
 shape("ring",GOLD,shrine+UP*0.035,Vector3(4.9,0.09,4.9))
 for side:int in [-1,1]:
  post(shrine+Vector3(side*2.25,0,0.9),1.64)
