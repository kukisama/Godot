extends "res://vessel.gd"

const BOAT := preload("res://art/boat.png")
const HEIGHTS := [4, 12, 16, 19, 29, 33]
const SpriteStack2D := preload("res://sprite_stack_2d.gd")
const STACK := preload("res://art/boat_stack.tres")
# Matching mounts on the two hulls, from keel to roof.
const STACK_LEVELS := [3, 11, 14, 17, 26, 29]
const CABIN_START := STACK_LEVELS[2] + 1
const FUNNEL_TOP := 24
const OPEN_STEP := Vector2(1, -6)

var pure_stack := false
var stack := SpriteStack2D.new(STACK)


func toggle_stack() -> void:
	pure_stack = not pure_stack
	queue_redraw()


func _plane() -> Transform2D:
	var forward := Vector2.from_angle(angle)
	var right := Vector2(-forward.y, forward.x)
	var tilt := 0.055 * turn + 0.036 * sin(clock * 3)
	forward.y = forward.y * SQUASH + 0.025 * sin(clock * 2)
	right.y = right.y * SQUASH + tilt
	var open_scale := Vector2(0.82, 0.23)
	if pure_stack:
		# Fit the rotated cross-section between adjacent rows, even when turning end-on.
		var projected_height := absf(forward.y) * STACK.slice_size.x + absf(right.y) * STACK.slice_size.y
		open_scale.y = -OPEN_STEP.y / projected_height
	var scale_2d := Vector2.ONE.lerp(open_scale, gap)
	return Transform2D(forward * scale_2d, right * scale_2d, center)


func _lean() -> Vector2:
	return Vector2(-sin(angle), cos(angle) * SQUASH) * sway


func _pose_stack() -> void:
	var plane := _plane()
	var roof := STACK.slice_count - 1
	plane.origin = center.lerp((-OPEN_STEP * roof * 0.5).round(), gap)
	var drift := _lean() * 3.0 / roof
	stack.set_pose(plane, drift, OPEN_STEP, gap)


func _anchor(x: float, y: float, layer: int) -> Vector2:
	if pure_stack:
		return stack.anchor(STACK_LEVELS[layer], Vector2(x, y))
	var p := _plane() * Vector2(x, y)
	var offset := _lean() * maxf(0, layer - 2) - Vector2(0, HEIGHTS[layer])
	var opened := Vector2(4 * layer - 10, 30 - 17 * layer)
	return (p + offset.lerp(opened, gap)).round()


func _stamp(layer: int, row: int, p: Vector2, tint := Color.WHITE) -> void:
	var transform := _plane()
	transform.origin = p
	draw_set_transform_matrix(transform)
	draw_texture_rect_region(BOAT, Rect2(-40, -24, 80, 48), Rect2(layer * 80, row * 48, 80, 48), tint)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _slab(layer: int, x: float) -> void:
	# One flat cutout per level. Stagger the ink edge, coloured rim and top, not a voxel mesh.
	var p := _anchor(x, 0, layer)
	var depth: int = HEIGHTS[layer] - (HEIGHTS[layer - 1] if layer else 0)
	depth = roundi(lerpf(depth, 2.0, gap))
	_stamp(layer, 0, p + Vector2(0, depth))
	_stamp(layer, 1, p + Vector2(0, maxi(1, depth - 2)))
	if depth > 5:
		_stamp(layer, 1, p + Vector2(0, floori(depth * 0.4)))
	_stamp(layer, 2, p)


func _windows(normal: Vector2, offset: float, spacing: float) -> void:
	var plane := _plane()
	var edge := plane.basis_xform(normal)
	var across := plane.basis_xform(normal.orthogonal())
	if absf(across.x) < 0.3 or gap > 0.35:
		return
	var origin := _anchor(-3, 0, 4) + edge * signf(edge.y) * offset
	for side in [-1, 1]:
		var middle: Vector2 = origin + side * spacing * across + Vector2(0, 1)
		var a := (middle - 2.7 * across).round()
		var b := (middle + 2.7 * across).round()
		var down := Vector2(0, 5 - roundf(gap * 10))
		draw_colored_polygon([a, b, b + down, a + down], Color("176eb0"))


