extends Control
var state: Dictionary = {}
var vision: Dictionary = {}
func _ready() -> void:
	custom_minimum_size = Vector2(100,100)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func refresh(data: Dictionary, vis: Dictionary) -> void:
	state = data
	vision = vis
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,Vector2(100,100)),Color("#121819"))
	if state.is_empty() or state.mode != "explore":
		return
	var z = state.zones[state.zone_index-1]
	for p in z.seen:
		if z.floor.has(p):
			draw_rect(Rect2(Vector2(p*3)+Vector2(2,2),Vector2(3,3)),Color("#8a9e8e") if vision.has(p) else Color("#414d48"))
	for p in [z.entry,z.exit]:
		if z.seen.has(p):
			draw_rect(Rect2(Vector2(p*3)+Vector2(2,2),Vector2(3,3)),Color("#d6bf78"))
	draw_rect(Rect2(Vector2(state.player.pos*3)+Vector2(2,2),Vector2(3,3)),Color("#f4f2d7"))
