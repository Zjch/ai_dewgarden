extends RefCounted

# 每次只跟踪一根手指，抬起时核对起点和终点。弹窗切换时不把手势交给下一层。
const IDLE := -2
const MOUSE := -1
const SLOP := 21.0
var active := IDLE
var start := Vector2.ZERO
var pressed := []
var context := []
var carrying := false
var previous_tool := -1
var previous_target := false
var previous_cell := Vector2i.ZERO
var initial_pan := Vector2.ZERO

func _context(g) -> Array:
	return [g.screen,g.modal,g.run.phase if g.run else "",g.selected]

func _hit(g,p: Vector2) -> Array:
	for i in range(g.buttons.size()-1,-1,-1):
		var b: Array=g.buttons[i]
		if b[0].has_point(p): return b
	return []

func cancel(g,restore:=true) -> void:
	if carrying and restore and g.run and g.run.active():
		g.tool=previous_tool
		g.targeting=previous_target
		g.selected=previous_cell if g.run.towers.has(previous_cell) else g.EMPTY
	carrying=false
	active=IDLE
	g.mouse=g.AWAY
	g.pointer=g.AWAY
	g.finger_down=false
	g.held_card=-1
	g.hold_time=0
	g.dragging=false
	g.panning=false
	g.placing=false
	pressed=[]

func input(g,event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var p: Vector2=g.to_local(event.position)
		if event.canceled:
			if event.index==active: cancel(g)
		elif event.pressed: _begin(g,event.index,p)
		else: _end(g,event.index,p)
	elif event is InputEventScreenDrag:
		if event.index==active: _move(g,g.to_local(event.position))
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.device==InputEvent.DEVICE_ID_EMULATION: return
		var p: Vector2=g.to_local(event.position)
		if event.pressed: _begin(g,MOUSE,p)
		else: _end(g,MOUSE,p)
	elif event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if active==MOUSE: _move(g,g.to_local(event.position))
		elif active==IDLE: g.mouse=g.to_local(event.position)

func _begin(g,id: int,p: Vector2) -> void:
	if active!=IDLE or g.buttons.is_empty(): return
	active=id
	start=p
	initial_pan=g.pan
	g.mouse=p
	g.pointer=p
	g.finger_down=true
	context=_context(g)
	pressed=_hit(g,p)
	if not pressed.is_empty() and pressed[1]=="tool":
		g.held_card=pressed[2]
		g.hold_time=0.0

func advance(g,dt: float) -> void:
	if active==IDLE: return
	if context!=_context(g):
		cancel(g,false)
		return
	g.hold_time+=dt
	if not g.dragging and pressed.is_empty() and g.tool>=0 and g.hold_time>=0.26 and g.play_area(start) and g.BOARD.has_point(g.to_field(start)) and g.modal=="":
		g.placing=true
	if g.held_card>=0 and not g.dragging:
		if g.hold_time>=g.HOLD:
			g.card_help=g.held_card
			cancel(g)
			g.open_modal("card")

func _move(g,p: Vector2) -> void:
	g.pointer=p
	g.mouse=p
	if p.distance_to(start)>SLOP: g.dragging=true
	if not g.dragging or carrying or g.modal!="" or g.screen!="play" or not g.run.active(): return
	# 空地上滑动默认平移，按住等落点预览出现后才调整建筑位置。
	if pressed.is_empty():
		if g.play_area(start) and not g.targeting and not g.placing:
			g.panning=true
			g.selected=g.EMPTY
			context=_context(g)
			g.preview_id=-1
			g.move_view(initial_pan+p-start)
		return
	if p.y>=pressed[0].position.y-6: return
	var build: bool=pressed[1]=="tool"
	var aim: bool=pressed[1]=="spell" and g.run.spell
	if not build and not aim: return
	if g.selected!=g.EMPTY and not build: return
	if build and not g.can_plant(pressed[2]): return
	previous_tool=g.tool
	previous_target=g.targeting
	previous_cell=g.selected
	g.selected=g.EMPTY
	context=_context(g)
	g.tool=pressed[2] if build else -1
	g.targeting=aim
	g.placing=build
	carrying=true

func _end(g,id: int,p: Vector2) -> void:
	if active!=id: return
	if context!=_context(g):
		cancel(g,false)
		return
	_move(g,p)
	var from := pressed
	var to := _hit(g,p)
	var moved: bool=g.dragging
	var drop := carrying
	if g.panning:
		cancel(g)
		return
	var outside: bool=g.panel.has_area() and not g.panel.has_point(p)
	var start_outside: bool=not g.panel.has_point(start)
	if drop:
		var valid: bool=g.play_area(p) and (g.targeting or (g.BOARD.has_point(g.to_field(p)) and not g.run.towers.has(g.Run.cell_at(g.to_field(p)))))
		cancel(g,not valid)
		if valid:
			g.preview_id=-1
			g.field_action(p)
		return
	cancel(g)
	# 弹窗外只关闭本层，底下的暂停、建造、出售等操作都不能收到同一次轻点。
	var switch_card: bool=g.selected!=g.EMPTY and g.modal=="" and not from.is_empty() and from[1]=="tool"
	if outside and not switch_card and (g.modal!="" or g.selected!=g.EMPTY or (g.run and g.run.phase=="lose")):
		if not moved and start_outside: g.go_back()
		return
	if not from.is_empty():
		if not to.is_empty() and from[1]==to[1] and from[2]==to[2] and from[0]==to[0]:
			g.dispatch(from[1],from[2])
		return
	if not to.is_empty() or g.modal!="" or g.screen!="play" or not g.run.active(): return
	if not g.play_area(start) or not g.play_area(p): return
	if not moved or g.targeting or g.tool>=0: g.field_action(p)
