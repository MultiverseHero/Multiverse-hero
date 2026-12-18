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
  shape("ring",GOLD,c+UP*0.91,Vector3(5.33,0.88,2.15),Vector3(1.22,0,sign_x*0.45))
 for i:int in 5:
  var star:=c+Vector3((i-2)*0.86,0.68-absf(i-2)*0.34,0.65)
  shape("tube",GOLD,star+UP*0.92,Vector3(0.04,1.84,0.04))
  gem(star,0.85 if i==2 else 0.38,"#dfacff" if i==2 else "#ffed86")
func path(side:int) -> void:
 for i:int in 10:
  var y:float=minf(i*0.14,0.84)
  var p:=Vector3(0,y,side*(8.0+i*0.51))
  shape("box",STONE,p-UP*0.36,Vector3(5,0.72,0.52))
  if i%3==0:
   for x:int in [-2,2]:
    post(p+Vector3(x,0,0),0.7)
func landscape() -> void:
 shape("disc","#b49175",Vector3(0,-0.46,0),Vector3(18,0.84,18))
 shape("disc","#a6bc58",Vector3(0,-0.14,0),Vector3(18.2,0.27,18.2))
 for z:int in range(-9,10):
  for x:int in range(-6,7):
   var p:=Vector3(x*1.46+(z%2)*0.73,0,z*0.94)
   if p.length()<7.9:
    var shade:String=[STONE,"#f0cca2","#f2d2ad","#efd0a6"][rng.randi_range(0,3)]
    shape("box",shade,p-UP*0.11,Vector3(1.435,0.24,0.915))
 shape("ring",GOLD,UP*0.025,Vector3(10,0.05,10))
 for i:int in 12:
  var a:float=i*TAU/12
  var d:=Vector3(cos(a),0,sin(a))
  shape("disc",GOLD,d*4.85+UP*0.031,Vector3(0.51,0.032,0.51))
  shape("disc",SEA,d*4.85+UP*0.052,Vector3(0.33,0.018,0.33))
  shape("box",GOLD,d*5.39+UP*0.027,Vector3(0.41,0.01,0.41),Vector3(0,PI/4-a,0))
 for side:int in [-1,1]:
  path(side)
  tree(Vector3(5.2*side,0,-6.38),1.25)
 gate(Vector3(0,0.84,-11.5))
 for j:int in 17:
  var a:float=PI*(0.32+1.36*j/16)
  var width:float=0.05+0.31*sin(PI*j/16)
  shape("orb",GOLD,Vector3(-1.3+0.72*cos(a),0.046,3+0.72*sin(a)),Vector3(width,0.038,0.28),Vector3(0,-a,0))
 gardens()
