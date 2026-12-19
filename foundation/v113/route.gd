extends RefCounted
const LOWEST_FLOOR:=0.0
const COURT_RADIUS:=7.0
const EDGE_MARGIN:=0.001
const GATE_Y:=5.0
const TOP:=2.0
const LANE:=1.65
const ISLES:=[Vector2(13,-8.35),Vector2(12.35,-13.95),Vector2(13.35,-19.55),Vector2(15.85,-24.65),Vector2(15.05,-30.55)]
const RADIUS:=1.82
const WEST:=Vector2(-8.2,0)
const SOUTH_GARDEN:=Vector2(0,23)
static func height(p:Vector2) -> float:
 if p.y>=27 and p.y<=60:
  var edges:=ridge(p.y)
  if p.x>=edges.x and p.x<=edges.y:
   return ridge_y(p.y)
 if p.distance_to(WEST)<=5.75:
  return 0.0
 if p.distance_to(SOUTH_GARDEN)<=5.85 or (absf(p.x)<=2.9 and p.y>=17 and p.y<=21):
  return TOP
 if p.x>10 and p.y< -6.0:
  for island:Vector2 in ISLES:
   if p.distance_to(island)<=RADIUS:
    return 0.0
 if absf(p.x)<=2.34 and p.y<=-6.5 and p.y>=-12.15:
  return GATE_Y if p.y<=-8.0 else 0.0
 if p.distance_to(Vector2(13,0))<=4.35 or (p.x>=5.8 and p.x<=10.45 and absf(absf(p.y)-2.1)<=0.92):
  return 0.0
 # Match the exposed northern grass lip up to the actual disc edge.
 if p.y< -3.02 and p.length()<=9.08:
  return 0.0
 if p.length()<=COURT_RADIUS:
  return 0.0
 if p.y>=6.4 and p.y<8.5 and absf(p.x)<=2.54:
  return 0.0
 if p.y>=8.5 and p.y<13.5 and absf(absf(p.x)-LANE)<=0.89:
  var step:int=floori((p.y-8.5)*2.0)+1
  return step*(0.2 if p.x<0 else 0.1)
 if p.y>=13.5 and p.y<=18.2 and absf(p.x)<=3.27:
  return TOP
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
