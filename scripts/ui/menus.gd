extends "res://scripts/ui/book.gd"

func _draw() -> void:
	buttons.clear()
	panel=Rect2()
	if screen=="home":
		draw_home()
	else:
		draw_field(modal=="" and run.active())
		if run.active():
			draw_hud()
		elif run.phase=="draft":
			draw_draft()
		else: draw_defeat()
	if modal!="":
		buttons.clear()
		draw_rect(canvas,Color("021920aa"))
		match modal:
			"income","card": draw_info()
			"mode": draw_mode()
			"pause": draw_pause()
			"settings": draw_settings()
			"guide": draw_book()
			"gifts": draw_gifts()
			"wave": draw_wave()
			"records": draw_records()
			"replace","empty": draw_confirm()
		close_button(panel)
	if notice_for>0:
		var w := normal.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+70
		box(Rect2(800-w/2,126,w,54),INK,GOLD,22,6)
		label(Vector2(800,153),notice,24,GOLD,true)
	if fade>0: draw_rect(canvas,Color(0,0,0,fade))

func draw_home() -> void:
	if run:
		draw_field(false)
		draw_rect(canvas,Color("061f2b68"))
		draw_texture_rect(shade,canvas,false)
	else:
		var bg := covered(TITLE)
		draw_texture_rect(TITLE,bg,false)
		draw_texture_rect(shade,canvas,false,Color(1,1,1,0.44))
		glow(bg.position+bg.size*Vector2(0.7925,0.546),165+sin(clock*1.7)*16,Color("ffcc5935"))
		motes(Rect2(628,214,947,523),41,clock)
	if modal!="": return
	var x := 395
	menu_shift=Vector2(usable.position.x*0.55,-45)
	draw_set_transform(menu_shift)
	draw_line(Vector2(178,157),Vector2(268,157),Color("dac482"),1.5)
	draw_line(Vector2(522,157),Vector2(612,157),Color("dac482"),1.5)
	sparkle(Vector2(170,157),7,GOLD)
	sparkle(Vector2(620,157),7,GOLD)
	label(Vector2(x,156),"D E W G A R D E N",23,GOLD,true,true)
	label(Vector2(x+2,259),"露盏花园",121,Color("011e29"),true,true,display_font)
	label(Vector2(x,252),"露盏花园",121,TEXT,true,true,display_font)
	label(Vector2(x,364),"无 尽 守 夜    ·    守 护 每 一 次 花 开",23,Color("ddeddf"),true)
	var has_run := run!=null
	var top := 422 if has_run else 467
	if has_run:
		label(Vector2(x,438),"%s    ·    第 %d %s    ·    %d 露珠"%[Catalog.DIFFICULTY[run.mode],run.day,{"day":"天","night":"夜","draft":"夜已守住"}[run.phase],run.dew],20,JADE,true)
		top+=54
	button(Rect2(140,top,510,96),"继续游戏" if has_run else "进入游戏","resume" if has_run else "mode",0,"gold",32)
	sparkle(Vector2(235,top+48),11,Color("ab772e"))
	sparkle(Vector2(555,top+48),11,Color("ab772e"))
	if has_run:
		top+=99
		button(Rect2(140,top+13,510,84),"开始新一局","mode",0,"glass",27)
	button(Rect2(140,top+112,247,84),"玩法介绍","guide",0,"glass",27)
	button(Rect2(403,top+112,247,84),"守夜攻略","guide",1,"glass",27)
	button(Rect2(140,top+211,247,84),"守夜手记","records",0,"glass",27)
	button(Rect2(403,top+211,247,84),"设置","settings",0,"glass",27)
	draw_set_transform(Vector2.ZERO)
	menu_shift=Vector2.ZERO
	if OS.has_feature("windows") and not OS.has_feature("editor"):
		button(Rect2(usable.end-Vector2(178,109),Vector2(150,83)),"退出","quit",0,"glass",25)

func draw_mode() -> void:
	popup(Rect2(181,78,1238,744))
	label(Vector2(800,161),"选择守夜难度",48,TEXT,true,true)
	label(Vector2(800,230),"从第一个白天开始，看看你能守住多少个夜晚。",23,MUTED,true)
	var subtitles := ["虫群稀疏，适合初次游玩","灵活布阵，应对四面来敌","敌人更多，生命和伤害更高"]
	for i in 3:
		var p := Vector2(414+386*i,460)
		var r := Rect2(p-Vector2(181,176),Vector2(362,412))
		var over := hit(r,"new",i)
		var col := [JADE,GOLD,ROSE][i] as Color
		box(r,Color("235357") if over else PANEL,col,26,10,3 if over else 1)
		glow(p-Vector2(0,70),113,Color(col,0.23))
		sprite([9,11,15][i],p-Vector2(0,76),156)
		label(p+Vector2(0,44),Catalog.DIFFICULTY[i],34,col,true,true)
		label(p+Vector2(0,99),subtitles[i],23,TEXT,true)
		label(p+Vector2(0,155),"初始露珠  %d"%[425,350,325][i],21,MUTED,true)
		label(p+Vector2(0,194),"最高纪录  %d 夜"%records[i],22,MUTED,true)
	if run: label(Vector2(800,758),"当前已有进度，选择难度后需要确认是否替换。",23,GOLD,true)

