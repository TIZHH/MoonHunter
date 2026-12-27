extends RefCounted

# Brass feed pipes flank a hot, exposed core. The separate valve wheel stays
# on the floor so moving the beast never moves the blast marker.
const COLORS={
	"#":"090d20", "b":"232039", "s":"474763", "h":"848ba2", "i":"ced3d5",
	"v":"721f33", "r":"e43a29", "o":"ff862d", "a":"a95628",
	"y":"ffc656", "w":"fff2ca", "t":"1d706f", "c":"62edc4"
}
const BEAST=[
	".#yy#.....",".#oa#..#y#",".#ba#.#ywy",".#yo##oyyy",
	".#oa#syors","##bs#hsy##","#hsby##rrr","#ys#h#wy##",
	"#ao#b#yy##","#hsb#syoyy","##bs#b#vrr","#ib#ay#roy",
	"#hs#oy#oyw","#sb#ay#roy","##by#b#vrr",".#haoyy###",
	".#babsshhh","##hsbb####","#ihsaa#...","#######..."
]
const WHEEL=[
	"...#####","..#ahyyy",".#ayoooo","#ayv####",
	"#hov#yo#","#yr##oy#","#yr#b#b#","#yr###bh",
	"#or#b#b#","#ar##oy#","#aov#yo#","#aov####",
	".#aorrrr","..#aaaaa","...#####"
]
var stamps={}

