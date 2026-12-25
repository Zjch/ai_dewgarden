extends "res://scripts/ui/menus.gd"

const Sound = preload("res://scripts/systems/music.gd")
const Storage = preload("res://scripts/systems/storage.gd")
var gestures := preload("res://scripts/ui/gestures.gd").new()
var sound := Sound.new()
var backgrounded := false
var layout_timer := 0.0
var last_safe := Rect2()
var storage := Storage.new()
var accumulator := 0.0
var save_in := 5.0
var transition := false
var pending_mode := 1
var testing := false
var closing := false

func _ready() -> void:
	setup_style()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	get_tree().auto_accept_quit=false
	get_tree().quit_on_go_back=false
	get_viewport().size_changed.connect(refresh_layout)
	refresh_layout()
	DisplayServer.window_set_title("露盏花园  ·  Dewgarden")
	testing=OS.get_cmdline_user_args().has("--sandbox")
	storage.enabled=not testing or storage.path.begins_with("user://test_")
	var data := storage.read_data()
	if not data.is_empty():
		for k in prefs:
			if data.prefs.get(k) is bool: prefs[k]=data.prefs[k]
		for k in totals:
			if data.totals.get(k) is int: totals[k]=data.totals[k]
		for i in 3:
			if data.records[i] is int: records[i]=data.records[i]
		if data.speed in [1,2,4]: speed=data.speed
		if not data.session.is_empty():
			var loaded := Run.new()
			if loaded.restore(data.session):
				run=loaded
				old_best=data.get("previous",records[run.mode])
				if data.get("pan") is Vector2: move_view(data.pan)
				night=1 if run.phase=="night" else 0
			else: notify_player("对局存档无法读取，已保留历史纪录")
	add_child(sound)
	if not testing:
		sound.music(prefs.music)

func refresh_layout() -> void:
	var view := get_viewport()
	var safe := Layout.safe_area(view)
	last_safe=safe
	if not view.get_visible_rect().has_area(): return
	var fit := Layout.measure(view.get_visible_rect(),safe)
	gestures.cancel(self)
	transform=fit.transform
	canvas=fit.screen
	usable=fit.usable
	buttons.clear()
	queue_redraw()

func save_game() -> void:
	save_in=5
	var session := run.snapshot() if run and run.phase!="lose" else {}
	if not storage.write_data({"pan":pan,"prefs":prefs,"totals":totals,"records":records,"previous":old_best,"speed":speed,"session":session}):
		notify_player("无法保存进度，请检查磁盘空间")

func quit_game() -> void:
	if closing: return
	closing=true
	save_game()
	sound.silence()
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()

func _notification(what: int) -> void:
	if not is_node_ready(): return
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		if testing and what==NOTIFICATION_APPLICATION_FOCUS_OUT: return
		backgrounded=true
		gestures.cancel(self)
		if screen=="play" and run.active() and modal=="": open_modal("pause")
		save_game()
		sound.silence()
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		if not backgrounded: return
		backgrounded=false
		if screen=="play" and run.active() and modal=="": open_modal("pause")
		refresh_layout()
		if not testing: sound.music(prefs.music)

func _process(delta: float) -> void:
	if closing or backgrounded: return
	var dt := minf(0.20,delta)
	if OS.has_feature("mobile"):
		layout_timer-=dt
		if layout_timer<=0:
			layout_timer=0.4
			if last_safe!=Layout.safe_area(get_viewport()): refresh_layout()
	gestures.advance(self,dt)
	notice_for-=dt
	if screen=="home" and not run: clock+=dt
	if not transition and screen=="play" and modal=="" and run.active():
		clock+=dt
		save_in-=dt
		if save_in<=0: save_game()
		night=move_toward(night,1 if run.phase=="night" else 0,dt*1.35)
		run.animate(dt)
		if run.phase=="night":
			var rate := speed
			for enemy in run.enemies:
				if enemy.kind==3 and enemy.charge>0 and run.spell:
					rate=1
					break
			accumulator+=dt*rate
			while accumulator>=Run.STEP and run.phase=="night":
				accumulator-=Run.STEP
				var previous_kills := run.kills
				var previous_bosses := run.bosses
				run.tick()
				totals.kills+=run.kills-previous_kills
				totals.bosses+=run.bosses-previous_bosses
				if selected!=EMPTY and not run.towers.has(selected):
					selected=EMPTY
					buttons.clear()
				if run.phase!="night":
					gestures.cancel(self,false)
					buttons.clear()
					clear_selection()
					if run.phase=="draft":
						records[run.mode]=maxi(records[run.mode],run.day)
					save_game()
		if prefs.effects and not testing:
			for cue in run.sounds: sound.play(cue,1.3 if run.phase=="draft" else 1.0)
		run.sounds.clear()
	queue_redraw()

func notify_player(msg: String) -> void:
	notice=msg
	notice_for=2.2

func clear_selection() -> void:
	preview_id=-1
	tool=-1
	selected=EMPTY
	targeting=false

func open_modal(kind: String) -> void:
	gestures.cancel(self)
	page_from=modal if modal in ["pause","mode"] else ""
	modal=kind
	notice_for=0
	buttons.clear()

