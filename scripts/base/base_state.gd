extends RefCounted
const R = preload("res://scripts/core/rules.gd")
const I = preload("res://scripts/inventory/inventory.gd")

static func fresh() -> Dictionary:
	return {"buildings":{}, "storage":[]}

static func level(base: Dictionary, id: String) -> int:
	var n = 0
	for b in base.buildings.values():
		if b.id == id:
			n += b.level
	return n

static func capacity(base: Dictionary) -> int:
	return 12 + 12 * level(base,"warehouse")

static func valid_cell(p: Vector2i) -> bool:
	return p.x >= 2 and p.x < 14 and p.y >= 3 and p.y < 13

static func cost(id: String, next_level: int) -> Dictionary:
	var out = {}
	for key in R.BUILDINGS[id].cost:
		out[key] = R.BUILDINGS[id].cost[key]*next_level
	return out

static func can_pay(base: Dictionary, bag: Array, price: Dictionary) -> bool:
	for key in price:
		if I.count(base.storage,key)+I.count(bag,key) < price[key]:
			return false
	return true

static func pay(base: Dictionary, bag: Array, price: Dictionary) -> bool:
	if not can_pay(base,bag,price):
		return false
	for key in price:
		var n = mini(price[key], I.count(base.storage,key))
		I.spend(base.storage,key,n)
		I.spend(bag,key,price[key]-n)
	return true

static func build(base: Dictionary, bag: Array, id: String, p: Vector2i) -> String:
	if not valid_cell(p):
		return "선로와 벽에는 건설할 수 없습니다."
	if base.buildings.has(p):
		return "이미 건물이 있는 공간입니다."
	if level(base,id) > 0:
		return "시설 종류당 하나만 건설할 수 있습니다."
	if not pay(base,bag,cost(id,1)):
		return "자원이 부족합니다."
	base.buildings[p] = {"id":id,"level":1}
	return R.BUILDINGS[id].name + " 건설 완료"

static func upgrade(base: Dictionary, bag: Array, p: Vector2i) -> String:
	if not base.buildings.has(p):
		return "건물을 선택하십시오."
	var b = base.buildings[p]
	if b.level >= R.BUILDINGS[b.id].max:
		return "이미 최고 레벨입니다."
	if not pay(base,bag,cost(b.id,b.level+1)):
		return "자원이 부족합니다."
	b.level += 1
	return R.BUILDINGS[b.id].name + " Lv." + str(b.level) + " 업그레이드 완료"
