extends SceneTree

const Game=preload("res://scripts/game.gd")
const Run=preload("res://scripts/systems/run.gd")
var g: Game
var errors := 0
var images := false
var test_path := "user://test_"+str(OS.get_process_id())+".bin"

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--sandbox"):
		printerr("Flow test requires --sandbox")
		quit(2)
		return
	images=DisplayServer.get_name()!="headless"
	call_deferred("exercise")

func check(ok: bool, msg: String) -> void:
	if not ok:
		errors+=1
		printerr("FAIL ",msg)
	else: print("OK ",msg)

func frame(count:=2) -> void:
	for i in count: await process_frame

func snap(file: String) -> void:
	await frame()
	check_buttons(file)
	if images:
		await RenderingServer.frame_post_draw
		var dir := "res://.work/"
		if OS.get_cmdline_user_args().has("--insets"): dir+="mobile/screens/"
		DirAccess.make_dir_recursive_absolute(dir)
		var path := dir+file+".png"
		var result := root.get_texture().get_image().save_png(path)
		if result!=OK: printerr("Could not save frame ",file)

func pos(action: String,arg: int=-99,last:=false) -> Vector2:
	var point := Vector2(-1,-1)
	for b in g.buttons:
		if b[1]==action and (arg==-99 or b[2]==arg):
			point=b[0].get_center()
			if not last: return point
	if point==Vector2(-1,-1):
		check(false,"missing "+action+" on "+g.screen+" "+g.modal)
	return point

func touch(p: Vector2,down: bool,id:=0,cancelled:=false) -> void:
	var event := InputEventScreenTouch.new()
	event.index=id
	event.pressed=down
	event.canceled=cancelled
	event.position=root.get_final_transform()*g.to_global(p)
	Input.parse_input_event(event)

