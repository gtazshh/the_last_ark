extends Node2D

func _draw() -> void:
	var card := Rect2(Vector2(-25, -16), Vector2(50, 32))
	draw_rect(card, Color(0.02, 0.22, 0.35, 1.0), true)
	draw_rect(card, Color(0.15, 0.9, 1.0, 1.0), false, 3.0)
	draw_rect(Rect2(Vector2(-17, -7), Vector2(12, 14)), Color(0.1, 0.85, 1.0, 1.0), false, 2.0)
	draw_line(Vector2(2, -6), Vector2(17, -6), Color(0.4, 0.95, 1.0), 2.0)
	draw_line(Vector2(2, 0), Vector2(17, 0), Color(0.4, 0.95, 1.0), 2.0)
	draw_line(Vector2(2, 6), Vector2(12, 6), Color(0.4, 0.95, 1.0), 2.0)
