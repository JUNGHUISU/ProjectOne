extends RefCounted
## 게임 전체에서 공유하는 설정. 밸런스 수정은 여기부터.
const MAP_SIZE = Vector2i(32, 32)
const BASE_SIZE = Vector2i(16, 16)
const ZONE_COUNT = 5
const MAX_LEVEL = 5
const INVENTORY_SLOTS = 20
const RESOURCE_LIMIT = 60
const MAX_STACK = 99
const VISION = 7
const NOISE_RANGE = 9
const WALK_INTERVAL = 0.10
const DIRECTIONS = [
	Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1),
	Vector2i(1,1), Vector2i(-1,-1), Vector2i(1,-1), Vector2i(-1,1)
]
const RESOURCES = ["scrap", "wood", "parts", "cloth"]
const SLOT_NAMES = {"head":"머리", "body":"몸통", "legs":"바지", "melee":"근접", "ranged":"원거리", "pocket":"호주머니"}
const ITEMS = {
	"scrap":{"name":"고철","kind":"resource"},
	"wood":{"name":"목재","kind":"resource"},
	"parts":{"name":"전자부품","kind":"resource"},
	"cloth":{"name":"천","kind":"resource"},
	"bandage":{"name":"붕대","kind":"consumable","heal":12},
	"bat":{"name":"야구방망이","kind":"gear","slot":"melee","power":7,"hit":85,"range":1},
	"shovel":{"name":"삽","kind":"gear","slot":"melee","power":9,"hit":78,"range":1},
	"blade":{"name":"검","kind":"gear","slot":"melee","power":12,"hit":80,"range":1},
	"pistol":{"name":"권총","kind":"gear","slot":"ranged","power":8,"hit":78,"range":5},
	"rifle":{"name":"소총","kind":"gear","slot":"ranged","power":11,"hit":72,"range":7},
	"helmet":{"name":"방독 헬멧","kind":"gear","slot":"head","def":1,"set":"방호복"},
	"vest":{"name":"방호 조끼","kind":"gear","slot":"body","def":2,"set":"방호복"},
	"pants":{"name":"방호 바지","kind":"gear","slot":"legs","def":1,"set":"방호복"},
	"charm":{"name":"군용 표식","kind":"gear","slot":"pocket","hit_bonus":5}
}
const ENEMIES = {
	"dog":{"name":"변이 개","hp":12,"attack":4,"xp":4},
	"cat":{"name":"변이 고양이","hp":9,"attack":3,"xp":3},
	"bird":{"name":"변이 비둘기","hp":8,"attack":3,"xp":3},
	"civilian":{"name":"변이 민간인","hp":16,"attack":5,"xp":5},
	"boss":{"name":"삼두 변이견","hp":36,"attack":8,"xp":12}
}
const BUILDINGS = {
	"warehouse":{"name":"창고","cost":{"scrap":5,"wood":4},"max":3,"desc":"창고 슬롯 +12"},
	"medical":{"name":"의료실","cost":{"cloth":5,"scrap":3},"max":3,"desc":"최대 체력 +6"},
	"workshop":{"name":"제작소","cost":{"parts":4,"scrap":5},"max":3,"desc":"명중 +4 / 분해"}
}
static func distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x-b.x), absi(a.y-b.y))

static func item_name(id: String) -> String:
	return ITEMS.get(id, {}).get("name", id)

static func enemy_name(id: String) -> String:
	return ENEMIES.get(id, {}).get("name", id)
