extends RefCounted

# One readout per struck target, even when both barrels hit in the same frame.
# Draw beneath telegraphs. Never use the simulation RNG for combat feedback.
const LIMIT=14
const LIFE=0.46
const MERGE=0.065
const TINT={"storm":Color("71eeff"),"slug":Color("ffdb72"),"blast":Color("ff955b"),
	"volley":Color("ffce54"),"star":Color("63dfff"),"moon":Color("dbcaff")}
var _live=[]
var _pool=[]
var _kick=Vector2.ZERO
var _recoil=0.0
var notice=0.0
var _message=""
var _icon=""
var _hue=Color.WHITE

func _free(i):
	var entry=_live[i]
	entry.foe=null
	_live.remove_at(i)
	_pool.append(entry)

func reset():
	while not _live.is_empty(): _free(_live.size()-1)
	_kick=Vector2.ZERO
	_recoil=0.0
	notice=0.0

func tick(dt):
	_recoil=maxf(0,_recoil-dt)
	notice=maxf(0,notice-dt)
	for i in range(_live.size()-1,-1,-1):
		var entry=_live[i]
		entry.age+=dt
		if entry.age>=LIFE: _free(i)
		elif entry.age>MERGE: entry.foe=null

func kick(g,kind,dir):
	if not g.shake_on: return
	var gun=g.firearm
	var w=gun.profile
	var force=1.6+0.55*w.bore
	if gun.barrels==2: force+=0.9
	if w.storm: force*=0.58
	if w.cannon: force+=2.7
	if kind=="skill": force=4.6
	if g.subtle: force*=0.33
	_kick=-dir*force
	_recoil=0.1

func offset() -> Vector2:
	if _recoil<=0: return Vector2.ZERO
	var phase=_recoil*10
	return _kick*(phase*phase)*cos((1.0-phase)*TAU)

func hit(g,foe,amount,crit,source):
	if g.subtle and not crit: return
	if g.solo_id==0 and not crit and not g.firearm.profile.heavy: return
	var entry=null
	for active in _live:
		if is_same(active.foe,foe):
			entry=active
			break
	if entry==null:
		if _live.size()>=LIMIT:
			if not crit: return
			_free(0)
		entry={} if _pool.is_empty() else _pool.pop_back()
		entry.foe=foe
		entry.age=0.0
		entry.p=foe.p
		entry.total=0.0
		entry.crit=false
		entry.hits=0
		entry.heavy=false
		_live.append(entry)
	entry.hits+=1
	entry.crit=entry.crit or crit
	entry.heavy=entry.heavy or (source=="shot" and g.firearm.profile.heavy)
	entry.total+=amount

func draw_hits(g):
	for entry in _live:
		if not entry.crit and not entry.heavy and entry.hits<3: continue
		var t=entry.age/LIFE
		var fade=minf(1,(1-t)*3)
		var p=entry.p-Vector2(0,21+32*(1-(1-t)*(1-t)))
		p.y=maxf(83,p.y)
		var size=23 if entry.crit else 17
		if not g.subtle: size+=roundi(6*maxf(0,1-5*t))
		var text=str(maxi(1,roundi(entry.total)))+("!" if entry.crit else "")
		var at=(p-Vector2(44,0)).round()
		g.draw_string_outline(g.heavy,at,text,HORIZONTAL_ALIGNMENT_CENTER,88,size,4,Color(g.INK,fade))
		g.draw_string(g.heavy,at,text,HORIZONTAL_ALIGNMENT_CENTER,88,size,Color(g.GOLD if entry.crit else g.WHITE,fade))

func upgrade(g,card):
	_icon=card.id
	_hue=TINT.get(card.id,g.GOLD)
	var evolved=TINT.has(card.id)
	notice=2.1 if evolved else 1.25
	_message=card.name
	if evolved:
		_message+="    "+card.skill
		if not g.subtle: g.fx("ring",g.hero,_hue,0.32,61)
	elif card.limit>1:
		_message+="  ×"+str(g.build.rank(card.id))

func draw_notice(g):
	var fade=minf(1.0,notice*4.0)
	var w=ceilf(g.heavy.get_string_size(_message,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)
	var left=640-w*0.5-24
	g.draw_rect(Rect2(left-22,650,w+92,48),Color(g.INK,0.90*fade))
	g.draw_rect(Rect2(left-22,650,4,48),Color(_hue,fade))
	g.sprite(g.ui.choice._stamp(_icon),Vector2(left+10,674),2,Color(1,1,1,fade))
	g.label(_message,left+31,681,19,Color(_hue,fade),true)
