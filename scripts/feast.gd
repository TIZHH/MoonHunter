extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/feast.json"))
var event=-1
var fire=[]
var rescued=0
var support=-1
var notice=""
var notice_left=0.0

func clear():
	event=-1
	fire.clear()
	rescued=0
	support=-1
	notice=""
	notice_left=0.0

func _sync(g):
	if g.maw.index==event: return
	clear()
	event=g.maw.index

func tick(g,dt):
	_sync(g)
	notice_left=maxf(0.0,notice_left-dt)

func can_pull(g):
	if g.card_cd>0 or g.next_card()!=g.WIND or g.maw.phase!="draw": return 0
	var n=0
	for e in g.maw.members:
		if e.hp>0 and g.hero.distance_to(e.p)<g.WIND_REACH: n+=1
	return n

func snatch(g,e):
	if not g.maw.release(g,e): return
	_sync(g)
	rescued+=1
	g.fx("interrupt",e.p,g.MINT,0.26)
	notice="聚风夺食 × %d · 追兵仍会追击"%rescued
	notice_left=rules.notice

func consume(g,e):
	_sync(g)
	if e.ice>0:
		e.bound_until=maxf(e.get("bound_until",0.0),g.elapsed+g.maw.rules.release)
		e.push=g.maw.source.direction_to(e.p)*rules.ice_push
		g.fx("frost_ring",e.p,g.HUES[g.CROW],0.3,42)
		return false
	if e.burn>0: fire.append(e.fire_owner if e.fire_owner>=0 else g.WOLF)
	return true

# Apply damage only after all three bodies have detached. A lethal bite
# can immediately retire the encounter and cancel the entire fan.
func after_meal(g):
	_sync(g)
	var beast=g.maw.foe
	if beast==null or beast.hp<=0: return
	var point=beast.p
	if not fire.is_empty():
		notice="吞火反噬 × %d"%fire.size()
		notice_left=rules.notice
		g.fx("slam",point,g.FLAME,0.3,90)
		g.fx("reaction",point,g.FLAME,0.72,0,Vector2.ZERO,0,0,notice)
		g.play_fx("boom")
		g.impact_time=maxf(g.impact_time,0.04)
		for owner in fire:
			g.damage(beast,rules.backlash*(g.power if owner==g.current() else g.other_power),false,owner)
			if beast.hp<=0: return
	if g.maw.eaten>0 or support>=0: return
	support=g.pair[1-g.hand]
	var move=g.Book.technique(support,-1)
	var dir=g.hero.direction_to(point)
	if dir==Vector2.ZERO: dir=Vector2.RIGHT
	var origin=point-dir*move.get("offset",0)
	notice="空腹易伤 · "+g.MASKS[support]+"援击 · "+move.name
	notice_left=rules.notice
	g.fx("assist",point,g.HUES[support],0.64,support,Vector2.ZERO,0,0,g.MASKS[support]+" · "+move.name)
	g.play_fx(["frost","slash","gun","zap"][support])
	g.entry(support,origin,dir,point,rules.support,-1)
