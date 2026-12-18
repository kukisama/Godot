extends RefCounted

const SpriteStackDefinition := preload("res://sprite_stack_definition.gd")

var definition: SpriteStackDefinition
var _regions: Array[Rect2] = []
var _destination: Rect2
var _plane: Transform2D
var _step: Vector2


func _init(data: SpriteStackDefinition) -> void:
	definition = data
	var size := data.slice_size
	var columns := data.atlas.get_width() / size.x
	_destination = Rect2(-data.pivot, Vector2(size))
	for i in data.slice_count:
		var cell := Vector2i(i % columns, i / columns)
		_regions.append(Rect2(cell * size, size))


func set_pose(plane: Transform2D, drift: Vector2, spread: Vector2, gap: float) -> void:
	_plane = plane
	_step = (Vector2.UP * definition.layer_spacing + drift).lerp(spread, gap)


func anchor(index: int, point := Vector2.ZERO) -> Vector2:
	var origin := (_plane.origin + index * _step).round()
	return origin + _plane.basis_xform(point).round()


# Draw on the owner's canvas so independent sprites can sit between ranges of slices.
func draw_layers(canvas: CanvasItem, first: int, end: int) -> void:
	var transform := _plane
	for i in range(first, end):
		transform.origin = anchor(i)
		canvas.draw_set_transform_matrix(transform)
		canvas.draw_texture_rect_region(definition.atlas, _destination, _regions[i])
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
