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
var piercing=0
var long_blades=0
var ignition=false
var _fire_id=0
var _blade_round=0
var _reserve_rounds=[0,0,0,0]
var _long_base
var _long_profile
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
	piercing=0
	long_blades=0
	ignition=false
	_fire_id=0
	_blade_round=0
	_reserve_rounds.fill(0)
	while not arrows.is_empty(): _release(arrows.size()-1)

func cast(g,mask):
	var sub=g.pair[1-g.hand]
	if FIRST in g.growth.owned[sub]:
		_serial+=1
		_call[mask]=_serial
	var learned=g.growth.owned[mask]
	if 9 in learned:
		var cast_rule=g.growth.card(mask,9)
		match mask:
			g.CROW: piercing=int(cast_rule.rounds)
			g.FOX: long_blades=int(cast_rule.rounds)
			g.WOLF:
				ignition=true
				_fire_id+=1
			g.STAG: _gather(g,cast_rule)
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
	if mask==g.CROW and rapid>0: text="攻速翻倍 ×%d"%rapid
	elif mask==g.WOLF and shells>0: text="集中射击 ×%d"%shells
	elif mask==g.FOX and double_cut: text="冲刺双斩"
	if mask==g.CROW and piercing>0: text+=(" · " if text else "")+"穿透 ×%d"%piercing
	if mask==g.FOX and long_blades>0: text+=(" · " if text else "")+"长刀 ×%d"%long_blades
	if mask==g.WOLF and ignition: text+=(" · " if text else "")+"命中爆炸"
	if _call[mask]>0:
		text+=(" · " if text else "")+("叫搭档" if text.length()>9 else "命中叫"+g.MASKS[g.pair[1-g.hand]])
	return text

# Keep one read-only derived profile. A pellet already in flight must keep
# its spread and reach when the last charged shell has just been spent.
func profile(g,mask,w):
	if mask==g.FOX and long_blades>0:
		if is_same(w,_long_base): return _long_profile
		_long_base=w
		_long_profile=w.duplicate()
		_long_profile.reach*=g.growth.card(mask,9).reach
		return _long_profile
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
	if mask==g.WOLF and ignition: volley.fire_id=_fire_id
	if mask==g.CROW:
		if piercing>0:
			piercing-=1
			volley.pierce=int(g.growth.card(mask,9).pierce)
			g.fx("ring",volley.origin,g.MINT,0.2,28)
		if volley.charge>1.0 and FINAL in g.growth.owned[mask]: volley.twin=true
		if rapid>0:
			rapid-=1
			g.fx("cut",volley.origin,g.HUES[mask],0.14,20,Vector2.ZERO,g.aim.angle())
			return g.growth.card(mask,FIRST).haste
	elif mask==g.WOLF and FINAL in g.growth.owned[mask]:
		volley.core=true
	if mask==g.WOLF and w.get("tight",false):
		shells-=1
		g.fx("fan",volley.origin,g.GOLD,0.16,66,Vector2.ZERO,g.aim.angle(),maxf(0.08,w.spread*(w.count-1)))
	return 1.0

# Only real first contacts can consume an E. A projectile fired before the
# cast has an older serial, even if it lands after the new skill.
func contact(g,mask,victim,origin,volley) -> bool:
	_reserve(g,g.pair[1-g.hand],victim,origin)
	if mask==g.WOLF and ignition and volley!=null and volley.get("fire_id",-1)==_fire_id:
		ignition=false
		_blast(g,victim)
	if volley!=null and volley.get("twin",false):
		_follow(g,victim,volley.origin)
	if _call[mask]==0: return false
	if volley!=null and volley.get("call_id",0)!=_call[mask]: return false
	_call[mask]=0
	return true

func aided(g,mask,victim,origin,dir):
	if 10 in g.growth.owned[mask]: _answer(g,mask,victim,origin,dir)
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
	_arrow(g,origin,target,rule.damage)

func _arrow(g,origin,target,amount):
	if target==null or arrows.size()>=g.growth.card(g.CROW,FINAL).pool: return
	var shot={} if _pool.is_empty() else _pool.pop_back()
	shot.p=origin
	shot.target=target
	shot.damage=amount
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
		shot.p=shot.p.move_toward(e.p,dt*rule.speed*g.free_build.projectile_speed())
		if shot.p.distance_squared_to(e.p)>e.r*e.r: continue
		g.chill(e,1,g.CROW,false,true)
		g.damage(e,shot.damage*g.power,false,g.CROW,shot.p)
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

# A swing serial is cheaper than retaining the enemies from the last slash.
func begin_blade():
	_blade_round+=1
	if long_blades>0: long_blades-=1

func blade_bonus(g,e):
	if 8 not in g.growth.owned[g.FOX]: return 0
	var last=e.get("blade_round",-1)
	e.blade_round=_blade_round
	if last!=_blade_round-1: return 0
	g.fx("cut",e.p,g.GOLD,0.16,22,Vector2.ZERO,-0.9)
	return g.growth.card(g.FOX,8).damage

