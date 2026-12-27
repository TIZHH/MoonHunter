extends RefCounted
const Book=preload("res://scripts/card_book.gd")

# Timings are in simulation seconds. Each act has two objectives on opposite sides.
const STARTS=[3.0,16.0]
const WINDOW=9.0
const RADIUS=76.0
const HOLD=0.8
const PULSE=212.0
const STEAL_TIME=0.9
var sent=-1
const COLOR=Color("ffcc65")
var sites=[]
var index=0
var progress=0.0
var spent=0
var notice=""
var notice_time=0.0

static func today():
	var date=Time.get_date_dict_from_system()
	return date.year*10000+date.month*100+date.day

static func seed_for(day):
	var rng=RandomNumberGenerator.new()
	rng.seed=day
	return rng.randi()

static func date_text(day):
	return "%04d.%02d.%02d"%[int(day/10000),int(day/100)%100,day%100]

func reset(game):
	sites.clear()
	sent=-1
	index=0
	spent=0
	progress=0
	notice_time=0
	if game.trial_day==0 or game.wave==4: return
	var rng=RandomNumberGenerator.new()
	rng.seed=game.hunt_seed*16+game.wave+10
	var sign_x=1 if rng.randi_range(0,1)==1 else -1
	var sign_y=1 if rng.randi_range(0,1)==1 else -1
	for i in 2:
		var dx=sign_x*rng.randi_range(268,424)
		var dy=sign_y*rng.randi_range(82,160)
		sites.append(game.CENTER+Vector2(dx,dy))
		sign_x*=-1
		sign_y*=-1

func open(time):
	return index<sites.size() and time>=STARTS[index] and time<STARTS[index]+WINDOW

func contains_hero(game):
	return open(game.elapsed) and game.hero.distance_squared_to(sites[index])<=RADIUS*RADIUS

func tick(game,dt):
	notice_time-=dt
	if index>=sites.size(): return
	if game.elapsed>=STARTS[index]+WINDOW:
		notice="灯已熄灭"
		notice_time=1.1
		index+=1
		progress=0.0
	elif open(game.elapsed) and game.wave>=1 and sent!=index and game.enemies.size()<game.MOB_LIMIT:
		send_moth(game)
	if contains_hero(game):
		progress+=dt
		if progress+0.00001>=HOLD: light(game)

func send_moth(game):
	sent=index
	var target=sites[index]
	var start=Vector2(target.x,game.CENTER.y+235*signf(game.CENTER.y-target.y))
	if game.hero.distance_to(start)<165: start.x+=330*signf(game.CENTER.x-target.x)
	var e=game.spawn(0,start)
	e.moth=index
	e.drain=0.0
	e.hp=33+game.wave*10
	e.maxhp=e.hp
	e.speed=88
	game.fx("ring",start,game.RED,0.32,54)

func seeking(e,time):
	return e.moth==index and open(time)

# Move after the regular status and knockback step. Freeze stops the channel
# and leaving the circle or following a decoy breaks it.
func fly(game,e,dt,lure):
	var target=sites[index]
	var speed=(130+game.wave*42)*(0.72 if e.frost>0 else 1.0)
	if lure!=null or target.distance_to(e.p)>56:
		e.drain=0.0
		e.p=e.p.move_toward(lure if lure!=null else target,speed*dt)
		return
	e.drain+=dt
	if e.drain+0.00001<STEAL_TIME: return
	notice="窃灯蛾夺走了灯火"
	notice_time=1.3
	game.fx("ring",target,game.RED,0.35,RADIUS)
	game.burst(target,game.RED,12)
	game.play_fx("thud")
	index+=1
	progress=0.0

func light(game):
	var p=sites[index]
	game.lit+=1
	index+=1
	progress=0.0
	notice="点亮  %d / 8    ·    霜环"%game.lit
	notice_time=1.2
	game.fx("ring",p,COLOR,0.4,PULSE)
	game.fx("ring",p,game.MINT,0.5,PULSE)
	game.burst(p,COLOR,16)
	game.play_fx("lantern")
	for b in game.shots.duplicate():
		if b.mask<0 and p.distance_to(b.p)<=PULSE: game.shots.erase(b)
	for e in game.enemies:
		if e.hp>0 and p.distance_to(e.p)<=PULSE: game.chill(e,3,-1)

func on_card(game):
	if contains_hero(game):
		light(game)
	elif game.boss!=null and game.boss.hp>0 and spent<game.lit:
		spent+=1
		game.fx("bolt",game.hero,COLOR,0.26,1,game.boss.p)
		game.fx("ring",game.boss.p,COLOR,0.35,78)
		game.fx("note",game.boss.p,COLOR,0.65,0,Vector2.ZERO,0,0,"灯火")
		game.play_fx("lantern")
		game.hit(game.boss,100.0/game.power,game.current(),game.buff,game.buff_plus)

