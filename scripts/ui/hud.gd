extends "res://scripts/ui/field.gd"

func draw_hud() -> void:
	var day := run.phase=="day"
	var left := usable.position.x+20
	var right := usable.end.x-20
	var y := usable.position.y+54
	var width := right-left
	var gap := 12.0
	var extra := (width-1560)/4.0
	button(Rect2(left,y-42,84,84),"<back>","home",0,"glass")
	var money := Rect2(left+96,y-42,174+extra,84)
	box(money,PANEL,LINE,18,4)
	drop(money.position+Vector2(29,43),13)
	label(money.position+Vector2(53,26),str(run.dew),30 if run.dew<100000 else 25,GOLD,false,true)
	label(money.position+Vector2(53,60),"晨收 +%d"%run.income(),21,JADE)
	hit(money,"income")
	var hp := Rect2(money.end.x+gap,y-42,228+extra,84)
	box(hp,PANEL,LINE,18,4)
	sprite(11,hp.position+Vector2(37,42),68)
	var c := run.core()
	label(hp.position+Vector2(74,30),"%d / %d"%[ceili(c.hp),c.maxhp],24 if c.maxhp<1000 else 21,TEXT,false,true)
	bar(Rect2(hp.position+Vector2(74,55),Vector2(hp.size.x-90,11)),c.hp/c.maxhp,JADE if c.hp/c.maxhp>0.3 else ROSE)
	hit(hp,"core")
	var controls := right-470-extra
	var wave := Rect2(hp.end.x+gap,y-42,controls-hp.end.x-gap*2,84)
	box(wave,PANEL,LINE,18,4)
	var center := wave.get_center()
	var origin := Vector2(wave.position.x,y)
	var tint := GOLD if day else Color("c3ceff")
	draw_circle(origin+Vector2(39,0),15,tint,true,-1,true)
	if day:
		for i in 8:
			var dir := Vector2.from_angle(PI*i/4)
			draw_line(origin+Vector2(39,0)+dir*19,origin+Vector2(39,0)+dir*25,GOLD,3,true)
	else: draw_circle(origin+Vector2(46,-6),13,INK,true,-1,true)
	label(origin+Vector2(75,0),"第 %d %s"%[run.day,"天" if day else "夜"],28 if run.day<100 else 24,tint,false,true)
	draw_line(origin+Vector2(193,-26),origin+Vector2(193,26),LINE,2)
	var remaining := run.wave.size()-run.cursor+run.enemies.size()
	var subtitle := "%s面主攻  ·  %d 只"%[Run.DIRECTIONS[run.pressure],run.wave.size()] if day else "余 %d 只   %d 秒"%[remaining,ceili(90-run.elapsed)]
	label(origin+Vector2(214,-15),subtitle,24,TEXT,false,true)
	if day:
		var weather: String=Run.Waves.WEATHER[Run.Waves.weather(run.day)][0] if run.day>4 else "布防"
		label(origin+Vector2(214,17),weather+"  ·  查看虫群",21,ROSE if run.day%5==0 else MUTED)
	else: bar(Rect2(origin+Vector2(214,14),Vector2(wave.size.x-311,9)),1-remaining/float(run.wave.size()),JADE)
	sprite(15 if run.day%5==0 else (14 if run.day>=4 else 12),Vector2(wave.end.x-48,center.y),66)
	hit(wave,"wave")
	var reacting := false
	for enemy in run.enemies:
		if enemy.kind==3 and enemy.charge>0 and run.spell: reacting=true
	button(Rect2(controls,y-42,133+extra,84),"祝福 %d"%(run.day-1),"gifts",0,"base",24)
	button(Rect2(right-325,y-42,102,84),"图鉴","guide",2,"base",25)
	var next := 1 if speed==4 else speed*2
	button(Rect2(right-211,y-42,115,84),"×%d"%(1 if reacting else speed),"speed",next,"active",31)
	button(Rect2(right-84,y-42,84,84),"<pause>","pause")
	draw_deck(day)
	if pan!=Vector2.ZERO and selected==EMPTY:
		button(Rect2(left,usable.end.y-264,146,88),"回中心","recenter",0,"glass",25)
	if run.towers.has(selected):
		tower_panel(run.towers[selected])
	elif preview_id>=0 and not targeting:
		if not placing: plant_preview(preview_id)
		if tool>=0: button(Rect2(right-142,usable.end.y-264,142,88),"取消","cancel",0,"glass",26)
	elif targeting:
		if not finger_down: tip("点虫群释放星落，再点星落取消")
	elif tool>=0:
		if not finger_down and pan==Vector2.ZERO:
			tip("%s  ·  点空地种植，滑动可移动视野"%Catalog.TOWERS[tool][0])
		button(Rect2(right-142,usable.end.y-264,142,88),"取消","cancel",0,"glass",26)
	elif run.day==1 and day and pan==Vector2.ZERO:
		if run.built==0: tip("点连珠查看属性，滑动战场移动视野",true)
		elif run.built<4 and run.dew>=75: tip("让射程互相覆盖，优先保护中央的莲心",true)
		else: tip("点建筑可升级，准备好后迎接夜晚",true)
	elif run.day==1 and not day and run.spell and pan==Vector2.ZERO: tip("虫群靠近时，点右下角星落，再点虫群")
	if placing and tool>=0 and play_area(pointer) and BOARD.has_point(to_field(pointer)): placement_preview()
	if reacting and speed!=1:
		box(Rect2(right-270,y+55,270,54),PANEL,LINE,16)
		label(Vector2(right-135,y+82),"虫王蓄力，暂缓至 ×1",22,GOLD,true)
	if held_card>=0 and not dragging and hold_time>0.09:
		var p := pointer-Vector2(0,104)
		draw_circle(p,30,INK,true,-1,true)
		draw_arc(p,24,-PI/2,-PI/2+TAU*minf(1,hold_time/HOLD),40,GOLD,5,true)

