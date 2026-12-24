extends SceneTree
## 자동 플레이 테스트. 맵 데이터로 목적지를 선택하지만 실제 턴과 이동/공격 API만 사용.
const R = preload("res://scripts/core/rules.gd")
const D = preload("res://scripts/world/dungeon.gd")
const I = preload("res://scripts/inventory/inventory.gd")
const C = preload("res://scripts/combat/combat.gd")
func _initialize():
	call_deferred("run")
func run():
	var wins = 0
	for trial in range(10):
		var g = load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		await process_frame
		g.rng.seed = 1000+trial
		g.on_action("primary",null)
		g.on_action("weapon","ranged")
		var steps = 0
		while g.state.mode=="explore" and steps<1200:
			steps += 1
			var z = g.zone()
			var p = g.state.player
			if p.hp <= 22 and I.count(p.bag,"bandage")>0:
				g.on_action("heal",null)
				continue
			var attacked = false
			for enemy in z.enemies:
				if g.vision.has(enemy.pos) and R.distance(p.pos,enemy.pos)<=C.weapon(p).range and D.line_clear(z,p.pos,enemy.pos):
					g.on_cell(enemy.pos)
					attacked = true
					break
			if attacked:
				continue
			var dest = z.exit
			# 지나가는 도중 근처 상자나 전리품을 수집.
			for cell in z.props:
				if z.props[cell].kind=="chest" and g.vision.has(cell) and R.distance(cell,p.pos)<=3:
					dest = cell
					break
			if dest==z.exit:
				for cell in z.loot:
					if g.vision.has(cell) and R.distance(cell,p.pos)<=2 and I.resource_total(p.bag)<R.RESOURCE_LIMIT and cell!=p.pos:
						dest = cell
						break
			if p.pos==dest:
				g.on_cell(dest)
				if g.state.mode!="explore" or g.zone()!=z:
					continue
				if not z.boss_defeated and g.state.zone_index==5:
					g.on_action("wait",null)
				continue
			var route = D.path(z,p.pos,dest,p.pos)
			if route.size()<2:
				var empty = z.duplicate(false)
				empty.enemies = []
				route = D.path(empty,p.pos,dest,p.pos)
			if route.size()>1:
				g.on_cell(route[1])
				g.stop_walk()
			else:
				g.on_action("wait",null)
		if g.state.mode=="base":
			wins+=1
		print("Journey ",trial," : ",g.state.mode," zone ",g.state.zone_index," hp ",g.state.player.hp," steps ",steps)
		g.queue_free()
		await process_frame
	print("JOURNEY: ",wins,"/10 completed")
	quit(0 if wins>=8 else 1)
