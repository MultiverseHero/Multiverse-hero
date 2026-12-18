extends RefCounted
const COURT_RADIUS:=7.0
const EDGE_MARGIN:=0.001
const TOP:=2.0
const LANE:=1.65
static func height(p:Vector2) -> float:
 if absf(p.x)<=2.34 and p.y<=-6.5 and p.y>=-12.15:
  return TOP if p.y<=-8.0 else 0.0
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
