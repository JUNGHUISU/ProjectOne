extends Control
## 모델 상태를 그리기만 하는 뷰. 클릭은 게임 컨트롤러로 전달.
signal cell_clicked(cell: Vector2i)
const R = preload("res://scripts/core/rules.gd")
const D = preload("res://scripts/world/dungeon.gd")
var data: Dictionary = {}
var visible_cells: Dictionary = {}
var target = Vector2i(-1,-1)
var selected = Vector2i(-1,-1)
var tex: Dictionary = {}

func _ready() -> void:
	custom_minimum_size = Vector2(640,640)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for id in ["floor","wall","player","dog","cat","bird","civilian","boss","chest","rubble","door","barrel","loot","exit","warehouse","medical","workshop"]:
		tex[id] = load("res://assets/art/%s.png" % id)

func update_view(state: Dictionary, vis: Dictionary, dest: Vector2i, building: Vector2i) -> void:
	data = state
	visible_cells = vis
	target = dest
	selected = building
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not data.is_empty():
		var tile = 40 if data.mode == "base" else 20
		var p = Vector2i(floori(event.position.x/tile),floori(event.position.y/tile))
		cell_clicked.emit(p)
		accept_event()

func rect_at(p: Vector2i, tile: int) -> Rect2:
	return Rect2(Vector2(p*tile),Vector2(tile,tile))

func sprite(id: String, rect: Rect2, tint: Color = Color.WHITE) -> void:
	draw_texture_rect(tex[id],rect,false,tint)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,Vector2(640,640)),Color("#151c1e"))
	if data.is_empty():
		return
	if data.mode == "base":
		draw_base()
		return
	if data.zones.is_empty():
		return
	var z = data.zones[data.zone_index-1]
	for p in z.seen:
		var rect = rect_at(p,20)
		var live = visible_cells.has(p)
		var shade = Color.WHITE if live else Color(0.36,0.39,0.40)
		if z.floor.has(p):
			sprite("floor",rect,shade)
			if z.hazards.has(p) and live:
				var danger = {"mine":Color("#b07a50"),"electric":Color("#d1c16d"),"gas":Color("#748f57"),"radiation":Color("#a7a251")}
				draw_rect(rect.grow(-2),danger[z.hazards[p]],false,2)
				draw_line(rect.position+Vector2(5,15),rect.position+Vector2(15,5),danger[z.hazards[p]],2)
			if p == z.entry or p == z.exit:
				sprite("exit",rect,shade)
				draw_rect(rect.grow(-1),Color("#b8c98a") if p == z.exit else Color("#7ba9bc"),false,1)
			if z.props.has(p):
				sprite(z.props[p].kind,rect,shade)
			if z.loot.has(p) and live:
				sprite("loot",rect)
		else:
			sprite("wall",rect,shade)
	for enemy in z.enemies:
		if visible_cells.has(enemy.pos):
			var rect = rect_at(enemy.pos,20)
			sprite(enemy.id,rect)
			var frac = float(enemy.hp)/R.ENEMIES[enemy.id].hp
			draw_rect(Rect2(rect.position+Vector2(2,1),Vector2(16,2)),Color("#382925"))
			draw_rect(Rect2(rect.position+Vector2(2,1),Vector2(16*frac,2)),Color("#e58e7d"))
	if target != Vector2i(-1,-1):
		draw_rect(rect_at(target,20).grow(-1),Color("#e0c88a"),false,1)
	sprite("player",rect_at(data.player.pos,20))
	draw_rect(rect_at(data.player.pos,20).grow(-1),Color("#9cbf98"),false,1)

func draw_base() -> void:
	for y in range(R.BASE_SIZE.y):
		for x in range(R.BASE_SIZE.x):
			var p = Vector2i(x,y)
			var rect = rect_at(p,40)
			if y < 2 or x == 0 or x == 15 or y == 15:
				sprite("wall",rect)
			elif not preload("res://scripts/base/base_state.gd").valid_cell(p):
				draw_rect(rect,Color("#293336"))
				draw_line(rect.position+Vector2(0,9),rect.position+Vector2(40,9),Color("#686b62"),3)
				draw_line(rect.position+Vector2(0,30),rect.position+Vector2(40,30),Color("#686b62"),3)
				draw_line(rect.position+Vector2(20,4),rect.position+Vector2(20,36),Color("#444b47"),3)
			else:
				sprite("floor",rect,Color("#b1b7a4"))
				draw_rect(rect,Color("#343e3b"),false,1)
	for p in data.base.buildings:
		var b = data.base.buildings[p]
		var rect = rect_at(p,40)
		sprite(b.id,rect)
		draw_rect(Rect2(rect.position+Vector2(4,32),Vector2(b.level*9,4)),Color("#e2c77d"))
	if selected != Vector2i(-1,-1):
		draw_rect(rect_at(selected,40).grow(-1),Color("#e0c88a"),false,3)
	sprite("player",rect_at(Vector2i(1,7),40))