func draw_pause() -> void:
	popup(Rect2(497,53,606,794))
	sprite(11,Vector2(800,141),132)
	label(Vector2(800,246),"已暂停",42,TEXT,true,true)
	label(Vector2(800,306),"%s   ·   第 %d %s   ·   已击退 %d 只"%[Catalog.DIFFICULTY[run.mode],run.day,"夜" if run.phase=="night" else "天",run.kills],24,MUTED,true)
	button(Rect2(570,363,460,94),"继续游戏","close",0,"gold",26)
	button(Rect2(570,475,460,86),"玩法介绍","guide",0,"base",26)
	button(Rect2(570,579,460,86),"设置","settings",0,"base",26)
	button(Rect2(570,683,460,86),"保存并返回首页","home",0,"base",26)
	label(Vector2(800,807),"关闭游戏后也可以继续。",22,MUTED,true)

func draw_settings() -> void:
	popup(Rect2(398,109,804,682))
	label(Vector2(800,190),"设置",42,TEXT,true,true)
	for i in 3:
		var y := 306+i*113
		var setting: bool=prefs[["music","effects","low_fx"][i]]
		label(Vector2(493,y),["背景音乐","操作与战斗音效","精简特效"][i],29,TEXT)
		button(Rect2(917,y-43,196,86),"开启" if setting else "关闭","setting",i,"active" if setting else "base",27)
	label(Vector2(800,615),"切到后台会自动暂停并保存进度。",23,MUTED,true)
	button(Rect2(595,656,410,91),"完成","close",0,"gold",28)

func draw_confirm() -> void:
	var replacing := modal=="replace"
	popup(Rect2(386,231,828,438))
	label(Vector2(800,332),"开始新一局？" if replacing else "还没有攻击建筑",36,TEXT,true,true)
	label(Vector2(800,431),"将替换当前进度，已取得的纪录会保留。" if replacing else "建议先种几株连珠，抵挡靠近莲心的虫群。",25,MUTED,true)
	button(Rect2(462,513,326,94),"取消" if replacing else "继续布防","close",0,"base",26)
	button(Rect2(812,513,326,94),"确认新开" if replacing else "仍然迎战","confirm",0,"warn",26)

func draw_draft() -> void:
	draw_rect(canvas,Color("041c29ce"))
	button(Rect2(usable.position+Vector2(22,22),Vector2(184,88)),"保存离开","home",0,"glass",25)
	label(Vector2(800,112),"第 %d 夜守住了"%run.day,48,TEXT,true,true)
	var r := run.report
	label(Vector2(800,186),"击退 %d 只     ·     损失 %d 株     ·     守夜 +%d     ·     额外收入 +%d"%[r.kills,r.lost,r.bonus,r.income],23,MUTED,true)
	if r.leaks>0:
		label(Vector2(800,228),"%d 只残敌，莲心损失 %d，守夜奖励减半"%[r.leaks,r.penalty],20,ROSE,true)
	label(Vector2(800,289),"选择一份清晨祝福",29,GOLD,true,true)
	for i in 3:
		var id: int=run.choices[i]
		var gift: Array=Catalog.GIFTS[id]
		var p := Vector2(366+i*434,513)
		var rct := Rect2(p-Vector2(205,167),Vector2(410,383))
		var over := hit(rct,"choose",i)
		box(rct,Color("215158") if over else PANEL,GOLD if over else LINE,26,10,2)
		label(p+Vector2(-172,-137),"%02d"%(i+1),19,MUTED)
		glow(p-Vector2(0,61),110,Color("ffe88147"))
		sprite(gift[2],p-Vector2(0,65),154)
		label(p+Vector2(0,49),gift[0],32,GOLD,true,true)
		label(p+Vector2(0,108),gift[1],22,TEXT,true)
		var detail := "立即生效" if id>=8 else "本局持续   ·   已有 %d 层"%run.gifts[id]
		label(p+Vector2(0,169),detail,23,JADE,true)
	label(Vector2(800,801),"选择后进入第 %d 天    ·    现有 %d 露珠    ·    莲心 %d / %d"%[run.day+1,run.dew,ceili(run.core().hp),run.core().maxhp],21,TEXT,true)

func draw_defeat() -> void:
	draw_rect(canvas,Color("0c1720c7"))
	popup(Rect2(388,96,824,708))
	close_button(panel,"home")
	sprite(11,Vector2(800,195),132,Color("aec3cd"))
	label(Vector2(800,303),"守住了 %d 夜"%(run.day-1),46,GOLD,true,true)
	label(Vector2(800,371),"第 %d 夜，%s。"%[run.day,run.cause],22,TEXT,true)
	label(Vector2(800,428),"%s    ·    %s    ·    最高 %d 夜"%[Catalog.DIFFICULTY[run.mode],"新纪录" if run.day-1>old_best else "本局结束",records[run.mode]],21,JADE,true)
	for i in 4:
		var p := Vector2(548+168*i,522)
		label(p,str([run.kills,run.bosses,run.built,run.lost][i]),32,TEXT,true,true)
		label(p+Vector2(0,43),["击退虫群","击退虫王","种植","损失"][i],19,MUTED,true)
	button(Rect2(462,647,323,96),"返回首页","home",0,"base",26)
	button(Rect2(815,647,323,96),"再守一局","retry",0,"gold",25)
