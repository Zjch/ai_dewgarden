extends Node2D

const Run = preload("res://scripts/systems/run.gd")
const Catalog = preload("res://scripts/data/tower_catalog.gd")
const ATLAS = preload("res://assets/units.png")
const FIELD = preload("res://assets/field.png")
const TITLE = preload("res://assets/title.png")
const Layout = preload("res://scripts/ui/layout.gd")
const AWAY := Vector2(-5000,-5000)
var canvas := Rect2(0,0,1600,900)
var usable := Rect2(0,0,1600,900)
var panel := Rect2()
var menu_shift := Vector2.ZERO
var card_help := 0
var dragging := false
var finger_down := false
var pointer := AWAY
var held_card := -1
var hold_time := 0.0
const HOLD := 0.42
const INK := Color("102f38")
const PANEL := Color("103540fa")
const JADE := Color("81edc8")
const TEXT := Color("fff7de")
const MUTED := Color("b2d3cb")
const LINE := Color("47716b")
const GOLD := Color("ffda7c")
const ROSE := Color("ff9880")
const EMPTY := Vector2i(-99,-99)
var run: Run
var screen := "home"
var modal := ""
var page := 0
var page_from := ""
var speed := 1
var selected := EMPTY
var tool := -1
var targeting := false
var mouse := AWAY
var clock := 0.0
var buttons := []
var prefs := {"music":true,"effects":true,"low_fx":false}
var records := [0,0,0]
var totals := {"kills":0,"bosses":0,"built":0,"games":0}
var notice := ""
var notice_for := 0.0
var fade := 0.0
var old_best := 0
var night := 0.0
var normal: Font = preload("res://assets/garden_sc.ttf")
var bold := FontVariation.new()
var display_font := SystemFont.new()
var halo := GradientTexture2D.new()
var shade := GradientTexture2D.new()
var boxes := {}

func setup_style() -> void:
	bold.base_font=normal
	bold.variation_embolden=0.55
	display_font.fallbacks=[normal]
	display_font.font_names=PackedStringArray(["STZhongsong","KaiTi","Songti SC","Noto Serif CJK SC","SimSun","Microsoft YaHei UI","Noto Sans CJK SC"])
	display_font.font_weight=700
	halo.gradient=Gradient.new()
	halo.gradient.offsets=PackedFloat32Array([0.0,0.42,1.0])
	halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0.5),Color(1,1,1,0)])
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(0.5,0.5)
	halo.fill_to=Vector2(0.5,1.0)
	halo.width=128
	halo.height=128
	shade.gradient=Gradient.new()
	shade.gradient.offsets=PackedFloat32Array([0.0,0.3,0.7,1])
	shade.gradient.colors=PackedColorArray([Color("021a23df"),Color("041c24a0"),Color("04233314"),Color("03223300")])

func box(r: Rect2, color: Color=PANEL, border: Color=LINE, radius:=16, depth:=0, thickness:=1) -> void:
	var key := [color,border,radius,depth,thickness]
	var style: StyleBoxFlat = boxes.get(key)
	if not style:
		style=StyleBoxFlat.new()
		style.bg_color=color
		style.border_color=border
		style.set_border_width_all(thickness)
		style.set_corner_radius_all(radius)
		style.shadow_color=Color("00151e53")
		style.shadow_offset=Vector2(0,depth*0.55)
		style.shadow_size=depth
		boxes[key]=style
	draw_style_box(style,r)

func label(p: Vector2, s: String, size:=22, color:=TEXT, center:=false, heavy:=false, font: Font=null) -> void:
	var f: Font = font if font else (bold if heavy else normal)
	if center: p.x-=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2
	p.y+=(f.get_ascent(size)-f.get_descent(size))*0.5
	draw_string(f,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func glow(p: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(halo,Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2),false,color)

func sprite(id: int, p: Vector2, size: float, tint:=Color.WHITE, flip:=false) -> void:
	var row := floori(id/4.0)
	var src := Rect2((id%4)*313.5,[0,307,617,936][row],313.5,[307,310,313,318][row])
	if row==3:
		var edges := [0,310,612,925,1254]
		src.position.x=edges[id%4]
		src.size.x=edges[id%4+1]-edges[id%4]
	var dst := Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size)
	if flip: dst.size.x*=-1
	draw_texture_rect_region(ATLAS,dst,src,tint)

