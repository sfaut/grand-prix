class_name FigureEightTrack
extends Node3D
## Figure-of-eight test circuit, generated at startup: road, bridge, guard rails,
## pillars and a grass field.
##
## The centerline is a lemniscate of Gerono, x = a·cos t, z = b·sin 2t: two
## round ends of radius 4b²/a joined by two straights that cross in the middle
## at an angle of 2·atan(2b/a). One straight climbs over the other on a bridge:
## the height is a bell curve of the distance along the lap, centered on the
## crossing. Distances along the lap (s) start on the start / finish line.

## Half the length of the eight (a), in m.
@export var half_length := 400.0
## Half the width of the eight (b), in m.
@export var half_width := 100.0
## Width of the road between its edge lines, in m.
@export var road_width := 12.0
## Concrete shoulder outside each edge line, in m.
@export var shoulder_width := 1.0
## Height of the road surface at the top of the bridge, in m.
@export var bridge_height := 7.0
## Spread of the bridge ramps (standard deviation of the bell curve), in m:
## the steepest slope is bridge_height / (bridge_spread·√e).
@export var bridge_spread := 100.0
## Thickness of the road deck, in m.
@export var deck_thickness := 0.6
## Guard rails line the road where it is higher than this above the grass, in m.
@export var rail_min_height := 0.1
## Height of the guard rails, in m.
@export var rail_height := 0.9
## Thickness of the guard rails, in m.
@export var rail_thickness := 0.2
## Friction of the guard rails: low, so a car touching one scrapes along it.
@export var rail_friction := 0.1
## Pillars hold the bridge where it is higher than this, in m.
@export var pillar_min_height := 1.5
## Distance between pillars, in m.
@export var pillar_spacing := 30.0
## Position of the start line on the curve (parameter t, in rad): on the
## straight that passes under the bridge, before the crossing.
@export var start_t := 1.5 * PI - 0.4
## Distance between centerline samples, in m (adjusted to divide the lap).
@export var sample_step := 2.0

## Length of a lap, in m.
var length := 0.0
## Distance along the lap of the top of the bridge, in m.
var bridge_s := 0.0
## Centerline samples, one every _step meters, starting on the start line.
var _points := PackedVector3Array()
## Actual distance between samples, in m.
var _step := 0.0


func _ready() -> void:
	_build_centerline()
	_build_ground()
	_build_road()
	_build_rails()
	_build_pillars()
	print("Figure-eight track: %.0f m, bridge %.1f m high at %.0f m" % [length, bridge_height, bridge_s])


## Centerline point at the given distance along the lap, in m (wraps around).
func point_at(s: float) -> Vector3:
	var f := fposmod(s, length) / _step
	var i := int(f)
	return _points[i % _points.size()].lerp(_points[(i + 1) % _points.size()], f - i)


## Unit direction of travel at the given distance along the lap.
func tangent_at(s: float) -> Vector3:
	return (point_at(s + 1.0) - point_at(s - 1.0)).normalized()


## Car transform on the centerline at the given distance along the lap, facing
## the direction of travel (the car's front is +Z).
func spawn_transform(s: float) -> Transform3D:
	return Transform3D(Basis.looking_at(-tangent_at(s)), point_at(s) + Vector3.UP * 0.02)


## Distance along the lap of the centerline sample nearest to a position, in m.
## With a [param hint] (a recent result for the same car), only the samples
## within [param window] meters of it are searched, which is cheap enough for
## every frame and keeps to the right pass at the crossing; without one, all
## samples are.
func nearest_s(where: Vector3, hint := -1.0, window := 60.0) -> float:
	var count := _points.size()
	var first := 0
	var span := count
	if hint >= 0.0:
		span = mini(int(2.0 * window / _step) + 1, count)
		first = int(fposmod(hint, length) / _step) - span / 2
	var best := 0
	var best_d := INF
	for k in span:
		var i := posmod(first + k, count)
		var d := _points[i].distance_squared_to(where)
		if d < best_d:
			best_d = d
			best = i
	return best * _step


## Car transform on the road nearest to a position: used to reset the car.
func spawn_near(where: Vector3) -> Transform3D:
	return spawn_transform(nearest_s(where))


## Height of the road at the given distance along the lap, in m.
func _height(s: float) -> float:
	var d := fposmod(s - bridge_s + length * 0.5, length) - length * 0.5
	return bridge_height * exp(-0.5 * pow(d / bridge_spread, 2.0))


