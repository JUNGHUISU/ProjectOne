extends Control
## 게임의 조정자. 입력 → 플레이어 행동 → 적 턴 → 화면 갱신.
const R = preload("res://scripts/core/rules.gd")
const I = preload("res://scripts/inventory/inventory.gd")
const B = preload("res://scripts/base/base_state.gd")
const C = preload("res://scripts/combat/combat.gd")
const D = preload("res://scripts/world/dungeon.gd")
const AI = preload("res://scripts/world/enemy_ai.gd")
const Save = preload("res://scripts/core/save_manager.gd")
const Board = preload("res://scripts/ui/board.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const NONE = Vector2i(-1,-1)
var rng = RandomNumberGenerator.new()
var state: Dictionary = {}
var vision: Dictionary = {}
var log_lines: Array[String] = []
var destination: Vector2i = NONE
var build_kind = ""
var build_cell: Vector2i = NONE
var elapsed = 0.0
var board: Control
var hud: Control
var title_label: Label
var hint: Label

func _ready() -> void:
	rng.randomize()
	make_interface()
	var base = B.fresh()
	state = {"base":base,"player":C.new_player(base),"zones":[],"zone_index":0,"mode":"base","completed":0}
	message("핵전쟁 이후 20년. 지하철에 남은 마지막 군인.")
	message("변이를 억제할 백신의 흔적을 찾아 폐허로 향합니다.")
	message("탐험 시작 버튼으로 첫 구역에 진입하십시오.")
	refresh()
	print("Project One 시작: 지하철 기지")

func make_style(color: String, border: String, radius: int = 4) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(color)
	s.border_color = Color(border)
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 7
	s.content_margin_right = 7
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s

func make_interface() -> void:
	var t = Theme.new()
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Arial"])
	t.default_font = font
	t.default_font_size = 14
	t.set_color("font_color","Label",Color("#d9ded5"))
	t.set_color("font_color","Button",Color("#e0e5dc"))
	t.set_stylebox("normal","Button",make_style("#283634","#455752"))
	t.set_stylebox("hover","Button",make_style("#3a4b45","#7c9686"))
	t.set_stylebox("pressed","Button",make_style("#52634d","#a3b491"))
	t.set_stylebox("disabled","Button",make_style("#1b2424","#2b3534"))
	t.set_stylebox("panel","TabContainer",make_style("#192322","#354441"))
	t.set_stylebox("panel","ItemList",make_style("#111a1a","#344440"))
	t.set_stylebox("background","ProgressBar",make_style("#402d2c","#584240",2))
	t.set_stylebox("fill","ProgressBar",make_style("#72936d","#72936d",2))
	theme = t
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,16)
	add_child(margin)
	var vertical = VBoxContainer.new()
	vertical.add_theme_constant_override("separation",8)
	margin.add_child(vertical)
	var bar = HBoxContainer.new()
	vertical.add_child(bar)
	var brand = Label.new()
	brand.text = "PROJECT ONE"
	brand.add_theme_font_size_override("font_size",23)
	brand.add_theme_color_override("font_color",Color("#bdcba9"))
	bar.add_child(brand)
	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_label.add_theme_font_size_override("font_size",18)
	bar.add_child(title_label)
	var body = HBoxContainer.new()
	body.add_theme_constant_override("separation",14)
	vertical.add_child(body)
	board = Board.new()
	body.add_child(board)
	board.cell_clicked.connect(on_cell)
	hud = Hud.new()
	body.add_child(hud)
	hud.action.connect(on_action)
	hint = Label.new()
	hint.add_theme_color_override("font_color",Color("#99aba1"))
	hint.add_theme_font_size_override("font_size",13)
	vertical.add_child(hint)

func zone() -> Dictionary:
	if state.zones.is_empty() or state.zone_index <= 0:
		return {}
	return state.zones[state.zone_index-1]

func message(text: String) -> void:
	log_lines.append(text)
	if log_lines.size() > 60:
		log_lines.pop_front()

func refresh() -> void:
	if state.mode != "base" and not zone().is_empty():
		vision = D.visible(zone(),state.player.pos)
	else:
		vision = {}
	if state.mode == "base":
		title_label.text = "폐지하철 기지  /  탐험 완료 %d회" % state.completed
		hint.text = "시설 배치: 기지 건설 탭   |   시설 선택: 지도 클릭   |   아이템 관리: 가방·창고 탭"
	elif state.mode == "dead":
		title_label.text = "작전 실패  /  기지에서 재시작"
		hint.text = "사망: 장비·가방·레벨 초기화. 기지와 창고는 유지됩니다."
	else:
		title_label.text = "폐허 도시  /  구역 %d / %d  ·  턴 %d" % [state.zone_index,R.ZONE_COUNT,zone().turn]
		hint.text = "확인된 타일 클릭: 이동   |   적 클릭: 공격   |   노란 출구: 다음 구역   |   파란 입구: 이전 구역"
	board.update_view(state,vision,destination,build_cell)
	hud.refresh(state,vision,log_lines,build_kind,build_cell)

