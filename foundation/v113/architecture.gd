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
func path(side:int) -> void:
 for i:int in 10:
  var y:float=minf(i*0.14,0.84)
  var bend:float=sin(i*PI/9.0)*(0.81 if side>0 else -0.38)
  var p:=Vector3(bend,y,side*(8.0+i*0.51))
  var w:float=5.0+0.34*sin(i*0.74)
  var split:float=0.45*sin(i*2.3)
  for part:int in [-1,1]:
   var width:float=w*0.5-part*split
   shape("box",STONE,p+Vector3(split+part*width*0.5,-0.36,0),Vector3(width-0.023,0.72,0.506))
  for bank:int in [-1,1]:
   var edge:=p+Vector3(bank*(2.48+0.27*sin(i*0.87)),0,0)
   var drop:float=2.25+0.94*sin(i*1.61+side)
   shape("rock","#477987",edge-UP*drop*0.5,Vector3(1.15,drop,1.1),Vector3(0,0,-bank*0.14))
   for j:int in 4:
    var spot:=edge+Vector3(0.23*cos(j*2.4),0,0.28*sin(j*2.4))
    shape("orb","#85a74c" if j%2 else "#619753",spot,Vector3(0.76,0.45+0.23*cos(i+j),0.58))
    if j==2:
     shape("orb","#ff6744",spot+UP*0.25,Vector3(0.19,0.16,0.21))
  if i%3==0:
   for x:int in [-2,2]:
    post(p+Vector3(x,0,0),0.7)
func landscape() -> void:
 shape("disc","#b49175",Vector3(0,-0.46,0),Vector3(18,0.84,18))
 shape("disc","#a6bc58",Vector3(0,-0.14,0),Vector3(18.2,0.27,18.2))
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
   if p.length()>6.6:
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
   path(side)
  else:
   bridges()
  tree(Vector3(5.27*side,0,-6.65),1.13)
 gate(Vector3(0,0.84,-11.5))
 for j:int in 17:
  var a:float=PI*(0.32+1.36*j/16)
  var width:float=0.05+0.31*sin(PI*j/16)
  shape("orb",GOLD,Vector3(-1.3+0.72*cos(a),0.046,3+0.72*sin(a)),Vector3(width,0.038,0.28),Vector3(0,-a,0))
 gardens()
 # Broken outer ledges and moss stay beyond the playable inner disk.
 for j:int in 19:
  var a:float=0.51+j*2.4
  var d:=Vector3(cos(a),0,sin(a))
  if absf(d.x)<0.37:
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
   shape("box","#98583c" if i%2 else "#b67045",p-UP*0.135,Vector3(2.16,0.27,0.485))
   for edge:int in [-1,1]:
    var foot:=p+Vector3(edge*1.01,0,0)
    shape("box",GOLD,foot,Vector3(0.12,0.085,0.5))
    if i%3==0:
     post(foot,0.51)
    shape("box",SEA,foot-UP*0.34,Vector3(0.25,0.44,0.52))
 var top:=Vector3(0,preload("res://route.gd").TOP,16)
 shape("rock","#477987",top-UP*3.52,Vector3(8.8,6.1,6.4))
 shape("box",SEA,top-UP*0.4,Vector3(7.25,0.45,5.05))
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
