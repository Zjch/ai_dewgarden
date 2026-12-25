extends "res://scripts/ui/hud.gd"

const LESSONS := [
	["01   种下第一圈防线","点下方的连珠，再点莲心上下左右四格。标准模式还剩 50 露珠，","可在主攻方向加一道石盾。白天没有倒计时，想好再迎战。",5],
	["02   让莲心活到清晨","虫群从四面寻找最近的建筑。石盾和荆棘能吸引附近的敌人。","点击顶部虫群查看编成，每逢第 5 夜有虫王从主攻方向来袭。",12],
	["03   及时增援","夜间依然能种植和升级。点「星落」再点虫群，每夜一次。","击杀可获得露珠。90 秒仍有残敌，每只扣莲心 3 点，最多 30 点。",10],
	["04   经营花园","清晨结算守夜奖励和露盏收入，再从三种祝福中选一种。","当天新种的建筑可在入夜前全额撤回。升级回满生命，白天可修复。",1]
]
const ADVICE := [
	["开局   ·   先守再种","连珠密集种在莲心四周，让每个方向都能得到多株支援。","风暴模式先补爆苞、向阳和远狙，推迟种植第二株露盏。",0],
	["第 3 夜   ·   疾翼蜂","疾翼蜂血少、移动很快。把雾罩放到火力重叠处，延长攻击时间。","霜环能暂时冻结整片区域，解冻后敌人会短暂免疫。",13],
	["第 4 夜   ·   赤甲虫","赤甲虫很耐打，远狙优先瞄准剩余生命最高的目标。","虫群在盾前聚集时，爆苞的溅射和雷蕊的连锁格外有效。",14],
	["每逢第 5 夜   ·   夜冠虫王","看主攻方向的双箭头，提前放好石盾和向阳。虫王抗减速和冻结。","红圈出现时用星落击中虫王，打断震击。破甲祝福能增加输出。",15]
]

func draw_book() -> void:
	popup(Rect2(100,32,1400,836))
	for i in 4:
		button(Rect2(135+i*311,55,297,82),["玩法介绍","守夜攻略","建筑图鉴","虫群图鉴"][i],"chapter",i,"active" if page==i else "base",27)
	if page<2:
		var list := LESSONS if page==0 else ADVICE
		for i in 4:
			var p := Vector2(177,178+150*i)
			var row: Array=list[i]
			sprite(row[3],p+Vector2(70,62),112)
			label(p+Vector2(154,18),row[0],29,GOLD,false,true)
			label(p+Vector2(154,60),row[1],25,TEXT)
			label(p+Vector2(154,98),row[2],25,TEXT)
			if i<3: draw_line(p+Vector2(155,128),p+Vector2(1140,128),LINE,1)
		label(Vector2(800,812),"滑动战场移动视野，点「回中心」复位。点卡片看属性，也可拖到空地种植。",23,MUTED,true)
	elif page==2:
		for i in 12:
			var x := 128+i%2*675
			var y := 210+int(i/2.0)*116
			var row: Array=Catalog.TOWERS[i]
			sprite(i,Vector2(x+42,y),82)
			label(Vector2(x+97,y-19),row[0]+"   ·   "+row[1],25,GOLD,false,true)
			label(Vector2(x+298,y-19),"%d 露珠    生命 %d"%[row[2],row[3]],22,JADE)
			label(Vector2(x+97,y+16),row[7],22,TEXT)
	else:
		var tips := ["最常见的虫子，近身啃咬。用连珠和弹荚就能拦下。","从第 3 夜出现。行动迅速，优先减速或使用星落。","从第 4 夜出现。血厚、攻击重，适合用远狙集火。","每 5 夜出现。只从主攻方向来袭，冻结时长减半。"]
		for i in 4:
			var p := Vector2(175,176+150*i)
			sprite(12+i,p+Vector2(75,64),120)
			label(p+Vector2(174,24),Catalog.NAMES[i],29,GOLD,false,true)
			var stat := Run.Waves.profile(run.day if run else 1,i,run.mode if run else 1)
			label(p+Vector2(405,26),"生命 %d     啃咬 %.1f     奖励 %d 露珠"%[stat.hp,stat.atk,stat.reward],23,JADE)
			label(p+Vector2(174,75),tips[i],25,TEXT)
		label(Vector2(800,813),"数值按当前对局计算，未开始时显示标准第 1 夜的基础属性。",22,MUTED,true)

