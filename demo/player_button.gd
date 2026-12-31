class_name PlayerButton
extends Button
## A button with a music player's icon on it, drawn here so that it looks the same everywhere, the web included.

enum Icon { REWIND, PLAY, PAUSE, FORWARD, STOP }

@export var intIcon: Icon = Icon.PLAY:
	set(intValue):
		intIcon = intValue
		queue_redraw()


func _draw() -> void:
	var vc2Middle: Vector2 = size * 0.5
	var fltHalf: float = size.y * 0.24
	match intIcon:
		Icon.PLAY:
			_triangle(vc2Middle, fltHalf, 1.0)
		Icon.PAUSE:
			for fltSide: float in [-1.0, 1.0]:
				draw_rect(Rect2(vc2Middle.x + fltSide * fltHalf * 0.55 - fltHalf * 0.25, vc2Middle.y - fltHalf, fltHalf * 0.5, fltHalf * 2.0), Color.WHITE)
		Icon.REWIND:
			_skip(vc2Middle, fltHalf, -1.0)
		Icon.FORWARD:
			_skip(vc2Middle, fltHalf, 1.0)
		Icon.STOP:
			draw_rect(Rect2(vc2Middle - Vector2.ONE * fltHalf * 0.85, Vector2.ONE * fltHalf * 1.7), Color.WHITE)


## Pointing right (1) or left (-1).
func _triangle(vc2Middle: Vector2, fltHalf: float, fltWay: float) -> void:
	draw_colored_polygon(PackedVector2Array([vc2Middle + Vector2(-0.8 * fltWay, -1.0) * fltHalf, vc2Middle + Vector2(fltWay, 0.0) * fltHalf,
		vc2Middle + Vector2(-0.8 * fltWay, 1.0) * fltHalf]), Color.WHITE)


## A triangle against a bar.
func _skip(vc2Middle: Vector2, fltHalf: float, fltWay: float) -> void:
	_triangle(vc2Middle - Vector2(fltWay * fltHalf * 0.2, 0.0), fltHalf, fltWay)
	draw_rect(Rect2(vc2Middle.x + fltWay * fltHalf - fltHalf * 0.2, vc2Middle.y - fltHalf, fltHalf * 0.4, fltHalf * 2.0), Color.WHITE)
