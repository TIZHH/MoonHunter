extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/loom_spiders.json"))
var active=false
var phase="idle"
var spiders=[]
var lit=[false,false]
var friendly=false
var owner=-1
var expanded=false
var swing={}
var _field=Rect2()
var counters=0
var hits=0
var dir=Vector2.LEFT
var source=Vector2.ZERO
var end=Vector2.ZERO
var p=Vector2.ZERO
var a=Vector2.ZERO
var b=Vector2.ZERO
var index=0
var progress=0.0
var left=0.0
var duration=0.0
var hit_player=false
var notice=""
var notice_left=0.0
var _seen=[]
var _hero=Vector2.ZERO
var _player_width=0.0

func _enter(state,seconds):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0

func _retire():
	for e in spiders:
		e.erase("loom_spider")
		e.erase("spider_index")
		if e.hp>0: e.hp=0
	spiders.clear()

func begin(enabled:bool):
	_retire()
	_enter("idle",0.0)
	active=enabled
	expanded=false
	swing.clear()
	lit.fill(false)
	friendly=false
	owner=-1
	counters=0
	hits=0
	dir=Vector2.LEFT
	source=Vector2.ZERO
	end=Vector2.ZERO
	p=Vector2.ZERO
	a=Vector2.ZERO
	b=Vector2.ZERO
	index=0
	hit_player=false
	notice=""
	notice_left=0.0
	_seen.clear()
	_hero=Vector2.ZERO
	_player_width=0.0

func _report(text):
	notice=text
	notice_left=rules.notice

func _move(center):
	p=center
	var reach=rules.wide_half if expanded else rules.half
	a=Vector2(p.x,maxf(_field.position.y,p.y-reach))
	b=Vector2(p.x,minf(_field.end.y,p.y+reach))

func _spawn(g):
	if g.enemies.size()+2>g.MOB_LIMIT: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	dir=Vector2.LEFT if right else Vector2.RIGHT
	var margin=rules.half+rules.radius
	source=g.hero-dir*rules.distance
	source.y=clampf(source.y,g.FIELD.position.y+margin,g.FIELD.end.y-margin)
	end=Vector2(g.FIELD.position.x if right else g.FIELD.end.x,source.y)
	expanded=false
	_field=g.FIELD
	_move(source)
	lit.fill(false)
	owner=-1
	friendly=false
	hits=0
	hit_player=false
	_player_width=rules.width+g.PLAYER_RADIUS
	var state=g.encounter_rng.state
	for i in 2:
		var e=g.spawn(0,a if i==0 else b)
		e.loom_spider=true
		e.spider_index=i
		e.hp=rules.hp
		e.maxhp=rules.hp
		e.r=int(rules.radius)
		e.dir=dir
		spiders.append(e)
		g.fx("ring",e.p,g.GOLD,0.24,e.r+9)
	g.encounter_rng.state=state
	_enter("charge",rules.charge)
	g.play_fx("raise")

func _launch(g):
	# A weapon notifies us before applying damage. Keep both hitboxes alive
	# until the next simulation step so a lethal second hit is credited once.
	_enter("sweep",source.distance_to(end)/rules.speed)
	if friendly:
		counters+=1
		var r=rules.masks[owner]
		_report(g.MASKS[owner]+"接网 · "+r.tip)
		g.play_fx(r.cue)
		g.fx("bolt",a,g.HUES[owner],0.23,1,b)
		g.impact_time=maxf(g.impact_time,0.035)
	else:
		_report("蛛网横扫 · 上下避让或冲刺穿过")
		g.play_fx("warning")

func contact(g,e,mask:int,volley=null) -> bool:
	if phase!="charge" or e.hp<=0 or not e.has("loom_spider") or mask not in g.pair: return false
	var i=e.spider_index
	if not is_same(spiders[i],e): return false
	# Each volley owns its two bits, so overlapping shots never share tags.
	if volley!=null: volley.web_hits=int(volley.get("web_hits",0)) | (1<<i)
	if lit[i]: return false
	lit[i]=true
	g.burst(e.p,g.MINT,6)
	g.fx("ring",e.p,g.MINT,0.22,e.r+12)
	if lit[1-i]:
		friendly=true
		owner=g.pair[1] if g.pair[0]==mask else g.pair[0]
		expanded=volley!=null and volley.web_hits==3
		if expanded:
			_move(source)
			for point in [a,b]: g.fx("ring",point,g.MINT,0.22,24)
		_launch(g)
	elif spiders[1-i].hp>0:
		g.play_fx("ready")
		_report("点亮一端 · 普攻击中另一只")
	else:
		_report("击杀剩余牵网蛛解网")
	return true

