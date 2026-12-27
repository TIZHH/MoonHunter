extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/mirror_boss.json"))
var pillars:Array[Vector2]=[]
var rays:Array[Vector2]=[]
var radius:float=rules.radius
var width:float=rules.width
var phase="intro"
var progress=0.0
var left=0.0
var duration=0.0
var dir=Vector2.LEFT
var end=Vector2.ZERO
var target=Vector2.ZERO
var aligned=-1
var cooling=-1
var lured=false
var reflections=0
var owner=-1
var hint=""
var volley_count=0
var volley_left=0
var volley_rule

func setup(g):
	var boss=g.boss
	boss.p=g.CENTER
	boss.hp=rules.hp
	boss.maxhp=rules.hp
	boss.speed=0.0
	boss.push=Vector2.ZERO
	boss.weak=0.0
	boss.cd=0.0
	boss.windup=0.0
	boss.charge=0.0
	g.boss_enraged=false
	g.hero=g.CENTER+Vector2(rules.hero_offset[0],rules.hero_offset[1])
	g.aim=g.hero.direction_to(boss.p)
	g.look=g.aim
	g.cursor=boss.p
	pillars.clear()
	for offset in rules.pillars: pillars.append(g.CENTER+Vector2(offset[0],offset[1]))
	rays.clear()
	aligned=-1
	cooling=-1
	reflections=0
	owner=-1
	volley_count=0
	volley_left=0
	_aim(g,null)
	end=target
	_enter("intro",rules.intro,"向下走到左下镜柱后方")

func absorb(amount):
	return amount if phase=="open" else amount*rules.armor_share

func _enter(next,seconds,text):
	phase=next
	duration=seconds
	left=seconds
	progress=0.0
	hint=text

func _rule(g):
	return rules.enraged if g.boss_enraged or g.boss.hp<=g.boss.maxhp*0.5 else rules.normal

func _aim(g,lure):
	lured=lure!=null
	target=lure if lured else g.hero
	dir=g.boss.p.direction_to(target)
	if dir==Vector2.ZERO: dir=Vector2.LEFT
	g.boss.dir=dir

func _track(g,lure):
	_aim(g,lure)
	var origin=g.boss.p
	var reach=INF
	for i in 2:
		if absf(dir[i])<0.00001: continue
		var edge=g.FIELD.end[i] if dir[i]>0 else g.FIELD.position[i]
		reach=minf(reach,(edge-origin[i])/dir[i])
	end=origin+dir*reach
	aligned=-1
	var distance=origin.distance_to(target)
	hint="站到亮柱后，让箭线穿过镜柱" if cooling<0 else "换一根亮柱，灰柱正在冷却"
	for i in pillars.size():
		var offset=pillars[i]-origin
		var depth=offset.dot(dir)
		if depth<=0 or absf(offset.cross(dir))>radius: continue
		if i==cooling:
			hint="这根镜柱正在冷却 · 换亮柱"
		elif distance+0.001<depth:
			hint="还在柱前 · 沿箭线走到柱后"
		else:
			aligned=i
			end=origin+dir*depth
			hint="假身已对准 · 等待锁定" if lured else "已对准 · 保持到锁定"
		break

func _fire(g,lure):
	g.play_fx("arrow")
	if aligned>=0:
		# Successful locks are safe to leave immediately, including for melee.
		cooling=aligned
		g.fx("beam",g.boss.p,g.MINT,0.19,width,end)
		g.fx("ring",end,g.GOLD,0.26,radius)
		g.fx("ember",end,g.GOLD,rules.return_time,0,g.boss.p)
		g.burst(end,g.MINT,8)
		_enter("return",rules.return_time,"镜箭折返 · 靠近弓主")
		return
	cooling=-1
	g.fx("beam",g.boss.p,g.RED,0.23,width,end)
	var foot=Geometry2D.get_closest_point_to_segment(g.hero,g.boss.p,end)
	if g.dash<=0 and foot.distance_squared_to(g.hero)<=width*width:
		g.hurt("照夜穿云箭",-dir)
	_begin_volleys(g,lure)

func _break_armor(g):
	reflections+=1
	# Enter open before damage so the reflected arrow bypasses the armor,
	# then expose ordinary attacks to the game's existing vulnerability bonus.
	_enter("open",rules.open,g.MASKS[owner]+" · "+g.post_shot.rules[owner].name+"破甲，趁易伤追击")
	var before=g.boss.hp
	g.damage(g.boss,rules.reflection,false,owner)
	# A pillar fires exactly one mask bolt, even after a swap. Neither part
	# counts as a weapon hit or stores damage on a fuse.
	if g.boss.hp>0: g.post_shot.fire(g,end,owner,g.boss)
	g.boss.weak=maxf(g.boss.weak,rules.open)
	g.fx("pulse",g.boss.p,g.MINT,0.32,94)
	g.fx("note",g.boss.p,g.GOLD,0.86,0,Vector2.ZERO,0,0,"反射破甲 −%d"%roundi(before-maxf(0,g.boss.hp)))
	g.burst(g.boss.p,g.GOLD,14)
	g.impact_time=maxf(g.impact_time,0.068)
	g.shaken=maxf(g.shaken,0.12)
	g.play_fx("crack")

func _begin_volleys(g,lure):
	volley_rule=_rule(g)
	volley_left=int(volley_rule.volleys)
	_warn_volley(g,lure)

func _warn_volley(g,lure):
	_aim(g,lure)
	aligned=-1
	rays.clear()
	var ring=volley_count%2==1
	var count=int(volley_rule.ring if ring else volley_rule.fan)
	for i in count:
		var angle=TAU*i/count if ring else (i-floori(count*0.5))*volley_rule.spread
		rays.append(dir.rotated(angle)*volley_rule.speed)
	_enter("volley",volley_rule.volley,"环射 · 穿过箭隙" if ring else "扇射 · 横移躲箭")
	g.play_fx("warning")

func _release(g,lure):
	for velocity in rays: g.projectile(g.boss.p,velocity)
	rays.clear()
	volley_count+=1
	volley_left-=1
	g.play_fx("arrow")
	if volley_left>0:
		_warn_volley(g,lure)
	else:
		_enter("rest",volley_rule.rest,"移向另一根亮柱" if cooling>=0 else "准备借镜柱反射")

func tick(g,dt,lure):
	if g.boss==null or g.boss.hp<=0: return
	g.boss.p=g.CENTER
	g.boss.push=Vector2.ZERO
	if phase=="track": _track(g,lure)
	left=maxf(0,left-dt)
	progress=1.0-left/duration
	if left>0.000001: return
	match phase:
		"intro","rest":
			_enter("track",_rule(g).track,"")
			_track(g,lure)
		"track":
			owner=g.current() if aligned>=0 else -1
			_enter("lock",_rule(g).lock,g.MASKS[owner]+"锁定反射 · 可离柱追击" if aligned>=0 else "红线锁定 · 立即横移")
			g.play_fx("ready" if aligned>=0 else "warning")
		"lock": _fire(g,lure)
		"return": _break_armor(g)
		"open": _begin_volleys(g,lure)
		"volley": _release(g,lure)