func stop_walk() -> void:
	destination = NONE
	elapsed = 0.0

func _process(delta: float) -> void:
	if state.is_empty() or state.mode != "explore" or destination == NONE:
		return
	elapsed += delta
	if elapsed >= R.WALK_INTERVAL:
		elapsed = 0.0
		walk_one()

func start_run() -> void:
	stop_walk()
	build_kind = ""
	build_cell = NONE
	state.zones = []
	state.zone_index = 0
	state.mode = "explore"
	state.player.hp = C.max_hp(state.player,state.base)
	enter_zone(1,false)
	message("탐험 시작. 노란 출구를 찾아 5구역까지 이동하십시오.")
	refresh()

func enter_zone(index: int, backwards: bool) -> void:
	stop_walk()
	if index > state.zones.size():
		state.zones.append(D.generate(index,rng))
	state.zone_index = index
	var z = zone()
	var spawn: Vector2i = z.exit if backwards else z.entry
	var enemy_index = D.enemy_at(z,spawn)
	if enemy_index >= 0:
		for offset in R.DIRECTIONS:
			var cell = spawn+offset
			if not D.blocked(z,cell) and D.enemy_at(z,cell)<0:
				z.enemies[enemy_index].pos = cell
				break
	state.player.pos = spawn
	message("%d구역 진입%s" % [index," (보스 구역)" if index==R.ZONE_COUNT else ""])
	refresh()

func return_base() -> void:
	stop_walk()
	state.mode = "base"
	state.completed += 1
	state.zones = []
	state.zone_index = 0
	identify_all()
	state.player.hp = C.max_hp(state.player,state.base)
	message("지하철 기지 복귀. 아이템 감정 및 체력 회복 완료.")
	message("새 시설을 건설하거나 다시 탐험을 시작할 수 있습니다.")
	refresh()

func restart_after_death() -> void:
	stop_walk()
	state.player = C.new_player(state.base)
	state.zones = []
	state.zone_index = 0
	state.mode = "base"
	message("새 군인이 기지에 도착했습니다. 시설과 창고는 유지됩니다.")
	refresh()

func on_cell(cell: Vector2i) -> void:
	if state.mode == "dead":
		return
	stop_walk()
	if state.mode == "base":
		build_cell = cell
		if not build_kind.is_empty() and not state.base.buildings.has(cell):
			var result = B.build(state.base,state.player.bag,build_kind,cell)
			message(result)
			if state.base.buildings.has(cell):
				build_kind = ""
				state.player.hp = C.max_hp(state.player,state.base)
		elif state.base.buildings.has(cell):
			build_kind = ""
			hud.tabs.current_tab = 3
		refresh()
		return
	var z = zone()
	if not z.seen.has(cell):
		message("아직 확인되지 않은 지역입니다.")
		refresh()
		return
	var enemy_index = D.enemy_at(z,cell)
	if enemy_index >= 0 and vision.has(cell):
		attack_enemy(enemy_index)
		return
	if z.props.get(cell,{}).get("kind","") == "barrel" and vision.has(cell):
		attack_barrel(cell)
		return
	if not z.floor.has(cell):
		message("벽으로 이동할 수 없습니다.")
		refresh()
		return
	destination = cell
	walk_one()

func interact_endpoint(cell: Vector2i) -> bool:
	var z = zone()
	if cell == z.exit:
		if state.zone_index == R.ZONE_COUNT:
			if not z.boss_defeated:
				message("삼두 변이견을 처치해야 기지로 복귀할 수 있습니다.")
				return false
			return_base()
		else:
			enter_zone(state.zone_index+1,false)
		return true
	if cell == z.entry and state.zone_index > 1:
		enter_zone(state.zone_index-1,true)
		return true
	return false

