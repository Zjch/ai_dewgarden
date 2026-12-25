extends RefCounted

const Catalog = preload("res://scripts/data/tower_catalog.gd")
const Waves = preload("res://scripts/systems/wave_rules.gd")
const Combat = preload("res://scripts/systems/combat.gd")
const CENTER := Vector2(800,425)
const CELL := 58
const CORE := 11
const TIME_LIMIT := 90.0
const STEP := 1.0/30.0
const DIRECTIONS := ["北","东","南","西"]
var rng := RandomNumberGenerator.new()
var mode := 1
var day := 1
var phase := "day"
var dew := 350
var towers := {}
var enemies := []
var gifts := []
var choices := []
var wave := []
var cursor := 0
var pressure := 0
var elapsed := 0.0
var spawn_at := 0.0
var kills := 0
var bosses := 0
var built := 0
var lost := 0
var duration := 0.0
var spell := true
var report := {}
var next_id := 0
var effects := []
var sounds := {}
var cause := ""
var last_hit := 0.0
var last_income := 0

static func pos(cell: Vector2i) -> Vector2:
	return CENTER + Vector2(cell)*CELL

static func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(((p-CENTER)/CELL).round())

static func valid(c: Vector2i) -> bool:
	return absi(c.x)<=10 and absi(c.y)<=5

func start(difficulty: int, seed_value: int) -> void:
	mode = difficulty
	rng.seed = seed_value
	dew = [425,350,325][mode]
	gifts.resize(Catalog.GIFTS.size())
	gifts.fill(0)
	_create(Vector2i.ZERO,CORE)
	_plan()

func _plan() -> void:
	wave = Waves.plan(day,mode,rng)
	pressure = rng.randi_range(0,3)
	cursor = 0
	elapsed = 0
	spawn_at = 0
	spell = true
	phase = "day"
	last_income = 0
	for t in towers.values():
		t.cd = 0.0
		t.flash = 0.0
		t.kick = 0.0

func _create(c: Vector2i, id: int) -> void:
	var t := {"cell":c,"pos":pos(c),"type":id,"lv":1,"cd":0.0,"flash":0.0,"kick":0.0,"direction":1}
	t.merge(Catalog.stats(id,1,gifts),true)
	t.hp = t.maxhp
	towers[c] = t

func core() -> Dictionary:
	return towers[Vector2i.ZERO]

func count(id: int) -> int:
	var total := 0
	for t in towers.values():
		if t.type == id: total += 1
	return total

func active() -> bool:
	return phase == "day" or phase == "night"

func build(c: Vector2i, id: int) -> bool:
	if not active() or not valid(c) or towers.has(c) or id<0 or id>=CORE: return false
	if id==1 and count(1)>=4: return false
	var price := Catalog.cost(id)
	if dew<price: return false
	dew -= price
	built += 1
	_create(c,id)
	if phase=="day": towers[c].fresh=true
	ring(pos(c),40,Color("#fff6a6"))
	sounds.build = true
	return true

func upgrade(c: Vector2i) -> bool:
	if not active() or not towers.has(c) or c==Vector2i.ZERO: return false
	var t: Dictionary = towers[c]
	if t.lv>=3: return false
	var price := Catalog.cost(t.type,t.lv)
	if dew<price: return false
	dew -= price
	t.lv += 1
	t.merge(Catalog.stats(t.type,t.lv,gifts),true)
	t.hp = t.maxhp
	ring(t.pos,65,Color.GOLD)
	sounds.build = true
	return true

func sell_value(t: Dictionary) -> int:
	if phase!="day" or not t.get("fresh",false): return Catalog.refund(t)
	var total := 0
	for lv in t.lv: total+=Catalog.cost(t.type,lv)
	return total

func sell(c: Vector2i) -> bool:
	if not active() or not towers.has(c) or c==Vector2i.ZERO: return false
	dew += sell_value(towers[c])
	towers.erase(c)
	sounds.build = true
	return true

func repair_price(c: Vector2i) -> int:
	var t: Dictionary = towers[c]
	if t.type==CORE: return ceili(minf(90,t.maxhp-t.hp)*1.25)
	return ceili((1.0-t.hp/t.maxhp)*Catalog.refund(t)*0.8)

func repair(c: Vector2i) -> bool:
	if phase!="day" or not towers.has(c): return false
	var t: Dictionary = towers[c]
	var cost := repair_price(c)
	if cost<=0 or dew<cost: return false
	dew -= cost
	t.hp = minf(t.maxhp,t.hp+90) if t.type==CORE else t.maxhp
	sounds.build = true
	ring(t.pos,46,Color.AQUAMARINE)
	return true

func income() -> int:
	var gain := int(gifts[3])*40
	for t in towers.values():
		if t.type==1: gain+=int(t.power*1.5 if Waves.weather(day)==3 else t.power)
	return gain

func begin_night() -> void:
	if phase!="day": return
	phase = "night"
	for t in towers.values(): t.erase("fresh")
	report = {"kills":kills,"lost":lost}
	sounds.hit = true

func cast(p: Vector2) -> bool:
	if phase!="night" or not spell or enemies.is_empty(): return false
	var rad := spell_radius()
	var any := false
	for e in enemies:
		if e.pos.distance_to(p)<=rad:
			any = true
			e.hp -= (42+day*5)*(1.0+0.5*gifts[6])
			e.freeze = maxf(e.freeze,0.65)
			if e.kind==3 and e.get("charge",0)>0:
				e.charge=0.0
				e.quake_cd=7.0
				ring(e.pos,112,Color.AQUAMARINE,0.5)
	if not any: return false
	spell = false
	ring(p,rad,Color("#ffdd65"),0.55)
	for i in 12:
		var end := p + Vector2.from_angle(i*TAU/12)*rad*0.68
		beam(end+Vector2(-55,-120),end,Color("#fff897"),0.36)
	sounds.hit = true
	return true

