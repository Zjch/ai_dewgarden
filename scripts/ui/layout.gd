extends RefCounted

# 游戏使用固定战场坐标，画面可以向四周延展。返回的矩形均以战场坐标表示。
static func measure(view: Rect2, safe: Rect2) -> Dictionary:
	safe=safe.intersection(view)
	if not safe.has_area(): safe=view
	var factor := minf(safe.size.x/1600.0,safe.size.y/900.0)
	var offset := safe.get_center()-Vector2(800,450)*factor
	var xform := Transform2D(0.0,Vector2.ONE*factor,0.0,offset)
	var local := xform.affine_inverse()
	var usable: Rect2=local*safe
	# 避免平板上两条操作栏离战场太远。
	var limits := Rect2(-320,-115,2240,1130)
	return {"transform":xform,"screen":local*view,"usable":usable.intersection(limits)}

static func safe_area(viewport: Viewport) -> Rect2:
	var view := viewport.get_visible_rect()
	if not OS.has_feature("mobile"): return view
	var physical := Rect2(DisplayServer.get_display_safe_area())
	if not physical.has_area(): return view
	physical.position-=Vector2(DisplayServer.window_get_position())
	return viewport.get_final_transform().affine_inverse()*physical