func close_modal() -> void:
	gestures.cancel(self)
	modal=page_from
	page_from=""
	buttons.clear()

func fade_to(action: String) -> void:
	if transition: return
	gestures.cancel(self)
	transition=true
	notice_for=0
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self,"fade",1.0,0.38)
	tween.tween_callback(switch_screen.bind(action))
	tween.tween_interval(0.10)
	tween.tween_property(self,"fade",0.0,0.48)
	tween.tween_callback(func(): transition=false)

func switch_screen(action: String) -> void:
	modal=""
	page_from=""
	clear_selection()
	accumulator=0.0
	if action=="home":
		screen="home"
		if run.phase=="lose": run=null
	else:
		screen="play"
		if action=="new":
			move_view(Vector2.ZERO)
			run=Run.new()
			run.start(pending_mode,randi())
			old_best=records[run.mode]
			totals.games+=1
			night=0
			speed=1
	save_game()

func _unhandled_input(event: InputEvent) -> void:
	if transition or closing or backgrounded: return
	gestures.input(self,event)

func go_back() -> void:
	if transition or closing: return
	gestures.cancel(self)
	if modal!="":
		close_modal()
	elif selected!=EMPTY or tool>=0 or targeting or preview_id>=0:
		clear_selection()
	elif screen=="play":
		if run.active(): open_modal("pause")
		else: fade_to("home")
	elif OS.has_feature("mobile"):
		quit_game()

func can_plant(id: int) -> bool:
	return run.dew>=Catalog.cost(id) and (id!=1 or run.count(1)<4)

func field_action(point: Vector2) -> void:
	var p := to_field(point)
	preview_id=-1
	if targeting:
		var interrupt := false
		for e in run.enemies:
			if e.kind==3 and e.charge>0 and p.distance_to(e.pos)<=run.spell_radius(): interrupt=true
		if run.cast(p):
			clear_selection()
			if interrupt: notify_player("已打断虫王震击")
			save_game()
		else: notify_player("范围内没有虫群，星落仍可使用")
		return
	var c := Run.cell_at(p)
	if run.towers.has(c):
		if tool>=0:
			notify_player("这里已有建筑，请选择空地")
			return
		clear_selection()
		selected=c
	elif tool>=0:
		if not Run.valid(c): notify_player("请选择花园网格内的空地")
		elif run.build(c,tool):
			totals.built+=1
			if run.dew<Catalog.cost(tool) or (tool==1 and run.count(1)>=4): clear_selection()
			save_game()
		else: notify_player("露盏最多种 4 株" if tool==1 and run.count(1)>=4 else "露珠不足")
	else: clear_selection()

func start_night() -> void:
	clear_selection()
	var weather: Array=Run.Waves.WEATHER[Run.Waves.weather(run.day)]
	if run.day>=5: notify_player(weather[0]+"   ·   "+weather[1])
	run.begin_night()
	accumulator=0
	save_game()

func dispatch(action: String, arg:=0) -> void:
	if transition or closing: return
	match action:
		"quit":
			quit_game()
		"setting":
			var k: String=["music","effects","low_fx"][arg]
			prefs[k]=not prefs[k]
			if k=="music" and not testing: sound.music(prefs[k])
			save_game()
		"mode","settings","guide","records","wave","gifts","pause","income":
			if action=="guide": page=arg
			if action=="pause": save_game()
			open_modal(action)
		"chapter": page=arg
		"close": close_modal()
		"cancel": clear_selection()
		"hide_info": preview_id=-1
		"recenter": move_view(Vector2.ZERO)
		"new":
			pending_mode=arg
			if run: open_modal("replace")
			else: fade_to("new")
		"retry":
			pending_mode=run.mode
			fade_to("new")
		"confirm":
			if modal=="replace": fade_to("new")
			elif modal=="empty":
				close_modal()
				start_night()
		"resume","home": fade_to(action)
		"choose":
			run.choose(arg)
			night=0
			save_game()
		"speed": speed=arg
		"select_card":
			if can_plant(arg):
				close_modal()
				clear_selection()
				tool=arg
		"tool":
			var same := tool==arg or (preview_id==arg and not can_plant(arg))
			clear_selection()
			notice_for=0
			if not same:
				preview_id=arg
				if can_plant(arg): tool=arg
		"night":
			if run.phase!="day": return
			for t in run.towers.values():
				if t.type in [0,5,7,8,10]:
					start_night()
					return
			open_modal("empty")
		"spell":
			if run.phase!="night": return
			if not run.spell:
				notify_player("星落将在下个夜晚恢复")
				return
			var prev := targeting
			clear_selection()
			targeting=not prev
		"core":
			clear_selection()
			selected=Vector2i.ZERO
		"repair","sell","upgrade":
			if not run.towers.has(selected): return
			if action=="sell":
				run.sell(selected)
				clear_selection()
				buttons.clear()
			elif action=="upgrade":
				if not run.upgrade(selected): notify_player("已升至满级" if run.towers[selected].lv==3 else "露珠不足")
			elif run.phase!="day": notify_player("只能在白天修复")
			elif not run.repair(selected):
				notify_player("生命已满" if run.repair_price(selected)==0 else "露珠不足")
			save_game()
