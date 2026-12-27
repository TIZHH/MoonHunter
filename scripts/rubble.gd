extends "res://scripts/alley_wall.gd"

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/rubble.json"))
var notice=""
var notice_left=0.0
var spent=false
var gust_used=false
var pending=false
var owner=-1
var partner=-1
var form=-1
var hits=0
var gust_hits=0
var origin=Vector2.ZERO
var axis=Vector2.ZERO
var distance=0.0
var wave_owner=-1
var power=1.0
var seen=[]
var event=-1

func clear():
	notice=""
	notice_left=0.0
	spent=false
	gust_used=false
	pending=false
	owner=-1
	partner=-1
	form=-1
	hits=0
	gust_hits=0
	seen.clear()
	wave_owner=-1
	distance=0.0
	event=-1

func breach(g):
	clear()
	var f=g.alley
	event=f.index
	origin=f.gap
	axis=f.dir
	wave_owner=g.current()
	power=g.power
	g.shaken=maxf(g.shaken,0.12)
	g.fx("ring",origin,g.MINT,0.32,65)

func tick(g,dt):
	notice_left=maxf(0.0,notice_left-dt)
	if event>=0 and event!=g.alley.index: clear()
	if wave_owner<0 or distance>=rules.length: return
	# Sweep the advancing front, not the fading trail. The same enemy
	# can be struck only once even if pulled across several fragments.
	var start=origin+axis*distance
	distance=minf(rules.length,distance+rules.speed*dt)
	var end=origin+axis*distance
	for e in g.enemies:
		if e.hp<=0 or e.has("ram_beast") or e.k==g.BOSS or e in seen: continue
		if not g.sling.crosses(e.p,rules.half_width,start,end,e.r): continue
		seen.append(e)
		hits+=1
		g.damage(e,rules.damage*power,false,wave_owner)
		g.burst(e.p,g.GOLD,4)
		if hits==1: g.play_fx("thud")
	if distance>=rules.length: seen.clear()

func draw(g):
	if wave_owner<0 or distance>=rules.length: return
	var side=axis.orthogonal()
	var head=origin+axis*distance
	var tail=head-axis*minf(distance,106)
	g.draw_line(tail,head,Color("f1ad553b"),rules.half_width*1.65)
	for i in (5 if g.subtle else 15):
		var offset=(fmod(i*0.382,1.0)*2-1)*rules.half_width
		var p=head+side*offset-axis*minf(distance,(i*13)%64)
		var size=5+i%4
		if p.distance_to(g.hero)<19: continue
		if not g.subtle: g.draw_line(p-axis*28,p,g.GOLD,2)
		g.diamond(p,size+2,g.INK)
		g.diamond(p,size,Color("9fa1ce"))
		g.diamond(p+Vector2.UP*2,size*0.6,g.GOLD)

func in_reach(g):
	return g.alley.phase=="stun" and g.hero.distance_to(g.alley.gap)<=g.WIND_REACH

func can_pull(g):
	return g.card_cd<=0 and g.next_card()==g.WIND and in_reach(g)

func gust(g):
	if gust_used or not in_reach(g): return
	gust_used=true
	var at=g.alley.gap
	g.fx("slam",at,g.MINT,0.24,rules.gust_radius)
	g.fx("reaction",at,g.GOLD,0.62,0,Vector2.ZERO,0,0,"聚风 · 碎石回卷")
	g.play_fx("crack")
	for e in g.enemies:
		if e.hp<=0 or e.p.distance_to(at)>rules.gust_radius+e.r: continue
		gust_hits+=1
		g.damage(e,rules.gust_damage*g.power,false,g.current())

func _through(f,p):
	if p==null or f.foe==null or f.phase!="stun": return false
	if (p.x-f.gap.x)*f.dir.x<0: return false
	return f.broken>=0 and contact(f.pieces[f.broken],p,f.foe.p)<=1.0

func preview(g):
	if spent or not g.manual or not _through(g.alley,g.hero): return false
	return g.sling.aim_at(g,g.alley.foe.p,g.alley.foe.r,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func move_hunter(g,a,b):
	var p=slide(g,a,b,g.PLAYER_RADIUS)
	var f=g.alley
	if f.phase=="stun" and not spent and p!=a and f.pieces[f.broken].has_point(p):
		_arm(g,g.current(),g.pair[1-g.hand])
	return p

func claim(g,p,mask,sub):
	if spent or not _through(g.alley,p): return
	_arm(g,mask,sub)

func _arm(g,mask,sub):
	spent=true
	pending=true
	owner=mask
	partner=sub
	form=g.imprint_form(mask)

func respond(g):
	# Defer until after the real volley. Reserve skills must not inherit
	# weapon contact state or mutate the shots being swept.
	if not pending: return
	pending=false
	var f=g.alley
	if f.index!=event: return
	# A lethal opening hit removes the wall before the reserve fires.
	var point=origin
	var dir=point.direction_to(f.foe.p) if g.bell_kind==g.ALLEY and f.foe!=null else -axis
	var hue=g.HUES[partner]
	var move=g.Book.technique(partner,-1)
	var wide=form==g.growth.WIDE
	var focus=form==g.growth.FOCUSED
	var name=g.MASKS[partner]+" · "+move.name
	notice=("扩散" if wide else ("贯穿" if focus else "破墙"))+"追击 · "+name
	notice_left=rules.notice
	g.fx("assist",point,hue,0.62,partner,Vector2.ZERO,0,0,name)
	g.play_fx(["frost","slash","gun","zap"][partner])
	g.entry(partner,point,dir,point,rules.assist,-1)
	if not wide and not focus: return
	var end=point if wide else point+dir*rules.focus_length
	var radius=rules.wide_radius if wide else rules.focus_width
	var amount=rules.wide_damage if wide else rules.focus_damage
	if wide: g.fx("slam",point,g.GOLD,0.32,radius)
	else: g.fx("beam",point,g.GOLD,0.26,radius,end)
	for e in g.enemies:
		if e.hp<=0: continue
		var hit=point.distance_to(e.p)<=radius+e.r if wide else g.sling.crosses(e.p,radius,point,end,e.r)
		if hit: g.damage(e,amount*(g.power if owner==g.current() else g.other_power),false,owner)
