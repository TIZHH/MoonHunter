extends RefCounted

const FACETS={
	"#":"0a1633","v":"403887","b":"426ecb","i":"66f7df",
	"l":"b0ffff","w":"fffbdc","g":"ffd074","o":"ec8036","r":"9a3047"
}
const SHARD=[
	".........#","........#l","........#w",".......#iw","..#....#lw",
	"..#l#.#ilw","...#ii#lww","....#ilwww","..##blwwwg","##illwwwgg",
	".##biiwwgo","...##biwgo","....#biwgg","...#bv#blw","...##..#il",
	".......#bi","........#i","........#b",".........#"
]
const EMBER=[
	"......#",".....#g","..#..#w","..#go#w",".#owwgg","#ogwwwo",
	"#gwggwr","#owwggg",".#ogwwg","..#rogo","...####"
]
var shard
var ember

func _stamp(rows):
	var w=rows[0].length()
	var img=Image.create(w*2-1,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in w:
			var key=rows[y][x]
			if key==".": continue
			img.set_pixel(x,y,Color(FACETS[key]))
			img.set_pixel(img.get_width()-1-x,y,Color(FACETS[key]))
	return ImageTexture.create_from_image(img)

func _aimed(g):
	return g.next_card()==g.THROW or g.current()==g.STAG

func _landing(g):
	if not _aimed(g): return g.hero
	var target=g.auto_target(g.hero,g.current()) if not g.manual else null
	var point=g.cursor if g.manual else (target.p if target!=null else g.hero+g.aim*140)
	return g.cast_point(g.current(),g.next_card(),point)

func _incoming(g,f):
	for attack in g.delayed:
		if attack[0]-g.elapsed>f.left: continue
		var at=attack[4] if attack[1]==g.STAG else attack[2]
		if f.can_echo(at): return true
	return false

func _ready(g,f):
	var z=g.pending_pincer()
	if z!=null and f.can_shade(z.anchor,g.hero): return true
	if _incoming(g,f): return true
	if g.card_cd>0: return false
	if g.free_build.links[g.hand]==g.ECHO:
		return f.left>=g.free_build.rules.echo_delay and f.can_echo(_landing(g))
	if g.free_build.links[g.hand]==g.FIRE and f.charges>0: return false
	return g.hero.distance_to(f.p)<=f.rules.radius

func _fragment(g,f):
	if shard==null: shard=_stamp(SHARD)
	var r=f.rules.radius
	var p=f.p
	var ready=_ready(g,f)
	var color=g.MINT if ready else Color("88ccff")
	var bob=0 if g.subtle else roundf(sin(g.elapsed*5)*3)
	var at=p+Vector2(0,bob)
	# Only the dashed blue circumference is an interaction radius. Never
	# compete with the oracle's solid red rim, even on overlapping casts.
	g.draw_circle(p,22,Color("0f1c49ab"))
	for i in 12:
		var angle=TAU*i/12
		g.draw_arc(p,r,angle+0.09,angle+0.43,7,Color(g.INK,0.8),4)
		g.draw_arc(p,r,angle+0.09,angle+0.43,7,color,2)
	var ratio=clampf(f.left/f.rules.duration,0,1)
	if ratio>0.002:
		g.draw_arc(p,28,-PI/2,-PI/2+TAU*ratio,40,g.INK,5)
		g.draw_arc(p,28,-PI/2,-PI/2+TAU*ratio,40,g.WHITE if ratio>0.25 else g.GOLD,3)
	g.sprite(shard,at,2)
	if g.subtle: return
	for i in 4:
		var d=Vector2.from_angle(i*PI/2+g.elapsed*0.65)
		var point=p+d*(35+5*sin(g.elapsed*3+i))
		g.diamond(point.round(),3,color)

func _echo(g,f):
	var r=f.rules.echo
	var k=clampf(f.time/r.delay,0,1)
	var hue=g.HUES[g.CROW]
	var spread=20+(r.reach-20)*k*k
	g.draw_arc(f.p,r.reach,0,TAU,72,Color(hue,0.4),2)
	var steps=4 if g.subtle else 8
	for i in steps:
		var a=i*TAU/steps+(1-k)*0.9
		var d=Vector2.from_angle(a)
		var at=f.p+d*spread
		g.draw_arc(f.p,spread,a-0.27,a+0.27,10,hue,3)
		g.draw_line(at,at+d*12,g.WHITE,3)
		g.diamond(at,5,hue)
		g.diamond(at,2,g.WHITE)
	for i in 3:
		var d=Vector2.from_angle(i*PI/3)
		g.draw_line(f.p-d*17,f.p+d*17,g.INK,6)
		g.draw_line(f.p-d*17,f.p+d*17,hue,3)
	g.diamond(f.p,6,g.WHITE)

func _shade(g,f):
	if f.a.is_equal_approx(f.b): return
	var k=clampf(f.time/f.rules.shade.duration,0,1)
	var hue=g.HUES[f.owner] if f.owner>=0 else g.MINT
	var offset=f.a.direction_to(f.b).orthogonal()*f.rules.shade.width
	var middle=(f.a+f.b)*0.5
	g.draw_line(f.a,f.b,Color(hue,k*0.22),2*f.rules.shade.width)
	g.draw_line(f.a,f.b,Color(g.WHITE,k),3)
	for side in [-1,1]:
		var end=f.a if side<0 else f.b
		var tip=middle.lerp(end,1-k*k*k)
		for wing in [-1,1]:
			var start=middle+offset*wing*k
			g.draw_line(start,tip,Color(hue,k),3)
		g.diamond(tip,8,hue)
		g.diamond(tip,4,g.WHITE)

func draw(g):
	var f=g.relic
	if f.left>0: _fragment(g,f)
	if f.time<=0: return
	if f.kind==g.ECHO: _echo(g,f)
	elif f.kind==g.SHADE: _shade(g,f)

func _guardian(g,f):
	if ember==null: ember=_stamp(EMBER)
	var point=f.orb
	var r=f.rules.fire
	var angle=(r.duration-f.orb_time)*r.speed
	var away=Vector2.from_angle(angle)
	var cross=away.orthogonal()
	var clipped=point.distance_to(g.hero)<32
	if not g.subtle and not clipped:
		for i in range(1,5):
			var tail=g.bound(g.hero+away.rotated(-0.14*i)*r.orbit)
			g.diamond(tail.round(),8-i,Color(g.FLAME,0.8-i*0.14))
	var k=clampf(f.orb_time/r.duration,0,1)
	if k>0.002:
		g.draw_arc(point,r.radius,-PI/2,-PI/2+TAU*k,36,Color(g.GOLD,0.75),2)
	g.sprite(ember,point,2,Color(Color.WHITE,0.48 if clipped else 1.0))
	# Keep the charge pips on the far side of the orbit, away from the scarf.
	for i in int(r.charges):
		var at=(point+away*18+cross*(i-(r.charges-1)*0.5)*10).round()
		g.diamond(at,5,g.INK)
		g.diamond(at,3,g.GOLD if i<f.charges else g.BLUE)

func _guide(g,f):
	if g.star.phase in ["track","lock"] or g.burrow.phase in ["track","lock"]: return
	var z=g.pending_pincer()
	if z!=null:
		var distance=z.anchor.distance_to(f.p)
		if distance<=f.rules.radius or distance>g.shade_rules.radius+f.rules.radius: return
		var d=z.anchor.direction_to(f.p)
		var tip=z.anchor+d*g.shade_rules.radius
		if tip.distance_to(g.hero)<24 or not g.FIELD.has_point(tip): return
		for side in [-1,1]:
			var tail=tip-d.rotated(side*0.65)*16
			g.draw_line(tip,tail,g.INK,6)
			g.draw_line(tip,tail,g.MINT,3)
		return
	if g.free_build.links[g.hand]!=g.ECHO or not _aimed(g) or g.card_cd>0: return
	var landing=_landing(g)
	if landing.distance_to(g.hero)<32: return
	var hue=g.MINT if f.can_echo(landing) and f.left>=g.free_build.rules.echo_delay else g.PALE
	for i in 4:
		var a=PI*i/2
		g.draw_arc(landing,14,a+0.35,a+1.22,6,g.INK,5)
		g.draw_arc(landing,14,a+0.35,a+1.22,6,hue,3)

func overlay(g):
	var f=g.relic
	if f.left>0: _guide(g,f)
	# The previous fragment may still be orbiting after another impact.
	if f.charges>0 and f.orb_time>0: _guardian(g,f)

func _instruction(g,f):
	if _incoming(g,f): return "回响已对准 · 等碎星聚怪冰封"
	var z=g.pending_pincer()
	if z!=null:
		if z.anchor.distance_to(f.p)>g.shade_rules.radius+f.rules.radius:
			return "留身离星太远 · 换面再拾星"
		if f.can_shade(z.anchor,g.hero): return "已连到碎星 · 走出留身圈延长夹击"
		return "朝碎星走出留身圈 · 让夹击线穿星"
	if g.elements_tool.fire_time>0 and f.charges==0: return "带余火走过碎星 · 留下脚印召唤护卫"
	var other=1-g.hand
	var link=g.free_build.links[g.hand]
	if link<0: return "用回响、余火或留身拾星"
	if link==g.FIRE and f.charges>0: return "护卫仍在 · 等它退场再用余火，或换面"
	var cost=g.free_build.rules.echo_delay if link==g.ECHO else 0.0
	if g.card_cd>0 or f.left<=cost:
		var alt=g.free_build.links[other]
		var spare=g.free_build.rules.echo_delay if alt==g.ECHO else 0.0
		if alt>=0 and (alt!=g.FIRE or f.charges==0) and g.mask_cd<=0 and g.other_card_cd<=0 and f.left>spare:
			return "按 Q 换面 · 用"+g.CARDS[alt]+"拾星"
		if g.card_cd+cost>=f.left: return "来不及触发 · 等下一颗碎星"
		return "靠近碎星 · %.1f 秒后可用%s"%[ceilf(g.card_cd*10)/10,g.CARDS[link]]
	match link:
		g.ECHO:
			if f.can_echo(_landing(g)): return "按 E · 回响落星，聚怪冰封"
			if _aimed(g): return "按住左键瞄准碎星 · 按 E 回响冰封"
			return "进入碎星蓝圈按 E · 回响聚怪冰封"
		g.FIRE: return "按 E 后走过碎星 · 余火召唤护卫"
		g.SHADE:
			if g.hero.distance_to(f.p)>f.rules.radius+g.shade_rules.radius:
				return "靠近碎星再按 E · 留身夹击线穿星"
			return "按 E 留身 · 穿星走出留身圈，延长夹击"
	return "用回响、余火或留身拾星"

func show_hint(g):
	if g.star.phase in ["track","lock"] or g.burrow.phase in ["track","lock"]: return false
	# Let the original counter result register before showing the pickup tip.
	if g.star.phase=="impact" and not g.star.hint.is_empty(): return false
	if g.burrow.phase in ["stun","rest"] and g.burrow.left>g.burrow.duration-0.65: return false
	var f=g.relic
	return f.left>0 or f.time>0 or f.orb_time>0

func hud(g):
	var f=g.relic
	var low=f.p.y<160 and g.hero.y<520
	if f.left>0:
		var time="碎星 %.1f   ·   "%(ceilf(f.left*10)/10)
		g.draw_encounter_label(time+_instruction(g,f),g.MINT if _ready(g,f) else g.PALE,low)
	elif f.time>0 and f.kind in [g.ECHO,g.SHADE] and not f.hint.is_empty():
		g.draw_encounter_label(f.hint,g.MINT,low)
	elif f.charges>0 and f.orb_time>0:
		g.draw_encounter_label("火星护卫 · 还能拦弹 %d 次，反击点燃"%f.charges,g.GOLD)
