extends RefCounted

var rules
var phase="idle"
var round_no=0
var spider=null
var first_reply=""
var reply=""
var hint=""
var peak=0
var burned=0
var success=false
var _next=INF
var _limit=INF

func reset():
	phase="idle"
	round_no=0
	spider=null
	first_reply=""
	reply=""
	hint=""
	peak=0
	burned=0
	success=false
	_next=INF
	_limit=INF

func begin(g):
	rules=g.range_rules.web_drill
	g.hp=int(rules.hearts)
	g.invul=0
	g.glade.begin(true)
	g.grass.clear()
	g.grass_wire.begin(g.STAG in g.pair)
	g.night.director.next_panther=INF
	phase="first"
	round_no=1
	_limit=g.elapsed+rules.timeout
	var r=g.night.director.rules.spider_intro
	var plant=g.glade.patches[0]
	g.hero=plant+Vector2.DOWN*rules.approach
	spider=g.spawn(0,plant+Vector2(r.offsets[0][0],r.offsets[0][1]))
	g.night.creatures.assign(g,spider,"spider",r.health,1.0)
	spider.cd=r.delay
	spider.practice_cast=false
	hint="往上走进萤草 · 等跳蛛锁定"

func _second(g):
	# Leave the first landing on screen during the break. Start the new
	# lane with the same hearts, masks and cooldowns but no lingering wall.
	g.enemies.clear()
	g.shots.clear()
	g.zones.clear()
	g.night.snare.reset()
	g.night.web.reset()
	g.grass.clear()
	g.grass_wire.begin(g.STAG in g.pair)
	g.hero=g.CENTER
	g.dash=0
	g.invul=0
	phase="second"
	round_no=2
	_next=INF
	_limit=g.elapsed+rules.timeout
	reply=""
	var r=g.night.director.rules.web_intro
	var lane=r.lanes[0]
	spider=g.spawn(0,g.hero+Vector2(-lane[0],lane[2]))
	g.night.creatures.assign(g,spider,"spider",r.health,1.0)
	spider.practice_cast=false
	for i in rules.pursuit.size():
		var runner=g.spawn(0,g.hero+Vector2(-lane[1],lane[2]+r.spread*(2*i-1)))
		runner.speed=rules.pursuit[i]
	hint="先别动 · 等红圈亮起"

func finished():
	return phase in ["win","lose"]

func settling():
	return phase in ["first","second"] and _next!=INF

func retreat_ready(g):
	return round_no==2 and g.hero.x>=spider.lock.x+rules.retreat-rules.stop_margin

func _settle(g,won,note):
	success=won
	reply=note
	_next=g.elapsed+rules.result_delay

func _finish(g):
	phase="win" if success else "lose"
	g.queued_card=false
	g.walking=Vector2.ZERO
	g.play_fx("ready" if success else "boom")

func _guide(g):
	if g.night.snare.spider!=null:
		if round_no==2:
			hint="停在右边 · 等跳蛛落下" if retreat_ready(g) else "向右退到青色菱形 · 停下"
		elif g.night.snare.kind(g,spider)!="": hint="锁定成功 · 等跳蛛落下"
		else: hint="红圈偏了 · 走出红圈"
	elif round_no==1:
		if g.hero.distance_to(g.glade.patches[0])<=g.glade.patch_radius(g,0):
			hint="停在草里 · 等跳蛛锁定"
		else: hint="往上走进萤草 · 等跳蛛锁定" if g.hero.y>g.glade.patches[0].y else "走进萤草 · 等跳蛛锁定"

func _watch_web(g):
	var web=g.night.web
	peak=maxi(peak,web.count)
	if web.burn_at!=-INF:
		burned=web.embers.size()
		peak=maxi(peak,burned)
		if burned>0: _settle(g,true,"火墙烧网 · 点燃追兵 × %d"%burned)
		elif peak>0: _settle(g,true,"蛛网减速 × %d · 烧掉空网"%peak)
		else: _settle(g,false,"烧网太早 · 等追兵踩网")
	elif not web.active(g):
		if peak>0: _settle(g,true,"蛛网减速 · 追兵 × %d"%peak)
		else: _settle(g,false,"等红圈亮起再往右退")

# Q can switch masks between physics ticks. Choose the prompt from the
# same contact that the player sees on the web in this frame.
func prompt(g,contact):
	var web=g.night.web
	if not web.active(g): return hint
	if web.count>0 and contact!=null:
		if peak<rules.pursuit.size():
			for e in g.enemies:
				if g.night.hammer.ordinary_runner(e) and e.burn<=0 and e.p.x<web.p.x and not web.contains(e.p):
					return "追兵已踩网 · 等两只聚齐"
		var action="按 E 烧网" if g.current()==g.WOLF else "Q 换烬狼 · E 烧网"
		return "追兵 × %d · "%web.count+action
	if peak>0: return "蛛网减速 · 追兵 × %d"%peak
	if web.contains(g.hero): return "走出蛛网 · 引追兵踩网"
	return "停在网右边 · 等追兵踩网"

func resolve(g):
	if phase=="break":
		if g.elapsed>=_next: _second(g)
		return
	if settling():
		if g.elapsed>=_next: _finish(g)
		return
	if g.hp<=0:
		_settle(g,false,"留意追兵 · 及时退开")
		_finish(g)
		return
	# The trap can kill the spider on landing. Check the actual result
	# before treating its death as an interrupted leap.
	if round_no==1 and spider.has("snared_until"):
		first_reply="雷网截停跳蛛" if g.grass_wire.counters>0 else "萤草截停跳蛛"
		reply=first_reply+" · 下一扑从左来"
		phase="break"
		_next=g.elapsed+rules.break_time
	elif spider.practice_cast and spider.charge<=0:
		spider.cd=INF
		if round_no==1: _settle(g,false,"先站进萤草 · 再等锁定")
		elif spider.has("snared_until"): _settle(g,false,"让跳蛛扑空 · 留下蛛网")
		else: _watch_web(g)
	elif spider.hp<=0: _settle(g,false,"留住跳蛛 · 等它落地")
	elif g.elapsed>=_limit: _settle(g,false,"靠近跳蛛 · 等它锁定")
	else: _guide(g)
