extends RefCounted

# A water reflection has a faceted base and a pair of suspended shards.
# Leave the scarf and full-opacity weapon animation to the real hunter.
const GLASS=Color("85e8ff")

var lined_up=false

# Use the same segment test as the eventual shot. The guide is a sight
# line, not a lock: another enemy may step into the hunter's volley first.
func fire_guide(g,staff_target):
	lined_up=false
	var s=g.glint
	if not s.ready or g.reed.phase in ["track","lock","fly"]: return
	if g.elements_tool.trail_count==0 and not g.zones.any(_wall): return
	var point
	if g.current()==g.STAG:
		if staff_target==null: return
		point=staff_target.p
	elif g.manual:
		point=g.bound(g.cursor)
	else:
		var enemy=g.auto_target(g.hero,g.current())
		if enemy==null or g.hero.distance_to(enemy.p)>g.next_weapon().reach+enemy.r: return
		point=enemy.p
	if s.p.distance_squared_to(point)<36*36: return
	var contact=g.fire_crossing(s.p,point)
	lined_up=contact!=null
	var dir=s.p.direction_to(point)
	var tint=g.GOLD if lined_up else GLASS
	g.draw_dashed_line(s.p+dir*18,point-dir*12,Color(tint,0.85),3,8)
	if lined_up:
		g.diamond(contact,11,g.INK)
		g.diamond(contact,8,g.FLAME)
		g.diamond(contact,4,g.WHITE)

func _wall(z):
	return z.k=="wall" and z.t>0

func _visible(s):
	return s.active and s.owner>=0 and (s.forming or s.ready or s.flash>0)

func _ripple(g,p,col,scale):
	for side in [-1,1]:
		for i in 3:
			var half=roundf(scale*(23-5*i))
			g.draw_rect(Rect2(p.x-half,p.y+side*(3+i*3),2*half,2),Color(col,0.61-0.14*i))

func ground(g):
	var s=g.glint
	if not _visible(s): return
	var hue=g.HUES[s.owner]
	var base=s.p+Vector2.DOWN*21
	var pulse=0 if g.subtle else sin(g.elapsed*7)
	_ripple(g,base,GLASS,1.0+0.08*pulse)
	var r=g.reed
	# Use the actual anchor. A planted shade can reflect from a different
	# location than the hunter. Keep any off-screen projection on the mirror.
	var seam=Geometry2D.get_closest_point_to_segment(s.anchor,r.a,r.b)
	if s.anchor.distance_to(s.p)<52: return
	for point in [s.anchor,s.p]:
		if point.distance_to(seam)<40: continue
		var dir=point.direction_to(seam)
		var start=point+dir*28
		var end=seam-dir*9
		g.draw_dashed_line(start,end,Color(GLASS,0.52),2,5)
		if not g.subtle and start.distance_to(end)>20:
			var t=fposmod(g.elapsed*1.6,1)
			g.diamond(start.lerp(end,t if point==s.anchor else 1-t),3,hue)
	if seam.distance_to(g.hero)>25:
		g.diamond(seam,10,g.INK)
		g.diamond(seam,8,hue)
		g.diamond(seam,4,g.WHITE)
	if s.anchored: _ripple(g,s.anchor+Vector2.DOWN*20,hue,0.8)

func _bearing(g,s):
	if s.flash>0: return s.dir
	var axis=g.reed.a.direction_to(g.reed.b)
	var look=g.look
	return axis*(2*axis.dot(look))-look

func _body(g,s,dir,col,alpha):
	var p=s.p
	var firing=s.flash>0
	var frame=int(g.stride_distance/17.0)%4
	var body=g.players[s.owner]
	if not firing and not s.anchored and g.moving and not g.subtle:
		body=g.run_frames[s.owner][frame]
	var tint=Color(0.86,0.98,1.16,alpha)
	if not g.subtle:
		var y=roundf(sin(g.elapsed*5)*1.5)
		p+=Vector2.UP*y
		if firing: p+=dir*5
	var angle=posmod(roundi(dir.angle()*g.arms[s.owner].size()/TAU),g.arms[s.owner].size())
	var tip=p+dir*(34 if firing else 28)
	if dir.y>=-0.45: g.sprite(body,p,3,tint,dir.x<0)
	g.draw_line(p+dir*14,tip,Color(col,alpha),3)
	g.sprite(g.arms[s.owner][angle],tip,2,tint)
	if dir.y< -0.45: g.sprite(body,p,3,tint,dir.x<0)
	if not g.subtle:
		var scan=fposmod(g.elapsed*1.6,1)
		var at=p+Vector2(-17,roundf(37*scan)-19)
		g.draw_rect(Rect2(at,Vector2(34,2)),Color(GLASS,0.37*alpha))

func overlay(g):
	var s=g.glint
	if not _visible(s): return
	var hue=g.HUES[s.owner]
	var dir=_bearing(g,s)
	if dir==Vector2.ZERO: dir=Vector2.RIGHT
	var alpha=0.47 if s.forming else 0.84
	if s.flash>0: alpha=clampf(1.65*s.flash/s.rules.flash,0,1)
	# Do not cover the hunter on the crossing frame or erase enemies underneath.
	if g.hero.distance_to(s.p)<47: alpha*=0.35
	for e in g.enemies:
		if e.hp>0 and e.p.distance_squared_to(s.p)<pow(e.r+18,2):
			alpha*=0.5
			break
	_body(g,s,dir,hue,alpha)
	var t=0 if g.subtle else g.elapsed
	for signum in [-1,1]:
		var at=s.p+Vector2(signum*28,-11+roundf(4*sin(t*7+signum)))
		if at.distance_squared_to(g.hero)<28*28: continue
		g.diamond(at,7,g.INK)
		g.diamond(at,5,GLASS if s.forming else hue)
		g.diamond(at,2,g.WHITE)
	if s.flash>0:
		if not g.subtle:
			for signum in [-1,1]:
				for i in 3:
					var at=s.p-dir*(7+i*9)+dir.orthogonal()*signum*(15+i*5)
					g.diamond(at,5-i,Color(hue,alpha))
		return
	var top=s.p+Vector2(0,34 if s.p.y<125 else -34)
	if top.distance_squared_to(g.hero)<36*36: return
	g.draw_rect(Rect2(top-Vector2(20,3),Vector2(40,6)),g.INK)
	g.draw_rect(Rect2(top-Vector2(18,1),Vector2(36*clampf(1-s.progress,0,1),3)),GLASS if s.forming else hue)

func hud(g):
	var s=g.glint
	if not s.active or s.hint.is_empty(): return
	var color=GLASS if s.forming else g.HUES[s.owner]
	var message=s.hint
	if s.ready:
		if lined_up:
			message=g.MASKS[s.owner]+"镜影 · 金线穿火可点燃"
			color=g.GOLD
		message+="   %.1f 秒"%(ceilf(s.left*10-0.00001)/10)
	elif s.forming:
		var action="夺镜成功" if g.reed.claimed else "弹反成功"
		message=action+" · "+g.MASKS[s.owner]+"镜影显现"
	if s.heated: color=g.GOLD
	g.draw_encounter_label(message,color)
