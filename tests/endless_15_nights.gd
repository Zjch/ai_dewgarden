extends SceneTree
# 使用和正常对局相同的操作接口。默认仅在白天行动。第三个参数传 cast 时，允许主动打断虫王。
const Run = preload("res://scripts/systems/run.gd")
const Catalog = preload("res://scripts/data/tower_catalog.gd")

const layout := [
	[0,-1,5],[1,0,5],[0,1,5],[-1,0,5],[0,-2,2],
	[-1,-1,1],[1,1,9],[1,-1,1],[-1,1,8],
	[2,0,2],[0,2,2],[-2,0,2],[2,1,10],[-2,-1,7],
	[-1,-2,6],[1,2,3],[-1,2,7],[1,-2,8],[2,-1,10],[-2,1,9],
	[2,2,7],[-2,-2,7],[-2,2,8],[2,-2,8],
	[-3,0,2],[3,0,2],[0,3,2],[0,-3,2]
]

func prepare(game: Run, adapt: bool) -> void:
	var plan := layout.duplicate()
	if adapt:
		# 风暴开局先买火力和治疗，第 5 夜后再种第二株露盏。
		plan[5]=[-1,-1,8]
		plan[7]=[1,-1,7]
		plan[8]=[-1,1,1]
		plan[13]=[-2,-1,1]
	for row in plan:
		var cell := Vector2i(row[0],row[1])
		if not game.towers.has(cell):
			if not game.build(cell,row[2]): break
	for tower in game.towers.values():
		if tower.hp<tower.maxhp*0.68: game.repair(tower.cell)
	if game.day<5: return
	for lv in [1,2]:
		for id in [5,8,7,10,9,6,3,2,1]:
			for tower in game.towers.values():
				if tower.type==id and tower.lv==lv and not game.upgrade(tower.cell): return

func _initialize() -> void:
	var days := 15
	var mode := 1
	var args := OS.get_cmdline_user_args()
	if args.size()>0: days=int(args[0])
	if args.size()>1: mode=int(args[1])
	var failed := false
	var use_spell := args.size()>2 and args[2]=="cast"
	for rng_seed in [105,2026,8831]:
		var game := Run.new()
		game.start(mode,rng_seed)
		for n in range(1,days+1):
			prepare(game,args.has("adapt"))
			game.begin_night()
			for i in 2750:
				if game.phase!="night": break
				if use_spell and game.spell and n%5==0:
					for enemy in game.enemies:
						if enemy.kind==3 and enemy.charge>0 and enemy.charge<2.5:
							game.cast(enemy.pos)
				game.tick()
				game.animate(Run.STEP)
				game.sounds.clear()
			if game.phase!="draft":
				print("FAIL seed=",rng_seed," day=",n," ",game.cause)
				failed=true
				break
			if game.report.leaks>0 or game.day!=n: failed=true
			if rng_seed==105:
				print("night %2d   hp %4d   built %2d   lost %2d   kills %3d   dew %4d   time %.1f   leaks %d"%[n,game.core().hp,game.towers.size()-1,game.report.lost,game.report.kills,game.dew,game.elapsed,game.report.leaks])
			for opt in [3,0,2,1,7,8,4,5,10,9,6]:
				if game.choices.has(opt):
					game.choose(game.choices.find(opt))
					break
		print("seed=",rng_seed," mode=",mode," day=",game.day," phase=",game.phase," kills=",game.kills," bosses=",game.bosses," losses=",game.lost," hp=",game.core().hp)
	quit(1 if failed else 0)