func walk_one() -> void:
	if destination == NONE or state.mode != "explore":
		return
	var z = zone()
	var p = state.player
	if p.pos == destination:
		var cell = destination
		stop_walk()
		if not interact_endpoint(cell):
			if z.loot.has(cell):
				collect_at(cell)
			refresh()
		return
	var route = D.path(z,p.pos,destination,p.pos)
	if route.size() < 2:
		stop_walk()
		message("이동할 수 없는 위치입니다.")
		refresh()
		return
	var next: Vector2i = route[1]
	if z.props.get(next,{}).get("kind","") == "door":
		z.props.erase(next)
		message("문을 열었습니다.")
		finish_turn()
		return
	p.pos = next
	if z.hazards.has(next):
		var hazard = z.hazards[next]
		var damages = {"mine":6,"electric":3,"gas":2,"radiation":2}
		var names = {"mine":"지뢰","electric":"전기","gas":"독가스","radiation":"방사능"}
		p.hp = maxi(0,p.hp-damages[hazard])
		message("%s 피해 %d" % [names[hazard],damages[hazard]])
		if hazard == "mine":
			z.hazards.erase(next)
		stop_walk()
	if z.props.has(next):
		var prop = z.props[next]
		if prop.kind in ["chest","rubble"]:
			if not z.loot.has(next):
				z.loot[next] = []
			z.loot[next].append_array(prop.items)
			z.props.erase(next)
			message("상자를 열었습니다." if prop.kind=="chest" else "잔해를 조사했습니다.")
	collect_at(next)
	finish_turn()
	if state.mode == "explore" and destination == next:
		stop_walk()
		if not interact_endpoint(next):
			refresh()

func collect_at(cell: Vector2i) -> void:
	var z = zone()
	if not z.loot.has(cell):
		return
	var items = z.loot[cell]
	for i in range(items.size()-1,-1,-1):
		var item = items[i]
		var n = I.add(state.player.bag,item,R.INVENTORY_SLOTS,R.RESOURCE_LIMIT)
		if n > 0:
			message("%s %d개 획득" % [R.item_name(item.id) if item.identified else "미확인 장비",n])
		item.qty -= n
		if item.qty <= 0:
			items.remove_at(i)
	if items.is_empty():
		z.loot.erase(cell)
	else:
		message("운반 한도 초과: 일부 아이템이 바닥에 남았습니다.")

func turn_death() -> void:
	state.player.hp = 0
	state.mode = "dead"
	stop_walk()
	message("작전 실패. 기지 재시작 시 탐험과 소지품이 초기화됩니다.")

func finish_turn(noise: int = 0) -> void:
	if state.player.hp <= 0:
		turn_death()
		refresh()
		return
	var before = state.player.hp
	for line in AI.take_turn(zone(),state.player,rng,noise):
		message(line)
	if state.player.hp < before:
		stop_walk()
	if state.player.hp <= 0:
		turn_death()
	refresh()

func check_range(cell: Vector2i) -> bool:
	var p = state.player
	var w = C.weapon(p)
	if R.distance(p.pos,cell) > w.range or not D.line_clear(zone(),p.pos,cell):
		message("사거리 밖이거나 공격 경로가 막혀 있습니다.")
		refresh()
		return false
	return true

func attack_enemy(index: int) -> void:
	var z = zone()
	var enemy = z.enemies[index]
	if not check_range(enemy.pos):
		return
	var p = state.player
	message(C.player_attack(p,enemy,state.base,rng))
	enemy.alert = true
	if enemy.hp <= 0:
		kill_enemy(index)
	finish_turn(R.NOISE_RANGE if p.weapon=="ranged" and p.gear.has("ranged") else 0)

func kill_enemy(index: int) -> void:
	var z = zone()
	var enemy = z.enemies[index]
	var pos = enemy.pos
	message(R.enemy_name(enemy.id) + " 처치")
	if C.grant_xp(state.player,R.ENEMIES[enemy.id].xp,state.base):
		message("레벨 상승! Lv.%d" % state.player.level)
	if not z.loot.has(pos):
		z.loot[pos] = []
	z.loot[pos].append(I.make(R.RESOURCES[rng.randi_range(0,3)],rng.randi_range(1,3)))
	if enemy.id == "boss":
		z.boss_defeated = true
		z.loot[pos].append(I.make("parts",5))
		z.loot[pos].append(I.make("cloth",5))
		message("보스 처치! 전리품을 챙기고 노란 출구로 이동하십시오.")
	z.enemies.remove_at(index)

func attack_barrel(cell: Vector2i) -> void:
	if not check_range(cell):
		return
	var z = zone()
	z.props.erase(cell)
	message("드럼통 폭발!")
	for i in range(z.enemies.size()-1,-1,-1):
		var enemy = z.enemies[i]
		if R.distance(enemy.pos,cell)<=2:
			enemy.hp -= 12
			if enemy.hp <= 0:
				kill_enemy(i)
	if R.distance(state.player.pos,cell)<=2:
		state.player.hp = maxi(0,state.player.hp-6)
		message("폭발 피해 6")
	finish_turn(R.NOISE_RANGE)

func identify_all() -> void:
	for item in state.player.bag:
		item.identified = true
	for item in state.player.gear.values():
		item.identified = true
	for item in state.base.storage:
		item.identified = true

