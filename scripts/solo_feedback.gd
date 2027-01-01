extends RefCounted

# One readout per struck target, even when both barrels hit in the same frame.
# Draw beneath telegraphs. Never use the simulation RNG for combat feedback.
const LIMIT=14
const LIFE=0.46
const MERGE=0.065
const TINT={"storm":Color("71eeff"),"slug":Color("ffdb72"),"blast":Color("ff955b"),
	"breach":Color("ffb34d"),"focus":Color("ffa4b8"),"crossfire":Color("6bfff2"),
	"evade":Color("9fe8ff"),"compact":Color("ffe56e"),"sunder":Color("d9e8ff"),
	"pin":Color("ff9151"),"relay":Color("70ffab"),"crescent":Color("54f6ed"),"lance":Color("ca91ff"),
	"volley":Color("ffce54"),"star":Color("63dfff"),"moon":Color("dbcaff")}
const TIER_NAMES={"stat":"属性提升","mod":"小强化","form":"大强化"}
const TIER_COLORS={"stat":Color("7cdcff"),"mod":Color("65edbf"),"form":Color("ffca63")}
var _live=[]
var _pool=[]
var _kick=Vector2.ZERO
var _recoil=0.0
var notice=0.0
var tier=""
var _message=""
var _detail=""
var _icon=""
var _branch=false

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
	tier=""

func tick(dt):
	_recoil=maxf(0,_recoil-dt)
	notice=maxf(0,notice-dt)
	if notice==0: tier=""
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
	tier=g.build.tier(card)
	_branch=card.get("branch",false)
	_icon=card.id
	_message=card.name
	_detail=""
	match tier:
		"stat":
			notice=1.25
			_detail="→  "+g.stat_value(card.id)
		"mod":
			notice=2.1 if _branch else 1.5
			if _branch: _detail=g.ui.choice.ModValue.describe(g,card,g.firearm.profile)
			if card.limit>1: _message+="   %d / %d"%[g.build.rank(card.id),card.limit]
		"form":
			notice=2.1
			_detail=card.skill
			if not g.subtle: g.fx("ring",g.hero,TIER_COLORS.form,0.32,61)

# 22×18 pixel silhouettes also distinguish the tiers without relying on hue.
static func badge(g,key,p,tint):
	match key:
		"branch":
			for side in [-1,1]:
				for step in 4:
					g.draw_rect(Rect2(p.x-2+side*step*3,p.y-step*3,4,5),tint)
				g.diamond(p+Vector2(side*9,-8),5,tint)
			g.draw_rect(Rect2(p.x-2,p.y+3,4,8),tint)
		"stat":
			for i in range(-4,5):
				var half=9-absi(i)*2
				g.draw_rect(Rect2(p.x-half,p.y-1+i*2,half*2,2),tint)
		"mod":
			for row in [-4,4]:
				for i in range(-3,4):
					g.draw_rect(Rect2(p.x-2+i*3,p.y+row-5+absi(i)*2,4,4),tint)
		"form":
			g.draw_rect(Rect2(p.x-9,p.y-1,18,6),tint)
			g.draw_rect(Rect2(p.x-9,p.y+7,18,2),tint)
			g.draw_rect(Rect2(p.x-2,p.y-9,4,8),tint)
			g.draw_rect(Rect2(p.x-4,p.y-5,8,6),tint)
			for side in [-1,1]:
				g.draw_rect(Rect2(p.x-2+side*9,p.y-7,4,8),tint)
				g.draw_rect(Rect2(p.x-2+side*7,p.y-3,4,4),tint)

func draw_notice(g,center=640,compact=false):
	if tier=="": return
	# Keep the short variant in the right gutter during a timed objective.
	var fade=minf(1.0,notice*4.0)
	var hue=Color(TINT[_icon] if _branch else TIER_COLORS[tier],fade)
	var detail="" if compact else _detail
	var title_w=ceilf(g.heavy.get_string_size(_message,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)
	var extra=0.0 if detail=="" else 16+ceilf(g.heavy.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)
	var width=344 if compact else maxf(324,212+title_w+extra)
	var left=maxf(382,roundf(center-width*0.5))
	g.draw_rect(Rect2(left,650,width,48),Color(g.INK,0.94*fade))
	g.draw_rect(Rect2(left,650,4,48),hue)
	g.draw_rect(Rect2(left+4,650,133,48),Color(hue,0.12*fade))
	if tier=="form":
		g.draw_rect(Rect2(left,650,width,2),hue)
		g.draw_rect(Rect2(left,696,width,2),hue)
		g.draw_rect(Rect2(left+width-4,650,4,48),hue)
	badge(g,"branch" if _branch else tier,Vector2(left+28,674),hue)
	g.label("武器专精" if _branch else TIER_NAMES[tier],left+49,680,17,hue,true)
	g.sprite(g.ui.choice._stamp(_icon),Vector2(left+164,674),2,Color(1,1,1,fade))
	g.label(_message,left+191,681,19,Color(g.WHITE,fade),true)
	if detail!="": g.label(detail,left+207+title_w,680,17,hue,true)