func defeat(g,e):
	if phase!="charge" or e.hp>0 or not e.has("loom_spider"): return
	var i=e.spider_index
	if not is_same(spiders[i],e): return
	if spiders[1-i].hp<=0:
		_retire()
		_enter("idle",0.0)
		_report("双蛛倒下 · 蛛网解除")
		g.play_fx("crack")
	elif not lit[i]:
		_report("蛛丝断裂 · 击杀另一只解网")

# A vertical segment translated horizontally sweeps a rectangle with round corners.
func _distance_sq(point:Vector2,from_x:float,to_x:float) -> float:
	var x=clampf(point.x,minf(from_x,to_x),maxf(from_x,to_x))
	return point.distance_squared_to(Vector2(x,clampf(point.y,a.y,b.y)))

func danger(point:Vector2) -> bool:
	return phase!="idle" and not friendly and not hit_player and _distance_sq(point,p.x,end.x)<=_player_width**2

func _eligible(g,e) -> bool:
	if e.hp<=0 or e.k>=g.BOSS or e.has("hare") or e.has("knot") or g.fixed_caster(e): return false
	for prior in _seen:
		if is_same(prior,e): return false
	return true

func _strike(g,e,amount):
	_seen.append(e)
	hits+=1
	g.burst(e.p,g.HUES[owner],4)
	g.damage(e,amount,false,owner)

func _jump(g,origin,r):
	var target=null
	var best=r.jump*r.jump
	for e in g.enemies:
		if not _eligible(g,e): continue
		var dist=origin.distance_squared_to(e.p)
		if dist>best: continue
		best=dist
		target=e
	if target==null: return
	g.fx("bolt",origin,g.HUES[owner],0.22,1,target.p)
	_strike(g,target,r.jump_damage)

func _sweep(g,old):
	if hits>=rules.limit: return
	var r=rules.masks[owner]
	for e in g.enemies:
		if not _eligible(g,e) or _distance_sq(e.p,old.x,p.x)>(rules.width+e.r)**2: continue
		var amount=r.damage
		var pos=e.p
		match owner:
			g.CROW:
				g.chill(e,int(r.layers),owner,false)
				g.fx("frost_ring",pos,g.HUES[owner],0.19,26)
			g.FOX:
				g.fx("cut",pos,g.HUES[owner],0.2,26,Vector2.ZERO,dir.angle())
				if e.ice>0:
					e.ice=0
					g.combo_hits[g.FOX]+=1
					g.play_fx("crack")
					amount+=r.shatter
					g.fx("frost_ring",pos,g.WHITE,0.19,38)
			g.WOLF: g.ignite(e,0,owner,false)
			g.STAG: g.fx("bolt",p,g.HUES[owner],0.19,1,pos)
		_strike(g,e,amount)
		if owner==g.STAG and hits<rules.limit: _jump(g,pos,r)
		if hits>=rules.limit: break

func _crosses(start:Vector2,finish:Vector2,old:Vector2) -> bool:
	# In the moving net's frame the hunter sweeps a segment against one capsule.
	var from=start+(p-old)
	if from==finish: return _distance_sq(finish,p.x,p.x)<=_player_width**2
	var pair=Geometry2D.get_closest_points_between_segments(from,finish,a,b)
	return pair[0].distance_squared_to(pair[1])<=_player_width**2

func tick(g,dt):
	if not active: return
	var previous=_hero
	_hero=g.hero
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if phase=="idle":
		if due: _spawn(g)
		return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if phase=="charge":
		if left<=0: _launch(g)
		return
	if not spiders.is_empty(): _retire()
	var old=p
	_move(source.lerp(end,progress))
	if friendly:
		_sweep(g,old)
	elif not hit_player and g.invul<=0 and g.dash<=0 and _crosses(previous,g.hero,old):
		hit_player=true
		g.hurt(rules.source,-dir)
	if left<=0:
		if friendly: _report(g.MASKS[owner]+"扫网 · 命中 "+str(hits)+" 敌")
		_seen.clear()
		_enter("idle",0.0)
