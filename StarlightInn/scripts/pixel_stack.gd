extends Node2D
## Each item is one Y-sorted foot point. Godot caches its 2D slice draw list.

const X := Vector2(0.66, 0.33)
const Y := Vector2(-0.86, 0.43)
const WALL := 226
const SECTIONS := preload("res://assets/diorama/sections.png")
const INK := Color("231520")
const OAK := Color("753925")
const LIP := Color("b96732")
const BRASS := Color("e9a64d")
const IRON := Color("414051")
const ART := {
	"lantern": preload("res://assets/sprites/lantern.png"),
	"candles": preload("res://assets/sprites/candles.png"),
	"books": preload("res://assets/sprites/books.png"),
	"crystal": preload("res://assets/sprites/crystal.png"),
	"ivy": preload("res://assets/sprites/ivy.png"),
	"crest": preload("res://assets/sprites/crest.png")
}

var kind: String


func _draw() -> void:
	match kind:
		"beam":
			_box(24, 19, 0, WALL, OAK)
			for h in [0, 24, WALL - 38, WALL - 15]:
				_box(32, 25, h, 10, INK)
				_box(32, 25, h + 7, 3, LIP)
			_box(38, 29, WALL, 8, OAK)
		"vine":
			_art("ivy", 66, Vector2(0, -WALL + 84))
		"crest":
			_art("crest", 82, Vector2(0, -59))
		"hearth":
			_box(78, 222, 0, 9, Color("493640"))
			for i in range(-2, 3):
				_box(80, 43, 9, 6, Color("aa7657"), Y * i * 44)
			for side: int in [-1, 1]:
				for row in range(5):
					_box(44, 34, 15 + row * 17, 16, Color("975236"), Y * side * 99 - X * 12)
			_box(49, 254, 100, 11, OAK, -X * 12)
			_box(56, 260, 111, 4, BRASS, -X * 12)
			_art("candles", 27, Vector2(-79, -82))
		"counter":
			_shadow(62)
			_box(84, 78, 0, 7, INK)
			_box(84, 74, 7, 5, LIP)
			_box(84, 70, 12, 50, OAK)
			_box(70, 4, 18, 38, INK, Y * 36)
			_box(63, 4, 21, 32, OAK, Y * 37)
			_diamond(Y * 40 + Vector2.UP * 37, 6)
			_box(84, 78, 62, 5, INK)
			_box(84, 90, 67, 8, LIP)
			_box(84, 92, 75, 3, BRASS)
			_planks(84, 94, 78)
		"candles", "books":
			_art(kind, 34 if kind == "candles" else 54, Vector2(0, -82))
		"drinks":
			for i in range(3):
				var p := Vector2(18 * i, -83 + 3 * i)
				var glass: Color = [Color("276459"), Color("a04a25"), Color("284357")][i]
				draw_rect(Rect2(p - Vector2(6, 24), Vector2(12, 24)), INK)
				draw_rect(Rect2(p - Vector2(5, 23), Vector2(10, 21)), glass)
				draw_rect(Rect2(p - Vector2(3, 32), Vector2(6, 12)), glass)
				draw_rect(Rect2(p - Vector2(4, 33), Vector2(8, 3)), BRASS)
				draw_rect(Rect2(p - Vector2(5, 14), Vector2(10, 7)), Color("ecd29a"))
				draw_line(p - Vector2(3, 21), p - Vector2(3, 16), Color.WHITE, 1.5)
		"entry":
			for step in range(4):
				var at := Y * (17 + step * 34)
				var h := -14 * (step + 1)
				_box(292, 34, -67, 79 + h, OAK, at)
				_box(300, 35, h + 12, 3, LIP, at)
				_box(174, 35, h, 16, Color("8f2f38"), at)
				for side: int in [-1, 1]:
					_box(5, 35, h, 17, BRASS, at + X * side * 76)
		"stool":
			_shadow(26)
			_disc(18, 0, 5, INK)
			_disc(15, 5, 3, BRASS)
			_disc(7, 8, 23, OAK)
			_disc(11, 22, 4, BRASS)
			_disc(22, 31, 6, INK)
			_disc(22, 37, 3, BRASS)
			_disc(21, 40, 5, Color("9c3340"))
		"cask":
			_shadow(39)
			for i in range(7):
				var radius := 26 + mini(i, 6 - i) * 2
				_disc(radius, i * 9, 9, OAK if i % 3 != 1 else IRON)
			_disc(27, 63, 4, IRON)
			_disc(23, 67, 2, LIP)
			for i in range(-1, 2):
				var p := Vector2(0, -69 + i * 4)
				draw_line(p - Vector2(15, 5), p + Vector2(15, 5), OAK, 1.5)
		"table":
			_shadow(73)
			_disc(40, 0, 6, INK)
			_disc(35, 6, 5, LIP)
			_disc(15, 11, 41, OAK)
			_disc(20, 39, 6, BRASS)
			_disc(65, 52, 8, INK)
			_disc(66, 60, 3, BRASS)
			_disc(65, 63, 5, LIP)
			for i in range(-2, 3):
				var chord := sqrt(65.0 * 65.0 - i * i * 400.0)
				var p := Vector2(0, -68 + i * 10)
				draw_line(p - Vector2(chord, 0), p + Vector2(chord, 0), OAK, 1.5)
			_art("candles", 33, Vector2(-16, -72))
			_art("books", 37, Vector2(22, -57))
		"desk":
			_shadow(118)
			_box(137, 159, 0, 9, INK)
			_box(130, 152, 9, 51, OAK)
			for i in [-1, 1]:
				_box(55, 4, 15, 39, INK, Y * 77 + X * i * 31)
				_box(49, 5, 18, 33, OAK, Y * 78 + X * i * 31)
				_diamond(Y * 81 + X * i * 31 + Vector2.UP * 36, 5)
			_box(146, 164, 60, 8, INK)
			_box(148, 166, 68, 3, BRASS)
			_planks(148, 166, 71)
			_art("crystal", 51, Vector2(0, -80))
			_art("books", 52, Vector2(-68, -68))
			_art("candles", 25, Vector2(61, -73))
		"stairs":
			for i in range(10):
				var at := Y * (i * 23 - 103)
				var h := (10 - i) * 13
				_box(156, 23, 0, h, OAK, at)
				_box(162, 25, h, 5, LIP, at)
				for side in [-1, 1]:
					_box(12, 11, h, 50, OAK, at + X * side * 77)
			for side: int in [-1, 1]:
				var start := X * side * 77 - Y * 105 + Vector2.UP * 182
				var end := X * side * 77 + Y * 105 + Vector2.UP * 63
				draw_line(start, end, INK, 12)
				draw_line(start + Vector2.UP * 3, end + Vector2.UP * 3, LIP, 6)
		"rail", "side_rail":
			var w := 96 if kind == "rail" else 12
			var d := 72 if kind == "side_rail" else 10
			_box(w, d, 0, 34, OAK)
			_box(w, d, 34, 6, LIP)
			_box(16, 14, 0, 50, INK)
			_box(20, 17, 50, 4, BRASS)
			_art("ivy", 42, Vector2(0, 24))
		"lamp":
			_box(36, 28, 0, 66, OAK)
			_box(42, 31, 59, 6, INK)
			_box(42, 31, 65, 5, BRASS)
			_box(7, 6, 70, 120, INK, X * 31)
			_box(38, 6, 188, 7, OAK, X * 15)
			_box(13, 10, 195, 5, BRASS, X * 31)
			_art("lantern", 43, Vector2(0, -73))


