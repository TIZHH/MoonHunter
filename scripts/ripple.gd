extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/ripple.json"))
var notice=""
var notice_left=0.0
var wave=-1
var caught=0
var owner=-1
var partner=-1
var jumps=0

func clear():
	notice=""
	notice_left=0.0
	wave=-1
	caught=0
	owner=-1
	partner=-1
	jumps=0

func tick(dt):
	notice_left=maxf(0,notice_left-dt)

func _ready(g):
	return g.shoal.phase in ["stalk","lock"] and g.enemies.size()<g.MOB_LIMIT

func _contains(g,fish,mask,p,dir,w,index):
	if not fish.hidden: return false
	var radius=g.shoal.rules.radius
	if mask==g.STAG:
		if w.get("beam",false): radius+=w.width
		if w.get("radial",false): return p.distance_to(fish.p)<=w.get("reach",g.ARC_REACH)
	return g.sling.aim_at(g,fish.p,radius,mask,p,dir,w,index)

func _aimed(g,mask,p,dir,w,index):
	if mask!=g.STAG or not w.get("radial",false): return true
	for fish in g.shoal.fish:
		if fish.hidden and fish.p.distance_to(p)<=w.get("reach",g.ARC_REACH) and g.sling.aim_at(g,fish.p,g.shoal.rules.radius,mask,p,dir,w,index): return true
	return false

func preview(g,fish):
	if not g.manual or not _ready(g): return false
	var w=g.next_weapon()
	if not _aimed(g,g.current(),g.hero,g.aim,w,g.combo): return false
	return _contains(g,fish,g.current(),g.hero,g.aim,w,g.combo)

func skill_count(g):
	if g.card_cd>0 or not _ready(g): return 0
	var card=g.next_card()
	if card!=g.WIND and card!=g.THROW: return 0
	var p=g.hero
	var radius=g.WIND_REACH
	if card==g.THROW:
		var near=null if g.manual else g.auto_target(g.hero,g.current())
		p=g.aimed_point(g.THROW,near)
		radius=rules.throw_radius
	var count=0
	for fish in g.shoal.fish:
		if fish.hidden and p.distance_to(fish.p)<=radius: count+=1
	return count

func _conduct(g,e):
	# One hop only. A second fin surfaced by the bolt cannot start another.
	var nearest=null
	var best=rules.jump
	for fish in g.shoal.fish:
		if not fish.hidden: continue
		var d=e.p.distance_to(fish.p)
		if d<=best:
			nearest=fish
			best=d
	var other=null
	if nearest!=null:
		other=g.shoal.reveal(g,nearest,partner)
		if other!=null:
			caught+=1
			jumps+=1
	if other==null:
		for enemy in g.enemies:
			if is_same(e,enemy) or enemy.hp<=0: continue
			var d=enemy.p.distance_to(e.p)
			if d<=best:
				other=enemy
				best=d
	if other==null: return
	g.fx("bolt",e.p,g.HUES[partner],0.28,1,other.p)
	g.play_fx("zap")
	var power=g.power if partner==g.current() else g.other_power
	g.damage(other,rules.damage*power,false,partner)

func _lift(g,fish,mask,sub,reason):
	var e=g.shoal.reveal(g,fish,mask)
	if e==null: return null
	if wave!=g.shoal.index:
		clear()
		wave=g.shoal.index
	caught+=1
	owner=mask
	partner=sub
	var hue=g.HUES[partner]
	match partner:
		g.CROW:
			g.chill(e,int(rules.frost),partner,false)
			g.fx("frost_ring",e.p,hue,0.31,46)
		g.FOX:
			var pull=clampf(e.p.distance_to(g.hero)-rules.stand_off,0,rules.pull)
			e.push=e.p.direction_to(g.hero)*pull
			g.fx("sever",e.p,hue,0.26,10,e.p+e.push)
		g.WOLF:
			g.ignite(e,0,partner,false)
			g.fx("pulse",e.p,hue,0.27,36)
		g.STAG:
			g.fx("ring",e.p,hue,0.25,36)
			_conduct(g,e)
	g.impact_time=maxf(g.impact_time,0.035)
	notice=reason+" · 已挑出 %d/%d · "%[caught,g.shoal.fish.size()]+g.MASKS[partner]+rules.verbs[partner]
	notice_left=rules.notice
	return e

func melee(g,mask,p,dir,w,index):
	if not _ready(g) or not _aimed(g,mask,p,dir,w,index): return
	for fish in g.shoal.fish:
		if not _contains(g,fish,mask,p,dir,w,index): continue
		var e=_lift(g,fish,mask,g.pair[1-g.hand],"普攻")
		if e!=null and mask==g.STAG: g.fx("bolt",p,g.HUES[mask],0.18,1,e.p)

func projectile(g,b,old):
	if not _ready(g): return null
	var best=INF
	var first=null
	for fish in g.shoal.fish:
		if not fish.hidden: continue
		if not g.sling.crosses(fish.p,g.shoal.rules.radius,old,b.p,g.SHOT_RADIUS): continue
		var d=old.distance_squared_to(fish.p)
		if d<best:
			best=d
			first=fish
	if first==null: return null
	return _lift(g,first,b.mask,b.volley.fish_partner,"普攻")

func cast(g,card,point):
	if not _ready(g): return
	var center=g.hero if card==g.WIND else point
	var radius=g.WIND_REACH if card==g.WIND else rules.throw_radius
	for fish in g.shoal.fish:
		if fish.hidden and fish.p.distance_to(center)<=radius:
			_lift(g,fish,g.current(),g.pair[1-g.hand],"聚风" if card==g.WIND else "远投")
