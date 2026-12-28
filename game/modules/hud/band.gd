class_name OmgBand
extends StyleBox
## Fläche ohne Kasten: ein dunkles Band, das zu den Seiten hin verschwindet, oben und unten ein goldener Faden.
## Ersetzt überall die gerahmten Tafeln und lässt die Welt dahinter durchscheinen.

var fill := Color(0.022, 0.028, 0.075, 0.72)
var line := Color(0.93, 0.76, 0.42, 0.85)
var left := 70.0                        ## Auslauf in Pixeln; 0 heißt gerade Kante
var right := 70.0
var threads := 3                        ## 1 oben, 2 unten
var gem := false                        ## kleine Raute in der Mitte der Fäden


static func make(fill_: Color, line_: Color, left_: float, right_: float, pad: Vector2, threads_ := 3, gem_ := false) -> OmgBand:
	var b := OmgBand.new()
	b.fill = fill_
	b.line = line_
	b.left = left_
	b.right = right_
	b.threads = threads_
	b.gem = gem_
	b.content_margin_left = pad.x
	b.content_margin_right = pad.x
	b.content_margin_top = pad.y
	b.content_margin_bottom = pad.y
	return b


func _draw(to: RID, r: Rect2) -> void:
	if r.size.x < 2.0 or r.size.y < 1.0:
		return
	if fill.a > 0.0:
		strip(to, r, fill, left, right)
	if line.a > 0.0:
		for k in 2:
			if threads & (1 << k):
				var y := r.position.y if k == 0 else r.end.y - 1.5
				strip(to, Rect2(r.position.x, y, r.size.x, 1.5), line, maxf(left, 1.0) * 1.35, maxf(right, 1.0) * 1.35)
				if r.size.x>155. and r.size.y>=36.:
					for side in 2:
						var length:=minf(left if side==0 else right,r.size.x*.31)
						if length<18.: continue
						var dir:=Vector2(1.-2.*side,0.)
						var rise:=Vector2(0.,1.-2.*k)
						var at:=Vector2(r.position.x if side==0 else r.end.x,y+.75)+dir*length*.64
						var light:=line.lightened(.47)
						var dark:=line.darkened(.47)
						var square:=PackedVector2Array([at-dir*6.,at-rise*3.4,at+dir*6.,at+rise*3.4])
						RenderingServer.canvas_item_add_polygon(to,square,PackedColorArray([line,light,line,dark]))
						RenderingServer.canvas_item_add_polygon(to,PackedVector2Array([at+dir*4.,at+dir*13.+rise*3.,at+dir*length*.78+rise*3.,at+dir*12.+rise*4.4]),PackedColorArray([light,line,Color(line,0.),dark]))
				if gem:
					var c := Vector2(r.get_center().x, y + 0.75)
					RenderingServer.canvas_item_add_polygon(to, PackedVector2Array([c + Vector2(-7, 0), c + Vector2(0, -5), c + Vector2(7, 0), c + Vector2(0, 5)]), PackedColorArray([line, Color(1, 1, 1, line.a), line, line.darkened(0.4)]))


## Rechteck, dessen Farbe zu beiden Seiten weich ausläuft.
static func strip(to: RID, r: Rect2, c: Color, l: float, w: float) -> void:
	var most := r.size.x * 0.5
	l = minf(l, most)
	w = minf(w, most)
	var xs := [0.0, l * 0.3, l * 0.62, l, r.size.x - w, r.size.x - w * 0.62, r.size.x - w * 0.3, r.size.x]
	var ks := [0.0 if l > 0.0 else 1.0, 0.2, 0.68, 1.0, 1.0, 0.68, 0.2, 0.0 if w > 0.0 else 1.0]
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var ids := PackedInt32Array()
	for i in 8:
		var col := Color(c, c.a * ks[i])
		pts.append(r.position + Vector2(xs[i], 0))
		pts.append(r.position + Vector2(xs[i], r.size.y))
		cols.append(col)
		cols.append(col)
		if i > 0 and xs[i] - xs[i - 1] > 0.01:
			var k := i * 2
			ids.append_array([k - 2, k, k - 1, k, k + 1, k - 1])
	if ids.size() > 0:
		RenderingServer.canvas_item_add_triangle_array(to, ids, pts, cols)
