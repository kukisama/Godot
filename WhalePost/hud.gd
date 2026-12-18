extends "res://pixels.gd"


func _chart(point: Vector2) -> Vector2:
	return Vector2(360, 30) + point / get_parent().EDGE * Vector2(31, 22)


func _draw() -> void:
	var ocean := get_parent()
	var pilot = ocean.active
	var title := "WHALE" if pilot == ocean.whale else "BOAT"
	var mode := "STACK" if pilot.expanded else "ORBIT" if pilot.inspection else "REST" if pilot.stopped else "SAIL"
	_box(Vector2(5, 5), 122, 15, INK)
	_text(Vector2(10, 9), "WHALE POST", CREAM)
	_text(Vector2(77, 9), title, SUN)
	_box(Vector2(112, 8), 11, 9, DEEP)
	var cursor := Vector2(117, 12)
	var front := Vector2.from_angle(pilot.angle)
	draw_colored_polygon([cursor + front * 5, cursor + front.rotated(2.35) * 4, cursor + front.rotated(-2.35) * 4], SUN)
	_box(Vector2(5, 21), 41, 12, INK)
	_text(Vector2(10, 23), mode, TEAL)
	_box(Vector2(325, 5), 70, 51, INK)
	_box(Vector2(327, 7), 66, 47, DEEP)
	for rock in pilot.REEFS:
		_box(_chart(Vector2(rock) * pilot.CELL) - Vector2.ONE, 2, 2, INK)
	var corner := _chart(ocean.camera - ocean.FOCUS / PROJECTION)
	draw_rect(Rect2(corner.round(), Vector2(9, 10)), TEAL, false, 1)
	for obj in [ocean.boat, ocean.whale]:
		var p := _chart(obj.at)
		_box(p - Vector2(2, 2), 5, 5, INK)
		_box(p - Vector2.ONE, 3, 3, SUN if obj == pilot else CREAM)
	_box(Vector2(5, 233), 390, 13, INK)
	for item in [[11, "TAB", "SWAP"], [74, "ARROWS", "STEER"], [160, "SPACE", "REST"], [233, "E", "STACK"], [285, "CLICK", "SAIL"], [358, "R", "GO"]]:
		_text(Vector2(item[0], 236), item[1], SUN)
		_text(Vector2(item[0] + item[1].length() * 6 + 4, 236), item[2], CREAM)