func spell_radius() -> float:
	return 152.0*(1.0+0.12*gifts[6])

func tick() -> void:
	if phase!="night": return
	elapsed+=STEP
	duration+=STEP
	last_hit=maxf(0,last_hit-STEP)
	while cursor<wave.size() and elapsed>=spawn_at:
		Combat.spawn(self,wave[cursor])
		cursor+=1
		spawn_at+=Waves.interval(day) * (2.4 if cursor%8==0 else 0.82)
	Combat.update(self,STEP)
	if phase=="lose": return
	var left := wave.size()-cursor+enemies.size()
	if left==0 or elapsed>=TIME_LIMIT:
		_dawn(left)

func _dawn(left: int) -> void:
	var penalty := mini(30,left*3)
	core().hp -= penalty
	if core().hp<=0:
		lose("残余虫群冲破了防线")
		return
	var reward := Waves.bonus(day)
	if left>0: reward = floori(reward*0.5)
	last_income=income()
	dew += reward+last_income
	core().hp = minf(core().maxhp,core().hp+24*gifts[5])
	report = {"kills":kills-report.kills,"lost":lost-report.lost,"bonus":reward,"income":last_income,"leaks":left,"penalty":penalty}
	enemies.clear()
	effects.clear()
	phase = "draft"
	choices.clear()
	var pool := []
	for i in gifts.size():
		if i>=8 or gifts[i]<[6,3,5,3,4,3,3,3][i]: pool.append(i)
	for i in 3:
		choices.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	sounds.build = true

func choose(i: int) -> void:
	if phase!="draft" or i<0 or i>=choices.size(): return
	var gift: int = choices[i]
	gifts[gift]+=1
	for t in towers.values():
		t.merge(Catalog.stats(t.type,t.lv,gifts),true)
		if gift==10 and t.type!=CORE: t.hp=t.maxhp
	match gift:
		8: dew+=180
		9: core().hp=minf(core().maxhp,core().hp+120)
		10: dew+=80
	choices.clear()
	day+=1
	_plan()
	sounds.build = true

func lose(reason: String) -> void:
	core().hp=0.0
	cause=reason
	phase="lose"
	sounds.hit=true

func beam(a: Vector2,b: Vector2,color: Color,life:=0.14) -> void:
	if effects.size()<180: effects.append({"a":a,"b":b,"color":color,"time":life,"life":life,"radius":0.0})

func ring(p: Vector2,radius: float,color: Color,life:=0.32) -> void:
	if effects.size()<180: effects.append({"a":p,"color":color,"time":life,"life":life,"radius":radius})

func animate(dt: float) -> void:
	for i in range(effects.size()-1,-1,-1):
		effects[i].time-=dt
		if effects[i].time<=0: effects.remove_at(i)

const SAVE_KEYS := ["mode","day","phase","dew","towers","enemies","gifts","choices","wave","cursor","pressure","elapsed","spawn_at","kills","bosses","built","lost","duration","spell","report","next_id","last_hit","last_income"]
func snapshot() -> Dictionary:
	var data := {"version":1,"rng":rng.state}
	for key in SAVE_KEYS: data[key]=get(key)
	return data

func restore(data: Dictionary) -> bool:
	if data.get("version")!=1 or not data.has_all(SAVE_KEYS) or not data.has("rng"): return false
	if data.phase not in ["day","night","draft"] or data.mode not in [0,1,2]: return false
	if not data.towers is Dictionary or not data.towers.has(Vector2i.ZERO): return false
	if not data.gifts is Array or data.gifts.size()!=Catalog.GIFTS.size(): return false
	if not data.wave is Array or data.cursor<0 or data.cursor>data.wave.size(): return false
	if not data.enemies is Array or not data.choices is Array or not data.report is Dictionary: return false
	if data.pressure not in [0,1,2,3] or not data.day is int or data.day<1: return false
	if data.phase=="draft":
		if data.choices.size()!=3 or not data.report.has_all(["kills","lost","bonus","income","leaks","penalty"]): return false
		for option in data.choices:
			if not option is int or option<0 or option>=Catalog.GIFTS.size(): return false
	if data.phase=="night" and not data.report.has_all(["kills","lost"]): return false
	for id in data.wave:
		if id not in [0,1,2,3]: return false
	for e in data.enemies:
		if not e is Dictionary or not e.has_all(["id","kind","pos","maxhp","hp","dir","freeze","slow","immune","target","next","bite","flash","reach","atk","reward","spd"]): return false
		if e.kind not in [0,1,2,3] or not e.pos is Vector2: return false
		if e.kind==3 and not e.has_all(["charge","quake_cd","impact"]): return false
	for c in data.towers:
		var t = data.towers[c]
		if not c is Vector2i or not valid(c) or not t is Dictionary or not t.has_all(["lv","type","hp","cd","pos","cell","kick","rate","maxhp","power","radius","flash","direction"]): return false
		if t.type<0 or t.type>CORE or t.lv not in [1,2,3] or (c==Vector2i.ZERO)!=(t.type==CORE): return false
	for key in SAVE_KEYS: set(key,data[key])
	rng.state=data.rng
	return true