# 把落点与相邻格子一并显示在手指上方，靠近顶栏时移至一侧。
func placement_preview() -> void:
	var cell := Run.cell_at(to_field(pointer))
	var center := to_screen(Run.pos(cell))
	var offset := Vector2(0,-173)
	if center.y<385: offset=Vector2(184 if center.x<800 else -184,80)
	var p := center+offset
	p.x=clampf(p.x,usable.position.x+108,usable.end.x-108)
	var valid := not run.towers.has(cell)
	var edge := JADE if valid else ROSE
	draw_line(center,p,edge,3,true)
	box(Rect2(p-Vector2(103,101),Vector2(206,202)),PANEL,edge,22,6,3)
	for x in range(-1,2):
		for y in range(-1,2):
			var c := cell+Vector2i(x,y)
			var q := p+Vector2(59*x,53*y-15)
			if not Run.valid(c): continue
			if c==cell:
				box(Rect2(q-Vector2(28,26),Vector2(56,52)),Color(edge,0.2),edge,8,0,2)
				sprite(tool if valid else run.towers[c].type,q,55)
			elif run.towers.has(c): sprite(run.towers[c].type,q,48)
			else: draw_circle(q,4,LINE,true,-1,true)
	label(p+Vector2(0,76),"松手种植" if valid else "已有建筑",22,edge,true,true)

func tip(s: String, high:=false) -> void:
	var y := 209 if high else 699
	var w := int(normal.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x)+68
	box(Rect2(800-w/2.0,y-30,w,60),Color("0f323be3"),Color("709d8e"),25,4)
	label(Vector2(800,y),s,25,TEXT,true)

func draw_deck(day: bool) -> void:
	var area := Rect2(usable.position.x+12,usable.end.y-154,usable.size.x-24,146)
	box(area,Color("082935f7"),LINE,24,7)
	var action_width := clampf(area.size.x*0.153,235,294)
	var slot := (area.size.x-32-action_width)/11
	var full := run.count(1)>=4
	for id in 11:
		var r := Rect2(area.position+Vector2(10+id*slot,9),Vector2(slot-7,128))
		var enough := run.dew>=Catalog.cost(id) and (id!=1 or not full)
		var over := hit(r,"tool",id)
		var active := tool==id or (preview_id==id and not dragging)
		var bg := Color("25535a") if enough else Color("173a44")
		var outline := LINE
		if over or active:
			bg=Color("397263")
			outline=JADE
		if active or (run.day==1 and day and run.built==0 and id==5): outline=GOLD
		box(r,bg,outline,15,0,3 if outline!=LINE else 1)
		var p := r.get_center()
		sprite(id,p+Vector2(0,-29),71,Color.WHITE if enough else Color("aec4ca"))
		label(p+Vector2(0,17),Catalog.TOWERS[id][0],24,TEXT if enough else MUTED,true,true)
		drop(p+Vector2(-25,46),8)
		label(p+Vector2(9,45),"已满" if id==1 and full else str(Catalog.cost(id)),22,GOLD if enough else Color("bdc8ca"),true,true)
	var r := Rect2(area.end-Vector2(action_width+11,137),Vector2(action_width,128))
	var over := hit(r,"night" if day else "spell")
	var accent := GOLD if day else (JADE if run.spell else LINE)
	if targeting: accent=GOLD
	box(r,accent.lightened(0.13) if over else accent,Color("ffffd394"),17,4,2)
	var p := r.get_center()
	var text := "迎接夜晚" if day else ("星落" if run.spell else "星落已用")
	if targeting: text="取消星落"
	label(p-Vector2(0,18),text,33,INK,true,true)
	var help := "布防不限时" if day else ("每夜一次" if run.spell else "次夜恢复")
	label(p+Vector2(0,26),"点虫群释放" if targeting else help,23,INK,true)

func desc(pos: Vector2, s: String) -> void:
	label(pos,s.left(19),23,TEXT)
	if s.length()>19: label(pos+Vector2(0,31),s.substr(19),23,TEXT)