func shot_bonus(g,b,e,origin):
	if 8 not in g.growth.owned[b.mask]: return 1.0
	var r=g.growth.card(b.mask,8)
	var distance=origin.distance_squared_to(e.p)
	if b.mask==g.CROW:
		if distance<=r.distance*r.distance: return 1.0
		g.fx("cut",e.p,g.GOLD,0.21,24,Vector2.ZERO,b.v.angle())
	else:
		if distance>r.distance*r.distance: return 1.0
		if e.k!=g.BOSS and e.windup<=0 and e.charge<=0:
			e.push=origin.direction_to(e.p)*r.push
	return 1.0+r.bonus

func reserve_hint(g,mask):
	var r=g.growth.card(mask,11)
	if r.has("rounds"): return r.name+" %d/%d"%[_reserve_rounds[mask],r.rounds]
	return "远击减速" if mask==g.CROW else "近击减冷却"

# Only the first hit per round enters here. Never advance the four-round count.
func _reserve(g,mask,victim,origin):
	if 11 not in g.growth.owned[mask]: return
	var r=g.growth.card(mask,11)
	var dist=origin.distance_squared_to(victim.p)
	if r.has("rounds"):
		_reserve_rounds[mask]+=1
		if _reserve_rounds[mask]<r.rounds: return
		_reserve_rounds[mask]=0
	var point=victim.p
	match mask:
		g.CROW:
			if dist<=r.distance*r.distance or victim.hp<=0: return
			g.chill(victim,1,mask)
			g.fx("frost_ring",point,g.HUES[mask],0.19,23)
		g.FOX:
			if dist>r.distance*r.distance or g.dash_cd<=0: return
			g.dash_cd=maxf(0.0,g.dash_cd-r.seconds)
			point=g.hero
			g.fx("ring",point,g.HUES[mask],0.21,28)
		g.WOLF:
			var target=victim if victim.hp>0 else g.nearest(point,g.bond.rules.retarget)
			if target==null: return
			point=target.p
			g.ignite(target,0,mask)
			g.fx("ember",origin,g.FLAME,0.19,0,point)
		g.STAG:
			var target=g.nearest(point,r.reach,[victim])
			if target==null: return
			g.fx("bolt",point,g.HUES[mask],0.22,1,target.p)
			g.night.reactions.conduct(g,point,target,victim.burn>0)
			g.damage(target,r.damage*g.power,false,mask)
			point=target.p
	if not g.subtle: g.burst(point,g.HUES[mask],3)

func _answer(g,mask,victim,origin,dir):
	var r=g.growth.card(mask,10)
	match mask:
		g.CROW:
			_arrow(g,victim.p,g.nearest(victim.p,r.reach,[victim]),r.damage)
		g.FOX:
			g.growth.sword(g,origin,dir)
		g.WOLF:
			var hits=0
			for e in g.enemies:
				if is_same(e,victim) or e.hp<=0 or e.p.distance_squared_to(victim.p)>r.radius*r.radius: continue
				g.ignite(e,0,mask)
				g.fx("ember",victim.p,g.FLAME,0.24,0,e.p)
				hits+=1
				if hits>=r.limit: break
		g.STAG:
			for z in g.zones:
				if z.t<=0 or not z.get("night_tower",false): continue
				z.t=minf(r.max_life,z.t+r.seconds)
				z.cd=0.0
				g.fx("ring",z.p,g.GOLD,0.24,36)

func _blast(g,victim):
	var r=g.growth.card(g.WOLF,9)
	var p=victim.p
	g.fx("pulse",p,g.FLAME,0.25,r.radius)
	g.burst(p,g.GOLD,8)
	g.play_fx("ember")
	g.impact_time=maxf(g.impact_time,0.028)
	var count=0
	if victim.hp>0:
		g.damage(victim,r.damage*g.power,false,g.WOLF,p)
		count+=1
	for e in g.enemies:
		if count>=r.limit: break
		if e.hp<=0 or is_same(e,victim) or e.p.distance_squared_to(p)>(e.r+r.radius)**2: continue
		g.ignite(e)
		g.damage(e,r.damage*g.power,false,g.WOLF,p)
		count+=1

# Keep a clear center at the caster's feet and respect enemy telegraphs.
func _gather(g,r):
	var count=0
	g.fx("pull",g.hero,g.HUES[g.STAG],0.29,r.radius,g.hero)
	for e in g.enemies:
		if e.hp<=0 or e.charge>0 or e.windup>0 or e.k==g.BOSS or g.fixed_caster(e) or g.brute.anchored(e): continue
		var dist=e.p.distance_to(g.hero)
		if dist<=r.inner or dist>r.radius: continue
		e.push=e.p.direction_to(g.hero)*minf(r.pull,dist-r.inner)
		g.fx("bolt",g.hero,g.HUES[g.STAG],0.19,1,e.p)
		count+=1
		if count>=r.limit: break