func draw_wave() -> void:
	popup(Rect2(245,91,1110,718))
	label(Vector2(800,202),"第 %d 夜  ·  %s面主攻"%[run.day,Run.DIRECTIONS[run.pressure]],37,TEXT,true,true)
	label(Vector2(800,264),"整夜共 %d 只    ·    其余方向也会有虫群出现"%run.wave.size(),21,MUTED,true)
	for i in 4:
		var p := Vector2(410+260*i,408)
		box(Rect2(p-Vector2(120,96),Vector2(240,278)),Color("163f48"),LINE,20)
		sprite(12+i,p-Vector2(0,12),149,Color.WHITE if run.wave.has(i) else Color("769197"))
		label(p+Vector2(0,91),Catalog.NAMES[i],25,MUTED,true)
		label(p+Vector2(0,132),"× %d"%run.wave.count(i),29,GOLD,true,true)
	var weather: Array=Run.Waves.WEATHER[Run.Waves.weather(run.day)]
	label(Vector2(800,621),weather[0]+"   ·   "+weather[1],24,JADE,true)
	button(Rect2(602,673,396,90),"回到花园","close",0,"gold",24)

func draw_gifts() -> void:
	popup(Rect2(116,56,1368,788))
	label(Vector2(800,158),"本局祝福",38,TEXT,true,true)
	for i in Catalog.GIFTS.size():
		var p := Vector2(196+676*(i%2),233+int(i/2.0)*105)
		var data: Array=Catalog.GIFTS[i]
		var count: int=run.gifts[i]
		sprite(data[2],p,75,Color.WHITE if count else Color("788c8d"))
		label(p+Vector2(62,-18),data[0]+"   × %d"%count,26,GOLD if count else MUTED,false,true)
		label(p+Vector2(62,17),data[1],23,TEXT if count else MUTED)
	label(Vector2(1138,756),"每个清晨可选一次祝福。",20,JADE,true)

func draw_records() -> void:
	popup(Rect2(200,88,1200,724))
	label(Vector2(800,172),"守夜手记",40,TEXT,true,true)
	label(Vector2(800,232),"累计击退 %d 只虫子   ·   种下 %d 株植物   ·   守卫 %d 次"%[totals.kills,totals.built,totals.games],25,MUTED,true)
	for i in 3:
		var p := Vector2(482+i*318,353)
		box(Rect2(p-Vector2(150,72),Vector2(300,144)),Color("1c474a"),LINE,18)
		label(p-Vector2(0,31),Catalog.DIFFICULTY[i]+"  ·  最高纪录",21,MUTED,true)
		label(p+Vector2(0,20),"%d 夜"%records[i],35,GOLD,true,true)
	var best: int=records.max()
	var badges := [["初见晨光",best,1,11],["百虫退散",totals.kills,100,12],["花园匠人",totals.built,60,9],["迎战虫王",totals.bosses,1,15],["长夜守望",best,15,7]]
	for i in 5:
		var p := Vector2(425+i*188,561)
		var badge: Array=badges[i]
		var won: bool=badge[1]>=badge[2]
		if won: glow(p,86,Color("ffe07b59"))
		sprite(badge[3],p,115,Color.WHITE if won else Color("718a8e"))
		label(p+Vector2(0,89),badge[0],23,GOLD if won else MUTED,true,true)
		label(p+Vector2(0,131),"已达成" if won else "%d / %d"%[badge[1],badge[2]],19,JADE if won else MUTED,true)
	label(Vector2(800,751),"纪录按完整守住的夜晚计算。",23,MUTED,true)