## Samples the flat curve finely, measures it, then resamples it at a regular
## step and lifts the bridge.
func _build_centerline() -> void:
	var fine := 8192
	var flat := PackedVector3Array()
	var cumulative := PackedFloat64Array()
	var total := 0.0
	for k in fine + 1:
		var t := start_t + TAU * k / fine
		var p := Vector3(half_length * cos(t), 0.0, half_width * sin(2.0 * t))
		if k > 0:
			total += p.distance_to(flat[k - 1])
		flat.append(p)
		cumulative.append(total)
	length = total
	# The bridge tops the crossing at t = π/2 (mod 2π).
	var bridge_k := roundi(fposmod(0.5 * PI - start_t, TAU) / TAU * fine)
	bridge_s = cumulative[bridge_k]
	var count := roundi(length / sample_step)
	_step = length / count
	_points.resize(count)
	var k := 0
	for i in count:
		var s := i * _step
		while cumulative[k + 1] < s:
			k += 1
		var f := (s - cumulative[k]) / (cumulative[k + 1] - cumulative[k])
		var p := flat[k].lerp(flat[k + 1], f)
		p.y = _height(s)
		_points[i] = p


## Grass field under the whole circuit.
func _build_ground() -> void:
	var size := Vector2(half_length, half_width) * 2.0 + Vector2(600.0, 600.0)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/grid_ground.gdshader")
	material.set_shader_parameter(&"base_color", Color(0.33, 0.45, 0.24))
	material.set_shader_parameter(&"line_color", Color(0.3, 0.42, 0.22))
	material.set_shader_parameter(&"major_color", Color(0.38, 0.5, 0.28))
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = material
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.position.y = -0.02
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 1.0, size.y)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	add_child(body)


## Road deck (surface, sides, underside), with a collision shape built from
## the same triangles, and guard rails.
func _build_road() -> void:
	var count := _points.size()
	var half := road_width * 0.5 + shoulder_width
	var top := SurfaceTool.new()
	var sides := SurfaceTool.new()
	for st in [top, sides]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var j := (i + 1) % count
		var s0 := i * _step
		var s1 := s0 + _step
		var c0 := _points[i]
		var c1 := _points[j]
		var t0 := tangent_at(s0)
		var t1 := tangent_at(s1)
		var l0 := Vector3.UP.cross(t0).normalized()
		var l1 := Vector3.UP.cross(t1).normalized()
		var n0 := t0.cross(l0).normalized()
		var n1 := t1.cross(l1).normalized()
		var down := Vector3.DOWN * deck_thickness
		# Surface: UV.x across (m, + to the left), UV.y along the lap (m).
		_quad(top, [c0 + l0 * half, c0 - l0 * half, c1 + l1 * half, c1 - l1 * half],
				[n0, n0, n1, n1],
				[Vector2(half, s0), Vector2(-half, s0), Vector2(half, s1), Vector2(-half, s1)])
		# Sides and underside.
		for side in [1.0, -1.0]:
			var e0: Vector3 = c0 + l0 * half * side
			var e1: Vector3 = c1 + l1 * half * side
			_quad(sides, [e0, e0 + down, e1, e1 + down], [l0 * side, l0 * side, l1 * side, l1 * side], [])
		_quad(sides, [c0 + l0 * half + down, c0 - l0 * half + down, c1 + l1 * half + down, c1 - l1 * half + down],
				[-n0, -n0, -n1, -n1], [])
	var road_material := ShaderMaterial.new()
	road_material.shader = preload("res://shaders/road.gdshader")
	road_material.set_shader_parameter(&"road_half_width", road_width * 0.5)
	top.set_material(road_material)
	sides.set_material(_plain_material(Color(0.6, 0.6, 0.58)))
	var mesh := ArrayMesh.new()
	for st in [top, sides]:
		st.commit(mesh)
	var body := StaticBody3D.new()
	body.name = "Road"
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	body.add_child(instance)
	var shape := CollisionShape3D.new()
	var trimesh := mesh.create_trimesh_shape()
	trimesh.backface_collision = true
	shape.shape = trimesh
	body.add_child(shape)
	add_child(body)