func stat_line(id: int,t: Dictionary) -> String:
	match id:
		1: return "清晨产出  %d  露珠"%t.power
		2: return "啃咬减伤  %d%%"%t.power
		3: return "减速  %d%%      范围  %d"%[t.power,t.radius]
		4: return "反伤  %d"%t.power
		6: return "冻结  %.2f 秒    范围  %d    间隔 %.1f 秒"%[t.power,t.radius,1/t.rate]
		9: return "治疗  %d    范围  %d    每 2 秒一次"%[t.power,t.radius]
		11: return "白天每次可恢复最多 90 生命"
	return "伤害  %.1f    射程  %d    每秒  %.2f 次"%[t.power,t.radius,t.rate]


func plant_details(r: Rect2,id: int,level: int,hp: float,stats: Dictionary,close: String) -> void:
	var pos := r.position
	hit(r,"block")
	box(r,PANEL,LINE,26,10)
	sprite(id,pos+Vector2(67,66),96)
	label(pos+Vector2(130,46),Catalog.TOWERS[id][0]+("   Lv.%d"%level if id!=Run.CORE else ""),30,GOLD,false,true)
	label(pos+Vector2(130,89),"生命   %d / %d"%[ceili(hp),stats.maxhp],23,TEXT)
	close_button(r,close)
	label(pos+Vector2(29,158),stat_line(id,stats),23,JADE)
	desc(pos+Vector2(29,213),Catalog.TOWERS[id][7])

func plant_preview(id: int) -> void:
	# 不占用弹窗层，战场仍然接受种植和拖动。
	var pos := Vector2(usable.end.x-528,166)
	var r := Rect2(pos,Vector2(504,364))
	var stats := Catalog.stats(id,1,run.gifts)
	plant_details(r,id,1,stats.maxhp,stats,"hide_info")
	draw_line(pos+Vector2(28,269),pos+Vector2(476,269),LINE,2)
	drop(pos+Vector2(44,315),12)
	label(pos+Vector2(69,313),"种植  %d"%Catalog.cost(id),25,GOLD,false,true)
	var msg := "点空地种植"
	if tool<0:
		msg="再次选择" if run.dew>=Catalog.cost(id) else "还差 %d 露珠"%(Catalog.cost(id)-run.dew)
		if id==1 and run.count(1)>=4: msg="露盏已满"
	label(pos+Vector2(343,313),msg,23,JADE if tool>=0 else ROSE,true,true)

func tower_panel(t: Dictionary) -> void:
	var pos := Vector2(usable.position.x+24 if to_screen(t.pos).x>800 else usable.end.x-528,166)
	var id: int=t.type
	var base := id==11
	panel=Rect2(pos,Vector2(504,394 if base else 492))
	plant_details(panel,id,t.lv,t.hp,t,"cancel")
	var repair := run.repair_price(t.cell)
	var can_fix := repair>0 and run.phase=="day"
	var msg := "白天可修复" if run.phase!="day" else ("修复  %d"%repair if repair else "生命已满")
	button(Rect2(pos+Vector2(24,282),Vector2(456 if base else 220,84)),msg,"repair",0,"active" if can_fix and run.dew>=repair else "off",24)
	if not base:
		button(Rect2(pos+Vector2(260,282),Vector2(220,84)),("撤回  +%d" if t.get("fresh",false) else "出售  +%d")%run.sell_value(t),"sell",0,"base" if t.get("fresh",false) else "warn",24)
		var price := Catalog.cost(id,t.lv) if t.lv<3 else 0
		button(Rect2(pos+Vector2(24,382),Vector2(456,84)),"升级并回满生命    %d"%price if price else "已升至满级","upgrade",0,"gold" if price and run.dew>=price else "off",25)

func draw_info() -> void:
	popup(Rect2(382,185,836,530))
	var income := modal=="income"
	var id := 1 if income else card_help
	var data: Array=Catalog.TOWERS[id]
	sprite(id,Vector2(800,287),150)
	label(Vector2(800,403),"露珠   ·   %d"%run.dew if income else data[0]+"   ·   "+data[1],36,GOLD,true,true)
	var stats := Catalog.stats(id,1,run.gifts)
	label(Vector2(800,470),"下个清晨预计额外收入  +%d"%run.income() if income else "生命  %d    "%stats.maxhp+stat_line(id,stats),26,JADE,true)
	label(Vector2(800,531),"击退虫群、守夜与种下露盏都能赚取露珠。" if income else data[7],25,TEXT,true)
	if income:
		button(Rect2(599,589,402,90),"知道了","close",0,"gold",28)
	else:
		var enabled := run.dew>=Catalog.cost(id) and (id!=1 or run.count(1)<4)
		button(Rect2(599,589,402,90),"选择种植   %d"%data[2] if enabled else ("露盏已满" if id==1 and run.count(1)>=4 else "露珠不足"),"select_card",id,"gold" if enabled else "off",28)
