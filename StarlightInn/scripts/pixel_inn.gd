extends Node2D
## A 2:1 pixel diamond. The original floor plan has different X/Y scales.

const Stack = preload("res://scripts/pixel_stack.gd")
const DayCycle = preload("res://scripts/day_cycle.gd")
const PROJECTION := Transform2D(Stack.X, Stack.Y, Vector2(800, 44))
const BACK := Vector2(128, 176)
const LEFT := Vector2(128, 1008)
const RIGHT := Vector2(1536, 176)
const FRONT := Vector2(1536, 1008)
const HEARTH := Vector2(128, 600)
const DESK := Vector2(1360, 474)
const CANDLES := [Vector2(526, 282), Vector2(952, 282)]
const TABLES := [Vector2(230, 836), Vector2(1380, 844)]
const LANTERNS := [Vector2(332, 996), Vector2(1248, 996), Vector2(1524, 706)]
const WINDOWS := [Vector2(128, 886), Vector2(128, 302), Vector2(294, 176), Vector2(1180, 176)]

var base := Node2D.new()
var layers: Array[Node2D] = []
var furnishings := Node2D.new()


func setup(paintings: Array[Texture2D]) -> void:
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base.z_index = -4
	base.draw.connect(_draw_base)
	add_child(base)
	for painting: Texture2D in paintings:
		var layer := Node2D.new()
		layer.visible = false
		layer.draw.connect(_draw_room.bind(layer, painting))
		add_child(layer)
		layers.append(layer)
	furnishings.y_sort_enabled = true
	add_child(furnishings)
	_build_interior()


func set_daylight(cycle: DayCycle) -> void:
	# The incoming plate must always be on top, including night -> dawn.
	for i in range(layers.size()):
		var incoming := i == cycle.next_index()
		layers[i].visible = i == cycle.phase_index or (incoming and cycle.blend > 0.0)
		layers[i].z_index = -2 if incoming else -3
		layers[i].modulate.a = cycle.blend if incoming else 1.0
	base.modulate = cycle.ambient_tint() * Color.WHITE.lerp(Color(2.2, 2.2, 2.0), cycle.daylight())
	furnishings.modulate = cycle.ambient_tint() * Color("e9daed").lerp(Color.WHITE, cycle.daylight())


func _draw_base() -> void:
	var canvas := base
	var random := RandomNumberGenerator.new()
	random.seed = 1773
	for y in range(0, 1000, 8):
		var sky := Color("14182f").lerp(Color("244456"), sin(PI * y / 1000.0))
		canvas.draw_rect(Rect2(0, y, 1600, 8), sky)
	for i in range(370):
		var p := Vector2(random.randi_range(0, 1599), random.randi_range(0, 999))
		var color := Color(0.87, 0.85, 0.76, random.randf_range(0.15, 0.74))
		canvas.draw_rect(Rect2(p, Vector2(2, 2)), color)
		if i % 12 == 0:
			canvas.draw_line(p - Vector2(0, 4), p + Vector2(0, 4), color, 1.0)
			canvas.draw_line(p - Vector2(3, 0), p + Vector2(3, 0), color, 1.0)
	for row in range(3):
		var color: Color = [Color("192c40"), Color("101f31"), Color("0a1424")][row]
		for x in range(-20, 1660, 28 + row * 18):
			var tip := Vector2(x, random.randi_range(613, 772) + row * 88)
			for tier in range(4):
				var spread := Vector2(25 + tier * 10 + row * 10, 0)
				var stem := tip + Vector2(0, 38 * tier)
				var bottom := stem + Vector2(0, 96 + tier * 28)
				canvas.draw_colored_polygon(PackedVector2Array([stem, bottom + spread, bottom - spread]), color)
	var floor_edge := PackedVector2Array([PROJECTION * LEFT, PROJECTION * FRONT, PROJECTION * RIGHT])
	for band: Array in [[48, "100f1a"], [36, "352130"], [32, "764633"], [29, "231929"], [12, "50302d"], [8, "b5783f"], [5, "36212a"]]:
		canvas.draw_polyline(floor_edge, Color(band[1]), float(band[0]) * 2.0)


