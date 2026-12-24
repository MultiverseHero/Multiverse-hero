extends RefCounted
# Attack Range is linear reach; independent of increased Area of Effect.
static func sanitize(increased:float) -> float:
 return maxf(0.0,increased) if is_finite(increased) else 0.0
static func multiplier(increased:float) -> float:
 return 1.0+sanitize(increased)*0.01
static func radius(base:float,increased:float) -> float:
 return maxf(0.0,base)*multiplier(increased)
static func contains(offset:Vector3,reach:float,flat:bool=false) -> bool:
 var distance:=Vector2(offset.x,offset.z).length() if flat else offset.length()
 return distance<=reach or is_equal_approx(distance,reach)
