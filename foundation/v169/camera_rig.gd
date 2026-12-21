extends Camera3D
@export_range(8,46) var span:float=34.0
@export_range(45,75) var pitch:float=57.0
@export var framing:=Vector3(0,0,-1.4)
func frame(at:Vector3) -> void:
 projection=Camera3D.PROJECTION_ORTHOGONAL
 size=span
 rotation_degrees=Vector3(-pitch,12.0,0)
 position=at+framing+transform.basis.z*36.0
