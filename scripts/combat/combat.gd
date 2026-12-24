extends RefCounted
const R = preload("res://scripts/core/rules.gd")
const B = preload("res://scripts/base/base_state.gd")
const I = preload("res://scripts/inventory/inventory.gd")

static func new_player(base: Dictionary) -> Dictionary:
	var p = {
		"pos":Vector2i.ZERO,"hp":40,"level":1,"xp":0,"agility":5,"accuracy":0,
		"bag":[I.make("bandage",3)],
		"gear":{"melee":I.make("bat"),"ranged":I.make("pistol")},
		"weapon":"melee"
	}
	p.hp = max_hp(p,base)
	return p

static func max_hp(p: Dictionary, base: Dictionary) -> int:
	return 40 + (p.level-1)*5 + B.level(base,"medical")*6

static func equipment(p: Dictionary, slot: String) -> Dictionary:
	return p.gear.get(slot,{})

static func weapon(p: Dictionary) -> Dictionary:
	var item = equipment(p,p.weapon)
	if item.is_empty():
		return {"name":"맨손","power":3,"range":1,"hit":85,"bonus":0}
	var data = R.ITEMS[item.id].duplicate()
	data.bonus = item.get("bonus",0) if item.get("identified",true) else 0
	return data

static func defense(p: Dictionary) -> int:
	var n = 0
	var set_pieces = 0
	for item in p.gear.values():
		var data = R.ITEMS[item.id]
		n += data.get("def",0)
		if data.get("def",0) > 0 and item.get("identified",true):
			n += item.get("bonus",0)
		if data.get("set","") == "방호복":
			set_pieces += 1
	return n + (2 if set_pieces == 3 else 0)

static func hit_chance(p: Dictionary, base: Dictionary) -> int:
	var pocket = equipment(p,"pocket")
	var extra = R.ITEMS[pocket.id].get("hit_bonus",0)+pocket.get("bonus",0) if not pocket.is_empty() else 0
	return clampi(weapon(p).hit + p.accuracy + B.level(base,"workshop")*4 + extra, 10, 98)

static func player_attack(p: Dictionary, enemy: Dictionary, base: Dictionary, rng: RandomNumberGenerator) -> String:
	if rng.randi_range(1,100) > hit_chance(p,base):
		return "공격이 빗나갔습니다."
	var critical = rng.randi_range(1,100) <= 12
	var w = weapon(p)
	var damage = w.power + w.bonus + p.level-1
	if critical:
		damage *= 2
	enemy.hp = maxi(0,enemy.hp-damage)
	return "%s에게 %d 피해%s" % [R.enemy_name(enemy.id),damage," (치명타)" if critical else ""]

static func enemy_attack(p: Dictionary, enemy: Dictionary, rng: RandomNumberGenerator) -> String:
	if rng.randi_range(1,100) <= mini(30,p.agility):
		return R.enemy_name(enemy.id) + "의 공격 회피"
	var damage = maxi(1,R.ENEMIES[enemy.id].attack-defense(p))
	p.hp = maxi(0,p.hp-damage)
	return "%s에게 %d 피해를 받았습니다." % [R.enemy_name(enemy.id),damage]

static func grant_xp(p: Dictionary, amount: int, base: Dictionary) -> bool:
	p.xp += amount
	var leveled = false
	while p.level < R.MAX_LEVEL and p.xp >= p.level*8:
		p.xp -= p.level*8
		p.level += 1
		p.accuracy += 2
		p.agility += 2
		p.hp = mini(max_hp(p,base),p.hp+5)
		leveled = true
	return leveled
