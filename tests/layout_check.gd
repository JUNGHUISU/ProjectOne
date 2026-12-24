extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	print("Viewport: ",root.size," Main: ",g.size)
	print("Board: ",g.board.get_global_rect()," HUD: ",g.hud.get_global_rect()," Hint: ",g.hint.get_global_rect())
	print("Tabs: ",g.hud.tabs.get_global_rect()," Log: ",g.hud.log_view.get_global_rect())
	for i in range(4):
		g.hud.tabs.current_tab = i
		await process_frame
		await process_frame
		print("Tab ",i," min: ",g.hud.tabs.get_tab_control(i).get_combined_minimum_size()," actual: ",g.hud.tabs.get_global_rect()," HUD: ",g.hud.get_global_rect()," Hint: ",g.hint.get_global_rect())
	quit()