func consume_bandage() -> bool:
	var p = state.player
	if p.hp >= C.max_hp(p,state.base):
		message("이미 체력이 가득합니다.")
		return false
	if not I.spend(p.bag,"bandage",1):
		message("붕대가 없습니다.")
		return false
	p.hp = mini(C.max_hp(p,state.base),p.hp+R.ITEMS.bandage.heal)
	message("붕대 사용: 체력 회복")
	return true

func bag_action(command: String, index: int) -> bool:
	var p = state.player
	if index < 0 or index >= p.bag.size():
		message("가방에서 아이템을 선택하십시오.")
		return false
	var item = p.bag[index]
	var def = R.ITEMS[item.id]
	match command:
		"use_item":
			if item.id == "bandage":
				return consume_bandage()
			if def.kind != "gear":
				message("이 아이템은 자원입니다.")
				return false
			if not item.identified:
				message("기지에서 감정한 다음 착용할 수 있습니다.")
				return false
			var old = p.gear.get(def.slot,{})
			p.gear[def.slot] = item.duplicate(true)
			I.remove(p.bag,index,1)
			if not old.is_empty():
				I.add(p.bag,old,R.INVENTORY_SLOTS,R.RESOURCE_LIMIT)
			message(R.item_name(item.id)+" 착용")
			return true
		"drop_item":
			if state.mode == "explore":
				var z = zone()
				if not z.loot.has(p.pos):
					z.loot[p.pos] = []
				z.loot[p.pos].append(item.duplicate(true))
			else:
				message("기지에서는 창고 보관 또는 분해를 사용하십시오.")
				return false
			I.remove(p.bag,index,item.qty)
			message("아이템을 바닥에 떨어뜨렸습니다.")
			return true
		"deposit":
			if state.mode != "base":
				return false
			var n = I.add(state.base.storage,item,B.capacity(state.base))
			I.remove(p.bag,index,n)
			message("창고에 %d개 보관" % n)
		"dismantle":
			if state.mode != "base" or B.level(state.base,"workshop") == 0:
				message("기지 제작소가 필요합니다.")
				return false
			if def.kind != "gear":
				message("장비만 분해할 수 있습니다.")
				return false
			var salvage = I.make("scrap",2)
			var trial = state.base.storage.duplicate(true)
			if I.add(trial,salvage,B.capacity(state.base)) != 2:
				message("창고에 고철을 보관할 공간이 없습니다.")
				return false
			state.base.storage = trial
			I.remove(p.bag,index,1)
			message("장비 분해: 창고에 고철 2개 보관")
	return false

func on_action(command: String, arg) -> void:
	stop_walk()
	if command == "save":
		message("저장 완료" if Save.save(state) else "저장 실패")
		refresh()
		return
	if command == "load":
		var loaded = Save.load_game()
		if loaded.is_empty():
			message("저장 파일이 없습니다.")
		else:
			state = loaded
			build_kind = ""
			build_cell = NONE
			message("불러오기 완료")
		refresh()
		return
	if command == "primary":
		if state.mode == "base":
			start_run()
		elif state.mode == "dead":
			restart_after_death()
		else:
			refresh()
		return
	if state.mode == "dead":
		return
	var p = state.player
	var consumed = false
	match command:
		"wait":
			consumed = state.mode == "explore"
		"weapon":
			p.weapon = str(arg)
		"heal":
			consumed = consume_bandage()
		"use_item","drop_item","deposit","dismantle":
			consumed = bag_action(command,int(arg))
		"identify":
			if state.mode == "base":
				identify_all()
				message("아이템 감정 완료")
		"unequip":
			var index = int(arg)
			if index >= 0 and index < hud.selected_slot_ids.size():
				var slot = hud.selected_slot_ids[index]
				if p.gear.has(slot):
					if I.add(p.bag,p.gear[slot],R.INVENTORY_SLOTS,R.RESOURCE_LIMIT) > 0:
						p.gear.erase(slot)
						message("장비 해제")
						consumed = true
					else:
						message("가방이 가득합니다.")
		"withdraw":
			var index = int(arg)
			var storage = state.base.storage
			if state.mode == "base" and index >= 0 and index < storage.size():
				var n = I.add(p.bag,storage[index],R.INVENTORY_SLOTS,R.RESOURCE_LIMIT)
				I.remove(storage,index,n)
				message("창고에서 %d개 이동" % n)
		"build":
			if state.mode == "base":
				build_kind = str(arg)
				build_cell = NONE
				message("시설을 건설할 빈 칸을 클릭하십시오.")
		"upgrade":
			if state.mode == "base":
				message(B.upgrade(state.base,p.bag,build_cell))
				p.hp = C.max_hp(p,state.base)
	if consumed and state.mode == "explore":
		finish_turn()
	else:
		refresh()
