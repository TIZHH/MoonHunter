extends RefCounted

# These effects belong to a mask even while the other mask is in front.
# Never copy them onto a shade, a delayed entry or the reserve's attack.
const FIRST=5
const AID=6
const FINAL=7
var rapid=0
var shells=0
var double_cut=false
var _doubled=false
var _cut_seen=[]
var _call=[0,0,0,0]
var _serial=0
var _shell_base
var _shell_profile
var arrows=[]
var _pool=[]

func reset():
	rapid=0
	shells=0
	double_cut=false
	_doubled=false
	_cut_seen.clear()
	_call.fill(0)
	_serial=0
	while not arrows.is_empty(): _release(arrows.size()-1)

func cast(g,mask):
	var sub=g.pair[1-g.hand]
	if FIRST in g.growth.owned[sub]:
		_serial+=1
		_call[mask]=_serial
	var learned=g.growth.owned[mask]
	if FIRST not in learned: return
	var rule=g.growth.card(mask,FIRST)
	match mask:
		g.CROW:
			rapid=int(rule.rounds)
		g.FOX:
			if FINAL in learned:
				double_cut=true
				g.dash_cd=0.0
		g.WOLF:
			shells=int(rule.rounds)

func hint(g,mask):
	var text=""
	if mask==g.CROW and rapid>0: text="疾弦 ×%d"%rapid
	elif mask==g.WOLF and shells>0: text="束火 ×%d"%shells
	elif mask==g.FOX and double_cut: text="冲刺双斩"
	if _call[mask]>0:
		if text!="": text+="  ·  "
		text+="命中呼叫"+g.MASKS[g.pair[1-g.hand]]
	return text

# Keep one read-only derived profile. A pellet already in flight must keep
# its spread and reach when the last charged shell has just been spent.
func profile(g,mask,w):
	if mask!=g.WOLF or shells<=0: return w
	if is_same(w,_shell_base): return _shell_profile
	var rule=g.growth.card(mask,FIRST)
	_shell_base=w
	_shell_profile=w.duplicate()
	_shell_profile.reach*=rule.reach
	_shell_profile.spread*=rule.spread
	_shell_profile.tight=true
	return _shell_profile

func launch(g,mask,volley,w):
	volley.call_id=_call[mask]
	if mask==g.CROW:
		if volley.charge>1.0 and FINAL in g.growth.owned[mask]: volley.twin=true
		if rapid>0:
			rapid-=1
			g.fx("cut",volley.origin,g.HUES[mask],0.14,20,Vector2.ZERO,g.aim.angle())
			return g.growth.card(mask,FIRST).haste
	elif mask==g.WOLF and w.get("tight",false):
		shells-=1
		if FINAL in g.growth.owned[mask]: volley.core=true
		g.fx("fan",volley.origin,g.GOLD,0.16,66,Vector2.ZERO,g.aim.angle(),maxf(0.08,w.spread*(w.count-1)))
	return 1.0

# Only real first contacts can consume an E. A projectile fired before the
# cast has an older serial, even if it lands after the new skill.
func contact(g,mask,victim,volley) -> bool:
	if volley!=null and volley.get("twin",false):
		_follow(g,victim,volley.origin)
	if _call[mask]==0: return false
	if volley!=null and volley.get("call_id",0)!=_call[mask]: return false
	_call[mask]=0
	return true

func aided(g,mask):
	if AID not in g.growth.owned[mask]: return
	match mask:
		g.CROW:
			g.traits.bow_distance=g.traits.rules.primary[mask].distance
			g.fx("ring",g.hero,g.HUES[mask],0.24,32)
		g.FOX:
			g.dash_cd=maxf(0.0,g.dash_cd-g.growth.card(mask,AID).seconds)
			if g.dash_cd<=0: g.fx("ring",g.hero,g.MINT,0.22,32)
		g.WOLF:
			shells=mini(shells+1,int(g.growth.card(mask,FIRST).rounds))
			g.fx("ring",g.hero,g.FLAME,0.18,26)
		g.STAG:
			g.night.thunder.salvo(g)

# One single-target follow-up, no further volley, mark or aid callbacks.
func _follow(g,victim,origin):
	var rule=g.growth.card(g.CROW,FINAL)
	var target=victim if victim.hp>0 else g.nearest(victim.p,rule.retarget)
	if target==null or arrows.size()>=rule.pool: return
	var shot={} if _pool.is_empty() else _pool.pop_back()
	shot.p=origin
	shot.target=target
	arrows.append(shot)
	g.play_fx("arrow")

func _release(i):
	var shot=arrows[i]
	arrows.remove_at(i)
	shot.clear()
	_pool.append(shot)

func tick(g,dt):
	if arrows.is_empty(): return
	var rule=g.growth.card(g.CROW,FINAL)
	for i in range(arrows.size()-1,-1,-1):
		var shot=arrows[i]
		var e=shot.target
		if e.hp<=0:
			_release(i)
			continue
		shot.p=shot.p.move_toward(e.p,dt*rule.speed)
		if shot.p.distance_squared_to(e.p)>e.r*e.r: continue
		g.chill(e,1,g.CROW,false,true)
		g.damage(e,rule.damage*g.power,false,g.CROW,shot.p)
		g.burst(shot.p,g.HUES[g.CROW],4)
		_release(i)

func draw(g):
	for shot in arrows:
		var p=shot.p.round()
		var axis=p.direction_to(shot.target.p)
		g.draw_line(p-axis*26,p,g.HUES[g.CROW],5)
		g.draw_line(p-axis*18,p,g.WHITE,2)
		g.diamond(p,5,g.GOLD)

func dash_start(g):
	_cut_seen.clear()
	_doubled=double_cut
	double_cut=false
	var finish=g.dash_end(g.dash_dir)
	g.fx("sever",g.hero,g.HUES[g.FOX],0.22,g.growth.card(g.FOX,FIRST).width,finish)
	if _doubled: g.fx("sever",finish,g.GOLD,0.32,9,g.hero)

func dash_step(g,start,finish):
	if start==finish: return
	var rule=g.growth.card(g.FOX,FIRST)
	for e in g.enemies:
		if _cut_seen.size()>=rule.limit: return
		if e.hp<=0 or e in _cut_seen: continue
		var foot=Geometry2D.get_closest_point_to_segment(e.p,start,finish)
		if foot.distance_squared_to(e.p)>(rule.width+e.r)**2: continue
		_cut_seen.append(e)
		var strikes=int(g.growth.card(g.FOX,FINAL).mult) if _doubled else 1
		for i in strikes:
			g.fx("cut",e.p,g.GOLD if i else g.HUES[g.FOX],0.2,29,Vector2.ZERO,g.dash_dir.angle()+(-0.8 if i else 0.8))
			g.damage(e,rule.damage*g.power,false,g.FOX,foot)
		if _cut_seen.size()==1:
			g.impact_time=maxf(g.impact_time,0.023)
			g.play_fx("slash")
