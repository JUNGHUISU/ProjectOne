extends RefCounted
const R = preload("res://scripts/core/rules.gd")

## 인벤토리 항목은 딕셔너리. 장비 옵션은 감정 후에만 사용.
static func make(id: String, qty: int = 1, identified: bool = true, bonus: int = 0) -> Dictionary:
	return {"id":id, "qty":qty, "identified":identified, "bonus":bonus}

static func name_of(item: Dictionary) -> String:
	if not item.get("identified", true):
		return "미확인 " + R.SLOT_NAMES.get(R.ITEMS[item.id].get("slot",""),"장비") + " 장비"
	var title = R.item_name(item.id)
	if item.get("bonus", 0) > 0:
		title += " +" + str(item.bonus)
	if item.qty > 1:
		title += " ×" + str(item.qty)
	return title

static func count(items: Array, id: String) -> int:
	var n = 0
	for item in items:
		if item.id == id:
			n += item.qty
	return n

static func resource_total(items: Array) -> int:
	var n = 0
	for id in R.RESOURCES:
		n += count(items, id)
	return n

## 일부만 들어갈 경우 실제 추가된 수량 반환.
static func add(items: Array, item: Dictionary, capacity: int, limit: int = 999999) -> int:
	var remaining: int = item.qty
	if item.id in R.RESOURCES:
		remaining = mini(remaining, maxi(0, limit-resource_total(items)))
	var allowed = remaining
	var stackable = R.ITEMS[item.id].kind != "gear"
	if stackable:
		for row in items:
			if row.id == item.id and remaining > 0:
				var n = mini(R.MAX_STACK-row.qty, remaining)
				row.qty += n
				remaining -= n
	while remaining > 0 and items.size() < capacity:
		var row = item.duplicate(true)
		row.qty = mini(R.MAX_STACK if stackable else 1, remaining)
		items.append(row)
		remaining -= row.qty
	return allowed-remaining

static func remove(items: Array, index: int, qty: int) -> void:
	if index < 0 or index >= items.size():
		return
	items[index].qty -= qty
	if items[index].qty <= 0:
		items.remove_at(index)

static func spend(items: Array, id: String, qty: int) -> bool:
	if count(items,id) < qty:
		return false
	for i in range(items.size()-1,-1,-1):
		if items[i].id == id:
			var n = mini(qty,items[i].qty)
			remove(items,i,n)
			qty -= n
			if qty == 0:
				return true
	return true

## 툴팁/가방 정보에서 사용하는 장비 설명.
static func describe(item: Dictionary) -> String:
	if item.is_empty():
		return "아이템을 선택하십시오."
	var def = R.ITEMS[item.id]
	if not item.identified:
		return "기지에서 감정 후 착용 가능합니다."
	if def.kind == "resource":
		return "%s · 건설 재료" % def.name
	if def.kind == "consumable":
		return "체력 %d 회복" % def.heal
	if def.has("power"):
		return "공격 %d · 명중 %d%% · 사거리 %d" % [def.power+item.bonus,def.hit,def.range]
	if def.has("def"):
		return "방어 %d · %s 3부위 착용 시 방어 +2" % [def.def+item.bonus,def.get("set","")]
	return "명중 +%d%%" % [def.get("hit_bonus",0)+item.bonus]
