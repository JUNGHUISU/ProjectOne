extends SceneTree
## 실행: godot --headless --path . --script tests/smoke_test.gd
const R = preload("res://scripts/core/rules.gd")
const D = preload("res://scripts/world/dungeon.gd")
const C = preload("res://scripts/combat/combat.gd")
const I = preload("res://scripts/inventory/inventory.gd")
const B = preload("res://scripts/base/base_state.gd")
const Save = preload("res://scripts/core/save_manager.gd")
var checks = 0
var failures = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, title: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: "+title)

func run() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 19291
	for n in range(100):
		var z = D.generate(n%5+1,rng)
		var enemies = z.enemies.duplicate(true)
		z.enemies.clear()
		check(D.path(z,z.entry,z.exit,z.entry).size()>1,"random map connectivity "+str(n))
		z.enemies = enemies
		for enemy in z.enemies:
			check(z.floor.has(enemy.pos),"valid enemy tile")
		for pos in z.props:
			check(z.floor.has(pos),"valid prop tile")
		for pos in z.hazards:
			check(z.floor.has(pos),"valid hazard tile")
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rng.seed = 12345
	check(g.state.mode=="base","initial base")
	check(g.state.player.hp==40,"initial HP")
	g.on_action("primary",null)
	check(g.state.mode=="explore" and g.state.zone_index==1,"begin expedition")
	var z = g.zone()
	var p = g.state.player
	check(g.vision.has(p.pos),"fog reveals player")
	var start: Vector2i = p.pos
	var candidate = start+Vector2i(1,0)
	check(z.floor.has(candidate),"adjacent room floor")
	g.on_cell(candidate)
	check(p.pos==candidate and z.turn==1,"click moves one tile and spends one turn")
	g.on_action("wait",null)
	check(z.turn==2,"wait consumes turn")
	g.on_action("weapon","ranged")
	check(p.weapon=="ranged" and z.turn==2,"weapon selection is free")
	g.on_action("weapon","melee")
	z.enemies = [{"id":"dog","pos":start,"hp":1,"alert":true}]
	for i in range(10):
		if z.enemies.is_empty():
			break
		g.on_cell(start)
	check(z.enemies.is_empty() and p.xp>0,"combat and experience")
	g.on_action("heal",null)
	check(p.hp>0,"heal action")
	# Verify loot and inventory, preserving state across previous-zone navigation.
	z.loot[candidate] = [I.make("scrap",12),I.make("wood",12),I.make("cloth",12),I.make("parts",12)]
	g.collect_at(candidate)
	check(I.count(p.bag,"scrap")>=12,"loot collection")
	for index in range(1,5):
		g.state.player.pos = g.zone().exit
		g.refresh()
		g.on_cell(g.zone().exit)
		check(g.state.zone_index==index+1,"next zone "+str(index))
		if index==1:
			g.on_cell(g.zone().entry)
			check(g.state.zone_index==1 and g.zone().turn>=2,"previous zone preserved")
			g.on_cell(g.zone().exit)
			check(g.state.zone_index==2,"return to second zone")
	var boss_zone = g.zone()
	check(boss_zone.enemies.any(func(e):return e.id=="boss"),"fifth zone boss exists")
	g.state.player.pos = boss_zone.exit
	g.refresh()
	g.on_cell(boss_zone.exit)
	check(g.state.mode=="explore","boss exit locked")
	var bp = boss_zone.exit+Vector2i(1,0)
	boss_zone.enemies = [{"id":"boss","pos":bp,"hp":1,"alert":true}]
	g.state.player.hp = C.max_hp(p,g.state.base)
	g.refresh()
	for i in range(10):
		if boss_zone.boss_defeated:
			break
		g.on_cell(bp)
	check(boss_zone.boss_defeated,"boss death unlocks base")
	g.on_cell(boss_zone.exit)
	check(g.state.mode=="base" and g.state.completed==1,"base return")
	g.on_action("build","medical")
	g.on_cell(Vector2i(4,4))
	check(B.level(g.state.base,"medical")==1 and C.max_hp(p,g.state.base)>40,"medical build stat bonus")
	# Upgrade cost needs level twice the first cost; add test materials.
	I.add(p.bag,I.make("cloth",15),20,60)
	I.add(p.bag,I.make("scrap",10),20,60)
	g.on_action("upgrade",null)
	check(B.level(g.state.base,"medical")==2,"medical upgrade")
	var slot = p.bag.find_custom(func(item):return item.id=="wood")
	g.on_action("deposit",slot)
	check(I.count(g.state.base.storage,"wood")>0,"base storage")
	check(Save.save(g.state,"user://project_one_smoke.dat"),"manual save")
	var restored = Save.load_game("user://project_one_smoke.dat")
	check(restored.base.buildings.has(Vector2i(4,4)) and restored.mode=="base","manual load preserves Vector2i")
	DirAccess.remove_absolute("user://project_one_smoke.dat")
	g.start_run()
	g.state.player.hp=0
	g.finish_turn()
	check(g.state.mode=="dead","death state")
	g.on_action("primary",null)
	check(g.state.mode=="base" and g.state.player.level==1 and B.level(g.state.base,"medical")==2 and I.count(g.state.base.storage,"wood")>0,"death resets player, keeps base/storage")
	check(g.state.player.hp==C.max_hp(g.state.player,g.state.base),"persistent stat bonus")
	print("SMOKE TEST: %d checks, %d failures" % [checks,failures])
	g.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
