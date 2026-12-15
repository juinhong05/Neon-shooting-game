extends Node3D

const Surface = preload("res://game/surface.gd")
const LIMIT := 96
var sparks: Array[Dictionary] = []
var fallen: Array[Dictionary] = []
var mesh := SphereMesh.new()
var materials := {}

func _ready() -> void:
	mesh.radius=.025
	mesh.height=.05
	mesh.radial_segments=8
	mesh.rings=3

func impact(point: Vector3, normal: Vector3, color: Color) -> void:
	if not materials.has(color):
		var material := StandardMaterial3D.new()
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color=color
		materials[color]=material
	for i in range(7):
		if sparks.size()>=LIMIT: break
		var spark := MeshInstance3D.new()
		spark.mesh=mesh
		spark.material_override=materials[color]
		spark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(spark)
		spark.position=point
		var velocity := normal*randf_range(1.5,3.0)+Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))*2
		sparks.append({"node":spark,"velocity":velocity,"life":randf_range(.14,.30)})

func defeat(body: Node3D) -> void:
	body.reparent(self)
	if fallen.size()>=6:
		fallen.pop_front().node.queue_free()
	body.get_node("Spine/ScannerGlow").hide()
	fallen.append({"node":body,"origin":body.transform,"age":0.0})

func tick(dt: float) -> void:
	for i in range(sparks.size()-1,-1,-1):
		var effect := sparks[i]
		effect.life-=dt
		if effect.life<=0:
			effect.node.queue_free()
			sparks.remove_at(i)
			continue
		effect.velocity-=Surface.up_at(effect.node.position)*dt*9
		effect.node.position+=effect.velocity*dt
	for i in range(fallen.size()-1,-1,-1):
		var effect := fallen[i]
		effect.age+=dt
		if effect.age>=1.2:
			effect.node.queue_free()
			fallen.remove_at(i)
			continue
		var origin: Transform3D=effect.origin
		var progress := smoothstep(0,.5,float(effect.age))
		effect.node.transform=Transform3D(origin.basis.rotated(origin.basis.x,-1.42*progress),origin.origin+origin.basis.y*.18*progress)
		effect.node.scale=Vector3.ONE*(1.0-smoothstep(.85,1.2,float(effect.age)))

func clear() -> void:
	for effect in sparks: effect.node.queue_free()
	for effect in fallen: effect.node.queue_free()
	sparks.clear()
	fallen.clear()