func drag(p: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position=root.get_final_transform()*g.to_global(p)
	Input.parse_input_event(event)

func tap(p: Vector2) -> void:
	touch(p,true)
	await frame()
	touch(p,false)
	await frame()

func press(action: String,arg: int=-99) -> void:
	await tap(pos(action,arg,action=="close"))

func outside() -> void:
	await tap(g.usable.position+Vector2(43,420))

func wait_for_transition() -> void:
	var faded := false
	var blackout := false
	for i in 155:
		await process_frame
		if g.fade>0.1 and g.fade<0.9: faded=true
		if g.fade==1: blackout=true
		if not g.transition: break
	check(faded and blackout and not g.transition,"fade through black")
	await frame()

func editor_tap(p: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		event.position=root.get_final_transform()*g.to_global(p)
		Input.parse_input_event(event)
		await frame()

func check_buttons(where: String) -> void:
	for b in g.buttons:
		if not g.usable.grow(0.5).encloses(b[0]):
			check(false,"unsafe bounds "+where+" "+str(b[1]))
		if b[0].size.y<80 or b[0].size.x<80:
			check(false,"small touch target "+where+" "+str(b[1]))

func test_geometry() -> void:
	for view in [Rect2(0,0,2000,900),Rect2(0,0,1600,900),Rect2(0,0,1600,1200)]:
		for inset in [Vector4(85,0,0,38),Vector4(0,17,100,24),Vector4(34,40,34,40)]:
			var safe: Rect2=view.grow_individual(-inset.x,-inset.y,-inset.z,-inset.w)
			var fit := Game.Layout.measure(view,safe)
			var actual: Rect2=fit.transform*fit.usable
			var board: Rect2=fit.transform*Game.BOARD
			var screen_rect: Rect2=fit.transform*fit.screen
			check(safe.grow(0.5).encloses(actual) and actual.encloses(board) and screen_rect.position.distance_to(view.position)<0.01 and screen_rect.end.distance_to(view.end)<0.01,"safe area "+str(view.size)+" "+str(inset))

func emulate_insets() -> void:
	if not OS.get_cmdline_user_args().has("--insets"): return
	var view := root.get_visible_rect()
	var safe := view.grow_individual(-110,-12,-28,-55)
	var fit := Game.Layout.measure(view,safe)
	g.transform=fit.transform
	g.canvas=fit.screen
	g.usable=fit.usable
	g.queue_redraw()

func exercise() -> void:
	test_geometry()
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	emulate_insets()
	g.storage.path=test_path
	g.storage.enabled=true
	await snap("home")
	print("Bounds ",g.canvas," HUD ",g.usable)
	await editor_tap(pos("settings"))
	check(g.modal=="settings","editor pointer support")
	await snap("settings")
	await press("setting",2)
	check(g.prefs.low_fx,"low effects toggle")
	await press("setting",2)
	await press("setting",1)
	check(not g.prefs.effects,"sound toggle")
	await press("close")
	await press("records")
	await snap("records")
	await outside()
	check(g.modal=="","tap outside closes records")
	await press("guide",0)
	check(g.modal=="guide","intro")
	await snap("intro")
	await press("chapter",2)
	await snap("catalog")
	await press("close")
	await press("mode")
	await snap("mode")
	await press("new",1)
	await wait_for_transition()
	check(g.screen=="play" and g.run and g.run.mode==1,"standard mode")
	if not g.run:
		quit(1)
		return
	await snap("day")
	await press("core")
	await press("cancel")
	check(g.selected==g.EMPTY,"core panel cancel")
	await press("guide")
	g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frame()
	check(g.modal=="" and g.screen=="play","system back closes only guide")
	await press("wave")
	await snap("wave")
	await press("close")
	await press("gifts")
	await snap("gifts")
	await outside()
	await press("income")
	await snap("income")
	await outside()
	await press("speed")
	check(g.speed==2,"cycle speed")
	await press("speed")
	check(g.speed==4,"cycle speed 4")
	await press("speed")
	check(g.speed==1,"cycle speed 1")
	var card := pos("tool",5)
	touch(card,true)
	await frame(32)
	touch(card,false)
	await frame()
	check(g.modal=="card" and g.card_help==5,"long press tooltip")
	await snap("tooltip")
	await press("select_card")
	check(g.tool==5,"select rapid fire")
	await press("cancel")
	check(g.tool==-1,"cancel button")
	touch(card,true)
	await frame()
	drag(Vector2(800,367))
	await frame()
	touch(Vector2(800,425),false)
	await frame()
	check(g.run.dew==350 and g.tool==-1,"drag onto core cancels")
	touch(card,true)
	await frame()
	drag(Vector2(800,367))
	await frame()
	await snap("plant")
	touch(Vector2(800,367),false)
	await frame()
	check(g.run.towers.size()==2 and g.run.dew==275,"drag to plant")
	touch(Vector2(800,483),true)
	touch(Vector2(742,425),true,1)
	await frame()
	touch(Vector2(742,425),false,1)
	touch(Vector2(800,483),false)
	await frame()
	check(g.run.towers.size()==3,"ignore secondary finger")
	touch(Vector2(742,425),true)
	touch(Vector2(742,425),false,0,true)
	await frame()
	check(g.run.towers.size()==3,"cancelled tap spends nothing")
	await tap(Vector2(742,425))
	await tap(Vector2(858,425))
	await press("tool",2)
	await tap(Vector2(800,309))
	check(g.run.dew==0 and g.run.towers.size()==6,"4 rapid + shield = 350")
	await tap(Vector2(800,367))
	await snap("tower")
	await tap(Vector2(742,425))
	check(g.selected==g.EMPTY,"panel closed without selecting underlying tower")
	await press("night")
	check(g.run.phase=="night","start night")
	for i in 230: g._process(1.0/30)
	await snap("battle")
	await press("pause")
	check(g.modal=="pause","pause")
	var held := g.run.elapsed
	var live := g.run.enemies.size()
	await snap("paused")
	await press("settings")
	await outside()
	check(g.modal=="pause" and held==g.run.elapsed,"nested close retains pause")
	await press("home")
	await wait_for_transition()
	check(g.screen=="home" and g.run.elapsed==held,"home frozen")
	await snap("frozen")
	var initial_rng := g.run.rng.state
	g.queue_free()
	await frame()
	g=load("res://main.tscn").instantiate()
	g.storage.path=test_path
	root.add_child(g)
	emulate_insets()
	await frame()
	check(g.run!=null and g.run.elapsed==held and g.run.rng.state==initial_rng and not g.prefs.effects and g.screen=="home","cold start from save")
	await press("resume")
	await wait_for_transition()
	check(g.run.elapsed>=held and g.run.elapsed<held+0.4 and g.run.towers.size()==6,"resume same night")
	await press("pause")
	g.save_game()
	var saved := g.storage.read_data()
	var restored := Run.new()
	check(not saved.is_empty() and restored.restore(saved.session) and restored.enemies.size()==g.run.enemies.size() and restored.elapsed==g.run.elapsed and restored.towers==g.run.towers and restored.rng.state==g.run.rng.state and live>0,"disk round trip")
	await press("close")
	g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frame()
	g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	emulate_insets()
	await frame()
	check(g.modal=="pause","background suspends play")
	await outside()
	await press("spell")
	await press("spell")
	check(not g.targeting and g.run.spell,"cancel spell")
	var spell_button := pos("spell")
	touch(spell_button,true)
	await frame()
	drag(Vector2(800,425))
	await frame()
	check(g.targeting and g.run.spell,"drag spell preview")
	drag(spell_button)
	touch(spell_button,false)
	await frame()
	check(not g.targeting and g.run.spell,"drag off field cancels spell")
	await press("spell")
	check(g.targeting,"spell targeting")
	if g.run.enemies.size():
		var p: Vector2=g.run.enemies.front().pos
		p.y=clampf(p.y,134,704)
		await tap(p)
		check(not g.run.spell,"spell cast")
	for i in 1000:
		if g.run.phase!="night": break
		g._process(0.1)
	await snap("draft")
	check(g.run.phase=="draft" and g.records[1]==1,"dawn + record")
	var reloaded := Run.new()
	check(reloaded.restore(g.storage.read_data().session) and reloaded.choices==g.run.choices,"draft restore")
	await outside()
	check(g.run.phase=="draft","no accidental blessing")
	await press("choose",1)
	check(g.run.phase=="day" and g.run.day==2,"choose gift")
	await tap(Vector2(742,425))
	await press("upgrade")
	check(g.run.towers[Vector2i.LEFT].lv==2,"upgrade by touch")
	await press("sell")
	check(not g.run.towers.has(Vector2i.LEFT),"sell by touch")
	await press("home")
	await wait_for_transition()
	await press("mode")
	await press("new",0)
	check(g.modal=="replace","replacement guard")
	await outside()
	check(g.modal=="mode" and g.run.day==2,"dismiss guard retains save")
	await press("new",0)
	await press("confirm")
	await wait_for_transition()
	await press("night")
	check(g.modal=="empty","no attack warning")
	await press("close")
	check(g.modal=="" and g.run.phase=="day","cancel empty guard")
	await press("night")
	await press("confirm")
	for i in 1100:
		if g.run.phase!="night": break
		g._process(0.1)
	await snap("defeat")
	check(g.run.phase=="lose" and g.storage.read_data().session.is_empty(),"defeat, no dead save")
	await press("retry")
	await wait_for_transition()
	check(g.run.phase=="day" and g.run.day==1 and g.run.mode==0,"retry")
	DirAccess.remove_absolute(test_path)
	print("ERROR COUNT ",errors)
	quit(1 if errors else 0)
