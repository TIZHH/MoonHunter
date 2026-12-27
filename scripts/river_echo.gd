extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/river_echo.json"))
var cleared=0
var arcs=0
var broken=false
var focused=false

func clear():
	cleared=0
	arcs=0
	broken=false
	focused=false

# Rank the actual surviving flank shots by their closest future approach.
# Don't steal the next round the hull would have captured.
func _flank(g,used):
	var f=g.bell_river
	var best=INF
	var result=null
	for b in g.shots:
		if b.t<=0 or b.get("river_event",-1)!=f.index or b in used: continue
		var finish=b.p+b.v*f.left
		if f.contact(b.p,finish,f.end_pos)<=1: continue
		var q=Geometry2D.get_closest_point_to_segment(g.hero,b.p,finish)
		var d=q.distance_squared_to(g.hero)
		if d<best:
			best=d
			result=b
	return result

func _shatter(g,n,mask):
	var hue=g.HUES[mask]
	for i in n:
		var b=_flank(g,[])
		if b==null: return
		b.t=0
		g.shots.erase(b)
		cleared+=1
		g.fx("sever",g.bell_river.boat,hue,0.25,10,b.p)
		g.fx("frost_ring" if mask==g.CROW else "ring",b.p,hue,0.28,38)
		g.burst(b.p,hue,4)

func _arc(g,n,boss):
	var used=[]
	for i in n:
		var b=_flank(g,used)
		if b==null: return
		used.append(b)
		arcs+=1
		g.fx("bolt",g.bell_river.boat,g.HUES[g.STAG],0.23,1,b.p)
		g.fx("bolt",b.p,g.HUES[g.STAG],0.23,1,boss.p)
		g.damage(boss,rules.zap*g.other_power,false,g.STAG)
		if boss.hp<=0: return

func release(g,n,mask,sub,reason,power):
	var f=g.bell_river
	var boss=f.foe
	var full=n==g.lantern.rules.capacity
	var form=g.imprint_form(mask) if sub<0 else -1
	var hue=g.HUES[sub] if sub>=0 else g.GOLD
	var amount=n*rules.arrow
	var msg=reason+"反射 × %d"%n
	var weak=0.0
	if full:
		broken=true
		amount+=rules.full_bonus
		weak=rules.full_weak
		msg="满载破甲"
	elif form==g.growth.FOCUSED:
		focused=true
		amount+=rules.focus_bonus*n
		weak=rules.focus_weak
		msg="集中破甲 × %d"%n
	elif form==g.growth.WIDE:
		var before=cleared
		_shatter(g,int(rules.split),mask)
		msg+=" · 消弹 %d"%(cleared-before)
	g.fx("beam",f.boat,hue,0.25,18,boss.p)
	g.fx("river_return",f.boat,hue,0.32,n,boss.p)
	g.fx("slam",boss.p,g.GOLD,0.29,83 if full else 45)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.065 if full else 0.035)
	if sub>=0:
		var name=g.MASKS[sub]+" · "+rules.support[sub]
		msg+=" · "+g.MASKS[sub]+rules.support[sub]
		g.fx("assist",f.boat,hue,0.58,sub,Vector2.ZERO,0,0,name)
		g.play_fx(["frost","slash","gun","zap"][sub])
	g.lantern.notice=msg
	g.lantern.notice_left=rules.notice
	g.damage(boss,amount*power,false,mask)
	if boss.hp<=0: return
	if weak>0:
		boss.weak=maxf(boss.weak,weak)
		g.fx("interrupt",boss.p,g.MINT,0.31)
	match sub:
		g.CROW:
			_shatter(g,int(rules.freeze),sub)
			g.chill(boss,3,sub)
		g.FOX:
			g.deflect(g.hero,g.lantern.rules.parry)
			g.fx("blade",g.hero,hue,g.SWING_TIME,g.Book.technique(sub,-1).radius,Vector2.ZERO,0,TAU)
			g.effects.back().stroke=0
		g.WOLF:
			var z=g.zone("wall",f.boat.lerp(boss.p,0.5),rules.fire_life)
			z.axis=(boss.p-f.boat)*0.5
			z.mask=sub
			z.mult=rules.fire_share
			z.technique=g.Book.technique(sub,-1)
			g.fx("fireline",f.boat,hue,0.27,20,boss.p)
		g.STAG: _arc(g,n,boss)
