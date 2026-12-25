extends RefCounted

const WEATHER := [
	["晴夜","没有额外影响。"],
	["疾风","疾翼蜂数量增加，优先布置减速和速射。"],
	["薄雾","虫群更密集，出场间隔缩短 20%。"],
	["露雨","守到清晨，露盏产量额外增加 50%。"],
	["赤潮","赤甲虫数量增加，注意集中火力。"],
	["虫王","红圈蓄力后震击建筑。用星落击中虫王可打断。"]
]

static func weather(n: int) -> int:
	if n%5==0: return 5
	if n<6: return 0
	# 每组四夜轮换一次顺序，随后迎战虫王。
	return 1+(n%5-1+floori(n/5.0)-1)%4

# 一夜固定的虫群编成。预报与实际刷新使用同一份计划。
static func plan(n: int, mode: int, rng: RandomNumberGenerator) -> Array:
	var total := mini(148, 14 + 3*n + floori(n/4.0))
	if mode == 0: total = ceili(total * 0.84)
	if mode == 2: total = ceili(total * 1.14)
	var fast := floori(total * 0.25) if n >= 3 else 0
	var heavy := floori(total * 0.16) if n >= 4 else 0
	if weather(n)==1: fast+=floori(total*0.23)
	if weather(n)==4: heavy+=floori(total*0.12)
	var wave := []
	for i in total:
		wave.append(1 if i < fast else (2 if i < fast+heavy else 0))
	for i in range(total-1,0,-1):
		var j := rng.randi_range(0,i)
		var prev: int = wave[i]
		wave[i] = wave[j]
		wave[j] = prev
	if n % 5 == 0: wave.insert(floori(total*0.38),3)
	return wave

static func profile(n: int, kind: int, mode: int) -> Dictionary:
	var growth := maxf(n-3,0)
	var health := (14.0 + n*3.1 + growth*growth*0.78) * float([0.79,1.0,1.24][mode])
	var power := (2.5 + n*0.47 + growth*0.24) * float([0.75,1,1.2][mode])
	var hp := roundf(health * float([1,0.63,2.4,8.0+n*0.38][kind]))
	return {"kind":kind,"hp":hp,"maxhp":hp,"spd":minf(43+1.6*n,82)*[1.0,1.62,0.72,0.66][kind],
		"atk":power*[1.0,0.8,1.75,3.8][kind],"reward":[3,3,6,55][kind],"reach":[31,29,37,48][kind]}

static func bonus(n: int) -> int:
	return mini(180,82+5*n)

static func interval(n: int) -> float:
	return maxf(0.26,0.89 - 0.031*n)*(0.8 if weather(n)==2 else 1.0)
