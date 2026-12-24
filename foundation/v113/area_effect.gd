extends RefCounted
# The player stat increases area, not reach/diameter or damage.
# Negative/non-finite increases are not valid in the initial stat contract.
static func sanitize(increased:float) -> float:
 return maxf(0.0,increased) if is_finite(increased) else 0.0
static func multiplier(increased:float) -> float:
 return sqrt(1.0+sanitize(increased)*0.01)
static func radius(base:float,increased:float) -> float:
 return maxf(0.0,base)*multiplier(increased)
# Preserve each skill's old dimensional metric (Cascade is XZ; other old
# circles use 3D distance with their legacy floor gating). Equality tolerance
# avoids excluding targets on the ring because coordinates are float32.
static func contains(offset:Vector3,effective_radius:float,flat:bool=false) -> bool:
 var distance:=Vector2(offset.x,offset.z).length() if flat else offset.length()
 return distance<=effective_radius or is_equal_approx(distance,effective_radius)