## Guard rails on both edges of the raised road: one box per centerline
## segment. Boxes are convex, so a car pressing on a rail is pushed back
## sideways; thin triangle walls let the car sink into them, and the contact
## with their top face then threw it into the air.
func _build_rails() -> void:
	var body := StaticBody3D.new()
	body.name = "Rails"
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = rail_friction
	var box := BoxMesh.new()
	box.material = _plain_material(Color(0.78, 0.79, 0.8))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box
	var transforms: Array[Transform3D] = []
	var offset := road_width * 0.5 + shoulder_width - rail_thickness * 0.5
	var count := _points.size()
	for i in count:
		var c0 := _points[i]
		var c1 := _points[(i + 1) % count]
		if minf(c0.y, c1.y) <= rail_min_height:
			continue
		var l0 := Vector3.UP.cross(tangent_at(i * _step)).normalized()
		var l1 := Vector3.UP.cross(tangent_at((i + 1) * _step)).normalized()
		for side in [1.0, -1.0]:
			var e0: Vector3 = c0 + l0 * offset * side
			var e1: Vector3 = c1 + l1 * offset * side
			var z := (e1 - e0).normalized()
			var x := Vector3.UP.cross(z).normalized()
			var y := z.cross(x)
			# Scaled unit box, sunk 0.1 m into the deck and overlapping the
			# next one by 0.1 m so there is no seam to catch on.
			var size := Vector3(rail_thickness, rail_height + 0.1, e0.distance_to(e1) + 0.1)
			var center := (e0 + e1) * 0.5 + y * (rail_height - 0.1) * 0.5
			var shape := CollisionShape3D.new()
			var collider := BoxShape3D.new()
			collider.size = size
			shape.shape = collider
			shape.transform = Transform3D(Basis(x, y, z), center)
			body.add_child(shape)
			transforms.append(Transform3D(Basis(x * size.x, y * size.y, z * size.z), center))
	multimesh.instance_count = transforms.size()
	for k in transforms.size():
		multimesh.set_instance_transform(k, transforms[k])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	body.add_child(instance)
	add_child(body)


## Pillars under the bridge, skipping those that would stand on the road
## passing beneath.
func _build_pillars() -> void:
	var body := StaticBody3D.new()
	body.name = "Pillars"
	var material := _plain_material(Color(0.6, 0.6, 0.58))
	var clearance := road_width * 0.5 + shoulder_width + 2.0
	var s := 0.0
	while s < length:
		var p := point_at(s)
		var h := p.y - deck_thickness
		if p.y > pillar_min_height and _distance_to_other_pass(p, s) > clearance:
			var mesh := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.6
			cylinder.bottom_radius = 0.6
			cylinder.height = h
			cylinder.material = material
			mesh.mesh = cylinder
			mesh.position = Vector3(p.x, h * 0.5, p.z)
			body.add_child(mesh)
			var shape := CollisionShape3D.new()
			var collider := CylinderShape3D.new()
			collider.radius = 0.6
			collider.height = h
			shape.shape = collider
			shape.position = mesh.position
			body.add_child(shape)
		s += pillar_spacing
	add_child(body)


## Horizontal distance from a point of the road at distance s to the part of
## the road that is far from it along the lap (the other pass of the crossing).
func _distance_to_other_pass(p: Vector3, s: float) -> float:
	var best := INF
	for i in _points.size():
		var d := absf(fposmod(i * _step - s + length * 0.5, length) - length * 0.5)
		if d > 100.0:
			best = minf(best, Vector2(_points[i].x - p.x, _points[i].z - p.z).length())
	return best


## Opaque material of a single color, seen from both sides.
func _plain_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


## Adds a quad given as two rungs (p0, p1) then (p2, p3), with per-vertex
## normals and optional UVs, as two triangles facing their normals.
static func _quad(st: SurfaceTool, p: Array, n: Array, uv: Array) -> void:
	_triangle(st, p, n, uv, 0, 1, 2)
	_triangle(st, p, n, uv, 2, 1, 3)


## Adds one triangle, wound so that its front face is on the side of its
## normals (Godot's front faces are clockwise).
static func _triangle(st: SurfaceTool, p: Array, n: Array, uv: Array, a: int, b: int, c: int) -> void:
	var face: Vector3 = (p[b] - p[a]).cross(p[c] - p[a])
	if face.dot(n[a] + n[b] + n[c]) > 0.0:
		var swap := b
		b = c
		c = swap
	for k in [a, b, c]:
		st.set_normal(n[k])
		if not uv.is_empty():
			st.set_uv(uv[k])
		st.add_vertex(p[k])
