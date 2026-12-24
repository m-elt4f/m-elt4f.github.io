extends RefCounted

static func create_boulder(seed_value: int, radius: float, height: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 9
	var rings: Array[PackedVector3Array] = []
	var ring_colors: Array[PackedColorArray] = []
	var ring_heights := [0.08, height * 0.42, height * 0.78]
	var ring_scales := [0.78, 1.0, 0.68]
	var base_stone := Color(0.30, 0.39, 0.44)
	var light_stone := Color(0.51, 0.62, 0.67)
	var snow := Color(0.83, 0.93, 0.97)
	for ring_index in range(ring_heights.size()):
		var ring := PackedVector3Array()
		var colors := PackedColorArray()
		for segment in range(SEGMENTS):
			var angle := TAU * float(segment) / float(SEGMENTS)
			var variation := rng.randf_range(0.82, 1.13)
			var r := radius * float(ring_scales[ring_index]) * variation
			ring.append(Vector3(cos(angle) * r, float(ring_heights[ring_index]) + rng.randf_range(-0.035, 0.035), sin(angle) * r))
			var color := base_stone.lerp(light_stone, rng.randf_range(0.0, 0.52))
			if ring_index == 2 and rng.randf() > 0.34:
				color = color.lerp(snow, rng.randf_range(0.55, 0.9))
			colors.append(color)
		rings.append(ring)
		ring_colors.append(colors)
	for ring_index in range(2):
		for segment in range(SEGMENTS):
			var next := (segment + 1) % SEGMENTS
			_push_triangle(tool, rings[ring_index][segment], rings[ring_index + 1][segment], rings[ring_index][next], ring_colors[ring_index][segment], ring_colors[ring_index + 1][segment], ring_colors[ring_index][next])
			_push_triangle(tool, rings[ring_index][next], rings[ring_index + 1][segment], rings[ring_index + 1][next], ring_colors[ring_index][next], ring_colors[ring_index + 1][segment], ring_colors[ring_index + 1][next])
	var summit := Vector3(rng.randf_range(-0.12, 0.12) * radius, height, rng.randf_range(-0.12, 0.12) * radius)
	for segment in range(SEGMENTS):
		var next := (segment + 1) % SEGMENTS
		_push_triangle(tool, rings[2][segment], summit, rings[2][next], ring_colors[2][segment], snow, ring_colors[2][next])
	tool.generate_normals()
	return tool.commit()


static func _push_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color_a: Color, color_b: Color, color_c: Color) -> void:
	tool.set_color(color_a)
	tool.add_vertex(a)
	tool.set_color(color_b)
	tool.add_vertex(b)
	tool.set_color(color_c)
	tool.add_vertex(c)
