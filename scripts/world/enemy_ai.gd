extends RefCounted
const R = preload("res://scripts/core/rules.gd")
const D = preload("res://scripts/world/dungeon.gd")
const C = preload("res://scripts/combat/combat.gd")

## 플레이어가 한 번 행동하면 살아 있는 적 모두 한 번씩 행동.
static func take_turn(z: Dictionary, player: Dictionary, rng: RandomNumberGenerator, noise: int) -> Array[String]:
	var messages: Array[String] = []
	z.turn += 1
	for enemy in z.enemies:
		if player.hp <= 0:
			break
		var p: Vector2i = enemy.pos
		var target: Vector2i = player.pos
		var dist = R.distance(p,target)
		if (dist <= 6 and D.line_clear(z,p,target)) or (noise > 0 and dist <= noise):
			enemy.alert = true
		if enemy.alert:
			if dist <= 1 and D.line_clear(z,p,target):
				messages.append(C.enemy_attack(player,enemy,rng))
			else:
				var route = D.path(z,p,target,target,true)
				if route.size() > 1 and route[1] != target and D.enemy_at(z,route[1]) < 0:
					var dest = route[1]
					if z.props.get(dest,{}).get("kind","") == "door":
						z.props.erase(dest)
					else:
						enemy.pos = dest
		elif z.turn % 3 == 0 and rng.randf() < 0.7:
			var dest = p + R.DIRECTIONS[rng.randi_range(0,R.DIRECTIONS.size()-1)]
			if not D.blocked(z,dest) and D.enemy_at(z,dest)<0 and dest != target and not D.opaque(z,dest) and D.line_clear(z,p,dest):
				enemy.pos = dest
	return messages
