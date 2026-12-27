extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/eclipse_reply.json"))
var notice=""
var notice_left=0.0
var owner=-1
var partner=-1
var method=""
var hits=0
var width=0.0
var _event=-1
var _power=1.0
var _support=1.0

func clear():
	_event=-1
	notice=""
	notice_left=0.0
	owner=-1
	partner=-1
	method=""
	hits=0
	width=0.0

func tick(dt):
	notice_left=maxf(0,notice_left-dt)
	if notice_left<=0: notice=""

func _live(f):
	return f.active and _event!=f.index and f.foe!=null and f.foe.hp>0 and f.phase in ["warn","sweep"]

func ready(g):
	return _live(g.eclipse) and not g.eclipse.checked

func _side(f,origin):
	var d=origin-f.p
	return not d.is_zero_approx() and d.normalized().dot(f.dir)<=rules.side_cos

func flank(g):
	return ready(g) and _side(g.eclipse,g.hero)

func preview(g):
	if not g.manual or not flank(g): return false
	var f=g.eclipse
	return g.sling.aim_at(g,f.p,f.foe.r,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func can_cast(g):
	return g.card_cd<=0 and g.next_card()<0 and ready(g) and (g.hero.distance_to(g.eclipse.p)<=rules.close or g.eclipse.cover(g,g.hero)!=null)

func strike(g,mask,origin):
	var f=g.eclipse
	# Resolve against the firing position even if the hunter has moved or swapped.
	if not ready(g) or not _side(f,origin): return
	_fire(g,mask,origin,null,"侧击")

func cast(g):
	# The normal cooldown is already spent when combat commits this cast.
	if not ready(g): return
	var cover=g.eclipse.cover(g,g.hero)
	if cover!=null: _fire(g,g.current(),g.hero,cover,"影袭")
	elif g.hero.distance_to(g.eclipse.p)<=rules.close:
		_fire(g,g.current(),g.hero,null,"近身破光")

func reflect(g,point,blocker):
	if _live(g.eclipse): _fire(g,g.current(),point,blocker,"折光")

func _ray(g,a,b):
	if a.distance_squared_to(b)<1: return
	g.fx("beam",a,g.MINT,0.29,width,b)
	g.fx("bolt",a,g.HUES[owner],0.22,1,b)

func _hit(g,e,damage,axis):
	var hue=g.HUES[partner]
	match partner:
		g.CROW: g.chill(e,int(rules.frost),partner)
		g.FOX:
			var edge=axis.orthogonal()*35
			g.fx("sever",e.p-edge,hue,0.24,14,e.p+edge)
			g.damage(e,rules.slash*_support,false,partner)
		g.WOLF: g.ignite(e,0,partner)
		g.STAG:
			var other=g.nearest(e.p,rules.reach,[e])
			if other!=null:
				g.fx("bolt",e.p,hue,0.24,1,other.p)
				g.damage(other,rules.arc*_support,false,partner)
	g.damage(e,damage*_power,false,owner)
	g.burst(e.p,hue,5)

func _fire(g,mask,point,cover,source):
	var f=g.eclipse
	var caster=f.foe
	var end=f.p
	if source!="折光" and not f.interrupt(g): return
	_event=f.index
	method=source
	owner=mask
	partner=g.pair[1-g.pair.find(owner)]
	_power=g.power if g.current()==owner else g.other_power
	_support=g.power if g.current()==partner else g.other_power
	var form=g.imprint_form(owner)
	width=rules.wide if form==g.growth.WIDE else rules.width
	var bend=point if cover==null else cover
	if cover!=null:
		_ray(g,point,bend)
		g.fx("ring",bend,g.MINT,0.31,48)
	_ray(g,bend,end)
	var axis=bend.direction_to(end)
	if axis==Vector2.ZERO: axis=-f.dir
	# One pass over both segments. Reserve the caster even in a dense crowd.
	hits=0
	for e in g.enemies:
		if hits>=rules.limit: break
		if e.hp<=0 or is_same(e,caster): continue
		if g.sling.crosses(e.p,e.r,bend,end,width) or (cover!=null and g.sling.crosses(e.p,e.r,point,bend,width)):
			hits+=1
			_hit(g,e,rules.damage,axis)
	var amount=rules.damage+(rules.reflection if source=="折光" else rules.interrupt)
	if form==g.growth.FOCUSED: amount+=rules.focused
	if caster.hp>0: _hit(g,caster,amount,axis)
	if source=="影袭":
		# Only copy the technique, never a second card cast or a second intercept.
		g.fx("ring",end,g.HUES[owner],0.33,76)
		g.entry(owner,end,-axis,end,rules.copy,-1)
	g.fx("ring",end,g.GOLD,0.24,42)
	g.shaken=maxf(g.shaken,0.075)
	g.impact_time=maxf(g.impact_time,0.052)
	g.play_fx("parry")
	notice=source+" · "+g.MASKS[partner]+rules.tips[partner]+(" × %d"%hits if hits>0 else "")
	notice_left=rules.notice
