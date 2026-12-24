extends VBoxContainer
signal action(name: String, arg)
const R = preload("res://scripts/core/rules.gd")
const I = preload("res://scripts/inventory/inventory.gd")
const B = preload("res://scripts/base/base_state.gd")
const C = preload("res://scripts/combat/combat.gd")
const Minimap = preload("res://scripts/ui/minimap.gd")
var status: Label
var hp: ProgressBar
var desc: Label
var map: Control
var tabs: TabContainer
var bag: ItemList
var gear: ItemList
var storage: ItemList
var bag_info: Label
var bag_detail: Label
var current_state: Dictionary = {}
var storage_info: Label
var build_info: Label
var log_view: RichTextLabel
var primary: Button
var melee: Button
var ranged: Button
var wait_btn: Button
var heal_btn: Button
var build_btns: Dictionary = {}
var upgrade_btn: Button
var deposit_btn: Button
var withdraw_btn: Button
var dismantle_btn: Button
var identify_btn: Button
var selected_slot_ids: Array = []
var theme_font: SystemFont

func button(parent: Node, caption: String, command: String, arg = null) -> Button:
	var b = Button.new()
	b.text = caption
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 29
	b.pressed.connect(func(): action.emit(command,arg))
	parent.add_child(b)
	return b

func label(parent: Node, value: String, font_size: int = 14) -> Label:
	var l = Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",font_size)
	parent.add_child(l)
	return l

func row(parent: Node) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation",5)
	parent.add_child(h)
	return h

func tab(title: String) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.name = title
	v.add_theme_constant_override("separation",5)
	tabs.add_child(v)
	return v

func list_box(parent: Node) -> ItemList:
	var l = ItemList.new()
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.y = 115
	l.allow_reselect = true
	l.add_theme_font_size_override("font_size",14)
	parent.add_child(l)
	return l

func selected(list: ItemList) -> int:
	var s = list.get_selected_items()
	return s[0] if not s.is_empty() else -1

func choice_button(parent: Node, title: String, command: String, list: ItemList) -> Button:
	var b = Button.new()
	b.text = title
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 29
	b.pressed.connect(func(): action.emit(command,selected(list)))
	parent.add_child(b)
	return b

func _ready() -> void:
	custom_minimum_size = Vector2(408,640)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",7)
	var top = row(self)
	var vitals = VBoxContainer.new()
	vitals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(vitals)
	status = label(vitals,"",19)
	hp = ProgressBar.new()
	hp.custom_minimum_size.y = 18
	hp.show_percentage = false
	vitals.add_child(hp)
	desc = label(vitals,"",14)
	map = Minimap.new()
	top.add_child(map)
	var a = row(self)
	primary = button(a,"탐험 시작","primary")
	wait_btn = button(a,"대기","wait")
	heal_btn = button(a,"붕대","heal")
	var w = row(self)
	melee = button(w,"근접","weapon","melee")
	ranged = button(w,"원거리","weapon","ranged")
	button(w,"저장","save")
	button(w,"불러오기","load")
	tabs = TabContainer.new()
	tabs.custom_minimum_size.y = 275
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(tabs)
	var inv = tab("가방")
	bag_info = label(inv,"")
	bag = list_box(inv)
	bag_detail = label(inv,"아이템을 선택하십시오.",12)
	bag.item_selected.connect(func(_index): update_bag_detail())
	var buttons = row(inv)
	choice_button(buttons,"착용/사용","use_item",bag)
	choice_button(buttons,"버리기","drop_item",bag)
	deposit_btn = choice_button(buttons,"보관","deposit",bag)
	var bs = row(inv)
	dismantle_btn = choice_button(bs,"분해","dismantle",bag)
	identify_btn = button(bs,"감정","identify")
	var equipment = tab("장비")
	gear = list_box(equipment)
	choice_button(equipment,"선택 장비 해제","unequip",gear)
	storage = list_box(tab("창고"))
	var storage_tab = storage.get_parent()
	storage_info = label(storage_tab,"")
	storage_tab.move_child(storage_info,0)
	withdraw_btn = choice_button(storage_tab,"가방으로 이동","withdraw",storage)
	var build = tab("기지 건설")
	build_info = label(build,"")
	build_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for id in R.BUILDINGS:
		var b = button(build,"","build",id)
		build_btns[id] = b
	upgrade_btn = button(build,"선택 시설 업그레이드","upgrade")
	label(self,"전투 및 탐험 기록",14)
	log_view = RichTextLabel.new()
	log_view.custom_minimum_size.y = 115
	log_view.fit_content = false
	log_view.scroll_following = true
	log_view.add_theme_font_size_override("normal_font_size",13)
	add_child(log_view)

