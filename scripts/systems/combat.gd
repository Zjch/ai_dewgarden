extends RefCounted

const Waves = preload("res://scripts/systems/wave_rules.gd")
const Catalog = preload("res://scripts/data/tower_catalog.gd")

const BLAST_RADIUS := 120.0
const CHARGE_TIME := 3.2

static func spawn(run, kind: int) -> void:
	var e := Waves.profile(run.day,kind,run.mode)
	var side: int = run.pressure if kind==3 or run.rng.randf()<0.33 else run.rng.randi_range(0,3)
	var v: float = run.rng.randf_range(-1,1)
	var p: Vector2 = [Vector2(800+550*v,40),Vector2(1470,425+285*v),Vector2(800+550*v,815),Vector2(130,425+285*v)][side]
	run.next_id+=1
	e.merge({"id":run.next_id,"pos":p,"target":Vector2i.ZERO,"next":0.0,"slow":1.0,
		"freeze":0.0,"immune":0.0,"bite":0.0,"flash":0.0,"dir":1 if p.x<800 else -1})
	e.spd*=run.rng.randf_range(0.92,1.08)
	if kind==3: e.merge({"quake_cd":0.0,"charge":0.0,"impact":Vector2.ZERO})
	run.enemies.append(e)
	run.ring(p,28,Color("#eda0ec"))

static func target(run,e: Dictionary) -> Dictionary:
	if e.next>0 and run.towers.has(e.target): return run.towers[e.target]
	var best := INF
	var found: Dictionary = run.core()
	for t in run.towers.values():
		var d: float = e.pos.distance_squared_to(t.pos)
		if t.type in [2,4] and d<40000: d*=0.52
		if d<best:
			best=d
			found=t
	e.target=found.cell
	e.next=0.46
	return found

static func update(run,dt: float) -> void:
	for e in run.enemies:
		e.slow=1.0
		e.next-=dt
		e.flash=maxf(0,e.flash-dt)
		e.immune=maxf(0,e.immune-dt)
	for t in run.towers.values():
		t.flash=maxf(0,t.flash-dt)
		t.kick=maxf(0,t.kick-dt)
		t.cd=maxf(0,t.cd-dt)
		if t.type==3:
			for e in run.enemies:
				if e.pos.distance_squared_to(t.pos)<=t.radius*t.radius:
					e.slow=minf(e.slow,1.0-t.power/100.0)
		elif t.rate>0 and t.cd<=0:
			_action(run,t)
	for i in range(run.enemies.size()-1,-1,-1):
		var e: Dictionary = run.enemies[i]
		if e.hp>0:
			if e.freeze>0:
				e.freeze-=dt
			else:
				_advance(run,e,dt)
				if run.phase=="lose": return
		if e.hp<=0:
			run.kills+=1
			run.dew+=e.reward
			if e.kind==3: run.bosses+=1
			run.ring(e.pos,28 if e.kind!=3 else 92,Color("#ffdd8f"))
			run.enemies.remove_at(i)

static func _advance(run,e: Dictionary,dt: float) -> void:
	var t := target(run,e)
	var to: Vector2 = t.pos-e.pos
	var distance := to.length()
	if absf(to.x)>1: e.dir=signf(to.x)
	if e.kind==3 and _quake(run,e,t,distance,dt): return
	if distance>e.reach+0.01:
		var factor: float = maxf(e.slow,0.70) if e.kind==3 else e.slow
		e.pos+=to.normalized()*minf(distance-e.reach,dt*e.spd*factor)
		return
	e.bite-=dt
	if e.bite>0: return
	e.bite=1.0
	if t.type==4: e.hp-=t.power
	_damage(run,t,e,e.atk)

