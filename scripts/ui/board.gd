extends Control

signal cell_clicked(cell: Vector2i)

const R = preload("res://scripts/core/rules.gd")
const B = preload("res://scripts/base/base_state.gd")

# 탐험 화면 설정
const TILE_SIZE = 48
const VIEW_TILES = 13
const VIEW_MARGIN = Vector2(8, 8)

var data: Dictionary = {}
var visible_cells: Dictionary = {}
var target = Vector2i(-1, -1)
var selected = Vector2i(-1, -1)
var tex: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(640, 640)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true

	for id in [
		"floor", "wall", "player", "dog", "cat", "bird",
		"civilian", "boss", "chest", "rubble", "door",
		"barrel", "loot", "exit", "warehouse",
		"medical", "workshop"
	]:
		tex[id] = load("res://assets/art/%s.png" % id)


func update_view(
	state: Dictionary,
	vis: Dictionary,
	dest: Vector2i,
	building: Vector2i
) -> void:
	data = state
	visible_cells = vis
	target = dest
	selected = building
	queue_redraw()


# 플레이어를 화면 중앙에 배치
func camera_origin() -> Vector2i:
	return data.player.pos - Vector2i(6, 6)


# 화면에 표시할 수 있는 타일인지 검사
func on_screen(p: Vector2i) -> bool:
	var local = p - camera_origin()

	return (
		local.x >= 0 and local.x < VIEW_TILES
		and local.y >= 0 and local.y < VIEW_TILES
	)


# 마우스 화면 좌표를 실제 맵 좌표로 변환
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if data.is_empty():
				return

			var p: Vector2i

			if data.mode == "base":
				p = Vector2i(
					floori(event.position.x / 40),
					floori(event.position.y / 40)
				)
			else:
				var local = event.position - VIEW_MARGIN

				p = Vector2i(
					floori(local.x / TILE_SIZE),
					floori(local.y / TILE_SIZE)
				)

				if (
					p.x < 0 or p.y < 0
					or p.x >= VIEW_TILES
					or p.y >= VIEW_TILES
				):
					return

				p += camera_origin()

			cell_clicked.emit(p)
			accept_event()


func rect_at(p: Vector2i, tile: int) -> Rect2:
	var draw_pos = Vector2(p * tile)

	if data.mode != "base":
		draw_pos = Vector2(
			(p - camera_origin()) * tile
		) + VIEW_MARGIN

	return Rect2(draw_pos, Vector2(tile, tile))


func sprite(
	id: String,
	rect: Rect2,
	tint: Color = Color.WHITE
) -> void:
	draw_texture_rect(tex[id], rect, false, tint)


func _draw() -> void:
	draw_rect(
		Rect2(Vector2.ZERO, Vector2(640, 640)),
		Color("#151c1e")
	)

	if data.is_empty():
		return

	if data.mode == "base":
		draw_base()
		return

	if data.zones.is_empty():
		return

	var z = data.zones[data.zone_index - 1]

	# 지형 그리기
	for p in z.seen:
		if not on_screen(p):
			continue

		var rect = rect_at(p, TILE_SIZE)
		var live = visible_cells.has(p)

		var shade = (
			Color.WHITE
			if live
			else Color(0.36, 0.39, 0.40)
		)

		if z.floor.has(p):
			sprite("floor", rect, shade)

			if z.hazards.has(p) and live:
				var danger = {
					"mine": Color("#b07a50"),
					"electric": Color("#d1c16d"),
					"gas": Color("#748f57"),
					"radiation": Color("#a7a251")
				}

				draw_rect(
					rect.grow(-3),
					danger[z.hazards[p]],
					false,
					3
				)

				draw_line(
					rect.position + Vector2(12, 36),
					rect.position + Vector2(36, 12),
					danger[z.hazards[p]],
					3
				)

			if p == z.entry or p == z.exit:
				sprite("exit", rect, shade)

				draw_rect(
					rect.grow(-1),
					Color("#b8c98a") if p == z.exit
					else Color("#7ba9bc"),
					false,
					2
				)

			if z.props.has(p):
				sprite(z.props[p].kind, rect, shade)

			if z.loot.has(p) and live:
				sprite("loot", rect)

		else:
			sprite("wall", rect, shade)

	# 몬스터 그리기
	for enemy in z.enemies:
		if visible_cells.has(enemy.pos) and on_screen(enemy.pos):
			var rect = rect_at(enemy.pos, TILE_SIZE)

			sprite(enemy.id, rect)

			var frac = (
				float(enemy.hp)
				/ R.ENEMIES[enemy.id].hp
			)

			draw_rect(
				Rect2(
					rect.position + Vector2(3, 2),
					Vector2(42, 4)
				),
				Color("#382925")
			)

			draw_rect(
				Rect2(
					rect.position + Vector2(3, 2),
					Vector2(42 * frac, 4)
				),
				Color("#e58e7d")
			)

	# 이동 목적지 표시
	if target != Vector2i(-1, -1) and on_screen(target):
		draw_rect(
			rect_at(target, TILE_SIZE).grow(-1),
			Color("#e0c88a"),
			false,
			2
		)

	# 플레이어 그리기
	sprite("player", rect_at(data.player.pos, TILE_SIZE))

	draw_rect(
		rect_at(data.player.pos, TILE_SIZE).grow(-1),
		Color("#9cbf98"),
		false,
		2
	)


# 기지 화면은 기존 크기 유지
func draw_base() -> void:
	for y in range(R.BASE_SIZE.y):
		for x in range(R.BASE_SIZE.x):
			var p = Vector2i(x, y)
			var rect = rect_at(p, 40)

			if y < 2 or x == 0 or x == 15 or y == 15:
				sprite("wall", rect)

			elif not B.valid_cell(p):
				draw_rect(rect, Color("#293336"))

				draw_line(
					rect.position + Vector2(0, 9),
					rect.position + Vector2(40, 9),
					Color("#686b62"),
					3
				)

				draw_line(
					rect.position + Vector2(0, 30),
					rect.position + Vector2(40, 30),
					Color("#686b62"),
					3
				)

				draw_line(
					rect.position + Vector2(20, 4),
					rect.position + Vector2(20, 36),
					Color("#444b47"),
					3
				)

			else:
				sprite("floor", rect, Color("#b1b7a4"))

				draw_rect(
					rect,
					Color("#343e3b"),
					false,
					1
				)

	for p in data.base.buildings:
		var b = data.base.buildings[p]
		var rect = rect_at(p, 40)

		sprite(b.id, rect)

		draw_rect(
			Rect2(
				rect.position + Vector2(4, 32),
				Vector2(b.level * 9, 4)
			),
			Color("#e2c77d")
		)

	if selected != Vector2i(-1, -1):
		draw_rect(
			rect_at(selected, 40).grow(-1),
			Color("#e0c88a"),
			false,
			3
		)

	sprite("player", rect_at(Vector2i(1, 7), 40))
