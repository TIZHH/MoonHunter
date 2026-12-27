extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_dock.json"))
var active=false
var speed=0.0
var start=Vector2.ZERO
var next_bell=0
var _keeper=null
var _previous=Vector2.ZERO

func clear(g):
	var f=g.dock
	# A dock retirement kills its own striker. This encounter only borrows
	# the keeper, and must leave both his health and the normal dock alone.
	if active and _keeper!=null and is_same(f.foe,_keeper):
		f.foe=null
		f.active=false
		f.p=Vector2.ZERO
		f.target=Vector2.ZERO
		f.radius=0.0
		f.hit=false
		f.hits=0
		f.rung=false
		f.notice=""
		f.notice_left=0.0
		f._place(g.CENTER)
		f._enter("idle",0.0,"")
	active=false
	speed=0.0
	next_bell=0
	start=Vector2.ZERO
	_previous=Vector2.ZERO
	_keeper=null

func begin(g,target:Vector2) -> float:
	clear(g)
	var f=g.dock
	if f.active or g.boss==null or g.boss.hp<=0: return 0.0
	active=true
	_keeper=g.boss
	start=_keeper.p
	_previous=g.hero
	speed=rules.speed
	f.active=true
	f.index+=1
	f.foe=_keeper
	f.target=target
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and f.index%2==1)
	var side=1 if right else -1
	f.p=g.CENTER+Vector2(side*rules.offset,0)
	var offset=Vector2(side*rules.bell_x,-rules.bell_y)
	f.bells.clear()
	f.bells.append(g.CENTER+offset)
	f.bells.append(g.CENTER-offset)
	f.hit=false
	f.hits=0
	f.rung=false
	f.radius=0.0
	f.notice=""
	f.notice_left=0.0
	f._enter("step",rules.step,"守钟者后跳 · 近钟先响")
	g.fx("ring",f.p,g.GOLD,rules.step,_keeper.r+12)
	g.play_fx("raise")
	return rules.step+rules.warn

func _live(g) -> bool:
	return active and _keeper!=null and _keeper.hp>0 and g.hp>0 and is_same(_keeper,g.boss) and is_same(_keeper,g.dock.foe)

func _rest(f,weak_time=0.0):
	f.radius=0.0
	f._enter("rest",weak_time if weak_time>0 else rules.rest,"双钟齐鸣 · 追击守钟者" if weak_time>0 else "余波消散")

func _sound(g,f,hero):
	var i=next_bell
	var turned=g.chimes.sound(g,i,hero)
	if not _live(g): return
	next_bell+=1
	if i==0:
		f.target=hero
		g.chimes.retarget(g,1)
		if turned:
			speed=rules.speed*rules.rate
			var gap=f.p.distance_to(f.bells[1])-f.radius
			var extra=gap/speed-gap/rules.speed
			f.duration+=extra
			f.left+=extra
			f.hint="声环减速 · 再转远钟"
		else:
			f.hint="远钟已锁定 · 留意主环"
	else:
		f.rung=true
		speed=rules.speed
		if g.chimes.duet: _rest(f,g.chimes.rules.duet_weak)
		else: f.hint="副钟已响 · 避开余波"

func _advance(g,f,radius,stop,previous,hero):
	var old=f.radius
	f.radius=radius
	f.progress=f.radius/f.rules.radius
	f._touch(g,old,f.radius,previous,hero,rules.source)
	if not _live(g) or f.radius<stop: return
	if next_bell<2: _sound(g,f,hero)
	else: _rest(f)

func tick(g,dt) -> bool:
	if not active: return true
	if not _live(g):
		clear(g)
		return true
	var f=g.dock
	f.notice_left=maxf(0.0,f.notice_left-dt)
	if f.notice_left<=0: f.notice=""
	# Consume time up to each bell separately. A successful near bell
	# changes the speed of the remaining sweep in this very same frame.
	while dt>0.000001:
		var limit=f.left
		var stop=f.rules.radius
		if f.phase=="ring":
			if next_bell<2: stop=f.p.distance_to(f.bells[next_bell])
			limit=(stop-f.radius)/speed
		var span=minf(dt,limit)
		var at=_previous.lerp(g.hero,span/dt)
		f.left=maxf(0.0,f.left-span)
		if f.left<0.000001: f.left=0.0
		f.progress=1.0-f.left/f.duration
		match f.phase:
			"step":
				_keeper.p=start.lerp(f.p,smoothstep(0.0,1.0,f.progress))
				if f.left<=0:
					_keeper.p=f.p
					_keeper.dir=f.p.direction_to(g.CENTER)
					f._enter("warn",rules.warn,"先转近钟 · 减缓声环")
					g.chimes.prepare(g)
					g.play_fx("warning")
			"warn":
				if f.left<=0:
					f._enter("ring",f.rules.radius/speed,"避开声环 · 留意两钟先后")
					g.fx("ring",f.p,g.RED,0.25,_keeper.r+12)
					g.play_fx("bell")
			"ring":
				var radius=stop if limit-span<0.000001 else f.radius+speed*span
				_advance(g,f,radius,stop,_previous,at)
			"rest":
				if f.left<=0:
					clear(g)
					return true
		if not _live(g):
			clear(g)
			return true
		_previous=at
		dt-=span
	return false
