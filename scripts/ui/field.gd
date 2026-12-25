extends "res://scripts/ui/skin.gd"

const BOARD := Rect2(191,106,1218,638)
const PAN_LIMIT := Vector2(10,5)*Run.CELL
var pan := Vector2.ZERO
var panning := false
var placing := false
var preview_id := -1

func to_field(point: Vector2) -> Vector2:
	return point-pan

func to_screen(point: Vector2) -> Vector2:
	return point+pan

func move_view(offset: Vector2) -> void:
	pan=offset.clamp(-PAN_LIMIT,PAN_LIMIT)

func play_area(p: Vector2) -> bool:
	return p.y>=usable.position.y+100 and p.y<usable.end.y-154 and usable.has_point(p)

func draw_field(interactive: bool) -> void:
	var grass := covered(FIELD).grow(36)
	grass.position+=pan*0.055
	draw_texture_rect(FIELD,grass,false,Color.WHITE.lerp(Color("5c8aaa"),night))
	draw_rect(canvas,Color(0.06,0.10,0.32,0.45*night))
	if run.last_hit>0:
		draw_rect(canvas,Color(1,0.16,0.06,run.last_hit*0.7))
	# 世界元素统一偏移。界面、技能准星和虫王血条使用屏幕坐标。
	draw_set_transform(pan)
	if night>0 and not prefs.low_fx:
		motes(Rect2(10,100,1580,640),38,clock)
		for t in run.towers.values():
			glow(t.pos,96,Color(0.97,0.93,0.25,night*0.15))
	var cell := Run.cell_at(to_field(mouse))
	var hover := Run.valid(cell) and interactive and not panning and play_area(mouse)
	var have_tool := tool>=0 and interactive
	if have_tool or (panning and interactive):
		for x in 22:
			var start := BOARD.position+Vector2(x*58,0)
			draw_line(start,start+Vector2(0,638),Color("fffbe350"),1.5,true)
		for y in 12:
			var start := BOARD.position+Vector2(0,y*58)
			draw_line(start,start+Vector2(1218,0),Color("fffbe350"),1.5,true)
		for x in range(-10,11):
			for y in range(-5,6):
				draw_circle(Run.pos(Vector2i(x,y)),2.5,Color("28472868"),true,-1,true)
		if tool==5 and run.day==1 and run.phase=="day":
			for c in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				if run.towers.has(c): continue
				var center := Run.pos(c)
				draw_circle(center,22,Color("ffffba48"),true,-1,true)
				draw_arc(center,20+sin(clock*3)*2,0,TAU,36,Color("fffadb"),2.0,true)
				draw_line(center-Vector2(7,0),center+Vector2(7,0),TEXT,3,true)
				draw_line(center-Vector2(0,7),center+Vector2(0,7),TEXT,3,true)
	elif run.phase=="day" and interactive:
		for x in range(-3,4):
			for y in range(-3,4):
				var c := Vector2i(x,y)
				if not run.towers.has(c):
					draw_circle(Run.pos(c),2.6,Color("446d3a72"),true,-1,true)
	if interactive and run.towers.has(selected):
		var tower: Dictionary=run.towers[selected]
		box(Rect2(tower.pos-Vector2(29,29),Vector2(58,58)),Color("e2ffbc60"),TEXT,14,0,3)
		_range(tower.pos,tower.radius,Color.WHITE)
	elif hover and not targeting:
		var p := Run.pos(cell)
		if have_tool or run.towers.has(cell):
			var danger := have_tool and (run.towers.has(cell) or run.dew<Catalog.cost(tool))
			var col := ROSE if danger else TEXT
			box(Rect2(p-Vector2(28,28),Vector2(56,56)),Color(col,0.31),col,13,0,2)
			if have_tool:
				_range(p,Catalog.stats(tool,1,run.gifts).radius,col)
				if not run.towers.has(cell): sprite(tool,p,58,Color.WHITE*Color(1,1,1,0.8))
	if run.phase=="day" and not have_tool:
		var anchor: Vector2=[Vector2(800,135),Vector2(1430,425),Vector2(800,703),Vector2(170,425)][run.pressure]
		var arrow := Vector2.from_angle(PI/2+PI*0.5*run.pressure)
		anchor+=arrow*sin(clock*3)*4
		for i in 2:
			var a := anchor-arrow*i*12
			var b := a-arrow*10
			draw_polyline(PackedVector2Array([b+arrow.orthogonal()*11,a,b-arrow.orthogonal()*11]),Color("923e28"),5,true)
	glow(Run.CENTER,98+sin(clock*2)*6,Color("ffea898d"))
	for t in run.towers.values():
		var p: Vector2 = t.pos
		var sz := 58.0 if t.type!=11 else 74.0
		draw_set_transform(to_screen(p)+Vector2(0,18),0,Vector2(1,0.32))
		draw_circle(Vector2.ZERO,sz*0.42,Color("0c2e283d"),true,-1,true)
		draw_set_transform(pan)
		if t.type==11: p.y+=sin(clock*2.7)*3-6
		if t.type==3: _range(p,t.radius,Color("57ffee"),0.08)
		if t.type==1 and run.phase=="day": sparkle(p+Vector2(10,-16+sin(clock*2)*4),6,GOLD)
		p.x-=t.kick*t.direction*24
		sprite(t.type,p,sz+t.kick*24,Color(1+t.flash*3,1-t.flash*3,1-t.flash*3),t.type in [0,5,7] and t.direction<0)
		if t.lv>1:
			for i in t.lv:
				var point: Vector2 = t.pos+Vector2((i-(t.lv-1)/2.0)*10,20)
				draw_circle(point,5,INK,true,-1,true)
				sparkle(point,5,GOLD)
		if t.hp<t.maxhp:
			bar(Rect2(t.pos+Vector2(-21,25),Vector2(42,5)),t.hp/t.maxhp,JADE if t.hp>t.maxhp*0.35 else ROSE)
	for e in run.enemies:
		if e.kind==3 and e.charge>0:
			var progress: float=1.0-e.charge/Run.Combat.CHARGE_TIME
			var radius := Run.Combat.BLAST_RADIUS
			draw_dashed_line(e.pos,e.impact,Color("ffb697"),3,9)
			_range(e.impact,radius,Color("ff5034"),0.25)
			draw_arc(e.impact,radius*progress,0,TAU,60,Color("fff09e"),4,true)
			draw_arc(e.pos,61,-PI/2,-PI/2+TAU*progress,64,GOLD,4,true)
		var p: Vector2 = e.pos
		var sz: float = [44,40,56,94][e.kind]
		if e.freeze<=0: p.y+=sin(clock*14+e.id)*2.5
		else: glow(p,sz,Color("72faffbf"))
		var tint := Color("71e4ff") if e.freeze>0 else (Color("a7ffcf") if e.slow<1 else Color.WHITE)
		sprite(12+e.kind,p,sz,tint*Color(1+e.flash*10,1+e.flash*7,1+e.flash*4),e.dir<0)
		if e.hp<e.maxhp or e.kind==3:
			bar(Rect2(p+Vector2(-sz*0.4,-sz*0.54),Vector2(sz*0.8,5 if e.kind!=3 else 9)),e.hp/e.maxhp,ROSE)
	for fx in run.effects:
		var k: float = fx.time/fx.life
		var col := Color(fx.color,k)
		if fx.radius>0:
			var rad: float = fx.radius*(1-k*k)
			draw_arc(fx.a,rad,0,TAU,48,col,2+k*3,true)
			for i in (0 if prefs.low_fx else 6):
				sparkle(fx.a+Vector2.from_angle(i*TAU/6+rad*0.008)*rad*1.1,k*6,col)
		else:
			draw_line(fx.a,fx.b,Color(col,0.24*k),7,true)
			if fx.color==Color("96ffff"):
				var pts := PackedVector2Array([fx.a])
				for j in range(1,7):
					var mid: Vector2=fx.a.lerp(fx.b,j/7.0)
					pts.append(mid+Vector2.from_angle(j*23+int(k*6))*6)
				pts.append(fx.b)
				draw_polyline(pts,col,3,true)
			else:
				draw_line(fx.a,fx.b,col,2.4,true)
				var orb: Vector2=fx.b.lerp(fx.a,k*k)
				draw_circle(orb,3.8,Color(col,0.87),true,-1,true)
				glow(orb,13,Color(col,0.45))
			sparkle(fx.b,10*k,col)
	draw_set_transform(Vector2.ZERO)
	for e in run.enemies:
		if e.kind!=3: continue
		var text := "夜冠虫王"
		if e.charge>0: text="震击 %.1f 秒    ·    "%e.charge+("星落可打断" if run.spell else "即将落下")
		var point := Vector2(800,142 if to_screen(e.pos).y>280 else 690)
		box(Rect2(point-Vector2(184,34),Vector2(368,68)),PANEL,ROSE,17,5)
		label(point-Vector2(0,9),text,20,GOLD if e.charge>0 else TEXT,true,true)
		bar(Rect2(point+Vector2(-158,12),Vector2(316,9)),e.hp/e.maxhp,ROSE)
		break
	if interactive and targeting and not panning and play_area(mouse):
		_range(mouse,run.spell_radius(),GOLD,0.20)
		sparkle(mouse,14,GOLD)

func _range(p: Vector2, radius: float, color: Color, strength:=0.15) -> void:
	if radius<=0: return
	draw_circle(p,radius,Color(color,strength))
	draw_arc(p,radius,0,TAU,80,Color(color,strength*4.5),2,true)
