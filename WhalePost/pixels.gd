extends Node2D

const CREW := preload("res://art/crew.png")
const INK := Color("141a40")
const CREAM := Color("fff0ca")
const SUN := Color("ffdb47")
const TEAL := Color("53dfdf")
const SEA := Color("0799b3")
const DEEP := Color("087fa1")
const SQUASH := 0.53
const PROJECTION := Vector2(1, SQUASH)


func _box(p: Vector2, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(p.round(), Vector2(w, h)), color)


func _sprite(p: Vector2, x: int, y: int, w: int, h: int, tint := Color.WHITE) -> void:
	draw_texture_rect_region(CREW, Rect2(p.round(), Vector2(w, h)), Rect2(x, y, w, h), tint)


func _text(p: Vector2, value: String, color: Color) -> void:
	for i in value.length():
		var k := value.unicode_at(i) - 65
		if k >= 0:
			_sprite(p + Vector2(6 * i, 0), k % 16 * 6, 21 + k / 16 * 9, 5, 7, color)