static func _quake(run,e: Dictionary,target_tower: Dictionary,distance: float,dt: float) -> bool:
	e.quake_cd-=dt
	if e.charge>0:
		e.charge-=dt
		if e.charge<=0:
			e.quake_cd=7.0
			run.ring(e.impact,BLAST_RADIUS,Color.SALMON,0.5)
			run.sounds.hit=true
			for t in run.towers.values():
				if e.impact.distance_squared_to(t.pos)<=BLAST_RADIUS*BLAST_RADIUS:
					_damage(run,t,e,e.atk*1.25)
					if run.phase=="lose": break
		return true
	if distance>232 or e.quake_cd>0: return false
	e.charge=CHARGE_TIME
	e.impact=target_tower.pos
	return true

static func _damage(run,t: Dictionary,e: Dictionary,raw: float) -> void:
	var damage: float = raw*(1.0-0.12*run.gifts[4])
	if t.type==2: damage*=1.0-t.power/100.0
	t.hp-=damage
	t.flash=0.17
	if t.type==11:
		run.last_hit=0.3
		run.sounds.hit=true
		if t.hp<=0: run.lose(Catalog.NAMES[e.kind]+"攻破了莲心")
	elif t.hp<=0:
		run.lost+=1
		run.ring(t.pos,48,Color.SALMON)
		run.towers.erase(t.cell)
		run.sounds.hit=true

static func _action(run,t: Dictionary) -> void:
	var range_sq: float = t.radius*t.radius
	if t.type==9:
		var patient := {}
		var missing := 0.0
		for other in run.towers.values():
			if other.type==11 or other.pos.distance_squared_to(t.pos)>range_sq: continue
			if other.maxhp-other.hp>missing:
				missing=other.maxhp-other.hp
				patient=other
		if patient.is_empty():
			t.cd=0.25
			return
		patient.hp=minf(patient.maxhp,patient.hp+t.power)
		run.beam(t.pos,patient.pos,Color("#99ffa5"),0.3)
		t.cd=1.0/t.rate
		return
	var chosen := {}
	var nearest := INF
	var froze := false
	for e in run.enemies:
		if e.hp<=0: continue
		var d: float = e.pos.distance_squared_to(t.pos)
		if d>range_sq: continue
		if t.type==6:
			if e.immune<=0:
				e.freeze=t.power*(0.5 if e.kind==3 else 1.0)
				e.immune=e.freeze+1.35
				froze=true
			continue
		if t.type==7: d=-e.hp
		if d<nearest:
			nearest=d
			chosen=e
	if froze:
		t.cd=1.0/t.rate
		run.ring(t.pos,t.radius,Color("#97efff"),0.55)
		return
	if chosen.is_empty():
		t.cd=0.10
		return
	t.cd=1.0/t.rate
	t.kick=0.13
	t.direction=1 if chosen.pos.x>t.pos.x else -1
	run.sounds.shot=true
	_strike(run,t,chosen,1.0)
	var color := Color("#fff383")
	if t.type==7: color=Color("#fab5ff")
	if t.type==10: color=Color("#96ffff")
	run.beam(t.pos,chosen.pos,color)
	if t.type==8:
		run.ring(chosen.pos,92,Color("#ffb254"))
		for e in run.enemies:
			if e.id!=chosen.id and e.pos.distance_squared_to(chosen.pos)<=92*92:
				_strike(run,t,e,0.6)
	if t.type==10:
		var seen := [chosen.id]
		for step in [0.8,0.64]:
			var next := {}
			nearest=135.0*135.0
			for e in run.enemies:
				if e.hp<=0 or e.id in seen: continue
				var d: float = chosen.pos.distance_squared_to(e.pos)
				if d<nearest:
					nearest=d
					next=e
			if next.is_empty(): break
			run.beam(chosen.pos,next.pos,color,0.2)
			_strike(run,t,next,step)
			seen.append(next.id)
			chosen=next

static func _strike(run,t: Dictionary,e: Dictionary,ratio: float) -> void:
	var heavy: float = 1.0+0.4*run.gifts[7] if e.kind>=2 else 1.0
	e.hp-=t.power*ratio*heavy
	e.flash=0.09
