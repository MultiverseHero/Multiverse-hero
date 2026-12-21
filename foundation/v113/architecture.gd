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
# Low terraces share the same footprints as the movement surface.
func garden_floor(c:Vector3,r:float,layer:float,grass:String) -> void:
 var span:=2.0*r
 shape("rock","#426c80",c-UP*3.29,Vector3(span,6.0,span))
 shape("disc","#54828a",c-UP*0.51,Vector3(span,0.85,span))
 shape("disc",grass,c+UP*(layer-0.11),Vector3(span,0.22,span))
 for j:int in 16:
  var a:=TAU*j/16
  var normal:=Vector3(cos(a),0,sin(a))
  var edge:=c+normal*(r-0.28)
  var outer:=edge+normal*0.5
  if SkyRoute.height(Vector2(outer.x,outer.z))>=0:continue
  shape("rock","#477987",edge-UP*2.6,Vector3(1.5,4.65,1.75),Vector3(0,-a,-0.12))
  if j%2==0:
   shape("orb","#619753",edge+UP*0.08,Vector3(0.81,0.52,0.78))
   for k:int in 3:
    shape("orb","#ffcd76" if k==0 else "#fff3bd",edge+Vector3(sin(k*2)*0.23,0.33,cos(k*2)*0.23),Vector3(0.16,0.14,0.16))

func avenue(points:Array[Vector2],width:float) -> void:
 for i:int in range(1,points.size()):
  var a:=points[i-1]
  var b:=points[i]
  var mid:Vector2=(a+b)*0.5
  var angle:float=-(b-a).angle()
  shape("box",STONE,Vector3(mid.x,-0.052+0.002*i,mid.y),Vector3(a.distance_to(b)+0.18,0.16,width),Vector3(0,angle,0))
  if i<points.size()-1:
   shape("disc",STONE,Vector3(b.x,0.021,b.y),Vector3(width,0.04,width))

func inlay(c:Vector3,r:float,tint:String) -> void:
 shape("disc",STONE,c-UP*0.024,Vector3(r*2,0.14,r*2))
 shape("ring",GOLD,c+UP*0.052,Vector3(r*1.84,0.052,r*1.84))
 shape("disc",tint,c+UP*0.053,Vector3(r*0.67,0.012,r*0.67))
 for j:int in 4:
  var angle:=PI*0.5*j
  shape("box",GOLD,c+Vector3(cos(angle)*r*0.62,0.057,sin(angle)*r*0.62),Vector3(r*0.25,0.012,r*0.25),Vector3(0,PI/4,0))

func landscape() -> void:
 garden_floor(Vector3.ZERO,SkyRoute.COURT_RADIUS,0.0,"#9db965")
 garden_floor(Vector3(-8.2,0,0),6.42,-0.01,"#8db668")
 garden_floor(Vector3(SkyRoute.GROVE.x,0,SkyRoute.GROVE.y),SkyRoute.GROVE_RADIUS,0.006,"#7cac70")
 avenue([Vector2(0,-7.7),Vector2(0,0),Vector2(0,7.55)],3.4)
 avenue([Vector2(-18,1),Vector2(-11,2),Vector2(-6,-0.4),Vector2(0,0),Vector2(6.5,-2.1)],2.45)
 avenue([Vector2(-3.35,3.25),Vector2(-1.4,1.2)],1.85)
 inlay(Vector3.ZERO,3.1,SEA)
 inlay(Vector3(-18,0,1),1.9,"#594681")
 for side:int in [-1,1]:
  tree(Vector3(5.27*side,0,-6.65),0.95)
  post(Vector3(2.12*side,0,-6.1),1.05)
  post(Vector3(2.2*side,0,6.8),0.7)
  gem(Vector3(-18,0.94,1+side*2.4),1.25,"#c890f6")
 tree(Vector3(-13.8,0,-4.1),1.16)
 tree(Vector3(-19,0,5.25),0.75)
 tree(Vector3(-7.3,0,5.47),0.68)
 cliff()
 gate(Vector3(0,GATE_Y,-11.5))
 bridges()
 terrace(Vector3(0,2,23),true)
 east_garden()
 sky_path()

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
 garden_floor(Vector3(13,0,0),SkyRoute.EAST_RADIUS,0.007,"#a7bc69")
 garden_floor(Vector3(SkyRoute.CROWN.x,0,SkyRoute.CROWN.y),SkyRoute.CROWN_RADIUS,-0.006,"#c5ac66")
 for side:int in [-1,1]:
  var p:=Vector3(8.125,0,side*2.1)
  shape("box",STONE,p-UP*0.14,Vector3(4.65,0.36,2.34))
  for bank:int in [-1,1]:
   var edge:=p+Vector3(0,0,bank*1.1)
   shape("box",GOLD,edge+UP*0.05,Vector3(4.65,0.06,0.11))
   post(edge+Vector3(0.9,0,0),0.55)
  avenue([Vector2(10.15,side*2.1),Vector2(13,0)],1.92)
  post(Vector3(13+side*1.55,0,-4.55),0.73)
  post(Vector3(20,0,1.8+side*2.9),1.48)
  gem(Vector3(26.8,0.86,1.8+side*2.35),1.25,LIGHT)
 avenue([Vector2(13,-4.94),Vector2(13,0),Vector2(17,1.8),Vector2(23,1.8)],2.45)
 inlay(Vector3(23,0,1.8),3.74,"#943f47")
 tree(Vector3(23.7,0,-3.45),0.98)
 tree(Vector3(19.8,0,6.6),0.78)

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

func terrace(c:Vector3,_south:bool) -> void:
 garden_floor(c,6.42,0.0,"#8db668")
 shape("box",STONE,c-UP*0.05,Vector3(3.58,0.16,9.3))
 inlay(c,2.42,SEA)
 for side:int in [-1,1]:
  tree(c+Vector3(side*4.66,0,-1.6),0.72)
  post(c+Vector3(side*2.3,0,3.55),0.88)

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
   for k:int in 2:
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
 for n:int in 36:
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
 for i:int in 4:
  var angle:float=i*PI/2
  var stone:=Vector3(2.25*cos(angle),4,45+2.9*sin(angle))
  shape("rock","#a58c72",stone,Vector3(1.5,1.0+0.6*cos(angle),1.33),Vector3(0,angle,0.23))
  gem(stone+UP*0.48,1.2,"#dfacff")
 var shrine:=Vector3(0,4.07,57)
 shape("disc",STONE,shrine-UP*0.08,Vector3(5.6,0.17,5.6))
 shape("ring",GOLD,shrine+UP*0.035,Vector3(4.9,0.09,4.9))
 for side:int in [-1,1]:
  post(shrine+Vector3(side*2.25,0,0.9),1.64)
