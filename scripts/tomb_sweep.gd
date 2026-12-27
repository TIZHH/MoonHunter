extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/tomb_sweep.json"))
var a=Vector2.ZERO
var b=Vector2.ZERO
var width=0.0
var owner=-1
var partner=-1
var pending=false
var flash=0.0
var hits=0
var notice=""
var notice_left=0.0
var _power=1.0
var _support=1.0
var _guide=[Vector2.ZERO,Vector2.ZERO,0.0]

func clear():
	a=Vector2.ZERO
	b=Vector2.ZERO
	width=0.0
	owner=-1
	partner=-1
	pending=false
	flash=0.0
	hits=0
	notice=""
	notice_left=0.0

func tick(dt):
	flash=maxf(0,flash-dt)
	notice_left=maxf(0,notice_left-dt)
	if notice_left<=0: notice=""

func _report(msg):
	notice=msg
	notice_left=rules.notice

func _aim(g,e):
	if not g.manual or g.hero.distance_to(e.p)<e.r: return true
	return absf(g.aim.angle_to(e.p-g.hero))<=rules.aim_angle

func _eligible(g):
	var f=g.tomb
	if f.phase=="pair":
		var x=f.members[0]
		var y=f.members[1]
		return x!=null and y!=null and x.hp>0 and y.hp>0 and x.p.distance_to(y.p)<=rules.pair_gap \
			and maxf(x.p.distance_to(g.hero),y.p.distance_to(g.hero))<=rules.cast_range and (_aim(g,x) or _aim(g,y))
	if f.phase=="down":
		var e=f.members[1-f.down_slot]
		return e!=null and e.hp>0 and e.p.distance_to(g.hero)<=rules.cast_range and _aim(g,e)
	return false

func can_cast(g):
	return g.card_cd<=0 and g.next_card()<0 and _eligible(g)

func _pull(g,e,goal):
	var from=e.p
	e.p=g.bound(goal)
	e.push=Vector2.ZERO
	e.contact_after=maxf(e.get("contact_after",0),g.elapsed+g.tomb.rules.grace)
	g.fx("bolt",from,g.MINT,0.24,1,e.p)
	g.fx("ring",e.p,g.GOLD,0.24,e.r+12)

# Only the original bare E pulls. Keep the regular mask action and
# cooldown, adapting its aim to the new formation.
func cast(g):
	if not _eligible(g): return null
	var f=g.tomb
	if f.phase=="pair":
		var mid=f.members[0].p.lerp(f.members[1].p,0.5)
		var d=g.hero.direction_to(mid)
		if d==Vector2.ZERO: d=g.aim
		# A wall must not collapse both bodies onto the hunter.
		if not g.FIELD.has_point(g.hero+d*(rules.gather+rules.spacing*0.5)):
			d=g.hero.direction_to(g.CENTER)
		var center=g.hero+d*rules.gather
		for i in 2: _pull(g,f.members[i],center+d*(i-0.5)*rules.spacing)
		g.fx("pull",g.hero,g.MINT,0.28,rules.cast_range,center)
		_report("双兽聚拢 · "+["霜环冻结","回旋斩","横火墙","雷池"][g.current()])
		return center
	var e=f.members[1-f.down_slot]
	var goal=e.p.move_toward(f.ghost,minf(rules.drag,maxf(0,e.p.distance_to(f.ghost)-rules.stop)))
	_pull(g,e,goal)
	g.fx("pull",f.ghost,g.MINT,0.26,rules.drag,e.p)
	return e.p if e.p!=g.hero else g.hero+g.aim

func _line(g,first,last,mask):
	var form=g.imprint_form(mask)
	var d=first.direction_to(last)
	if d==Vector2.ZERO: d=Vector2.RIGHT
	var length=rules.long_reach if form==g.growth.FOCUSED else rules.reach
	_guide[0]=first-d*length
	_guide[1]=last+d*length
	_guide[2]=rules.wide if form==g.growth.WIDE else rules.width
	return _guide

func preview(g):
	var f=g.tomb
	if f.phase!="down" or f.members[1-f.down_slot]==null: return []
	return _line(g,f.ghost,f.members[1-f.down_slot].p,g.current())

# Snapshot the actual finishing mask, even for an arrow, burn or post
# that lands after a swap. Defer area damage until death chains finish.
func arm(g,first,last,mask):
	if pending: return
	owner=mask if mask in g.pair else g.current()
	partner=g.pair[1-g.pair.find(owner)]
	_power=g.power if owner==g.current() else g.other_power
	_support=g.power if partner==g.current() else g.other_power
	var path=_line(g,first,last,owner)
	a=path[0]
	b=path[1]
	width=path[2]
	pending=true

func _hit(g,e):
	var hue=g.HUES[partner]
	match partner:
		g.CROW: g.chill(e,int(rules.frost),partner)
		g.FOX:
			var edge=a.direction_to(b).orthogonal()*36
			g.fx("sever",e.p-edge,hue,0.25,11,e.p+edge)
			g.damage(e,rules.slash*_support,false,partner)
		g.WOLF: g.ignite(e,0,partner)
		g.STAG:
			var other=g.nearest(e.p,rules.arc_reach,[e])
			if other!=null and not other.has("tomb_slot"):
				g.fx("bolt",e.p,hue,0.2,1,other.p)
				g.damage(other,rules.arc*_support,false,partner)
	g.damage(e,rules.damage*_power,false,owner)
	g.burst(e.p,hue,5)

func resolve(g):
	if not pending: return
	pending=false
	hits=0
	flash=rules.flash
	for e in g.enemies:
		if e.hp<=0 or e.has("tomb_slot") or not g.sling.crosses(e.p,e.r,a,b,width): continue
		_hit(g,e)
		hits+=1
		if hits>=rules.limit: break
	g.play_fx(["frost","slash","ember","zap"][partner])
	g.impact_time=maxf(g.impact_time,0.055)
	g.shaken=maxf(g.shaken,0.1)
	_report("双兽击破 · "+g.MASKS[partner]+rules.tips[partner]+(" × %d"%hits if hits>0 else ""))
