extends RefCounted

static func create_spruce(seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var phase := rng.randf_range(0.0, TAU)
	var bark_base := Color(0.19, 0.105, 0.070)
	var bark_light := Color(0.40, 0.23, 0.13)
	const TRUNK_SEGMENTS := 10
	for segment in range(TRUNK_SEGMENTS):
		var angle_a := TAU * float(segment) / float(TRUNK_SEGMENTS)
		var angle_b := TAU * float(segment + 1) / float(TRUNK_SEGMENTS)
		var lower_a := Vector3(cos(angle_a) * 0.19, 0.0, sin(angle_a) * 0.19)
		var lower_b := Vector3(cos(angle_b) * 0.19, 0.0, sin(angle_b) * 0.19)
		var upper_a := Vector3(cos(angle_a) * 0.045, 5.05, sin(angle_a) * 0.045)
		var upper_b := Vector3(cos(angle_b) * 0.045, 5.05, sin(angle_b) * 0.045)
		_push_triangle(tool, lower_a, upper_a, lower_b, bark_base, bark_light, bark_base)
		_push_triangle(tool, lower_b, upper_a, upper_b, bark_base, bark_light, bark_light)

	const TIER_COUNT := 7
	const BRANCH_SEGMENTS := 18
	for tier in range(TIER_COUNT):
		var tier_fraction := float(tier) / float(TIER_COUNT)
		var base_y := 0.48 + float(tier) * 0.65
		var radius := 1.23 * (1.0 - tier_fraction * 0.93)
		var lower_ring := PackedVector3Array()
		var middle_ring := PackedVector3Array()
		var upper_tip := Vector3(0.0, base_y + 0.90, 0.0)
		for segment in range(BRANCH_SEGMENTS):
			var angle := TAU * float(segment) / float(BRANCH_SEGMENTS) + phase
			var branch_peak := maxf(0.0, cos(angle * 6.0 + phase))
			var edge_radius := radius * (0.82 + branch_peak * 0.19) * rng.randf_range(0.97, 1.03)
			var lower_y := base_y + 0.09 - branch_peak * 0.10 + rng.randf_range(-0.025, 0.025)
			lower_ring.append(Vector3(cos(angle) * edge_radius, lower_y, sin(angle) * edge_radius))
			var middle_angle := angle + 0.10
			var middle_radius := radius * (0.48 + branch_peak * 0.06)
			middle_ring.append(Vector3(cos(middle_angle) * middle_radius, base_y + 0.42, sin(middle_angle) * middle_radius))
		for segment in range(BRANCH_SEGMENTS):
			var next := (segment + 1) % BRANCH_SEGMENTS
			var snow_tipped := posmod(segment + tier * 3, 7) == 0 or (tier == TIER_COUNT - 1 and segment % 3 == 0)
			var lower_color := Color(0.08, 0.25, 0.29).lerp(Color(0.16, 0.36, 0.39), rng.randf_range(0.0, 0.32))
			var middle_color := Color(0.10, 0.34, 0.39).lerp(Color(0.23, 0.48, 0.52), rng.randf_range(0.0, 0.28))
			var snow_color := Color(0.72, 0.86, 0.90).lerp(Color(0.90, 0.96, 0.98), rng.randf_range(0.0, 0.3))
			if snow_tipped:
				middle_color = middle_color.lerp(snow_color, 0.52)
			_push_triangle(tool, lower_ring[segment], middle_ring[segment], lower_ring[next], lower_color, middle_color, lower_color)
			_push_triangle(tool, lower_ring[next], middle_ring[segment], middle_ring[next], lower_color, middle_color, middle_color)
			var tip_color := snow_color if snow_tipped else middle_color.lightened(0.05)
			_push_triangle(tool, middle_ring[segment], upper_tip, middle_ring[next], middle_color, tip_color, middle_color)

	tool.generate_normals()
	return tool.commit()


static func _push_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color_a: Color, color_b: Color, color_c: Color) -> void:
	tool.set_color(color_a)
	tool.add_vertex(a)
	tool.set_color(color_b)
	tool.add_vertex(b)
	tool.set_color(color_c)
	tool.add_vertex(c)