static func summary(game):
	var cards=[]
	var reserve=[]
	var first=game.deck if game.hand==0 else game.other_deck
	var second=game.other_deck if game.hand==0 else game.deck
	for id in first: cards.append(game.collection[id])
	for id in second: reserve.append(game.collection[id])
	var result={"day":game.trial_day,"seed":game.hunt_seed,"pool":game.pool_size,"lit":game.lit,"hp":game.hp,"win":game.win,
		"route":game.hunt.route,"bonus":game.hunt.copy_id>=0,
		"queen":game.queen,"weighted":game.weighted_draft,
		"forms":game.forms.duplicate(),
		"masteries":game.masteries.duplicate(),"reserve":reserve,"reserve_awake":second.find(game.awake),
		"pair":game.pair.duplicate(),"cards":cards,"awake":first.find(game.awake),
		"time":roundi(game.survived*100),"kills":game.kills,"wave":game.wave}
	if not game.trial_day:
		result.roads=game.road_flags
		result.cave=game.cave_selected
		result.reed=game.reed_selected
		result.star=game.star_selected
		result.wire=game.wire_selected
		result.brute=game.brute_enabled
		result.burrow=game.burrow_enabled
		result.coil=game.coil_enabled
		result.lamp=game.lamp_enabled
		result.wisp=game.wisp_enabled
		result.glint=game.glint_enabled
		result.bells=game.bell_enabled
		result.ferry=game.ferry_enabled
		result.glade=game.glade_selected
		result.shell=game.shell_enabled
		result.thief=game.thief_enabled
		result.valve=game.valve_enabled
		result.opening=game.starting_pair.duplicate()
		result.variant=game.starting_variant
	return result

static func valid_result(r):
	if not r is Dictionary or not r.has_all(["day","seed","lit","hp","win","pair","cards","awake","time","kills","wave"]): return false
	if not r.win is bool or not r.cards is Array or not r.pair is Array: return false
	if not r.get("queen",false) is bool: return false
	if not r.get("bells",false) is bool: return false
	for field in ["cave","reed","star","wire","brute","burrow","coil","lamp","wisp","glint","ferry","glade","shell","thief","valve"]:
		var enabled=r.get(field,false)
		if not enabled is bool or (r.day!=0 and enabled): return false
	if not r.get("roads",0) is int or r.get("roads",0)<0 or r.get("roads",0)>7: return false
	if r.get("cave",false) and (r.get("roads",0)&1): return false
	if r.get("reed",false) and (r.get("cave",false) or (r.get("roads",0)&1)): return false
	if r.get("star",false) and (r.get("roads",0)&4): return false
	if r.get("wire",false) and (r.get("roads",0)&2): return false
	if r.get("glade",false) and r.get("ferry",false): return false
	if not r.get("route",0) is int or r.get("route",0) not in [0,1,2] or not r.get("bonus",false) is bool: return false
	var minimum=0 if r.has("reserve") else 2
	if r.cards.size()<minimum or r.cards.size()>4 or r.pair.size()!=2: return false
	for k in ["day","seed","lit","hp","awake","time","kills","wave"]:
		if not r[k] is int or r[k]<(-1 if k=="awake" else 0): return false
	var pool=r.get("pool",Book.LEGACY)
	if not Book.valid_pool(pool): return false
	if not r.get("weighted",false) is bool: return false
	for c in r.cards:
		if not c is int or c<0 or c>=pool: return false
	for m in r.pair:
		if not m is int or m<0 or m>=4: return false
	if r.pair[0]==r.pair[1] or r.seed>4294967295: return false
	if r.has("forms") and not preload("res://scripts/armory.gd").valid(r.forms,r.pair): return false
	if r.has("reserve"):
		if not preload("res://scripts/armory.gd").valid(r.get("masteries"),r.pair): return false
		if not r.reserve is Array or r.reserve.size()>4: return false
		if not r.get("reserve_awake") is int or r.reserve_awake< -1 or r.reserve_awake>=r.reserve.size(): return false
		for c in r.reserve:
			if not c is int or c<0 or c>=pool: return false
	if r.has("opening") or r.has("variant"):
		if not r.get("variant") is int or r.variant<0 or r.variant>(1 if pool==Book.LEGACY else Book.BARE): return false
		if not r.get("opening") is Array or r.opening.size()!=2: return false
		if not r.opening[0] is int or not r.opening[1] is int: return false
		if r.opening!=r.pair and r.opening!=[r.pair[1],r.pair[0]]: return false
	if r.day!=0 and (r.day<20000101 or r.day>99991231 or seed_for(r.day)!=r.seed): return false
	if r.day==0 and r.lit!=0: return false
	return r.hp<=8 and r.wave<=4 and r.lit<=8 and r.awake<r.cards.size()

static func beats(a,b):
	if b.is_empty() or a.day!=b.day: return true
	if a.get("pool",Book.LEGACY)!=b.get("pool",Book.LEGACY): return a.get("pool",Book.LEGACY)>b.get("pool",Book.LEGACY)
	if a.day and a.get("weighted",false)!=b.get("weighted",false): return a.get("weighted",false)
	if a.win!=b.win: return a.win
	if a.lit!=b.lit: return a.lit>b.lit
	if a.time!=b.time: return a.time<b.time if a.win else a.time>b.time
	return a.hp>b.hp if a.hp!=b.hp else a.kills>b.kills

static func time_text(t):
	return "%02d:%02d.%02d"%[int(t/6000),int(t/100)%60,t%100]