func drop(p: Vector2, radius:=8.0) -> void:
	draw_circle(p+Vector2(0,1),radius,Color("53ddec"),true,-1,true)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-radius*0.93,-radius*0.2),p-Vector2(0,radius*1.6),p+Vector2(radius*0.93,-radius*0.2)]),Color("53ddec"))
	draw_circle(p+Vector2(-radius*0.33,-radius*0.14),radius*0.31,Color.WHITE,true,-1,true)

func sparkle(p: Vector2, size: float, color: Color) -> void:
	if size<0.7 or (prefs.low_fx and size<7): return
	var points := PackedVector2Array()
	for i in 8:
		points.append(p+Vector2.from_angle(PI*i/4)*size*(1.0 if i%2==0 else 0.32))
	draw_colored_polygon(points,color)

func bar(r: Rect2, ratio: float, color: Color) -> void:
	box(r,Color("09202bdc"),Color.TRANSPARENT,6,0,0)
	if ratio>0:
		box(Rect2(r.position,Vector2(r.size.x*clampf(ratio,0,1),r.size.y)),color,Color.TRANSPARENT,6,0,0)

func hit(r: Rect2, action: String, arg: int=0) -> bool:
	r.position+=menu_shift
	buttons.append([r,action,arg])
	return r.has_point(mouse)

func button(r: Rect2,s: String,action: String,arg:=0,style:="base",size:=22) -> void:
	var over := hit(r,action,arg)
	var bg := Color("174650")
	var outline := Color("608985")
	var fg := TEXT
	match style:
		"gold":
			bg=GOLD
			outline=Color("fff0b3")
			fg=INK
		"active":
			bg=JADE
			outline=Color("c4ffde")
			fg=INK
		"warn":
			bg=Color("573c3d")
			outline=Color("a66858")
			fg=Color("ffc1ac")
		"off":
			bg=Color("25444a")
			outline=LINE
			fg=Color("9fb7b6")
		"glass":
			bg=Color("092d39ce")
	if over and style!="off":
		bg=bg.lightened(0.13)
		outline=TEXT
	box(r,bg,outline,mini(16,int(r.size.y*0.24)),4,2 if over else 1)
	var p := r.get_center()
	if s=="<back>":
		draw_line(p-Vector2(16,0),p+Vector2(18,0),fg,5,true)
		draw_polyline(PackedVector2Array([p+Vector2(-2,-15),p-Vector2(17,0),p+Vector2(-2,15)]),fg,5,true)
	elif s=="<pause>":
		for dx in [-9,9]: box(Rect2(p+Vector2(dx-4,-15),Vector2(8,30)),fg,fg,2)
	else: label(p,s,size,fg,true,true)

func popup(r: Rect2) -> void:
	panel=r
	box(r,PANEL,LINE,32,14,2)

func close_button(r: Rect2,action: String="close") -> void:
	var p := Vector2(r.end.x-56,r.position.y+55)
	var over := hit(Rect2(p-Vector2(49,49),Vector2(98,98)),action)
	draw_circle(p,34,Color("3b7376") if over else Color("23535a"),true,-1,true)
	draw_arc(p,34,0,TAU,48,JADE if over else LINE,2,true)
	for i in [-1,1]:
		var d := Vector2(11,11*i)
		draw_line(p-d,p+d,TEXT,4.0,true)

func covered(texture: Texture2D) -> Rect2:
	var s := texture.get_size()
	s*=maxf(canvas.size.x/s.x,canvas.size.y/s.y)
	return Rect2(canvas.get_center()-s/2,s)

func motes(area: Rect2, amount: int, t: float) -> void:
	if prefs.low_fx: return
	for i in amount:
		var p := area.position+Vector2(fposmod(i*67.3+sin(t*0.65+i)*24,area.size.x),fposmod(i*133.2-t*(9+i%9),area.size.y))
		var strength := 0.52+0.43*sin(t*1.8+i*57)
		glow(p,14,Color(1,0.81,0.23,0.32*strength))
		draw_circle(p,1.8+i%2,Color(1,0.94,0.5,strength),true,-1,true)
