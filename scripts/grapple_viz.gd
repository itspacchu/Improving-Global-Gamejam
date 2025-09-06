extends Node3D

var ropeCurve:Curve3D = null
var grappleDrawStartPoint:Node3D = null
func _ready() -> void:
	ropeCurve = $"../hand_pivot/hand_r/grappleDrawPoint/Path3D".curve
	grappleDrawStartPoint = $"../hand_pivot/hand_r/grappleDrawPoint"

func _process(delta: float) -> void:
	var hitPoint = $ShapeCast3D.get_collision_point(0)

	
	