func _cabin() -> void:
	if pure_stack:
		stack.draw_layers(self, CABIN_START, STACK.slice_count)
	else:
		_slab(3, -3)
		_slab(4, -3)
		_windows(Vector2.DOWN, 10, 6)
		_windows(Vector2.RIGHT, 13, 4)
		_slab(5, -3)
	var p := _anchor(-3, 0, 5)
	_box(p + Vector2(-6, -4), 2, 6, INK)
	_box(p + Vector2(4, -4), 2, 6, INK)
	_sprite(p - Vector2(9, 14), 48, 0, 19, 13)


func _cat() -> void:
	var p := _anchor(24, 0, 2).lerp(Vector2(-54, -4), gap)
	_box(p + Vector2(-6, -1), 12, 3, Color("dca978"))
	var asleep := stopped and speed < 1
	p.y -= roundf(sin(clock * 4) + 0.4 * turn)
	_sprite(p - Vector2(6, 15), 16 if asleep or fmod(clock, 4) < 0.12 else 0, 0, 13, 16)
	if asleep:
		_text(p - Vector2(-5, 20 + fmod(clock * 6, 8)), "Z", CREAM)


func _mast() -> void:
	var mount := stack.anchor(FUNNEL_TOP, Vector2(-25, 0)) + Vector2(0, 10) if pure_stack else _anchor(-25, 0, 2)
	var p := mount.lerp(Vector2(52, -5), gap)
	if not pure_stack:
		_box(p - Vector2(5, 9), 11, 11, INK)
		_box(p - Vector2(4, 7), 9, 7, CREAM)
		_box(p - Vector2(5, 10), 11, 3, Color("f64338"))
	var top := p + Vector2(roundf(-sway * 2), -22)
	draw_line(p - Vector2(0, 10), top, INK, 3)
	draw_line(p - Vector2(0, 10), top, SUN, 1)
	_sprite(top + Vector2(1 if cos(angle) < 0 else -13, -4), 71 + 13 * (int(clock * 8) % 3), 0, 13, 15)
	for i in 3:
		var t := fmod(clock * 0.5 + i / 3.0, 1.0)
		var drift := -Vector2.from_angle(angle) * PROJECTION * t * speed * 0.25
		var size := 5 - int(t * 4)
		_box(p + drift + Vector2(2 + sin(t * 9), -17 - t * 17), size, size, CREAM)


func _waterline() -> void:
	var shadow := stack.anchor(0) if pure_stack else center.lerp(Vector2(-10, 33), gap)
	_stamp(1, 0, shadow + Vector2(1, 2), Color(1, 1, 1, 0.43))
	if gap > 0.15:
		return
	for j in 38:
		var t := TAU * j / 38.0
		var point := Vector2(34 * cos(t), 17 * sin(t))
		var p := point.rotated(angle) * PROJECTION
		var crest := sin(clock * 5.0 + t * 7.0)
		if crest > -0.4:
			_box(p, 5, 2, TEAL)
		if speed > 4 and crest > 0.45:
			_box(p + Vector2(0, -1), 3, 2, CREAM)


func _draw() -> void:
	_draw_wake()
	if pure_stack:
		_pose_stack()
	_waterline()
	if pure_stack:
		stack.draw_layers(self, 0, CABIN_START)
	else:
		for i in 3:
			_slab(i, 0)
	if sin(angle) > 0:
		_mast()
		_cabin()
		_cat()
	else:
		_cat()
		_cabin()
		_mast()
	if absf(cos(angle)) > 0.36 or gap > 0.5:
		var ring := _anchor(-13, 18 * signf(cos(angle)), 1).lerp(Vector2(45, 16), gap)
		_sprite(ring - Vector2(6, 8), 32, 0, 13, 13)
