extends RefCounted
## 랜덤 맵, 이동 가능 여부, 경로 탐색 및 시야 계산.
const R = preload("res://scripts/core/rules.gd")
const I = preload("res://scripts/inventory/inventory.gd")

static func carve_room(floor: Dictionary, room: Rect2i) -> void:
	for x in range(room.position.x,room.end.x):
		for y in range(room.position.y,room.end.y):
			floor[Vector2i(x,y)] = true

static func corridor(floor: Dictionary, a: Vector2i, b: Vector2i) -> void:
	var p = a
	floor[p] = true
	while p.x != b.x:
		p.x += signi(b.x-p.x)
		floor[p] = true
	while p.y != b.y:
		p.y += signi(b.y-p.y)
		floor[p] = true

static func pick_free(cells: Array, occupied: Dictionary, rng: RandomNumberGenerator) -> Vector2i:
	var available = []
	for p in cells:
		if not occupied.has(p):
			available.append(p)
	if available.is_empty():
		return Vector2i(-1,-1)
	var p = available[rng.randi_range(0,available.size()-1)]
	occupied[p] = true
	return p

static func generate(index: int, rng: RandomNumberGenerator) -> Dictionary:
	var floor = {}
	var rooms = []
	# 네 개 블록에 서로 다른 크기의 폐허 방을 생성. 복도로 모두 연결.
	for origin in [Vector2i(2,2),Vector2i(17,2),Vector2i(17,17),Vector2i(2,17)]:
		var pos = origin + Vector2i(rng.randi_range(0,3),rng.randi_range(0,3))
		var size = Vector2i(rng.randi_range(8,10),rng.randi_range(8,10))
		var room = Rect2i(pos,size)
		rooms.append(room)
		carve_room(floor,room)
	for n in range(rooms.size()-1):
		corridor(floor,rooms[n].get_center(),rooms[n+1].get_center())
	if rng.randf() < 0.5:
		corridor(floor,rooms[0].get_center(),rooms[3].get_center())
	var entry: Vector2i = rooms[0].get_center()
	var exit: Vector2i = rooms[3].get_center()
	var occupied = {}
	occupied[entry] = true
	occupied[exit] = true
	var candidates = []
	for p in floor:
		if R.distance(p,entry) > 3:
			candidates.append(p)
	var z = {"floor":floor,"entry":entry,"exit":exit,"enemies":[],"loot":{},
		"props":{},"hazards":{},"seen":{},"turn":0,"boss_defeated":false}
	for n in range(3 if index < 5 else 2):
		var p = pick_free(candidates,occupied,rng)
		var id = ["dog","cat","bird","civilian"][rng.randi_range(0,3)]
		z.enemies.append({"id":id,"pos":p,"hp":R.ENEMIES[id].hp,"alert":false})
	if index == R.ZONE_COUNT:
		var p = pick_free([exit+Vector2i(1,0),exit+Vector2i(0,1),exit+Vector2i(-1,0)],occupied,rng)
		z.enemies.append({"id":"boss","pos":p,"hp":R.ENEMIES.boss.hp,"alert":false})
	for n in range(4):
		var p = pick_free(candidates,occupied,rng)
		var id = R.RESOURCES[rng.randi_range(0,3)]
		var loot = [I.make(id,rng.randi_range(3,6))]
		if rng.randf() < 0.55:
			var gear = ["shovel","blade","rifle","helmet","vest","pants","charm"][rng.randi_range(0,6)]
			loot.append(I.make(gear,1,false,rng.randi_range(0,2)))
		else:
			loot.append(I.make("bandage",1))
		z.props[p] = {"kind":"chest","items":loot}
	var safe_props = []
	for p in candidates:
		var safe = true
		for offset in R.DIRECTIONS:
			if not floor.has(p+offset):
				safe = false
		if safe:
			safe_props.append(p)
	var door_cells = []
	for p in candidates:
		var horizontal = floor.has(p+Vector2i(1,0)) and floor.has(p+Vector2i(-1,0))
		var vertical = floor.has(p+Vector2i(0,1)) and floor.has(p+Vector2i(0,-1))
		if (horizontal and not floor.has(p+Vector2i(0,1)) and not floor.has(p+Vector2i(0,-1))) or (vertical and not floor.has(p+Vector2i(1,0)) and not floor.has(p+Vector2i(-1,0))):
			door_cells.append(p)
	for kind in ["rubble","door","barrel"]:
		var p = pick_free(door_cells if kind=="door" else safe_props,occupied,rng)
		if p == Vector2i(-1,-1):
			p = pick_free(safe_props,occupied,rng)
		z.props[p] = {"kind":kind}
		if kind == "rubble":
			z.props[p].items = [I.make("scrap",3),I.make("wood",2)]
	for kind in ["mine","electric","gas","radiation"]:
		var p = pick_free(candidates,occupied,rng)
		z.hazards[p] = kind
	return z

static func enemy_at(z: Dictionary, p: Vector2i) -> int:
	for i in range(z.enemies.size()):
		if z.enemies[i].pos == p:
			return i
	return -1

static func blocked(z: Dictionary, p: Vector2i) -> bool:
	return not z.floor.has(p) or z.props.get(p,{}).get("kind","") == "barrel"

static func opaque(z: Dictionary, p: Vector2i) -> bool:
	return not z.floor.has(p) or z.props.get(p,{}).get("kind","") == "door"

static func line_clear(z: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	var steps = R.distance(a,b)
	if steps <= 1:
		if a.x != b.x and a.y != b.y:
			return z.floor.has(Vector2i(a.x,b.y)) and z.floor.has(Vector2i(b.x,a.y))
		return true
	var last = a
	for i in range(1,steps+1):
		var p = Vector2i(roundi(lerpf(a.x,b.x,float(i)/steps)),roundi(lerpf(a.y,b.y,float(i)/steps)))
		if p.x != last.x and p.y != last.y:
			if opaque(z,Vector2i(p.x,last.y)) or opaque(z,Vector2i(last.x,p.y)):
				return false
		if p != b and opaque(z,p):
			return false
		last = p
	return true

static func visible(z: Dictionary, p: Vector2i) -> Dictionary:
	var result = {}
	for x in range(maxi(0,p.x-R.VISION),mini(R.MAP_SIZE.x,p.x+R.VISION+1)):
		for y in range(maxi(0,p.y-R.VISION),mini(R.MAP_SIZE.y,p.y+R.VISION+1)):
			var cell = Vector2i(x,y)
			if line_clear(z,p,cell):
				result[cell] = true
				z.seen[cell] = true
	return result

static func path(z: Dictionary, a: Vector2i, b: Vector2i, player: Vector2i, enemy_move: bool=false) -> Array[Vector2i]:
	if not z.floor.has(a) or not z.floor.has(b) or blocked(z,b):
		return []
	var grid = AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO,R.MAP_SIZE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_CHEBYSHEV
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_CHEBYSHEV
	grid.update()
	for x in range(R.MAP_SIZE.x):
		for y in range(R.MAP_SIZE.y):
			var p = Vector2i(x,y)
			if blocked(z,p):
				grid.set_point_solid(p)
	for e in z.enemies:
		if e.pos != a and e.pos != b:
			grid.set_point_solid(e.pos)
	if not enemy_move and enemy_at(z,b) >= 0:
		return []
	if enemy_move and player != b and player != a:
		grid.set_point_solid(player)
	return grid.get_id_path(a,b)
