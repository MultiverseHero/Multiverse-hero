extends "res://mesh_factory.gd"
func gem(p:Vector3,k:float,tint:String) -> void:
 for side:int in [-1,1]:
  shape("cone",tint,p+UP*k*0.31*side,Vector3(0.62,0.64,0.62)*k,Vector3(0,0,0 if side==1 else PI))
func tree(p:Vector3,k:float) -> void:
 shape("cone","#643d40",p+UP*1.6*k,Vector3(0.68,3.8,0.68)*k,Vector3(0,0,0.12))
 for i:int in 6:
  var a:float=i*TAU/6
  var d:=Vector3(cos(a),0,sin(a))
  shape("tube","#723e37",p+(d*0.47+UP*1.68)*k,Vector3(0.22,1.95,0.22)*k,Vector3(0,-a,-0.75))
  var crown:Vector3=p+(d*1.01+UP*rng.randf_range(2.15,2.94))*k
  for j:int in 13:
   var b:float=j*TAU/13
   var pos:=crown+Vector3(cos(b)*0.74,rng.randf_range(-0.27,0.43),sin(b)*0.7)*k
   shape("orb","#c73142",pos,Vector3(1.38,0.84,1.19)*k)
   shape("orb","#f35934" if j%3 else "#ff893c",pos+UP*0.28*k,Vector3(1.31,0.65,1.13)*k)
  shape("rock","#8a5540",p+(d*0.35+UP*0.1)*k,Vector3(0.28,0.98,0.28)*k,Vector3(0,-a,1.15))
 shape("orb","#ff7536",p+UP*3.52*k,Vector3(2.66,1.47,2.45)*k)

func gardens() -> void:
 for i:int in 64:
  var a:float=TAU*i/64
  var d:=Vector3(cos(a),0,sin(a))
  var rim:=d*8.86
  shape("rock","#477987",rim-UP*3.6,Vector3(1.38,6.9,1.42),Vector3(0,-a,-0.16))
  if absf(rim.x)<2.45:
   continue
  shape("box",STONE,rim,Vector3(0.5,0.46,0.85),Vector3(0,-a,0))
  if i%6==0:
   post(rim,1.1)
   shape("ring",GOLD,rim+UP*1.27,Vector3.ONE*0.85,Vector3(1.1,0,a))
  if i%5==0:
   shape("rock","#ae9582",rim-d*0.84,Vector3(1.03,1.38,1.18),Vector3(0.4,a,0.36))
   gem(rim-d*1.21+UP*0.72,0.85,LIGHT if i%2 else "#dfacff")
  for j:int in 15:
   var bud:=rim-d*rng.randf_range(0.36,1.55)+Vector3(0.34*sin(a),0,-0.34*cos(a))*rng.randf_range(-1,1)
   shape("orb","#619753" if j%2 else "#b3ce51",bud,Vector3(0.32,0.68,0.32)*rng.randf_range(0.4,1.1),Vector3(0.45,a,j*0.62))
   if j%3==0:
    shape("orb","#fff3bd" if j%2 else "#ff6744",bud+UP*0.29,Vector3(0.14,0.12,0.14))
 for i:int in 11:
  var p:=Vector3((-1 if i%2 else 1)*rng.randf_range(5,12),-11,rng.randf_range(-29,14))
  var r:float=rng.randf_range(0.48,1.47)
  shape("rock","#499bab",p-UP*2*r,Vector3(2,4,2)*r)
  shape("disc","#85c997",p,Vector3(2.02,0.16,2.02)*r)
  if i%3==0:
   post(p,1.0)
  for j:int in 6:
   var a:float=j*TAU/6
   shape("rock","#478c9b",p+Vector3(cos(a),-0.97,sin(a))*r*0.84,Vector3(0.68,2.07,0.57)*r)
   shape("orb","#60ad86",p+Vector3(cos(a),0.06,sin(a))*r*0.78,Vector3(0.55,0.35,0.63)*r)
