extends SceneTree

const Run=preload("res://scripts/systems/run.gd")
const Catalog=preload("res://scripts/data/tower_catalog.gd")
var problems := 0

func check(ok: bool, name: String) -> void:
	if not ok:
		problems+=1
		printerr("FAIL ",name)
	else: print("OK ",name)

func _initialize() -> void:
	var g := Run.new()
	g.start(1,933)
	var cell := Vector2i.UP
	check(not g.build(Vector2i.ZERO,1) and not g.build(Vector2i(99,99),1) and not g.build(cell,11),"invalid position or tower")
	check(g.build(cell,5) and not g.build(cell,5) and g.dew==275,"no double build")
	check(g.upgrade(cell) and g.upgrade(cell) and not g.upgrade(cell) and g.dew==143,"upgrade price and limit")
	check(g.sell(cell) and not g.sell(cell) and g.dew==350,"full planning refund")
	g.build(cell,5)
	g.upgrade(cell)
	g.upgrade(cell)
	g.begin_night()
	check(g.sell(cell) and not g.sell(cell) and g.dew==246,"sale refund")
	g.build(cell,1)
	g.begin_night()
	check(not g.cast(Vector2.ZERO) and g.spell,"empty spell")
	g.elapsed=90
	g.tick()
	check(g.phase=="draft" and g.core().hp==390 and g.report.leaks==17 and g.report.bonus==43,"timeout penalty")
	check(g.report.income==46 and g.dew==180,"dew once")
	var before := g.dew
	g.tick()
	check(g.dew==before,"no double payment")
	g.choose(0)
	check(g.repair(Vector2i.ZERO) or g.core().hp==g.core().maxhp,"core repaired")
	var a := Run.new()
	a.start(0,431)
	a.build(Vector2i.UP,5)
	a.build(Vector2i.DOWN,5)
	a.begin_night()
	for i in 270: a.tick()
	var b := Run.new()
	check(b.restore(a.snapshot().duplicate(true)),"restore mid-night")
	for i in 800:
		a.tick()
		b.tick()
	check(a.snapshot()==b.snapshot(),"same future after load")
	var boss := Run.new()
	boss.start(1,54)
	boss.begin_night()
	Run.Combat.spawn(boss,3)
	var king: Dictionary=boss.enemies[0]
	king.pos=Run.CENTER+Vector2(170,0)
	boss.tick()
	check(king.charge>0,"boss telegraph")
	check(boss.cast(king.pos) and king.charge==0 and king.quake_cd>0 and not boss.cast(king.pos),"interrupt only once")
	var bad := boss.snapshot().duplicate(true)
	bad.towers={}
	var load_bad := Run.new()
	check(not load_bad.restore(bad),"invalid save rejected")
	var first_night := 0
	for n in 50:
		var first := Run.new()
		first.start(1,n)
		for p in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]: first.build(p,5)
		first.build(Vector2i.UP*2,2)
		first.begin_night()
		for i in 2710:
			if first.phase!="night": break
			first.tick()
		if first.phase=="draft" and first.report.leaks==0: first_night+=1
	check(first_night==50,"standard opening %d / 50"%first_night)
	quit(1 if problems else 0)