func fill_items(list: ItemList, items: Array) -> void:
	var previous = selected(list)
	list.clear()
	for item in items:
		list.add_item(I.name_of(item))
	if previous >= 0 and previous < list.item_count:
		list.select(previous)

func cost_text(price: Dictionary) -> String:
	var parts: Array[String] = []
	for id in price:
		parts.append("%s %d" % [R.item_name(id),price[id]])
	return " / ".join(parts)

func update_bag_detail() -> void:
	if current_state.is_empty():
		return
	var index = selected(bag)
	bag_detail.text = I.describe(current_state.player.bag[index]) if index>=0 and index<current_state.player.bag.size() else "아이템을 선택하십시오."

func refresh(data: Dictionary, vis: Dictionary, messages: Array, building_selection: String, building_cell: Vector2i) -> void:
	current_state = data
	var p = data.player
	var base = data.base
	var maxhp = C.max_hp(p,base)
	status.text = "HP %d / %d    Lv.%d" % [p.hp,maxhp,p.level]
	hp.max_value = maxhp
	hp.value = p.hp
	var w = C.weapon(p)
	desc.text = "경험치 %d/%d  |  방어 %d\n민첩 %d%%  |  명중 %d%%\n%s · 공격 %d · 사거리 %d" % [p.xp,p.level*8,C.defense(p),p.agility,C.hit_chance(p,base),w.name,w.power+w.bonus+p.level-1,w.range]
	map.refresh(data,vis)
	var in_base = data.mode == "base"
	var fighting = data.mode == "explore"
	primary.text = "탐험 시작" if in_base else ("기지에서 재시작" if data.mode == "dead" else "이동 중지")
	wait_btn.disabled = not fighting
	heal_btn.disabled = not fighting
	melee.disabled = data.mode == "dead"
	ranged.disabled = data.mode == "dead"
	melee.text = ("[근접]" if p.weapon == "melee" else "근접")
	ranged.text = ("[원거리]" if p.weapon == "ranged" else "원거리")
	fill_items(bag,p.bag)
	update_bag_detail()
	bag_info.text = "슬롯 %d/%d   자원 %d/%d" % [p.bag.size(),R.INVENTORY_SLOTS,I.resource_total(p.bag),R.RESOURCE_LIMIT]
	var old = selected(gear)
	gear.clear()
	selected_slot_ids.clear()
	for slot in R.SLOT_NAMES:
		selected_slot_ids.append(slot)
		var item = p.gear.get(slot,{})
		gear.add_item(R.SLOT_NAMES[slot] + " : " + ("없음" if item.is_empty() else I.name_of(item)))
	if old >= 0 and old < gear.item_count:
		gear.select(old)
	fill_items(storage,base.storage)
	storage_info.text = "보관 슬롯 %d / %d" % [base.storage.size(),B.capacity(base)]
	deposit_btn.disabled = not in_base
	withdraw_btn.disabled = not in_base
	dismantle_btn.disabled = not in_base or B.level(base,"workshop") == 0
	identify_btn.disabled = not in_base
	for id in build_btns:
		var n = B.level(base,id)
		build_btns[id].text = "%s  %s" % [R.BUILDINGS[id].name,("Lv.%d 설치됨" % n) if n>0 else cost_text(B.cost(id,1))]
		build_btns[id].disabled = not in_base or n>0
	upgrade_btn.disabled = not in_base or not base.buildings.has(building_cell)
	if not in_base:
		build_info.text = "5구역 보스를 처치한 뒤 기지로 돌아오십시오."
	elif base.buildings.has(building_cell):
		var b = base.buildings[building_cell]
		build_info.text = "%s Lv.%d · %s\n%s" % [R.BUILDINGS[b.id].name,b.level,R.BUILDINGS[b.id].desc,("최고 레벨" if b.level>=R.BUILDINGS[b.id].max else "다음 비용: "+cost_text(B.cost(b.id,b.level+1)))]
	elif not building_selection.is_empty():
		build_info.text = "%s 배치: 왼쪽 지도 빈 칸을 클릭하십시오." % R.BUILDINGS[building_selection].name
	else:
		build_info.text = "시설 버튼 → 지도에서 위치 선택\n시설 클릭 → 업그레이드"
	var lines: Array[String] = []
	for msg in messages:
		lines.append(str(msg))
	log_view.text = "\n".join(lines)
	log_view.scroll_to_line(log_view.get_line_count()-1)
