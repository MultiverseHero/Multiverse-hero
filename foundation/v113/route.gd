extends RefCounted
const LOWEST_FLOOR:=0.0
const COURT_RADIUS:=9.08
const EAST_RADIUS:=5.25
const GATE_HALF:=3.2
const EDGE_MARGIN:=0.001
const GATE_Y:=5.0
const TOP:=2.0
const LANE:=1.65
const ISLES:=[Vector2(13,-8.35),Vector2(11.95,-14.35),Vector2(14.6,-19.15),Vector2(18.6,-24.1),Vector2(17.15,-30.65),Vector2(12.8,-35.35),Vector2(14.7,-40.8)]
const RISE:=[0.0,0.0,1.35,1.35,0.0,0.0,1.35]
const WIDTH:=[1.96,1.74,1.96,1.52,1.96,1.68,2.1]
const RADIUS:=1.96
const GROVE:=Vector2(-14.4,1.4)
const CROWN:=Vector2(22.1,1.8)
const GROVE_RADIUS:=6.9
const CROWN_RADIUS:=6.65
const WEST:=Vector2(-8.2,0)
const SOUTH_GARDEN:=Vector2(0,23)
static func height(p:Vector2) -> float:
 if p.y>=27 and p.y<=60:
  var edges:=ridge(p.y)
  if p.x>=edges.x and p.x<=edges.y:
   return ridge_y(p.y)
 if p.distance_to(GROVE)<=GROVE_RADIUS or p.distance_to(CROWN)<=CROWN_RADIUS:
  return 0.0
 if p.distance_to(WEST)<=6.42:
  return 0.0
 if p.distance_to(SOUTH_GARDEN)<=6.42:
  return TOP
 if p.x>10 and p.y< -6.0:
  for idx:int in ISLES.size():
   if p.distance_to(ISLES[idx])<=WIDTH[idx]:
    return RISE[idx]
 if absf(p.x)<=GATE_HALF and p.y<=-8.0 and p.y>=-12.5:
  return GATE_Y
 if p.distance_to(Vector2(13,0))<=EAST_RADIUS or (p.x>=5.8 and p.x<=10.45 and absf(absf(p.y)-2.1)<=1.17):
  return 0.0
 if p.y<8.5 and p.length()<=COURT_RADIUS:
  return 0.0
 if p.y>=6.4 and p.y<8.5 and absf(p.x)<=2.77:
  return 0.0
 if p.y>=8.5 and p.y<13.5 and absf(absf(p.x)-LANE)<=1.08:
  var step:int=floori((p.y-8.5)*2.0)+1
  return step*(0.2 if p.x<0 else 0.1)
 if p.y>=13.5 and p.y<=18.5 and absf(p.x)<=3.59:
  return TOP
 if p.length()<=COURT_RADIUS:
  return 0.0
 return -100.0

# West and east boundaries at one-unit stations. Interpolate exactly as the mesh does.
static func station(z:float) -> Vector2:
 var width:float=2.75+smoothstep(28,39,z)*8.5-smoothstep(48,60,z)*7.4
 var curve:float=sin((z-27)*0.26)
 return Vector2(-width+curve*1.45,width+sin((z-27)*0.49)*0.83)
static func ridge(z:float) -> Vector2:
 var n:float=floorf(z)
 return station(n).lerp(station(n+1),z-n)
static func ridge_y(z:float) -> float:
 return 2.0+clampf((z-29)*0.25,0,2)
static func trail(z:float) -> float:
 return 5.9*smoothstep(34,42,z)*(1.0-smoothstep(47,55,z))