func _draw_room(canvas: Node2D, painting: Texture2D) -> void:
	# UVs are measured on a 1000 x 625 reference, not the imported texture size.
	_slice(canvas, painting, Rect2(213, 224, 541, 292), PROJECTION * BACK, PROJECTION * RIGHT, PROJECTION * LEFT)
	_wall(canvas, painting, LEFT, Vector2(128, 764), Rect2(224, 0, 132, 166))
	_wall(canvas, painting, Vector2(128, 764), Vector2(128, 436), Rect2(54, 10, 158, 253))
	_wall(canvas, painting, Vector2(128, 436), BACK, Rect2(645, 0, 138, 168))
	_wall(canvas, painting, BACK, Vector2(460, 176), Rect2(223, 0, 132, 168))
	_wall(canvas, painting, Vector2(460, 176), Vector2(1056, 176), Rect2(349, 0, 302, 149))
	_wall(canvas, painting, Vector2(1056, 176), Vector2(1304, 176), Rect2(644, 0, 138, 168))
	_wall(canvas, painting, Vector2(1304, 176), RIGHT, Rect2(789, 0, 111, 110))
	for end: Vector2 in [LEFT, RIGHT]:
		var a := PROJECTION * BACK
		var b := PROJECTION * end
		var inward := Stack.X * 92 if end == LEFT else Stack.Y * 64
		var shade := Color(0.085, 0.035, 0.08, 0.62)
		canvas.draw_polygon(PackedVector2Array([a, b, b + inward, a + inward]),
			PackedColorArray([shade, shade, Color.TRANSPARENT, Color.TRANSPARENT]))
		var rim := Vector2.UP * Stack.WALL
		for trim: Array in [[0, 21, "2c1820"], [4, 12, "6a3828"], [8, 4, "ad6337"], [-7, 3, "c68340"]]:
			var up := rim + Vector2.UP * float(trim[0])
			canvas.draw_line(a + up, b + up, Color(trim[2]), float(trim[1]))


func _wall(canvas: Node2D, painting: Texture2D, region_start: Vector2, region_end: Vector2, crop: Rect2) -> void:
	var high := Vector2.UP * Stack.WALL
	_slice(canvas, painting, crop, PROJECTION * region_start + high, PROJECTION * region_end + high, PROJECTION * region_start)


func _slice(canvas: Node2D, painting: Texture2D, crop: Rect2, a: Vector2, b: Vector2, d: Vector2) -> void:
	var source := Rect2(crop.position / Vector2(1000, 625), crop.size / Vector2(1000, 625))
	var uv := PackedVector2Array([source.position, Vector2(source.end.x, source.position.y), source.end, Vector2(source.position.x, source.end.y)])
	canvas.draw_polygon(PackedVector2Array([a, b, b + d - a, d]), PackedColorArray([Color.WHITE]), uv, painting)


func _place(kind: String, point: Vector2) -> void:
	var piece := Stack.new()
	piece.position = PROJECTION * point
	piece.kind = kind
	furnishings.add_child(piece)


func _build_interior() -> void:
	for y in [176, 436, 764, 1008]:
		_place("beam", Vector2(128, y))
	for x in [460, 1056, 1304, 1536]:
		_place("beam", Vector2(x, 176))
	for y in [436, 764, 1008]:
		_place("vine", Vector2(128, y))
	for x in [460, 1056, 1536]:
		_place("vine", Vector2(x, 176))
	for i in range(7):
		_place("counter", Vector2(506 + i * 84, 269))
		_place("stool", Vector2(506 + i * 84, 338))
	for point: Vector2 in CANDLES:
		_place("candles", point)
	_place("books", Vector2(722, 282))
	_place("drinks", Vector2(828, 288))
	_place("entry", Vector2(800, 1008))
	_place("hearth", HEARTH + Vector2(36, 0))
	_place("stairs", Vector2(1420, 296))
	_place("desk", DESK)
	for point: Vector2 in [Vector2(202, 384), Vector2(233, 321), Vector2(201, 258), Vector2(187, 718), Vector2(1142, 232), Vector2(1210, 248), Vector2(1466, 739)]:
		_place("cask", point)
	for table: Vector2 in TABLES:
		_place("stool", table + Vector2(0, -88))
		_place("table", table)
		_place("stool", table + Vector2(0, 90))
		_place("stool", table + Vector2(94, 0))
	for point: Vector2 in LANTERNS:
		_place("lamp", point)
	for x in [186, 282, 1300, 1396, 1492]:
		_place("rail", Vector2(x, 1002))
	for y in [751, 823, 895, 967]:
		_place("side_rail", Vector2(1528, y))
	_place("crest", Vector2(128, 176))
