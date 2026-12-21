extends SceneTree
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 const Lab:=preload("res://training.gd")
 var g:=Lab.new()
 root.add_child(g)
 for rank:int in [0,1,2,3]:
  for gear:int in [0,1]:
   g.lab_lv=5
   g.loadout=0
   g.outfit=gear
   g.prepare()
   var f:=g.fan
   for step:int in rank:f.book.ranks[f.book.BLADE_NODES[step]]=1
   g.apply_gear()
   var count:=f.book.blades()
   var seats:Array[float]=[]
   for i:int in f.blades.size():
    if f.blades[i].display.visible:seats.append(f.seat(i))
   seats.sort()
   assert(seats.size()==count and count==3+rank+gear*2)
   assert(seats.back()>0.55 and is_zero_approx(seats[0]+seats.back()))
   for i:int in seats.size()-1:assert(seats[i+1]>seats[i])
   for i:int in 120:g.lab_step()
   var attacks:=0
   for b:Node in f.blades:
    if b.display.visible and b.credited>=0:attacks+=1
   assert(attacks==count)
   print("CHECK count=",count," width=",seats.back()," active=",attacks)
 g.outfit=0
 g.lab_lv=0
 g.prepare()
 var fan:=g.fan
 var foe:=g.pack[0]
 for i:int in 140:g.lab_step()
 var peak:=0.0
 var first:=fan.hinge.position
 for i:int in 300:
  g.hero.position=foe.position+Vector3(sin(i/60.0),0,cos(i/60.0))*lerpf(2.0,5.92,i/299.0)
  g.lab_step()
  var d:=fan.hinge.position-foe.position
  peak=maxf(peak,Vector2(d.x,d.z).length())
  assert(fan.anchor_foe==foe and peak<1.25)
 print("PASS player circle peak=",peak," displacement=",first.distance_to(fan.hinge.position))
 for i:int in 90:
  g.hero.position=foe.position+Vector3(0,0,4.9)
  foe.position.x+=0.025
  g.lab_step()
 assert(fan.hinge.position.distance_to(foe.position)<2.2)
 g.hero.position=foe.position+Vector3(0,0,7.0)
 for i:int in 150:g.lab_step()
 assert(fan.anchor_foe==null and fan.hinge.position.distance_to(g.hero.position)<3.9)
 print("PASS mobile target and recall")
 g.hero.position=Vector3(0,0.04,1.48)
 g.trio=true
 g.prepare()
 for i:int in 90:g.lab_step()
 var old:=g.fan.anchor_foe
 old.hp=0
 g.lab_step()
 assert(g.fan.anchor_foe!=null and g.fan.anchor_foe!=old)
 print("PASS retarget")
 quit()