func _art(id: String, width: float, base: Vector2) -> void:
	var texture: Texture2D = ART[id]
	var size := texture.get_size() * (width / texture.get_width())
	draw_texture_rect(texture, Rect2(base - Vector2(width / 2, size.y), size), false)


func _diamond(p: Vector2, radius: float) -> void:
	var axis := Vector2.RIGHT * radius
	var tip := Vector2.UP * radius * 1.6
	draw_colored_polygon(PackedVector2Array([p - axis, p + tip, p + axis, p - tip]), BRASS)
	draw_circle(p, 2, OAK)


func _planks(w: float, d: float, h: int) -> void:
	for i in range(4):
		var at := Y * (i - 1.5) * d / 4.0
		_box(w, d / 4.0, h, 5, Color("9d5028") if i % 2 else Color("ad6030"), at)
		for j in range(3):
			var p := at + Vector2.UP * (h + 5) + Y * (j - 1) * d * 0.045
			var edge := X * w * 0.40
			draw_line(p - edge, p + edge * (0.5 + sin(i + j) * 0.4), Color(0.25, 0.09, 0.06, 0.3), 1.5)


func _box(w: float, d: float, h: int, thickness: int, wood: Color, at := Vector2.ZERO) -> void:
	var plane := Transform2D(X * w / 64, Y * d / 64, at + Vector2.UP * h)
	_pile(plane, thickness, wood, 0)


func _shadow(radius: float) -> void:
	for i in range(3):
		draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.48))
		draw_circle(Vector2.ZERO, radius * (1.0 + 0.16 * i), Color(0.07, 0.035, 0.10, 0.24))
	draw_set_transform(Vector2.ZERO)


func _disc(radius: int, base: int, height: int, color: Color) -> void:
	var plane := Transform2D(Vector2.RIGHT * radius / 32, Vector2.DOWN * radius / 64, Vector2.UP * base)
	_pile(plane, height, color, 64)


func _pile(plane: Transform2D, height: int, pigment: Color, row: int) -> void:
	# A single transform batches every section of the stack; advance one screen
	# pixel in the local texture plane instead of changing the transform per draw.
	var rise := plane.affine_inverse().basis_xform(Vector2.UP)
	var footprint := Rect2(-32, -32, 64, 64)
	var slice := Rect2(0, row, 64, 64)
	draw_set_transform_matrix(plane)
	for level in range(height):
		var shade := 0.32 * (1.0 - float(level) / height)
		draw_texture_rect_region(SECTIONS, footprint, slice, pigment.darkened(shade))
		footprint.position += rise
	slice.position.x = 64
	draw_texture_rect_region(SECTIONS, footprint, slice, pigment.lightened(0.08))
	draw_set_transform(Vector2.ZERO)
