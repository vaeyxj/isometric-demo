extends Node2D

const HIGHLIGHT_COLOR := Color(1.0, 0.92, 0.23, 1.0)
const HIGHLIGHT_WIDTH := 2.0
const LABEL_OFFSET := Vector2(14, 14)

@onready var tile_map: TileMapLayer = $mainTileMap

var _hud_layer: CanvasLayer
var _coord_label: Label
var _hover_outline: Line2D
var _hovered_cell: Vector2i = Vector2i.ZERO
var _has_hover: bool = false


func _ready() -> void:
	_build_hud()
	_build_hover_outline()


func _process(_delta: float) -> void:
	_update_hover()


func _update_hover() -> void:
	var cell := tile_map.local_to_map(tile_map.get_local_mouse_position())
	var has_tile := tile_map.get_cell_source_id(cell) != -1

	if has_tile:
		if not _has_hover or cell != _hovered_cell:
			_hovered_cell = cell
			_has_hover = true
			_hover_outline.position = tile_map.map_to_local(_hovered_cell)
			_hover_outline.visible = true
		_coord_label.visible = true
		_coord_label.text = "(%d, %d)" % [cell.x, cell.y]
		_coord_label.position = get_viewport().get_mouse_position() + LABEL_OFFSET
	elif _has_hover:
		_has_hover = false
		_coord_label.visible = false
		_hover_outline.visible = false


func _build_hover_outline() -> void:
	var ts: Vector2i = tile_map.tile_set.tile_size
	var hw := ts.x * 0.5
	var hh := ts.y * 0.5
	_hover_outline = Line2D.new()
	_hover_outline.default_color = HIGHLIGHT_COLOR
	_hover_outline.width = HIGHLIGHT_WIDTH
	_hover_outline.closed = true
	_hover_outline.z_index = 10
	_hover_outline.visible = false
	_hover_outline.points = PackedVector2Array([
		Vector2(0.0, -hh),
		Vector2(hw, 0.0),
		Vector2(0.0, hh),
		Vector2(-hw, 0.0),
	])
	add_child(_hover_outline)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 100
	add_child(_hud_layer)

	_coord_label = Label.new()
	_coord_label.add_theme_color_override("font_color", Color.WHITE)
	_coord_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_coord_label.add_theme_constant_override("outline_size", 4)
	_coord_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coord_label.visible = false
	_hud_layer.add_child(_coord_label)
