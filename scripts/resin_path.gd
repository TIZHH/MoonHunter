extends "res://scripts/resin_contact.gd"

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/resin_path.json"))
var index=-1
var a=Vector2.ZERO
var b=Vector2.ZERO
var width=0.0
var owner=-1
var partner=-1
var form=-1
var power=1.0
var hits=0
var arcs=0
var parries=0
var notice=""
var notice_left=0.0

func clear():
	index=-1
	a=Vector2.ZERO
	b=Vector2.ZERO
	width=0.0
	owner=-1
	partner=-1
	form=-1
	hits=0
	arcs=0
	parries=0
	notice=""
	notice_left=0.0

func _turn(g,mask,sub):
	var f=g.resin
	if not f.turn(g): return
	clear()
	index=f.index
	owner=mask
	partner=sub
	form=g.imprint_form(mask)
	power=g.power if g.current()==sub else g.other_power
	a=f.a
	b=f.p
	width=rules.wide if form==g.growth.WIDE else rules.width
	if form==g.growth.FOCUSED:
		# A late interrupt can still extend beyond the beetle's stopping point.
		var extension=rules.extension
		for i in 2:
			if is_zero_approx(f.dir[i]): continue
			var edge=g.FIELD.end[i] if f.dir[i]>0 else g.FIELD.position[i]
			extension=minf(extension,(edge-b[i])/f.dir[i])
		b+=f.dir*extension
	var shape="扩宽" if form==g.growth.WIDE else ("延伸" if form==g.growth.FOCUSED else "截停")
	notice=shape+" · "+g.MASKS[sub]+rules.verbs[sub]
	notice_left=rules.notice
	g.fx("ring",b,g.HUES[sub],0.26,width+12)
	g.play_fx(["frost","slash","ember","zap"][sub])
	g.impact_time=maxf(g.impact_time,0.05)

func melee(g,mask,p,dir,w,combo):
	if not _strike(g,mask,p,dir,w,combo): return
	if mask==g.STAG: g.fx("bolt",p,g.HUES[mask],0.18,1,on_segment(g.cursor,g.resin.a,g.resin.p))
	_turn(g,mask,g.pair[1-g.hand])

func projectile(g,shot,old):
	if ready(g.resin) and _line(g.resin,old,shot.p,g.SHOT_RADIUS):
		_turn(g,shot.mask,shot.volley.resin_partner)

func cast(g):
	if not ready(g.resin) or g.current() in [g.WOLF,g.STAG]: return
	if _inside(g,g.current(),g.hero,Vector2.ZERO): _turn(g,g.current(),g.pair[1-g.hand])

func field(g,z):
	if ready(g.resin) and _inside(g,z.mask,z.p,z.axis):
		_turn(g,z.mask,z.sap_partner)

func flame(g,start,end):
	if g.resin.phase!="turned" or partner!=g.WOLF: return null
	return touch(start,end,a,b,width)

func parry(g,start,end):
	if partner!=g.FOX or g.resin.phase!="turned" or parries>=rules.blade.parries: return false
	var at=touch(start,end,a,b,width+g.SHOT_RADIUS)
	if at==null: return false
	parries+=1
	notice="赤狐刀风 · 截住 %d 枚敌弹"%parries
	notice_left=rules.notice
	g.fx("sever",at-Vector2(16,16),g.HUES[g.FOX],0.2,10,at+Vector2(16,16))
	g.play_fx("parry")
	return true

func _chain(g,root):
	var from=root.p
	while arcs<rules.storm.limit:
		var best=rules.storm.reach
		var victim=null
		for e in g.enemies:
			if e.hp<=0 or e.get("sap_arc",-1)==index or e.get("sap_track",-1)==index: continue
			if on_segment(e.p,a,b).distance_to(e.p)<=width+e.r: continue
			var distance=from.distance_to(e.p)
			if distance>=best: continue
			best=distance
			victim=e
		if victim==null: return
		arcs+=1
		notice="鸣鹿引雷 · 传导至路外 %d 名敌人"%arcs
		notice_left=rules.notice
		victim.sap_arc=index
		g.fx("bolt",from,g.HUES[partner],0.28,1,victim.p)
		g.damage(victim,rules.storm.arc_damage*power,false,partner)
		from=victim.p

func _enter(g,e,at):
	e.sap_track=index
	hits+=1
	var hue=g.HUES[partner]
	match partner:
		g.CROW:
			var d=a.direction_to(b)
			if (e.p-g.hero).dot(d)<0: d=-d
			g.chill(e,3,partner)
			e.push=d*rules.ice.slide
			g.fx("sever",e.p,hue,0.34,9,g.bound(e.p+e.push))
			g.damage(e,rules.ice.damage*power,false,partner)
		g.FOX:
			var side=a.direction_to(b).orthogonal()*(width+15)
			g.fx("sever",at-side,hue,0.26,12,at+side)
			g.damage(e,rules.blade.damage*power,false,partner)
		g.WOLF:
			e.sap_fire=0
			e.sap_next=g.elapsed
			g.ignite(e,0,partner)
		g.STAG:
			g.fx("bolt",a,hue,0.22,1,e.p)
			_chain(g,e)
			g.damage(e,rules.storm.damage*power,false,partner)
	if hits==1:
		g.play_fx(["frost","slash","ember","zap"][partner])
		g.impact_time=maxf(g.impact_time,0.035)

func tick(g,dt):
	notice_left=maxf(0,notice_left-dt)
	var f=g.resin
	if f.phase!="turned" or index!=f.index:
		if index>=0: clear()
		return
	for e in g.enemies:
		if e.hp<=0: continue
		var at=on_segment(e.p,a,b)
		if at.distance_to(e.p)>width+e.r: continue
		if e.get("sap_track",-1)!=index: _enter(g,e,at)
		if partner!=g.WOLF or e.hp<=0: continue
		if e.sap_fire>=rules.fire.ticks or g.elapsed<e.sap_next: continue
		e.sap_next=g.elapsed+rules.fire.interval
		e.sap_fire+=1
		g.burst(e.p,g.FLAME,3)
		g.damage(e,rules.fire.damage*power,false,partner)
