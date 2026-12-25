class_name Drift extends MultiMeshInstance3D
## Petals and fireflies for the browser: many small cards that a shader moves. Stands in for GPUParticles3D, with the one setting that is used.
var amount_ratio := 1.0:
	set(v):
		amount_ratio = v
		(material_override as ShaderMaterial).set_shader_parameter("amount", v)

static func make(shader: String, n: int, card: Vector2) -> Drift:
	var d := Drift.new()
	var q := QuadMesh.new()
	q.size = card
	d.multimesh = MultiMesh.new()
	d.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	d.multimesh.mesh = q
	d.multimesh.instance_count = n
	for i in n:
		d.multimesh.set_instance_transform(i, Transform3D())
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/%s.gdshader" % shader)
	d.material_override = sm
	d.custom_aabb = AABB(Vector3(-30, -12, -30), Vector3(60, 30, 60))
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return d