func _stamp(key):
	if not stamps.has(key):
		var rows=BEAST if key=="beast" else WHEEL
		var width=rows[0].length()*2-(0 if key=="beast" else 1)
		var img=Image.create(width,rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			var row=rows[y]+rows[y].reverse().substr(0 if key=="beast" else 1)
			for x in width:
				var k=row[x]
				if k==".": continue
				if key=="off": k={"a":"s","o":"t","r":"t","y":"c","v":"b"}.get(k,k)
				img.set_pixel(x,y,Color(COLORS[k]))
		stamps[key]=ImageTexture.create_from_image(img)
	return stamps[key]

func monster(g,e,p,tint):
	var active=e.ice<=0
	var t=g.elapsed if active and not g.subtle else 0.0
	var step=roundf(2*sin(t*22))
	for side in [-1,1]:
		var foot=p+Vector2(side*18,22+side*step)
		g.draw_rect(Rect2(foot-Vector2(8,0),Vector2(16,9)),g.INK)
		g.draw_rect(Rect2(foot-Vector2(6,-2),Vector2(12,5)),Color("838598")*tint)
		if active and not g.subtle:
			for i in 2:
				var rise=fposmod(g.elapsed*2.8+i*0.5,1)
				var at=p+Vector2(side*(21+roundf(rise*5)),-28-roundf(rise*16))
				g.draw_rect(Rect2(at.round(),Vector2(3,4)),Color(g.GOLD,1-rise))
	g.sprite(_stamp("beast"),p,3,tint)
	if active:
		g.diamond(p+Vector2(0,7),6+sin(t*15)*2,g.WHITE)

func _wheel(g,p,closed):
	g.draw_circle(p,24,g.INK)
	g.sprite(_stamp("off" if closed else "on"),p,3)
	var color=g.MINT if closed else g.FLAME
	for i in 4:
		var at=p+Vector2.from_angle(i*PI/2)*24
		g.diamond(at,5,g.INK)
		g.diamond(at,3,color)
	g.draw_circle(p,10,g.INK)
	if closed:
		g.draw_line(p+Vector2(-6,0),p+Vector2(-1,5),color,3)
		g.draw_line(p+Vector2(-1,5),p+Vector2(7,-5),color,3)
	else:
		g.diamond(p,7,color)
		g.diamond(p,4,g.GOLD)

func _feed(g,source,end):
	var distance=source.distance_to(end)
	if distance<=23: return
	var d=source.direction_to(end)
	g.draw_line(source,end,g.INK,12)
	g.draw_line(source,end,Color("853c29"),8)
	g.draw_dashed_line(source,end,g.FLAME,5,6)
	if not g.subtle:
		for i in 3:
			var t=fposmod(g.elapsed*1.7+i/3.0,1)
			var spark=source.lerp(end,t)
			g.draw_line(spark,spark+d*6,g.WHITE,3)

func _shut(g,v):
	var r=v.lane
	# Keep the edge of the adjacent active grate visible.
	g.draw_rect(r,Color("0a414762"))
	g.draw_rect(r.grow(-4),g.INK,false,5)
	g.draw_rect(r.grow(-4),g.MINT,false,2)
	for side in [-1,1]:
		var x=r.get_center().x+side*(r.size.x/2-12)
		for i in 7:
			var y=r.position.y+r.size.y*(i+0.5)/7
			g.draw_rect(Rect2(x-2,y-9,4,18),Color(g.MINT,0.52))
	_wheel(g,v.target,true)
	var y=r.position.y+75 if v.target.y>r.get_center().y else r.end.y-75
	var tag=Vector2(r.get_center().x,y)
	if tag.distance_to(g.hero)<56:
		tag.y=r.get_center().y
	if tag.distance_to(g.hero)<48 or tag.distance_to(v.target)<42: return
	g.draw_rect(Rect2(tag-Vector2(47,14),Vector2(94,28)),Color("051d29ee"))
	g.mid("已断火",tag.x,tag.y+6,17,g.MINT,true)

func floor_art(g):
	var v=g.valve
	if not v.active or not v.lane.has_area(): return
	if v.safe:
		_shut(g,v)
	elif v.foe!=null or v.failed:
		if v.foe!=null:
			g.draw_circle(v.target,v.radius,Color(g.RED,0.12))
			_feed(g,v.foe.p,v.target)
		_wheel(g,v.target,false)
		if v.failed:
			g.draw_arc(v.target,29,0,TAU,24,g.RED,3)
			g.diamond(v.target,7,g.RED)

func _clear_label(g,v,at):
	if at.x<106 or at.x>1174 or at.y<143 or at.y>598: return false
	var box=Rect2(at-Vector2(69,13),Vector2(138,26))
	if box.grow(40).has_point(g.hero) or box.grow(31).has_point(v.target): return false
	for enemy in g.enemies:
		if enemy.hp<=0: continue
		if box.grow(enemy.r+16).has_point(enemy.p): return false
	return true

func clock(g,top_free):
	var v=g.valve
	if v.foe==null or not g.stage.warning: return
	var left=clampf(1-g.stage.progress,0,1)
	var seconds=ceilf(left*g.stage.rules[g.stage.id].warning*10)/10
	var color=g.GOLD if left>0.32 else Color("ff937c")
	# Place the name on the side opposite the charge, never on the player.
	var side=1 if v.start.y<v.target.y else -1
	var at=v.target+Vector2.DOWN*side*(v.radius+18)
	if at.y<137 or at.y>601 or at.distance_to(g.hero)<76:
		var dx=-1 if v.target.x>g.hero.x else 1
		if v.target.x<245: dx=1
		elif v.target.x>1035: dx=-1
		at=v.target+Vector2(dx*(v.radius+52),0)
		at.y=clampf(at.y,140,599)
	# Reuse the countdown for the action prompt, matching the real fuse lock.
	var locked=g.card_cd<=0 and g.next_card()==g.FUSE and is_same(g.fuse_target(),v.foe)
	if locked or not _clear_label(g,v,at):
		var pos=v.foe.p
		var across=1 if pos.x<=640 else -1
		for delta in [Vector2(0,-60*side),Vector2(116*across,0),Vector2(-116*across,0),Vector2(0,60*side)]:
			if _clear_label(g,v,pos+delta):
				at=pos+delta
				break
	# Keep the timer out of the gust telegraph even on low effects.
	var gust=g.enemies.any(func(e):return e.hp>0 and e.windup>0 and e.get("breed","")=="smith")
	if gust or not _clear_label(g,v,at):
		if top_free:
			g.mid("E 断火" if locked else "连炉芯兽",899,25,17,color,true)
			g.mid("%.1f 秒"%seconds,899,49,16,g.WHITE,true)
		return
	g.draw_rect(Rect2(at-Vector2(69,13),Vector2(138,26)),Color("080f21f2"))
	if locked:
		g.draw_rect(Rect2(at-Vector2(68,12),Vector2(136,24)),g.GOLD,false,1)
	g.mid(("E 断火  " if locked else "连炉芯兽  ")+"%.1f 秒"%seconds,at.x,at.y+6,16,color,true)

func overlay(g):
	var v=g.valve
	if not v.active or not g.stage.warning or v.foe==null or v.safe: return
	var left=clampf(1-g.stage.progress,0,1)
	var color=g.GOLD if left>0.32 else Color("ff937c")
	var p=v.target
	var r=v.radius
	# The failed blast stays centred on the valve, not the walking enemy.
	# The beast starts astride the rim. Leave its silhouette unobstructed.
	var d=Vector2.UP
	for i in 48:
		var following=Vector2.from_angle(-PI/2+TAU*(i+1)/48)
		var a=p+d*r
		var b=p+following*r
		if v.foe.p.distance_squared_to((a+b)*0.5)>36*36:
			g.draw_line(a,b,g.INK,7)
			g.draw_line(a,b,g.RED,3)
			if i<48*left: g.draw_line(a-d*6,b-following*6,color,3)
		d=following
	for i in 4:
		var dir=Vector2.from_angle(PI/4+i*PI/2)
		var tip=p+dir*(r-12)
		for signum in [-1,1]:
			g.draw_line(tip,tip-dir.rotated(signum*0.6)*11,g.RED,3)
